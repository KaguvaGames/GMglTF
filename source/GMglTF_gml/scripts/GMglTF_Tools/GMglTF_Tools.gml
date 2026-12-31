// GMglTF_Tools: the GML side of GMglTF. Functions that take GML buffers, structs or callbacks, the same on every
// platform. Shipped with the extension: keep this script (and GMglTF_web for HTML5) with GMglTF_API.

/// @func gltf_is_browser()
/// @desc true in an HTML5 export (the WebAssembly build of GMglTF)
function gltf_is_browser()
{
    return os_browser != browser_not_a_browser;
}

/// @func gltf_web_is_ready()
/// @desc HTML5: true once the WebAssembly module has started (at once in most browsers, a few frames after the game
///       starts in others). Always true elsewhere.
function gltf_web_is_ready()
{
    if (!gltf_is_browser()) return true;
    return gltf_get_version() != "";
}

// --------------------------------------------------------------------------------------------------------------------
// Loading
// --------------------------------------------------------------------------------------------------------------------

/// @func gltf_load_buffer(buffer, name, [axes], [flags], [offset], [size])
/// @desc Loads a model from bytes in a GML buffer (a downloaded .glb, a file read from the APK...). name gives the format
///       (".glb", ".gltf", ".fbx", ".obj") and the folder external files are looked up in, among the memory files.
/// @returns {Real} model handle (> 0) or a negative GltfError
function gltf_load_buffer(_buffer, _name, _axes = GltfAxes.Gltf, _flags = GltfLoad.Default, _offset = 0, _size = -1)
{
    if (!buffer_exists(_buffer)) return GltfError.InvalidArgument;
    if (_size < 0) _size = buffer_get_size(_buffer) - _offset;
    if (!gltf_web_is_ready()) return GltfError.NotReady;
    return __gltf_load_buffer(_buffer, _offset, _size, _name, _axes, _flags);
}

/// @func gltf_file_add(name, buffer, [offset], [size])
/// @desc Adds a memory file (a copy of the bytes). gltf_load and gltf_load_buffer look memory files up before the disk,
///       by full name or by file name: add "Fox.bin" and "Texture.png" before loading a "Fox.gltf" that refers to them.
/// @returns {Real} GltfError
function gltf_file_add(_name, _buffer, _offset = 0, _size = -1)
{
    if (!buffer_exists(_buffer)) return GltfError.InvalidArgument;
    if (_size < 0) _size = buffer_get_size(_buffer) - _offset;
    if (!gltf_web_is_ready()) return GltfError.NotReady;
    return __gltf_file_add(_name, _buffer, _offset, _size);
}

/// @func gltf_load_async(path, axes, flags, callback)
/// @desc Loads a model without stopping the game: on a worker thread (desktop, mobile), or by downloading the file and
///       the files it refers to (HTML5). path is a file, or an included file; on HTML5 also any URL the page may fetch.
///       callback(result) is called exactly once on a later frame with a GltfLoadResult: request, model (> 0 or a
///       negative GltfError), error, message, path.
/// @returns {Real} request id (> 0) or a negative GltfError
function gltf_load_async(_path, _axes, _flags, _callback)
{
    if (!gltf_web_is_ready()) return GltfError.NotReady;
    if (os_type == os_android && !gltf_is_browser())
    {
        // files inside the APK have no path: read them here, only the import runs on the worker thread
        var _name = _path;
        if (working_directory != "" && string_pos(working_directory, _name) == 1) _name = string_delete(_name, 1, string_length(working_directory));
        var _added = __gltf_files_to_memory(_name);
        if (array_length(_added) > 0)
        {
            return __gltf_load_async(_name, _axes, _flags, method({ cb: _callback, files: _added }, function(_result)
            {
                for (var _i = 0; _i < array_length(files); _i++) gltf_file_remove(files[_i]);
                cb(_result);
            }));
        }
    }
    return __gltf_load_async(_path, _axes, _flags, _callback);
}

/// @func gltf_load_included(name, [axes], [flags])
/// @desc Loads an included file (datafiles), with the files it refers to. On Android (included files are inside the APK)
///       and HTML5 (they are on the web server) GameMaker reads them first, into memory files. On HTML5 the game waits
///       for that download: prefer gltf_load_async there.
/// @returns {Real} model handle (> 0) or a negative GltfError
function gltf_load_included(_name, _axes = GltfAxes.Gltf, _flags = GltfLoad.Default)
{
    if (!gltf_web_is_ready()) return GltfError.NotReady;
    if (os_type != os_android && !gltf_is_browser())
    {
        var _path = working_directory + _name;
        if (!file_exists(_path) && file_exists(working_directory + string_lower(_name))) _path = working_directory + string_lower(_name);
        return gltf_load(_path, _axes, _flags);
    }
    var _added = __gltf_files_to_memory(_name);
    var _model = gltf_load(_name, _axes, _flags);
    for (var _i = 0; _i < array_length(_added); _i++) gltf_file_remove(_added[_i]);
    return _model;
}

/// @func gltf_model_info(model)
/// @desc Everything about a model except its vertices, as a struct (see gltf_model_info_json in the API docs):
///       format, bounds {bmin, bmax}, scenes, nodes, meshes {primitives}, materials, textures, images, skins, animations,
///       cameras, lights, warnings. A texture slot without a texture is pointer_null (check with is_struct).
/// @returns {Struct|Undefined}
function gltf_model_info(_model)
{
    var _json = gltf_model_info_json(_model);
    if (!is_string(_json) || _json == "") return undefined;
    return json_parse(_json);
}

// --------------------------------------------------------------------------------------------------------------------
// Vertices
// --------------------------------------------------------------------------------------------------------------------

/// @func gltf_vertex_format_create(flags)
/// @desc A vertex format with the attributes of a GltfVertex combination, in the order gltf_primitive_write writes them.
///       In a shader: in_Position, in_Normal, in_Colour, in_TextureCoord, then the extra attributes in this order:
///       Tangent (vec4, texcoord), Texcoord2 (vec2, texcoord), Joints (vec4, colour), Weights (vec4, texcoord).
/// @returns {Id.VertexFormat}
function gltf_vertex_format_create(_flags)
{
    vertex_format_begin();
    vertex_format_add_position_3d();
    if (_flags & GltfVertex.Normal) vertex_format_add_normal();
    if (_flags & GltfVertex.Colour) vertex_format_add_colour();
    if (_flags & GltfVertex.Texcoord) vertex_format_add_texcoord();
    if (_flags & GltfVertex.Tangent) vertex_format_add_custom(vertex_type_float4, vertex_usage_texcoord);
    if (_flags & GltfVertex.Texcoord2) vertex_format_add_texcoord();
    if (_flags & GltfVertex.Joints) vertex_format_add_custom(vertex_type_colour, vertex_usage_colour);
    if (_flags & GltfVertex.Weights) vertex_format_add_custom(vertex_type_float4, vertex_usage_texcoord);
    return vertex_format_end();
}

/// @func gltf_primitive_write(model, mesh, prim, flags, buffer, [offset], [pose], [node], [bake])
/// @desc Writes a primitive as a triangle list (gltf_primitive_vertex_count vertices of gltf_vertex_stride(flags)
///       bytes) into a buffer at offset. pose (> 0) and node: take the morph weights of that node in the pose.
///       bake: transform positions / normals / tangents by the node's world matrix (rest pose, or the pose's).
/// @returns {Real} bytes written, or a negative GltfError
function gltf_primitive_write(_model, _mesh, _prim, _flags, _buffer, _offset = 0, _pose = 0, _node = -1, _bake = false)
{
    if (!buffer_exists(_buffer)) return GltfError.InvalidArgument;
    return __gltf_grow_used(_buffer, _offset, __gltf_primitive_write(_model, _mesh, _prim, _flags, _pose, _node, _bake, _buffer, _offset));
}

/// @func gltf_vertex_buffer_create(model, mesh, prim, flags, format, [pose], [node], [bake], [freeze])
/// @desc A vertex buffer of one primitive (see gltf_primitive_write). format: gltf_vertex_format_create(flags).
/// @returns {Id.VertexBuffer|Real} the vertex buffer, or -1 (empty primitive or error: see gltf_last_error())
function gltf_vertex_buffer_create(_model, _mesh, _prim, _flags, _format, _pose = 0, _node = -1, _bake = false, _freeze = true)
{
    var _n = gltf_primitive_vertex_count(_model, _mesh, _prim);
    if (!is_numeric(_n) || _n <= 0) return -1;
    var _size = _n * gltf_vertex_stride(_flags);
    var _buf = buffer_create(_size, buffer_fixed, 1);
    var _w = gltf_primitive_write(_model, _mesh, _prim, _flags, _buf, 0, _pose, _node, _bake);
    if (_w != _size)
    {
        buffer_delete(_buf);
        return -1;
    }
    var _vb = vertex_create_buffer_from_buffer(_buf, _format);
    buffer_delete(_buf);
    if (_freeze) vertex_freeze(_vb);
    return _vb;
}

// --------------------------------------------------------------------------------------------------------------------
// Poses
// --------------------------------------------------------------------------------------------------------------------

/// @func gltf_pose_write_skin(pose, skin, layout, buffer, [offset])
/// @desc Writes the joint matrices of a skin in this pose: world(joint) x inverse bind matrix, as f32
///       (GltfMatrixLayout.Mat4: 16 per joint, Mat3x4: 12). Skinned vertices end up in the model's space (the skinned
///       mesh node's own matrix is not used, as glTF requires): draw them with the model's placement matrix.
///       Send them to a shader with shader_set_uniform_f_buffer(uniform, buffer, offset, count).
/// @returns {Real} bytes written, or a negative GltfError
function gltf_pose_write_skin(_pose, _skin, _layout, _buffer, _offset = 0)
{
    if (!buffer_exists(_buffer)) return GltfError.InvalidArgument;
    return __gltf_grow_used(_buffer, _offset, __gltf_pose_write_skin(_pose, _skin, _layout, _buffer, _offset));
}

/// @func gltf_pose_write_nodes(pose, buffer, [offset])
/// @desc Writes the world matrix of every node in this pose (16 f32 each, node order).
/// @returns {Real} bytes written, or a negative GltfError
function gltf_pose_write_nodes(_pose, _buffer, _offset = 0)
{
    if (!buffer_exists(_buffer)) return GltfError.InvalidArgument;
    return __gltf_grow_used(_buffer, _offset, __gltf_pose_write_nodes(_pose, _buffer, _offset));
}

/// @func gltf_pose_set_rotations(pose, buffer, count, [offset])
/// @desc gltf_pose_set_rotation for many nodes in one call. On Android a call into an extension costs about 0.05 ms, so
///       for a whole skeleton this is much faster. The buffer holds count times: node (buffer_s32), x, y, z, w
///       (buffer_f32), 20 bytes each. A node that doesn't exist: OutOfRange, and nothing changes.
/// @returns {Real} Ok or a negative GltfError
function gltf_pose_set_rotations(_pose, _buffer, _count, _offset = 0)
{
    if (!buffer_exists(_buffer)) return GltfError.InvalidArgument;
    return __gltf_pose_set_rotations(_pose, _buffer, _offset, _count);
}

/// @func gltf_pose_node_matrix(pose, node)
/// @desc A node's world matrix in this pose as a GameMaker matrix array (for matrix_set / matrix_multiply).
///       pose 0 = the model's rest pose: pass the model as the third argument.
/// @returns {Array<Real>}
function gltf_pose_node_matrix(_pose, _node, _model = 0)
{
    var _m = array_create(16, 0);
    if (_pose != 0)
    {
        // all nodes in one call are faster than 16 calls for one: see gltf_pose_set_rotations
        static _all = buffer_create(64 * 64, buffer_fixed, 4);
        var _bytes = __gltf_pose_write_nodes(_pose, _all, 0);
        if (_bytes == GltfError.BufferTooSmall)
        {
            buffer_delete(_all);
            _all = buffer_create(gltf_node_count(gltf_pose_model(_pose)) * 64, buffer_fixed, 4);
            _bytes = __gltf_pose_write_nodes(_pose, _all, 0);
        }
        if (_node >= 0 && (floor(_node) + 1) * 64 <= _bytes)
        {
            for (var _i = 0; _i < 16; _i++) _m[_i] = buffer_peek(_all, floor(_node) * 64 + _i * 4, buffer_f32);
            return _m;
        }
    }
    for (var _i = 0; _i < 16; _i++) _m[_i] = _pose != 0 ? gltf_pose_node_world(_pose, _node, _i) : gltf_node_world(_model, _node, _i);
    return _m;
}

// --------------------------------------------------------------------------------------------------------------------
// Images
// --------------------------------------------------------------------------------------------------------------------

/// @func gltf_image_write(model, image, buffer, [offset])
/// @desc Copies the encoded image file (png, jpeg...) into a buffer: gltf_image_size bytes.
/// @returns {Real} bytes written, or a negative GltfError
function gltf_image_write(_model, _image, _buffer, _offset = 0)
{
    if (!buffer_exists(_buffer)) return GltfError.InvalidArgument;
    return __gltf_grow_used(_buffer, _offset, __gltf_image_write(_model, _image, _buffer, _offset));
}

/// @func gltf_image_sprite(model, image)
/// @desc Makes a sprite of an image (png / jpeg) with sprite_add, for sprite_get_texture. Desktop / mobile: through a
///       temporary file in the save area. HTML5: from a data URL (the sprite appears once the browser decoded it).
///       Free it with sprite_delete. Images are not resized: power-of-two sizes repeat best (texture_set_repeat).
/// @returns {Asset.GMSprite|Real} the sprite, or -1
function gltf_image_sprite(_model, _image)
{
    var _mime = gltf_image_mime(_model, _image);
    if (_mime != "image/png" && _mime != "image/jpeg")
    {
        show_debug_message("GMglTF: image " + string(_image) + " is " + string(_mime) + ": sprite_add reads png and jpeg only");
        return -1;
    }
    if (gltf_is_browser())
    {
        var _size = gltf_image_size(_model, _image);
        if (_size <= 0) return -1;
        var _bytes = buffer_create(_size, buffer_fixed, 1);
        var _b64 = gltf_image_write(_model, _image, _bytes) == _size ? buffer_base64_encode(_bytes, 0, _size) : "";
        buffer_delete(_bytes);
        if (_b64 == "") return -1;
        return sprite_add("data:" + _mime + ";base64," + _b64, 1, false, false, 0, 0);
    }
    var _file = game_save_id + "gltf_image_tmp" + (_mime == "image/png" ? ".png" : ".jpg");
    if (gltf_image_save(_model, _image, _file) != GltfError.Ok) return -1;
    var _spr = sprite_add(_file, 1, false, false, 0, 0);
    file_delete(_file);
    return _spr;
}

// --------------------------------------------------------------------------------------------------------------------
// Internal
// --------------------------------------------------------------------------------------------------------------------

/// @ignore
/// Bytes an extension writes into a buffer don't move its used size (what vertex_create_buffer_from_buffer, buffer_copy
/// and buffer_save read): grow it to the end of what was written. Returns the write's result.
function __gltf_grow_used(_buffer, _offset, _written)
{
    if (_written > 0 && _offset + _written > buffer_get_used_size(_buffer)) buffer_set_used_size(_buffer, _offset + _written);
    return _written;
}

/// @ignore
/// Are these bytes text (UTF-8)? Names with broken letters stop an Android app that is being checked by the system.
function __gltf_is_text(_buffer, _offset, _length)
{
    var _p = _offset, _end = _offset + _length;
    while (_p < _end)
    {
        if (_p + 4 <= _end && (buffer_peek(_buffer, _p, buffer_u32) & 0x80808080) == 0) { _p += 4; continue; } // four plain letters
        var _b = buffer_peek(_buffer, _p, buffer_u8), _more = _b < 0x80 ? 0 : (_b >= 0xc2 && _b < 0xe0 ? 1 : (_b >= 0xe0 && _b < 0xf0 ? 2 : (_b >= 0xf0 && _b < 0xf5 ? 3 : -1)));
        if (_more < 0 || _p + _more >= _end) return false;
        repeat (_more)
        {
            _p++;
            if ((buffer_peek(_buffer, _p, buffer_u8) & 0xc0) != 0x80) return false;
        }
        _p++;
    }
    return true;
}

/// @ignore
/// Reads a file and the files it refers to (a .gltf's buffers and images, an .obj's .mtl and textures) with GameMaker's
/// own functions and adds them as memory files under the names the importer will ask for. Returns the names added.
function __gltf_files_to_memory(_name)
{
    var _added = [];
    var _buf = __gltf_file_to_memory(_name, _added);
    if (_buf < 0) return _added;
    var _slash = string_last_pos("/", _name);
    var _dir = _slash > 0 ? string_copy(_name, 1, _slash) : "";
    var _ext = string_lower(filename_ext(_name));
    var _refs = [];
    if (_ext == ".gltf")
    {
        var _json = undefined;
        try { _json = json_parse(buffer_read(_buf, buffer_text)); } catch (_e) { _json = undefined; }
        var _lists = is_struct(_json) ? [ _json[$ "buffers"], _json[$ "images"] ] : [];
        for (var _l = 0; _l < array_length(_lists); _l++)
        {
            var _arr = _lists[_l];
            if (!is_array(_arr)) continue;
            for (var _i = 0; _i < array_length(_arr); _i++)
            {
                var _uri = is_struct(_arr[_i]) ? _arr[_i][$ "uri"] : undefined;
                if (is_string(_uri) && string_pos("data:", _uri) != 1) array_push(_refs, string_replace_all(_uri, "%20", " "));
            }
        }
    }
    else if (_ext == ".obj")
    {
        // "mtllib <file>" stands near the top: no need to split a big file into lines
        var _text = buffer_read(_buf, buffer_text);
        var _at = string_pos("mtllib ", _text);
        if (_at > 0)
        {
            var _rest = string_copy(_text, _at + 7, 260);
            var _end = string_pos("\n", _rest);
            var _mtl = string_trim(_end > 0 ? string_copy(_rest, 1, _end - 1) : _rest);
            var _mbuf = __gltf_file_to_memory(_dir + _mtl, _added);
            if (_mbuf >= 0)
            {
                var _lines = string_split(buffer_read(_mbuf, buffer_text), "\n", true);
                for (var _i = 0; _i < array_length(_lines); _i++)
                {
                    // "map_Kd [options] <file>": the file is the last word
                    var _line = string_trim(_lines[_i]);
                    if (string_pos("map_", _line) != 1 && string_pos("bump ", _line) != 1 && string_pos("norm ", _line) != 1) continue;
                    var _words = string_split(_line, " ", true);
                    array_push(_refs, _words[array_length(_words) - 1]);
                }
                buffer_delete(_mbuf);
            }
        }
    }
    buffer_delete(_buf);
    for (var _i = 0; _i < array_length(_refs); _i++)
    {
        var _b = __gltf_file_to_memory(_dir + _refs[_i], _added);
        if (_b >= 0) buffer_delete(_b);
    }
    return _added;
}

/// @ignore
/// One file: the buffer it was read into (the caller deletes it), or -1. Adds its name to the list.
function __gltf_file_to_memory(_name, _added)
{
    if (array_contains(_added, _name) || !file_exists(_name)) return -1;
    var _buf = buffer_load(_name);
    if (!buffer_exists(_buf)) return -1;
    if (gltf_file_add(_name, _buf) != GltfError.Ok)
    {
        buffer_delete(_buf);
        return -1;
    }
    array_push(_added, _name);
    buffer_seek(_buf, buffer_seek_start, 0);
    return _buf;
}
