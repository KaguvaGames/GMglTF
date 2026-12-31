package com.gamemaker.ExtensionCore.ExtBridge;
import java.lang.String;
import java.nio.ByteBuffer;
import ${YYAndroidPackageName}.GMExtUtils;

public final class GMglTFBridge {
    static {
        // this is the extension lib name
        System.loadLibrary("GMglTF");
        nativeRegister();
    }
    // this registers the native functions on the C++ layer
    private static native void nativeRegister();

    public static String __EXT_JAVA__GetExtensionOption(String extName, String optName)
    {
        return GMExtUtils.GetExtensionOption(extName, optName);
    }

    public static native double __EXT_JNI__GMglTF_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__GMglTF_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native String __EXT_JNI__gltf_get_version();
    public static native double __EXT_JNI__gltf_last_error_code();
    public static native String __EXT_JNI__gltf_last_error();
    public static native double __EXT_JNI__gltf_load(String path, double axes, double flags);
    public static native double __EXT_JNI____gltf_load_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____gltf_load_async(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__gltf_destroy(double model);
    public static native double __EXT_JNI__gltf_destroy_all();
    public static native double __EXT_JNI__gltf_is_valid(double model);
    public static native double __EXT_JNI__gltf_model_count();
    public static native double __EXT_JNI____gltf_file_add(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__gltf_file_remove(String name);
    public static native double __EXT_JNI__gltf_file_clear();
    public static native double __EXT_JNI__gltf_file_count();
    public static native String __EXT_JNI__gltf_model_info_json(double model);
    public static native String __EXT_JNI__gltf_get_format(double model);
    public static native double __EXT_JNI__gltf_get_bounds(double model, double index);
    public static native double __EXT_JNI__gltf_scene_count(double model);
    public static native double __EXT_JNI__gltf_scene_default(double model);
    public static native double __EXT_JNI__gltf_warning_count(double model);
    public static native String __EXT_JNI__gltf_warning(double model, double index);
    public static native double __EXT_JNI__gltf_mesh_count(double model);
    public static native String __EXT_JNI__gltf_mesh_name(double model, double mesh);
    public static native double __EXT_JNI__gltf_primitive_count(double model, double mesh);
    public static native double __EXT_JNI__gltf_primitive_vertex_count(double model, double mesh, double prim);
    public static native double __EXT_JNI__gltf_primitive_material(double model, double mesh, double prim);
    public static native double __EXT_JNI__gltf_primitive_has(double model, double mesh, double prim, double attribute);
    public static native double __EXT_JNI__gltf_primitive_target_count(double model, double mesh, double prim);
    public static native double __EXT_JNI__gltf_vertex_count(double model);
    public static native double __EXT_JNI__gltf_vertex_stride(double flags);
    public static native double __EXT_JNI____gltf_primitive_write(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__gltf_node_count(double model);
    public static native String __EXT_JNI__gltf_node_name(double model, double node);
    public static native double __EXT_JNI__gltf_node_find(double model, String name);
    public static native double __EXT_JNI__gltf_node_parent(double model, double node);
    public static native double __EXT_JNI__gltf_node_child_count(double model, double node);
    public static native double __EXT_JNI__gltf_node_child(double model, double node, double index);
    public static native double __EXT_JNI__gltf_node_mesh(double model, double node);
    public static native double __EXT_JNI__gltf_node_skin(double model, double node);
    public static native double __EXT_JNI__gltf_node_camera(double model, double node);
    public static native double __EXT_JNI__gltf_node_light(double model, double node);
    public static native double __EXT_JNI__gltf_node_world(double model, double node, double element);
    public static native double __EXT_JNI__gltf_material_count(double model);
    public static native String __EXT_JNI__gltf_material_name(double model, double material);
    public static native double __EXT_JNI__gltf_texture_count(double model);
    public static native double __EXT_JNI__gltf_texture_image(double model, double texture);
    public static native double __EXT_JNI__gltf_image_count(double model);
    public static native String __EXT_JNI__gltf_image_mime(double model, double image);
    public static native String __EXT_JNI__gltf_image_path(double model, double image);
    public static native double __EXT_JNI__gltf_image_size(double model, double image);
    public static native double __EXT_JNI__gltf_image_save(double model, double image, String path);
    public static native double __EXT_JNI____gltf_image_write(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__gltf_skin_count(double model);
    public static native double __EXT_JNI__gltf_skin_joint_count(double model, double skin);
    public static native double __EXT_JNI__gltf_skin_joint(double model, double skin, double index);
    public static native double __EXT_JNI__gltf_animation_count(double model);
    public static native String __EXT_JNI__gltf_animation_name(double model, double anim);
    public static native double __EXT_JNI__gltf_animation_duration(double model, double anim);
    public static native double __EXT_JNI__gltf_animation_find(double model, String name);
    public static native double __EXT_JNI__gltf_camera_count(double model);
    public static native double __EXT_JNI__gltf_light_count(double model);
    public static native double __EXT_JNI__gltf_pose_create(double model);
    public static native double __EXT_JNI__gltf_pose_destroy(double pose);
    public static native double __EXT_JNI__gltf_pose_reset(double pose);
    public static native double __EXT_JNI__gltf_pose_apply(double pose, double anim, double time, double weight, double loop);
    public static native double __EXT_JNI__gltf_pose_blend(double pose, double anim_a, double time_a, double anim_b, double time_b, double blend, double loop);
    public static native double __EXT_JNI__gltf_pose_set_translation(double pose, double node, double x, double y, double z);
    public static native double __EXT_JNI__gltf_pose_set_rotation(double pose, double node, double x, double y, double z, double w);
    public static native double __EXT_JNI__gltf_pose_set_scale(double pose, double node, double x, double y, double z);
    public static native double __EXT_JNI__gltf_pose_set_weight(double pose, double node, double index, double value);
    public static native double __EXT_JNI__gltf_pose_get_weight(double pose, double node, double index);
    public static native double __EXT_JNI__gltf_pose_node_world(double pose, double node, double element);
    public static native double __EXT_JNI__gltf_pose_model(double pose);
    public static native double __EXT_JNI____gltf_pose_set_rotations(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____gltf_pose_write_skin(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____gltf_pose_write_nodes(ByteBuffer __arg_buffer, double __arg_buffer_length);
}