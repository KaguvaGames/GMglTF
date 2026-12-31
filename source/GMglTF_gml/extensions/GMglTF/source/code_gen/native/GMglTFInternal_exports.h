// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMglTF_invocation_handler(char* __ret_buffer, double __ret_buffer_length);

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMglTF_queue_buffer(char* __arg_buffer, double __arg_buffer_length);

GMEXPORT char* __EXT_NATIVE__gltf_get_version();
GMEXPORT double __EXT_NATIVE__gltf_last_error_code();
GMEXPORT char* __EXT_NATIVE__gltf_last_error();
GMEXPORT double __EXT_NATIVE__gltf_load(char* path, double axes, double flags);
GMEXPORT double __EXT_NATIVE____gltf_load_buffer(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____gltf_load_async(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__gltf_destroy(double model);
GMEXPORT double __EXT_NATIVE__gltf_destroy_all();
GMEXPORT double __EXT_NATIVE__gltf_is_valid(double model);
GMEXPORT double __EXT_NATIVE__gltf_model_count();
GMEXPORT double __EXT_NATIVE____gltf_file_add(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__gltf_file_remove(char* name);
GMEXPORT double __EXT_NATIVE__gltf_file_clear();
GMEXPORT double __EXT_NATIVE__gltf_file_count();
GMEXPORT char* __EXT_NATIVE__gltf_model_info_json(double model);
GMEXPORT char* __EXT_NATIVE__gltf_get_format(double model);
GMEXPORT double __EXT_NATIVE__gltf_get_bounds(double model, double index);
GMEXPORT double __EXT_NATIVE__gltf_scene_count(double model);
GMEXPORT double __EXT_NATIVE__gltf_scene_default(double model);
GMEXPORT double __EXT_NATIVE__gltf_warning_count(double model);
GMEXPORT char* __EXT_NATIVE__gltf_warning(double model, double index);
GMEXPORT double __EXT_NATIVE__gltf_mesh_count(double model);
GMEXPORT char* __EXT_NATIVE__gltf_mesh_name(double model, double mesh);
GMEXPORT double __EXT_NATIVE__gltf_primitive_count(double model, double mesh);
GMEXPORT double __EXT_NATIVE__gltf_primitive_vertex_count(double model, double mesh, double prim);
GMEXPORT double __EXT_NATIVE__gltf_primitive_material(double model, double mesh, double prim);
GMEXPORT double __EXT_NATIVE__gltf_primitive_has(double model, double mesh, double prim, double attribute);
GMEXPORT double __EXT_NATIVE__gltf_primitive_target_count(double model, double mesh, double prim);
GMEXPORT double __EXT_NATIVE__gltf_vertex_count(double model);
GMEXPORT double __EXT_NATIVE__gltf_vertex_stride(double flags);
GMEXPORT double __EXT_NATIVE____gltf_primitive_write(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__gltf_node_count(double model);
GMEXPORT char* __EXT_NATIVE__gltf_node_name(double model, double node);
GMEXPORT double __EXT_NATIVE__gltf_node_find(double model, char* name);
GMEXPORT double __EXT_NATIVE__gltf_node_parent(double model, double node);
GMEXPORT double __EXT_NATIVE__gltf_node_child_count(double model, double node);
GMEXPORT double __EXT_NATIVE__gltf_node_child(double model, double node, double index);
GMEXPORT double __EXT_NATIVE__gltf_node_mesh(double model, double node);
GMEXPORT double __EXT_NATIVE__gltf_node_skin(double model, double node);
GMEXPORT double __EXT_NATIVE__gltf_node_camera(double model, double node);
GMEXPORT double __EXT_NATIVE__gltf_node_light(double model, double node);
GMEXPORT double __EXT_NATIVE__gltf_node_world(double model, double node, double element);
GMEXPORT double __EXT_NATIVE__gltf_material_count(double model);
GMEXPORT char* __EXT_NATIVE__gltf_material_name(double model, double material);
GMEXPORT double __EXT_NATIVE__gltf_texture_count(double model);
GMEXPORT double __EXT_NATIVE__gltf_texture_image(double model, double texture);
GMEXPORT double __EXT_NATIVE__gltf_image_count(double model);
GMEXPORT char* __EXT_NATIVE__gltf_image_mime(double model, double image);
GMEXPORT char* __EXT_NATIVE__gltf_image_path(double model, double image);
GMEXPORT double __EXT_NATIVE__gltf_image_size(double model, double image);
GMEXPORT double __EXT_NATIVE__gltf_image_save(double model, double image, char* path);
GMEXPORT double __EXT_NATIVE____gltf_image_write(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__gltf_skin_count(double model);
GMEXPORT double __EXT_NATIVE__gltf_skin_joint_count(double model, double skin);
GMEXPORT double __EXT_NATIVE__gltf_skin_joint(double model, double skin, double index);
GMEXPORT double __EXT_NATIVE__gltf_animation_count(double model);
GMEXPORT char* __EXT_NATIVE__gltf_animation_name(double model, double anim);
GMEXPORT double __EXT_NATIVE__gltf_animation_duration(double model, double anim);
GMEXPORT double __EXT_NATIVE__gltf_animation_find(double model, char* name);
GMEXPORT double __EXT_NATIVE__gltf_camera_count(double model);
GMEXPORT double __EXT_NATIVE__gltf_light_count(double model);
GMEXPORT double __EXT_NATIVE__gltf_pose_create(double model);
GMEXPORT double __EXT_NATIVE__gltf_pose_destroy(double pose);
GMEXPORT double __EXT_NATIVE__gltf_pose_reset(double pose);
GMEXPORT double __EXT_NATIVE__gltf_pose_apply(double pose, double anim, double time, double weight, double loop);
GMEXPORT double __EXT_NATIVE__gltf_pose_blend(double pose, double anim_a, double time_a, double anim_b, double time_b, double blend, double loop);
GMEXPORT double __EXT_NATIVE__gltf_pose_set_translation(double pose, double node, double x, double y, double z);
GMEXPORT double __EXT_NATIVE__gltf_pose_set_rotation(double pose, double node, double x, double y, double z, double w);
GMEXPORT double __EXT_NATIVE__gltf_pose_set_scale(double pose, double node, double x, double y, double z);
GMEXPORT double __EXT_NATIVE__gltf_pose_set_weight(double pose, double node, double index, double value);
GMEXPORT double __EXT_NATIVE__gltf_pose_get_weight(double pose, double node, double index);
GMEXPORT double __EXT_NATIVE__gltf_pose_node_world(double pose, double node, double element);
GMEXPORT double __EXT_NATIVE__gltf_pose_model(double pose);
GMEXPORT double __EXT_NATIVE____gltf_pose_set_rotations(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____gltf_pose_write_skin(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____gltf_pose_write_nodes(char* __arg_buffer, double __arg_buffer_length);

