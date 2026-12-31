// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class GltfError : std::int32_t
    {
        Ok = 0,
        InvalidHandle = -1,
        InvalidArgument = -2,
        FileNotFound = -3,
        InvalidFile = -4,
        UnsupportedFormat = -5,
        MissingData = -6,
        OutOfRange = -7,
        BufferTooSmall = -8,
        OutOfMemory = -9,
        TooManyOpen = -10,
        NotReady = -11,
        Busy = -12,
        Internal = -13
    };

    enum class GltfAxes : std::int32_t
    {
        Gltf = 0,
        YUpLeftHanded = 1,
        ZUpLeftHanded = 2,
        ZUpRightHanded = 3
    };

    enum class GltfLoad : std::int32_t
    {
        Default = 0,
        GenerateTangents = 1,
        FlipV = 2,
        NoImages = 4
    };

    enum class GltfVertex : std::int32_t
    {
        Position = 1,
        Normal = 2,
        Colour = 4,
        Texcoord = 8,
        Tangent = 16,
        Texcoord2 = 32,
        Joints = 64,
        Weights = 128,
        Basic = 15,
        Skinned = 207,
        All = 255
    };

    enum class GltfMatrixLayout : std::int32_t
    {
        Mat4 = 0,
        Mat3x4 = 1
    };

}


namespace gm_structs
{
    struct GltfLoadResult;

    struct GltfLoadResult
    {
        std::int32_t request;
        std::int32_t model;
        std::int32_t error;
        std::string message;
        std::string path;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::GltfLoadResult>(gm::byteio::IByteWriter& _buf, const gm_structs::GltfLoadResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.request);
        gm::wire::codec::writeValue(_buf, obj.model);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.message);
        gm::wire::codec::writeValue(_buf, obj.path);
    }

    template<>
    inline gm_structs::GltfLoadResult readValue<gm_structs::GltfLoadResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::GltfLoadResult obj;
        obj.request = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.model = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        obj.path = gm::wire::codec::readValue<std::string>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::GltfLoadResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

}

std::string gltf_get_version();
std::int32_t gltf_last_error_code();
std::string gltf_last_error();
std::int32_t gltf_load(std::string_view path, std::int32_t axes, std::int32_t flags);
std::int32_t __gltf_load_buffer(gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size, std::string_view name, std::int32_t axes, std::int32_t flags);
std::int32_t __gltf_load_async(std::string_view path, std::int32_t axes, std::int32_t flags, const gm::wire::GMFunction& callback);
std::int32_t gltf_destroy(std::int32_t model);
void gltf_destroy_all();
bool gltf_is_valid(std::int32_t model);
std::int32_t gltf_model_count();
std::int32_t __gltf_file_add(std::string_view name, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size);
std::int32_t gltf_file_remove(std::string_view name);
void gltf_file_clear();
std::int32_t gltf_file_count();
std::string gltf_model_info_json(std::int32_t model);
std::string gltf_get_format(std::int32_t model);
double gltf_get_bounds(std::int32_t model, std::int32_t index);
std::int32_t gltf_scene_count(std::int32_t model);
std::int32_t gltf_scene_default(std::int32_t model);
std::int32_t gltf_warning_count(std::int32_t model);
std::string gltf_warning(std::int32_t model, std::int32_t index);
std::int32_t gltf_mesh_count(std::int32_t model);
std::string gltf_mesh_name(std::int32_t model, std::int32_t mesh);
std::int32_t gltf_primitive_count(std::int32_t model, std::int32_t mesh);
std::int32_t gltf_primitive_vertex_count(std::int32_t model, std::int32_t mesh, std::int32_t prim);
std::int32_t gltf_primitive_material(std::int32_t model, std::int32_t mesh, std::int32_t prim);
bool gltf_primitive_has(std::int32_t model, std::int32_t mesh, std::int32_t prim, std::int32_t attribute);
std::int32_t gltf_primitive_target_count(std::int32_t model, std::int32_t mesh, std::int32_t prim);
std::int32_t gltf_vertex_count(std::int32_t model);
std::int32_t gltf_vertex_stride(std::int32_t flags);
std::int32_t __gltf_primitive_write(std::int32_t model, std::int32_t mesh, std::int32_t prim, std::int32_t flags, std::int32_t pose, std::int32_t node, bool bake, gm::wire::GMBuffer buffer, std::int32_t offset);
std::int32_t gltf_node_count(std::int32_t model);
std::string gltf_node_name(std::int32_t model, std::int32_t node);
std::int32_t gltf_node_find(std::int32_t model, std::string_view name);
std::int32_t gltf_node_parent(std::int32_t model, std::int32_t node);
std::int32_t gltf_node_child_count(std::int32_t model, std::int32_t node);
std::int32_t gltf_node_child(std::int32_t model, std::int32_t node, std::int32_t index);
std::int32_t gltf_node_mesh(std::int32_t model, std::int32_t node);
std::int32_t gltf_node_skin(std::int32_t model, std::int32_t node);
std::int32_t gltf_node_camera(std::int32_t model, std::int32_t node);
std::int32_t gltf_node_light(std::int32_t model, std::int32_t node);
double gltf_node_world(std::int32_t model, std::int32_t node, std::int32_t element);
std::int32_t gltf_material_count(std::int32_t model);
std::string gltf_material_name(std::int32_t model, std::int32_t material);
std::int32_t gltf_texture_count(std::int32_t model);
std::int32_t gltf_texture_image(std::int32_t model, std::int32_t texture);
std::int32_t gltf_image_count(std::int32_t model);
std::string gltf_image_mime(std::int32_t model, std::int32_t image);
std::string gltf_image_path(std::int32_t model, std::int32_t image);
std::int32_t gltf_image_size(std::int32_t model, std::int32_t image);
std::int32_t gltf_image_save(std::int32_t model, std::int32_t image, std::string_view path);
std::int32_t __gltf_image_write(std::int32_t model, std::int32_t image, gm::wire::GMBuffer buffer, std::int32_t offset);
std::int32_t gltf_skin_count(std::int32_t model);
std::int32_t gltf_skin_joint_count(std::int32_t model, std::int32_t skin);
std::int32_t gltf_skin_joint(std::int32_t model, std::int32_t skin, std::int32_t index);
std::int32_t gltf_animation_count(std::int32_t model);
std::string gltf_animation_name(std::int32_t model, std::int32_t anim);
double gltf_animation_duration(std::int32_t model, std::int32_t anim);
std::int32_t gltf_animation_find(std::int32_t model, std::string_view name);
std::int32_t gltf_camera_count(std::int32_t model);
std::int32_t gltf_light_count(std::int32_t model);
std::int32_t gltf_pose_create(std::int32_t model);
std::int32_t gltf_pose_destroy(std::int32_t pose);
std::int32_t gltf_pose_reset(std::int32_t pose);
std::int32_t gltf_pose_apply(std::int32_t pose, std::int32_t anim, double time, double weight, bool loop);
std::int32_t gltf_pose_blend(std::int32_t pose, std::int32_t anim_a, double time_a, std::int32_t anim_b, double time_b, double blend, bool loop);
std::int32_t gltf_pose_set_translation(std::int32_t pose, std::int32_t node, double x, double y, double z);
std::int32_t gltf_pose_set_rotation(std::int32_t pose, std::int32_t node, double x, double y, double z, double w);
std::int32_t gltf_pose_set_scale(std::int32_t pose, std::int32_t node, double x, double y, double z);
std::int32_t gltf_pose_set_weight(std::int32_t pose, std::int32_t node, std::int32_t index, double value);
double gltf_pose_get_weight(std::int32_t pose, std::int32_t node, std::int32_t index);
double gltf_pose_node_world(std::int32_t pose, std::int32_t node, std::int32_t element);
std::int32_t gltf_pose_model(std::int32_t pose);
std::int32_t __gltf_pose_set_rotations(std::int32_t pose, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t count);
std::int32_t __gltf_pose_write_skin(std::int32_t pose, std::int32_t skin, std::int32_t layout, gm::wire::GMBuffer buffer, std::int32_t offset);
std::int32_t __gltf_pose_write_nodes(std::int32_t pose, gm::wire::GMBuffer buffer, std::int32_t offset);
