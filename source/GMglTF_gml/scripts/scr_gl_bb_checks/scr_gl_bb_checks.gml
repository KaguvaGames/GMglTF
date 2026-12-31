// GMglTF demo: the self-test of GMglTF_Blockbench. The files and expected.json come from tools/make_blockbench.py, which works the numbers
// out by itself.

/// Every corner of a model in a pose, in the model's space: eight numbers each: place, normal, uv. [0] = the numbers, [1] = the area
function gl_bb_points(_model, _pose)
{
    var _out = [], _area = 0, _nodes = gltf_model_info(_model).nodes;
    for (var _n = 0; _n < array_length(_nodes); _n++)
    {
        var _mesh = _nodes[_n].mesh, _skin = _nodes[_n].skin;
        if (_mesh < 0) continue;
        var _f = _skin >= 0 ? gl_skin_floats(_pose, _skin) : gltf_pose_node_matrix(_pose, _n), _size = _skin >= 0 ? 56 : 36;
        for (var _p = 0; _p < gltf_primitive_count(_model, _mesh); _p++)
        {
            var _count = gltf_primitive_vertex_count(_model, _mesh, _p), _b = buffer_create(_count * _size, buffer_fixed, 1), _three = array_create(9, 0);
            gltf_primitive_write(_model, _mesh, _p, _skin >= 0 ? GltfVertex.Skinned : GltfVertex.Basic, _b);
            for (var _v = 0; _v < _count; _v++)
            {
                var _o = _v * _size, _x = buffer_peek(_b, _o, buffer_f32), _y = buffer_peek(_b, _o + 4, buffer_f32), _z = buffer_peek(_b, _o + 8, buffer_f32), _m = _f, _at = 0;
                if (_skin >= 0)
                {
                    _m = array_create(16, 0);
                    for (var _k = 0; _k < 4; _k++)
                    {
                        var _w = buffer_peek(_b, _o + 40 + _k * 4, buffer_f32), _j = buffer_peek(_b, _o + 36 + _k, buffer_u8) * 16;
                        if (_w > 0) for (var _i = 0; _i < 16; _i++) _m[_i] += _w * _f[_j + _i];
                    }
                }
                var _px = _x * _m[0] + _y * _m[4] + _z * _m[8] + _m[12], _py = _x * _m[1] + _y * _m[5] + _z * _m[9] + _m[13], _pz = _x * _m[2] + _y * _m[6] + _z * _m[10] + _m[14];
                _x = buffer_peek(_b, _o + 12, buffer_f32);
                _y = buffer_peek(_b, _o + 16, buffer_f32);
                _z = buffer_peek(_b, _o + 20, buffer_f32);
                // normals turn with the inverse of the matrix, turned over: these are its rows times the determinant
                var _nx = _x * (_m[5] * _m[10] - _m[6] * _m[9]) + _y * (_m[2] * _m[9] - _m[1] * _m[10]) + _z * (_m[1] * _m[6] - _m[2] * _m[5]);
                var _ny = _x * (_m[6] * _m[8] - _m[4] * _m[10]) + _y * (_m[0] * _m[10] - _m[2] * _m[8]) + _z * (_m[2] * _m[4] - _m[0] * _m[6]);
                var _nz = _x * (_m[4] * _m[9] - _m[5] * _m[8]) + _y * (_m[1] * _m[8] - _m[0] * _m[9]) + _z * (_m[0] * _m[5] - _m[1] * _m[4]), _l = max(0.0000001, point_distance_3d(0, 0, 0, _nx, _ny, _nz));
                if (_skin >= 0 && buffer_peek(_b, _o + 40, buffer_f32) < 0.999) // blended matrices: as the shaders do it
                {
                    _nx = _x * _m[0] + _y * _m[4] + _z * _m[8];
                    _ny = _x * _m[1] + _y * _m[5] + _z * _m[9];
                    _nz = _x * _m[2] + _y * _m[6] + _z * _m[10];
                    _l = max(0.0000001, point_distance_3d(0, 0, 0, _nx, _ny, _nz));
                }
                var _u = buffer_peek(_b, _o + 28, buffer_f32), _t = buffer_peek(_b, _o + 32, buffer_f32);
                array_push(_out, _px, _py, _pz, _nx / _l, _ny / _l, _nz / _l, _u, _t);
                _at = (_v mod 3) * 3;
                _three[_at] = _px; _three[_at + 1] = _py; _three[_at + 2] = _pz;
                if (_at == 6)
                {
                    var _ax = _three[3] - _three[0], _ay = _three[4] - _three[1], _az = _three[5] - _three[2], _bx = _px - _three[0], _by = _py - _three[1], _bz = _pz - _three[2];
                    _area += point_distance_3d(0, 0, 0, _ay * _bz - _az * _by, _az * _bx - _ax * _bz, _ax * _by - _ay * _bx) / 2;
                }
            }
            buffer_delete(_b);
        }
    }
    return [_out, _area];
}

/// How far the farthest corner is from the nearest one that has to be there, both ways: [distance, corners of a that b hasn't]
function gl_bb_apart(_a, _b, _near)
{
    var _worst = 0, _lost = 0, _n = array_length(_a), _m = array_length(_b);
    for (var _i = 0; _i < _n; _i += 8)
    {
        var _best = 1000, _x = _a[_i], _y = _a[_i + 1], _z = _a[_i + 2], _nx = _a[_i + 3], _ny = _a[_i + 4], _nz = _a[_i + 5], _u = _a[_i + 6], _v = _a[_i + 7];
        for (var _j = 0; _j < _m; _j += 8)
        {
            var _d = abs(_x - _b[_j]) + abs(_y - _b[_j + 1]) + abs(_z - _b[_j + 2]);
            if (_d < _best)
            {
                _d += abs(_nx - _b[_j + 3]) + abs(_ny - _b[_j + 4]) + abs(_nz - _b[_j + 5]) + abs(_u - _b[_j + 6]) + abs(_v - _b[_j + 7]);
                if (_d < _best) _best = _d;
            }
        }
        _worst = max(_worst, _best);
        if (_best > _near) _lost++;
    }
    return [_worst, _lost];
}

function gl_blockbench_checks(_c)
{
    var _before = _c.passed + _c.failed, _dir = "blockbench/", _text = buffer_load(_dir + "expected.json");
    if (!_c.ok("Blockbench: expected.json", buffer_exists(_text))) return;
    var _want = json_parse(buffer_read(_text, buffer_text)), _plain = { turn: false, values: { "variable.lift": 2.5 } };
    buffer_delete(_text);
    var _files = [["kinds", "kinds.bbmodel", _plain], ["kinds", "kinds_4.bbmodel", _plain], ["block", "block.bbmodel", _plain], ["bones", "bones.bbmodel", _plain], ["kinds", "kinds.bbmodel", { turn: false, skin: true, values: { "variable.lift": 2.5 } }]];
    for (var _f = 0; _f < array_length(_files); _f++)
    {
        var _one = _files[_f], _w = _want[$ _one[0]], _say = _one[1] + (_f == 4 ? " as one skin" : ""), _start = get_timer(), _m = gltf_blockbench_load(_dir + _one[1], GltfAxes.Gltf, _one[2]);
        if (!_c.ok(_say + " loads", _m > 0, gltf_blockbench_last_error())) continue;
        gl_log($"{_say}: {string_format((get_timer() - _start) / 1000, 1, 1)} ms, {gltf_vertex_count(_m)} corners, warnings {json_stringify(gltf_blockbench_info().warnings)}");
        var _pose = gltf_pose_create(_m);
        for (var _i = 0; _i < array_length(_w.poses); _i++)
        {
            var _p = _w.poses[_i], _name = $"{_say}: {_p.animation == "" ? "at rest" : _p.animation} {_p.time}", _a = _p.animation == "" ? -1 : gltf_animation_find(_m, _p.animation);
            gltf_pose_reset(_pose);
            if (_p.animation != "" && !_c.ok(_name + ": the animation is there", _a >= 0)) continue;
            if (_a >= 0) gltf_pose_apply(_pose, _a, _p.time, 1, false);
            var _got = gl_bb_points(_m, _pose), _tol = 0.004, _one_way = gl_bb_apart(_got[0], _p.points, _tol), _back = gl_bb_apart(_p.points, _got[0], _tol);
            _c.ok(_name, _one_way[1] == 0 && _back[1] == 0, $"{_one_way[1]} of {array_length(_got[0]) div 8} corners aren't expected, {_back[1]} of {array_length(_p.points) div 8} are missing, farthest {string_format(max(_one_way[0], _back[0]), 1, 5)}");
            if (_i == 0) _c.near(_say + ": area", _got[1], _w.area, 0.001 * _w.area + 0.0005);
        }
        var _wrong = gl_backward_faces(_m);
        _c.ok(_say + ": faces point outward", _wrong[0] == (_one[0] == "kinds" ? 2 : 0), // the smooth pyramid's floor has the mean normals of its corners: they look up
             $"{_wrong[0]} of {_wrong[1]}");
        if (_f < 2)
        {
            var _info = gltf_blockbench_info();
            _c.eq(_say + ": version", _info.version, _f == 0 ? "5.0" : "4.10");
            _c.eq(_say + ": animations", gltf_animation_count(_m), 5);
            _c.eq(_say + ": chance is refused", array_length(_info.left_out) == 1 ? _info.left_out[0].name : "", "chance");
            _c.near(_say + ": length", gltf_animation_duration(_m, gltf_animation_find(_m, "steps")), 1.5, 0.001);
            _c.eq(_say + ": repeats", _info.animations[3].repeats, "hold");
            _c.eq(_say + ": marker", _info.animations[0].markers[0].name, "here");
            _c.eq(_say + ": events in order", _info.animations[0].events[0].effect + " " + _info.animations[0].events[1].effect, "dust step");
            _c.eq(_say + ": frames", _info.pictures[1].frames, 2);
            _c.eq(_say + ": images", gltf_image_count(_m), 2);
            _c.eq(_say + ": locator", _info.locators[0].name, "tip");
            gltf_pose_reset(_pose);
            var _at = gltf_pose_node_matrix(_pose, _info.locators[0].node);
            _c.near3(_say + ": locator's place", [_at[12], _at[13], _at[14]], _w.tip, 0.0005);
            _c.eq(_say + ": groups by name", gltf_node_find(_m, "hand") >= 0 && gltf_node_find(_m, "tail") >= 0, true);
            var _spr = gltf_image_sprite(_m, 1);
            if (_c.ok(_say + ": picture", _spr >= 0) && !gltf_is_browser()) _c.eq(_say + ": picture's size", sprite_get_height(_spr), 64);
            if (_spr >= 0) sprite_delete(_spr);
            var _mats = gltf_model_info(_m).materials, _glow = false, _plain_one = false;
            for (var _i = 0; _i < array_length(_mats); _i++) { if (_mats[_i].name == "fire.png") _glow = _mats[_i].emissive[0] > 0.99 && _mats[_i].double_sided; if (_mats[_i].name == "colour") _plain_one = !is_struct(_mats[_i].base_color_texture) || _mats[_i].base_color_texture.image < 0; }
            _c.ok(_say + ": a glowing picture", _glow);
            _c.ok(_say + ": a side without a picture", _plain_one);
        }
        gltf_destroy(_m);
    }

    // the ordinary way: z up, the front turned to where .glb files have it. The front in Blockbench is north, -z: GltfAxes.ZUpLeftHanded has fronts at +y
    var _m = gltf_blockbench_load(_dir + "bones.bbmodel");
    if (_c.ok("Blockbench: z up", _m > 0))
    {
        var _box = array_create(6, 0);
        for (var _i = 0; _i < 6; _i++) _box[_i] = gltf_get_bounds(_m, _i);
        _c.near3("Blockbench: z up, low", [_box[0], _box[1], _box[2]], [-5 / 16, 0, 1 / 16], 0.001);
        _c.near3("Blockbench: z up, high", [_box[3], _box[4], _box[5]], [-1 / 16, 0, 25 / 16], 0.001);
        gltf_destroy(_m);
    }

    // values for variables; without them the animation says what it needs
    _m = gltf_blockbench_load(_dir + "kinds.bbmodel");
    if (_c.ok("Blockbench: without values", _m > 0))
    {
        _c.eq("Blockbench: an animation with an unknown variable is left out", gltf_animation_find(_m, "sums") < 0, true);
        _c.ok("Blockbench: and the reason has its name", string_pos("variable.lift", gltf_blockbench_info().left_out[0].reason) > 0, json_stringify(gltf_blockbench_info().left_out));
        gltf_destroy(_m);
    }

    // expressions
    var _g = new __GltfMolang({ "query.speed": 3 });
    var _sums = [["1+2*3", 7], ["(1+2)*3", 9], ["-2*-3", 6], ["10-4-3", 3], ["8/4/2", 1], ["2>1&&1>2", 0], ["2>1||1>2", 1], ["1?2:3", 2], ["0?2:0?3:4", 4], ["math.abs(-4)", 4], ["math.floor(-1.5)", -2], ["math.trunc(-1.5)", -1], ["math.round(2.5)", 3], ["math.cos(60)", 0.5], ["math.atan2(1,1)", 45], ["math.sqrt(16)", 4], ["math.min(3,2)", 2], ["math.max(3,2)", 3], ["math.lerp(2,4,0.25)", 2.5], ["math.lerprotate(350,10,0.5)", 360], ["math.min_angle(190)", -170], ["math.pi*2", 2 * pi], ["Q.Speed * 2", 6], ["q.anim_time", 0.75], ["return 3;", 3], ["", 0], [" 12.5 ", 12.5], ["5/0", 0], ["-(q.anim_time*4)", -3], ["math.sign(-8)", -1], ["math.exp(0)+math.ln(1)", 1], ["1==1", 1], ["2!=2", 0], ["!0", 1], ["math.asin(1)", 90], ["q.nothing??5", undefined]];
    for (var _i = 0; _i < array_length(_sums); _i++)
    {
        _g.problem = "";
        var _tree = _g.compile(_sums[_i][0]), _v = _g.value(_tree, 0.75);
        if (_sums[_i][1] == undefined) _c.ok("Molang refuses " + _sums[_i][0], _g.problem != "");
        else _c.ok("Molang " + _sums[_i][0], _g.problem == "" && abs(_v - _sums[_i][1]) < 0.0001, $"{_v} {_g.problem}");
    }
    var _bad = ["math.random(1,2)", "1+", "(1", "math.sin(1,2)", "a.b.c", "v.x=3;v.x", "loop(3,{1})", "1+2 3)", ")", "math.nothing(3)"];
    for (var _i = 0; _i < array_length(_bad); _i++)
    {
        _g.problem = "";
        _g.compile(_bad[_i]);
        _c.ok("Molang refuses " + _bad[_i], _g.problem != "");
    }
    var _deep = "";
    repeat (3000) _deep += "(";
    _g.problem = "";
    _g.compile(_deep);
    _c.ok("Molang refuses 3000 brackets", _g.problem != "");

    // wrong files
    _c.eq("Blockbench: no such file", gltf_blockbench_load("blockbench/nothing.bbmodel"), GltfError.FileNotFound);
    _c.ok("Blockbench: it says so", gltf_blockbench_last_error() != "");
    _c.eq("Blockbench: a filename that is a number", gltf_blockbench_load(12), GltfError.InvalidArgument);
    _c.eq("Blockbench: another kind of file", gltf_blockbench_load("models/orient.glb"), GltfError.InvalidFile);
    var _wrong = ["", "{", "[]", "{}", "{\"meta\":3}", "{\"meta\":{}}", "<lz>abc", "{\"meta\":{\"format_version\":\"5.0\"},\"elements\":[{\"type\":\"mesh\",\"vertices\":{\"a\":[1]},\"faces\":{\"f\":{\"vertices\":[\"a\",\"b\",\"c\"]}}}],\"outliner\":[[],3,\"x\",{\"children\":[{}]}],\"animations\":[{\"animators\":{\"x\":{\"keyframes\":[1,2]}}}],\"textures\":[{\"source\":\"data:image/png;base64,AAAA\"}]}"], _odd = "";
    for (var _i = 0; _i < array_length(_wrong); _i++)
    {
        var _b = buffer_create(string_byte_length(_wrong[_i]) + 1, buffer_fixed, 1);
        buffer_write(_b, buffer_string, _wrong[_i]);
        var _r = gltf_blockbench_load_buffer(_b);
        buffer_delete(_b);
        if (_r > 0) gltf_destroy(_r);
        if (_i != 5 && _i != 7 && _r > 0) _odd += $"{_i} loaded; ";
        if (_r <= 0 && gltf_blockbench_last_error() == "") _odd += $"{_i} says nothing; ";
    }
    _c.eq("Blockbench: wrong texts", _odd, "");
    // one wrong byte at a time: it may load or not, but nothing breaks
    var _good = buffer_load(_dir + "kinds.bbmodel"), _long = buffer_get_size(_good), _loaded = 0, _refused = 0;
    for (var _i = 0; _i < 150; _i++)
    {
        var _where = (_i * 7919 + 13) mod _long, _old = buffer_peek(_good, _where, buffer_u8);
        buffer_poke(_good, _where, buffer_u8, 32 + (_i * 31) mod 90);
        var _r = gltf_blockbench_load_buffer(_good);
        if (_r > 0) { _loaded++; gltf_destroy(_r); } else _refused++;
        buffer_poke(_good, _where, buffer_u8, _old);
    }
    buffer_delete(_good);
    _c.ok("Blockbench: 150 damaged files", _loaded + _refused == 150);
    gl_log($"Blockbench, damaged files: {_loaded} loaded, {_refused} refused");
    gl_log($"Blockbench: {_c.passed + _c.failed - _before} checks");
}
