// GMglTF_VRM: VRM characters (.vrm 1.0 and 0.x, .vrma animations) on top of GMglTF. A .vrm is a .glb with more in it: which bone is which,
// expressions, where the eyes look, what swings, toon materials, and a licence. This script reads that part; GMglTF does the rest.
// Written from the public specification (github.com/vrm-c/vrm-specification). Copy it with the shaders sh_gltf_mtoon and sh_gltf_mtoon_large.
//
//     hero = gltf_vrm_load("hero.vrm");
//     hero.expression_set("happy", 1);
//     hero.look_at(player_x, player_y, player_z);
//     hero.update(delta_time / 1000000, placement);     // Step, after the pose of this frame is set
//     hero.draw(placement);                             // Draw, with a 3D camera applied

/// @ignore the bones in the specification's order
function __gltf_vrm_bones()
{
    static _names = ["hips", "spine", "chest", "upperChest", "neck", "head", "leftEye", "rightEye", "jaw",
        "leftUpperLeg", "leftLowerLeg", "leftFoot", "leftToes", "rightUpperLeg", "rightLowerLeg", "rightFoot", "rightToes",
        "leftShoulder", "leftUpperArm", "leftLowerArm", "leftHand", "rightShoulder", "rightUpperArm", "rightLowerArm", "rightHand",
        "leftThumbMetacarpal", "leftThumbProximal", "leftThumbDistal", "leftIndexProximal", "leftIndexIntermediate", "leftIndexDistal",
        "leftMiddleProximal", "leftMiddleIntermediate", "leftMiddleDistal", "leftRingProximal", "leftRingIntermediate", "leftRingDistal",
        "leftLittleProximal", "leftLittleIntermediate", "leftLittleDistal",
        "rightThumbMetacarpal", "rightThumbProximal", "rightThumbDistal", "rightIndexProximal", "rightIndexIntermediate", "rightIndexDistal",
        "rightMiddleProximal", "rightMiddleIntermediate", "rightMiddleDistal", "rightRingProximal", "rightRingIntermediate", "rightRingDistal",
        "rightLittleProximal", "rightLittleIntermediate", "rightLittleDistal"];
    return _names;
}

/// @func gltf_vrm_load(filename, [axes])
/// @desc Loads a .vrm character or a .vrma animation. filename: a file, or an included file. Free it with destroy()
/// @param {String} filename
/// @param {Real} [axes] a GltfAxes
/// @returns {Struct.GltfVrm} undefined: gltf_vrm_last_error() says why
function gltf_vrm_load(_filename, _axes = GltfAxes.ZUpLeftHanded)
{
    global.__gltf_vrm_error = "";
    if (!is_string(_filename)) { global.__gltf_vrm_error = "the filename is no text"; return undefined; }
    var _buffer = file_exists(_filename) ? buffer_load(_filename) : -1;
    if (_buffer < 0 && file_exists(string_lower(_filename))) _buffer = buffer_load(string_lower(_filename));
    if (_buffer < 0 || !buffer_exists(_buffer)) { global.__gltf_vrm_error = $"{_filename} is not there"; return undefined; }
    var _vrm = gltf_vrm_load_buffer(_buffer, _axes);
    buffer_delete(_buffer);
    return _vrm;
}

/// @func gltf_vrm_load_buffer(buffer, [axes], [offset], [size])
/// @desc The same from bytes in a buffer, a download for example
/// @param {Id.Buffer} buffer
/// @param {Real} [axes]
/// @param {Real} [offset]
/// @param {Real} [size] -1 = to the end
/// @returns {Struct.GltfVrm} undefined: gltf_vrm_last_error() says why
function gltf_vrm_load_buffer(_buffer, _axes = GltfAxes.ZUpLeftHanded, _offset = 0, _size = -1)
{
    global.__gltf_vrm_error = "";
    var _json = __gltf_glb_json(_buffer, _offset, _size);
    if (is_string(_json)) { global.__gltf_vrm_error = _json; return undefined; }
    var _ext = __gltf_vrm_part(_json, "extensions");
    if (__gltf_vrm_part(_ext, "VRMC_vrm") == undefined && __gltf_vrm_part(_ext, "VRM") == undefined && __gltf_vrm_part(_ext, "VRMC_vrm_animation") == undefined)
    {
        global.__gltf_vrm_error = "this is a .glb without a VRM part: load it with gltf_load";
        return undefined;
    }
    var _model = gltf_load_buffer(_buffer, "model.glb", _axes, GltfLoad.Default, _offset, _size);
    if (_model <= 0) { global.__gltf_vrm_error = $"GMglTF: {gltf_last_error()}"; return undefined; }
    var _vrm = undefined;
    global.__gltf_vrm_made = [];
    try { _vrm = new GltfVrm(_model, _json, _axes); }
    catch (_e)
    {
        global.__gltf_vrm_error = $"the VRM part is damaged: {is_struct(_e) ? _e.message : _e}";
        // what the half made character had already taken
        var _made = global.__gltf_vrm_made;
        for (var _i = 0; _i < array_length(_made); _i++) buffer_delete(_made[_i]);
        global.__gltf_vrm_made = [];
        gltf_destroy(_model);
        return undefined;
    }
    return _vrm;
}

/// @func gltf_vrm_last_error()
/// @desc What was wrong with the last .vrm ("" when it worked)
/// @returns {String}
function gltf_vrm_last_error() { return global.__gltf_vrm_error; }
global.__gltf_vrm_error = "";
global.__gltf_vrm_made = [];

/// @ignore the JSON of a .glb as a struct, or a text that says what is wrong
function __gltf_glb_json(_buffer, _offset, _size)
{
    if ((!is_numeric(_buffer) && !is_handle(_buffer)) || !buffer_exists(_buffer)) return "there is no such buffer";
    if (_size < 0) _size = buffer_get_size(_buffer) - _offset;
    if (_offset < 0 || _size < 20 || _offset + _size > buffer_get_size(_buffer)) return "this place is outside the buffer, or the file is too short";
    if (buffer_peek(_buffer, _offset, buffer_u32) != 0x46546c67) return "this is no .glb file";
    var _length = buffer_peek(_buffer, _offset + 12, buffer_u32);
    if (buffer_peek(_buffer, _offset + 16, buffer_u32) != 0x4e4f534a || _length + 20 > _size) return "the .glb file is damaged";
    if (buffer_get_used_size(_buffer) < _offset + _size) buffer_set_used_size(_buffer, _offset + _size);
    if (!__gltf_is_text(_buffer, _offset + 20, _length)) return "the text in the .glb file is damaged";
    var _text = buffer_create(_length + 1, buffer_fixed, 1), _json = undefined;
    buffer_copy(_buffer, _offset + 20, _length, _text, 0);
    buffer_poke(_text, _length, buffer_u8, 0);
    buffer_seek(_text, buffer_seek_start, 0);
    try { _json = json_parse(buffer_read(_text, buffer_string)); } catch (_e) { _json = "the JSON of the file is damaged"; }
    buffer_delete(_text);
    return is_struct(_json) ? _json : "the JSON of the file is damaged";
}

/// @ignore a field of a struct, whatever is there. undefined and null both give _default
function __gltf_vrm_part(_struct, _name, _default = undefined)
{
    if (!is_struct(_struct)) return _default;
    var _v = _struct[$ _name];
    return _v == undefined || _v == pointer_null ? _default : _v;
}
/// @ignore
function __gltf_vrm_number(_struct, _name, _default) { var _v = __gltf_vrm_part(_struct, _name, _default); return is_numeric(_v) ? real(_v) : _default; }
/// @ignore
function __gltf_vrm_array(_struct, _name) { var _v = __gltf_vrm_part(_struct, _name); return is_array(_v) ? _v : []; }
/// @ignore a list of numbers of a fixed length
function __gltf_vrm_numbers(_struct, _name, _default)
{
    var _v = __gltf_vrm_part(_struct, _name), _n = array_length(_default), _out = array_create(_n, 0);
    for (var _i = 0; _i < _n; _i++) _out[_i] = is_array(_v) && array_length(_v) > _i && is_numeric(_v[_i]) ? real(_v[_i]) : _default[_i];
    return _out;
}

/// @ignore a * b: first b, then a
function __gltf_quat_multiply(_a, _b)
{
    return [_a[3] * _b[0] + _a[0] * _b[3] + _a[1] * _b[2] - _a[2] * _b[1], _a[3] * _b[1] - _a[0] * _b[2] + _a[1] * _b[3] + _a[2] * _b[0],
            _a[3] * _b[2] + _a[0] * _b[1] - _a[1] * _b[0] + _a[2] * _b[3], _a[3] * _b[3] - _a[0] * _b[0] - _a[1] * _b[1] - _a[2] * _b[2]];
}
/// @ignore
function __gltf_quat_inverse(_q) { return [-_q[0], -_q[1], -_q[2], _q[3]]; }
/// @ignore
function __gltf_quat_turn(_q, _v)
{
    var _tx = 2 * (_q[1] * _v[2] - _q[2] * _v[1]), _ty = 2 * (_q[2] * _v[0] - _q[0] * _v[2]), _tz = 2 * (_q[0] * _v[1] - _q[1] * _v[0]);
    return [_v[0] + _q[3] * _tx + _q[1] * _tz - _q[2] * _ty, _v[1] + _q[3] * _ty + _q[2] * _tx - _q[0] * _tz, _v[2] + _q[3] * _tz + _q[0] * _ty - _q[1] * _tx];
}
/// @ignore the smallest turn that brings one direction to another; both have length 1
function __gltf_quat_between(_a, _b)
{
    var _d = _a[0] * _b[0] + _a[1] * _b[1] + _a[2] * _b[2];
    if (_d < -0.99999)
    {
        var _x = abs(_a[0]) < 0.9 ? 1 : 0, _y = 1 - _x, _nx = _a[1] * 0 - _a[2] * _y, _ny = _a[2] * _x, _nz = _a[0] * _y - _a[1] * _x, _n = sqrt(_nx * _nx + _ny * _ny + _nz * _nz);
        return [_nx / _n, _ny / _n, _nz / _n, 0];
    }
    var _w = 1 + _d, _qx = _a[1] * _b[2] - _a[2] * _b[1], _qy = _a[2] * _b[0] - _a[0] * _b[2], _qz = _a[0] * _b[1] - _a[1] * _b[0], _l = sqrt(_qx * _qx + _qy * _qy + _qz * _qz + _w * _w);
    return [_qx / _l, _qy / _l, _qz / _l, _w / _l];
}
/// @ignore
function __gltf_quat_slerp(_a, _b, _t)
{
    var _d = _a[0] * _b[0] + _a[1] * _b[1] + _a[2] * _b[2] + _a[3] * _b[3], _s = 1;
    if (_d < 0) { _d = -_d; _s = -1; }
    var _ka = 1 - _t, _kb = _t;
    if (_d < 0.9995)
    {
        var _angle = arccos(_d), _sin = sin(_angle);
        _ka = sin(_angle * (1 - _t)) / _sin;
        _kb = sin(_angle * _t) / _sin;
    }
    _kb *= _s;
    var _x = _a[0] * _ka + _b[0] * _kb, _y = _a[1] * _ka + _b[1] * _kb, _z = _a[2] * _ka + _b[2] * _kb, _w = _a[3] * _ka + _b[3] * _kb, _l = sqrt(_x * _x + _y * _y + _z * _z + _w * _w);
    return [_x / _l, _y / _l, _z / _l, _w / _l];
}
/// @ignore the rotation in a matrix; its scale is taken out
function __gltf_quat_of(_m, _o = 0)
{
    var _lx = max(0.000001, point_distance_3d(0, 0, 0, _m[_o], _m[_o + 1], _m[_o + 2])), _ly = max(0.000001, point_distance_3d(0, 0, 0, _m[_o + 4], _m[_o + 5], _m[_o + 6])), _lz = max(0.000001, point_distance_3d(0, 0, 0, _m[_o + 8], _m[_o + 9], _m[_o + 10]));
    var _a = _m[_o] / _lx, _b = _m[_o + 1] / _lx, _c = _m[_o + 2] / _lx, _d = _m[_o + 4] / _ly, _e = _m[_o + 5] / _ly, _f = _m[_o + 6] / _ly, _g = _m[_o + 8] / _lz, _h = _m[_o + 9] / _lz, _i = _m[_o + 10] / _lz, _s;
    if (_a + _e + _i > 0) { _s = 2 * sqrt(1 + _a + _e + _i); return [(_f - _h) / _s, (_g - _c) / _s, (_b - _d) / _s, _s / 4]; }
    if (_a > _e && _a > _i) { _s = 2 * sqrt(max(0.000001, 1 + _a - _e - _i)); return [_s / 4, (_b + _d) / _s, (_g + _c) / _s, (_f - _h) / _s]; }
    if (_e > _i) { _s = 2 * sqrt(max(0.000001, 1 + _e - _a - _i)); return [(_b + _d) / _s, _s / 4, (_f + _h) / _s, (_g - _c) / _s]; }
    _s = 2 * sqrt(max(0.000001, 1 + _i - _a - _e));
    return [(_g + _c) / _s, (_f + _h) / _s, _s / 4, (_b - _d) / _s];
}
/// @ignore a node's matrix from its place, turn and scale
function __gltf_matrix_of(_t, _q, _s)
{
    var _x = _q[0], _y = _q[1], _z = _q[2], _w = _q[3];
    return [(1 - 2 * (_y * _y + _z * _z)) * _s[0], 2 * (_x * _y + _z * _w) * _s[0], 2 * (_x * _z - _y * _w) * _s[0], 0,
            2 * (_x * _y - _z * _w) * _s[1], (1 - 2 * (_x * _x + _z * _z)) * _s[1], 2 * (_y * _z + _x * _w) * _s[1], 0,
            2 * (_x * _z + _y * _w) * _s[2], 2 * (_y * _z - _x * _w) * _s[2], (1 - 2 * (_x * _x + _y * _y)) * _s[2], 0, _t[0], _t[1], _t[2], 1];
}

/// @func GltfVrm(model, json, axes)
/// @desc A VRM character. gltf_vrm_load makes it. Fields to read: model and pose (GMglTF's, for all its functions), version ("1.0", "0.x" or
///       "animation"), meta (name, authors, licence: see docs/VRM.md), nodes (node number of every bone it has, by name), warnings.
///       Light to change: light_x, light_y, light_z (where the light goes), light_color, ambient_color.
///       wind_x, wind_y, wind_z push what swings. outline: false = without outlines
function GltfVrm(_model, _json, _axes) constructor
{
    model = _model;
    axes = _axes;
    pose = gltf_pose_create(_model);
    info = gltf_model_info(_model);
    version = "1.0";
    meta = {};
    nodes = {};
    warnings = [];
    expressions = [];
    springs = [];
    colliders = [];
    constraints = [];
    materials = [];
    light_x = -0.4;
    light_y = -0.7;
    light_z = -0.6;
    light_color = c_white;
    ambient_color = #40444c;
    wind_x = 0;
    wind_y = 0;
    wind_z = 0;
    spring_power = 1;
    outline = true;
    first_person = false;
    hidden = {};           // names of nodes that aren't drawn
    gaze = undefined;      // undefined, or { yaw, pitch }
    __target = undefined;
    __look = undefined;
    __swung = false;
    __items = undefined;
    __sprites = array_create(gltf_image_count(_model), -2);
    __joints = buffer_create(160 * 48, buffer_fixed, 4);
    __world = buffer_create(max(1, array_length(info.nodes)) * 64, buffer_fixed, 4);
    __turned = buffer_create(1280, buffer_grow, 1); // rotations on their way to the pose, all in one call
    global.__gltf_vrm_made = [__joints, __world, __turned];
    __by_name = {};
    __copies = undefined;  // copy_pose

    // ------------------------------------------------------------------------------------------------ axes
    /// @ignore a direction or place of the file in the chosen axes
    static __vector = function(_v)
    {
        switch (axes)
        {
            case GltfAxes.YUpLeftHanded: return [_v[0], _v[1], -_v[2]];
            case GltfAxes.ZUpLeftHanded: return [_v[0], _v[2], _v[1]];
            case GltfAxes.ZUpRightHanded: return [_v[0], -_v[2], _v[1]];
        }
        return [_v[0], _v[1], _v[2]];
    };
    /// @ignore the same backwards
    static __unvector = function(_v)
    {
        switch (axes)
        {
            case GltfAxes.YUpLeftHanded: return [_v[0], _v[1], -_v[2]];
            case GltfAxes.ZUpLeftHanded: return [_v[0], _v[2], _v[1]];
            case GltfAxes.ZUpRightHanded: return [_v[0], _v[2], -_v[1]];
        }
        return [_v[0], _v[1], _v[2]];
    };
    /// @ignore a rotation of the file in the chosen axes: when they mirror, it turns the other way
    static __quat = function(_q)
    {
        var _v = __vector(_q), _k = axes == GltfAxes.YUpLeftHanded || axes == GltfAxes.ZUpLeftHanded ? -1 : 1;
        return [_v[0] * _k, _v[1] * _k, _v[2] * _k, _q[3]];
    };
    /// @ignore a turn around an axis of the file, in degrees
    static __around = function(_ax, _ay, _az, _degrees)
    {
        var _s = dsin(_degrees / 2);
        return __quat([_ax * _s, _ay * _s, _az * _s, dcos(_degrees / 2)]);
    };

    // ------------------------------------------------------------------------------------------------ reading
    /// @ignore a number from the file that must be a node
    static __node = function(_n) { return is_numeric(_n) && _n >= 0 && _n < array_length(info.nodes) ? floor(_n) : -1; };

    /// @ignore
    static __read_1 = function(_ext, _json)
    {
        var _m = __gltf_vrm_part(_ext, "meta");
        static _texts = ["name", "version", "copyrightInformation", "contactInformation", "thirdPartyLicenses", "licenseUrl", "otherLicenseUrl"];
        for (var _i = 0; _i < array_length(_texts); _i++) meta[$ _texts[_i]] = string(__gltf_vrm_part(_m, _texts[_i], ""));
        meta.authors = __gltf_vrm_array(_m, "authors");
        meta.references = __gltf_vrm_array(_m, "references");
        meta.avatarPermission = string(__gltf_vrm_part(_m, "avatarPermission", "onlyAuthor"));
        meta.commercialUsage = string(__gltf_vrm_part(_m, "commercialUsage", "personalNonProfit"));
        meta.creditNotation = string(__gltf_vrm_part(_m, "creditNotation", "required"));
        meta.modification = string(__gltf_vrm_part(_m, "modification", "prohibited"));
        static _flags = ["allowExcessivelyViolentUsage", "allowExcessivelySexualUsage", "allowPoliticalOrReligiousUsage", "allowAntisocialOrHateUsage", "allowRedistribution"];
        for (var _i = 0; _i < array_length(_flags); _i++) meta[$ _flags[_i]] = bool(__gltf_vrm_number(_m, _flags[_i], 0));
        meta.thumbnail = floor(__gltf_vrm_number(_m, "thumbnailImage", -1));

        var _bones = __gltf_vrm_part(__gltf_vrm_part(_ext, "humanoid"), "humanBones"), _names = __gltf_vrm_bones();
        for (var _i = 0; _i < array_length(_names); _i++)
        {
            var _n = __node(__gltf_vrm_part(__gltf_vrm_part(_bones, _names[_i]), "node"));
            if (_n >= 0) nodes[$ _names[_i]] = _n;
        }

        var _sets = __gltf_vrm_part(_ext, "expressions"), _groups = ["preset", "custom"];
        for (var _g = 0; _g < 2; _g++)
        {
            var _set = __gltf_vrm_part(_sets, _groups[_g]);
            if (!is_struct(_set)) continue;
            var _keys = struct_get_names(_set);
            array_sort(_keys, true);
            for (var _i = 0; _i < array_length(_keys); _i++)
            {
                var _e = _set[$ _keys[_i]], _x = __expression(_keys[_i], _g == 1);
                _x.node = __node(__gltf_vrm_part(_e, "node")); // of an animation: how far it is to the side says how strong
                _x.binary = bool(__gltf_vrm_number(_e, "isBinary", 0));
                _x.mouth = string(__gltf_vrm_part(_e, "overrideMouth", "none"));
                _x.blink = string(__gltf_vrm_part(_e, "overrideBlink", "none"));
                _x.look = string(__gltf_vrm_part(_e, "overrideLookAt", "none"));
                var _list = __gltf_vrm_array(_e, "morphTargetBinds");
                for (var _k = 0; _k < array_length(_list); _k++)
                {
                    var _node_number = __node(__gltf_vrm_part(_list[_k], "node"));
                    if (_node_number >= 0) array_push(_x.morphs, { node: _node_number, target: floor(__gltf_vrm_number(_list[_k], "index", 0)), amount: __gltf_vrm_number(_list[_k], "weight", 1) });
                }
                _list = __gltf_vrm_array(_e, "materialColorBinds");
                for (var _k = 0; _k < array_length(_list); _k++)
                {
                    static _fields = { color: "color", emissionColor: "emissive", shadeColor: "shade", matcapColor: "matcap", rimColor: "rim", outlineColor: "outline" };
                    var _f = _fields[$ string(__gltf_vrm_part(_list[_k], "type", ""))];
                    if (_f != undefined) array_push(_x.colors, { material: floor(__gltf_vrm_number(_list[_k], "material", -1)), field: _f, goal: __gltf_vrm_numbers(_list[_k], "targetValue", [1, 1, 1, 1]) });
                }
                _list = __gltf_vrm_array(_e, "textureTransformBinds");
                for (var _k = 0; _k < array_length(_list); _k++)
                    array_push(_x.moves, { material: floor(__gltf_vrm_number(_list[_k], "material", -1)), size: __gltf_vrm_numbers(_list[_k], "scale", [1, 1]), offset: __gltf_vrm_numbers(_list[_k], "offset", [0, 0]) });
            }
        }

        var _look = __gltf_vrm_part(_ext, "lookAt");
        if (is_struct(_look))
        {
            __look = { bones: __gltf_vrm_part(_look, "type", "bone") != "expression", offset: __vector(__gltf_vrm_numbers(_look, "offsetFromHeadBone", [0, 0.06, 0])) };
            static _ranges = ["rangeMapHorizontalInner", "rangeMapHorizontalOuter", "rangeMapVerticalDown", "rangeMapVerticalUp"];
            static _short = ["inner", "outer", "down", "up"];
            for (var _i = 0; _i < 4; _i++)
            {
                var _r = __gltf_vrm_part(_look, _ranges[_i]);
                __look[$ _short[_i]] = [max(0.001, __gltf_vrm_number(_r, "inputMaxValue", 90)), __gltf_vrm_number(_r, "outputScale", __look.bones ? 10 : 1)];
            }
        }
        var _hide = __gltf_vrm_array(__gltf_vrm_part(_ext, "firstPerson"), "meshAnnotations");
        for (var _i = 0; _i < array_length(_hide); _i++) __view(__node(__gltf_vrm_part(_hide[_i], "node")), string(__gltf_vrm_part(_hide[_i], "type", "auto")));

        // what swings
        var _spring = __gltf_vrm_part(__gltf_vrm_part(_json, "extensions"), "VRMC_springBone"), _list = __gltf_vrm_array(_spring, "colliders");
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _shape = __gltf_vrm_part(_list[_i], "shape"), _ball = __gltf_vrm_part(_shape, "sphere"), _long = __gltf_vrm_part(_shape, "capsule"), _s = _long ?? _ball;
            array_push(colliders, { node: __node(__gltf_vrm_part(_list[_i], "node")), at: __vector(__gltf_vrm_numbers(_s, "offset", [0, 0, 0])), tail: _long == undefined ? undefined : __vector(__gltf_vrm_numbers(_long, "tail", [0, 0, 0])), radius: is_struct(_s) ? __gltf_vrm_number(_s, "radius", 0) : -1, a: [0, 0, 0], b: [0, 0, 0], r: 0 });
        }
        var _sets_of = __gltf_vrm_array(_spring, "colliderGroups");
        _list = __gltf_vrm_array(_spring, "springs");
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _own = [], _groups_of = __gltf_vrm_array(_list[_i], "colliderGroups");
            for (var _k = 0; _k < array_length(_groups_of); _k++)
            {
                var _in = is_numeric(_groups_of[_k]) && _groups_of[_k] >= 0 && _groups_of[_k] < array_length(_sets_of) ? __gltf_vrm_array(_sets_of[_groups_of[_k]], "colliders") : [];
                for (var _c = 0; _c < array_length(_in); _c++) if (is_numeric(_in[_c]) && _in[_c] >= 0 && _in[_c] < array_length(colliders)) array_push(_own, floor(_in[_c]));
            }
            var _joints = __gltf_vrm_array(_list[_i], "joints"), _chain = [];
            for (var _k = 0; _k + 1 < array_length(_joints); _k++)
            {
                var _a = __node(__gltf_vrm_part(_joints[_k], "node")), _b = __node(__gltf_vrm_part(_joints[_k + 1], "node"));
                if (_a < 0 || _b < 0) continue;
                array_push(_chain, __joint(_a, __between(_a, _b), __gltf_vrm_number(_joints[_k], "stiffness", 1), __gltf_vrm_number(_joints[_k], "gravityPower", 0),
                    __vector(__gltf_vrm_numbers(_joints[_k], "gravityDir", [0, -1, 0])), __gltf_vrm_number(_joints[_k], "dragForce", 0.5), __gltf_vrm_number(_joints[_k], "hitRadius", 0)));
            }
            if (array_length(_chain) > 0) array_push(springs, { name: string(__gltf_vrm_part(_list[_i], "name", "")), joints: _chain, colliders: _own, center: __node(__gltf_vrm_part(_list[_i], "center")) });
        }

        // bones that follow other bones
        _list = __gltf_vrm_array(_json, "nodes");
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _c1 = __gltf_vrm_part(__gltf_vrm_part(__gltf_vrm_part(_list[_i], "extensions"), "VRMC_node_constraint"), "constraint");
            static _kinds = ["roll", "aim", "rotation"];
            for (var _k = 0; _k < 3; _k++)
            {
                var _how = __gltf_vrm_part(_c1, _kinds[_k]);
                if (!is_struct(_how)) continue;
                var _from = __node(__gltf_vrm_part(_how, "source")), _axis = string(__gltf_vrm_part(_how, _k == 0 ? "rollAxis" : "aimAxis", "X"));
                var _sign = string_pos("Negative", _axis) == 1 ? -1 : 1, _letter = string_copy(_axis, string_length(_axis), 1);
                if (_from >= 0 && _from != _i) array_push(constraints, { node: _i, source: _from, kind: _k, amount: clamp(__gltf_vrm_number(_how, "weight", 1), 0, 1), axis: __vector([_letter == "X" ? _sign : 0, _letter == "Y" ? _sign : 0, _letter == "Z" ? _sign : 0]) });
            }
        }
        __order_constraints();
    };

    /// @ignore version 0.x: the same things under other names
    static __read_0 = function(_ext, _json)
    {
        version = "0.x";
        var _m = __gltf_vrm_part(_ext, "meta");
        meta.name = string(__gltf_vrm_part(_m, "title", ""));
        meta.version = string(__gltf_vrm_part(_m, "version", ""));
        meta.authors = [string(__gltf_vrm_part(_m, "author", ""))];
        meta.contactInformation = string(__gltf_vrm_part(_m, "contactInformation", ""));
        var _ref = string(__gltf_vrm_part(_m, "reference", ""));
        meta.references = _ref == "" ? [] : [_ref];
        meta.copyrightInformation = "";
        meta.thirdPartyLicenses = "";
        meta.licenseName = string(__gltf_vrm_part(_m, "licenseName", ""));
        meta.licenseUrl = meta.licenseName;
        meta.otherLicenseUrl = string(__gltf_vrm_part(_m, "otherLicenseUrl", ""));
        meta.otherPermissionUrl = string(__gltf_vrm_part(_m, "otherPermissionUrl", ""));
        static _who = { OnlyAuthor: "onlyAuthor", ExplicitlyLicensedPerson: "onlySeparatelyLicensedPerson", Everyone: "everyone" };
        meta.avatarPermission = _who[$ string(__gltf_vrm_part(_m, "allowedUserName", ""))] ?? "onlyAuthor";
        // the misspelled names are the format's own
        meta.allowExcessivelyViolentUsage = __gltf_vrm_part(_m, "violentUssageName") == "Allow";
        meta.allowExcessivelySexualUsage = __gltf_vrm_part(_m, "sexualUssageName") == "Allow";
        meta.commercialUsage = __gltf_vrm_part(_m, "commercialUssageName") == "Allow" ? "corporation" : "personalNonProfit";
        meta.allowPoliticalOrReligiousUsage = false;
        meta.allowAntisocialOrHateUsage = false;
        var _l = meta.licenseName;
        meta.allowRedistribution = _l == "CC0" || string_pos("CC_BY", _l) == 1;
        meta.creditNotation = _l == "CC0" ? "unnecessary" : "required";
        meta.modification = _l == "CC0" || (string_pos("CC_BY", _l) == 1 && string_pos("ND", _l) == 0) ? "allowModificationRedistribution" : "prohibited";
        meta.thumbnail = -1;
        var _tex = floor(__gltf_vrm_number(_m, "texture", -1));
        if (_tex >= 0 && _tex < array_length(info.textures)) meta.thumbnail = info.textures[_tex].image;

        var _bones = __gltf_vrm_array(__gltf_vrm_part(_ext, "humanoid"), "humanBones"), _known = __gltf_vrm_bones();
        for (var _i = 0; _i < array_length(_bones); _i++)
        {
            var _name = string(__gltf_vrm_part(_bones[_i], "bone", "")), _n = __node(__gltf_vrm_part(_bones[_i], "node"));
            // the thumb's bones got new names in 1.0
            if (string_pos("ThumbProximal", _name) > 0) _name = string_replace(_name, "ThumbProximal", "ThumbMetacarpal");
            else if (string_pos("ThumbIntermediate", _name) > 0) _name = string_replace(_name, "ThumbIntermediate", "ThumbProximal");
            if (_n >= 0 && array_contains(_known, _name)) nodes[$ _name] = _n;
        }

        var _groups = __gltf_vrm_array(__gltf_vrm_part(_ext, "blendShapeMaster"), "blendShapeGroups");
        static _new = { joy: "happy", angry: "angry", sorrow: "sad", fun: "relaxed", neutral: "neutral", a: "aa", i: "ih", u: "ou", e: "ee", o: "oh", blink: "blink", blink_l: "blinkLeft", blink_r: "blinkRight", lookup: "lookUp", lookdown: "lookDown", lookleft: "lookLeft", lookright: "lookRight" };
        for (var _g = 0; _g < array_length(_groups); _g++)
        {
            var _preset = _new[$ string_lower(string(__gltf_vrm_part(_groups[_g], "presetName", "")))];
            var _x = __expression(_preset ?? string(__gltf_vrm_part(_groups[_g], "name", $"custom {_g}")), _preset == undefined);
            _x.binary = bool(__gltf_vrm_number(_groups[_g], "isBinary", 0));
            var _binds = __gltf_vrm_array(_groups[_g], "binds");
            for (var _k = 0; _k < array_length(_binds); _k++)
            {
                var _mesh = __gltf_vrm_number(_binds[_k], "mesh", -1);
                for (var _i = 0; _i < array_length(info.nodes); _i++)
                    if (info.nodes[_i].mesh == _mesh && _mesh >= 0) array_push(_x.morphs, { node: _i, target: floor(__gltf_vrm_number(_binds[_k], "index", 0)), amount: __gltf_vrm_number(_binds[_k], "weight", 100) / 100 });
            }
            var _values = __gltf_vrm_array(_groups[_g], "materialValues");
            for (var _k = 0; _k < array_length(_values); _k++)
            {
                static _props = { _Color: "color", _ShadeColor: "shade", _RimColor: "rim", _OutlineColor: "outline", _EmissionColor: "emissive" };
                var _which = -1, _want = string(__gltf_vrm_part(_values[_k], "materialName", "")), _prop = string(__gltf_vrm_part(_values[_k], "propertyName", "")), _goal = __gltf_vrm_numbers(_values[_k], "targetValue", [1, 1, 1, 1]);
                for (var _i = 0; _i < array_length(info.materials); _i++) if (info.materials[_i].name == _want) _which = _i;
                if (_which < 0) continue;
                if (_props[$ _prop] != undefined) array_push(_x.colors, { material: _which, field: _props[$ _prop], goal: [__linear(_goal[0]), __linear(_goal[1]), __linear(_goal[2]), _goal[3]] });
                else if (string_pos("_MainTex_ST", _prop) == 1) array_push(_x.moves, { material: _which, size: [_goal[0], _goal[1]], offset: [_goal[2], 1 - _goal[1] - _goal[3]] });
            }
        }

        var _first = __gltf_vrm_part(_ext, "firstPerson"), _o = __gltf_vrm_part(_first, "firstPersonBoneOffset");
        if (is_struct(_first))
        {
            __look = { bones: __gltf_vrm_part(_first, "lookAtTypeName", "Bone") != "BlendShape", offset: __vector([__gltf_vrm_number(_o, "x", 0), __gltf_vrm_number(_o, "y", 0.06), 0 - __gltf_vrm_number(_o, "z", 0)]) };
            static _ranges = ["lookAtHorizontalInner", "lookAtHorizontalOuter", "lookAtVerticalDown", "lookAtVerticalUp"];
            static _short = ["inner", "outer", "down", "up"];
            for (var _i = 0; _i < 4; _i++)
            {
                var _r = __gltf_vrm_part(_first, _ranges[_i]);
                __look[$ _short[_i]] = [max(0.001, __gltf_vrm_number(_r, "xRange", 90)), __gltf_vrm_number(_r, "yRange", __look.bones ? 10 : 1)];
            }
            static _flags = { Auto: "auto", Both: "both", FirstPersonOnly: "firstPersonOnly", ThirdPersonOnly: "thirdPersonOnly" };
            var _notes = __gltf_vrm_array(_first, "meshAnnotations");
            for (var _k = 0; _k < array_length(_notes); _k++)
                for (var _i = 0; _i < array_length(info.nodes); _i++)
                    if (info.nodes[_i].mesh >= 0 && info.nodes[_i].mesh == __gltf_vrm_number(_notes[_k], "mesh", -1)) __view(_i, _flags[$ string(__gltf_vrm_part(_notes[_k], "firstPersonFlag", "Auto"))] ?? "auto");
        }

        var _second = __gltf_vrm_part(_ext, "secondaryAnimation"), _sets = __gltf_vrm_array(_second, "colliderGroups"), _numbers = [];
        for (var _i = 0; _i < array_length(_sets); _i++)
        {
            var _balls = __gltf_vrm_array(_sets[_i], "colliders"), _own = [];
            for (var _k = 0; _k < array_length(_balls); _k++)
            {
                var _at = __gltf_vrm_part(_balls[_k], "offset");
                array_push(_own, array_length(colliders));
                array_push(colliders, { node: __node(__gltf_vrm_part(_sets[_i], "node")), at: __vector([__gltf_vrm_number(_at, "x", 0), __gltf_vrm_number(_at, "y", 0), 0 - __gltf_vrm_number(_at, "z", 0)]), tail: undefined, radius: __gltf_vrm_number(_balls[_k], "radius", 0), a: [0, 0, 0], b: [0, 0, 0], r: 0 });
            }
            array_push(_numbers, _own);
        }
        var _chains = __gltf_vrm_array(_second, "boneGroups");
        for (var _i = 0; _i < array_length(_chains); _i++)
        {
            var _own = [], _used = __gltf_vrm_array(_chains[_i], "colliderGroups"), _roots = __gltf_vrm_array(_chains[_i], "bones"), _g0 = __gltf_vrm_part(_chains[_i], "gravityDir");
            for (var _k = 0; _k < array_length(_used); _k++) if (is_numeric(_used[_k]) && _used[_k] >= 0 && _used[_k] < array_length(_numbers)) _own = array_concat(_own, _numbers[_used[_k]]);
            var _set = { stiff: __gltf_vrm_number(_chains[_i], "stiffiness", 1), power: __gltf_vrm_number(_chains[_i], "gravityPower", 0), down: __vector([__gltf_vrm_number(_g0, "x", 0), __gltf_vrm_number(_g0, "y", -1), 0 - __gltf_vrm_number(_g0, "z", 0)]), drag: __gltf_vrm_number(_chains[_i], "dragForce", 0.4), radius: __gltf_vrm_number(_chains[_i], "hitRadius", 0.02) };
            for (var _k = 0; _k < array_length(_roots); _k++)
            {
                var _root = __node(_roots[_k]), _joints = [];
                if (_root < 0) continue;
                __branch(_root, _set, _joints, 0);
                if (array_length(_joints) > 0) array_push(springs, { name: string(__gltf_vrm_part(_chains[_i], "comment", "")), joints: _joints, colliders: _own, center: __node(__gltf_vrm_part(_chains[_i], "center")) });
            }
        }
    };

    /// @ignore 0.x: a bone and everything under it swings
    static __branch = function(_n, _set, _joints, _depth)
    {
        if (_depth > 100 || array_length(_joints) > 1000) return;
        var _node_info = info.nodes[_n], _down = _node_info.children, _axis;
        if (array_length(_down) > 0) _axis = __between(_n, _down[0]);
        else
        {
            // the last bone: as if there were one more, 7 cm on, the way it came
            var _up = _node_info.parent < 0 ? [0, 0, 0] : [_node_info.world[12] - info.nodes[_node_info.parent].world[12], _node_info.world[13] - info.nodes[_node_info.parent].world[13], _node_info.world[14] - info.nodes[_node_info.parent].world[14]];
            var _l = point_distance_3d(0, 0, 0, _up[0], _up[1], _up[2]);
            _axis = _l < 0.0001 ? undefined : __gltf_quat_turn(__gltf_quat_inverse(__gltf_quat_of(_node_info.world)), [_up[0] / _l * 0.07, _up[1] / _l * 0.07, _up[2] / _l * 0.07]);
        }
        if (_axis != undefined) array_push(_joints, __joint(_n, _axis, _set.stiff, _set.power, _set.down, _set.drag, _set.radius));
        for (var _i = 0; _i < array_length(_down); _i++) __branch(_down[_i], _set, _joints, _depth + 1);
    };

    /// @ignore where node b is, seen from node a, at rest
    static __between = function(_a, _b)
    {
        var _wa = info.nodes[_a].world, _wb = info.nodes[_b].world, _d = [_wb[12] - _wa[12], _wb[13] - _wa[13], _wb[14] - _wa[14]];
        return __gltf_quat_turn(__gltf_quat_inverse(__gltf_quat_of(_wa)), _d);
    };

    /// @ignore
    static __joint = function(_n, _axis, _stiff, _power, _down, _drag, _radius)
    {
        var _l = point_distance_3d(0, 0, 0, _axis[0], _axis[1], _axis[2]), _i = info.nodes[_n];
        if (_l < 0.0001) { _axis = __vector([0, 1, 0]); }
        else _axis = [_axis[0] / _l, _axis[1] / _l, _axis[2] / _l];
        return { node: _n, up: _i.parent, axis: _axis, long: _l, stiffness: _stiff, gravity: _power, down: _down, drag: clamp(_drag, 0, 1), radius: _radius,
                 rest_t: _i.translation, rest_q: _i.rotation, rest_s: _i.scale, x: 0, y: 0, z: 0, px: 0, py: 0, pz: 0 };
    };

    /// @ignore
    static __expression = function(_name, _custom)
    {
        var _x = __by_name[$ _name];
        if (_x != undefined) return _x;
        _x = { name: _name, node: -1, custom: _custom, value: 0, binary: false, mouth: "none", blink: "none", look: "none", morphs: [], colors: [], moves: [], kind: 0, strength: 0 };
        if (!_custom)
        {
            static _kinds = { aa: 1, ih: 1, ou: 1, ee: 1, oh: 1, blink: 2, blinkLeft: 2, blinkRight: 2, lookUp: 3, lookDown: 3, lookLeft: 3, lookRight: 3 };
            _x.kind = _kinds[$ _name] ?? 0;
        }
        __by_name[$ _name] = _x;
        array_push(expressions, _x);
        return _x;
    };

    /// @ignore
    static __view = function(_n, _kind) { if (_n >= 0) __views[$ string(_n)] = _kind; };
    __views = {};

    /// @ignore those whose source follows something itself come later
    static __order_constraints = function()
    {
        var _left = constraints, _done = [], _rounds = array_length(_left) + 1;
        constraints = [];
        repeat (_rounds)
        {
            var _next = [];
            for (var _i = 0; _i < array_length(_left); _i++)
            {
                var _free = true;
                for (var _k = 0; _k < array_length(_left); _k++) if (_k != _i && __is_under(_left[_i].source, _left[_k].node)) _free = false;
                array_push(_free ? constraints : _next, _left[_i]);
            }
            _left = _next;
            if (array_length(_left) == 0) return;
        }
        array_push(warnings, $"{array_length(_left)} bones follow each other in a circle: they are left out");
    };
    /// @ignore
    static __is_under = function(_n, _top)
    {
        repeat (1000)
        {
            if (_n < 0) return false;
            if (_n == _top) return true;
            _n = info.nodes[_n].parent;
        }
        return false;
    };

    /// @ignore a colour as screens have it -> as light adds up
    static __linear = function(_c) { return power(clamp(_c, 0, 1), 2.2); };

    /// @ignore the number of the picture of a texture in the file, -1 = none
    static __image = function(_struct, _name)
    {
        var _t = __gltf_vrm_part(_struct, _name), _i = is_struct(_t) ? __gltf_vrm_number(_t, "index", -1) : (is_numeric(_t) ? _t : -1);
        return _i >= 0 && _i < array_length(info.textures) ? info.textures[_i].image : -1;
    };

    /// @ignore
    static __read_materials = function(_ext, _json)
    {
        var _list = __gltf_vrm_array(_json, "materials"), _old = __gltf_vrm_array(_ext, "materialProperties");
        for (var _i = 0; _i < array_length(info.materials); _i++)
        {
            var _g = info.materials[_i], _tex = _g.base_color_texture, _em = _g.emissive_texture, _s = _g.emissive_strength;
            var _m = {
                name: _g.name, toon: false, unlit: _g.unlit, alpha: _g.alpha_mode, cutoff: _g.alpha_mode == "MASK" ? _g.alpha_cutoff : 0, two_sides: _g.double_sided, write_depth: _g.alpha_mode != "BLEND", order: 0,
                color: _g.base_color, picture: is_struct(_tex) ? _tex.image : -1, emissive: [_g.emissive[0] * _s, _g.emissive[1] * _s, _g.emissive[2] * _s], emissive_picture: is_struct(_em) ? _em.image : -1,
                shade: [_g.base_color[0] * 0.55, _g.base_color[1] * 0.55, _g.base_color[2] * 0.6], shade_picture: is_struct(_tex) ? _tex.image : -1, shift: 0, toony: 0.5, gi: 0.9,
                matcap: [1, 1, 1], matcap_picture: -1, rim: [0, 0, 0], rim_power: 5, rim_lift: 0, rim_mix: 1, rim_picture: -1,
                outline_kind: 0, outline_width: 0, outline: [0, 0, 0], outline_mix: 1, outline_picture: -1, scroll: [0, 0, 0], size: [1, 1], offset: [0, 0]
            };
            if (is_struct(_tex) && _tex.has_transform) { _m.size = _tex.uv_scale; _m.offset = _tex.offset; }
            var _t = _i < array_length(_list) ? __gltf_vrm_part(__gltf_vrm_part(_list[_i], "extensions"), "VRMC_materials_mtoon") : undefined;
            var _p = _i < array_length(_old) ? _old[_i] : undefined;
            if (is_struct(_t))
            {
                _m.toon = true;
                _m.unlit = false;
                _m.shade = __gltf_vrm_numbers(_t, "shadeColorFactor", [0, 0, 0]);
                _m.shade_picture = __image(_t, "shadeMultiplyTexture");
                _m.shift = __gltf_vrm_number(_t, "shadingShiftFactor", 0);
                _m.toony = __gltf_vrm_number(_t, "shadingToonyFactor", 0.9);
                _m.gi = __gltf_vrm_number(_t, "giEqualizationFactor", 0.9);
                _m.matcap = __gltf_vrm_numbers(_t, "matcapFactor", [1, 1, 1]);
                _m.matcap_picture = __image(_t, "matcapTexture");
                _m.rim = __gltf_vrm_numbers(_t, "parametricRimColorFactor", [0, 0, 0]);
                _m.rim_power = max(0.00001, __gltf_vrm_number(_t, "parametricRimFresnelPowerFactor", 5));
                _m.rim_lift = __gltf_vrm_number(_t, "parametricRimLiftFactor", 0);
                _m.rim_mix = __gltf_vrm_number(_t, "rimLightingMixFactor", 1);
                _m.rim_picture = __image(_t, "rimMultiplyTexture");
                var _mode = __gltf_vrm_part(_t, "outlineWidthMode", "none");
                _m.outline_kind = _mode == "worldCoordinates" ? 1 : (_mode == "screenCoordinates" ? 2 : 0);
                _m.outline_width = __gltf_vrm_number(_t, "outlineWidthFactor", 0);
                _m.outline = __gltf_vrm_numbers(_t, "outlineColorFactor", [0, 0, 0]);
                _m.outline_mix = __gltf_vrm_number(_t, "outlineLightingMixFactor", 1);
                _m.outline_picture = __image(_t, "outlineWidthMultiplyTexture");
                _m.scroll = [__gltf_vrm_number(_t, "uvAnimationScrollXSpeedFactor", 0), __gltf_vrm_number(_t, "uvAnimationScrollYSpeedFactor", 0), __gltf_vrm_number(_t, "uvAnimationRotationSpeedFactor", 0)];
                _m.order = __gltf_vrm_number(_t, "renderQueueOffsetNumber", 0);
                if (__gltf_vrm_part(_t, "transparentWithZWrite", false)) _m.write_depth = true;
                if (__gltf_vrm_part(_t, "shadingShiftTexture") != undefined || __gltf_vrm_part(_t, "uvAnimationMaskTexture") != undefined) array_push(warnings, $"material {_m.name}: the pictures for its shade's place and for moving parts aren't used");
            }
            else if (is_struct(_p) && string_pos("MToon", string(__gltf_vrm_part(_p, "shader", ""))) > 0)
            {
                var _f = __gltf_vrm_part(_p, "floatProperties"), _v = __gltf_vrm_part(_p, "vectorProperties"), _x = __gltf_vrm_part(_p, "textureProperties");
                var _c = __gltf_vrm_numbers(_v, "_Color", [1, 1, 1, 1]), _sc = __gltf_vrm_numbers(_v, "_ShadeColor", [0.97, 0.81, 0.86]), _rc = __gltf_vrm_numbers(_v, "_RimColor", [0, 0, 0]), _oc = __gltf_vrm_numbers(_v, "_OutlineColor", [0, 0, 0]), _ec = __gltf_vrm_numbers(_v, "_EmissionColor", [0, 0, 0]);
                var _shift = __gltf_vrm_number(_f, "_ShadeShift", 0), _far = lerp(1, _shift, __gltf_vrm_number(_f, "_ShadeToony", 0.9)), _st = __gltf_vrm_numbers(_v, "_MainTex", [0, 0, 1, 1]);
                _m.toon = true;
                _m.unlit = false;
                _m.color = [__linear(_c[0]), __linear(_c[1]), __linear(_c[2]), _c[3]];
                _m.shade = [__linear(_sc[0]), __linear(_sc[1]), __linear(_sc[2])];
                _m.emissive = _ec; // these are light already
                _m.picture = __image(_x, "_MainTex");
                _m.shade_picture = __image(_x, "_ShadeTexture");
                _m.emissive_picture = __image(_x, "_EmissionMap");
                // where the shade begins and ends -> its middle and how sharp it is
                _m.toony = clamp((2 - (_far - _shift)) / 2, 0, 1);
                _m.shift = clamp(-(_far + _shift) / 2, -1, 1);
                _m.matcap_picture = __image(_x, "_SphereAdd");
                _m.rim = [__linear(_rc[0]), __linear(_rc[1]), __linear(_rc[2])];
                _m.rim_power = max(0.00001, __gltf_vrm_number(_f, "_RimFresnelPower", 1));
                _m.rim_lift = __gltf_vrm_number(_f, "_RimLift", 0);
                _m.rim_mix = __gltf_vrm_number(_f, "_RimLightingMix", 0);
                _m.rim_picture = __image(_x, "_RimTexture");
                _m.outline_kind = clamp(floor(__gltf_vrm_number(_f, "_OutlineWidthMode", 0)), 0, 2);
                _m.outline_width = __gltf_vrm_number(_f, "_OutlineWidth", 0) * (_m.outline_kind == 2 ? 0.005 : 0.01); // centimetres
                _m.outline = [__linear(_oc[0]), __linear(_oc[1]), __linear(_oc[2])];
                _m.outline_mix = __gltf_vrm_number(_f, "_OutlineColorMode", 0) == 0 ? 0 : __gltf_vrm_number(_f, "_OutlineLightingMix", 1);
                _m.outline_picture = __image(_x, "_OutlineWidthTexture");
                _m.scroll = [__gltf_vrm_number(_f, "_UvAnimScrollX", 0), 0 - __gltf_vrm_number(_f, "_UvAnimScrollY", 0), __gltf_vrm_number(_f, "_UvAnimRotation", 0) * 2 * pi];
                _m.size = [_st[2], _st[3]];
                _m.offset = [_st[0], 1 - _st[3] - _st[1]];
                static _alphas = ["OPAQUE", "MASK", "BLEND", "BLEND"];
                var _blend = clamp(floor(__gltf_vrm_number(_f, "_BlendMode", 0)), 0, 3);
                _m.alpha = _alphas[_blend];
                _m.cutoff = _blend == 1 ? __gltf_vrm_number(_f, "_Cutoff", 0.5) : 0;
                _m.write_depth = _blend != 2;
                _m.two_sides = __gltf_vrm_number(_f, "_CullMode", 2) == 0;
            }
            // what expressions change starts here every frame
            _m.base = { color: variable_clone(_m.color), shade: variable_clone(_m.shade), emissive: variable_clone(_m.emissive), matcap: variable_clone(_m.matcap), rim: variable_clone(_m.rim), outline: variable_clone(_m.outline), size: variable_clone(_m.size), offset: variable_clone(_m.offset) };
            array_push(materials, _m);
        }
    };

    // ------------------------------------------------------------------------------------------------ bones
    /// @desc The node number of a bone ("head", "leftUpperArm", ...: see docs/VRM.md), -1 = this character hasn't got it.
    ///       For gltf_pose_node_matrix(vrm.pose, vrm.bone("rightHand")) and the like
    static bone = function(_name) { return nodes[$ string(_name)] ?? -1; };

    /// @desc The names of the bones it has
    static bone_names = function()
    {
        var _all = __gltf_vrm_bones(), _own = [];
        for (var _i = 0; _i < array_length(_all); _i++) if (nodes[$ _all[_i]] != undefined) array_push(_own, _all[_i]);
        return _own;
    };

    /// @desc Turns a bone from its rest, as seen with the character standing in front: the same call does the same to every VRM.
    ///       Degrees. side: around the axis to the character's left (a head nods down, arms and legs swing back). up: around the axis upwards
    ///       (towards its left). front: around the axis to the front (the head tilts to its right; the left arm goes up)
    static bone_turn = function(_name, _side, _up = 0, _front = 0)
    {
        var _n = bone(_name);
        if (_n < 0) return false;
        var _turn = __gltf_quat_multiply(__around(0, 1, 0, _up), __gltf_quat_multiply(__around(1, 0, 0, _side), __around(0, 0, 1, _front)));
        __set_turn(_n, _turn);
        return true;
    };

    /// @ignore a turn in the model's space, from the rest pose, for a node
    static __set_turn = function(_n, _turn)
    {
        var _i = info.nodes[_n], _q = _i.rotation;
        if (_turn[3] < 0.9999999)
        {
            // 0.x characters look the other way
            if (version == "0.x") _turn = __gltf_quat_multiply(__gltf_quat_multiply(__half, _turn), __gltf_quat_inverse(__half));
            var _up = _i.parent < 0 ? [0, 0, 0, 1] : __gltf_quat_of(info.nodes[_i.parent].world);
            _q = __gltf_quat_multiply(__gltf_quat_multiply(__gltf_quat_multiply(__gltf_quat_inverse(_up), _turn), _up), _i.rotation);
        }
        gltf_pose_set_rotation(pose, _n, _q[0], _q[1], _q[2], _q[3]);
    };

    /// @desc Takes the pose of another VRM or of a .vrma animation: bone by bone by name, whatever the skeletons look like.
    ///       other: a GltfVrm. Set its pose first: gltf_pose_apply(other.pose, animation, time, 1, true). move: take the hips' place too
    static copy_pose = function(_other, _move = true)
    {
        if (model < 0 || !is_struct(_other) || _other[$ "pose"] == undefined || _other[$ "model"] == undefined || _other.model < 0) return false;
        if (__copies == undefined || __copies.other != _other || __copies.model != _other.model) __copies = __copy_table(_other);
        _other.__worlds();
        var _list = __copies.list, _ix = __copies.places[0], _iy = __copies.places[1], _iz = __copies.places[2], _sx = __copies.signs[0], _sy = __copies.signs[1], _sz = __copies.signs[2];
        var _turns = array_create(array_length(_other.info.nodes), undefined);
        buffer_seek(__turned, buffer_seek_start, 0);
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _e = _list[_i], _to = _e.to, _from = _e.from, _u = _e.parent, _a = _turns[_from], _b = _e.none;
            if (_a == undefined) { _a = __gltf_quat_of(_other.__node_world(_from)); _turns[_from] = _a; }
            if (_u >= 0)
            {
                _b = _turns[_u];
                if (_b == undefined) { _b = __gltf_quat_of(_other.__node_world(_u)); _turns[_u] = _b; }
            }
            // _e.before * (the parent's turn, backwards) * (its turn) * _e.after, with the axes of this character
            var _l = _e.before, _k = _e.after, _ax = _a[0], _ay = _a[1], _az = _a[2], _aw = _a[3], _bx = -_b[0], _by = -_b[1], _bz = -_b[2], _bw = _b[3];
            var _ox = _bw * _ax + _bx * _aw + _by * _az - _bz * _ay, _oy = _bw * _ay - _bx * _az + _by * _aw + _bz * _ax, _oz = _bw * _az + _bx * _ay - _by * _ax + _bz * _aw, _ow = _bw * _aw - _bx * _ax - _by * _ay - _bz * _az;
            var _own = [_ox, _oy, _oz];
            _bx = _own[_ix] * _sx; _by = _own[_iy] * _sy; _bz = _own[_iz] * _sz;
            _ax = _l[3] * _bx + _l[0] * _ow + _l[1] * _bz - _l[2] * _by; _ay = _l[3] * _by - _l[0] * _bz + _l[1] * _ow + _l[2] * _bx; _az = _l[3] * _bz + _l[0] * _by - _l[1] * _bx + _l[2] * _ow; _aw = _l[3] * _ow - _l[0] * _bx - _l[1] * _by - _l[2] * _bz;
            __turn(_to, _aw * _k[0] + _ax * _k[3] + _ay * _k[2] - _az * _k[1], _aw * _k[1] - _ax * _k[2] + _ay * _k[3] + _az * _k[0], _aw * _k[2] + _ax * _k[1] - _ay * _k[0] + _az * _k[3], _aw * _k[3] - _ax * _k[0] - _ay * _k[1] - _az * _k[2]);
            if (_e.hips && _move)
            {
                var _f = _other.info.nodes[_from], _m = _other.__node_world(_from), _t = info.nodes[_to], _tall = abs(__unvector([_t.world[12], _t.world[13], _t.world[14]])[1]) / max(0.001, abs(_other.__unvector([_f.world[12], _f.world[13], _f.world[14]])[1]));
                var _d = _other.__unvector([(_m[12] - _f.world[12]) * _tall, (_m[13] - _f.world[13]) * _tall, (_m[14] - _f.world[14]) * _tall]);
                if ((_other.version == "0.x") != (version == "0.x")) { _d[0] = -_d[0]; _d[2] = -_d[2]; }
                var _up = _t.parent < 0 ? [0, 0, 0, 1] : __gltf_quat_of(info.nodes[_t.parent].world), _v = __gltf_quat_turn(__gltf_quat_inverse(_up), __vector(_d));
                gltf_pose_set_translation(pose, _to, _t.translation[0] + _v[0], _t.translation[1] + _v[1], _t.translation[2] + _v[2]);
            }
        }
        gltf_pose_set_rotations(pose, __turned, array_length(_list));
        // an animation's expressions
        if (_other.version == "animation") for (var _i = 0; _i < array_length(_other.expressions); _i++)
        {
            var _x = _other.expressions[_i];
            if (_x.node < 0) continue;
            var _m = _other.__node_world(_x.node);
            expression_set(_x.name, _other.__unvector([_m[12], _m[13], _m[14]])[0]);
        }
        return true;
    };
    /// @ignore what copy_pose needs of each bone, worked out once for a pair of characters
    static __copy_table = function(_other)
    {
        var _names = __gltf_vrm_bones(), _list = [], _p = __quat(_other.__unquat([1, 2, 3, 0])), _none = [0, 0, 0, 1];
        for (var _i = 0; _i < array_length(_names); _i++)
        {
            var _to = nodes[$ _names[_i]], _from = _other.nodes[$ _names[_i]];
            if (_to == undefined || _from == undefined) continue;
            var _f = _other.info.nodes[_from], _t = info.nodes[_to];
            var _rest = _f.parent < 0 ? _none : __gltf_quat_of(_other.info.nodes[_f.parent].world), _up = _t.parent < 0 ? _none : __gltf_quat_of(info.nodes[_t.parent].world);
            var _before = __quat(_other.__unquat(_rest)), _after = __quat(_other.__unquat(__gltf_quat_multiply(__gltf_quat_inverse(_f.rotation), __gltf_quat_inverse(_rest))));
            // 0.x characters look the other way
            if (_other.version == "0.x") { _before = __gltf_quat_multiply(__gltf_quat_inverse(__half), _before); _after = __gltf_quat_multiply(_after, __half); }
            if (version == "0.x") { _before = __gltf_quat_multiply(__half, _before); _after = __gltf_quat_multiply(_after, __gltf_quat_inverse(__half)); }
            array_push(_list, { to: _to, from: _from, parent: _f.parent, none: _none, hips: _i == 0, before: __gltf_quat_multiply(__gltf_quat_inverse(_up), _before), after: __gltf_quat_multiply(__gltf_quat_multiply(_after, _up), _t.rotation) });
        }
        return { other: _other, model: _other.model, list: _list, places: [round(abs(_p[0])) - 1, round(abs(_p[1])) - 1, round(abs(_p[2])) - 1], signs: [sign(_p[0]), sign(_p[1]), sign(_p[2])] };
    };
    /// @ignore
    static __unquat = function(_q)
    {
        var _v = __unvector(_q), _k = axes == GltfAxes.YUpLeftHanded || axes == GltfAxes.ZUpLeftHanded ? -1 : 1;
        return [_v[0] * _k, _v[1] * _k, _v[2] * _k, _q[3]];
    };

    /// @desc Back to the rest pose, arms to the sides
    static reset_pose = function() { gltf_pose_reset(pose); };

    /// @desc The matrix to draw with: a placement of yours, with the half turn that 0.x characters need so that all look the same way
    static matrix = function(_placement) { return version == "0.x" ? matrix_multiply(__half_matrix, _placement) : _placement; };

    // ------------------------------------------------------------------------------------------------ expressions and eyes
    /// @desc The names of its expressions. Usual ones: happy, angry, sad, relaxed, surprised, aa, ih, ou, ee, oh, blink, blinkLeft, blinkRight
    static expression_names = function()
    {
        var _names = [];
        for (var _i = 0; _i < array_length(expressions); _i++) array_push(_names, expressions[_i].name);
        return _names;
    };
    /// @desc How strong an expression is, 0 to 1. It shows with the next update. false = it hasn't got this one
    static expression_set = function(_name, _value)
    {
        var _x = __by_name[$ string(_name)];
        if (_x == undefined || !is_numeric(_value)) return false;
        _x.value = clamp(_value, 0, 1);
        return true;
    };
    /// @desc
    static expression_get = function(_name) { var _x = __by_name[$ string(_name)]; return _x == undefined ? 0 : _x.value; };
    /// @desc All expressions to 0
    static expression_clear = function() { for (var _i = 0; _i < array_length(expressions); _i++) expressions[_i].value = 0; };

    /// @desc The eyes follow this place in the room, from the next update on
    static look_at = function(_x, _y, _z) { __target = [_x, _y, _z]; };
    /// @desc The eyes look this way: degrees to the character's left, and down
    static look = function(_left, _down) { __target = undefined; gaze = { yaw: _left, pitch: _down }; };
    /// @desc The eyes look ahead
    static look_off = function() { __target = undefined; gaze = undefined; __eye("leftEye", 0, 0); __eye("rightEye", 0, 0); __gaze_of(0, 0); };

    /// @ignore
    static __range = function(_v, _r) { return min(abs(_v), _r[0]) / _r[0] * _r[1]; };
    /// @ignore
    static __eye = function(_name, _yaw, _pitch) { bone_turn(_name, _pitch, _yaw, 0); };
    /// @ignore
    static __gaze_of = function(_yaw, _pitch)
    {
        if (__look == undefined || __look.bones) return;
        expression_set("lookLeft", _yaw > 0 ? __range(_yaw, __look.outer) : 0);
        expression_set("lookRight", _yaw < 0 ? __range(_yaw, __look.outer) : 0);
        expression_set("lookDown", _pitch > 0 ? __range(_pitch, __look.down) : 0);
        expression_set("lookUp", _pitch < 0 ? __range(_pitch, __look.up) : 0);
    };
    /// @ignore
    static __apply_look = function(_place)
    {
        var _head = bone("head");
        if (__look == undefined || _head < 0) return;
        if (__target != undefined)
        {
            // where the target is, seen from the head as it stood at rest
            var _m = matrix_multiply(__node_world(_head), _place), _at = matrix_transform_vertex(_m, __look.offset[0], __look.offset[1], __look.offset[2]);
            var _q = __gltf_quat_multiply(__gltf_quat_of(_m), __gltf_quat_inverse(__gltf_quat_of(info.nodes[_head].world)));
            var _v = __unvector(__gltf_quat_turn(__gltf_quat_inverse(_q), [__target[0] - _at[0], __target[1] - _at[1], __target[2] - _at[2]]));
            if (version == "0.x") { _v[0] = -_v[0]; _v[2] = -_v[2]; }
            gaze = { yaw: radtodeg(arctan2(_v[0], _v[2])), pitch: radtodeg(arctan2(-_v[1], point_distance(0, 0, _v[0], _v[2]))) };
        }
        if (gaze == undefined) return;
        var _yaw = gaze.yaw, _pitch = gaze.pitch;
        if (!__look.bones) { __gaze_of(_yaw, _pitch); return; }
        var _p = _pitch > 0 ? __range(_pitch, __look.down) : 0 - __range(_pitch, __look.up);
        __eye("leftEye", _yaw > 0 ? __range(_yaw, __look.outer) : 0 - __range(_yaw, __look.inner), _p);
        __eye("rightEye", _yaw > 0 ? __range(_yaw, __look.inner) : 0 - __range(_yaw, __look.outer), _p);
    };

    /// @ignore
    static __apply_expressions = function()
    {
        var _n = array_length(expressions);
        if (_n == 0) return;
        var _mouth = 0, _blink = 0, _look = 0;
        for (var _i = 0; _i < _n; _i++)
        {
            var _x = expressions[_i];
            _x.strength = _x.binary ? (_x.value > 0.5 ? 1 : 0) : _x.value;
            if (_x.strength <= 0) continue;
            // a mood can hold back the mouth, the lids and the eyes; not those of its own kind
            if (_x.kind != 1) _mouth += _x.mouth == "block" ? 1 : (_x.mouth == "blend" ? _x.strength : 0);
            if (_x.kind != 2) _blink += _x.blink == "block" ? 1 : (_x.blink == "blend" ? _x.strength : 0);
            if (_x.kind != 3) _look += _x.look == "block" ? 1 : (_x.look == "blend" ? _x.strength : 0);
        }
        var _hold = [0, min(1, _mouth), min(1, _blink), min(1, _look)], _sums = {}, _keys = __morph_keys;
        for (var _i = 0; _i < array_length(materials); _i++)
        {
            var _m = materials[_i];
            if (!_m.changes) continue;
            array_copy(_m.color, 0, _m.base.color, 0, 4);
            array_copy(_m.shade, 0, _m.base.shade, 0, 3);
            array_copy(_m.emissive, 0, _m.base.emissive, 0, 3);
            array_copy(_m.matcap, 0, _m.base.matcap, 0, 3);
            array_copy(_m.rim, 0, _m.base.rim, 0, 3);
            array_copy(_m.outline, 0, _m.base.outline, 0, 3);
            array_copy(_m.size, 0, _m.base.size, 0, 2);
            array_copy(_m.offset, 0, _m.base.offset, 0, 2);
        }
        for (var _i = 0; _i < array_length(_keys); _i++) _keys[_i].sum = 0;
        for (var _i = 0; _i < _n; _i++)
        {
            var _x = expressions[_i], _s = _x.strength;
            if (_x.kind > 0 && _hold[_x.kind] > 0) _s = _x.binary ? 0 : _s * (1 - _hold[_x.kind]);
            if (_s <= 0) continue;
            for (var _k = 0; _k < array_length(_x.morphs); _k++) _x.morphs[_k].key.sum += _x.morphs[_k].amount * _s;
            for (var _k = 0; _k < array_length(_x.colors); _k++)
            {
                var _c = _x.colors[_k];
                if (_c.material < 0 || _c.material >= array_length(materials)) continue;
                var _now = materials[_c.material][$ _c.field], _base = materials[_c.material].base[$ _c.field];
                for (var _j = 0; _j < array_length(_now); _j++) _now[_j] += (_c.goal[_j] - _base[_j]) * _s;
            }
            for (var _k = 0; _k < array_length(_x.moves); _k++)
            {
                var _t = _x.moves[_k];
                if (_t.material < 0 || _t.material >= array_length(materials)) continue;
                var _mm = materials[_t.material];
                for (var _j = 0; _j < 2; _j++)
                {
                    _mm.size[_j] += (_t.size[_j] - _mm.base.size[_j]) * _s;
                    _mm.offset[_j] += (_t.offset[_j] - _mm.base.offset[_j]) * _s;
                }
            }
        }
        for (var _i = 0; _i < array_length(_keys); _i++)
        {
            var _k = _keys[_i];
            if (_k.sum != _k.last) { gltf_pose_set_weight(pose, _k.node, _k.target, _k.sum); _k.last = _k.sum; }
        }
    };

    /// @ignore every morph target that an expression moves, once
    static __index_morphs = function()
    {
        var _seen = {};
        __morph_keys = [];
        for (var _i = 0; _i < array_length(materials); _i++) materials[_i].changes = false;
        for (var _i = 0; _i < array_length(expressions); _i++)
        {
            var _x = expressions[_i];
            for (var _k = 0; _k < array_length(_x.morphs); _k++)
            {
                var _name = $"{_x.morphs[_k].node}/{_x.morphs[_k].target}";
                if (_seen[$ _name] == undefined)
                {
                    _seen[$ _name] = { node: _x.morphs[_k].node, target: _x.morphs[_k].target, sum: 0, last: 0 };
                    array_push(__morph_keys, _seen[$ _name]);
                }
                _x.morphs[_k].key = _seen[$ _name];
            }
            for (var _k = 0; _k < array_length(_x.colors); _k++) if (_x.colors[_k].material >= 0 && _x.colors[_k].material < array_length(materials)) materials[_x.colors[_k].material].changes = true;
            for (var _k = 0; _k < array_length(_x.moves); _k++) if (_x.moves[_k].material >= 0 && _x.moves[_k].material < array_length(materials)) materials[_x.moves[_k].material].changes = true;
        }
    };

    // ------------------------------------------------------------------------------------------------ what follows and what swings
    /// @ignore a node's matrix in the model, from the last __worlds()
    static __node_world = function(_n)
    {
        if (_n < 0) return matrix_build_identity();
        var _m = array_create(16, 0), _o = _n * 64;
        for (var _i = 0; _i < 16; _i++) _m[_i] = buffer_peek(__world, _o + _i * 4, buffer_f32);
        return _m;
    };
    /// @ignore
    static __turn = function(_node, _x, _y, _z, _w)
    {
        buffer_write(__turned, buffer_s32, _node);
        buffer_write(__turned, buffer_f32, _x);
        buffer_write(__turned, buffer_f32, _y);
        buffer_write(__turned, buffer_f32, _z);
        buffer_write(__turned, buffer_f32, _w);
    };
    /// @ignore
    static __worlds = function() { gltf_pose_write_nodes(pose, __world); };

    /// @ignore
    static __apply_constraints = function()
    {
        for (var _i = 0; _i < array_length(constraints); _i++)
        {
            var _c = constraints[_i], _d = info.nodes[_c.node], _s = info.nodes[_c.source], _rest = _d.rotation, _to;
            __worlds();
            var _up = _d.parent < 0 ? [0, 0, 0, 1] : __gltf_quat_of(__node_world(_d.parent)), _src = __node_world(_c.source);
            if (_c.kind == 1)
            {
                var _own = matrix_multiply(__gltf_matrix_of(_d.translation, _rest, _d.scale), __node_world(_d.parent)), _way = [_src[12] - _own[12], _src[13] - _own[13], _src[14] - _own[14]], _l = point_distance_3d(0, 0, 0, _way[0], _way[1], _way[2]);
                if (_l < 0.0001) continue;
                var _from = __gltf_quat_turn(__gltf_quat_multiply(_up, _rest), _c.axis), _turn = __gltf_quat_between(_from, [_way[0] / _l, _way[1] / _l, _way[2] / _l]);
                _to = __gltf_quat_multiply(__gltf_quat_multiply(__gltf_quat_multiply(__gltf_quat_inverse(_up), _turn), _up), _rest);
            }
            else
            {
                var _src_up = _s.parent < 0 ? [0, 0, 0, 1] : __gltf_quat_of(__node_world(_s.parent)), _now = __gltf_quat_multiply(__gltf_quat_inverse(_src_up), __gltf_quat_of(_src));
                var _delta = __gltf_quat_multiply(__gltf_quat_inverse(_s.rotation), _now);
                if (_c.kind == 0)
                {
                    var _parent = __gltf_quat_multiply(__gltf_quat_multiply(_s.rotation, _delta), __gltf_quat_inverse(_s.rotation));
                    _delta = __gltf_quat_multiply(__gltf_quat_multiply(__gltf_quat_inverse(_rest), _parent), _rest);
                    _delta = __gltf_quat_multiply(__gltf_quat_inverse(__gltf_quat_between(_c.axis, __gltf_quat_turn(_delta, _c.axis))), _delta);
                }
                _to = __gltf_quat_multiply(_rest, _delta);
            }
            _to = __gltf_quat_slerp(_rest, _to, _c.amount);
            gltf_pose_set_rotation(pose, _c.node, _to[0], _to[1], _to[2], _to[3]);
        }
    };

    /// @desc Hair and clothes start again from rest: after the character was put somewhere else
    static springs_reset = function() { __swung = false; };

    /// @ignore the rule of the specification; for frames of other lengths than 1/60 s the same with the time in it
    static __apply_springs = function(_time, _place)
    {
        if (array_length(springs) == 0) return;
        __worlds();
        var _steps = clamp(ceil(_time * 45), 1, 4), _dt = min(_time, 0.1) / _steps, _k = _dt * _dt * 60 * spring_power, _size = point_distance_3d(0, 0, 0, _place[0], _place[1], _place[2]);
        for (var _i = 0; _i < array_length(colliders); _i++)
        {
            var _c = colliders[_i];
            if (_c.radius < 0) continue;
            var _m = matrix_multiply(__node_world(_c.node), _place);
            _c.a = matrix_transform_vertex(_m, _c.at[0], _c.at[1], _c.at[2]);
            if (_c.tail != undefined) _c.b = matrix_transform_vertex(_m, _c.tail[0], _c.tail[1], _c.tail[2]);
            _c.r = _c.radius * point_distance_3d(0, 0, 0, _m[0], _m[1], _m[2]);
        }
        var _start = !__swung;
        __swung = true;
        if (_start) _steps = 1;
        // tails remember the way they went in the last step: when steps get longer, they go farther
        var _first_ratio = __last_dt > 0 ? _dt / __last_dt : 1;
        __last_dt = _dt;
        var _turned = 0;
        buffer_seek(__turned, buffer_seek_start, 0);
        for (var _i = 0; _i < array_length(springs); _i++)
        {
            var _s = springs[_i], _joints = _s.joints, _n = array_length(_joints), _center = undefined, _before = undefined;
            if (_s.center >= 0)
            {
                // only what moves against this node counts: carry the tails along with it
                _center = matrix_multiply(__node_world(_s.center), _place);
                _before = _s[$ "was"];
                _s.was = _center;
                if (_before != undefined && !_start)
                {
                    var _turn = __gltf_quat_multiply(__gltf_quat_of(_center), __gltf_quat_inverse(__gltf_quat_of(_before)));
                    for (var _j = 0; _j < _n; _j++)
                    {
                        var _q = _joints[_j], _v = __gltf_quat_turn(_turn, [_q.x - _before[12], _q.y - _before[13], _q.z - _before[14]]);
                        _q.x = _v[0] + _center[12]; _q.y = _v[1] + _center[13]; _q.z = _v[2] + _center[14];
                        _v = __gltf_quat_turn(_turn, [_q.px - _before[12], _q.py - _before[13], _q.pz - _before[14]]);
                        _q.px = _v[0] + _center[12]; _q.py = _v[1] + _center[13]; _q.pz = _v[2] + _center[14];
                    }
                }
            }
            for (var _step = 1; _step <= _steps; _step++)
            {
                var _last = -2, _world = undefined, _ratio = _step == 1 ? _first_ratio : 1;
                for (var _j = 0; _j < _n; _j++)
                {
                    var _q = _joints[_j];
                    if (_q.up != _last) // the first of a chain, or a branch: its parent may be a bone that swings, further up
                    {
                        _world = _q[$ "above"] == undefined ? matrix_multiply(__node_world(_q.up), _place) : _q.above.now;
                        if (_q[$ "above"] == undefined)
                            for (var _u = _j - 1; _u >= 0; _u--) if (_joints[_u].node == _q.up) { _q.above = _joints[_u]; _world = _q.above.now; break; }
                    }
                    var _mine = matrix_multiply(__gltf_matrix_of(_q.rest_t, _q.rest_q, _q.rest_s), _world), _ox = _mine[12], _oy = _mine[13], _oz = _mine[14];
                    var _a = _q.axis, _ax = _a[0] * _mine[0] + _a[1] * _mine[4] + _a[2] * _mine[8], _ay = _a[0] * _mine[1] + _a[1] * _mine[5] + _a[2] * _mine[9], _az = _a[0] * _mine[2] + _a[1] * _mine[6] + _a[2] * _mine[10];
                    var _al = max(0.000001, sqrt(_ax * _ax + _ay * _ay + _az * _az)), _long = _q.long * _al;
                    _ax /= _al; _ay /= _al; _az /= _al;
                    if (_start) { _q.x = _ox + _ax * _long; _q.y = _oy + _ay * _long; _q.z = _oz + _az * _long; _q.px = _q.x; _q.py = _q.y; _q.pz = _q.z; }
                    var _tx = _q.x, _ty = _q.y, _tz = _q.z;
                    if (!_start && _long > 0)
                    {
                        // what it kept of its motion, back to rest, down, and the wind
                        var _keep = power(1 - _q.drag, _dt * 60) * _ratio, _st = _q.stiffness * _k * _size, _gr = _q.gravity * _k * _size, _w = _k * _size;
                        var _sx = (_q.x - _q.px) * _keep, _sy = (_q.y - _q.py) * _keep, _sz = (_q.z - _q.pz) * _keep;
                        _tx += _sx + _ax * _st + _q.down[0] * _gr + wind_x * _w;
                        _ty += _sy + _ay * _st + _q.down[1] * _gr + wind_y * _w;
                        _tz += _sz + _az * _st + _q.down[2] * _gr + wind_z * _w;
                        var _dx = _tx - _ox, _dy = _ty - _oy, _dz = _tz - _oz, _l = max(0.000001, sqrt(_dx * _dx + _dy * _dy + _dz * _dz)), _hit = _q.radius * _size;
                        _tx = _ox + _dx / _l * _long; _ty = _oy + _dy / _l * _long; _tz = _oz + _dz / _l * _long;
                        for (var _h = 0; _h < array_length(_s.colliders); _h++)
                        {
                            var _c = colliders[_s.colliders[_h]];
                            if (_c.radius < 0) continue;
                            var _ca = _c.a;
                            _dx = _tx - _ca[0]; _dy = _ty - _ca[1]; _dz = _tz - _ca[2];
                            if (_c.tail != undefined)
                            {
                                var _cb = _c.b, _ex = _cb[0] - _ca[0], _ey = _cb[1] - _ca[1], _ez = _cb[2] - _ca[2], _p = clamp((_ex * _dx + _ey * _dy + _ez * _dz) / max(0.0000001, _ex * _ex + _ey * _ey + _ez * _ez), 0, 1);
                                _dx -= _ex * _p; _dy -= _ey * _p; _dz -= _ez * _p;
                            }
                            var _reach = _c.r + _hit, _dd = _dx * _dx + _dy * _dy + _dz * _dz;
                            if (_dd >= _reach * _reach || _dd < 0.00002) continue;
                            _dd = sqrt(_dd);
                            var _out = (_reach - _dd) / _dd;
                            _dx = _tx + _dx * _out - _ox; _dy = _ty + _dy * _out - _oy; _dz = _tz + _dz * _out - _oz;
                            _l = max(0.000001, sqrt(_dx * _dx + _dy * _dy + _dz * _dz));
                            _tx = _ox + _dx / _l * _long; _ty = _oy + _dy / _l * _long; _tz = _oz + _dz / _l * _long;
                        }
                        _q.px = _q.x; _q.py = _q.y; _q.pz = _q.z;
                        _q.x = _tx; _q.y = _ty; _q.z = _tz;
                    }
                    // the way to the tail, in the bone's own space
                    var _vx = _tx - _ox, _vy = _ty - _oy, _vz = _tz - _oz, _bx = _vx * _mine[0] + _vy * _mine[1] + _vz * _mine[2], _by = _vx * _mine[4] + _vy * _mine[5] + _vz * _mine[6], _bz = _vx * _mine[8] + _vy * _mine[9] + _vz * _mine[10], _bl = sqrt(_bx * _bx + _by * _by + _bz * _bz);
                    var _r = _bl < 0.0001 ? _q.rest_q : __gltf_quat_multiply(_q.rest_q, __gltf_quat_between(_a, [_bx / _bl, _by / _bl, _bz / _bl]));
                    _world = matrix_multiply(__gltf_matrix_of(_q.rest_t, _r, _q.rest_s), _world);
                    _q.now = _world;
                    _last = _q.node;
                    if (_step == _steps) { __turn(_q.node, _r[0], _r[1], _r[2], _r[3]); _turned++; }
                }
            }
        }
        gltf_pose_set_rotations(pose, __turned, _turned);
    };

    /// @desc Every frame, after this frame's pose is set and before draw: eyes, expressions, bones that follow others, hair and clothes.
    ///       seconds: how long the frame was. placement: the matrix it will be drawn with
    static update = function(_seconds, _placement = undefined)
    {
        if (model < 0) return; // after destroy()
        var _place = matrix(_placement ?? matrix_build_identity());
        if (__target != undefined) __worlds();
        __apply_look(_place);
        __apply_expressions();
        if (array_length(constraints) > 0) __apply_constraints();
        __time += _seconds;
        if (spring_power > 0 && _seconds > 0) __apply_springs(_seconds, _place);
    };

    // ------------------------------------------------------------------------------------------------ drawing
    /// @ignore the meshes, made the first time they are drawn
    static __build = function()
    {
        __items = [];
        if (global[$ "__gltf_vrm_format"] == undefined) global.__gltf_vrm_format = gltf_vertex_format_create(GltfVertex.Skinned);
        for (var _n = 0; _n < array_length(info.nodes); _n++)
        {
            var _mesh = info.nodes[_n].mesh, _skin = info.nodes[_n].skin;
            if (_mesh < 0) continue;
            var _parts = info.meshes[_mesh].primitives;
            for (var _p = 0; _p < array_length(_parts); _p++)
            {
                if (_parts[_p].vertex_count <= 0) continue;
                var _i = { node: _n, name: info.nodes[_n].name, mesh: _mesh, part: _p, skin: _parts[_p].has_skin ? _skin : -1, material: _parts[_p].material, morphs: [], key: undefined, buffer: -1, bytes: -1, order: 0, joints: _skin < 0 ? 1 : gltf_skin_joint_count(model, _skin) };
                for (var _k = 0; _k < array_length(__morph_keys); _k++) if (__morph_keys[_k].node == _n && __morph_keys[_k].target < _parts[_p].targets) array_push(_i.morphs, __morph_keys[_k]);
                _i.bytes = _parts[_p].vertex_count * gltf_vertex_stride(GltfVertex.Skinned);
                if (_i.joints > 160) { array_push(warnings, $"{_i.name} has {_i.joints} bones: more than 160 can't be drawn"); continue; }
                var _m = _i.material >= 0 && _i.material < array_length(materials) ? materials[_i.material] : undefined;
                _i.order = _m == undefined ? 0 : (_m.alpha == "OPAQUE" ? 0 : (_m.alpha == "MASK" ? 1000 : (_m.write_depth ? 2000 : 3000) + _m.order));
                array_push(__items, _i);
            }
        }
        array_sort(__items, function(_a, _b) { return _a.order != _b.order ? _a.order - _b.order : (_a.node != _b.node ? _a.node - _b.node : _a.part - _b.part); });
    };

    /// @ignore an item's vertices; made again when a morph target of it has moved
    static __vertices = function(_i)
    {
        var _n = array_length(_i.morphs);
        if (_i.buffer != -1)
        {
            if (_n == 0) return _i.buffer;
            var _same = true;
            for (var _k = 0; _k < _n; _k++) if (_i.key[_k] != _i.morphs[_k].last) { _same = false; break; }
            if (_same) return _i.buffer;
        }
        if (_n > 0)
        {
            _i.key ??= array_create(_n, 0);
            for (var _k = 0; _k < _n; _k++) _i.key[_k] = _i.morphs[_k].last;
            if (_i[$ "memory"] == undefined) _i.memory = buffer_create(_i.bytes, buffer_fixed, 1);
            if (gltf_primitive_write(model, _i.mesh, _i.part, GltfVertex.Skinned, _i.memory, 0, pose, _i.node) != _i.bytes) return -1;
            if (_i.buffer != -1) vertex_delete_buffer(_i.buffer);
            _i.buffer = vertex_create_buffer_from_buffer(_i.memory, global.__gltf_vrm_format);
        }
        else _i.buffer = gltf_vertex_buffer_create(model, _i.mesh, _i.part, GltfVertex.Skinned, global.__gltf_vrm_format, pose, _i.node);
        return _i.buffer;
    };

    /// @ignore
    static __picture = function(_image)
    {
        if (_image < 0 || _image >= array_length(__sprites)) return -1;
        if (__sprites[_image] == -2) __sprites[_image] = gltf_image_sprite(model, _image);
        return __sprites[_image] >= 0 && sprite_exists(__sprites[_image]) ? __sprites[_image] : -1;
    };

    /// @ignore sends an item's joint matrices to a uniform of the shader that is set. Returns what the item is placed with
    static __send_joints = function(_i, _uniform, _place)
    {
        if (_i.skin >= 0)
        {
            var _bytes = gltf_pose_write_skin(pose, _i.skin, GltfMatrixLayout.Mat3x4, __joints);
            if (_bytes > 0) shader_set_uniform_f_buffer(_uniform, __joints, 0, _bytes div 4);
            return _place;
        }
        static _one = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0];
        shader_set_uniform_f_array(_uniform, _one);
        return matrix_multiply(gltf_pose_node_matrix(pose, _i.node), _place);
    };

    /// @ignore
    static __is_seen = function(_i)
    {
        if (hidden[$ _i.name] == true) return false;
        var _v = __views[$ string(_i.node)];
        return _v == undefined || (first_person ? _v != "thirdPersonOnly" : _v != "firstPersonOnly");
    };

    /// @desc Draws the character with its toon look, with a 3D camera applied. Outlines come in a second pass.
    ///       placement: a matrix, by matrix_build(x, y, z, 0, 0, direction, scale, scale, scale) for example
    static draw = function(_placement)
    {
        if (model < 0) return;
        if (__items == undefined) __build();
        var _place = matrix(_placement), _before = matrix_get(matrix_world), _view = matrix_get(matrix_view), _proj = matrix_get(matrix_projection), _set = -1, _u = undefined, _skin = -2;
        var _eye = [-(_view[0] * _view[12] + _view[1] * _view[13] + _view[2] * _view[14]), -(_view[4] * _view[12] + _view[5] * _view[13] + _view[6] * _view[14]), -(_view[8] * _view[12] + _view[9] * _view[13] + _view[10] * _view[14])];
        var _l = max(0.0001, point_distance_3d(0, 0, 0, light_x, light_y, light_z)), _size = point_distance_3d(0, 0, 0, _place[0], _place[1], _place[2]);
        // which side of a triangle is the front one depends on the axes, on the camera's projection and on a mirrored placement
        var _front = (axes == GltfAxes.YUpLeftHanded || axes == GltfAxes.ZUpLeftHanded) ? cull_counterclockwise : cull_clockwise;
        gpu_push_state();
        gpu_set_ztestenable(true);
        gpu_set_texrepeat(true);
        gpu_set_texfilter(true);
        gpu_set_blendmode(bm_normal);
        for (var _pass = 0; _pass < 2; _pass++)
        {
            if (_pass == 1 && !outline) break;
            for (var _n = 0; _n < array_length(__items); _n++)
            {
                var _i = __items[_n], _m = _i.material >= 0 && _i.material < array_length(materials) ? materials[_i.material] : __plain;
                if (_pass == 1 && (_m.outline_kind == 0 || _m.outline_width <= 0 || _m.alpha == "BLEND")) continue;
                if (!__is_seen(_i)) continue;
                var _vb = __vertices(_i);
                if (_vb == -1) continue;
                var _shader = _i.joints > 64 ? sh_gltf_mtoon_large : sh_gltf_mtoon;
                if (_shader != _set)
                {
                    if (_set != -1) shader_reset();
                    shader_set(_shader);
                    _set = _shader;
                    _u = __uniforms(_shader);
                    _skin = -2;
                    shader_set_uniform_f(_u.eye, _eye[0], _eye[1], _eye[2]);
                    shader_set_uniform_f(_u.sun, light_x / _l, light_y / _l, light_z / _l);
                    shader_set_uniform_f(_u.sun_color, __linear(color_get_red(light_color) / 255), __linear(color_get_green(light_color) / 255), __linear(color_get_blue(light_color) / 255));
                    shader_set_uniform_f(_u.sky_color, __linear(color_get_red(ambient_color) / 255), __linear(color_get_green(ambient_color) / 255), __linear(color_get_blue(ambient_color) / 255));
                }
                if (_i.skin < 0 || _i.skin != _skin) matrix_set(matrix_world, __send_joints(_i, _u.joints, _place));
                _skin = _i.skin;
                __send_material(_u, _m, _pass, _size, _proj);
                gpu_set_cullmode(_pass == 1 ? (_front == cull_clockwise ? cull_counterclockwise : cull_clockwise) : (_m.two_sides ? cull_noculling : _front));
                gpu_set_blendenable(_m.alpha == "BLEND");
                gpu_set_zwriteenable(_m.write_depth);
                var _spr = __picture(_m.picture);
                vertex_submit(_vb, pr_trianglelist, _spr == -1 ? -1 : sprite_get_texture(_spr, 0));
            }
        }
        if (_set != -1) shader_reset();
        gpu_pop_state();
        matrix_set(matrix_world, _before);
    };

    /// @desc Only its triangles, with the shader that is set now: for shadows and looks of your own. joints: that shader's uniform for the
    ///       bones, `uniform vec4 name[64 * 3]` (or 160 * 3), used as in sh_gltf_mtoon
    static submit = function(_placement, _joints)
    {
        if (model < 0) return;
        if (__items == undefined) __build();
        var _place = matrix(_placement), _before = matrix_get(matrix_world), _skin = -2;
        for (var _n = 0; _n < array_length(__items); _n++)
        {
            var _i = __items[_n];
            if (!__is_seen(_i)) continue;
            var _vb = __vertices(_i);
            if (_vb == -1) continue;
            if (_i.skin < 0 || _i.skin != _skin) matrix_set(matrix_world, __send_joints(_i, _joints, _place));
            _skin = _i.skin;
            var _spr = _i.material >= 0 && _i.material < array_length(materials) ? __picture(materials[_i.material].picture) : -1;
            vertex_submit(_vb, pr_trianglelist, _spr == -1 ? -1 : sprite_get_texture(_spr, 0));
        }
        matrix_set(matrix_world, _before);
    };

    /// @ignore
    static __uniforms = function(_s)
    {
        var _name = string(_s); // (shader_get_name gives nothing on HTML5)
        if (__cache[$ _name] != undefined) return __cache[$ _name];
        static _names = ["joints", "push", "eye", "sun", "sun_color", "sky_color", "color", "shade", "toon", "emissive", "rim", "rim_more", "matcap", "line", "uv", "uv_turn", "pictures", "rect0", "rect1", "rect2", "rect3", "rect4"];
        var _u = {};
        for (var _i = 0; _i < array_length(_names); _i++) _u[$ _names[_i]] = shader_get_uniform(_s, "u_" + _names[_i]);
        _u.map1 = shader_get_sampler_index(_s, "u_shade_map");
        _u.map2 = shader_get_sampler_index(_s, "u_emissive_map");
        _u.map3 = shader_get_sampler_index(_s, "u_matcap_map");
        _u.map4 = shader_get_sampler_index(_s, "u_rim_map");
        __cache[$ _name] = _u;
        return _u;
    };
    __cache = {};

    /// @ignore
    static __send_material = function(_u, _m, _pass, _size, _proj)
    {
        shader_set_uniform_f(_u.color, _m.color[0], _m.color[1], _m.color[2], _m.color[3]);
        shader_set_uniform_f(_u.shade, _m.shade[0], _m.shade[1], _m.shade[2]);
        shader_set_uniform_f(_u.toon, _m.shift, min(_m.toony, 0.999), _m.gi, _m.unlit ? 1 : 0);
        shader_set_uniform_f(_u.emissive, _m.emissive[0], _m.emissive[1], _m.emissive[2], _m.alpha == "MASK" ? _m.cutoff : 0);
        shader_set_uniform_f(_u.rim, _m.rim[0], _m.rim[1], _m.rim[2], _m.rim_power);
        shader_set_uniform_f(_u.rim_more, _m.rim_lift, _m.rim_mix);
        shader_set_uniform_f(_u.matcap, _m.matcap[0], _m.matcap[1], _m.matcap[2]);
        shader_set_uniform_f(_u.line, _m.outline[0], _m.outline[1], _m.outline[2], _pass == 1 ? 1 + _m.outline_mix : 0);
        shader_set_uniform_f(_u.push, _pass == 0 ? 0 : (_m.outline_kind == 1 ? _m.outline_width * _size : 0), _pass == 0 || _m.outline_kind != 2 ? 0 : _m.outline_width * 2, abs(_proj[5] / max(0.0001, abs(_proj[0]))));
        shader_set_uniform_f(_u.uv, _m.size[0], _m.size[1], _m.offset[0] + frac(_m.scroll[0] * __time), _m.offset[1] + frac(_m.scroll[1] * __time));
        shader_set_uniform_f(_u.uv_turn, cos(_m.scroll[2] * __time), sin(_m.scroll[2] * __time));
        var _p0 = __picture(_m.picture), _p1 = __picture(_m.shade_picture), _p2 = __picture(_m.emissive_picture), _p3 = __picture(_m.matcap_picture), _p4 = __picture(_m.rim_picture);
        shader_set_uniform_f(_u.pictures, _p1 >= 0, _p2 >= 0, _p3 >= 0, _p4 >= 0);
        __stage(_u.rect0, -1, _p0);
        __stage(_u.rect1, _u.map1, _p1);
        __stage(_u.rect2, _u.map2, _p2);
        __stage(_u.rect3, _u.map3, _p3);
        __stage(_u.rect4, _u.map4, _p4);
    };
    /// @ignore
    static __stage = function(_rect, _sampler, _spr)
    {
        if (_spr < 0) { shader_set_uniform_f(_rect, 0, 0, 1, 1); return; }
        var _r = sprite_get_uvs(_spr, 0);
        shader_set_uniform_f(_rect, _r[0], _r[1], _r[2] - _r[0], _r[3] - _r[1]);
        if (_sampler >= 0) texture_set_stage(_sampler, sprite_get_texture(_spr, 0));
    };

    /// @desc The character's small picture for menus as a sprite, -1 = it has none. It belongs to this struct
    static thumbnail = function() { return __picture(meta.thumbnail); };

    /// @desc Frees the model, its pose, its sprites and vertices
    static destroy = function()
    {
        if (model < 0) return;
        if (__items != undefined) for (var _i = 0; _i < array_length(__items); _i++)
        {
            if (__items[_i].buffer != -1) vertex_delete_buffer(__items[_i].buffer);
            if (__items[_i][$ "memory"] != undefined) buffer_delete(__items[_i].memory);
        }
        __items = [];
        for (var _i = 0; _i < array_length(__sprites); _i++) if (__sprites[_i] >= 0 && sprite_exists(__sprites[_i])) sprite_delete(__sprites[_i]);
        __sprites = [];
        buffer_delete(__joints);
        buffer_delete(__world);
        buffer_delete(__turned);
        gltf_destroy(model);
        model = -1;
        pose = -1;
        __copies = undefined;
    };

    // everything above has to be there before this runs
    __time = 0;
    __last_dt = 0;
    __half = __around(0, 1, 0, 180);
    __half_matrix = __gltf_matrix_of([0, 0, 0], __half, [1, 1, 1]);
    __plain = { name: "", toon: false, unlit: false, alpha: "OPAQUE", cutoff: 0, two_sides: false, write_depth: true, order: 0, color: [1, 1, 1, 1], picture: -1, emissive: [0, 0, 0], emissive_picture: -1, shade: [0.5, 0.5, 0.55], shade_picture: -1, shift: 0, toony: 0.5, gi: 0.9, matcap: [1, 1, 1], matcap_picture: -1, rim: [0, 0, 0], rim_power: 5, rim_lift: 0, rim_mix: 1, rim_picture: -1, outline_kind: 0, outline_width: 0, outline: [0, 0, 0], outline_mix: 1, outline_picture: -1, scroll: [0, 0, 0], size: [1, 1], offset: [0, 0] };
    var _all = __gltf_vrm_part(_json, "extensions"), _one = __gltf_vrm_part(_all, "VRMC_vrm"), _zero = __gltf_vrm_part(_all, "VRM"), _motion = __gltf_vrm_part(_all, "VRMC_vrm_animation");
    if (_one != undefined) __read_1(_one, _json);
    else if (_zero != undefined) __read_0(_zero, _json);
    else
    {
        __read_1(_motion, _json);
        version = "animation";
    }
    __read_materials(_zero, _json);
    __index_morphs();
}
