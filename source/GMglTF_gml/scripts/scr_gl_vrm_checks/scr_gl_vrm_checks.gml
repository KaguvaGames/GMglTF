// GMglTF demo: the self-test of GMglTF_VRM. vesper.vrm (1.0), vesper_0.vrm (0.x, the same character) and dance.vrma come from tools/make_vrm.py;
// expected.json has places worked out there, without GMglTF.

/// Where a bone is in the room, for a character drawn at the origin
function gl_vrm_at(_v, _name)
{
    var _m = matrix_multiply(gltf_pose_node_matrix(_v.pose, _v.bone(_name)), _v.matrix(matrix_build_identity()));
    return [_m[12], _m[13], _m[14]];
}
function gl_vrm_far(_a, _b) { return point_distance_3d(_a[0], _a[1], _a[2], _b[0], _b[1], _b[2]); }
/// Where a node that isn't one of the named bones is
function gl_vrm_node_at(_v, _name)
{
    for (var _i = 0; _i < array_length(_v.info.nodes); _i++) if (_v.info.nodes[_i].name == _name || _v.info.nodes[_i].name == "J_" + _name)
    {
        var _m = matrix_multiply(gltf_pose_node_matrix(_v.pose, _i), _v.matrix(matrix_build_identity()));
        return [_m[12], _m[13], _m[14]];
    }
    return [1000, 0, 0];
}
/// How far the corners of a mesh are, in the middle, from where they are without expressions
function gl_vrm_moved(_v, _mesh)
{
    var _node = -1, _sum = 0;
    for (var _i = 0; _i < array_length(_v.info.nodes); _i++) if (_v.info.nodes[_i].name == _mesh) _node = _i;
    if (_node < 0) return -1;
    var _m = _v.info.nodes[_node].mesh, _n = gltf_primitive_vertex_count(_v.model, _m, 0), _a = buffer_create(_n * 56, buffer_fixed, 1), _b = buffer_create(_n * 56, buffer_fixed, 1);
    gltf_primitive_write(_v.model, _m, 0, GltfVertex.Skinned, _a);
    gltf_primitive_write(_v.model, _m, 0, GltfVertex.Skinned, _b, 0, _v.pose, _node);
    for (var _i = 0; _i < _n; _i++)
    {
        var _o = _i * 56;
        _sum += point_distance_3d(buffer_peek(_a, _o, buffer_f32), buffer_peek(_a, _o + 4, buffer_f32), buffer_peek(_a, _o + 8, buffer_f32), buffer_peek(_b, _o, buffer_f32), buffer_peek(_b, _o + 4, buffer_f32), buffer_peek(_b, _o + 8, buffer_f32));
    }
    buffer_delete(_a);
    buffer_delete(_b);
    return _sum / _n;
}

function gl_vrm_checks(_c)
{
    var _t0 = get_timer(), _new = gltf_vrm_load("vrm/vesper.vrm"), _ms = (get_timer() - _t0) / 1000, _old = gltf_vrm_load("vrm/vesper_0.vrm"), _dance = gltf_vrm_load("vrm/dance.vrma");
    gl_log($"vrm: vesper.vrm loaded in {string_format(_ms, 1, 1)} ms");
    _c.ok("vrm: 1.0 loads: " + gltf_vrm_last_error(), _new != undefined);
    _c.ok("vrm: 0.x loads: " + gltf_vrm_last_error(), _old != undefined);
    _c.ok("vrm: a .vrma loads: " + gltf_vrm_last_error(), _dance != undefined);
    if (_new == undefined || _old == undefined || _dance == undefined) return;
    var _b = buffer_load("vrm/expected.json"), _want = json_parse(buffer_read(_b, buffer_text)), _both = [_new, _old], _one = matrix_build_identity();
    buffer_delete(_b);
    _c.ok("vrm: versions", _new.version == "1.0" && _old.version == "0.x" && _dance.version == "animation");
    // the licence in the file
    _c.ok("vrm: name", _new.meta.name == "Vesper" && _old.meta.name == "Vesper");
    _c.ok("vrm: authors", _new.meta.authors[0] == "Kaguva" && _old.meta.authors[0] == "Kaguva");
    _c.ok("vrm: commercial use", _new.meta.commercialUsage == "corporation" && _old.meta.commercialUsage == "corporation");
    _c.ok("vrm: credit", _new.meta.creditNotation == "unnecessary" && _old.meta.creditNotation == "unnecessary");
    _c.ok("vrm: may be passed on", _new.meta.allowRedistribution && _old.meta.allowRedistribution);
    _c.ok("vrm: may be changed", _new.meta.modification == "allowModificationRedistribution" && _old.meta.modification == "allowModificationRedistribution");
    _c.ok("vrm: who may play it", _new.meta.avatarPermission == "everyone" && _old.meta.avatarPermission == "everyone");
    _c.ok("vrm: what is not allowed", !_new.meta.allowExcessivelyViolentUsage && !_old.meta.allowExcessivelySexualUsage);
    for (var _k = 0; _k < 2; _k++)
    {
        var _v = _both[_k], _n = "vrm " + _v.version + ": ", _spr = _v.thumbnail();
        _c.ok(_n + "small picture", _spr >= 0 && (gltf_is_browser() || sprite_get_width(_spr) == 192)); // (a browser decodes it later)
        _c.ok(_n + $"bones: {array_length(_v.bone_names())}", array_length(_v.bone_names()) == 53);
        _c.ok(_n + "bones it hasn't got", _v.bone("jaw") == -1 && _v.bone("nothing") == -1 && _v.bone(undefined) == -1);
        _c.ok(_n + "the thumb's new names", _v.bone("leftThumbMetacarpal") >= 0 && _v.bone("leftThumbDistal") >= 0);
        var _names = struct_get_names(_want.rest);
        for (var _i = 0; _i < array_length(_names); _i++) _c.ok(_n + "at rest " + _names[_i], gl_vrm_far(gl_vrm_node_at(_v, _names[_i]), _want.rest[$ _names[_i]]) < 0.0001);
        _c.ok(_n + $"chains that swing: {array_length(_v.springs)}", array_length(_v.springs) == 18);
        _c.ok(_n + "toon materials", array_length(_v.materials) == 6 && _v.materials[4].toon && _v.materials[4].name == "hair");
        var _h = _v.materials[4], _i5 = _v.materials[2];
        _c.near(_n + "shade colour", _h.shade[2], 0.72, 0.001);
        _c.near(_n + "outline", _h.outline_width, 0.0012, 0.00001);
        _c.near(_n + "how sharp the shade is", _h.toony, 0.9, 0.051);
        _c.ok(_n + "pictures", _h.shade_picture == _h.picture && _h.picture >= 0);
        _c.ok(_n + "see-through parts", _i5.alpha == "MASK" && abs(_i5.cutoff - 0.5) < 0.001 && _v.materials[3].alpha == "BLEND");
        // expressions
        _c.ok(_n + "expressions have the names of 1.0", array_contains(_v.expression_names(), "happy") && array_contains(_v.expression_names(), "blinkLeft") && array_contains(_v.expression_names(), "aa"));
        _c.ok(_n + "expressions it hasn't got", !_v.expression_set("nothing", 1) && !_v.expression_set("happy", "a lot") && _v.expression_get("nothing") == 0);
        _v.spring_power = 0;
        _v.update(0.016, _one);
        _c.near(_n + "a face at rest", gl_vrm_moved(_v, "face"), 0, 0.0000001);
        _v.expression_set("blinkLeft", 1);
        _v.update(0.016, _one);
        var _half = gl_vrm_moved(_v, "face");
        _v.expression_set("blinkRight", 1);
        _v.update(0.016, _one);
        var _full = gl_vrm_moved(_v, "face");
        _c.ok(_n + "one eye closes", _half > 0.001);
        _c.near(_n + "and the other", _full, _half * 2, 0.0002);
        _v.expression_clear();
        _v.expression_set("blink", 1);
        _v.update(0.016, _one);
        _c.near(_n + "blink is both", gl_vrm_moved(_v, "face"), _full, 0.00001);
        _v.expression_set("blink", 0.5);
        _v.update(0.016, _one);
        _c.near(_n + "half a blink", gl_vrm_moved(_v, "face"), _full / 2, 0.00001);
        _v.expression_clear();
        _v.expression_set("happy", 1);
        _v.update(0.016, _one);
        var _joy = gl_vrm_moved(_v, "face");
        _c.near(_n + "a mood changes a colour", _v.materials[3].color[3], 1, 0.001);
        _v.expression_set("happy", 0.5);
        _v.update(0.016, _one);
        _c.near(_n + "half of it", _v.materials[3].color[3], 0.8, 0.001);
        _v.expression_set("happy", 1);
        _v.expression_set("blink", 1);
        _v.update(0.016, _one);
        if (_k == 0) _c.near(_n + "a mood holds the lids back", gl_vrm_moved(_v, "face"), _joy, 0.00001);
        _v.expression_clear();
        _v.update(0.016, _one);
        _c.near(_n + "and back to rest", gl_vrm_moved(_v, "face"), 0, 0.0000001);
        _c.near(_n + "the colour too", _v.materials[3].color[3], 0.6, 0.001);
        // eyes: 60 degrees to the side are 4.1 for the outer eye and 3.2 for the inner one
        var _eye = function(_v, _name) { var _m = matrix_multiply(gltf_pose_node_matrix(_v.pose, _v.bone(_name)), _v.matrix(matrix_build_identity())); return _v.version == "0.x" ? [-_m[4], -_m[5], -_m[6]] : [_m[4], _m[5], _m[6]]; };
        _v.look(60, 0);
        _v.update(0.016, _one);
        var _e = _eye(_v, "leftEye");
        _c.near(_n + "the left eye looks to its left", darctan2(_e[0], _e[1]), 4.1, 0.01);
        _e = _eye(_v, "rightEye");
        _c.near(_n + "the right one a little less", darctan2(_e[0], _e[1]), 3.2, 0.01);
        _v.look(-30, 22.5);
        _v.update(0.016, _one);
        _e = _eye(_v, "rightEye");
        _c.near(_n + "half way to the right", darctan2(_e[0], _e[1]), -2.05, 0.03);
        _c.near(_n + "and down", darcsin(_e[2]), -1.2, 0.03);
        _v.look_at(5, 0.04, 0.948);
        _v.update(0.016, _one);
        _e = _eye(_v, "leftEye");
        _c.near(_n + "looks at a place", darctan2(_e[0], _e[1]), 4.1, 0.05);
        _v.look_off();
        _v.update(0.016, _one);
        _e = _eye(_v, "leftEye");
        _c.near(_n + "looks ahead again", darctan2(_e[0], _e[1]), 0, 0.001);
        // turning bones by hand
        _c.ok(_n + "bone_turn", _v.bone_turn("leftUpperArm", 0, 0, 90) && !_v.bone_turn("jaw", 1));
        var _hand = gl_vrm_at(_v, "leftHand"), _arm = gl_vrm_at(_v, "leftUpperArm");
        _c.ok(_n + "the left arm goes up", _hand[2] - _arm[2] > 0.21 && abs(_hand[0] - _arm[0]) < 0.01);
        _v.bone_turn("leftUpperArm", 0, -90);
        _hand = gl_vrm_at(_v, "leftHand");
        _c.ok(_n + "the left arm to the front", _hand[1] - _arm[1] > 0.21);
        _v.bone_turn("head", 90);
        _e = _eye(_v, "head");
        _c.near(_n + "the head nods", _e[2], -1, 0.001);
        _v.reset_pose();
        // the dance: the same places as in the program that made it
        var _times = struct_get_names(_want.places);
        for (var _i = 0; _i < array_length(_times); _i++)
        {
            gltf_pose_apply(_dance.pose, 0, real(_times[_i]), 1, true);
            _c.ok(_n + "copy_pose", _v.copy_pose(_dance));
            var _places = _want.places[$ _times[_i]], _bones = struct_get_names(_places), _worst = 0;
            for (var _j = 0; _j < array_length(_bones); _j++) _worst = max(_worst, gl_vrm_far(gl_vrm_at(_v, _bones[_j]), _places[$ _bones[_j]]));
            _c.ok(_n + $"dance at {_times[_i]} s: {_worst}", _worst < 0.004);
        }
        _times = struct_get_names(_want.moods);
        for (var _i = 0; _i < array_length(_times); _i++)
        {
            gltf_pose_apply(_dance.pose, 0, real(_times[_i]), 1, true);
            _v.copy_pose(_dance);
            _c.near(_n + $"the dance's moods at {_times[_i]} s", _v.expression_get("happy"), _want.moods[$ _times[_i]].happy, 0.01);
        }
        _v.expression_clear();
        _v.reset_pose();
        _c.ok(_n + "no pose to copy", !_v.copy_pose(undefined) && !_v.copy_pose({}));
        // hair and clothes
        _v.spring_power = 1;
        _v.springs_reset();
        repeat (120) _v.update(1 / 60, _one);
        var _tip = gl_vrm_node_at(_v, "tail_l_5"), _up = gl_vrm_node_at(_v, "tail_l_4"), _long = gl_vrm_far(_tip, _up);
        _c.ok(_n + $"hair hangs down: {_tip}", _tip[2] < 0.75 && _tip[2] > 0.3);
        _v.wind_x = 1.5;
        repeat (90) _v.update(1 / 60, _one);
        var _blown = gl_vrm_node_at(_v, "tail_l_5");
        _c.ok(_n + $"wind blows it to the side: {_blown[0]} {_tip[0]}", _blown[0] > _tip[0] + 0.05);
        _c.near(_n + "hair doesn't get longer", gl_vrm_far(_blown, gl_vrm_node_at(_v, "tail_l_4")), _long, 0.0001);
        _v.wind_x = -8;
        repeat (120) _v.update(1 / 60, _one);
        // against the head and the body, but never inside
        var _head = gl_vrm_at(_v, "head"), _in = 0;
        for (var _i = 1; _i < 6; _i++) if (gl_vrm_far(gl_vrm_node_at(_v, $"tail_l_{_i}"), [_head[0], _head[1] - 0.004, _head[2] + 0.115]) < 0.092 + 0.022 - 0.004) _in++;
        _c.ok(_n + "hair stays outside the head", _in == 0);
        _v.wind_x = 0;
        // frames of another length: nearly the same
        _v.springs_reset();
        var _turned = matrix_build(0, 0, 0, 0, 0, 70, 1, 1, 1);
        _v.update(1 / 60, _one);
        repeat (18) _v.update(1 / 60, _turned);
        var _fast = gl_vrm_node_at(_v, "tail_l_5");
        _v.springs_reset();
        _v.update(1 / 30, _one);
        repeat (9) _v.update(1 / 30, _turned);
        _c.ok(_n + $"30 or 60 frames a second: {gl_vrm_far(_fast, gl_vrm_node_at(_v, "tail_l_5"))}", gl_vrm_far(_fast, gl_vrm_node_at(_v, "tail_l_5")) < 0.06);
        _v.update(5, _turned);
        _v.update(0, _turned);
        var _p = gl_vrm_node_at(_v, "tail_l_5");
        _c.ok(_n + "a very long frame does no harm", !is_nan(_p[0]) && abs(_p[0]) < 2);
    }
    // a bone that takes half of another's roll
    _new.reset_pose();
    _new.bone_turn("leftLowerArm", 60);
    _new.spring_power = 0;
    _new.update(0.016, _one);
    var _twist = -1;
    for (var _i = 0; _i < array_length(_new.info.nodes); _i++) if (_new.info.nodes[_i].name == "twist") _twist = _i;
    var _tm = gltf_pose_node_matrix(_new.pose, _twist);
    _c.near("vrm: a bone takes half of a roll", abs(darctan2(_tm[6], _tm[5])), 30, 0.05);
    // files that are not what they should be
    _c.ok("vrm: no such file", gltf_vrm_load("vrm/nothing.vrm") == undefined && gltf_vrm_last_error() != "");
    _c.ok("vrm: a .glb that is no VRM", gltf_vrm_load("models/fox.glb") == undefined && string_pos("without a VRM", gltf_vrm_last_error()) > 0);
    _c.ok("vrm: bad arguments", gltf_vrm_load(12) == undefined && gltf_vrm_load_buffer(-1) == undefined);
    var _all = buffer_load("vrm/dance.vrma"), _size = buffer_get_size(_all), _bad = 0, _seed = 77;
    for (var _i = 0; _i < 60; _i++)
    {
        var _copy = buffer_create(_size, buffer_fixed, 1);
        buffer_copy(_all, 0, _size, _copy, 0);
        buffer_set_used_size(_copy, _size);
        repeat (4)
        {
            _seed = (_seed * 16807) mod 2147483647;
            buffer_poke(_copy, 20 + _seed mod 9000, buffer_u8, (_seed div 7) mod 256);
        }
        var _x = gltf_vrm_load_buffer(_copy, GltfAxes.ZUpLeftHanded, 0, _i mod 6 == 0 ? _size div 2 : -1);
        if (_x == undefined) _bad++; else _x.destroy();
        buffer_delete(_copy);
    }
    buffer_delete(_all);
    var _words = buffer_create(64, buffer_fixed, 1), _long = buffer_write(_words, buffer_text, "abcd\u00e9\u6625x\u1f338yz");
    _long = buffer_tell(_words);
    _c.ok("text: letters of all kinds", __gltf_is_text(_words, 0, _long) && __gltf_is_text(_words, 0, 4) && !__gltf_is_text(_words, 0, 5));
    buffer_poke(_words, 5, buffer_u8, 0x41);
    _c.ok("text: a broken letter", !__gltf_is_text(_words, 0, _long));
    buffer_delete(_words);
    _c.ok($"vrm: damaged files: {_bad} of 60 refused, no crash", _bad > 10);
    // what one character costs in a frame (a number for the README, no check)
    if (_new != undefined && _dance != undefined)
    {
        _new.spring_power = 1; // (a test above switched the hair off)
        var _place = matrix_build_identity(), _pose_time = 0, _update_time = 0;
        for (var _i = 0; _i < 240; _i++)
        {
            var _s0 = get_timer();
            gltf_pose_apply(_dance.pose, 0, _i / 60, 1, true);
            _new.copy_pose(_dance);
            var _s1 = get_timer();
            _new.update(1 / 60, _place);
            _pose_time += _s1 - _s0;
            _update_time += get_timer() - _s1;
        }
        var _s2 = get_timer();
        repeat (1000) gltf_pose_set_rotation(_new.pose, 0, 0, 0, 0, 1);
        gl_log($"vrm: a call into the extension takes {string_format((get_timer() - _s2) / 1000, 1, 1)} millionths of a second");
        gl_log($"vrm: one frame of Vesper: dance {string_format(_pose_time / 240000, 1, 2)} ms, eyes, face, hair and clothes {string_format(_update_time / 240000, 1, 2)} ms");
    }
    _new.destroy();
    _new.update(0.016, _one);
    _new.draw(_one);
    _new.destroy();
    _old.destroy();
    _dance.destroy();
    _c.ok("vrm: destroy, twice", _new.model == -1);
}
