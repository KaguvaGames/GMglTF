package ${YYAndroidPackageName};
import static com.gamemaker.ExtensionCore.ExtBridge.GMglTFBridge.*;
import java.lang.String;
import java.nio.ByteBuffer;

public class GMglTFInternal extends RunnerSocial {
    public double __EXT_NATIVE__GMglTF_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__GMglTF_invocation_handler(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__GMglTF_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__GMglTF_queue_buffer(__arg_buffer, __arg_buffer_length);
    }
    public String __EXT_NATIVE__gltf_get_version()
    {
        return __EXT_JNI__gltf_get_version();
    }
    public double __EXT_NATIVE__gltf_last_error_code()
    {
        return __EXT_JNI__gltf_last_error_code();
    }
    public String __EXT_NATIVE__gltf_last_error()
    {
        return __EXT_JNI__gltf_last_error();
    }
    public double __EXT_NATIVE__gltf_load(String path, double axes, double flags)
    {
        return __EXT_JNI__gltf_load(path, axes, flags);
    }
    public double __EXT_NATIVE____gltf_load_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____gltf_load_buffer(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____gltf_load_async(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____gltf_load_async(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__gltf_destroy(double model)
    {
        return __EXT_JNI__gltf_destroy(model);
    }
    public double __EXT_NATIVE__gltf_destroy_all()
    {
        return __EXT_JNI__gltf_destroy_all();
    }
    public double __EXT_NATIVE__gltf_is_valid(double model)
    {
        return __EXT_JNI__gltf_is_valid(model);
    }
    public double __EXT_NATIVE__gltf_model_count()
    {
        return __EXT_JNI__gltf_model_count();
    }
    public double __EXT_NATIVE____gltf_file_add(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____gltf_file_add(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__gltf_file_remove(String name)
    {
        return __EXT_JNI__gltf_file_remove(name);
    }
    public double __EXT_NATIVE__gltf_file_clear()
    {
        return __EXT_JNI__gltf_file_clear();
    }
    public double __EXT_NATIVE__gltf_file_count()
    {
        return __EXT_JNI__gltf_file_count();
    }
    public String __EXT_NATIVE__gltf_model_info_json(double model)
    {
        return __EXT_JNI__gltf_model_info_json(model);
    }
    public String __EXT_NATIVE__gltf_get_format(double model)
    {
        return __EXT_JNI__gltf_get_format(model);
    }
    public double __EXT_NATIVE__gltf_get_bounds(double model, double index)
    {
        return __EXT_JNI__gltf_get_bounds(model, index);
    }
    public double __EXT_NATIVE__gltf_scene_count(double model)
    {
        return __EXT_JNI__gltf_scene_count(model);
    }
    public double __EXT_NATIVE__gltf_scene_default(double model)
    {
        return __EXT_JNI__gltf_scene_default(model);
    }
    public double __EXT_NATIVE__gltf_warning_count(double model)
    {
        return __EXT_JNI__gltf_warning_count(model);
    }
    public String __EXT_NATIVE__gltf_warning(double model, double index)
    {
        return __EXT_JNI__gltf_warning(model, index);
    }
    public double __EXT_NATIVE__gltf_mesh_count(double model)
    {
        return __EXT_JNI__gltf_mesh_count(model);
    }
    public String __EXT_NATIVE__gltf_mesh_name(double model, double mesh)
    {
        return __EXT_JNI__gltf_mesh_name(model, mesh);
    }
    public double __EXT_NATIVE__gltf_primitive_count(double model, double mesh)
    {
        return __EXT_JNI__gltf_primitive_count(model, mesh);
    }
    public double __EXT_NATIVE__gltf_primitive_vertex_count(double model, double mesh, double prim)
    {
        return __EXT_JNI__gltf_primitive_vertex_count(model, mesh, prim);
    }
    public double __EXT_NATIVE__gltf_primitive_material(double model, double mesh, double prim)
    {
        return __EXT_JNI__gltf_primitive_material(model, mesh, prim);
    }
    public double __EXT_NATIVE__gltf_primitive_has(double model, double mesh, double prim, double attribute)
    {
        return __EXT_JNI__gltf_primitive_has(model, mesh, prim, attribute);
    }
    public double __EXT_NATIVE__gltf_primitive_target_count(double model, double mesh, double prim)
    {
        return __EXT_JNI__gltf_primitive_target_count(model, mesh, prim);
    }
    public double __EXT_NATIVE__gltf_vertex_count(double model)
    {
        return __EXT_JNI__gltf_vertex_count(model);
    }
    public double __EXT_NATIVE__gltf_vertex_stride(double flags)
    {
        return __EXT_JNI__gltf_vertex_stride(flags);
    }
    public double __EXT_NATIVE____gltf_primitive_write(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____gltf_primitive_write(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__gltf_node_count(double model)
    {
        return __EXT_JNI__gltf_node_count(model);
    }
    public String __EXT_NATIVE__gltf_node_name(double model, double node)
    {
        return __EXT_JNI__gltf_node_name(model, node);
    }
    public double __EXT_NATIVE__gltf_node_find(double model, String name)
    {
        return __EXT_JNI__gltf_node_find(model, name);
    }
    public double __EXT_NATIVE__gltf_node_parent(double model, double node)
    {
        return __EXT_JNI__gltf_node_parent(model, node);
    }
    public double __EXT_NATIVE__gltf_node_child_count(double model, double node)
    {
        return __EXT_JNI__gltf_node_child_count(model, node);
    }
    public double __EXT_NATIVE__gltf_node_child(double model, double node, double index)
    {
        return __EXT_JNI__gltf_node_child(model, node, index);
    }
    public double __EXT_NATIVE__gltf_node_mesh(double model, double node)
    {
        return __EXT_JNI__gltf_node_mesh(model, node);
    }
    public double __EXT_NATIVE__gltf_node_skin(double model, double node)
    {
        return __EXT_JNI__gltf_node_skin(model, node);
    }
    public double __EXT_NATIVE__gltf_node_camera(double model, double node)
    {
        return __EXT_JNI__gltf_node_camera(model, node);
    }
    public double __EXT_NATIVE__gltf_node_light(double model, double node)
    {
        return __EXT_JNI__gltf_node_light(model, node);
    }
    public double __EXT_NATIVE__gltf_node_world(double model, double node, double element)
    {
        return __EXT_JNI__gltf_node_world(model, node, element);
    }
    public double __EXT_NATIVE__gltf_material_count(double model)
    {
        return __EXT_JNI__gltf_material_count(model);
    }
    public String __EXT_NATIVE__gltf_material_name(double model, double material)
    {
        return __EXT_JNI__gltf_material_name(model, material);
    }
    public double __EXT_NATIVE__gltf_texture_count(double model)
    {
        return __EXT_JNI__gltf_texture_count(model);
    }
    public double __EXT_NATIVE__gltf_texture_image(double model, double texture)
    {
        return __EXT_JNI__gltf_texture_image(model, texture);
    }
    public double __EXT_NATIVE__gltf_image_count(double model)
    {
        return __EXT_JNI__gltf_image_count(model);
    }
    public String __EXT_NATIVE__gltf_image_mime(double model, double image)
    {
        return __EXT_JNI__gltf_image_mime(model, image);
    }
    public String __EXT_NATIVE__gltf_image_path(double model, double image)
    {
        return __EXT_JNI__gltf_image_path(model, image);
    }
    public double __EXT_NATIVE__gltf_image_size(double model, double image)
    {
        return __EXT_JNI__gltf_image_size(model, image);
    }
    public double __EXT_NATIVE__gltf_image_save(double model, double image, String path)
    {
        return __EXT_JNI__gltf_image_save(model, image, path);
    }
    public double __EXT_NATIVE____gltf_image_write(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____gltf_image_write(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__gltf_skin_count(double model)
    {
        return __EXT_JNI__gltf_skin_count(model);
    }
    public double __EXT_NATIVE__gltf_skin_joint_count(double model, double skin)
    {
        return __EXT_JNI__gltf_skin_joint_count(model, skin);
    }
    public double __EXT_NATIVE__gltf_skin_joint(double model, double skin, double index)
    {
        return __EXT_JNI__gltf_skin_joint(model, skin, index);
    }
    public double __EXT_NATIVE__gltf_animation_count(double model)
    {
        return __EXT_JNI__gltf_animation_count(model);
    }
    public String __EXT_NATIVE__gltf_animation_name(double model, double anim)
    {
        return __EXT_JNI__gltf_animation_name(model, anim);
    }
    public double __EXT_NATIVE__gltf_animation_duration(double model, double anim)
    {
        return __EXT_JNI__gltf_animation_duration(model, anim);
    }
    public double __EXT_NATIVE__gltf_animation_find(double model, String name)
    {
        return __EXT_JNI__gltf_animation_find(model, name);
    }
    public double __EXT_NATIVE__gltf_camera_count(double model)
    {
        return __EXT_JNI__gltf_camera_count(model);
    }
    public double __EXT_NATIVE__gltf_light_count(double model)
    {
        return __EXT_JNI__gltf_light_count(model);
    }
    public double __EXT_NATIVE__gltf_pose_create(double model)
    {
        return __EXT_JNI__gltf_pose_create(model);
    }
    public double __EXT_NATIVE__gltf_pose_destroy(double pose)
    {
        return __EXT_JNI__gltf_pose_destroy(pose);
    }
    public double __EXT_NATIVE__gltf_pose_reset(double pose)
    {
        return __EXT_JNI__gltf_pose_reset(pose);
    }
    public double __EXT_NATIVE__gltf_pose_apply(double pose, double anim, double time, double weight, double loop)
    {
        return __EXT_JNI__gltf_pose_apply(pose, anim, time, weight, loop);
    }
    public double __EXT_NATIVE__gltf_pose_blend(double pose, double anim_a, double time_a, double anim_b, double time_b, double blend, double loop)
    {
        return __EXT_JNI__gltf_pose_blend(pose, anim_a, time_a, anim_b, time_b, blend, loop);
    }
    public double __EXT_NATIVE__gltf_pose_set_translation(double pose, double node, double x, double y, double z)
    {
        return __EXT_JNI__gltf_pose_set_translation(pose, node, x, y, z);
    }
    public double __EXT_NATIVE__gltf_pose_set_rotation(double pose, double node, double x, double y, double z, double w)
    {
        return __EXT_JNI__gltf_pose_set_rotation(pose, node, x, y, z, w);
    }
    public double __EXT_NATIVE__gltf_pose_set_scale(double pose, double node, double x, double y, double z)
    {
        return __EXT_JNI__gltf_pose_set_scale(pose, node, x, y, z);
    }
    public double __EXT_NATIVE__gltf_pose_set_weight(double pose, double node, double index, double value)
    {
        return __EXT_JNI__gltf_pose_set_weight(pose, node, index, value);
    }
    public double __EXT_NATIVE__gltf_pose_get_weight(double pose, double node, double index)
    {
        return __EXT_JNI__gltf_pose_get_weight(pose, node, index);
    }
    public double __EXT_NATIVE__gltf_pose_node_world(double pose, double node, double element)
    {
        return __EXT_JNI__gltf_pose_node_world(pose, node, element);
    }
    public double __EXT_NATIVE__gltf_pose_model(double pose)
    {
        return __EXT_JNI__gltf_pose_model(pose);
    }
    public double __EXT_NATIVE____gltf_pose_set_rotations(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____gltf_pose_set_rotations(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____gltf_pose_write_skin(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____gltf_pose_write_skin(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____gltf_pose_write_nodes(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____gltf_pose_write_nodes(__arg_buffer, __arg_buffer_length);
    }
}