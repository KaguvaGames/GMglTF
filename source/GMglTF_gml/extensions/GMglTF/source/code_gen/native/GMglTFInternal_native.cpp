// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMglTFInternal_native.h"
#include "GMglTFInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMglTF_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

static std::queue<gm::wire::GMBuffer> __buffer_queue;

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMglTF_queue_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::wire::GMBuffer __buff{__arg_buffer, static_cast<uint64_t>(__arg_buffer_length)};
    __buffer_queue.push(__buff);

    return 1.0;
}

GMEXPORT char* __EXT_NATIVE__gltf_get_version()
{
    static std::string __result;
    __result = gltf_get_version();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__gltf_last_error_code()
{
    auto&& __result = gltf_last_error_code();
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__gltf_last_error()
{
    static std::string __result;
    __result = gltf_last_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__gltf_load(char* path, double axes, double flags)
{
    auto&& __result = gltf_load(path, static_cast<std::int32_t>(axes), static_cast<std::int32_t>(flags));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____gltf_load_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: name, type: String
    std::string_view name = gm::wire::codec::readValue<std::string_view>(__br);

    // field: axes, type: Int32
    std::int32_t axes = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: flags, type: Int32
    std::int32_t flags = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __gltf_load_buffer(buffer, offset, size, name, axes, flags);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____gltf_load_async(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: path, type: String
    std::string_view path = gm::wire::codec::readValue<std::string_view>(__br);

    // field: axes, type: Int32
    std::int32_t axes = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: flags, type: Int32
    std::int32_t flags = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = __gltf_load_async(path, axes, flags, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_destroy(double model)
{
    auto&& __result = gltf_destroy(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_destroy_all()
{
    gltf_destroy_all();
    return 0;
}

GMEXPORT double __EXT_NATIVE__gltf_is_valid(double model)
{
    auto&& __result = gltf_is_valid(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_model_count()
{
    auto&& __result = gltf_model_count();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____gltf_file_add(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: name, type: String
    std::string_view name = gm::wire::codec::readValue<std::string_view>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __gltf_file_add(name, buffer, offset, size);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_file_remove(char* name)
{
    auto&& __result = gltf_file_remove(name);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_file_clear()
{
    gltf_file_clear();
    return 0;
}

GMEXPORT double __EXT_NATIVE__gltf_file_count()
{
    auto&& __result = gltf_file_count();
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__gltf_model_info_json(double model)
{
    static std::string __result;
    __result = gltf_model_info_json(static_cast<std::int32_t>(model));
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__gltf_get_format(double model)
{
    static std::string __result;
    __result = gltf_get_format(static_cast<std::int32_t>(model));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__gltf_get_bounds(double model, double index)
{
    auto&& __result = gltf_get_bounds(static_cast<std::int32_t>(model), static_cast<std::int32_t>(index));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_scene_count(double model)
{
    auto&& __result = gltf_scene_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_scene_default(double model)
{
    auto&& __result = gltf_scene_default(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_warning_count(double model)
{
    auto&& __result = gltf_warning_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__gltf_warning(double model, double index)
{
    static std::string __result;
    __result = gltf_warning(static_cast<std::int32_t>(model), static_cast<std::int32_t>(index));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__gltf_mesh_count(double model)
{
    auto&& __result = gltf_mesh_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__gltf_mesh_name(double model, double mesh)
{
    static std::string __result;
    __result = gltf_mesh_name(static_cast<std::int32_t>(model), static_cast<std::int32_t>(mesh));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__gltf_primitive_count(double model, double mesh)
{
    auto&& __result = gltf_primitive_count(static_cast<std::int32_t>(model), static_cast<std::int32_t>(mesh));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_primitive_vertex_count(double model, double mesh, double prim)
{
    auto&& __result = gltf_primitive_vertex_count(static_cast<std::int32_t>(model), static_cast<std::int32_t>(mesh), static_cast<std::int32_t>(prim));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_primitive_material(double model, double mesh, double prim)
{
    auto&& __result = gltf_primitive_material(static_cast<std::int32_t>(model), static_cast<std::int32_t>(mesh), static_cast<std::int32_t>(prim));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_primitive_has(double model, double mesh, double prim, double attribute)
{
    auto&& __result = gltf_primitive_has(static_cast<std::int32_t>(model), static_cast<std::int32_t>(mesh), static_cast<std::int32_t>(prim), static_cast<std::int32_t>(attribute));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_primitive_target_count(double model, double mesh, double prim)
{
    auto&& __result = gltf_primitive_target_count(static_cast<std::int32_t>(model), static_cast<std::int32_t>(mesh), static_cast<std::int32_t>(prim));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_vertex_count(double model)
{
    auto&& __result = gltf_vertex_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_vertex_stride(double flags)
{
    auto&& __result = gltf_vertex_stride(static_cast<std::int32_t>(flags));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____gltf_primitive_write(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: model, type: Int32
    std::int32_t model = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: mesh, type: Int32
    std::int32_t mesh = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: prim, type: Int32
    std::int32_t prim = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: flags, type: Int32
    std::int32_t flags = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: pose, type: Int32
    std::int32_t pose = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: node, type: Int32
    std::int32_t node = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: bake, type: Bool
    bool bake = gm::wire::codec::readValue<bool>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __gltf_primitive_write(model, mesh, prim, flags, pose, node, bake, buffer, offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_node_count(double model)
{
    auto&& __result = gltf_node_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__gltf_node_name(double model, double node)
{
    static std::string __result;
    __result = gltf_node_name(static_cast<std::int32_t>(model), static_cast<std::int32_t>(node));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__gltf_node_find(double model, char* name)
{
    auto&& __result = gltf_node_find(static_cast<std::int32_t>(model), name);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_node_parent(double model, double node)
{
    auto&& __result = gltf_node_parent(static_cast<std::int32_t>(model), static_cast<std::int32_t>(node));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_node_child_count(double model, double node)
{
    auto&& __result = gltf_node_child_count(static_cast<std::int32_t>(model), static_cast<std::int32_t>(node));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_node_child(double model, double node, double index)
{
    auto&& __result = gltf_node_child(static_cast<std::int32_t>(model), static_cast<std::int32_t>(node), static_cast<std::int32_t>(index));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_node_mesh(double model, double node)
{
    auto&& __result = gltf_node_mesh(static_cast<std::int32_t>(model), static_cast<std::int32_t>(node));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_node_skin(double model, double node)
{
    auto&& __result = gltf_node_skin(static_cast<std::int32_t>(model), static_cast<std::int32_t>(node));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_node_camera(double model, double node)
{
    auto&& __result = gltf_node_camera(static_cast<std::int32_t>(model), static_cast<std::int32_t>(node));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_node_light(double model, double node)
{
    auto&& __result = gltf_node_light(static_cast<std::int32_t>(model), static_cast<std::int32_t>(node));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_node_world(double model, double node, double element)
{
    auto&& __result = gltf_node_world(static_cast<std::int32_t>(model), static_cast<std::int32_t>(node), static_cast<std::int32_t>(element));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_material_count(double model)
{
    auto&& __result = gltf_material_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__gltf_material_name(double model, double material)
{
    static std::string __result;
    __result = gltf_material_name(static_cast<std::int32_t>(model), static_cast<std::int32_t>(material));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__gltf_texture_count(double model)
{
    auto&& __result = gltf_texture_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_texture_image(double model, double texture)
{
    auto&& __result = gltf_texture_image(static_cast<std::int32_t>(model), static_cast<std::int32_t>(texture));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_image_count(double model)
{
    auto&& __result = gltf_image_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__gltf_image_mime(double model, double image)
{
    static std::string __result;
    __result = gltf_image_mime(static_cast<std::int32_t>(model), static_cast<std::int32_t>(image));
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__gltf_image_path(double model, double image)
{
    static std::string __result;
    __result = gltf_image_path(static_cast<std::int32_t>(model), static_cast<std::int32_t>(image));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__gltf_image_size(double model, double image)
{
    auto&& __result = gltf_image_size(static_cast<std::int32_t>(model), static_cast<std::int32_t>(image));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_image_save(double model, double image, char* path)
{
    auto&& __result = gltf_image_save(static_cast<std::int32_t>(model), static_cast<std::int32_t>(image), path);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____gltf_image_write(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: model, type: Int32
    std::int32_t model = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: image, type: Int32
    std::int32_t image = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __gltf_image_write(model, image, buffer, offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_skin_count(double model)
{
    auto&& __result = gltf_skin_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_skin_joint_count(double model, double skin)
{
    auto&& __result = gltf_skin_joint_count(static_cast<std::int32_t>(model), static_cast<std::int32_t>(skin));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_skin_joint(double model, double skin, double index)
{
    auto&& __result = gltf_skin_joint(static_cast<std::int32_t>(model), static_cast<std::int32_t>(skin), static_cast<std::int32_t>(index));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_animation_count(double model)
{
    auto&& __result = gltf_animation_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__gltf_animation_name(double model, double anim)
{
    static std::string __result;
    __result = gltf_animation_name(static_cast<std::int32_t>(model), static_cast<std::int32_t>(anim));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__gltf_animation_duration(double model, double anim)
{
    auto&& __result = gltf_animation_duration(static_cast<std::int32_t>(model), static_cast<std::int32_t>(anim));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_animation_find(double model, char* name)
{
    auto&& __result = gltf_animation_find(static_cast<std::int32_t>(model), name);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_camera_count(double model)
{
    auto&& __result = gltf_camera_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_light_count(double model)
{
    auto&& __result = gltf_light_count(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_create(double model)
{
    auto&& __result = gltf_pose_create(static_cast<std::int32_t>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_destroy(double pose)
{
    auto&& __result = gltf_pose_destroy(static_cast<std::int32_t>(pose));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_reset(double pose)
{
    auto&& __result = gltf_pose_reset(static_cast<std::int32_t>(pose));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_apply(double pose, double anim, double time, double weight, double loop)
{
    auto&& __result = gltf_pose_apply(static_cast<std::int32_t>(pose), static_cast<std::int32_t>(anim), static_cast<double>(time), static_cast<double>(weight), static_cast<bool>(loop));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_blend(double pose, double anim_a, double time_a, double anim_b, double time_b, double blend, double loop)
{
    auto&& __result = gltf_pose_blend(static_cast<std::int32_t>(pose), static_cast<std::int32_t>(anim_a), static_cast<double>(time_a), static_cast<std::int32_t>(anim_b), static_cast<double>(time_b), static_cast<double>(blend), static_cast<bool>(loop));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_set_translation(double pose, double node, double x, double y, double z)
{
    auto&& __result = gltf_pose_set_translation(static_cast<std::int32_t>(pose), static_cast<std::int32_t>(node), static_cast<double>(x), static_cast<double>(y), static_cast<double>(z));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_set_rotation(double pose, double node, double x, double y, double z, double w)
{
    auto&& __result = gltf_pose_set_rotation(static_cast<std::int32_t>(pose), static_cast<std::int32_t>(node), static_cast<double>(x), static_cast<double>(y), static_cast<double>(z), static_cast<double>(w));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_set_scale(double pose, double node, double x, double y, double z)
{
    auto&& __result = gltf_pose_set_scale(static_cast<std::int32_t>(pose), static_cast<std::int32_t>(node), static_cast<double>(x), static_cast<double>(y), static_cast<double>(z));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_set_weight(double pose, double node, double index, double value)
{
    auto&& __result = gltf_pose_set_weight(static_cast<std::int32_t>(pose), static_cast<std::int32_t>(node), static_cast<std::int32_t>(index), static_cast<double>(value));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_get_weight(double pose, double node, double index)
{
    auto&& __result = gltf_pose_get_weight(static_cast<std::int32_t>(pose), static_cast<std::int32_t>(node), static_cast<std::int32_t>(index));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_node_world(double pose, double node, double element)
{
    auto&& __result = gltf_pose_node_world(static_cast<std::int32_t>(pose), static_cast<std::int32_t>(node), static_cast<std::int32_t>(element));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__gltf_pose_model(double pose)
{
    auto&& __result = gltf_pose_model(static_cast<std::int32_t>(pose));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____gltf_pose_set_rotations(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: pose, type: Int32
    std::int32_t pose = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: count, type: Int32
    std::int32_t count = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __gltf_pose_set_rotations(pose, buffer, offset, count);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____gltf_pose_write_skin(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: pose, type: Int32
    std::int32_t pose = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: skin, type: Int32
    std::int32_t skin = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: layout, type: Int32
    std::int32_t layout = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __gltf_pose_write_skin(pose, skin, layout, buffer, offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____gltf_pose_write_nodes(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: pose, type: Int32
    std::int32_t pose = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __gltf_pose_write_nodes(pose, buffer, offset);
    return static_cast<double>(__result);
}

