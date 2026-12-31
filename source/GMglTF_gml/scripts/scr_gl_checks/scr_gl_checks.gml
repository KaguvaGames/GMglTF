// GMglTF demo: the self-test (rm_gl_tests). Every check logs "PASS name" or "FAIL name: detail"; the expected numbers
// come from the files in datafiles/models (and match the native core test, tests/core_test.cpp).

function GlChecks() constructor
{
    passed = 0;
    failed = 0;
    lines = [];

    static ok = function(_name, _cond, _detail = "")
    {
        if (_cond) { passed++; gl_log("PASS " + _name); }
        else { failed++; gl_log("FAIL " + _name + (_detail != "" ? ": " + _detail : "")); }
        array_push(lines, { text: (_cond ? "PASS " : "FAIL ") + _name + (_cond || _detail == "" ? "" : ": " + _detail), good: _cond });
        return _cond;
    }

    static eq = function(_name, _got, _want)
    {
        return ok(_name, _got == _want, "got " + string(_got) + ", want " + string(_want));
    }

    static near = function(_name, _got, _want, _tol)
    {
        return ok(_name, is_numeric(_got) && abs(_got - _want) <= _tol, "got " + string_format(_got, 1, 5) + ", want " + string_format(_want, 1, 5));
    }

    static near3 = function(_name, _got, _want, _tol)
    {
        var _good = is_array(_got) && array_length(_got) >= 3;
        if (_good) for (var _i = 0; _i < 3; _i++) if (abs(_got[_i] - _want[_i]) > _tol) _good = false;
        var _s = is_array(_got) ? "(" + string_format(_got[0], 1, 4) + ", " + string_format(_got[1], 1, 4) + ", " + string_format(_got[2], 1, 4) + ")" : string(_got);
        return ok(_name, _good, "got " + _s);
    }
}

/// Sum of the f32 values of a skin's Mat4 joint matrices in a pose
function gl_skin_sum(_pose, _skin)
{
    var _model = gltf_pose_model(_pose);
    var _n = gltf_skin_joint_count(_model, _skin);
    var _buf = buffer_create(_n * 64, buffer_fixed, 4);
    var _w = gltf_pose_write_skin(_pose, _skin, GltfMatrixLayout.Mat4, _buf, 0);
    var _sum = 0;
    if (_w == _n * 64)
    {
        buffer_seek(_buf, buffer_seek_start, 0);
        repeat (_n * 16) _sum += buffer_read(_buf, buffer_f32);
    }
    else _sum = _w;
    buffer_delete(_buf);
    return _sum;
}

/// The skin's Mat4 matrices as an array of floats (or undefined)
function gl_skin_floats(_pose, _skin)
{
    var _model = gltf_pose_model(_pose);
    var _n = gltf_skin_joint_count(_model, _skin);
    var _buf = buffer_create(_n * 64, buffer_fixed, 4);
    var _w = gltf_pose_write_skin(_pose, _skin, GltfMatrixLayout.Mat4, _buf, 0);
    var _out = undefined;
    if (_w == _n * 64)
    {
        _out = array_create(_n * 16, 0);
        buffer_seek(_buf, buffer_seek_start, 0);
        for (var _i = 0; _i < _n * 16; _i++) _out[_i] = buffer_read(_buf, buffer_f32);
    }
    buffer_delete(_buf);
    return _out;
}

function gl_max_diff(_a, _b)
{
    if (!is_array(_a) || !is_array(_b) || array_length(_a) != array_length(_b)) return infinity;
    var _d = 0;
    for (var _i = 0; _i < array_length(_a); _i++) _d = max(_d, abs(_a[_i] - _b[_i]));
    return _d;
}

/// Runs every check that needs no waiting. Returns the GlChecks (the async check is finished by obj_gl_tests).
function gl_run_checks()
{
    var _c = new GlChecks();
    gl_log("GMglTF autotest " + gltf_get_version() + " on os_type " + string(os_type));
    _c.ok("version", string_pos("GMglTF", gltf_get_version()) == 1, gltf_get_version());
    _c.ok("shader sh_gl_static compiled", shader_is_compiled(sh_gl_static));
    _c.ok("shader sh_gl_skinned compiled", shader_is_compiled(sh_gl_skinned));
    _c.eq("vertex stride basic", gltf_vertex_stride(GltfVertex.Basic), 36);
    _c.eq("vertex stride skinned", gltf_vertex_stride(GltfVertex.Skinned), 56);
    _c.eq("vertex stride all", gltf_vertex_stride(GltfVertex.All), 80);

    // ---- Fox (GLB): counts, names, durations, bounds
    var _fox = gltf_load_included("models/fox.glb", GltfAxes.Gltf, GltfLoad.GenerateTangents);
    if (_c.ok("fox.glb loads", _fox > 0, string(_fox) + " " + gltf_last_error()))
    {
        _c.eq("fox format", gltf_get_format(_fox), "glb");
        _c.eq("fox meshes", gltf_mesh_count(_fox), 1);
        _c.eq("fox nodes", gltf_node_count(_fox), 26);
        _c.eq("fox materials", gltf_material_count(_fox), 1);
        _c.eq("fox textures", gltf_texture_count(_fox), 1);
        _c.eq("fox images", gltf_image_count(_fox), 1);
        _c.eq("fox skins", gltf_skin_count(_fox), 1);
        _c.eq("fox animations", gltf_animation_count(_fox), 3);
        _c.eq("fox vertices", gltf_vertex_count(_fox), 1728);
        _c.eq("fox anim 0 name", gltf_animation_name(_fox, 0), "Survey");
        _c.eq("fox find Run", gltf_animation_find(_fox, "Run"), 2);
        _c.near("fox Survey duration", gltf_animation_duration(_fox, 0), 3.4167, 0.001);
        _c.near("fox Walk duration", gltf_animation_duration(_fox, 1), 0.7083, 0.001);
        _c.near("fox Run duration", gltf_animation_duration(_fox, 2), 1.1583, 0.001);
        _c.near3("fox bounds min", [gltf_get_bounds(_fox, 0), gltf_get_bounds(_fox, 1), gltf_get_bounds(_fox, 2)], [-12.5927, -0.1217, -88.0950], 0.01);
        _c.near3("fox bounds max", [gltf_get_bounds(_fox, 3), gltf_get_bounds(_fox, 4), gltf_get_bounds(_fox, 5)], [12.5927, 78.9072, 66.6249], 0.01);
        _c.eq("fox image mime", gltf_image_mime(_fox, 0), "image/png");
        _c.eq("fox image size", gltf_image_size(_fox, 0), 26764);
        _c.ok("fox node find", gltf_node_find(_fox, "root") >= 0 || gltf_node_find(_fox, "b_Root_00") >= 0, "no root node");
        // info JSON
        var _info = gltf_model_info(_fox);
        if (_c.ok("fox info json parses", is_struct(_info)))
        {
            _c.eq("fox info nodes", array_length(_info.nodes), 26);
            _c.eq("fox info animations", array_length(_info.animations), 3);
            _c.eq("fox info skin joints", array_length(_info.skins[0].joints), gltf_skin_joint_count(_fox, 0));
            var _bt = _info.materials[0].base_color_texture;
            _c.ok("fox info base texture", is_struct(_bt) && _bt.image == 0, string(_bt));
            _c.ok("fox info primitive has skin", _info.meshes[0].primitives[0].has_skin);
            _c.near3("fox info bounds", _info.bounds.bmax, [12.5927, 78.9072, 66.6249], 0.01);
        }
        // vertices: write each layout and check the data
        var _n = gltf_primitive_vertex_count(_fox, 0, 0);
        var _buf = buffer_create(_n * 80, buffer_fixed, 1);
        _c.eq("fox write basic", gltf_primitive_write(_fox, 0, 0, GltfVertex.Basic, _buf), _n * 36);
        _c.eq("fox write all", gltf_primitive_write(_fox, 0, 0, GltfVertex.All, _buf), _n * 80);
        var _bad = 0, _wbad = 0;
        var _jn = gltf_skin_joint_count(_fox, 0);
        for (var _v = 0; _v < _n; _v++)
        {
            var _o = _v * 80;
            var _px = buffer_peek(_buf, _o, buffer_f32), _py = buffer_peek(_buf, _o + 4, buffer_f32);
            if (_px < -12.6 || _px > 12.6 || _py < -0.2 || _py > 79) _bad++;
            var _ws = buffer_peek(_buf, _o + 64, buffer_f32) + buffer_peek(_buf, _o + 68, buffer_f32) + buffer_peek(_buf, _o + 72, buffer_f32) + buffer_peek(_buf, _o + 76, buffer_f32);
            if (abs(_ws - 1) > 0.001) _wbad++;
            for (var _k = 0; _k < 4; _k++) if (buffer_peek(_buf, _o + 60 + _k, buffer_u8) >= _jn) _wbad++;
        }
        _c.eq("fox positions inside bounds", _bad, 0);
        _c.eq("fox weights sum to 1, joints in range", _wbad, 0);
        var _small = buffer_create(16, buffer_fixed, 1);
        _c.eq("write into a small buffer fails", gltf_primitive_write(_fox, 0, 0, GltfVertex.Basic, _small), GltfError.BufferTooSmall);
        buffer_delete(_small);
        buffer_delete(_buf);
        // image bytes
        var _ib = buffer_create(gltf_image_size(_fox, 0), buffer_fixed, 1);
        _c.eq("fox image write", gltf_image_write(_fox, 0, _ib), 26764);
        _c.ok("fox image is a png", buffer_peek(_ib, 0, buffer_u8) == 0x89 && buffer_peek(_ib, 1, buffer_u8) == ord("P"));
        buffer_delete(_ib);
        var _spr = gltf_image_sprite(_fox, 0);
        // (a browser decodes the picture later: its size is not known yet)
        _c.ok("fox image sprite", _spr >= 0 && sprite_exists(_spr) && (gltf_is_browser() || sprite_get_width(_spr) > 0), string(_spr));
        if (_spr >= 0 && sprite_exists(_spr)) sprite_delete(_spr);

        // ---- poses: the same sums as the native core test
        var _pose = gltf_pose_create(_fox);
        if (_c.ok("fox pose create", _pose > 0, string(_pose)))
        {
            gltf_pose_reset(_pose); gltf_pose_apply(_pose, 0, 0, 1, false);
            _c.near("pose Survey t=0 sum", gl_skin_sum(_pose, 0), 189.2795, 0.01);
            gltf_pose_reset(_pose); gltf_pose_apply(_pose, 2, gltf_animation_duration(_fox, 2) / 2, 1, false);
            _c.near("pose Run t=mid sum", gl_skin_sum(_pose, 0), -694.8718, 0.01);
            gltf_pose_reset(_pose); gltf_pose_apply(_pose, 1, gltf_animation_duration(_fox, 1) / 2, 1, false);
            _c.near("pose Walk t=mid sum", gl_skin_sum(_pose, 0), 11.8363, 0.01);
            // looping wraps time
            var _d = gltf_animation_duration(_fox, 1);
            gltf_pose_reset(_pose); gltf_pose_apply(_pose, 1, 0.2, 1, true);
            var _a = gl_skin_floats(_pose, 0);
            gltf_pose_reset(_pose); gltf_pose_apply(_pose, 1, 0.2 + _d * 3, 1, true);
            _c.ok("pose loop wraps", gl_max_diff(_a, gl_skin_floats(_pose, 0)) < 0.001);
            // blend 0 = clip a, blend 1 = clip b
            gltf_pose_reset(_pose); gltf_pose_apply(_pose, 2, 0.3, 1, true);
            var _run = gl_skin_floats(_pose, 0);
            gltf_pose_blend(_pose, 1, 0.2, 2, 0.3, 0, true);
            _c.ok("pose blend 0 = first clip", gl_max_diff(_a, gl_skin_floats(_pose, 0)) < 0.001);
            gltf_pose_blend(_pose, 1, 0.2, 2, 0.3, 1, true);
            _c.ok("pose blend 1 = second clip", gl_max_diff(_run, gl_skin_floats(_pose, 0)) < 0.001);
            gltf_pose_blend(_pose, 1, 0.2, 2, 0.3, 0.5, true);
            var _mid = gl_skin_floats(_pose, 0);
            _c.ok("pose blend 0.5 is between", gl_max_diff(_mid, _a) > 0.001 && gl_max_diff(_mid, _run) > 0.001);
            // Mat3x4 holds the same numbers as the first 3 rows of Mat4
            var _jc = gltf_skin_joint_count(_fox, 0);
            var _b34 = buffer_create(_jc * 48, buffer_fixed, 4);
            _c.eq("pose write Mat3x4", gltf_pose_write_skin(_pose, 0, GltfMatrixLayout.Mat3x4, _b34, 0), _jc * 48);
            var _rowbad = 0;
            for (var _j = 0; _j < _jc; _j++)
                for (var _r = 0; _r < 3; _r++)
                    for (var _col = 0; _col < 4; _col++)
                        if (abs(buffer_peek(_b34, (_j * 12 + _r * 4 + _col) * 4, buffer_f32) - _mid[_j * 16 + _col * 4 + _r]) > 0.0001) _rowbad++;
            _c.eq("pose Mat3x4 rows match Mat4", _rowbad, 0);
            buffer_delete(_b34);
            // node matrices move with the animation
            var _head = gltf_skin_joint(_fox, 0, _jc - 1);
            gltf_pose_reset(_pose);
            var _rest = gltf_pose_node_matrix(_pose, _head);
            gltf_pose_apply(_pose, 2, 0.3, 1, true);
            _c.ok("pose node world moves", gl_max_diff(_rest, gltf_pose_node_matrix(_pose, _head)) > 0.01);
            var _nb = buffer_create(gltf_node_count(_fox) * 64, buffer_fixed, 4);
            _c.eq("pose write nodes", gltf_pose_write_nodes(_pose, _nb, 0), gltf_node_count(_fox) * 64);
            buffer_delete(_nb);
            // many rotations in one call are the same as one by one
            var _many = buffer_create(4 + 20 * _jc, buffer_fixed, 1), _two = gltf_pose_create(_fox), _off = 0;
            buffer_seek(_many, buffer_seek_start, 4);
            for (var _j = 0; _j < _jc; _j++)
            {
                var _jn = gltf_skin_joint(_fox, 0, _j), _q = [0.1 * _j, 0.3, -0.05 * _j, 1.5];
                gltf_pose_set_rotation(_two, _jn, _q[0], _q[1], _q[2], _q[3]);
                buffer_write(_many, buffer_s32, _jn);
                for (var _i = 0; _i < 4; _i++) buffer_write(_many, buffer_f32, _q[_i]);
            }
            gltf_pose_reset(_pose);
            _c.eq("pose set rotations", gltf_pose_set_rotations(_pose, _many, _jc, 4), GltfError.Ok);
            for (var _j = 0; _j < _jc; _j++) _off = max(_off, gl_max_diff(gltf_pose_node_matrix(_pose, gltf_skin_joint(_fox, 0, _j)), gltf_pose_node_matrix(_two, gltf_skin_joint(_fox, 0, _j))));
            _c.ok("pose set rotations: the same as one by one", _off < 0.001);
            _c.ok("pose node matrix: the same as its 16 elements", abs(gltf_pose_node_matrix(_pose, _head)[12] - gltf_pose_node_world(_pose, _head, 12)) < 0.0001);
            _c.eq("pose set rotations: too few bytes", gltf_pose_set_rotations(_pose, _many, _jc + 1, 4), GltfError.BufferTooSmall);
            buffer_poke(_many, 4 + 20 * (_jc - 1), buffer_s32, 100000);
            buffer_poke(_many, 8, buffer_f32, 0.9);
            _c.eq("pose set rotations: a node that isn't there", gltf_pose_set_rotations(_pose, _many, _jc, 4), GltfError.OutOfRange);
            _c.ok("pose set rotations: then nothing changed", gl_max_diff(gltf_pose_node_matrix(_pose, _head), gltf_pose_node_matrix(_two, _head)) < 0.001);
            _c.eq("pose set rotations: a pose that isn't there", gltf_pose_set_rotations(987654, _many, 1, 4), GltfError.InvalidHandle);
            _c.eq("pose set rotations: none", gltf_pose_set_rotations(_pose, _many, 0), GltfError.Ok);
            buffer_delete(_many);
            gltf_pose_destroy(_two);
            _c.eq("pose model", gltf_pose_model(_pose), _fox);
        }

        // ---- axes: the same file in each convention
        var _axes_want = [
            [GltfAxes.ZUpLeftHanded, [-12.5927, -88.0950, -0.1217], [12.5927, 66.6249, 78.9072]],
            [GltfAxes.YUpLeftHanded, [-12.5927, -0.1217, -66.6249], [12.5927, 78.9072, 88.0950]],
            [GltfAxes.ZUpRightHanded, [-12.5927, -66.6249, -0.1217], [12.5927, 88.0950, 78.9072]],
        ];
        for (var _i = 0; _i < array_length(_axes_want); _i++)
        {
            var _w = _axes_want[_i];
            var _m = gltf_load_included("models/fox.glb", _w[0], GltfLoad.Default);
            if (!_c.ok("fox axes " + string(_w[0]) + " loads", _m > 0)) continue;
            _c.near3("fox axes " + string(_w[0]) + " min", [gltf_get_bounds(_m, 0), gltf_get_bounds(_m, 1), gltf_get_bounds(_m, 2)], _w[1], 0.01);
            _c.near3("fox axes " + string(_w[0]) + " max", [gltf_get_bounds(_m, 3), gltf_get_bounds(_m, 4), gltf_get_bounds(_m, 5)], _w[2], 0.01);
            // the converted pose ends up at the converted place: the skin sum is not the same, but the skinned rest bounds are
            gltf_destroy(_m);
        }

        // ---- the same model from memory: gltf_load_buffer
        var _glb = buffer_load("models/fox.glb");
        if (_c.ok("buffer_load fox.glb", buffer_exists(_glb)))
        {
            var _mm = gltf_load_buffer(_glb, "fox.glb", GltfAxes.Gltf, GltfLoad.Default);
            _c.ok("load from buffer", _mm > 0 && gltf_vertex_count(_mm) == 1728, string(_mm));
            if (_mm > 0) gltf_destroy(_mm);
            buffer_delete(_glb);
        }
    }

    // ---- orient.glb: a quad facing glTF's front (+Z), 1 m tall along +Y
    var _or = gltf_load_included("models/orient.glb", GltfAxes.ZUpLeftHanded, GltfLoad.Default);
    if (_c.ok("orient.glb loads", _or > 0))
    {
        _c.eq("orient vertices", gltf_vertex_count(_or), 6);
        _c.near3("orient z-up bounds min", [gltf_get_bounds(_or, 0), gltf_get_bounds(_or, 1), gltf_get_bounds(_or, 2)], [-0.5, 0, 0], 0.0001);
        _c.near3("orient z-up bounds max", [gltf_get_bounds(_or, 3), gltf_get_bounds(_or, 4), gltf_get_bounds(_or, 5)], [0.5, 0, 1], 0.0001);
        // the normal (glTF +Z, the front) becomes +Y
        var _ob = buffer_create(6 * 36, buffer_fixed, 1);
        gltf_primitive_write(_or, 0, 0, GltfVertex.Basic, _ob);
        _c.near3("orient z-up normal", [buffer_peek(_ob, 12, buffer_f32), buffer_peek(_ob, 16, buffer_f32), buffer_peek(_ob, 20, buffer_f32)], [0, 1, 0], 0.0001);
        buffer_delete(_ob);
        gltf_destroy(_or);
    }

    // ---- the faces point the way their normals do, in every axes (a back face is culled: the model looks inside-out)
    var _wn = ["models/orient.glb", "models/box_animated.glb", "models/lantern.glb", "models/obj/crate.obj", "models/fbx/cube_anim.fbx"];
    for (var _w = 0; _w < array_length(_wn); _w++)
    {
        var _wr = "";
        for (var _wa = 0; _wa < 4; _wa++)
        {
            var _wm = gltf_load_included(_wn[_w], _wa, GltfLoad.Default);
            if (_wm <= 0) { _wr += "load " + string(_wm) + "; "; continue; }
            var _wb = gl_backward_faces(_wm);
            if (_wb[0] > _wb[1] * 0.01) _wr += "axes " + string(_wa) + ": " + string(_wb[0]) + " of " + string(_wb[1]) + " backwards; ";
            gltf_destroy(_wm);
        }
        _c.ok("faces point outward: " + _wn[_w], _wr == "", _wr);
    }

    // ---- the demo's GltfDrawable (what the pages draw)
    var _dm = gltf_load_included("models/obj/crate.obj", GL_AXES, GltfLoad.Default);
    if (_c.ok("drawable model loads", _dm > 0))
    {
        var _dr = new GltfDrawable(_dm);
        if (_c.ok("drawable has items", array_length(_dr.items) > 0))
        {
            var _it = _dr.items[0];
            _c.eq("drawable vertex buffer vertices", vertex_get_number(_it.vb), 36);
            _dr.animate(-1, 0);
            var _nm = gltf_pose_node_matrix(_dr.pose, _it.node);
            gl_log("drawable node " + string(_it.node) + " matrix " + string(_nm));
            _c.near("drawable node matrix [15]", _nm[15], 1, 0.0001);
            gl_log("drawable material " + string(_it.material) + " " + (_it.material >= 0 ? json_stringify(_dr.info.materials[_it.material]) : ""));
            var _tb = buffer_create(36 * 36, buffer_fixed, 1);
            gltf_primitive_write(_dm, _it.mesh, _it.prim, GltfVertex.Basic, _tb);
            gl_log("drawable vertex 0 " + string([buffer_peek(_tb, 0, buffer_f32), buffer_peek(_tb, 4, buffer_f32), buffer_peek(_tb, 8, buffer_f32),
                   buffer_peek(_tb, 12, buffer_f32), buffer_peek(_tb, 16, buffer_f32), buffer_peek(_tb, 20, buffer_f32), buffer_peek(_tb, 24, buffer_u32),
                   buffer_peek(_tb, 28, buffer_f32), buffer_peek(_tb, 32, buffer_f32)]));
            buffer_delete(_tb);
            gl_log("drawable bounds " + json_stringify(_dr.info.bounds));
        }
        _dr.destroy();
    }

    // ---- Fox as .gltf + .bin + .png on disk, then from memory files
    var _fg = gltf_load_included("models/fox_gltf/fox.gltf", GltfAxes.Gltf, GltfLoad.Default);
    if (_c.ok("fox.gltf (external files) loads", _fg > 0, string(_fg) + " " + gltf_last_error()))
    {
        _c.eq("fox.gltf format", gltf_get_format(_fg), "gltf");
        _c.eq("fox.gltf vertices", gltf_vertex_count(_fg), 1728);
        _c.eq("fox.gltf image size", gltf_image_size(_fg, 0), 26764);
        gltf_destroy(_fg);
    }
    // capitals in the names (GameMaker ships included files in lower case on Linux)
    var _fc = gltf_load_included("models/MixedCase/Fox.gltf", GltfAxes.Gltf, GltfLoad.Default);
    if (_c.ok("MixedCase/Fox.gltf loads", _fc > 0, string(_fc) + " " + gltf_last_error()))
    {
        _c.eq("MixedCase vertices", gltf_vertex_count(_fc), 1728);
        _c.eq("MixedCase image size", gltf_image_size(_fc, 0), 26764);
        gltf_destroy(_fc);
    }
    var _names = ["fox.gltf", "fox.bin", "texture.png"];
    var _added = 0;
    for (var _i = 0; _i < 3; _i++)
    {
        var _b = buffer_load("models/fox_gltf/" + _names[_i]);
        if (!buffer_exists(_b)) continue;
        if (gltf_file_add("virtual/" + _names[_i], _b) == GltfError.Ok) _added++;
        buffer_delete(_b);
    }
    _c.eq("memory files added", gltf_file_count(), 3);
    var _vm = gltf_load("virtual/fox.gltf", GltfAxes.Gltf, GltfLoad.Default);
    _c.ok("load from memory files", _vm > 0 && gltf_vertex_count(_vm) == 1728 && gltf_image_size(_vm, 0) == 26764, string(_vm) + " " + gltf_last_error());
    if (_vm > 0) gltf_destroy(_vm);
    gltf_file_clear();
    _c.eq("memory files cleared", gltf_file_count(), 0);

    // ---- other glTF files
    var _cm = gltf_load_included("models/cesium_man.glb", GltfAxes.Gltf, GltfLoad.Default);
    if (_c.ok("cesium_man loads", _cm > 0))
    {
        _c.eq("cesium_man vertices", gltf_vertex_count(_cm), 14016);
        _c.eq("cesium_man image", gltf_image_mime(_cm, 0), "image/jpeg");
        _c.near("cesium_man duration", gltf_animation_duration(_cm, 0), 2.0, 0.01);
        // rest pose: skinning every vertex on the CPU with the rest skin matrices gives the model's bounds
        var _p = gltf_pose_create(_cm);
        var _f = gl_skin_floats(_p, 0);
        var _mn = [infinity, infinity, infinity], _mx = [-infinity, -infinity, -infinity];
        for (var _pr = 0; _pr < gltf_primitive_count(_cm, 0); _pr++)
        {
            var _n = gltf_primitive_vertex_count(_cm, 0, _pr);
            var _vb = buffer_create(_n * 56, buffer_fixed, 1);
            gltf_primitive_write(_cm, 0, _pr, GltfVertex.Skinned, _vb);
            for (var _v = 0; _v < _n; _v++)
            {
                var _o = _v * 56;
                var _x = buffer_peek(_vb, _o, buffer_f32), _y = buffer_peek(_vb, _o + 4, buffer_f32), _z = buffer_peek(_vb, _o + 8, buffer_f32);
                var _q = [0, 0, 0];
                for (var _k = 0; _k < 4; _k++)
                {
                    var _w = buffer_peek(_vb, _o + 40 + _k * 4, buffer_f32);
                    if (_w == 0) continue;
                    var _m = buffer_peek(_vb, _o + 36 + _k, buffer_u8) * 16;
                    for (var _r = 0; _r < 3; _r++) _q[_r] += _w * (_f[_m + _r] * _x + _f[_m + 4 + _r] * _y + _f[_m + 8 + _r] * _z + _f[_m + 12 + _r]);
                }
                for (var _r = 0; _r < 3; _r++) { _mn[_r] = min(_mn[_r], _q[_r]); _mx[_r] = max(_mx[_r], _q[_r]); }
            }
            buffer_delete(_vb);
        }
        var _bmin = [gltf_get_bounds(_cm, 0), gltf_get_bounds(_cm, 1), gltf_get_bounds(_cm, 2)];
        var _bmax = [gltf_get_bounds(_cm, 3), gltf_get_bounds(_cm, 4), gltf_get_bounds(_cm, 5)];
        var _tol = 0.01 * point_distance_3d(_bmin[0], _bmin[1], _bmin[2], _bmax[0], _bmax[1], _bmax[2]);
        _c.near3("cesium_man CPU-skinned rest min = bounds", _mn, _bmin, _tol);
        _c.near3("cesium_man CPU-skinned rest max = bounds", _mx, _bmax, _tol);
        gltf_destroy(_cm);
        _c.eq("destroying a model destroys its poses", gltf_pose_model(_p), GltfError.InvalidHandle);
    }
    var _box = gltf_load_included("models/box_animated.glb");
    if (_c.ok("box_animated loads", _box > 0))
    {
        _c.eq("box_animated meshes", gltf_mesh_count(_box), 2);
        _c.eq("box_animated vertices", gltf_vertex_count(_box), 762);
        _c.near("box_animated duration", gltf_animation_duration(_box, 0), 3.7083, 0.001);
        gltf_destroy(_box);
    }
    var _rf = gltf_load_included("models/rigged_figure.glb");
    if (_c.ok("rigged_figure loads", _rf > 0))
    {
        _c.eq("rigged_figure vertices", gltf_vertex_count(_rf), 768);
        _c.near("rigged_figure duration", gltf_animation_duration(_rf, 0), 1.25, 0.001);
        gltf_destroy(_rf);
    }

    // ---- morph targets
    var _mc = gltf_load_included("models/animated_morph_cube.glb");
    if (_c.ok("animated_morph_cube loads", _mc > 0))
    {
        _c.eq("morph cube vertices", gltf_vertex_count(_mc), 36);
        _c.eq("morph cube targets", gltf_primitive_target_count(_mc, 0, 0), 2);
        _c.near("morph cube duration", gltf_animation_duration(_mc, 0), 4.2, 0.01);
        var _node = -1;
        for (var _i = 0; _i < gltf_node_count(_mc); _i++) if (gltf_node_mesh(_mc, _i) == 0) _node = _i;
        var _p = gltf_pose_create(_mc);
        var _n = gltf_primitive_vertex_count(_mc, 0, 0);
        var _b0 = buffer_create(_n * 36, buffer_fixed, 1), _b1 = buffer_create(_n * 36, buffer_fixed, 1);
        gltf_pose_set_weight(_p, _node, 0, 0); gltf_pose_set_weight(_p, _node, 1, 0);
        gltf_primitive_write(_mc, 0, 0, GltfVertex.Basic, _b0, 0, _p, _node);
        gltf_pose_set_weight(_p, _node, 0, 1);
        _c.near("morph weight set / get", gltf_pose_get_weight(_p, _node, 0), 1, 0.0001);
        gltf_primitive_write(_mc, 0, 0, GltfVertex.Basic, _b1, 0, _p, _node);
        var _moved = 0;
        for (var _v = 0; _v < _n; _v++) if (abs(buffer_peek(_b0, _v * 36, buffer_f32) - buffer_peek(_b1, _v * 36, buffer_f32)) + abs(buffer_peek(_b0, _v * 36 + 4, buffer_f32) - buffer_peek(_b1, _v * 36 + 4, buffer_f32)) + abs(buffer_peek(_b0, _v * 36 + 8, buffer_f32) - buffer_peek(_b1, _v * 36 + 8, buffer_f32)) > 0.0001) _moved++;
        _c.ok("morph target moves vertices", _moved > 0, string(_moved) + " moved");
        gltf_pose_apply(_p, 0, 1.0, 1, true);
        var _wsum = gltf_pose_get_weight(_p, _node, 0) + gltf_pose_get_weight(_p, _node, 1);
        _c.ok("morph animation sets weights", _wsum > 0.0001, "weights sum " + string(_wsum));
        buffer_delete(_b0); buffer_delete(_b1);
        gltf_destroy(_mc);
    }

    // ---- FBX and OBJ through ufbx
    var _fbx = gltf_load_included("models/fbx/max7_skin.fbx");
    if (_c.ok("max7_skin.fbx loads", _fbx > 0, string(_fbx) + " " + gltf_last_error()))
    {
        _c.eq("fbx format", gltf_get_format(_fbx), "fbx");
        _c.eq("fbx vertices", gltf_vertex_count(_fbx), 1728);
        _c.eq("fbx skins", gltf_skin_count(_fbx), 1);
        var _take = gltf_animation_find(_fbx, "Take 001");
        _c.ok("fbx take found", _take >= 0);
        if (_take >= 0) _c.near("fbx take duration", gltf_animation_duration(_fbx, _take), 0.6667, 0.001);
        var _p = gltf_pose_create(_fbx);
        if (_take >= 0)
        {
            gltf_pose_apply(_p, _take, 0, 1, false);
            var _a = gl_skin_floats(_p, 0);
            gltf_pose_apply(_p, _take, 0.5, 1, false);
            _c.ok("fbx animation moves joints", gl_max_diff(_a, gl_skin_floats(_p, 0)) > 0.001);
        }
        gltf_destroy(_fbx);
    }
    var _obj = gltf_load_included("models/obj/crate.obj");
    if (_c.ok("crate.obj loads", _obj > 0, string(_obj) + " " + gltf_last_error()))
    {
        _c.eq("obj format", gltf_get_format(_obj), "obj");
        _c.eq("obj vertices", gltf_vertex_count(_obj), 36);
        _c.eq("obj materials", gltf_material_count(_obj), 1);
        _c.eq("obj image size", gltf_image_size(_obj, 0), 2244);
        gltf_destroy(_obj);
    }

    // ---- errors
    _c.eq("missing file", gltf_load("models/nothing_here.glb", GltfAxes.Gltf, 0), GltfError.FileNotFound);
    _c.ok("missing file message", gltf_last_error() != "");
    _c.eq("missing file code", gltf_last_error_code(), GltfError.FileNotFound);
    var _junk = buffer_create(64, buffer_fixed, 1);
    buffer_fill(_junk, 0, buffer_u8, 7, 64);
    _c.eq("junk bytes", gltf_load_buffer(_junk, "junk.glb"), GltfError.InvalidFile);
    buffer_delete(_junk);
    _c.eq("bad model handle: count 0", gltf_mesh_count(12345), 0);
    _c.eq("bad model handle: error code", gltf_last_error_code(), GltfError.InvalidHandle);
    _c.ok("bad model is not valid", !gltf_is_valid(12345));
    if (_fox > 0)
    {
        _c.eq("mesh out of range: count 0", gltf_primitive_count(_fox, 5), 0);
        _c.eq("mesh out of range: error code", gltf_last_error_code(), GltfError.OutOfRange);
        _c.eq("animation out of range", gltf_animation_name(_fox, 9), "");
        var _count = gltf_model_count();
        gltf_destroy(_fox);
        _c.eq("destroy lowers the model count", gltf_model_count(), _count - 1);
        _c.eq("destroy twice", gltf_destroy(_fox), GltfError.InvalidHandle);
    }
    // ---- the other formats: GMglTF_Blockbench
    gl_blockbench_checks(_c);
    gl_vrm_checks(_c);
    return _c;
}


/// [triangles whose winding disagrees with their own normals, triangles]. In GMglTF's output
/// cross(b - a, c - a) points along the normals in every axes
function gl_backward_faces(_model)
{
    var _bad = 0, _all = 0;
    for (var _m = 0; _m < gltf_mesh_count(_model); _m++)
        for (var _p = 0; _p < gltf_primitive_count(_model, _m); _p++)
        {
            var _n = gltf_primitive_vertex_count(_model, _m, _p);
            if (_n < 3) continue;
            var _b = buffer_create(_n * 36, buffer_fixed, 1);
            gltf_primitive_write(_model, _m, _p, GltfVertex.Basic, _b);
            for (var _v = 0; _v + 2 < _n; _v += 3)
            {
                var _o = _v * 36, _f = array_create(12, 0);
                for (var _k = 0; _k < 3; _k++)
                    for (var _i = 0; _i < 3; _i++)
                    {
                        _f[_k * 3 + _i] = buffer_peek(_b, _o + _k * 36 + _i * 4, buffer_f32);
                        _f[9 + _i] += buffer_peek(_b, _o + _k * 36 + 12 + _i * 4, buffer_f32);
                    }
                var _ax = _f[3] - _f[0], _ay = _f[4] - _f[1], _az = _f[5] - _f[2], _bx = _f[6] - _f[0], _by = _f[7] - _f[1], _bz = _f[8] - _f[2];
                var _d = (_ay * _bz - _az * _by) * _f[9] + (_az * _bx - _ax * _bz) * _f[10] + (_ax * _by - _ay * _bx) * _f[11];
                if (_d < 0) _bad++;
                _all++;
            }
            buffer_delete(_b);
        }
    return [_bad, _all];
}

// ---------------------------------------------------------------------------------------------------------------------
// Speed benchmark (GMGLTF_BENCH=1, or -bench / ?bench=1): every case is warmed up, then timed in several rounds, and
// the median time of one operation is logged as "BENCH <case> | <GMglTF ms> | <plain GML ms or ->".
// Plain GML is measured only where GameMaker can do the same job by itself (building vertex buffers from vertex data
// already decoded into arrays; the decoding is not counted, which favours GML).

/// Median of the times of one call of _fn, in milliseconds: _warm calls first, then _rounds rounds of _per calls
function gl_bench_time(_fn, _per, _rounds = 15, _warm = 3)
{
    repeat (_warm) _fn();
    var _t = array_create(_rounds, 0);
    for (var _r = 0; _r < _rounds; _r++)
    {
        var _t0 = get_timer();
        repeat (_per) _fn();
        _t[_r] = (get_timer() - _t0) / 1000 / _per;
    }
    array_sort(_t, true);
    return _t[_rounds div 2];
}

function gl_bench_ms(_v)
{
    return _v < 0.1 ? string_format(_v * 1000, 1, 1) + " us" : (_v < 10 ? string_format(_v, 1, 2) : string_format(_v, 1, 1)) + " ms";
}

function gl_bench()
{
    gl_log("BENCH start " + gltf_get_version() + " os_type " + string(os_type) + (code_is_compiled() ? " YYC" : " VM"));
    var _axes = GltfAxes.ZUpLeftHanded;

    // 1, 2: loading a .glb from memory (file read not counted), then freeing it
    var _cases = [["Load fox.glb (163 KB, skinned, 3 clips)", "models/fox.glb"], ["Load lantern.glb (654 KB, 3 meshes, 4 images)", "models/lantern.glb"]];
    for (var _i = 0; _i < array_length(_cases); _i++)
    {
        var _b = buffer_load(_cases[_i][1]);
        var _name = _cases[_i][1];
        var _ms = gl_bench_time(method({ b: _b, n: _name, a: _axes }, function() { gltf_destroy(gltf_load_buffer(b, n, a)); }), 10);
        gl_log("BENCH " + _cases[_i][0] + " | " + gl_bench_ms(_ms) + " | -");
        buffer_delete(_b);
    }

    // 3: vertex buffers for every primitive of boom_box.glb (18,108 vertices, position + normal + colour + uv), frozen
    var _m = gltf_load_included("models/boom_box.glb", _axes);
    var _fmt = gltf_vertex_format_create(GltfVertex.Basic);
    var _np = gltf_primitive_count(_m, 0);
    var _ext = method({ m: _m, f: _fmt, np: _np }, function()
    {
        for (var _p = 0; _p < np; _p++) vertex_delete_buffer(gltf_vertex_buffer_create(m, 0, _p, GltfVertex.Basic, f));
    });
    // the same vertices decoded once into GML arrays, then built with vertex_begin / vertex_position_3d...
    var _data = [];
    for (var _p = 0; _p < _np; _p++)
    {
        var _n = gltf_primitive_vertex_count(_m, 0, _p);
        var _vb = buffer_create(_n * 36, buffer_fixed, 1);
        gltf_primitive_write(_m, 0, _p, GltfVertex.Basic, _vb);
        var _d = { n: _n, x: array_create(_n), y: array_create(_n), z: array_create(_n), nx: array_create(_n), ny: array_create(_n), nz: array_create(_n),
                   c: array_create(_n), a: array_create(_n), u: array_create(_n), v: array_create(_n) };
        buffer_seek(_vb, buffer_seek_start, 0);
        for (var _k = 0; _k < _n; _k++)
        {
            _d.x[_k] = buffer_read(_vb, buffer_f32); _d.y[_k] = buffer_read(_vb, buffer_f32); _d.z[_k] = buffer_read(_vb, buffer_f32);
            _d.nx[_k] = buffer_read(_vb, buffer_f32); _d.ny[_k] = buffer_read(_vb, buffer_f32); _d.nz[_k] = buffer_read(_vb, buffer_f32);
            var _r = buffer_read(_vb, buffer_u8), _g = buffer_read(_vb, buffer_u8), _bl = buffer_read(_vb, buffer_u8);
            _d.c[_k] = make_colour_rgb(_r, _g, _bl); _d.a[_k] = buffer_read(_vb, buffer_u8) / 255;
            _d.u[_k] = buffer_read(_vb, buffer_f32); _d.v[_k] = buffer_read(_vb, buffer_f32);
        }
        buffer_delete(_vb);
        array_push(_data, _d);
    }
    var _gml = method({ data: _data, f: _fmt }, function()
    {
        for (var _p = 0; _p < array_length(data); _p++)
        {
            var _d = data[_p], _x = _d.x, _y = _d.y, _z = _d.z, _nx = _d.nx, _ny = _d.ny, _nz = _d.nz, _c = _d.c, _a = _d.a, _u = _d.u, _v = _d.v;
            var _vb = vertex_create_buffer();
            vertex_begin(_vb, f);
            var _n = _d.n;
            for (var _k = 0; _k < _n; _k++)
            {
                vertex_position_3d(_vb, _x[_k], _y[_k], _z[_k]);
                vertex_normal(_vb, _nx[_k], _ny[_k], _nz[_k]);
                vertex_colour(_vb, _c[_k], _a[_k]);
                vertex_texcoord(_vb, _u[_k], _v[_k]);
            }
            vertex_end(_vb);
            vertex_freeze(_vb);
            vertex_delete_buffer(_vb);
        }
    });
    gl_log("BENCH Vertex buffers of boom_box.glb (18,108 vertices) | " + gl_bench_ms(gl_bench_time(_ext, 5)) + " | " + gl_bench_ms(gl_bench_time(_gml, 2, 9, 2)));
    gltf_destroy(_m);

    // 4, 5: one frame of an animated character (cross-fade Walk -> Run, skin matrices written for the shader), then 100 of them
    var _fox = gltf_load_included("models/fox.glb", _axes);
    var _walk = gltf_animation_find(_fox, "Walk"), _run = gltf_animation_find(_fox, "Run");
    var _joints = gltf_skin_joint_count(_fox, 0);
    var _poses = array_create(100);
    for (var _i = 0; _i < 100; _i++) _poses[_i] = gltf_pose_create(_fox);
    var _sb = buffer_create(100 * _joints * 48, buffer_fixed, 4);
    var _st = { poses: _poses, b: _sb, wa: _walk, ru: _run, t: 0, j: _joints };
    var _one = method(_st, function()
    {
        t += 1 / 60;
        gltf_pose_blend(poses[0], wa, t, ru, t, 0.5, true);
        gltf_pose_write_skin(poses[0], 0, GltfMatrixLayout.Mat3x4, b, 0);
    });
    var _many = method(_st, function()
    {
        t += 1 / 60;
        for (var _i = 0; _i < 100; _i++)
        {
            gltf_pose_blend(poses[_i], wa, t + _i * 0.07, ru, t + _i * 0.05, (_i mod 10) / 10, true);
            gltf_pose_write_skin(poses[_i], 0, GltfMatrixLayout.Mat3x4, b, _i * j * 48);
        }
    });
    gl_log("BENCH One animated fox, one frame (" + string(_joints) + " joints, cross-fade + skin matrices) | " + gl_bench_ms(gl_bench_time(_one, 200)) + " | -");
    gl_log("BENCH 100 animated foxes, one frame | " + gl_bench_ms(gl_bench_time(_many, 5)) + " | -");
    buffer_delete(_sb);
    gltf_destroy(_fox);
    vertex_format_delete(_fmt);
    gl_log("done RESULT=BENCH");
}
