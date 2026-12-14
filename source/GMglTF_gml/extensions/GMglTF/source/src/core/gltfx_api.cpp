#include "gltfx_api.h"

#include <cctype>
#include <cstdio>
#include <cstring>
#include <map>
#include <mutex>

#if !defined(_WIN32) && !defined(__EMSCRIPTEN__)
#define GLTFX_FIND_CASE 1
#include <dirent.h>
#include <strings.h>
#include <unistd.h>
#endif

namespace gltfx::api
{
namespace
{

std::mutex g_mtx; // guards g_models (the async loader registers from its worker thread) and g_files
std::map<std::int32_t, std::unique_ptr<Model>> g_models;
std::map<std::int32_t, std::unique_ptr<Pose>> g_poses;
std::map<std::string, std::vector<std::uint8_t>> g_files;
std::int32_t g_next_model = 0;
std::int32_t g_next_pose = 0;
std::int32_t g_err_code = kOk;
std::string g_err;
#if defined(__EMSCRIPTEN__)
bool g_fs = false; // a browser has no file system
#else
bool g_fs = true;
#endif
MissingHook g_missing = nullptr;

std::string norm(std::string p)
{
    for (char& c : p)
        if (c == '\\') c = '/';
    // "a/./b" -> "a/b"
    std::string::size_type k;
    while ((k = p.find("/./")) != std::string::npos) p.erase(k, 2);
    if (p.rfind("./", 0) == 0) p.erase(0, 2);
    return p;
}

std::string lower_ext(const std::string& path)
{
    const std::size_t dot = path.find_last_of('.');
    const std::size_t slash = path.find_last_of("/\\");
    std::string e = (dot == std::string::npos || (slash != std::string::npos && slash > dot)) ? std::string() : path.substr(dot + 1);
    for (char& c : e) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return e;
}

#if defined(GLTFX_FIND_CASE)
// The path of an existing file that matches when capitals are ignored ("" = none). Windows ignores capitals, and
// GameMaker ships included files in lower case on Linux, so a .gltf asking for "Fox.bin" must find "fox.bin".
std::string find_case(const std::string& path)
{
    std::string cur = !path.empty() && path[0] == '/' ? "/" : "";
    std::size_t i = 0;
    while (i < path.size())
    {
        std::size_t e = path.find('/', i);
        if (e == std::string::npos) e = path.size();
        const std::string part = path.substr(i, e - i);
        i = e + 1;
        if (part.empty()) continue;
        std::string name = part;
        if (access((cur + part).c_str(), F_OK) != 0)
        {
            DIR* d = opendir(cur.empty() ? "." : cur.c_str());
            if (d == nullptr) return std::string();
            bool found = false;
            while (const dirent* de = readdir(d))
                if (strcasecmp(de->d_name, part.c_str()) == 0)
                {
                    name = de->d_name;
                    found = true;
                    break;
                }
            closedir(d);
            if (!found) return std::string();
        }
        cur += name;
        if (e < path.size()) cur += '/';
    }
    return cur;
}
#endif

bool read_any(void* /*user*/, const std::string& path, std::vector<std::uint8_t>& out)
{
    const std::string key = norm(path);
    {
        std::lock_guard<std::mutex> lock(g_mtx);
        auto it = g_files.find(key);
        if (it == g_files.end())
        {
            // a memory file added as "Fox.glb" is found when asked for "<anything>/Fox.glb" (resolved relative uris)
            const std::size_t s = key.find_last_of('/');
            if (s != std::string::npos) it = g_files.find(key.substr(s + 1));
        }
        if (it != g_files.end())
        {
            out = it->second;
            return true;
        }
    }
    if (!g_fs) return g_missing != nullptr && g_missing(path, out);
    std::FILE* f = std::fopen(path.c_str(), "rb");
#if defined(GLTFX_FIND_CASE)
    if (f == nullptr)
    {
        const std::string other = find_case(norm(path));
        if (!other.empty()) f = std::fopen(other.c_str(), "rb");
    }
#endif
    if (f == nullptr) return false;
    std::fseek(f, 0, SEEK_END);
    const long len = std::ftell(f);
    std::fseek(f, 0, SEEK_SET);
    if (len < 0)
    {
        std::fclose(f);
        return false;
    }
    out.resize(static_cast<std::size_t>(len));
    const std::size_t got = len > 0 ? std::fread(out.data(), 1, out.size(), f) : 0;
    std::fclose(f);
    return got == out.size();
}

bool is_ufbx_data(const std::uint8_t* d, std::size_t n)
{
    static const char kFbx[] = "Kaydara FBX Binary";
    if (n >= sizeof(kFbx) - 1 && std::memcmp(d, kFbx, sizeof(kFbx) - 1) == 0) return true;
    // ASCII FBX starts with "; FBX" comments
    std::size_t i = 0;
    while (i < n && i < 64 && (d[i] == ' ' || d[i] == '\t' || d[i] == '\r' || d[i] == '\n' || d[i] == 0xEF || d[i] == 0xBB || d[i] == 0xBF)) ++i;
    return n - i >= 5 && std::memcmp(d + i, "; FBX", 5) == 0;
}

} // namespace

void set_error(std::int32_t code, const std::string& message)
{
    g_err_code = code;
    g_err = message;
}

std::int32_t last_error_code()
{
    return g_err_code;
}

const std::string& last_error()
{
    return g_err;
}

std::string version_string()
{
    return std::string("GMglTF ") + kVersion + " (cgltf 1.15, ufbx 0.21.3)";
}

std::int32_t file_add(const std::string& name, const std::uint8_t* data, std::size_t size)
{
    if (name.empty() || (data == nullptr && size > 0))
    {
        set_error(kInvalidArgument, "file_add: empty name");
        return kInvalidArgument;
    }
    std::lock_guard<std::mutex> lock(g_mtx);
    g_files[norm(name)] = std::vector<std::uint8_t>(data, data + size);
    g_err_code = kOk;
    g_err.clear();
    return kOk;
}

std::int32_t file_remove(const std::string& name)
{
    std::lock_guard<std::mutex> lock(g_mtx);
    if (g_files.erase(norm(name)) == 0)
    {
        g_err_code = kFileNotFound;
        g_err = "no memory file " + name;
        return kFileNotFound;
    }
    return kOk;
}

void file_clear()
{
    std::lock_guard<std::mutex> lock(g_mtx);
    g_files.clear();
}

std::int32_t file_count()
{
    std::lock_guard<std::mutex> lock(g_mtx);
    return static_cast<std::int32_t>(g_files.size());
}

FileReader make_reader()
{
    FileReader r;
    r.read = read_any;
    return r;
}

void set_fs_enabled(bool enabled)
{
    g_fs = enabled;
}

void set_missing_hook(MissingHook hook)
{
    g_missing = hook;
}

Error import_any(const std::string& path, const std::uint8_t* data, std::size_t size, int axes, int flags, Model& out, std::string& message)
{
    if (axes < kAxesGltf || axes > kAxesZUpRightHanded)
    {
        message = "axes must be a GltfAxes value";
        return kInvalidArgument;
    }
    const FileReader reader = make_reader();
    std::vector<std::uint8_t> file;
    if (data == nullptr)
    {
        if (path.empty())
        {
            message = "empty path";
            return kInvalidArgument;
        }
        if (!read_any(nullptr, path, file))
        {
            message = "can't open " + path;
            return kFileNotFound;
        }
        data = file.data();
        size = file.size();
    }
    const std::string ext = lower_ext(path);
    Error e;
    try
    {
        if (ext == "fbx" || ext == "obj" || is_ufbx_data(data, size)) e = import_ufbx(path, data, size, reader, flags, out, message);
        else e = import_gltf(path, data, size, reader, flags, out, message);
        if (e == kOk) finalize(out, axes, flags);
    }
    catch (const std::bad_alloc&)
    {
        message = "out of memory";
        return kOutOfMemory;
    }
    catch (...)
    {
        message = "internal error while importing";
        return kInternal;
    }
    return e;
}

std::int32_t register_model(std::unique_ptr<Model> m)
{
    std::lock_guard<std::mutex> lock(g_mtx);
    if (g_models.size() >= 65536) return kTooManyOpen;
    if (g_next_model >= kPoseTag - 1) g_next_model = 0;
    std::int32_t id = ++g_next_model;
    while (g_models.count(id)) id = ++g_next_model;
    g_models[id] = std::move(m);
    return id;
}

std::int32_t load(const std::string& path, std::int32_t axes, std::int32_t flags)
{
    auto m = std::make_unique<Model>();
    std::string msg;
    const Error e = import_any(path, nullptr, 0, axes, flags, *m, msg);
    if (e != kOk)
    {
        set_error(e, msg);
        return e;
    }
    const std::int32_t id = register_model(std::move(m));
    if (id < 0) set_error(id, "too many models loaded (65536)");
    else set_error(kOk, "");
    return id;
}

std::int32_t load_memory(const std::uint8_t* data, std::size_t size, const std::string& name, std::int32_t axes, std::int32_t flags)
{
    if (data == nullptr || size == 0)
    {
        set_error(kInvalidArgument, "load_buffer: empty buffer");
        return kInvalidArgument;
    }
    auto m = std::make_unique<Model>();
    std::string msg;
    const Error e = import_any(name.empty() ? std::string("model.glb") : name, data, size, axes, flags, *m, msg);
    if (e != kOk)
    {
        set_error(e, msg);
        return e;
    }
    const std::int32_t id = register_model(std::move(m));
    if (id < 0) set_error(id, "too many models loaded (65536)");
    else set_error(kOk, "");
    return id;
}

std::int32_t destroy(std::int32_t model)
{
    std::lock_guard<std::mutex> lock(g_mtx);
    if (g_models.erase(model) == 0)
    {
        g_err_code = kInvalidHandle;
        g_err = "not a model handle";
        return kInvalidHandle;
    }
    for (auto it = g_poses.begin(); it != g_poses.end();)
    {
        if (it->second->model == model) it = g_poses.erase(it);
        else ++it;
    }
    return kOk;
}

void destroy_all()
{
    std::lock_guard<std::mutex> lock(g_mtx);
    g_poses.clear();
    g_models.clear();
}

bool is_valid(std::int32_t model)
{
    std::lock_guard<std::mutex> lock(g_mtx);
    return g_models.count(model) != 0;
}

std::int32_t model_count()
{
    std::lock_guard<std::mutex> lock(g_mtx);
    return static_cast<std::int32_t>(g_models.size());
}

Model* get(std::int32_t model)
{
    std::lock_guard<std::mutex> lock(g_mtx);
    const auto it = g_models.find(model);
    if (it == g_models.end())
    {
        g_err_code = kInvalidHandle;
        g_err = "not a model handle (" + std::to_string(model) + ")";
        return nullptr;
    }
    g_err_code = kOk;
    g_err.clear();
    return it->second.get();
}

std::int32_t pose_create(std::int32_t model)
{
    Model* m = get(model);
    if (m == nullptr) return kInvalidHandle;
    auto p = std::make_unique<Pose>();
    p->model = model;
    pose_reset(*m, *p);
    std::lock_guard<std::mutex> lock(g_mtx);
    if (g_poses.size() >= 65536)
    {
        g_err_code = kTooManyOpen;
        g_err = "too many poses (65536)";
        return kTooManyOpen;
    }
    if (g_next_pose >= 0x00FFFFFE) g_next_pose = 0;
    std::int32_t id = kPoseTag + (++g_next_pose);
    while (g_poses.count(id)) id = kPoseTag + (++g_next_pose);
    g_poses[id] = std::move(p);
    return id;
}

std::int32_t pose_destroy(std::int32_t pose)
{
    std::lock_guard<std::mutex> lock(g_mtx);
    if (g_poses.erase(pose) == 0)
    {
        g_err_code = kInvalidHandle;
        g_err = "not a pose handle";
        return kInvalidHandle;
    }
    return kOk;
}

Pose* get_pose(std::int32_t pose, Model** model)
{
    std::lock_guard<std::mutex> lock(g_mtx);
    const auto it = g_poses.find(pose);
    if (it == g_poses.end())
    {
        g_err_code = kInvalidHandle;
        g_err = "not a pose handle (" + std::to_string(pose) + ")";
        return nullptr;
    }
    const auto mit = g_models.find(it->second->model);
    if (mit == g_models.end())
    {
        g_err_code = kInvalidHandle;
        g_err = "the pose's model was destroyed";
        return nullptr;
    }
    if (model != nullptr) *model = mit->second.get();
    g_err_code = kOk;
    g_err.clear();
    return it->second.get();
}

} // namespace gltfx::api
