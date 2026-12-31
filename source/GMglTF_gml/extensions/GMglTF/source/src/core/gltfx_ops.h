// GMglTF: every GML-facing operation, written once over the core API and called by the native glue
// (src/native/GMglTF_native.cpp) and the WebAssembly exports (web/gltfx_wasm.cpp). Names follow the GML functions
// without the gltf_ prefix. Getters on a bad handle or index return 0 / -1 / "" and set the last error.
#pragma once

#include "gltfx_api.h"

namespace gltfx::ops
{

// info
std::string model_info_json(std::int32_t model);
std::string get_format(std::int32_t model);
double get_bounds(std::int32_t model, std::int32_t index);
std::int32_t scene_count(std::int32_t model);
std::int32_t scene_default(std::int32_t model);
std::int32_t warning_count(std::int32_t model);
std::string warning(std::int32_t model, std::int32_t index);

// meshes
std::int32_t mesh_count(std::int32_t model);
std::string mesh_name(std::int32_t model, std::int32_t mesh);
std::int32_t primitive_count(std::int32_t model, std::int32_t mesh);
std::int32_t primitive_vertex_count(std::int32_t model, std::int32_t mesh, std::int32_t prim);
std::int32_t primitive_material(std::int32_t model, std::int32_t mesh, std::int32_t prim);
bool primitive_has(std::int32_t model, std::int32_t mesh, std::int32_t prim, std::int32_t attribute);
std::int32_t primitive_target_count(std::int32_t model, std::int32_t mesh, std::int32_t prim);
std::int32_t vertex_count_total(std::int32_t model);
// bytes written (>= 0) or a negative error. out == nullptr: returns the size needed.
std::int64_t primitive_write(std::int32_t model, std::int32_t mesh, std::int32_t prim, std::int32_t flags, std::int32_t pose,
                             std::int32_t node, bool bake_transform, std::uint8_t* out, std::int64_t capacity);

// nodes
std::int32_t node_count(std::int32_t model);
std::string node_name(std::int32_t model, std::int32_t node);
std::int32_t node_find(std::int32_t model, const std::string& name);
std::int32_t node_parent(std::int32_t model, std::int32_t node);
std::int32_t node_child_count(std::int32_t model, std::int32_t node);
std::int32_t node_child(std::int32_t model, std::int32_t node, std::int32_t index);
std::int32_t node_mesh(std::int32_t model, std::int32_t node);
std::int32_t node_skin(std::int32_t model, std::int32_t node);
std::int32_t node_camera(std::int32_t model, std::int32_t node);
std::int32_t node_light(std::int32_t model, std::int32_t node);
double node_world(std::int32_t model, std::int32_t node, std::int32_t element); // rest pose

// materials, textures, images
std::int32_t material_count(std::int32_t model);
std::string material_name(std::int32_t model, std::int32_t material);
std::int32_t texture_count(std::int32_t model);
std::int32_t texture_image(std::int32_t model, std::int32_t texture);
std::int32_t image_count(std::int32_t model);
std::string image_mime(std::int32_t model, std::int32_t image);
std::string image_path(std::int32_t model, std::int32_t image);
std::int32_t image_size(std::int32_t model, std::int32_t image);
std::int64_t image_write(std::int32_t model, std::int32_t image, std::uint8_t* out, std::int64_t capacity);
const std::vector<std::uint8_t>* image_data(std::int32_t model, std::int32_t image);
std::int32_t image_save(std::int32_t model, std::int32_t image, const std::string& path);

// skins, animations, cameras, lights
std::int32_t skin_count(std::int32_t model);
std::int32_t skin_joint_count(std::int32_t model, std::int32_t skin);
std::int32_t skin_joint(std::int32_t model, std::int32_t skin, std::int32_t index);
std::int32_t animation_count(std::int32_t model);
std::string animation_name(std::int32_t model, std::int32_t anim);
double animation_duration(std::int32_t model, std::int32_t anim);
std::int32_t animation_find(std::int32_t model, const std::string& name);
std::int32_t camera_count(std::int32_t model);
std::int32_t light_count(std::int32_t model);

// poses
std::int32_t pose_reset(std::int32_t pose);
std::int32_t pose_apply(std::int32_t pose, std::int32_t anim, double time, double weight, bool loop);
std::int32_t pose_blend(std::int32_t pose, std::int32_t anim_a, double time_a, std::int32_t anim_b, double time_b, double blend, bool loop);
std::int32_t pose_set_translation(std::int32_t pose, std::int32_t node, double x, double y, double z);
std::int32_t pose_set_rotation(std::int32_t pose, std::int32_t node, double x, double y, double z, double w);
// count records of 20 bytes: int32 node, float x, y, z, w. All or nothing: a bad node changes no rotation
std::int32_t pose_set_rotations(std::int32_t pose, const std::uint8_t* data, std::int64_t size, std::int32_t count);
std::int32_t pose_set_scale(std::int32_t pose, std::int32_t node, double x, double y, double z);
std::int32_t pose_set_weight(std::int32_t pose, std::int32_t node, std::int32_t index, double value);
double pose_get_weight(std::int32_t pose, std::int32_t node, std::int32_t index);
double pose_node_world(std::int32_t pose, std::int32_t node, std::int32_t element);
std::int32_t pose_model(std::int32_t pose);
std::int64_t pose_write_skin(std::int32_t pose, std::int32_t skin, std::int32_t layout, std::uint8_t* out, std::int64_t capacity);
std::int64_t pose_write_nodes(std::int32_t pose, std::uint8_t* out, std::int64_t capacity);

} // namespace gltfx::ops
