// GMglTF: the GML API (generated declarations in code_gen/native/GMglTFInternal_native.h) over the core in src/core.
//
// Models and poses live in the core's handle tables (src/core/gltfx_api.cpp). Every call runs on the calling (game)
// thread, except gltf_load_async: one worker thread imports the files in order and registers each model before its
// callback is queued (extgen's GMFunction delivers it on a later frame, on the game thread).
// WebAssembly (HTML5, tools/web) compiles this same file: there gltf_load_async downloads the files instead.
// No exception leaves this file: each entry point catches and turns it into GltfError.Internal / OutOfMemory.
#include "GMglTF_native.h"

#include "core/gltfx_ops.h"

#include <memory>
#include <new>
#include <string>

#if defined(__EMSCRIPTEN__)
#include <map>
#include <set>
#include <vector>
#else
#include <atomic>
#include <condition_variable>
#include <deque>
#include <mutex>
#include <thread>
#endif

using namespace gm::wire;
using namespace gm_structs;
using namespace gm_enums;
using namespace gltfx;

#if defined(__EMSCRIPTEN__)
// Implemented in tools/web/bridge.js. A GML buffer is a copy in WebAssembly's memory, so the page has to be told which
// bytes are read (before) and which were written (after).
extern "C" void gmgltf_reading(const void* p, int bytes);
extern "C" void gmgltf_written(const void* p, int bytes);
extern "C" void gmgltf_fetch(int request, const char* url); // downloads; answers with gmgltf_fetched, never at once
#endif

namespace
{

template <class T, class F>
T guard(T fallback, F&& f)
{
    try
    {
        return f();
    }
    catch (const std::bad_alloc&)
    {
        api::set_error(kOutOfMemory, "out of memory");
    }
    catch (...)
    {
        api::set_error(kInternal, "internal error");
    }
    return fallback;
}

std::string s(std::string_view v)
{
    return std::string(v.data(), v.size());
}

#if defined(__EMSCRIPTEN__)
void reading(const void* p, std::int64_t n)
{
    if (n > 0) gmgltf_reading(p, static_cast<int>(n));
}
void written(const void* p, std::int64_t n)
{
    if (n > 0) gmgltf_written(p, static_cast<int>(n));
}
#else
void reading(const void*, std::int64_t) {}
void written(const void*, std::int64_t) {}
#endif

// Writes into a GML buffer at offset: checks the offset and passes the room left as the capacity
template <class F>
std::int32_t write_into(const GMBuffer& buffer, std::int32_t offset, F&& f)
{
    if (buffer.data() == nullptr || offset < 0 || static_cast<std::uint64_t>(offset) > buffer.length())
    {
        api::set_error(kInvalidArgument, "bad buffer or offset");
        return kInvalidArgument;
    }
    std::uint8_t* out = static_cast<std::uint8_t*>(buffer.data()) + offset;
    const std::int64_t cap = static_cast<std::int64_t>(buffer.length()) - offset;
    const std::int64_t r = f(out, cap);
    written(out, r < cap ? r : cap);
    return static_cast<std::int32_t>(r > 0x7FFFFFFF ? 0x7FFFFFFF : r);
}

// Imports one file (from data, or by its path) into a registered model; errors end up in the result, never thrown
GltfLoadResult import_result(std::int32_t id, const std::string& path, const std::uint8_t* data, std::size_t size, std::int32_t axes, std::int32_t flags)
{
    GltfLoadResult res{};
    res.request = id;
    res.path = path;
    try
    {
        auto m = std::make_unique<Model>();
        std::string msg;
        const Error e = api::import_any(path, data, size, axes, flags, *m, msg);
        if (e == kOk)
        {
            res.model = api::register_model(std::move(m));
            res.error = res.model > 0 ? static_cast<std::int32_t>(kOk) : res.model;
            if (res.model <= 0) res.message = "too many models loaded (65536)";
        }
        else
        {
            res.model = e;
            res.error = e;
            res.message = msg;
        }
    }
    catch (const std::bad_alloc&)
    {
        res.model = res.error = kOutOfMemory;
        res.message = "out of memory";
    }
    catch (...)
    {
        res.model = res.error = kInternal;
        res.message = "internal error";
    }
    return res;
}

#if defined(__EMSCRIPTEN__)
// ------------------------------------------------------------------------------------------------------------------
// Async loader in a browser: no threads and no files. The page downloads the model; importing it tells which other
// files it needs (a .gltf's .bin and images, an .obj's .mtl...), they are downloaded too and it is imported again.
// ------------------------------------------------------------------------------------------------------------------
struct WebRequest
{
    std::string path;
    std::int32_t axes = 0, flags = 0;
    GMFunction callback = nullptr;
    std::map<std::string, std::vector<std::uint8_t>> files;
    std::set<std::string> asked;   // downloaded or failed: not asked for again
    std::set<std::string> missing; // wanted by the last import
    int pending = 0;
};

std::map<std::int32_t, WebRequest> g_requests;
std::int32_t g_next_request = 0;
WebRequest* g_importing = nullptr;

bool web_read(const std::string& path, std::vector<std::uint8_t>& out)
{
    if (g_importing == nullptr) return false;
    const auto it = g_importing->files.find(path);
    if (it == g_importing->files.end())
    {
        g_importing->missing.insert(path);
        return false;
    }
    out = it->second;
    return true;
}

void web_advance(std::int32_t id)
{
    const auto it = g_requests.find(id);
    if (it == g_requests.end()) return;
    WebRequest& rq = it->second;
    rq.missing.clear();
    g_importing = &rq;
    GltfLoadResult res = import_result(id, rq.path, nullptr, 0, rq.axes, rq.flags);
    g_importing = nullptr;
    std::vector<std::string> ask;
    for (const std::string& name : rq.missing)
        if (rq.asked.insert(name).second) ask.push_back(name);
    if (!ask.empty() && rq.asked.size() < 1000)
    {
        if (res.model > 0) api::destroy(res.model);
        rq.pending = static_cast<int>(ask.size());
        for (const std::string& name : ask) gmgltf_fetch(id, name.c_str());
        return;
    }
    if (rq.callback) rq.callback.call(res);
    g_requests.erase(it);
}

#else
// ------------------------------------------------------------------------------------------------------------------
// Async loader: one worker thread, requests in order
// ------------------------------------------------------------------------------------------------------------------
struct Request
{
    std::int32_t id = 0;
    std::string path;
    std::int32_t axes = 0, flags = 0;
    GMFunction callback = nullptr;
};

std::mutex g_q_mtx;
std::condition_variable g_q_cv;
std::deque<Request> g_queue;
std::thread g_worker;
bool g_worker_stop = false;
std::atomic<bool> g_silent{ false };
std::int32_t g_next_request = 0;

void worker_main()
{
    for (;;)
    {
        Request rq;
        {
            std::unique_lock<std::mutex> lock(g_q_mtx);
            g_q_cv.wait(lock, [] { return g_worker_stop || !g_queue.empty(); });
            if (g_worker_stop) return;
            rq = std::move(g_queue.front());
            g_queue.pop_front();
        }
        const GltfLoadResult res = import_result(rq.id, rq.path, nullptr, 0, rq.axes, rq.flags);
        if (rq.callback && !g_silent.load()) rq.callback.call(res);
    }
}

void worker_stop()
{
    {
        std::lock_guard<std::mutex> lock(g_q_mtx);
        g_worker_stop = true;
        g_queue.clear();
    }
    g_q_cv.notify_all();
    if (g_worker.joinable()) g_worker.join();
    std::lock_guard<std::mutex> lock(g_q_mtx);
    g_worker_stop = false;
}
#endif

} // namespace

#if defined(__EMSCRIPTEN__)
// The page's answer to gmgltf_fetch (size < 0: the download failed)
extern "C" __attribute__((used, visibility("default"))) void gmgltf_fetched(int id, const char* url, const std::uint8_t* data, int size)
{
    const auto it = g_requests.find(id);
    if (it == g_requests.end()) return; // gltf_destroy_all came first
    if (size >= 0) it->second.files[url] = std::vector<std::uint8_t>(data, data + size);
    if (--it->second.pending <= 0) web_advance(id);
}
#endif

// ------------------------------------------------------------------------------------------------------------------
// Version and errors
// ------------------------------------------------------------------------------------------------------------------

std::string gltf_get_version()
{
    return api::version_string();
}

std::int32_t gltf_last_error_code()
{
    return api::last_error_code();
}

std::string gltf_last_error()
{
    return api::last_error();
}

// ------------------------------------------------------------------------------------------------------------------
// Loading
// ------------------------------------------------------------------------------------------------------------------

std::int32_t gltf_load(std::string_view path, std::int32_t axes, std::int32_t flags)
{
    return guard<std::int32_t>(kInternal, [&] { return api::load(s(path), axes, flags); });
}

std::int32_t __gltf_load_buffer(GMBuffer buffer, std::int32_t offset, std::int32_t size, std::string_view name, std::int32_t axes, std::int32_t flags)
{
    return guard<std::int32_t>(kInternal, [&]() -> std::int32_t {
        if (buffer.data() == nullptr || offset < 0 || size <= 0 || static_cast<std::uint64_t>(offset) + static_cast<std::uint64_t>(size) > buffer.length())
        {
            api::set_error(kInvalidArgument, "gltf_load_buffer: offset / size outside the buffer");
            return kInvalidArgument;
        }
        reading(static_cast<const std::uint8_t*>(buffer.data()) + offset, size);
        return api::load_memory(static_cast<const std::uint8_t*>(buffer.data()) + offset, static_cast<std::size_t>(size), s(name), axes, flags);
    });
}

std::int32_t __gltf_load_async(std::string_view path, std::int32_t axes, std::int32_t flags, const GMFunction& callback)
{
    return guard<std::int32_t>(kInternal, [&]() -> std::int32_t {
#if defined(__EMSCRIPTEN__)
        api::set_missing_hook(web_read);
        if (g_next_request >= 0x7FFFFFF0) g_next_request = 0;
        const std::int32_t id = ++g_next_request;
        WebRequest& rq = g_requests[id];
        rq.path = s(path);
        rq.axes = axes;
        rq.flags = flags;
        rq.callback = callback;
        web_advance(id);
        api::set_error(kOk, "");
        return id;
#else
        Request rq;
        rq.path = s(path);
        rq.axes = axes;
        rq.flags = flags;
        rq.callback = callback;
        {
            std::lock_guard<std::mutex> lock(g_q_mtx);
            if (g_next_request >= 0x7FFFFFF0) g_next_request = 0;
            rq.id = ++g_next_request;
            g_silent = false;
            if (!g_worker.joinable()) g_worker = std::thread(worker_main);
            g_queue.push_back(rq);
        }
        g_q_cv.notify_one();
        api::set_error(kOk, "");
        return rq.id;
#endif
    });
}

std::int32_t gltf_destroy(std::int32_t model)
{
    return guard<std::int32_t>(kInternal, [&] { return api::destroy(model); });
}

void gltf_destroy_all()
{
    guard<int>(0, [&] {
#if defined(__EMSCRIPTEN__)
        g_requests.clear();
#else
        g_silent = true;
        worker_stop();
#endif
        api::destroy_all();
        api::file_clear();
        return 0;
    });
}

bool gltf_is_valid(std::int32_t model)
{
    return guard<bool>(false, [&] { return api::is_valid(model); });
}

std::int32_t gltf_model_count()
{
    return guard<std::int32_t>(0, [&] { return api::model_count(); });
}

std::int32_t __gltf_file_add(std::string_view name, GMBuffer buffer, std::int32_t offset, std::int32_t size)
{
    return guard<std::int32_t>(kInternal, [&]() -> std::int32_t {
        if (buffer.data() == nullptr || offset < 0 || size < 0 || static_cast<std::uint64_t>(offset) + static_cast<std::uint64_t>(size) > buffer.length())
        {
            api::set_error(kInvalidArgument, "gltf_file_add: offset / size outside the buffer");
            return kInvalidArgument;
        }
        reading(static_cast<const std::uint8_t*>(buffer.data()) + offset, size);
        return api::file_add(s(name), static_cast<const std::uint8_t*>(buffer.data()) + offset, static_cast<std::size_t>(size));
    });
}

std::int32_t gltf_file_remove(std::string_view name)
{
    return guard<std::int32_t>(kInternal, [&] { return api::file_remove(s(name)); });
}

void gltf_file_clear()
{
    guard<int>(0, [&] {
        api::file_clear();
        return 0;
    });
}

std::int32_t gltf_file_count()
{
    return guard<std::int32_t>(0, [&] { return api::file_count(); });
}

// ------------------------------------------------------------------------------------------------------------------
// Model information
// ------------------------------------------------------------------------------------------------------------------

std::string gltf_model_info_json(std::int32_t model)
{
    return guard<std::string>(std::string(), [&] { return ops::model_info_json(model); });
}

std::string gltf_get_format(std::int32_t model)
{
    return guard<std::string>(std::string(), [&] { return ops::get_format(model); });
}

double gltf_get_bounds(std::int32_t model, std::int32_t index)
{
    return guard<double>(0.0, [&] { return ops::get_bounds(model, index); });
}

std::int32_t gltf_scene_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::scene_count(model); });
}

std::int32_t gltf_scene_default(std::int32_t model)
{
    return guard<std::int32_t>(-1, [&] { return ops::scene_default(model); });
}

std::int32_t gltf_warning_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::warning_count(model); });
}

std::string gltf_warning(std::int32_t model, std::int32_t index)
{
    return guard<std::string>(std::string(), [&] { return ops::warning(model, index); });
}

// ------------------------------------------------------------------------------------------------------------------
// Meshes and vertices
// ------------------------------------------------------------------------------------------------------------------

std::int32_t gltf_mesh_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::mesh_count(model); });
}

std::string gltf_mesh_name(std::int32_t model, std::int32_t mesh)
{
    return guard<std::string>(std::string(), [&] { return ops::mesh_name(model, mesh); });
}

std::int32_t gltf_primitive_count(std::int32_t model, std::int32_t mesh)
{
    return guard<std::int32_t>(0, [&] { return ops::primitive_count(model, mesh); });
}

std::int32_t gltf_primitive_vertex_count(std::int32_t model, std::int32_t mesh, std::int32_t prim)
{
    return guard<std::int32_t>(0, [&] { return ops::primitive_vertex_count(model, mesh, prim); });
}

std::int32_t gltf_primitive_material(std::int32_t model, std::int32_t mesh, std::int32_t prim)
{
    return guard<std::int32_t>(-1, [&] { return ops::primitive_material(model, mesh, prim); });
}

bool gltf_primitive_has(std::int32_t model, std::int32_t mesh, std::int32_t prim, std::int32_t attribute)
{
    return guard<bool>(false, [&] { return ops::primitive_has(model, mesh, prim, attribute); });
}

std::int32_t gltf_primitive_target_count(std::int32_t model, std::int32_t mesh, std::int32_t prim)
{
    return guard<std::int32_t>(0, [&] { return ops::primitive_target_count(model, mesh, prim); });
}

std::int32_t gltf_vertex_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::vertex_count_total(model); });
}

std::int32_t gltf_vertex_stride(std::int32_t flags)
{
    return vertex_stride(flags);
}

std::int32_t __gltf_primitive_write(std::int32_t model, std::int32_t mesh, std::int32_t prim, std::int32_t flags, std::int32_t pose, std::int32_t node,
                                    bool bake, GMBuffer buffer, std::int32_t offset)
{
    return guard<std::int32_t>(kInternal, [&] {
        return write_into(buffer, offset, [&](std::uint8_t* out, std::int64_t cap) {
            return ops::primitive_write(model, mesh, prim, flags, pose, node, bake, out, cap);
        });
    });
}

// ------------------------------------------------------------------------------------------------------------------
// Nodes
// ------------------------------------------------------------------------------------------------------------------

std::int32_t gltf_node_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::node_count(model); });
}

std::string gltf_node_name(std::int32_t model, std::int32_t node)
{
    return guard<std::string>(std::string(), [&] { return ops::node_name(model, node); });
}

std::int32_t gltf_node_find(std::int32_t model, std::string_view name)
{
    return guard<std::int32_t>(-1, [&] { return ops::node_find(model, s(name)); });
}

std::int32_t gltf_node_parent(std::int32_t model, std::int32_t node)
{
    return guard<std::int32_t>(-1, [&] { return ops::node_parent(model, node); });
}

std::int32_t gltf_node_child_count(std::int32_t model, std::int32_t node)
{
    return guard<std::int32_t>(0, [&] { return ops::node_child_count(model, node); });
}

std::int32_t gltf_node_child(std::int32_t model, std::int32_t node, std::int32_t index)
{
    return guard<std::int32_t>(-1, [&] { return ops::node_child(model, node, index); });
}

std::int32_t gltf_node_mesh(std::int32_t model, std::int32_t node)
{
    return guard<std::int32_t>(-1, [&] { return ops::node_mesh(model, node); });
}

std::int32_t gltf_node_skin(std::int32_t model, std::int32_t node)
{
    return guard<std::int32_t>(-1, [&] { return ops::node_skin(model, node); });
}

std::int32_t gltf_node_camera(std::int32_t model, std::int32_t node)
{
    return guard<std::int32_t>(-1, [&] { return ops::node_camera(model, node); });
}

std::int32_t gltf_node_light(std::int32_t model, std::int32_t node)
{
    return guard<std::int32_t>(-1, [&] { return ops::node_light(model, node); });
}

double gltf_node_world(std::int32_t model, std::int32_t node, std::int32_t element)
{
    return guard<double>(0.0, [&] { return ops::node_world(model, node, element); });
}

// ------------------------------------------------------------------------------------------------------------------
// Materials, textures, images
// ------------------------------------------------------------------------------------------------------------------

std::int32_t gltf_material_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::material_count(model); });
}

std::string gltf_material_name(std::int32_t model, std::int32_t material)
{
    return guard<std::string>(std::string(), [&] { return ops::material_name(model, material); });
}

std::int32_t gltf_texture_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::texture_count(model); });
}

std::int32_t gltf_texture_image(std::int32_t model, std::int32_t texture)
{
    return guard<std::int32_t>(-1, [&] { return ops::texture_image(model, texture); });
}

std::int32_t gltf_image_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::image_count(model); });
}

std::string gltf_image_mime(std::int32_t model, std::int32_t image)
{
    return guard<std::string>(std::string(), [&] { return ops::image_mime(model, image); });
}

std::string gltf_image_path(std::int32_t model, std::int32_t image)
{
    return guard<std::string>(std::string(), [&] { return ops::image_path(model, image); });
}

std::int32_t gltf_image_size(std::int32_t model, std::int32_t image)
{
    return guard<std::int32_t>(0, [&] { return ops::image_size(model, image); });
}

std::int32_t gltf_image_save(std::int32_t model, std::int32_t image, std::string_view path)
{
    return guard<std::int32_t>(kInternal, [&] { return ops::image_save(model, image, s(path)); });
}

std::int32_t __gltf_image_write(std::int32_t model, std::int32_t image, GMBuffer buffer, std::int32_t offset)
{
    return guard<std::int32_t>(kInternal, [&] {
        return write_into(buffer, offset, [&](std::uint8_t* out, std::int64_t cap) { return ops::image_write(model, image, out, cap); });
    });
}

// ------------------------------------------------------------------------------------------------------------------
// Skins, animations, cameras, lights
// ------------------------------------------------------------------------------------------------------------------

std::int32_t gltf_skin_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::skin_count(model); });
}

std::int32_t gltf_skin_joint_count(std::int32_t model, std::int32_t skin)
{
    return guard<std::int32_t>(0, [&] { return ops::skin_joint_count(model, skin); });
}

std::int32_t gltf_skin_joint(std::int32_t model, std::int32_t skin, std::int32_t index)
{
    return guard<std::int32_t>(-1, [&] { return ops::skin_joint(model, skin, index); });
}

std::int32_t gltf_animation_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::animation_count(model); });
}

std::string gltf_animation_name(std::int32_t model, std::int32_t anim)
{
    return guard<std::string>(std::string(), [&] { return ops::animation_name(model, anim); });
}

double gltf_animation_duration(std::int32_t model, std::int32_t anim)
{
    return guard<double>(0.0, [&] { return ops::animation_duration(model, anim); });
}

std::int32_t gltf_animation_find(std::int32_t model, std::string_view name)
{
    return guard<std::int32_t>(-1, [&] { return ops::animation_find(model, s(name)); });
}

std::int32_t gltf_camera_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::camera_count(model); });
}

std::int32_t gltf_light_count(std::int32_t model)
{
    return guard<std::int32_t>(0, [&] { return ops::light_count(model); });
}

// ------------------------------------------------------------------------------------------------------------------
// Poses
// ------------------------------------------------------------------------------------------------------------------

std::int32_t gltf_pose_create(std::int32_t model)
{
    return guard<std::int32_t>(kInternal, [&] { return api::pose_create(model); });
}

std::int32_t gltf_pose_destroy(std::int32_t pose)
{
    return guard<std::int32_t>(kInternal, [&] { return api::pose_destroy(pose); });
}

std::int32_t gltf_pose_reset(std::int32_t pose)
{
    return guard<std::int32_t>(kInternal, [&] { return ops::pose_reset(pose); });
}

std::int32_t gltf_pose_apply(std::int32_t pose, std::int32_t anim, double time, double weight, bool loop)
{
    return guard<std::int32_t>(kInternal, [&] { return ops::pose_apply(pose, anim, time, weight, loop); });
}

std::int32_t gltf_pose_blend(std::int32_t pose, std::int32_t anim_a, double time_a, std::int32_t anim_b, double time_b, double blend, bool loop)
{
    return guard<std::int32_t>(kInternal, [&] { return ops::pose_blend(pose, anim_a, time_a, anim_b, time_b, blend, loop); });
}

std::int32_t gltf_pose_set_translation(std::int32_t pose, std::int32_t node, double x, double y, double z)
{
    return guard<std::int32_t>(kInternal, [&] { return ops::pose_set_translation(pose, node, x, y, z); });
}

std::int32_t gltf_pose_set_rotation(std::int32_t pose, std::int32_t node, double x, double y, double z, double w)
{
    return guard<std::int32_t>(kInternal, [&] { return ops::pose_set_rotation(pose, node, x, y, z, w); });
}

std::int32_t gltf_pose_set_scale(std::int32_t pose, std::int32_t node, double x, double y, double z)
{
    return guard<std::int32_t>(kInternal, [&] { return ops::pose_set_scale(pose, node, x, y, z); });
}

std::int32_t gltf_pose_set_weight(std::int32_t pose, std::int32_t node, std::int32_t index, double value)
{
    return guard<std::int32_t>(kInternal, [&] { return ops::pose_set_weight(pose, node, index, value); });
}

double gltf_pose_get_weight(std::int32_t pose, std::int32_t node, std::int32_t index)
{
    return guard<double>(0.0, [&] { return ops::pose_get_weight(pose, node, index); });
}

double gltf_pose_node_world(std::int32_t pose, std::int32_t node, std::int32_t element)
{
    return guard<double>(0.0, [&] { return ops::pose_node_world(pose, node, element); });
}

std::int32_t gltf_pose_model(std::int32_t pose)
{
    return guard<std::int32_t>(kInternal, [&] { return ops::pose_model(pose); });
}

std::int32_t __gltf_pose_set_rotations(std::int32_t pose, GMBuffer buffer, std::int32_t offset, std::int32_t count)
{
    return guard<std::int32_t>(kInternal, [&] {
        if (buffer.data() == nullptr || offset < 0 || static_cast<std::uint64_t>(offset) > buffer.length())
        {
            api::set_error(kInvalidArgument, "bad buffer or offset");
            return static_cast<std::int32_t>(kInvalidArgument);
        }
        const std::uint8_t* data = static_cast<const std::uint8_t*>(buffer.data()) + offset;
        const std::int64_t size = static_cast<std::int64_t>(buffer.length()) - offset;
        reading(data, std::min<std::int64_t>(size, static_cast<std::int64_t>(count) * 20));
        return ops::pose_set_rotations(pose, data, size, count);
    });
}

std::int32_t __gltf_pose_write_skin(std::int32_t pose, std::int32_t skin, std::int32_t layout, GMBuffer buffer, std::int32_t offset)
{
    return guard<std::int32_t>(kInternal, [&] {
        return write_into(buffer, offset, [&](std::uint8_t* out, std::int64_t cap) { return ops::pose_write_skin(pose, skin, layout, out, cap); });
    });
}

std::int32_t __gltf_pose_write_nodes(std::int32_t pose, GMBuffer buffer, std::int32_t offset)
{
    return guard<std::int32_t>(kInternal, [&] {
        return write_into(buffer, offset, [&](std::uint8_t* out, std::int64_t cap) { return ops::pose_write_nodes(pose, out, cap); });
    });
}
