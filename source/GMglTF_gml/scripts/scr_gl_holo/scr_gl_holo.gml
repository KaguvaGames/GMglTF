// GMglTF demo: what is inside fox.glb: bones, triangles and a picture. A ring of light goes along the running fox and changes one into the other.

function GlHolo() constructor
{
    film = gl_film_is("holo");
    stage = new GlStage();
    stage.shadow_size = film ? 4096 : stage.shadow_size;
    time = 0;
    yaw = 0;
    beat = 0;
    ready = false;
    slot = gl_slot("models/fox.glb");
    joints = buffer_create(GL_MAX_JOINTS * 48, buffer_fixed, 4);
    bytes = 0;
    sparks = new GlDust();
    place = matrix_build_identity();
    ring = 0;
    cut = [0, 1, 0, 0];
    seed = 3;
    names = [];
    static chance = function() { seed = (seed * 16807) mod 2147483647; return seed / 2147483647; };
    static between = function(_a, _b) { return _a + (_b - _a) * chance(); };

    static build = function()
    {
        // the same vertices, with the distance to the triangle's edges as their colour
        var _d = slot.d, _it = _d.items[0], _n = gltf_primitive_vertex_count(_d.model, _it.mesh, _it.prim), _b = buffer_create(_n * 56, buffer_fixed, 1);
        gltf_primitive_write(_d.model, _it.mesh, _it.prim, GltfVertex.Skinned, _b);
        widest = 24;
        for (var _v = 0; _v + 2 < _n; _v += 3)
        {
            var _p = array_create(9), _l = array_create(3);
            for (var _i = 0; _i < 9; _i++) _p[_i] = buffer_peek(_b, (_v + _i div 3) * 56 + (_i mod 3) * 4, buffer_f32);
            for (var _i = 0; _i < 3; _i++) { var _q = ((_i + 1) mod 3) * 3, _r = ((_i + 2) mod 3) * 3; _l[_i] = max(0.0001, point_distance_3d(_p[_q], _p[_q + 1], _p[_q + 2], _p[_r], _p[_r + 1], _p[_r + 2])); }
            var _h = (_l[0] + _l[1] + _l[2]) / 2, _area = sqrt(max(0, _h * (_h - _l[0]) * (_h - _l[1]) * (_h - _l[2])));
            for (var _i = 0; _i < 3; _i++) for (var _c = 0; _c < 4; _c++) buffer_poke(_b, (_v + _i) * 56 + 24 + _c, buffer_u8, _c == 3 ? 255 : (_c == _i ? 255 * clamp(2 * _area / _l[_i] / widest, 0, 1) : 0));
        }
        lines = vertex_create_buffer_from_buffer(_b, global.gl_fmt_skinned);
        vertex_freeze(lines);
        buffer_delete(_b);
        // the floor and the bones
        var _s = new GlShapes();
        for (var _i = 0; _i < 96; _i++) for (var _k = 0; _k < 3; _k++) { var _a = (_i + (_k == 2)) * 3.75, _q = _k == 0 ? 0 : 60; _s.point(dcos(_a) * _q, dsin(_a) * _q, 0, 0, 0, 1, #20242e); }
        ground = _s.done();
        _s = new GlShapes();
        for (var _i = 1; _i <= 7; _i++) _s.ring(0, 0, 0.004, _i * 1.15 + 0.9, 0.006, 0.004, c_white, 128, 4);
        for (var _i = 0; _i < 48; _i++) { var _a = _i * 7.5, _r = _i mod 4 == 0 ? 2.3 : 2.12; _s.lathe(dcos(_a) * _r, dsin(_a) * _r, 0, [0.020, 0, 0.020, 0.010, 0, 0.011], 6, c_white); }
        marks = _s.done();
        _s = new GlShapes();
        _s.ring(0, 0, 0, 1, 0.010, 0.010, c_white, 96, 6);
        hoop = _s.done();
        _s = new GlShapes();
        _s.lathe(0, 0, 0, [0, 0, 0.10, 0.16, 0, 1], 4, c_white, false);
        bone = _s.done();
        _s = new GlShapes();
        _s.ball(0, 0, 0, 1, 1, 1, c_white, undefined, 12, 8);
        knob = _s.done();
        joint_list = _d.info.skins[0].joints;
    };

    static step = function()
    {
        if (!ready) { if (slot.d == undefined) return; build(); ready = true; }
        var _dt = film ? 1 / 60 : min(delta_time / 1000000, 0.05), _d = slot.d, _s = stage;
        time += _dt;
        beat += _dt * 0.80;
        if (!film) yaw += gl_drag();
        _s.time = time;
        gltf_pose_apply(_d.pose, gltf_animation_find(_d.model, "Run"), beat, 1, true);
        bytes = gltf_pose_write_skin(_d.pose, 0, GltfMatrixLayout.Mat3x4, joints, 0);
        place = gl_fit(_d, 3.2, 0, 0);
        // the ring goes along the fox, from the nose to the tail and back
        var _k = time mod 10;
        ring = lerp(1.95, -1.95, gl_smooth(2.2, 5.0, _k) - gl_smooth(7.6, 9.6, _k));
        cut = [0, -1, 0, -ring];
        if (abs(ring) < 1.8) repeat (3) { var _a = between(0, 360), _r = between(0.2, 0.9); sparks.add(dcos(_a) * _r, ring, 0.95 + dsin(_a) * _r, dcos(_a) * 0.3, between(-0.6, 0.6), dsin(_a) * 0.3, between(0.3, 0.9), between(0.012, 0.035), #a8f4ff, 0.9, 0, 0.01); }
        if (chance() < _dt * 24) sparks.add(between(-4, 4), between(-4, 4), between(0, 2.5), 0, 0, between(0.05, 0.25), between(2, 4), between(0.01, 0.03), #58b8ff, 0.6, 0, 0);
        sparks.step(_dt);
        static _keys = [[0, 66, 3.5, 0.95, 0.15, 0.95, 40], [2.5, 50, 3.7, 0.9, 0.1, 0.85, 40], [5.2, 100, 3.9, 1.35, 0, 0.8, 40], [7.6, 138, 3.7, 0.75, 0.1, 0.85, 40], [10, 118, 3.8, 1.0, 0.1, 0.85, 40]];
        var _c = gl_keys(_keys, _k);
        _s.target = [0, _c[4], _c[5]];
        _s.eye = [dsin(_c[1] + yaw) * _c[2], dcos(_c[1] + yaw) * _c[2], _c[3]];
        _s.fov = _c[6];
        _s.focus = [0, 0, 0.6];
        _s.radius = 3.4;
    };

    static one = function(_mode, _vb, _tex, _rect)
    {
        var _s = stage, _u = function(_n) { return shader_get_uniform(sh_gl_holo, _n); };
        shader_set(sh_gl_holo);
        shader_set_uniform_f(_u("u_rect"), _rect[0], _rect[1], _rect[2] - _rect[0], _rect[3] - _rect[1]);
        shader_set_uniform_f(_u("u_cut"), cut[0], cut[1], cut[2], cut[3]);
        shader_set_uniform_f(_u("u_mode"), _mode, 0.50 / widest, time, 1);
        shader_set_uniform_f(_u("u_eye"), _s.eye[0], _s.eye[1], _s.eye[2]);
        shader_set_uniform_f(_u("u_day"), _s.sun[0], _s.sun[1], _s.sun[2]);
        shader_set_uniform_f_buffer(_u("u_joints"), joints, 0, bytes div 4);
        matrix_set(matrix_world, place);
        vertex_submit(_vb, pr_trianglelist, _tex);
        matrix_set(matrix_world, matrix_build_identity());
        shader_reset();
    };

    static things = function()
    {
        var _s = stage, _d = slot.d, _it = _d.items[0], _spr = _d.image_sprite(_d.info.materials[_it.material].base_color_texture.image);
        gpu_set_blendenable(false);
        gpu_set_cullmode(cull_noculling);
        matrix_set(matrix_world, matrix_build_identity());
        _s.begin_things();
        _s.look(-1, 1, 1, 1, 1, 0, 0, 0, 0, true);
        vertex_submit(ground, pr_trianglelist, -1);
        if (_s.pass == 1)
        {
            _s.look(-1, 0, 0, 0, 1, 0, 0.10, 0.45, 0.80);
            vertex_submit(marks, pr_trianglelist, -1);
        }
        gpu_set_texfilter(true);
        if (_s.pass == 0)
        {
            _s.begin_things(true);
            _s.look(-1);
            shader_set_uniform_f_buffer(_s.__u("u_joints"), joints, 0, bytes div 4);
            matrix_set(matrix_world, place);
            vertex_submit(lines, pr_trianglelist, -1);
            matrix_set(matrix_world, matrix_build_identity());
        }
        else one(0, lines, sprite_get_texture(_spr, 0), sprite_get_uvs(_spr, 0));
        shader_reset();
    };

    static bones = function()
    {
        // a bone goes from each joint to the one above it; only on the lines' side of the ring
        var _s = stage, _d = slot.d;
        _s.begin_things();
        _s.look(-1, 0.1, 0.1, 0.1, 1, 0, 1.5, 0.72, 0.16);
        for (var _i = 0; _i < array_length(joint_list); _i++)
        {
            var _n = joint_list[_i], _m = matrix_multiply(gltf_pose_node_matrix(_d.pose, _n), place), _up = _d.info.nodes[_n].parent;
            if (_m[13] > ring || _i < 2) continue; // (the first two joints only say where the fox is)
            matrix_set(matrix_world, matrix_build(_m[12], _m[13], _m[14], 0, 0, 0, 0.026, 0.026, 0.026));
            vertex_submit(knob, pr_trianglelist, -1);
            if (_up < 0 || _up == joint_list[0] || _up == joint_list[1] || !array_contains(joint_list, _up)) continue;
            var _p = matrix_multiply(gltf_pose_node_matrix(_d.pose, _up), place), _x = _m[12] - _p[12], _y = _m[13] - _p[13], _z = _m[14] - _p[14], _l = point_distance_3d(0, 0, 0, _x, _y, _z);
            if (_l < 0.01 || _p[13] > ring) continue;
            var _ux = _x / _l, _uy = _y / _l, _uz = _z / _l, _q = abs(_uz) < 0.9, _ax = _q ? _uy : 0, _ay = _q ? -_ux : _uz, _az = _q ? 0 : -_uy, _al = point_distance_3d(0, 0, 0, _ax, _ay, _az), _w = clamp(_l * 0.8, 0.12, 0.45);
            _ax /= _al; _ay /= _al; _az /= _al;
            matrix_set(matrix_world, [_ax * _w, _ay * _w, _az * _w, 0, (_uy * _az - _uz * _ay) * _w, (_uz * _ax - _ux * _az) * _w, (_ux * _ay - _uy * _ax) * _w, 0, _x, _y, _z, 0, _p[12], _p[13], _p[14], 1]);
            vertex_submit(bone, pr_trianglelist, -1);
        }
        matrix_set(matrix_world, matrix_build_identity());
        shader_reset();
    };

    static late = function()
    {
        gpu_set_blendmode_ext(bm_one, bm_one);
        gpu_set_ztestenable(true);
        one(1, lines, -1, [0, 0, 1, 1]);
        gpu_set_ztestenable(false);
        gpu_set_blendenable(false);
        bones();
        gpu_set_blendenable(true);
        gpu_set_ztestenable(true);
        // the ring of light
        var _f = gl_smooth(1.95, 1.7, abs(ring)), _s = stage;
        if (_f > 0.01)
        {
            gpu_set_blendmode_ext(bm_one, bm_one);
            for (var _i = 0; _i < 3; _i++)
            {
                _s.begin_things();
                var _a = _f * [1, 0.5, 0.3][_i], _r = [1.08, 1.17, 1.02][_i];
                _s.look(-1, 0, 0, 0, 1, 0, 0.10 * _a, 0.62 * _a, 1.0 * _a);
                matrix_set(matrix_world, matrix_build(0, ring, 0.98, 90, 0, 0, _r, _r, 1));
                vertex_submit(hoop, pr_trianglelist, -1);
            }
            matrix_set(matrix_world, matrix_build_identity());
            shader_reset();
        }
        gpu_set_blendmode_ext(bm_src_alpha, bm_one);
        sparks.draw(_s, 1);
    };

    static draw = function(_w, _h)
    {
        if (!ready) return;
        var _s = stage, _l = point_distance_3d(0, 0, 0, -0.55, -0.25, -0.8);
        _s.sun = [-0.55 / _l, -0.25 / _l, -0.8 / _l];
        _s.gold = [1.3, 1.35, 1.5];
        _s.low = [0.035, 0.07, 0.15];
        _s.high = [0.008, 0.014, 0.035];
        _s.haze = 11;
        _s.clouds = 0;
        _s.rays = 0;
        _s.bloom = 0.75;
        _s.bloom_from = 0.55;
        _s.outside = 0.02;
        _s.render(_w, _h, method(self, things), method(self, late));
    };
    static destroy = function()
    {
        stage.destroy();
        gl_slot_free(slot);
        buffer_delete(joints);
        if (ready) { var _all = [lines, ground, marks, hoop, bone, knob]; for (var _i = 0; _i < 6; _i++) vertex_delete_buffer(_all[_i]); }
        ready = false;
    };
}
