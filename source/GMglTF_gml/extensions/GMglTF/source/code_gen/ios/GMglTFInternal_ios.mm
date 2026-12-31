// ##### extgen :: Auto-generated file do not edit!! #####

#import "GMglTFInternal_ios.h"
#import "native/GMglTFInternal_exports.h"
#import <objc/runtime.h>


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@implementation GMglTFInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMglTFInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (char*)__EXT_NATIVE__gltf_get_version
{
    return __EXT_NATIVE__gltf_get_version();
}
- (double)__EXT_NATIVE__gltf_last_error_code
{
    return __EXT_NATIVE__gltf_last_error_code();
}
- (char*)__EXT_NATIVE__gltf_last_error
{
    return __EXT_NATIVE__gltf_last_error();
}
- (double)__EXT_NATIVE__gltf_load:(char*)path arg1:(double)axes arg2:(double)flags
{
    return __EXT_NATIVE__gltf_load(path, axes, flags);
}
- (double)__EXT_NATIVE____gltf_load_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____gltf_load_buffer(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____gltf_load_async:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____gltf_load_async(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__gltf_destroy:(double)model
{
    return __EXT_NATIVE__gltf_destroy(model);
}
- (double)__EXT_NATIVE__gltf_destroy_all
{
    return __EXT_NATIVE__gltf_destroy_all();
}
- (double)__EXT_NATIVE__gltf_is_valid:(double)model
{
    return __EXT_NATIVE__gltf_is_valid(model);
}
- (double)__EXT_NATIVE__gltf_model_count
{
    return __EXT_NATIVE__gltf_model_count();
}
- (double)__EXT_NATIVE____gltf_file_add:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____gltf_file_add(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__gltf_file_remove:(char*)name
{
    return __EXT_NATIVE__gltf_file_remove(name);
}
- (double)__EXT_NATIVE__gltf_file_clear
{
    return __EXT_NATIVE__gltf_file_clear();
}
- (double)__EXT_NATIVE__gltf_file_count
{
    return __EXT_NATIVE__gltf_file_count();
}
- (char*)__EXT_NATIVE__gltf_model_info_json:(double)model
{
    return __EXT_NATIVE__gltf_model_info_json(model);
}
- (char*)__EXT_NATIVE__gltf_get_format:(double)model
{
    return __EXT_NATIVE__gltf_get_format(model);
}
- (double)__EXT_NATIVE__gltf_get_bounds:(double)model arg1:(double)index
{
    return __EXT_NATIVE__gltf_get_bounds(model, index);
}
- (double)__EXT_NATIVE__gltf_scene_count:(double)model
{
    return __EXT_NATIVE__gltf_scene_count(model);
}
- (double)__EXT_NATIVE__gltf_scene_default:(double)model
{
    return __EXT_NATIVE__gltf_scene_default(model);
}
- (double)__EXT_NATIVE__gltf_warning_count:(double)model
{
    return __EXT_NATIVE__gltf_warning_count(model);
}
- (char*)__EXT_NATIVE__gltf_warning:(double)model arg1:(double)index
{
    return __EXT_NATIVE__gltf_warning(model, index);
}
- (double)__EXT_NATIVE__gltf_mesh_count:(double)model
{
    return __EXT_NATIVE__gltf_mesh_count(model);
}
- (char*)__EXT_NATIVE__gltf_mesh_name:(double)model arg1:(double)mesh
{
    return __EXT_NATIVE__gltf_mesh_name(model, mesh);
}
- (double)__EXT_NATIVE__gltf_primitive_count:(double)model arg1:(double)mesh
{
    return __EXT_NATIVE__gltf_primitive_count(model, mesh);
}
- (double)__EXT_NATIVE__gltf_primitive_vertex_count:(double)model arg1:(double)mesh arg2:(double)prim
{
    return __EXT_NATIVE__gltf_primitive_vertex_count(model, mesh, prim);
}
- (double)__EXT_NATIVE__gltf_primitive_material:(double)model arg1:(double)mesh arg2:(double)prim
{
    return __EXT_NATIVE__gltf_primitive_material(model, mesh, prim);
}
- (double)__EXT_NATIVE__gltf_primitive_has:(double)model arg1:(double)mesh arg2:(double)prim arg3:(double)attribute
{
    return __EXT_NATIVE__gltf_primitive_has(model, mesh, prim, attribute);
}
- (double)__EXT_NATIVE__gltf_primitive_target_count:(double)model arg1:(double)mesh arg2:(double)prim
{
    return __EXT_NATIVE__gltf_primitive_target_count(model, mesh, prim);
}
- (double)__EXT_NATIVE__gltf_vertex_count:(double)model
{
    return __EXT_NATIVE__gltf_vertex_count(model);
}
- (double)__EXT_NATIVE__gltf_vertex_stride:(double)flags
{
    return __EXT_NATIVE__gltf_vertex_stride(flags);
}
- (double)__EXT_NATIVE____gltf_primitive_write:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____gltf_primitive_write(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__gltf_node_count:(double)model
{
    return __EXT_NATIVE__gltf_node_count(model);
}
- (char*)__EXT_NATIVE__gltf_node_name:(double)model arg1:(double)node
{
    return __EXT_NATIVE__gltf_node_name(model, node);
}
- (double)__EXT_NATIVE__gltf_node_find:(double)model arg1:(char*)name
{
    return __EXT_NATIVE__gltf_node_find(model, name);
}
- (double)__EXT_NATIVE__gltf_node_parent:(double)model arg1:(double)node
{
    return __EXT_NATIVE__gltf_node_parent(model, node);
}
- (double)__EXT_NATIVE__gltf_node_child_count:(double)model arg1:(double)node
{
    return __EXT_NATIVE__gltf_node_child_count(model, node);
}
- (double)__EXT_NATIVE__gltf_node_child:(double)model arg1:(double)node arg2:(double)index
{
    return __EXT_NATIVE__gltf_node_child(model, node, index);
}
- (double)__EXT_NATIVE__gltf_node_mesh:(double)model arg1:(double)node
{
    return __EXT_NATIVE__gltf_node_mesh(model, node);
}
- (double)__EXT_NATIVE__gltf_node_skin:(double)model arg1:(double)node
{
    return __EXT_NATIVE__gltf_node_skin(model, node);
}
- (double)__EXT_NATIVE__gltf_node_camera:(double)model arg1:(double)node
{
    return __EXT_NATIVE__gltf_node_camera(model, node);
}
- (double)__EXT_NATIVE__gltf_node_light:(double)model arg1:(double)node
{
    return __EXT_NATIVE__gltf_node_light(model, node);
}
- (double)__EXT_NATIVE__gltf_node_world:(double)model arg1:(double)node arg2:(double)element
{
    return __EXT_NATIVE__gltf_node_world(model, node, element);
}
- (double)__EXT_NATIVE__gltf_material_count:(double)model
{
    return __EXT_NATIVE__gltf_material_count(model);
}
- (char*)__EXT_NATIVE__gltf_material_name:(double)model arg1:(double)material
{
    return __EXT_NATIVE__gltf_material_name(model, material);
}
- (double)__EXT_NATIVE__gltf_texture_count:(double)model
{
    return __EXT_NATIVE__gltf_texture_count(model);
}
- (double)__EXT_NATIVE__gltf_texture_image:(double)model arg1:(double)texture
{
    return __EXT_NATIVE__gltf_texture_image(model, texture);
}
- (double)__EXT_NATIVE__gltf_image_count:(double)model
{
    return __EXT_NATIVE__gltf_image_count(model);
}
- (char*)__EXT_NATIVE__gltf_image_mime:(double)model arg1:(double)image
{
    return __EXT_NATIVE__gltf_image_mime(model, image);
}
- (char*)__EXT_NATIVE__gltf_image_path:(double)model arg1:(double)image
{
    return __EXT_NATIVE__gltf_image_path(model, image);
}
- (double)__EXT_NATIVE__gltf_image_size:(double)model arg1:(double)image
{
    return __EXT_NATIVE__gltf_image_size(model, image);
}
- (double)__EXT_NATIVE__gltf_image_save:(double)model arg1:(double)image arg2:(char*)path
{
    return __EXT_NATIVE__gltf_image_save(model, image, path);
}
- (double)__EXT_NATIVE____gltf_image_write:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____gltf_image_write(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__gltf_skin_count:(double)model
{
    return __EXT_NATIVE__gltf_skin_count(model);
}
- (double)__EXT_NATIVE__gltf_skin_joint_count:(double)model arg1:(double)skin
{
    return __EXT_NATIVE__gltf_skin_joint_count(model, skin);
}
- (double)__EXT_NATIVE__gltf_skin_joint:(double)model arg1:(double)skin arg2:(double)index
{
    return __EXT_NATIVE__gltf_skin_joint(model, skin, index);
}
- (double)__EXT_NATIVE__gltf_animation_count:(double)model
{
    return __EXT_NATIVE__gltf_animation_count(model);
}
- (char*)__EXT_NATIVE__gltf_animation_name:(double)model arg1:(double)anim
{
    return __EXT_NATIVE__gltf_animation_name(model, anim);
}
- (double)__EXT_NATIVE__gltf_animation_duration:(double)model arg1:(double)anim
{
    return __EXT_NATIVE__gltf_animation_duration(model, anim);
}
- (double)__EXT_NATIVE__gltf_animation_find:(double)model arg1:(char*)name
{
    return __EXT_NATIVE__gltf_animation_find(model, name);
}
- (double)__EXT_NATIVE__gltf_camera_count:(double)model
{
    return __EXT_NATIVE__gltf_camera_count(model);
}
- (double)__EXT_NATIVE__gltf_light_count:(double)model
{
    return __EXT_NATIVE__gltf_light_count(model);
}
- (double)__EXT_NATIVE__gltf_pose_create:(double)model
{
    return __EXT_NATIVE__gltf_pose_create(model);
}
- (double)__EXT_NATIVE__gltf_pose_destroy:(double)pose
{
    return __EXT_NATIVE__gltf_pose_destroy(pose);
}
- (double)__EXT_NATIVE__gltf_pose_reset:(double)pose
{
    return __EXT_NATIVE__gltf_pose_reset(pose);
}
- (double)__EXT_NATIVE__gltf_pose_apply:(double)pose arg1:(double)anim arg2:(double)time arg3:(double)weight arg4:(double)loop
{
    return __EXT_NATIVE__gltf_pose_apply(pose, anim, time, weight, loop);
}
- (double)__EXT_NATIVE__gltf_pose_blend:(double)pose arg1:(double)anim_a arg2:(double)time_a arg3:(double)anim_b arg4:(double)time_b arg5:(double)blend arg6:(double)loop
{
    return __EXT_NATIVE__gltf_pose_blend(pose, anim_a, time_a, anim_b, time_b, blend, loop);
}
- (double)__EXT_NATIVE__gltf_pose_set_translation:(double)pose arg1:(double)node arg2:(double)x arg3:(double)y arg4:(double)z
{
    return __EXT_NATIVE__gltf_pose_set_translation(pose, node, x, y, z);
}
- (double)__EXT_NATIVE__gltf_pose_set_rotation:(double)pose arg1:(double)node arg2:(double)x arg3:(double)y arg4:(double)z arg5:(double)w
{
    return __EXT_NATIVE__gltf_pose_set_rotation(pose, node, x, y, z, w);
}
- (double)__EXT_NATIVE__gltf_pose_set_scale:(double)pose arg1:(double)node arg2:(double)x arg3:(double)y arg4:(double)z
{
    return __EXT_NATIVE__gltf_pose_set_scale(pose, node, x, y, z);
}
- (double)__EXT_NATIVE__gltf_pose_set_weight:(double)pose arg1:(double)node arg2:(double)index arg3:(double)value
{
    return __EXT_NATIVE__gltf_pose_set_weight(pose, node, index, value);
}
- (double)__EXT_NATIVE__gltf_pose_get_weight:(double)pose arg1:(double)node arg2:(double)index
{
    return __EXT_NATIVE__gltf_pose_get_weight(pose, node, index);
}
- (double)__EXT_NATIVE__gltf_pose_node_world:(double)pose arg1:(double)node arg2:(double)element
{
    return __EXT_NATIVE__gltf_pose_node_world(pose, node, element);
}
- (double)__EXT_NATIVE__gltf_pose_model:(double)pose
{
    return __EXT_NATIVE__gltf_pose_model(pose);
}
- (double)__EXT_NATIVE____gltf_pose_set_rotations:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____gltf_pose_set_rotations(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____gltf_pose_write_skin:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____gltf_pose_write_skin(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____gltf_pose_write_nodes:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____gltf_pose_write_nodes(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__GMglTF_invocation_handler:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMglTF_invocation_handler(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__GMglTF_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMglTF_queue_buffer(__arg_buffer, __arg_buffer_length);
}
@end

