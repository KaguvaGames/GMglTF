// GMglTF_Blockbench: project files of Blockbench (.bbmodel) for GMglTF. A file is made into a .glb in memory and loaded, so everything of GMglTF
// works with it: gltf_model_info, vertices, poses, animations. Cubes, meshes, groups (as nodes), pictures inside the file, animations.
// Written from the format's description and own tests; it has no code of Blockbench. See docs/BLOCKBENCH.md for what is read and what isn't.
//
//     golem = gltf_blockbench_load("golem.bbmodel");
//     if (golem <= 0) show_debug_message(gltf_blockbench_last_error());

global.__gltf_bb_error = "";
global.__gltf_bb_info = undefined;

/// @func gltf_blockbench_load(filename, [axes], [options])
/// @desc Loads a .bbmodel: a file, or an included file. Free the model with gltf_destroy
/// @param {String} filename
/// @param {Real} [axes] a GltfAxes
/// @param {Struct} [options] scale: how long one of its units is (1 / 16). turn: true = its front, north, comes to where the front of .glb
///        files is (true). rate: samples per second for curves (30). skin: true = one skinned mesh for each picture instead of a mesh for each
///        group (false). hidden: true = invisible things too (false). transparent: names of pictures to draw see-through. values: numbers for the
///        variables and queries of its Molang expressions, by name, such as { "query.ground_speed": 2 }
/// @returns {Real} model handle (> 0) or a negative GltfError: gltf_blockbench_last_error() says why
function gltf_blockbench_load(_filename, _axes = GltfAxes.ZUpLeftHanded, _options = {})
{
    global.__gltf_bb_error = "";
    global.__gltf_bb_info = undefined;
    if (!is_string(_filename)) { global.__gltf_bb_error = "the filename is no text"; return GltfError.InvalidArgument; }
    var _buffer = file_exists(_filename) ? buffer_load(_filename) : -1;
    if (_buffer < 0 && file_exists(string_lower(_filename))) _buffer = buffer_load(string_lower(_filename));
    if (_buffer < 0 || !buffer_exists(_buffer)) { global.__gltf_bb_error = $"{_filename} is not there"; return GltfError.FileNotFound; }
    var _model = gltf_blockbench_load_buffer(_buffer, _axes, _options, filename_path(_filename));
    buffer_delete(_buffer);
    return _model;
}

/// @func gltf_blockbench_load_buffer(buffer, [axes], [options], [folder])
/// @desc The same from the file's text in a buffer. folder: where to look for pictures that aren't inside the file
/// @param {Id.Buffer} buffer
/// @param {Real} [axes]
/// @param {Struct} [options]
/// @param {String} [folder]
/// @returns {Real} model handle (> 0) or a negative GltfError
function gltf_blockbench_load_buffer(_buffer, _axes = GltfAxes.ZUpLeftHanded, _options = {}, _folder = "")
{
    var _glb = gltf_blockbench_to_glb(_buffer, _options, _folder);
    if (_glb == -1) return GltfError.InvalidFile;
    if (!__gltf_is_text(_glb, 20, buffer_peek(_glb, 12, buffer_u32)))
    {
        global.__gltf_bb_error = "names in the file are damaged";
        buffer_delete(_glb);
        return GltfError.InvalidFile;
    }
    var _model = gltf_load_buffer(_glb, "model.glb", _axes, GltfLoad.Default, 0, buffer_tell(_glb));
    if (_model <= 0) global.__gltf_bb_error = $"GMglTF: {gltf_last_error()}";
    buffer_delete(_glb);
    return _model;
}

/// @func gltf_blockbench_to_glb(buffer, [options], [folder])
/// @desc Only makes the .glb: a new buffer, buffer_tell(buffer) bytes long. Delete it yourself. -1 = it can't be read
/// @param {Id.Buffer} buffer the .bbmodel's text
/// @param {Struct} [options]
/// @param {String} [folder]
/// @returns {Id.Buffer}
function gltf_blockbench_to_glb(_buffer, _options = {}, _folder = "")
{
    global.__gltf_bb_error = "";
    global.__gltf_bb_info = undefined;
    if ((!is_numeric(_buffer) && !is_handle(_buffer)) || !buffer_exists(_buffer)) { global.__gltf_bb_error = "there is no such buffer"; return -1; }
    var _text = "", _json = undefined, _tell = buffer_tell(_buffer);
    buffer_seek(_buffer, buffer_seek_start, 0);
    try { _text = buffer_read(_buffer, buffer_text); } catch (_e) { _text = ""; }
    buffer_seek(_buffer, buffer_seek_start, _tell);
    if (string_copy(_text, 1, 4) == "<lz>") { global.__gltf_bb_error = "this file is compressed: turn off \"Minify\" and compression in Blockbench and save it again"; return -1; }
    try { _json = json_parse(_text); } catch (_e) { _json = undefined; }
    if (!is_struct(_json) || !is_struct(_json[$ "meta"])) { global.__gltf_bb_error = "this is no .bbmodel file"; return -1; }
    var _made = new __GltfBlockbench(is_struct(_options) ? _options : {}, _folder), _out = -1;
    try { _out = _made.__convert(_json); }
    catch (_e) { global.__gltf_bb_error = is_string(_e) ? _e : $"the file is damaged: {_e.message}"; _out = -1; }
    _made.__clean();
    if (_out != -1) global.__gltf_bb_info = _made.report;
    return _out;
}

/// @func gltf_blockbench_last_error()
/// @desc What was wrong with the last .bbmodel ("" when it worked)
/// @returns {String}
function gltf_blockbench_last_error() { return global.__gltf_bb_error; }

/// @func gltf_blockbench_info()
/// @desc What the last .bbmodel has that a .glb can't say, undefined = it couldn't be read:
///       { name, version, format, warnings: array of texts, locators: array of { name, node },
///         animations: array of { name, length, repeats ("once", "hold" or "loop"), markers: array of { time, name }, events: array of { time, kind ("sound",
///         "particle" or "timeline"), effect, locator, script } }, left_out: array of { name, reason },
///         pictures: array of { name, width, height, mode, frames, frames_per_second } }
/// @returns {Struct}
function gltf_blockbench_info() { return global.__gltf_bb_info; }

/// @ignore
function __gltf_bb_get(_struct, _name, _default = undefined)
{
    if (!is_struct(_struct)) return _default;
    var _v = _struct[$ _name];
    return _v == undefined || _v == pointer_null ? _default : _v;
}
/// @ignore
function __gltf_bb_number(_v, _default)
{
    if (is_bool(_v) || is_numeric(_v)) return real(_v);
    return is_string(_v) ? __gltf_bb_read(string_trim(_v), _default) : _default;
}
/// @ignore a text that is only a number. real() alone stops at the first other sign in a browser: "1+2" is 1 there
function __gltf_bb_read(_text, _default)
{
    var _n = string_length(_text), _digits = 0, _dots = 0, _power = 0;
    if (_n == 0 || _n > 40) return _default;
    for (var _i = 1; _i <= _n; _i++)
    {
        var _c = string_char_at(_text, _i), _before = _i > 1 ? string_char_at(_text, _i - 1) : "e";
        if (_c >= "0" && _c <= "9") _digits++;
        else if (_c == ".") { _dots++; if (_dots > 1 || _power > 0) return _default; }
        else if (_c == "-" || _c == "+") { if (_before != "e" && _before != "E") return _default; }
        else if (_c == "e" || _c == "E") { _power++; if (_power > 1 || _digits == 0 || _i == _n) return _default; }
        else return _default;
    }
    if (_digits == 0) return _default;
    try { return real(_text); } catch (_e) { return _default; }
}
/// @ignore three numbers
function __gltf_bb_three(_struct, _name, _default)
{
    var _v = __gltf_bb_get(_struct, _name);
    if (!is_array(_v) || array_length(_v) < 3) return [_default, _default, _default];
    return [__gltf_bb_number(_v[0], _default), __gltf_bb_number(_v[1], _default), __gltf_bb_number(_v[2], _default)];
}
/// @ignore
function __gltf_bb_list(_struct, _name) { var _v = __gltf_bb_get(_struct, _name); return is_array(_v) ? _v : []; }

/// @ignore a rotation from three angles. mesh: x is the outermost turn, else z is
function __gltf_bb_turn(_x, _y, _z, _mesh = false)
{
    var _qx = [dsin(_x / 2), 0, 0, dcos(_x / 2)], _qy = [0, dsin(_y / 2), 0, dcos(_y / 2)], _qz = [0, 0, dsin(_z / 2), dcos(_z / 2)];
    return _mesh ? __gltf_bb_times(__gltf_bb_times(_qx, _qy), _qz) : __gltf_bb_times(__gltf_bb_times(_qz, _qy), _qx);
}
/// @ignore a * b: first b, then a
function __gltf_bb_times(_a, _b)
{
    return [_a[3] * _b[0] + _a[0] * _b[3] + _a[1] * _b[2] - _a[2] * _b[1], _a[3] * _b[1] - _a[0] * _b[2] + _a[1] * _b[3] + _a[2] * _b[0],
            _a[3] * _b[2] + _a[0] * _b[1] - _a[1] * _b[0] + _a[2] * _b[3], _a[3] * _b[3] - _a[0] * _b[0] - _a[1] * _b[1] - _a[2] * _b[2]];
}
/// @ignore a matrix: four columns of a rotation and a place
function __gltf_bb_matrix(_q, _x, _y, _z)
{
    var _a = _q[0], _b = _q[1], _c = _q[2], _w = _q[3];
    return [1 - 2 * (_b * _b + _c * _c), 2 * (_a * _b + _c * _w), 2 * (_a * _c - _b * _w), 0, 2 * (_a * _b - _c * _w), 1 - 2 * (_a * _a + _c * _c), 2 * (_b * _c + _a * _w), 0,
            2 * (_a * _c + _b * _w), 2 * (_b * _c - _a * _w), 1 - 2 * (_a * _a + _b * _b), 0, _x, _y, _z, 1];
}

/// @ignore Molang, the part of it that makes sense in a file that is read once: see docs/BLOCKBENCH.md. _known: values by name
function __GltfMolang(_known) constructor
{
    known = _known;
    text = "";
    at = 1;
    problem = "";
    lines = {};    // variable_placeholders: name -> text
    depth = 0;

    static __fail = function(_why) { if (problem == "") problem = _why; return 0; };
    static __is = function(_s) { return string_copy(text, at, string_length(_s)) == _s; };
    static __take = function(_s) { if (!__is(_s)) return false; at += string_length(_s); return true; };

    /// a number, or a tree of arrays: [what, a, b, c]. problem says what isn't understood
    static compile = function(_v)
    {
        if (is_numeric(_v) || is_bool(_v)) return real(_v);
        if (!is_string(_v)) return 0;
        var _s = string_lower(string_replace_all(string_replace_all(string_replace_all(string_replace_all(_v, " ", ""), "\n", ""), "\r", ""), "\t", ""));
        if (_s == "") return 0;
        var _simple = __gltf_bb_read(_s, undefined);
        if (_simple != undefined) return _simple;
        if (string_copy(_s, string_length(_s), 1) == ";") _s = string_copy(_s, 1, string_length(_s) - 1);
        if (string_pos("return", _s) == 1) _s = string_delete(_s, 1, 6);
        if (string_pos(";", _s) > 0 || string_pos("{", _s) > 0) return __fail($"several statements in \"{_v}\"");
        var _keep = [text, at];
        text = _s;
        at = 1;
        var _tree = __choice();
        if (problem == "" && at <= string_length(text)) __fail($"\"{string_copy(text, at, 20)}\" in \"{_v}\"");
        text = _keep[0];
        at = _keep[1];
        return _tree;
    };
    static __choice = function()
    {
        if (++depth > 60) { depth--; return __fail("too many brackets"); }
        var _a = __binary(0);
        if (__take("??")) { __choice(); depth--; return _a; }
        if (__take("?"))
        {
            var _b = __choice(), _c = 0;
            if (__take(":")) _c = __choice();
            _a = ["?", _a, _b, _c];
        }
        depth--;
        return _a;
    };
    static __levels = [["||"], ["&&"], ["==", "!="], ["<=", ">=", "<", ">"], ["+", "-"], ["*", "/"]];
    static __binary = function(_level)
    {
        if (_level > 5) return __unary();
        var _a = __binary(_level + 1), _signs = __levels[_level], _found = true;
        while (_found && problem == "" && at <= string_length(text))
        {
            _found = false;
            for (var _i = 0; _i < array_length(_signs); _i++) if (__take(_signs[_i]))
            {
                var _b = __binary(_level + 1);
                _a = [_signs[_i], _a, _b];
                _found = true;
                break;
            }
        }
        return _a;
    };
    static __unary = function()
    {
        if (__take("-")) return ["-", 0, __unary()];
        if (__take("+")) return __unary();
        if (__take("!")) return ["!", __unary()];
        if (__take("("))
        {
            var _in = __choice();
            if (!__take(")")) return __fail("a bracket isn't closed");
            return _in;
        }
        var _start = at, _n = string_length(text), _c = string_char_at(text, at);
        if ((_c >= "0" && _c <= "9") || _c == ".")
        {
            while (at <= _n && ((string_char_at(text, at) >= "0" && string_char_at(text, at) <= "9") || string_char_at(text, at) == ".")) at++;
            var _number = string_copy(text, _start, at - _start);
            __take("f");
            return __gltf_bb_read(_number, undefined) ?? __fail($"\"{_number}\" is no number");
        }
        while (at <= _n)
        {
            _c = string_char_at(text, at);
            if (!((_c >= "a" && _c <= "z") || (_c >= "0" && _c <= "9") || _c == "_" || _c == ".")) break;
            at++;
        }
        var _name = string_copy(text, _start, at - _start);
        if (_name == "") return __fail($"\"{string_copy(text, at, 20)}\"");
        if (string_pos("q.", _name) == 1) _name = "query." + string_delete(_name, 1, 2);
        else if (string_pos("v.", _name) == 1) _name = "variable." + string_delete(_name, 1, 2);
        else if (string_pos("m.", _name) == 1) _name = "math." + string_delete(_name, 1, 2);
        var _args = [];
        if (__take("("))
        {
            while (problem == "" && !__is(")"))
            {
                array_push(_args, __choice());
                if (!__take(",")) break;
            }
            if (!__take(")")) return __fail($"a bracket after {_name} isn't closed");
        }
        return __name(_name, _args);
    };
    static __counts = { m_abs: 1, m_sin: 1, m_cos: 1, m_asin: 1, m_acos: 1, m_atan: 1, m_atan2: 2, m_exp: 1, m_ln: 1, m_pow: 2, m_sqrt: 1, m_ceil: 1, m_floor: 1, m_round: 1, m_trunc: 1, m_mod: 2, m_min: 2, m_max: 2, m_clamp: 3, m_lerp: 3, m_lerprotate: 3, m_hermite_blend: 1, m_min_angle: 1, m_sign: 1, m_pi: 0 };
    static __name = function(_name, _args)
    {
        if (_name == "true") return 1;
        if (_name == "false") return 0;
        if (_name == "query.anim_time" || _name == "query.life_time") return ["time"];
        var _value = known[$ _name];
        if (is_numeric(_value)) return real(_value);
        if (string_pos("math.", _name) == 1)
        {
            var _f = string_delete(_name, 1, 5), _count = __counts[$ "m_" + _f];
            if (_count == undefined) return __fail(string_pos("random", _f) == 1 || string_pos("die_roll", _f) == 1 ? $"{_name} (chance can't be put into an animation)" : _name);
            if (array_length(_args) != _count) return __fail($"{_name} needs {_count} numbers");
            return array_concat(["m_" + _f], _args);
        }
        var _line = lines[$ _name] ?? lines[$ string_replace(_name, "query.", "q.")] ?? lines[$ string_replace(_name, "variable.", "v.")];
        if (_line != undefined)
        {
            if (++depth > 60) { depth--; return __fail($"{_name} is described by itself"); }
            var _tree = compile(_line);
            depth--;
            return _tree;
        }
        return __fail(_name);
    };

    static value = function(_t, _time)
    {
        if (!is_array(_t)) return _t;
        var _n = array_length(_t);
        if (_n == 1) return _t[0] == "time" ? _time : pi;
        var _a = value(_t[1], _time);
        switch (_t[0])
        {
            case "?": return _a != 0 ? value(_t[2], _time) : value(_t[3], _time);
            case "!": return _a == 0;
            case "&&": return _a != 0 && value(_t[2], _time) != 0;
            case "||": return _a != 0 || value(_t[2], _time) != 0;
            case "m_abs": return abs(_a);
            case "m_sin": return dsin(_a);
            case "m_cos": return dcos(_a);
            case "m_asin": return abs(_a) > 1 ? 0 : darcsin(_a);
            case "m_acos": return abs(_a) > 1 ? 0 : darccos(_a);
            case "m_atan": return darctan(_a);
            case "m_exp": return exp(min(_a, 700));
            case "m_ln": return _a > 0 ? ln(_a) : 0;
            case "m_sqrt": return _a >= 0 ? sqrt(_a) : 0;
            case "m_ceil": return ceil(_a);
            case "m_floor": return floor(_a);
            case "m_round": return floor(_a + 0.5);
            case "m_trunc": return _a < 0 ? ceil(_a) : floor(_a);
            case "m_hermite_blend": return 3 * _a * _a - 2 * _a * _a * _a;
            case "m_min_angle": return _a - 360 * floor((_a + 180) / 360);
            case "m_sign": return sign(_a);
        }
        var _b = value(_t[2], _time);
        switch (_t[0])
        {
            case "+": return _a + _b;
            case "-": return _a - _b;
            case "*": return _a * _b;
            case "/": return _b == 0 ? 0 : _a / _b;
            case "==": return _a == _b;
            case "!=": return _a != _b;
            case "<": return _a < _b;
            case ">": return _a > _b;
            case "<=": return _a <= _b;
            case ">=": return _a >= _b;
            case "m_atan2": return darctan2(_a, _b);
            case "m_pow": return _a < 0 && frac(_b) != 0 ? 0 : (_a == 0 && _b < 0 ? 0 : power(_a, _b));
            case "m_mod": return _b == 0 ? 0 : _a - _b * (_a / _b < 0 ? ceil(_a / _b) : floor(_a / _b));
            case "m_min": return min(_a, _b);
            case "m_max": return max(_a, _b);
        }
        var _c = value(_t[3], _time);
        switch (_t[0])
        {
            case "m_clamp": return max(_b, min(_c, _a));
            case "m_lerp": return _a + (_b - _a) * _c;
            case "m_lerprotate": var _d = _b - _a; return _a + (_d - 360 * floor((_d + 180) / 360)) * _c;
        }
        return 0;
    };
}

/// @ignore makes the .glb
function __GltfBlockbench(_options, _folder) constructor
{
    folder = _folder;
    unit = clamp(__gltf_bb_number(_options[$ "scale"], 1 / 16), 0.000001, 1000000);
    turn = _options[$ "turn"] ?? true;
    rate = clamp(__gltf_bb_number(_options[$ "rate"], 30), 1, 240);
    skin = _options[$ "skin"] ?? false;
    hidden = _options[$ "hidden"] ?? false;
    see_through = is_array(_options[$ "transparent"]) ? _options.transparent : [];
    molang = new __GltfMolang(is_struct(_options[$ "values"]) ? _options.values : {});
    report = { name: "", version: "", format: "", warnings: [], locators: [], animations: [], left_out: [], pictures: [] };
    nodes = [];
    by_id = {};
    by_name = {};
    elements = {};
    placed = {};
    buckets = [];
    bucket_of = {};
    materials = [];
    material_of = {};
    tracks = [];
    bones = [];        // node numbers of the skin's joints
    bone_of = {};
    bin = buffer_create(65536, buffer_grow, 1);
    views = [];        // [start, length, stride]
    accessors = [];    // texts

    static __warn = function(_text) { if (!array_contains(report.warnings, _text)) array_push(report.warnings, _text); };

    static __clean = function()
    {
        for (var _i = 0; _i < array_length(buckets); _i++) if (buckets[_i].bytes != -1) buffer_delete(buckets[_i].bytes);
        buckets = [];
        if (bin != -1) buffer_delete(bin);
        bin = -1;
    };

    // ------------------------------------------------------------------------------------------------ the tree
    static __node = function(_name, _parent, _t, _q, _origin)
    {
        var _local = __gltf_bb_matrix(_q, _t[0], _t[1], _t[2]);
        var _n = { name: string(_name), parent: _parent, children: [], t: _t, q: _q, angles: [0, 0, 0], origin: _origin, world: _parent < 0 ? _local : matrix_multiply(_local, nodes[_parent].world), mesh: -1, first: 0, count: 0 };
        array_push(nodes, _n);
        var _i = array_length(nodes) - 1;
        if (_parent >= 0) array_push(nodes[_parent].children, _i);
        return _i;
    };

    static __group = function(_item, _parent, _depth, _bones)
    {
        if (_depth > 200) throw "the file is damaged: too many groups inside each other";
        if (is_string(_item))
        {
            var _e = elements[$ _item];
            if (_e != undefined && placed[$ _item] == undefined) { placed[$ _item] = true; __element(_e, _parent, _bones); }
            return;
        }
        if (!is_struct(_item)) return;
        var _id = string(__gltf_bb_get(_item, "uuid", "")), _data = __gltf_bb_get(_item, "name") == undefined ? (groups[$ _id] ?? elements[$ _id] ?? _item) : _item, _node = _parent, _in = _bones;
        if (__gltf_bb_get(_data, "export", true) == false) return;
        if (placed[$ _id] == undefined || _id == "")
        {
            placed[$ _id] = true;
            var _kind = __gltf_bb_get(_data, "type", "group"), _o = rigged ? __gltf_bb_three(_data, "origin", 0) : [0, 0, 0], _a = rigged ? __gltf_bb_three(_data, "rotation", 0) : [0, 0, 0], _from = nodes[_parent].origin;
            if (version < 3.02) _a[2] = -_a[2];
            if (_kind == "armature") { _o = [0, 0, 0]; _a = [0, 0, 0]; }
            // groups are where they are; bones of an armature are where they are seen from their parent
            var _t = _kind == "armature_bone" || _kind == "armature" ? [_o[0] * unit, _o[1] * unit, _o[2] * unit] : [(_o[0] - _from[0]) * unit, (_o[1] - _from[1]) * unit, (_o[2] - _from[2]) * unit];
            if (_kind == "armature") _t = [0 - _from[0] * unit, 0 - _from[1] * unit, 0 - _from[2] * unit];
            _node = __node(__gltf_bb_get(_data, "name", "group"), _parent, _t, __gltf_bb_turn(_a[0], _a[1], _a[2]), _kind == "armature_bone" ? [0, 0, 0] : _o);
            nodes[_node].angles = _a;
            if (_kind == "armature") _in = [];
            if (_kind == "armature_bone" && is_array(_bones)) array_push(_bones, { node: _node, weights: __gltf_bb_get(_data, "vertex_weights") });
            by_id[$ _id] = _node;
            by_name[$ string_lower(nodes[_node].name)] = _node;
        }
        else return;
        var _down = __gltf_bb_list(_item, "children");
        if (array_length(_down) == 0) _down = __gltf_bb_list(_item, "content");
        // bones first: the meshes of an armature need all of them
        for (var _pass = 0; _pass < 2; _pass++)
            for (var _i = 0; _i < array_length(_down); _i++) if (is_struct(_down[_i]) == (_pass == 0)) __group(_down[_i], _node, _depth + 1, _in);
    };

    static __element = function(_e, _node, _bones)
    {
        var _kind = __gltf_bb_get(_e, "type", "cube"), _name = string(__gltf_bb_get(_e, "name", _kind));
        if (_kind == "locator" || _kind == "null_object")
        {
            var _p = __gltf_bb_get(_e, "position") == undefined ? __gltf_bb_three(_e, "from", 0) : __gltf_bb_three(_e, "position", 0), _a = __gltf_bb_three(_e, "rotation", 0), _o = nodes[_node].origin;
            var _n = __node(_name, _node, [(_p[0] - _o[0]) * unit, (_p[1] - _o[1]) * unit, (_p[2] - _o[2]) * unit], __gltf_bb_turn(_a[0], _a[1], _a[2]), _p);
            nodes[_n].angles = _a;
            by_id[$ string(__gltf_bb_get(_e, "uuid", ""))] = _n;
            if (_kind == "locator") array_push(report.locators, { name: _name, node: _n });
            return;
        }
        if (!hidden && (__gltf_bb_get(_e, "visibility", true) == false || __gltf_bb_get(_e, "export", true) == false)) return;
        if (_kind == "mesh") __mesh(_e, _node, _bones);
        else if (_kind == "cube") __cube(_e, _node);
        else if (_kind != "bounding_box" && _kind != "armature" && _kind != "armature_bone") __warn($"{_name} is left out: things of the kind {_kind} aren't read");
    };

    // ------------------------------------------------------------------------------------------------ triangles
    /// where triangles of a node with a picture go
    static __bucket = function(_node, _texture, _color, _light, _skinned)
    {
        var _m = __material(_texture, _color, _light), _key = $"{_skinned ? -1 : _node}/{_m}";
        if (bucket_of[$ _key] == undefined)
        {
            bucket_of[$ _key] = { node: _skinned ? -1 : _node, material: _m, bytes: buffer_create(4096, buffer_grow, 1), count: 0, skinned: _skinned, low: [infinity, infinity, infinity], high: [-infinity, -infinity, -infinity] };
            array_push(buckets, bucket_of[$ _key]);
        }
        return bucket_of[$ _key];
    };

    static __material = function(_texture, _color, _light)
    {
        var _key = $"{_texture}/{_texture < 0 ? _color : 0}/{_light}";
        if (material_of[$ _key] == undefined)
        {
            material_of[$ _key] = array_length(materials);
            array_push(materials, { texture: _texture, color: _color, light: _light });
        }
        return material_of[$ _key];
    };

    static __vertex = function(_b, _x, _y, _z, _nx, _ny, _nz, _u, _v, _joints, _weights)
    {
        var _to = _b.bytes, _low = _b.low, _high = _b.high;
        buffer_write(_to, buffer_f32, _x);
        buffer_write(_to, buffer_f32, _y);
        buffer_write(_to, buffer_f32, _z);
        buffer_write(_to, buffer_f32, _nx);
        buffer_write(_to, buffer_f32, _ny);
        buffer_write(_to, buffer_f32, _nz);
        buffer_write(_to, buffer_f32, _u);
        buffer_write(_to, buffer_f32, _v);
        if (_b.skinned)
        {
            for (var _i = 0; _i < 4; _i++) buffer_write(_to, buffer_u16, _joints[_i]);
            for (var _i = 0; _i < 4; _i++) buffer_write(_to, buffer_f32, _weights[_i]);
        }
        _low[0] = min(_low[0], _x); _low[1] = min(_low[1], _y); _low[2] = min(_low[2], _z);
        _high[0] = max(_high[0], _x); _high[1] = max(_high[1], _y); _high[2] = max(_high[2], _z);
        _b.count++;
    };

    static __bone = function(_node)
    {
        var _k = string(_node);
        if (bone_of[$ _k] == undefined) { bone_of[$ _k] = array_length(bones); array_push(bones, _node); }
        return bone_of[$ _k];
    };

    /// the size that a picture's numbers count in
    static __uv_size = function(_texture)
    {
        if (own_uv && _texture >= 0)
        {
            var _t = textures[_texture], _w = __gltf_bb_number(__gltf_bb_get(_t, "uv_width"), 0), _h = __gltf_bb_number(__gltf_bb_get(_t, "uv_height"), 0);
            if (_w > 0 && _h > 0) return [_w, _h];
        }
        return size;
    };

    /// the picture a face has: number, -1 = only a colour, -2 = the face isn't there
    static __texture = function(_face)
    {
        if (!variable_struct_exists(_face, "texture")) return default_texture;
        var _t = _face[$ "texture"];
        if (_t == pointer_null || _t == undefined) return -2;
        if (is_bool(_t) || (is_numeric(_t) && _t < 0)) return default_texture;
        if (is_string(_t))
        {
            for (var _i = 0; _i < array_length(textures); _i++) if (__gltf_bb_get(textures[_i], "uuid") == _t || string(__gltf_bb_get(textures[_i], "id", "")) == _t) return _i;
            _t = __gltf_bb_number(_t, -1);
        }
        if (one_texture) return default_texture;
        return _t >= 0 && _t < array_length(textures) ? floor(_t) : -1;
    };

    static __sides = ["north", "south", "east", "west", "up", "down"];
    // the corner of each side for the picture's top left, top right, bottom left, bottom right: 1 = the higher end of x, y, z
    static __corners = [[1, 1, 0, 0, 1, 0, 1, 0, 0, 0, 0, 0], [0, 1, 1, 1, 1, 1, 0, 0, 1, 1, 0, 1], [1, 1, 1, 1, 1, 0, 1, 0, 1, 1, 0, 0], [0, 1, 0, 0, 1, 1, 0, 0, 0, 0, 0, 1], [0, 1, 0, 1, 1, 0, 0, 1, 1, 1, 1, 1], [0, 0, 1, 1, 0, 1, 0, 0, 0, 1, 0, 0]];
    static __normals = [[0, 0, -1], [0, 0, 1], [1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0]];

    static __cube = function(_e, _node)
    {
        var _from = __gltf_bb_three(_e, "from", 0), _to = __gltf_bb_three(_e, "to", 0), _o = __gltf_bb_three(_e, "origin", 0), _a = __gltf_bb_three(_e, "rotation", 0), _more = __gltf_bb_number(__gltf_bb_get(_e, "inflate"), 0), _stretch = __gltf_bb_three(_e, "stretch", 1);
        var _low = [0, 0, 0], _high = [0, 0, 0], _whole = [0, 0, 0];
        for (var _i = 0; _i < 3; _i++)
        {
            var _middle = (_from[_i] + _to[_i]) / 2, _half = ((_to[_i] - _from[_i]) / 2 + _more) * _stretch[_i];
            if (abs(_half) < 0.01) _half = 0.01; // a flat one has two sides: apart from each other, or they flicker
            _low[_i] = _middle - _half - _o[_i];
            _high[_i] = _middle + _half - _o[_i];
            _whole[_i] = format == "modded_entity" ? _to[_i] - _from[_i] : floor(_to[_i] - _from[_i] + 0.0000001);
        }
        if (__gltf_bb_get(_e, "rescale", false) == true)
        {
            var _k = [1, 1, 1];
            for (var _i = 0; _i < 3; _i++)
            {
                var _angle = abs(_a[_i]);
                if (_angle > 45) _angle = 90 - _angle;
                var _f = 1 / max(0.1, dcos(_angle));
                for (var _j = 0; _j < 3; _j++) if (_j != _i) _k[_j] *= _f;
            }
            for (var _i = 0; _i < 3; _i++) { _low[_i] *= _k[_i]; _high[_i] *= _k[_i]; }
        }
        var _parent = nodes[_node].origin, _m = __gltf_bb_matrix(__gltf_bb_turn(_a[0], _a[1], _a[2]), (_o[0] - _parent[0]) * unit, (_o[1] - _parent[1]) * unit, (_o[2] - _parent[2]) * unit);
        if (skin) _m = matrix_multiply(_m, nodes[_node].world);
        var _joints = skin ? [__bone(_node), 0, 0, 0] : undefined, _faces = __gltf_bb_get(_e, "faces"), _box = format != "java_block" && (__gltf_bb_get(_e, "box_uv") ?? box_uv) == true, _mirror = __gltf_bb_get(_e, "mirror_uv", false) == true;
        if (version < 4.05 && box_uv && __gltf_bb_get(_e, "shade", true) == false) _mirror = true;
        var _light = clamp(__gltf_bb_number(__gltf_bb_get(_e, "light_emission"), 0), 0, 15), _color = __gltf_bb_number(__gltf_bb_get(_e, "color"), 0), _uv0 = __gltf_bb_get(_e, "uv_offset"), _u0 = is_array(_uv0) && array_length(_uv0) > 1 ? __gltf_bb_number(_uv0[0], 0) : 0, _v0 = is_array(_uv0) && array_length(_uv0) > 1 ? __gltf_bb_number(_uv0[1], 0) : 0;
        static _order = [0, 2, 1, 1, 2, 3];
        for (var _s = 0; _s < 6; _s++)
        {
            var _face = __gltf_bb_get(_faces, __sides[_s]);
            if (!is_struct(_face))  { if (!_box) continue; _face = {}; }
            var _texture = __texture(_face);
            if (_texture == -2) continue;
            var _r = __gltf_bb_get(_face, "uv"), _turn = __gltf_bb_number(__gltf_bb_get(_face, "rotation"), 0);
            if (_box)
            {
                var _x = _whole[0], _y = _whole[1], _z = _whole[2], _which = _s;
                if (_mirror && (_s == 2 || _s == 3)) _which = 5 - _s;
                switch (_which)
                {
                    case 0: _r = [_z, _z, _z + _x, _z + _y]; break;
                    case 1: _r = [2 * _z + _x, _z, 2 * _z + 2 * _x, _z + _y]; break;
                    case 2: _r = [0, _z, _z, _z + _y]; break;
                    case 3: _r = [_z + _x, _z, 2 * _z + _x, _z + _y]; break;
                    case 4: _r = [_z + _x, _z, _z, 0]; break;
                    default: _r = [_z + 2 * _x, 0, _z + _x, _z];
                }
                _r = [_r[_mirror ? 2 : 0] + _u0, _r[1] + _v0, _r[_mirror ? 0 : 2] + _u0, _r[3] + _v0];
                _turn = 0;
            }
            else if (!is_array(_r) || array_length(_r) < 4) _r = [0, 0, 0, 0];
            var _size = __uv_size(_texture), _u1 = _r[0] / _size[0], _v1 = _r[1] / _size[1], _u2 = _r[2] / _size[0], _v2 = _r[3] / _size[1], _uv;
            switch (((_turn div 90) mod 4 + 4) mod 4)
            {
                case 1: _uv = [_u1, _v2, _u1, _v1, _u2, _v2, _u2, _v1]; break;
                case 2: _uv = [_u2, _v2, _u1, _v2, _u2, _v1, _u1, _v1]; break;
                case 3: _uv = [_u2, _v1, _u2, _v2, _u1, _v1, _u1, _v2]; break;
                default: _uv = [_u1, _v1, _u2, _v1, _u1, _v2, _u2, _v2];
            }
            var _b = __bucket(_node, _texture, _color, _light, skin), _c = __corners[_s], _n = __normals[_s], _k0 = _texture < 0 ? 1 : frame_height[_texture];
            var _nx = _n[0] * _m[0] + _n[1] * _m[4] + _n[2] * _m[8], _ny = _n[0] * _m[1] + _n[1] * _m[5] + _n[2] * _m[9], _nz = _n[0] * _m[2] + _n[1] * _m[6] + _n[2] * _m[10];
            // a box that is turned inside out by a negative size keeps its outside
            for (var _i = 0; _i < 6; _i++)
            {
                var _k = _order[_i], _px = (_c[_k * 3] ? _high[0] : _low[0]) * unit, _py = (_c[_k * 3 + 1] ? _high[1] : _low[1]) * unit, _pz = (_c[_k * 3 + 2] ? _high[2] : _low[2]) * unit;
                __vertex(_b, _px * _m[0] + _py * _m[4] + _pz * _m[8] + _m[12], _px * _m[1] + _py * _m[5] + _pz * _m[9] + _m[13], _px * _m[2] + _py * _m[6] + _pz * _m[10] + _m[14], _nx, _ny, _nz, _uv[_k * 2], _uv[_k * 2 + 1] * _k0, _joints, __full);
            }
        }
    };
    static __full = [1, 0, 0, 0];

    /// are c and d on different sides of the line from a to b, seen in the face?
    static __apart = function(_a, _b, _c, _d)
    {
        var _lx = _b[0] - _a[0], _ly = _b[1] - _a[1], _lz = _b[2] - _a[2], _cx = _c[0] - _a[0], _cy = _c[1] - _a[1], _cz = _c[2] - _a[2], _ll = max(0.0000001, _lx * _lx + _ly * _ly + _lz * _lz), _t = (_cx * _lx + _cy * _ly + _cz * _lz) / _ll;
        _cx -= _lx * _t; _cy -= _ly * _t; _cz -= _lz * _t;
        return _cx * (_d[0] - _a[0]) + _cy * (_d[1] - _a[1]) + _cz * (_d[2] - _a[2]) < 0;
    };

    static __mesh = function(_e, _node, _bones)
    {
        var _points = __gltf_bb_get(_e, "vertices"), _faces = __gltf_bb_get(_e, "faces");
        if (!is_struct(_points) || !is_struct(_faces)) return;
        var _names = struct_get_names(_points), _at = {}, _o = __gltf_bb_three(_e, "origin", 0), _a = __gltf_bb_three(_e, "rotation", 0), _parent = nodes[_node].origin, _in_bones = is_array(_bones) && array_length(_bones) > 0;
        for (var _i = 0; _i < array_length(_names); _i++)
        {
            var _p = _points[$ _names[_i]];
            if (is_array(_p) && array_length(_p) > 2) _at[$ _names[_i]] = { p: [__gltf_bb_number(_p[0], 0) * unit, __gltf_bb_number(_p[1], 0) * unit, __gltf_bb_number(_p[2], 0) * unit], n: [0, 0, 0], joints: undefined, weights: undefined };
        }
        var _skinned = skin || _in_bones, _m = __gltf_bb_matrix(__gltf_bb_turn(_a[0], _a[1], _a[2], true), (_o[0] - _parent[0]) * unit, (_o[1] - _parent[1]) * unit, (_o[2] - _parent[2]) * unit);
        if (_skinned) _m = matrix_multiply(_m, nodes[_node].world);
        if (_in_bones)
        {
            var _short = string_copy(string(__gltf_bb_get(_e, "uuid", "")), 1, 6);
            for (var _i = 0; _i < array_length(_names); _i++)
            {
                var _pairs = [], _v = _at[$ _names[_i]], _sum = 0;
                if (_v == undefined) continue;
                for (var _b = 0; _b < array_length(_bones); _b++)
                {
                    var _w = __gltf_bb_number(__gltf_bb_get(_bones[_b].weights, _short + ":" + _names[_i]) ?? __gltf_bb_get(_bones[_b].weights, _names[_i]), 0);
                    if (_w > 0) array_push(_pairs, [_w, _bones[_b].node]);
                }
                array_sort(_pairs, function(_x, _y) { return _y[0] - _x[0]; });
                _v.joints = [0, 0, 0, 0];
                _v.weights = [0, 0, 0, 0];
                for (var _k = 0; _k < min(4, array_length(_pairs)); _k++) { _v.joints[_k] = __bone(_pairs[_k][1]); _v.weights[_k] = _pairs[_k][0]; _sum += _pairs[_k][0]; }
                if (_sum <= 0) { _v.joints[0] = __bone(_node); _v.weights[0] = 1; _sum = 1; }
                for (var _k = 0; _k < 4; _k++) _v.weights[_k] /= _sum;
            }
        }
        var _joints = _skinned && !_in_bones ? [__bone(_node), 0, 0, 0] : undefined, _smooth = __gltf_bb_get(_e, "shading", "flat") == "smooth", _color = __gltf_bb_number(__gltf_bb_get(_e, "color"), 0), _keys = struct_get_names(_faces), _rings = [], _left = 0;
        array_sort(_keys, true); // the same order everywhere
        for (var _i = 0; _i < array_length(_keys); _i++)
        {
            var _f = _faces[$ _keys[_i]], _list = __gltf_bb_list(_f, "vertices"), _n = array_length(_list), _ok = _n == 3 || _n == 4;
            if (_n > 4) _left++;
            for (var _k = 0; _k < _n; _k++) if (_at[$ string(_list[_k])] == undefined) _ok = false;
            if (!_ok) continue;
            var _ring = _list;
            if (_n == 4)
            {
                var _pa = _at[$ _list[0]].p, _pb = _at[$ _list[1]].p, _pc = _at[$ _list[2]].p, _pd = _at[$ _list[3]].p;
                if (__apart(_pb, _pc, _pa, _pd)) _ring = [_list[2], _list[0], _list[1], _list[3]];
                else if (__apart(_pa, _pb, _pc, _pd)) _ring = [_list[0], _list[2], _list[1], _list[3]];
            }
            var _p0 = _at[$ _ring[0]].p, _p1 = _at[$ _ring[1]].p, _p2 = _at[$ _ring[2]].p, _ax = _p1[0] - _p0[0], _ay = _p1[1] - _p0[1], _az = _p1[2] - _p0[2], _bx = _p2[0] - _p0[0], _by = _p2[1] - _p0[1], _bz = _p2[2] - _p0[2];
            var _nx = _ay * _bz - _az * _by, _ny = _az * _bx - _ax * _bz, _nz = _ax * _by - _ay * _bx, _l = point_distance_3d(0, 0, 0, _nx, _ny, _nz);
            if (_l * 1000000 < 0.01) continue;
            _nx /= _l; _ny /= _l; _nz /= _l;
            for (var _k = 0; _k < _n; _k++) { var _sum3 = _at[$ _ring[_k]].n; _sum3[0] += _nx; _sum3[1] += _ny; _sum3[2] += _nz; }
            array_push(_rings, { ring: _ring, normal: [_nx, _ny, _nz], face: _f });
        }
        if (_left > 0) __warn($"{__gltf_bb_get(_e, "name", "a mesh")}: {_left} faces with more than 4 corners are left out");
        for (var _i = 0; _i < array_length(_rings); _i++)
        {
            var _f = _rings[_i], _ring = _f.ring, _texture = __texture(_f.face), _uvs = __gltf_bb_get(_f.face, "uv"), _corners_n = array_length(_ring) == 4 ? 6 : 3;
            if (_texture == -2) continue;
            var _size = __uv_size(_texture), _b = __bucket(_node, _texture, _color, 0, _skinned), _k0 = _texture < 0 ? 1 : frame_height[_texture];
            static _order = [0, 1, 2, 0, 2, 3];
            for (var _k = 0; _k < _corners_n; _k++)
            {
                var _name = _ring[_order[_k]], _v = _at[$ _name], _p = _v.p, _n3 = _smooth ? _v.n : _f.normal, _uv = __gltf_bb_get(_uvs, _name), _u = is_array(_uv) && array_length(_uv) > 1 ? __gltf_bb_number(_uv[0], 0) : 0, _w2 = is_array(_uv) && array_length(_uv) > 1 ? __gltf_bb_number(_uv[1], 0) : 0;
                var _l = max(0.0000001, point_distance_3d(0, 0, 0, _n3[0], _n3[1], _n3[2])), _qx = _n3[0] / _l, _qy = _n3[1] / _l, _qz = _n3[2] / _l;
                __vertex(_b, _p[0] * _m[0] + _p[1] * _m[4] + _p[2] * _m[8] + _m[12], _p[0] * _m[1] + _p[1] * _m[5] + _p[2] * _m[9] + _m[13], _p[0] * _m[2] + _p[1] * _m[6] + _p[2] * _m[10] + _m[14],
                    _qx * _m[0] + _qy * _m[4] + _qz * _m[8], _qx * _m[1] + _qy * _m[5] + _qz * _m[9], _qx * _m[2] + _qy * _m[6] + _qz * _m[10], _u / _size[0], _w2 / _size[1] * _k0, _joints ?? _v.joints, _v.weights ?? __full);
            }
        }
    };

    // ------------------------------------------------------------------------------------------------ animations
    /// the value of a point of a key for one axis at a time
    static __point = function(_key, _side, _axis, _time)
    {
        var _p = _key.points[_side == 1 ? array_length(_key.points) - 1 : 0];
        return molang.value(_p[_axis], _time) * _key.signs[_axis];
    };

    /// what a channel has at a time, one axis
    static __sample = function(_keys, _i, _time, _axis, _loops)
    {
        // _i: the key before the time, -1 = before the first
        var _n = array_length(_keys);
        if (_i < 0) return __point(_keys[0], 0, _axis, _time);
        var _a = _keys[_i];
        if (_i >= _n - 1 || _a.kind == "step") return __point(_a, 1, _axis, _time);
        var _b = _keys[_i + 1], _gap = _b.time - _a.time, _t = clamp((_time - _a.time) / max(0.000001, _gap), 0, 1), _va = __point(_a, 1, _axis, _time), _vb = __point(_b, 0, _axis, _time);
        if (_a.kind == "linear" && (_b.kind == "linear" || _b.kind == "step")) return lerp(_va, _vb, _t);
        if (_a.kind == "catmullrom" || _b.kind == "catmullrom")
        {
            var _before = array_length(_a.points) > 1 ? undefined : (_i > 0 ? _keys[_i - 1] : (_loops && _n > 2 ? _keys[_n - 2] : undefined));
            var _after = array_length(_b.points) > 1 ? undefined : (_i + 2 < _n ? _keys[_i + 2] : (_loops && _n > 2 ? _keys[1] : undefined));
            var _v0 = _before == undefined ? _va : __point(_before, 1, _axis, _time), _v3 = _after == undefined ? _vb : __point(_after, 0, _axis, _time), _t2 = _t * _t, _t3 = _t2 * _t;
            return (2 * _t3 - 3 * _t2 + 1) * _va + (_t3 - 2 * _t2 + _t) * (_vb - _v0) / 2 + (3 * _t2 - 2 * _t3) * _vb + (_t3 - _t2) * (_v3 - _va) / 2;
        }
        // a curve with handles: find where on it the time is, then its value
        var _right = _a.kind == "bezier", _left = _b.kind == "bezier", _x1 = _right ? clamp(_a.right_time[_axis], 0, _gap) : 0, _x2 = _left ? _gap + clamp(_b.left_time[_axis], -_gap, 0) : _gap;
        var _y1 = _va + (_right ? _a.right_value[_axis] * _a.signs[_axis] : 0), _y2 = _vb + (_left ? _b.left_value[_axis] * _b.signs[_axis] : 0), _low = 0, _high = 1, _want = _t * _gap, _s = _t;
        repeat (24)
        {
            var _r = 1 - _s, _x = 3 * _r * _r * _s * _x1 + 3 * _r * _s * _s * _x2 + _s * _s * _s * _gap;
            if (_x < _want) _low = _s; else _high = _s;
            _s = (_low + _high) / 2;
        }
        var _r = 1 - _s;
        return _r * _r * _r * _va + 3 * _r * _r * _s * _y1 + 3 * _r * _s * _s * _y2 + _s * _s * _s * _vb;
    };

    static __handles = function(_key, _name, _default)
    {
        var _v = __gltf_bb_get(_key, _name);
        return [is_array(_v) && array_length(_v) > 0 ? __gltf_bb_number(_v[0], _default) : _default, is_array(_v) && array_length(_v) > 1 ? __gltf_bb_number(_v[1], _default) : _default, is_array(_v) && array_length(_v) > 2 ? __gltf_bb_number(_v[2], _default) : _default];
    };

    /// the keys of one channel, in order
    static __keys = function(_list, _channel)
    {
        var _out = [], _old = version < 5, _signs = _channel == "rotation" && _old ? [-1, -1, 1] : (_channel == "position" && _old ? [-1, 1, 1] : [1, 1, 1]);
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _k = _list[_i];
            if (__gltf_bb_get(_k, "channel") != _channel) continue;
            var _points = __gltf_bb_list(_k, "data_points"), _p = [];
            if (array_length(_points) == 0) _points = [__gltf_bb_get(_k, "values", _k)];
            static _axes = ["x", "y", "z"];
            for (var _j = 0; _j < min(2, array_length(_points)); _j++)
            {
                var _three = [0, 0, 0];
                for (var _a = 0; _a < 3; _a++) _three[_a] = molang.compile(__gltf_bb_get(_points[_j], _axes[_a], _channel == "scale" ? 1 : 0));
                array_push(_p, _three);
            }
            var _moving = false;
            for (var _j = 0; _j < array_length(_p); _j++) for (var _a = 0; _a < 3; _a++) if (is_array(_p[_j][_a])) _moving = true;
            array_push(_out, { time: max(0, __gltf_bb_number(__gltf_bb_get(_k, "time"), 0)), kind: __gltf_bb_get(_k, "interpolation", "linear"), points: _p, signs: _signs, moving: _moving, number: _i,
                left_time: __handles(_k, "bezier_left_time", -0.1), left_value: __handles(_k, "bezier_left_value", 0), right_time: __handles(_k, "bezier_right_time", 0.1), right_value: __handles(_k, "bezier_right_value", 0) });
        }
        array_sort(_out, function(_a, _b) { return _a.time != _b.time ? (_a.time < _b.time ? -1 : 1) : _a.number - _b.number; });
        return _out;
    };

    static __animation = function(_a)
    {
        var _name = string(__gltf_bb_get(_a, "name", "animation")), _loop = string(__gltf_bb_get(_a, "loop", "once")), _length = max(0, __gltf_bb_number(__gltf_bb_get(_a, "length"), 0)), _animators = __gltf_bb_get(_a, "animators") ?? __gltf_bb_get(_a, "bones");
        var _tell = { name: _name, length: _length, repeats: _loop, markers: [], events: [] }, _marks = __gltf_bb_list(_a, "markers"), _tracks = [];
        for (var _i = 0; _i < array_length(_marks); _i++) array_push(_tell.markers, { time: __gltf_bb_number(__gltf_bb_get(_marks[_i], "time"), 0), name: string(__gltf_bb_get(_marks[_i], "name", "")) });
        molang.problem = "";
        var _weight = __gltf_bb_get(_a, "blend_weight", ""), _much = _weight == "" ? 1 : molang.compile(_weight);
        if (is_array(_much) || molang.problem != "") { _much = 1; __warn($"{_name}: its blend weight \"{_weight}\" isn't used"); }
        molang.problem = "";
        var _pace = string_trim(string(__gltf_bb_get(_a, "anim_time_update", "")));
        if (_pace != "" && _pace != "0") __warn($"{_name}: its own pace \"{_pace}\" isn't used");
        if (is_struct(_animators))
        {
            var _ids = struct_get_names(_animators);
            array_sort(_ids, true);
            for (var _i = 0; _i < array_length(_ids); _i++)
            {
                var _one = _animators[$ _ids[_i]], _list = is_array(_one) ? _one : __gltf_bb_list(_one, "keyframes");
                if (_ids[_i] == "effects" || __gltf_bb_get(_one, "type") == "effect") { __events(_list, _tell); continue; }
                var _node = by_id[$ _ids[_i]] ?? by_name[$ string_lower(_ids[_i])] ?? by_name[$ string_lower(string(__gltf_bb_get(_one, "name", "")))];
                if (_node == undefined || array_length(_list) == 0) continue;
                if (__gltf_bb_get(_one, "type") == "null_object") { __warn($"{_name}: {nodes[_node].name} pulls a chain of bones (IK), which isn't read. Bake it in Blockbench first"); continue; }
                if (__gltf_bb_get(_one, "rotation_global", false) == true) __warn($"{_name}: {nodes[_node].name} has rotations against the world, read as ordinary ones");
                static _channels = ["position", "rotation", "scale"];
                for (var _c = 0; _c < 3; _c++)
                {
                    var _keys = __keys(_list, _channels[_c]);
                    if (array_length(_keys) == 0) continue;
                    _length = max(_length, _keys[array_length(_keys) - 1].time);
                    array_push(_tracks, { node: _node, channel: _c, keys: _keys });
                }
                if (molang.problem != "")
                {
                    array_push(report.left_out, { name: _name, reason: $"{nodes[_node].name} uses {molang.problem}" });
                    __warn($"{_name} is left out: {nodes[_node].name} uses {molang.problem}, which isn't read. Give it a value in options.values, or bake the animation in Blockbench");
                    molang.problem = "";
                    return;
                }
            }
        }
        _tell.length = _length;
        array_push(report.animations, _tell);
        var _samplers = [], _targets = [];
        for (var _i = 0; _i < array_length(_tracks); _i++) __track(_tracks[_i], _length, _loop == "loop", _much, _samplers, _targets);
        if (array_length(_samplers) == 0) // an animation without movement still has its name and length
            __track({ node: 0, channel: 2, keys: [{ time: 0, kind: "linear", points: [[1, 1, 1]], signs: [1, 1, 1], moving: false }] }, _length, false, 1, _samplers, _targets);
        array_push(tracks, "{\"name\":" + json_stringify(_name) + ",\"samplers\":[" + string_join_ext(",", _samplers) + "],\"channels\":[" + string_join_ext(",", _targets) + "]}");
    };

    static __events = function(_list, _tell)
    {
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _points = __gltf_bb_list(_list[_i], "data_points");
            for (var _j = 0; _j < array_length(_points); _j++)
                array_push(_tell.events, { time: __gltf_bb_number(__gltf_bb_get(_list[_i], "time"), 0), kind: string(__gltf_bb_get(_list[_i], "channel", "")), effect: string(__gltf_bb_get(_points[_j], "effect", "")), locator: string(__gltf_bb_get(_points[_j], "locator", "")), script: string(__gltf_bb_get(_points[_j], "script", "")) });
        }
        array_sort(_tell.events, function(_a, _b) { return _a.time < _b.time ? -1 : (_a.time > _b.time ? 1 : 0); });
    };

    /// one channel of one node: the times where something has to be said, then the values
    static __track = function(_t, _length, _loops, _much, _samplers, _targets)
    {
        var _keys = _t.keys, _n = array_length(_keys), _times = [], _at = [], _tiny = 0.0005; // _at: which key comes before each time
        if (_length > 0 && _keys[0].time > 0.0001) __span(_times, _at, 0, _keys[0].time, _keys[0].moving ? 1 / rate : 0, -1);
        for (var _i = 0; _i < _n; _i++)
        {
            var _k = _keys[_i], _next = _i + 1 < _n ? _keys[_i + 1] : undefined;
            if (array_length(_k.points) > 1 && _k.time > _tiny) { array_push(_times, _k.time - _tiny); array_push(_at, _i - 1); }
            array_push(_times, _k.time);
            array_push(_at, _i);
            if (_next == undefined) { if (_length > _k.time) __span(_times, _at, _k.time, _length, _k.moving ? 1 / rate : 0, _i); continue; }
            var _step = 1 / rate, _simple = !_k.moving && !_next.moving;
            if (_k.kind == "step")
            {
                if (_simple) _step = 0;
                if (_next.time - _k.time > _tiny * 2) { __span(_times, _at, _k.time, _next.time - _tiny, _step, _i); array_push(_times, _next.time - _tiny); array_push(_at, _i); }
                continue;
            }
            if (_simple && _k.kind == "linear" && (_next.kind == "linear" || _next.kind == "step"))
            {
                _step = 0;
                if (_t.channel == 1) // turning around one axis is a straight way, around several it isn't
                {
                    var _axes = 0, _most = 0;
                    for (var _a = 0; _a < 3; _a++) { var _d = abs(__point(_k, 1, _a, 0) - __point(_next, 0, _a, 0)); if (_d > 0.0001) _axes++; _most = max(_most, _d); }
                    if (_axes > 1) _step = 1 / rate;
                    else if (_most > 80) _step = (_next.time - _k.time) / ceil(_most / 80);
                }
            }
            __span(_times, _at, _k.time, _next.time, _step, _i);
        }
        if (_length > _times[array_length(_times) - 1] + 0.0001) { array_push(_times, _length); array_push(_at, _n - 1); }
        // times must grow
        var _count = 0, _last = -1, _start = __align(), _size = array_length(_times), _good = [];
        for (var _i = 0; _i < _size; _i++) if (_times[_i] > _last + 0.00005) { _last = _times[_i]; array_push(_good, _i); buffer_write(bin, buffer_f32, _last); _count++; }
        var _in = __accessor(_start, _count * 4, 0, _count, 5126, "SCALAR", [_times[_good[0]]], [_last]);
        _start = __align();
        var _node = nodes[_t.node], _rest = _node.angles;
        for (var _i = 0; _i < _count; _i++)
        {
            var _time = _times[_good[_i]], _k = _at[_good[_i]], _x = __sample(_keys, _k, _time, 0, _loops), _y = __sample(_keys, _k, _time, 1, _loops), _z = __sample(_keys, _k, _time, 2, _loops);
            if (_t.channel == 0) { _x = _x * _much * unit + _node.t[0]; _y = _y * _much * unit + _node.t[1]; _z = _z * _much * unit + _node.t[2]; }
            else if (_t.channel == 2)
            {
                _x = 1 + (_x - 1) * _much; _y = 1 + (_y - 1) * _much; _z = 1 + (_z - 1) * _much;
                if (_x == 0) _x = 0.00001;
                if (_y == 0) _y = 0.00001;
                if (_z == 0) _z = 0.00001;
            }
            else
            {
                var _q = __gltf_bb_turn(_rest[0] + _x * _much, _rest[1] + _y * _much, _rest[2] + _z * _much);
                _x = _q[0]; _y = _q[1]; _z = _q[2];
                buffer_write(bin, buffer_f32, _x); buffer_write(bin, buffer_f32, _y); buffer_write(bin, buffer_f32, _z); buffer_write(bin, buffer_f32, _q[3]);
                continue;
            }
            buffer_write(bin, buffer_f32, _x); buffer_write(bin, buffer_f32, _y); buffer_write(bin, buffer_f32, _z);
        }
        var _out = __accessor(_start, _count * (_t.channel == 1 ? 16 : 12), 0, _count, 5126, _t.channel == 1 ? "VEC4" : "VEC3");
        static _paths = ["translation", "rotation", "scale"];
        array_push(_targets, $"\{\"sampler\":{array_length(_samplers)},\"target\":\{\"node\":{_t.node},\"path\":\"{_paths[_t.channel]}\"\}\}");
        array_push(_samplers, $"\{\"input\":{_in},\"output\":{_out},\"interpolation\":\"LINEAR\"\}");
    };
    /// times between two others, not with the ends
    static __span = function(_times, _at, _from, _to, _step, _key)
    {
        if (_step <= 0) { if (_key < 0) { array_push(_times, _from); array_push(_at, _key); } return; }
        if (_key < 0) { array_push(_times, _from); array_push(_at, _key); }
        var _n = min(20000, ceil((_to - _from) / _step - 0.001));
        for (var _i = 1; _i < _n; _i++) { array_push(_times, _from + (_to - _from) * _i / _n); array_push(_at, _key); }
    };

    // ------------------------------------------------------------------------------------------------ the .glb
    static __align = function() { while (buffer_tell(bin) mod 4 != 0) buffer_write(bin, buffer_u8, 0); return buffer_tell(bin); };
    static __view = function(_start, _bytes, _stride) { array_push(views, _stride > 0 ? $"\{\"buffer\":0,\"byteOffset\":{_start},\"byteLength\":{_bytes},\"byteStride\":{_stride}\}" : $"\{\"buffer\":0,\"byteOffset\":{_start},\"byteLength\":{_bytes}\}"); return array_length(views) - 1; };
    static __numbers = function(_list)
    {
        var _s = "";
        for (var _i = 0; _i < array_length(_list); _i++) _s += (_i ? "," : "") + string_format(_list[_i], 1, 7);
        return "[" + _s + "]";
    };
    static __accessor = function(_start, _bytes, _stride, _count, _type, _shape, _low = undefined, _high = undefined, _view_number = -1, _inside = 0)
    {
        var _v = _view_number < 0 ? __view(_start, _bytes, _stride) : _view_number;
        array_push(accessors, $"\{\"bufferView\":{_v},\"byteOffset\":{_inside},\"componentType\":{_type},\"count\":{_count},\"type\":\"{_shape}\"" + (_low == undefined ? "" : ",\"min\":" + __numbers(_low) + ",\"max\":" + __numbers(_high)) + "}");
        return array_length(accessors) - 1;
    };

    /// the picture's bytes in a new buffer, -1 = there is none
    static __picture = function(_t)
    {
        var _source = __gltf_bb_get(_t, "source", ""), _comma = is_string(_source) ? string_pos(",", _source) : 0;
        if (_comma > 0 && string_pos("data:", _source) == 1)
        {
            var _b = buffer_base64_decode(string_delete(_source, 1, _comma));
            if (_b >= 0 && buffer_get_size(_b) > 24) return _b;
            if (_b >= 0) buffer_delete(_b);
        }
        static _names = ["relative_path", "path", "name"];
        for (var _i = 0; _i < 3; _i++)
        {
            var _file = string(__gltf_bb_get(_t, _names[_i], ""));
            if (_file == "") continue;
            _file = string_replace_all(_file, "\\", "/");
            static _where = [0, 1];
            for (var _k = 0; _k < 2; _k++)
            {
                var _full = folder + (_k == 0 && _i == 0 ? _file : filename_name(_file));
                if (file_exists(_full)) return buffer_load(_full);
            }
        }
        return -1;
    };

    static __convert = function(_json)
    {
        var _meta = _json[$ "meta"], _parts = string_split(string(__gltf_bb_get(_meta, "format_version", __gltf_bb_get(_meta, "format", "4.0"))), ".");
        version = __gltf_bb_number(_parts[0], 4) + (array_length(_parts) > 1 ? __gltf_bb_number(_parts[1], 0) / 100 : 0);
        if (version >= 6) __warn($"format {string_join_ext(".", _parts)} is newer than this script knows");
        format = string(__gltf_bb_get(_meta, "model_format", __gltf_bb_get(_meta, "bone_rig", false) == true ? "bedrock_old" : "java_block"));
        box_uv = __gltf_bb_get(_meta, "box_uv", false) == true;
        rigged = format != "java_block";
        own_uv = version >= 4.09 && array_contains(["free", "optifine_entity", "optifine_part", "image"], format);
        one_texture = array_contains(["bedrock", "bedrock_old", "skin", "modded_entity"], format);
        report.name = string(__gltf_bb_get(_json, "name", ""));
        report.version = string_join_ext(".", _parts);
        report.format = format;
        var _res = __gltf_bb_get(_json, "resolution");
        size = [max(1, __gltf_bb_number(__gltf_bb_get(_res, "width"), 16)), max(1, __gltf_bb_number(__gltf_bb_get(_res, "height"), 16))];
        textures = __gltf_bb_list(_json, "textures");
        default_texture = array_length(textures) > 0 && (one_texture || format == "bedrock_block") ? 0 : -1;
        for (var _i = 0; _i < array_length(textures); _i++) if (default_texture == 0 && __gltf_bb_get(textures[_i], "use_as_default", false) == true) { default_texture = _i; break; }
        var _lines = string_split(string_lower(string(__gltf_bb_get(_json, "variable_placeholders", ""))) + "\n" + string_lower(string(__gltf_bb_get(_json, "animation_variable_placeholders", ""))), "\n", true);
        for (var _i = 0; _i < array_length(_lines); _i++)
        {
            var _eq = string_pos("=", _lines[_i]);
            if (_eq > 1) molang.lines[$ string_replace_all(string_copy(_lines[_i], 1, _eq - 1), " ", "")] = string_trim(string_delete(_lines[_i], 1, _eq));
        }

        // pictures first: a face's place in one with several frames depends on how many it has
        var _images = [], _image_texts = [], _texture_texts = [];
        frame_height = array_create(array_length(textures), 1);
        for (var _i = 0; _i < array_length(textures); _i++)
        {
            var _t = textures[_i], _b = __picture(_t), _name = string(__gltf_bb_get(_t, "name", $"picture {_i}")), _w = 0, _h = 0, _mime = "image/png", _image = -1;
            if (_b >= 0 && buffer_get_size(_b) > 24)
            {
                var _long = buffer_get_size(_b);
                if (buffer_peek(_b, 0, buffer_u32) == 0x474e5089)
                {
                    _w = buffer_peek(_b, 16, buffer_u8) * 16777216 + buffer_peek(_b, 17, buffer_u8) * 65536 + buffer_peek(_b, 18, buffer_u8) * 256 + buffer_peek(_b, 19, buffer_u8);
                    _h = buffer_peek(_b, 20, buffer_u8) * 16777216 + buffer_peek(_b, 21, buffer_u8) * 65536 + buffer_peek(_b, 22, buffer_u8) * 256 + buffer_peek(_b, 23, buffer_u8);
                    _w = real(_w); // whole numbers of 64 bits divide without a fraction
                    _h = real(_h);
                }
                else if (buffer_peek(_b, 0, buffer_u16) == 0xd8ff) _mime = "image/jpeg";
                else __warn($"{_name}: a picture that is no png and no jpeg");
                var _start = __align();
                buffer_resize(bin, max(buffer_get_size(bin), _start + _long + 16));
                buffer_copy(_b, 0, _long, bin, _start);
                buffer_seek(bin, buffer_seek_start, _start + _long);
                array_push(_image_texts, $"\{\"bufferView\":{__view(_start, _long, 0)},\"mimeType\":\"{_mime}\",\"name\":" + json_stringify(_name) + "}");
                _image = array_length(_image_texts) - 1;
            }
            else __warn($"{_name}: its picture is missing");
            if (_b >= 0) buffer_delete(_b);
            array_push(_images, _image >= 0 ? array_length(_texture_texts) : -1);
            if (_image >= 0) array_push(_texture_texts, $"\{\"source\":{_image},\"sampler\":0,\"name\":" + json_stringify(_name) + "}");
            // frames lie under each other when the picture is taller than its numbers say
            var _uw = __gltf_bb_number(__gltf_bb_get(_t, "uv_width"), size[0]), _uh = __gltf_bb_number(__gltf_bb_get(_t, "uv_height"), size[1]), _frames = 1;
            if (_w > 0 && _h > 0 && _uw > 0 && _uh > 0) _frames = max(1, ceil((_uw / _uh) / (_w / _h) - 0.05));
            frame_height[_i] = 1 / _frames;
            array_push(report.pictures, { name: _name, width: _w, height: _h, mode: string(__gltf_bb_get(_t, "render_mode", "default")), frames: _frames, frames_per_second: format == "java_block" ? 20 / max(1, __gltf_bb_number(__gltf_bb_get(_t, "frame_time"), 1)) : __gltf_bb_number(__gltf_bb_get(_t, "fps"), 7) });
        }

        // the tree
        groups = {};
        var _list = __gltf_bb_list(_json, "groups");
        for (var _i = 0; _i < array_length(_list); _i++) groups[$ string(__gltf_bb_get(_list[_i], "uuid", $"group {_i}"))] = _list[_i];
        _list = __gltf_bb_list(_json, "elements");
        if (array_length(_list) == 0) _list = __gltf_bb_list(_json, "cubes");
        for (var _i = 0; _i < array_length(_list); _i++) elements[$ string(__gltf_bb_get(_list[_i], "uuid", $"element {_i}"))] = _list[_i];
        __node(report.name == "" ? "model" : report.name, -1, [0, 0, 0], turn ? [0, 1, 0, 0] : [0, 0, 0, 1], [0, 0, 0]);
        // rest matrices are needed without the turn of the whole; the skin puts it back
        var _tree = __gltf_bb_list(_json, "outliner");
        for (var _pass = 0; _pass < 2; _pass++)
            for (var _i = 0; _i < array_length(_tree); _i++) if (is_struct(_tree[_i]) == (_pass == 0)) __group(_tree[_i], 0, 0, undefined);
        for (var _i = 0; _i < array_length(_list); _i++) __group(string(__gltf_bb_get(_list[_i], "uuid", $"element {_i}")), 0, 0, undefined);

        // meshes: one for each node, one part for each picture
        var _mesh_texts = [], _skin_node = -1, _of_node = {};
        for (var _i = 0; _i < array_length(buckets); _i++)
        {
            var _b = buckets[_i], _stride = _b.skinned ? 56 : 32, _bytes = _b.count * _stride, _start = __align();
            if (_b.count == 0) continue;
            buffer_resize(bin, max(buffer_get_size(bin), _start + _bytes + 16));
            buffer_copy(_b.bytes, 0, _bytes, bin, _start);
            buffer_seek(bin, buffer_seek_start, _start + _bytes);
            var _v = __view(_start, _bytes, _stride), _pos = __accessor(0, 0, 0, _b.count, 5126, "VEC3", _b.low, _b.high, _v, 0), _nor = __accessor(0, 0, 0, _b.count, 5126, "VEC3", undefined, undefined, _v, 12), _tex = __accessor(0, 0, 0, _b.count, 5126, "VEC2", undefined, undefined, _v, 24);
            var _text = $"\{\"attributes\":\{\"POSITION\":{_pos},\"NORMAL\":{_nor},\"TEXCOORD_0\":{_tex}";
            if (_b.skinned)
            {
                var _joi = __accessor(0, 0, 0, _b.count, 5123, "VEC4", undefined, undefined, _v, 32), _wei = __accessor(0, 0, 0, _b.count, 5126, "VEC4", undefined, undefined, _v, 40);
                _text += $",\"JOINTS_0\":{_joi},\"WEIGHTS_0\":{_wei}";
                if (_skin_node < 0) _skin_node = __node("skin", -1, [0, 0, 0], [0, 0, 0, 1], [0, 0, 0]);
            }
            _text += $"\},\"material\":{_b.material}\}";
            var _key = string(_b.skinned ? _skin_node : _b.node);
            if (_of_node[$ _key] == undefined) _of_node[$ _key] = [];
            array_push(_of_node[$ _key], _text);
        }
        for (var _i = 0; _i < array_length(nodes); _i++)
        {
            var _p = _of_node[$ string(_i)];
            if (_p == undefined) continue;
            nodes[_i].mesh = array_length(_mesh_texts);
            array_push(_mesh_texts, "{\"name\":" + json_stringify(nodes[_i].name) + ",\"primitives\":[" + string_join_ext(",", _p) + "]}");
        }

        _list = __gltf_bb_list(_json, "animations");
        for (var _i = 0; _i < array_length(_list); _i++) __animation(_list[_i]);

        // the text
        var _node_texts = [], _roots = [], _material_texts = [], _skin_text = "";
        for (var _i = 0; _i < array_length(nodes); _i++)
        {
            var _n = nodes[_i], _s = "{\"name\":" + json_stringify(_n.name) + ",\"translation\":" + __numbers(_n.t) + ",\"rotation\":" + __numbers(_n.q);
            if (array_length(_n.children) > 0)
            {
                var _c = "";
                for (var _k = 0; _k < array_length(_n.children); _k++) _c += (_k ? "," : "") + string(_n.children[_k]);
                _s += ",\"children\":[" + _c + "]";
            }
            if (_n.mesh >= 0) _s += $",\"mesh\":{_n.mesh}";
            if (_i == _skin_node) _s += ",\"skin\":0";
            array_push(_node_texts, _s + "}");
            if (_n.parent < 0) array_push(_roots, string(_i));
        }
        if (_skin_node >= 0)
        {
            var _start = __align(), _names = "";
            for (var _i = 0; _i < array_length(bones); _i++)
            {
                // the inverse of a turn and a place
                var _m = nodes[bones[_i]].world, _x = _m[12], _y = _m[13], _z = _m[14];
                var _inv = [_m[0], _m[4], _m[8], 0, _m[1], _m[5], _m[9], 0, _m[2], _m[6], _m[10], 0, 0 - (_x * _m[0] + _y * _m[1] + _z * _m[2]), 0 - (_x * _m[4] + _y * _m[5] + _z * _m[6]), 0 - (_x * _m[8] + _y * _m[9] + _z * _m[10]), 1];
                for (var _k = 0; _k < 16; _k++) buffer_write(bin, buffer_f32, _inv[_k]);
                _names += (_i ? "," : "") + string(bones[_i]);
            }
            _skin_text = ",\"skins\":[{\"inverseBindMatrices\":" + string(__accessor(_start, array_length(bones) * 64, 0, array_length(bones), 5126, "MAT4")) + ",\"joints\":[" + _names + "]}]";
        }
        static _colors = [[0.64, 0.80, 0.96], [0.96, 0.85, 0.42], [0.93, 0.62, 0.36], [0.90, 0.40, 0.36], [0.67, 0.52, 0.86], [0.30, 0.52, 0.93], [0.36, 0.78, 0.46], [0.75, 0.93, 0.42], [0.95, 0.66, 0.85], [0.78, 0.80, 0.84]];
        for (var _i = 0; _i < array_length(materials); _i++)
        {
            var _m = materials[_i], _t = _m.texture >= 0 ? textures[_m.texture] : undefined, _map = _m.texture >= 0 ? _images[_m.texture] : -1, _mode = _t == undefined ? "default" : string(__gltf_bb_get(_t, "render_mode", "default")), _s = "{\"name\":";
            var _own = _t == undefined ? "colour" : string(__gltf_bb_get(_t, "name", "picture")), _glow = _m.light / 15, _base = _map >= 0 ? [1, 1, 1] : _colors[abs(floor(_m.color)) mod 10], _blend = array_contains(see_through, _own) || _mode == "additive";
            if (_mode == "emissive" || _mode == "additive") _glow = 1;
            if (_glow > 0) _base = [_base[0] * (1 - _glow), _base[1] * (1 - _glow), _base[2] * (1 - _glow)];
            _s += json_stringify(_own) + ",\"pbrMetallicRoughness\":{\"metallicFactor\":0,\"roughnessFactor\":1,\"baseColorFactor\":" + __numbers([_base[0], _base[1], _base[2], 1]) + (_map >= 0 ? $",\"baseColorTexture\":\{\"index\":{_map}\}" : "") + "}";
            if (_glow > 0) _s += ",\"emissiveFactor\":" + __numbers([_glow, _glow, _glow]) + (_map >= 0 ? $",\"emissiveTexture\":\{\"index\":{_map}\}" : "");
            _s += _blend ? ",\"alphaMode\":\"BLEND\"" : (_map >= 0 && _mode != "emissive" ? ",\"alphaMode\":\"MASK\",\"alphaCutoff\":0.1" : "");
            var _sides = _t == undefined ? "auto" : string(__gltf_bb_get(_t, "render_sides", "auto"));
            if (_sides == "double" || (_sides == "auto" && format != "java_block")) _s += ",\"doubleSided\":true";
            array_push(_material_texts, _s + "}");
        }
        var _end = __align(), _text = "{\"asset\":{\"version\":\"2.0\",\"generator\":\"GMglTF_Blockbench\"},\"scene\":0,\"scenes\":[{\"nodes\":[" + string_join_ext(",", _roots) + "]}],\"nodes\":[" + string_join_ext(",", _node_texts) + "]";
        if (array_length(_mesh_texts) > 0) _text += ",\"meshes\":[" + string_join_ext(",", _mesh_texts) + "]";
        if (array_length(_material_texts) > 0) _text += ",\"materials\":[" + string_join_ext(",", _material_texts) + "]";
        if (array_length(_texture_texts) > 0) _text += ",\"textures\":[" + string_join_ext(",", _texture_texts) + "],\"images\":[" + string_join_ext(",", _image_texts) + "],\"samplers\":[{\"magFilter\":9728,\"minFilter\":9728,\"wrapS\":10497,\"wrapT\":10497}]";
        _text += _skin_text;
        if (array_length(tracks) > 0) _text += ",\"animations\":[" + string_join_ext(",", tracks) + "]";
        if (array_length(accessors) > 0) _text += ",\"accessors\":[" + string_join_ext(",", accessors) + "]";
        if (array_length(views) > 0) _text += ",\"bufferViews\":[" + string_join_ext(",", views) + "],\"buffers\":[{\"byteLength\":" + string(_end) + "}]";
        _text += "}";
        var _long = string_byte_length(_text), _pad = (4 - _long mod 4) mod 4, _total = 20 + _long + _pad + (_end > 0 ? 8 + _end : 0), _out = buffer_create(_total, buffer_fixed, 1);
        buffer_write(_out, buffer_u32, 0x46546c67);
        buffer_write(_out, buffer_u32, 2);
        buffer_write(_out, buffer_u32, _total);
        buffer_write(_out, buffer_u32, _long + _pad);
        buffer_write(_out, buffer_u32, 0x4e4f534a);
        buffer_write(_out, buffer_text, _text);
        repeat (_pad) buffer_write(_out, buffer_u8, 32);
        if (_end > 0)
        {
            buffer_write(_out, buffer_u32, _end);
            buffer_write(_out, buffer_u32, 0x004e4942);
            buffer_copy(bin, 0, _end, _out, 20 + _long + _pad + 8);
        }
        buffer_seek(_out, buffer_seek_start, _total);
        return _out;
    };
}
