// GMglTF core API: models and poses behind integer handles, the last error, memory files.
// The native extension (src/native) and the WebAssembly module (tools/web) are thin layers over these functions, so every
// platform runs the same code. All functions are meant to be called from one thread (the game's), except load_file()
// and load_memory() with register_model = false, which the native async loader runs on its worker thread.
#pragma once

#include "gltfx_model.h"

#include <memory>

namespace gltfx::api
{

constexpr const char* kVersion = "1.0.0";
constexpr std::int32_t kPoseTag = 0x01000000; // pose handles are 0x01000001, 0x01000002...

// ---- errors ----
void set_error(std::int32_t code, const std::string& message);
std::int32_t last_error_code();
const std::string& last_error();
std::string version_string();

// ---- memory files (for Android's APK files, HTML5, downloads) ----
std::int32_t file_add(const std::string& name, const std::uint8_t* data, std::size_t size);
std::int32_t file_remove(const std::string& name);
void file_clear();
std::int32_t file_count();
// The reader used by every load: memory files first, then the file system (native only)
FileReader make_reader();
void set_fs_enabled(bool enabled); // the web build has no file system
// Without a file system: asked for every file that is not a memory file (the web loader notes it down to download it)
using MissingHook = bool (*)(const std::string& path, std::vector<std::uint8_t>& out);
void set_missing_hook(MissingHook hook);

// ---- models ----
// Import into a new Model without registering it (thread-safe). Returns kOk or an error with message.
Error import_any(const std::string& path, const std::uint8_t* data, std::size_t size, int axes, int flags, Model& out, std::string& message);
std::int32_t register_model(std::unique_ptr<Model> m); // handle (> 0) or kTooManyOpen
std::int32_t load(const std::string& path, std::int32_t axes, std::int32_t flags);
std::int32_t load_memory(const std::uint8_t* data, std::size_t size, const std::string& name, std::int32_t axes, std::int32_t flags);
std::int32_t destroy(std::int32_t model);
void destroy_all();
bool is_valid(std::int32_t model);
std::int32_t model_count();
Model* get(std::int32_t model); // nullptr + InvalidHandle error

// ---- poses ----
std::int32_t pose_create(std::int32_t model);
std::int32_t pose_destroy(std::int32_t pose);
Pose* get_pose(std::int32_t pose, Model** model); // nullptr + error when the pose or its model is gone

} // namespace gltfx::api
