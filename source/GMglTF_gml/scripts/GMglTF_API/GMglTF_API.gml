// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum GltfError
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
}

enum GltfAxes
{
    Gltf = 0,
    YUpLeftHanded = 1,
    ZUpLeftHanded = 2,
    ZUpRightHanded = 3
}

enum GltfLoad
{
    Default = 0,
    GenerateTangents = 1,
    FlipV = 2,
    NoImages = 4
}

enum GltfVertex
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
}

enum GltfMatrixLayout
{
    Mat4 = 0,
    Mat3x4 = 1
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.GltfLoadResult}
 */
function GltfLoadResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 358430717;

    self.request = undefined;
    self.model = undefined;
    self.error = undefined;
    self.message = undefined;
    self.path = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __GltfLoadResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.GltfLoadResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __GltfLoadResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: request, type: Int32
        if (!is_numeric(self.request)) show_error($"{_where} :: self.request expected number", true);
        buffer_write(_buffer, buffer_s32, self.request);

        // field: model, type: Int32
        if (!is_numeric(self.model)) show_error($"{_where} :: self.model expected number", true);
        buffer_write(_buffer, buffer_s32, self.model);

        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

        // field: path, type: String
        if (!is_string(self.path)) show_error($"{_where} :: self.path expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.path));
        buffer_write(_buffer, buffer_string, self.path);

    }
}

/**
 * @func __GltfLoadResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.GltfLoadResult}
 * @ignore
 */
function __GltfLoadResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new GltfLoadResult();
    with (_inst)
    {
        // field: request, type: Int32
        self.request = buffer_read(_buffer, buffer_s32);

        // field: model, type: Int32
        self.model = buffer_read(_buffer, buffer_s32);

        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

        // field: path, type: String
        buffer_read(_buffer, buffer_u32);
        self.path = buffer_read(_buffer, buffer_string);

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function gltf_get_version (no wrapper is required)


// Skipping function gltf_last_error_code (no wrapper is required)


// Skipping function gltf_last_error (no wrapper is required)


// Skipping function gltf_load (no wrapper is required)


/**
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @param {String} _name
 * @param {Real} _axes
 * @param {Real} _flags
 * @returns {Real}
 */
function __gltf_load_buffer(_buffer, _offset, _size, _name, _axes, _flags)
{
    var __available__ = __GMglTF_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMglTF_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    // param: _name, type: String
    if (!is_string(_name)) show_error($"{_GMFUNCTION_} :: _name expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_name));
    buffer_write(__args_buffer__, buffer_string, _name);

    // param: _axes, type: Int32
    if (!is_numeric(_axes)) show_error($"{_GMFUNCTION_} :: _axes expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _axes);

    // param: _flags, type: Int32
    if (!is_numeric(_flags)) show_error($"{_GMFUNCTION_} :: _flags expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _flags);

    var __return_value__ = ____gltf_load_buffer(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {String} _path
 * @param {Real} _axes
 * @param {Real} _flags
 * @param {Function} _callback
 * @returns {Real}
 */
function __gltf_load_async(_path, _axes, _flags, _callback)
{
    var __available__ = __GMglTF_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMglTF_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _path, type: String
    if (!is_string(_path)) show_error($"{_GMFUNCTION_} :: _path expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_path));
    buffer_write(__args_buffer__, buffer_string, _path);

    // param: _axes, type: Int32
    if (!is_numeric(_axes)) show_error($"{_GMFUNCTION_} :: _axes expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _axes);

    // param: _flags, type: Int32
    if (!is_numeric(_flags)) show_error($"{_GMFUNCTION_} :: _flags expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _flags);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____gltf_load_async(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function gltf_destroy (no wrapper is required)


// Skipping function gltf_destroy_all (no wrapper is required)


// Skipping function gltf_is_valid (no wrapper is required)


// Skipping function gltf_model_count (no wrapper is required)


/**
 * @param {String} _name
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Real}
 */
function __gltf_file_add(_name, _buffer, _offset, _size)
{
    var __available__ = __GMglTF_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _name, type: String
    if (!is_string(_name)) show_error($"{_GMFUNCTION_} :: _name expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_name));
    buffer_write(__args_buffer__, buffer_string, _name);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMglTF_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    var __return_value__ = ____gltf_file_add(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function gltf_file_remove (no wrapper is required)


// Skipping function gltf_file_clear (no wrapper is required)


// Skipping function gltf_file_count (no wrapper is required)


// Skipping function gltf_model_info_json (no wrapper is required)


// Skipping function gltf_get_format (no wrapper is required)


// Skipping function gltf_get_bounds (no wrapper is required)


// Skipping function gltf_scene_count (no wrapper is required)


// Skipping function gltf_scene_default (no wrapper is required)


// Skipping function gltf_warning_count (no wrapper is required)


// Skipping function gltf_warning (no wrapper is required)


// Skipping function gltf_mesh_count (no wrapper is required)


// Skipping function gltf_mesh_name (no wrapper is required)


// Skipping function gltf_primitive_count (no wrapper is required)


// Skipping function gltf_primitive_vertex_count (no wrapper is required)


// Skipping function gltf_primitive_material (no wrapper is required)


// Skipping function gltf_primitive_has (no wrapper is required)


// Skipping function gltf_primitive_target_count (no wrapper is required)


// Skipping function gltf_vertex_count (no wrapper is required)


// Skipping function gltf_vertex_stride (no wrapper is required)


/**
 * @param {Real} _model
 * @param {Real} _mesh
 * @param {Real} _prim
 * @param {Real} _flags
 * @param {Real} _pose
 * @param {Real} _node
 * @param {Bool} _bake
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Real}
 */
function __gltf_primitive_write(_model, _mesh, _prim, _flags, _pose, _node, _bake, _buffer, _offset)
{
    var __available__ = __GMglTF_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _model, type: Int32
    if (!is_numeric(_model)) show_error($"{_GMFUNCTION_} :: _model expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _model);

    // param: _mesh, type: Int32
    if (!is_numeric(_mesh)) show_error($"{_GMFUNCTION_} :: _mesh expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _mesh);

    // param: _prim, type: Int32
    if (!is_numeric(_prim)) show_error($"{_GMFUNCTION_} :: _prim expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _prim);

    // param: _flags, type: Int32
    if (!is_numeric(_flags)) show_error($"{_GMFUNCTION_} :: _flags expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _flags);

    // param: _pose, type: Int32
    if (!is_numeric(_pose)) show_error($"{_GMFUNCTION_} :: _pose expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _pose);

    // param: _node, type: Int32
    if (!is_numeric(_node)) show_error($"{_GMFUNCTION_} :: _node expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _node);

    // param: _bake, type: Bool
    if (!is_bool(_bake)) show_error($"{_GMFUNCTION_} :: _bake expected bool", true);
    buffer_write(__args_buffer__, buffer_bool, _bake);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMglTF_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    var __return_value__ = ____gltf_primitive_write(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function gltf_node_count (no wrapper is required)


// Skipping function gltf_node_name (no wrapper is required)


// Skipping function gltf_node_find (no wrapper is required)


// Skipping function gltf_node_parent (no wrapper is required)


// Skipping function gltf_node_child_count (no wrapper is required)


// Skipping function gltf_node_child (no wrapper is required)


// Skipping function gltf_node_mesh (no wrapper is required)


// Skipping function gltf_node_skin (no wrapper is required)


// Skipping function gltf_node_camera (no wrapper is required)


// Skipping function gltf_node_light (no wrapper is required)


// Skipping function gltf_node_world (no wrapper is required)


// Skipping function gltf_material_count (no wrapper is required)


// Skipping function gltf_material_name (no wrapper is required)


// Skipping function gltf_texture_count (no wrapper is required)


// Skipping function gltf_texture_image (no wrapper is required)


// Skipping function gltf_image_count (no wrapper is required)


// Skipping function gltf_image_mime (no wrapper is required)


// Skipping function gltf_image_path (no wrapper is required)


// Skipping function gltf_image_size (no wrapper is required)


// Skipping function gltf_image_save (no wrapper is required)


/**
 * @param {Real} _model
 * @param {Real} _image
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Real}
 */
function __gltf_image_write(_model, _image, _buffer, _offset)
{
    var __available__ = __GMglTF_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _model, type: Int32
    if (!is_numeric(_model)) show_error($"{_GMFUNCTION_} :: _model expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _model);

    // param: _image, type: Int32
    if (!is_numeric(_image)) show_error($"{_GMFUNCTION_} :: _image expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _image);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMglTF_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    var __return_value__ = ____gltf_image_write(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function gltf_skin_count (no wrapper is required)


// Skipping function gltf_skin_joint_count (no wrapper is required)


// Skipping function gltf_skin_joint (no wrapper is required)


// Skipping function gltf_animation_count (no wrapper is required)


// Skipping function gltf_animation_name (no wrapper is required)


// Skipping function gltf_animation_duration (no wrapper is required)


// Skipping function gltf_animation_find (no wrapper is required)


// Skipping function gltf_camera_count (no wrapper is required)


// Skipping function gltf_light_count (no wrapper is required)


// Skipping function gltf_pose_create (no wrapper is required)


// Skipping function gltf_pose_destroy (no wrapper is required)


// Skipping function gltf_pose_reset (no wrapper is required)


// Skipping function gltf_pose_apply (no wrapper is required)


// Skipping function gltf_pose_blend (no wrapper is required)


// Skipping function gltf_pose_set_translation (no wrapper is required)


// Skipping function gltf_pose_set_rotation (no wrapper is required)


// Skipping function gltf_pose_set_scale (no wrapper is required)


// Skipping function gltf_pose_set_weight (no wrapper is required)


// Skipping function gltf_pose_get_weight (no wrapper is required)


// Skipping function gltf_pose_node_world (no wrapper is required)


// Skipping function gltf_pose_model (no wrapper is required)


/**
 * @param {Real} _pose
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _count
 * @returns {Real}
 */
function __gltf_pose_set_rotations(_pose, _buffer, _offset, _count)
{
    var __available__ = __GMglTF_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _pose, type: Int32
    if (!is_numeric(_pose)) show_error($"{_GMFUNCTION_} :: _pose expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _pose);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMglTF_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _count, type: Int32
    if (!is_numeric(_count)) show_error($"{_GMFUNCTION_} :: _count expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _count);

    var __return_value__ = ____gltf_pose_set_rotations(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _pose
 * @param {Real} _skin
 * @param {Real} _layout
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Real}
 */
function __gltf_pose_write_skin(_pose, _skin, _layout, _buffer, _offset)
{
    var __available__ = __GMglTF_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _pose, type: Int32
    if (!is_numeric(_pose)) show_error($"{_GMFUNCTION_} :: _pose expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _pose);

    // param: _skin, type: Int32
    if (!is_numeric(_skin)) show_error($"{_GMFUNCTION_} :: _skin expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _skin);

    // param: _layout, type: Int32
    if (!is_numeric(_layout)) show_error($"{_GMFUNCTION_} :: _layout expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _layout);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMglTF_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    var __return_value__ = ____gltf_pose_write_skin(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _pose
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Real}
 */
function __gltf_pose_write_nodes(_pose, _buffer, _offset)
{
    var __available__ = __GMglTF_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _pose, type: Int32
    if (!is_numeric(_pose)) show_error($"{_GMFUNCTION_} :: _pose expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _pose);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMglTF_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    var __return_value__ = ____gltf_pose_write_nodes(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/// @ignore
function __GMglTF_get_decoders()
{
    static __decoders__ = [
        __GltfLoadResult_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMglTF_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(__GMglTF_invocation_handler, __GMglTF_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMglTF_is_available()
{
    static __available__ = extension_exists("GMglTF");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export GltfError, GltfAxes, GltfLoad, GltfVertex, GltfMatrixLayout, GltfLoadResult, __gltf_load_buffer, __gltf_load_async, __gltf_file_add, __gltf_primitive_write, __gltf_image_write, __gltf_pose_set_rotations, __gltf_pose_write_skin, __gltf_pose_write_nodes
