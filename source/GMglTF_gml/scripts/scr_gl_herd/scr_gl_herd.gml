// GMglTF demo: a herd. Hundreds of foxes from one file, fox.glb: the vertices are in memory once, each fox has a pose of its own.

#macro GL_HERD_LONG 120 // the land repeats after so many metres

function GlHerd() constructor
{
    film = gl_film_is("herd");
    stage = new GlStage();
    time = 0;
    yaw = 0;
    at = 0;
    pace = 6.2;
    seed = 11;
    slot = gl_slot("models/fox.glb");
    dust = new GlDust();
    motes = new GlDust();
    foxes = [];
    count = film ? 260 : (stage.small ? 40 : 140);
    static chance = function() { seed = (seed * 16807) mod 2147483647; return seed / 2147483647; };
    static between = function(_a, _b) { return _a + (_b - _a) * chance(); };
    if (film) stage.shadow_size = 4096;

    /// Hills that repeat along the way
    static land = function(_x, _y)
    {
        var _a = _y * 360 / GL_HERD_LONG, _far = gl_smooth(10, 46, abs(_x));
        return 0.22 * dsin(_a * 3 + _x * 9) + 0.16 * dcos(_a * 5 - _x * 14) + 0.30 * dsin(_a * 2 + 50) + _far * (5.5 + 3.2 * dsin(_a * 2 + _x * 4) + 1.7 * dcos(_a * 5 + _x * 3));
    };

    static blade = function(_b, _x, _y, _z, _tall, _wide, _turn, _lean, _tint)
    {
        var _c = dcos(_turn) * _wide, _s = dsin(_turn) * _wide, _lx = -dsin(_turn) * _lean, _ly = dcos(_turn) * _lean;
        vertex_position_3d(_b, _x - _c, _y - _s, _z); vertex_normal(_b, 0, 0, 1); vertex_colour(_b, make_colour_rgb(0, 70, _tint), 1); vertex_texcoord(_b, 0, 0);
        vertex_position_3d(_b, _x + _c, _y + _s, _z); vertex_normal(_b, 0, 0, 1); vertex_colour(_b, make_colour_rgb(0, 70, _tint), 1); vertex_texcoord(_b, 0, 0);
        vertex_position_3d(_b, _x + _lx, _y + _ly, _z + _tall); vertex_normal(_b, 0, 0, 1); vertex_colour(_b, make_colour_rgb(255, 255, _tint), 1); vertex_texcoord(_b, 0, 0);
    };

    static build = function()
    {
        // the ground: finer in the middle
        var _xs = [-95, -80, -68, -58, -50, -43, -37, -32, -28, -24, -21, -18], _b = vertex_create_buffer(), _n;
        for (var _i = -16; _i <= 16; _i++) array_push(_xs, _i);
        for (var _i = 11; _i >= 0; _i--) array_push(_xs, -_xs[_i]);
        _n = array_length(_xs);
        static _turn = [0, 1, 2, 2, 1, 3];
        vertex_begin(_b, global.gl_fmt_static);
        var _rows = [];
        for (var _j = 0; _j <= GL_HERD_LONG; _j++)
        {
            var _row = [];
            for (var _i = 0; _i < _n; _i++)
            {
                var _x = _xs[_i], _dx = land(_x + 0.3, _j) - land(_x - 0.3, _j), _dy = land(_x, _j + 0.3) - land(_x, _j - 0.3), _l = sqrt(_dx * _dx + _dy * _dy + 0.36), _a = _j * 360 / GL_HERD_LONG;
                var _k = clamp(0.5 + 0.3 * dsin(_a * 4 + _x * 17) + 0.3 * dcos(_a * 7 - _x * 23), 0, 1);
                array_push(_row, [_x, _j, land(_x, _j), -_dx / _l, -_dy / _l, 0.6 / _l, merge_colour(merge_colour(#5c4c22, #40561f, _k), #7a6230, 0.6 * gl_smooth(25, 60, abs(_x)))]);
            }
            array_push(_rows, _row);
        }
        for (var _j = 0; _j < GL_HERD_LONG; _j++) for (var _i = 0; _i < _n - 1; _i++) for (var _k = 0; _k < 6; _k++)
        {
            var _q = _turn[_k], _p = _rows[_j + (_q >> 1)][_i + (_q & 1)];
            vertex_position_3d(_b, _p[0], _p[1], _p[2]); vertex_normal(_b, _p[3], _p[4], _p[5]); vertex_colour(_b, _p[6], 1); vertex_texcoord(_b, 0, 0);
        }
        vertex_end(_b);
        vertex_freeze(_b);
        ground = _b;
        // grass in two colours, and flowers
        grass = [];
        for (var _kind = 0; _kind < 3; _kind++)
        {
            _b = vertex_create_buffer();
            vertex_begin(_b, global.gl_fmt_static);
            repeat (_kind == 2 ? 1500 : (film ? 42000 : (stage.small ? 2500 : 9000)))
            {
                var _x = (chance() < 0.5 ? 1 : -1) * power(chance(), 1.35) * 30, _y = between(0, GL_HERD_LONG), _z = land(_x, _y) - 0.03, _tint = between(40, 215), _a = _y * 360 / GL_HERD_LONG, _much = 0.5 + 0.35 * dsin(_a * 6 + _x * 15) + 0.3 * dcos(_a * 9 - _x * 21);
                if (_kind == 2 ? _much > 0.45 : (_kind == 0 ? _much < 0.10 : _much > 0.9)) continue;
                if (_kind < 2) repeat (4) blade(_b, _x + between(-0.12, 0.12), _y + between(-0.12, 0.12), _z, between(0.16, 0.42), between(0.012, 0.024), between(0, 360), between(-0.14, 0.14), _tint);
                else
                {
                    var _t = between(0.18, 0.34);
                    for (var _q = 0; _q < 5; _q++) for (var _w = 0; _w < 3; _w++)
                    {
                        var _o = _q * 72 + (_w == 1 ? -30 : 30), _r = _w == 0 ? 0 : 0.055;
                        vertex_position_3d(_b, _x + dcos(_o) * _r, _y + dsin(_o) * _r, _z + _t + _r * 0.5); vertex_normal(_b, 0, 0, 1); vertex_colour(_b, make_colour_rgb(200, 255, _tint), 1); vertex_texcoord(_b, 0, 0);
                    }
                }
            }
            vertex_end(_b);
            vertex_freeze(_b);
            array_push(grass, _b);
        }
        // trees with flat crowns
        var _s = new GlShapes();
        for (var _i = 0; _i < 26; _i++)
        {
            var _x = (_i & 1 ? 1 : -1) * between(15, 62), _y = _i * GL_HERD_LONG / 26 + between(-2, 2), _z = land(_x, _y), _h = between(3.4, 5.6), _lean = between(-0.5, 0.5);
            _s.lathe(_x, _y, _z - 0.2, [0.30, 0, 0.17, 0.8, 0.13, _h * 0.6, 0.10, _h], 8, #6b4a32);
            repeat (5) { var _a = between(0, 360), _r = between(0.3, 1.9), _w = between(1.1, 2.0); _s.ball(_x + dcos(_a) * _r + _lean, _y + dsin(_a) * _r, _z + _h + between(-0.3, 0.8), _w * 1.25, _w * 1.15, _w * 0.52, #6c8a30, #2c4420, 12, 7); }
        }
        trees = _s.done();
        // the herd: a wedge
        for (var _i = 0, _row = 0, _in = 0; _i < count; _i++)
        {
            var _half = min(0.9 * _row, 11), _many = max(1, ceil(_half * 2 / 1.25));
            array_push(foxes, { x: _row == 0 ? 0 : -_half + (_in + 0.5) * _half * 2 / _many + between(-0.28, 0.28), back: _row * 1.55 + between(-0.45, 0.45) * (_row > 0), beat: between(0, 1.2), fast: between(0.94, 1.06), phase: between(0, 360), size: _row == 0 ? 1.75 : between(1.25, 1.62),
                pose: gltf_pose_create(slot.d.model), joints: buffer_create(GL_MAX_JOINTS * 48, buffer_fixed, 4), bytes: 0, place: undefined });
            if (++_in >= _many) { _row++; _in = 0; }
        }
    };
    ground = -1;
    ready = false;

    static step = function()
    {
        if (!ready)
        {
            if (slot.d == undefined) return;
            build();
            ready = true;
        }
        var _dt = film ? 1 / 60 : min(delta_time / 1000000, 0.05), _run = gltf_animation_find(slot.d.model, "Run"), _fit = gl_fit(slot.d, 1, 0, 0);
        time += _dt;
        at += pace * _dt;
        if (!film) yaw += gl_drag();
        stage.time = time;
        for (var _i = 0; _i < array_length(foxes); _i++)
        {
            var _f = foxes[_i], _side = _f.x + 0.35 * dsin(time * 50 + _f.phase), _y = at - _f.back + 0.35 * dsin(time * 37 + _f.phase * 2), _z = land(_side, _y), _up = land(_side, _y + 0.5) - land(_side, _y - 0.5);
            _f.beat += _dt * 1.75 * _f.fast / power(_f.size / 1.45, 0.5);
            gltf_pose_apply(_f.pose, _run, _f.beat, 1, true);
            _f.bytes = gltf_pose_write_skin(_f.pose, 0, GltfMatrixLayout.Mat3x4, _f.joints, 0);
            var _turn = 0.35 * dcos(time * 50 + _f.phase) * 0.87 / pace, _c = _f.size, _l = sqrt(1 + _up * _up);
            // it looks along the land: side, forward and up
            _f.place = matrix_multiply(_fit, [_c, -_turn * _c, 0, 0, _turn * _c, _c / _l, _up / _l * _c, 0, 0, -_up / _l * _c, _c / _l, 0, _side, _y, _z, 1]);
            if (chance() < _dt * (_f.back < 14 ? 9 : 4)) dust.add(_side + between(-0.15, 0.15), _y - 0.35, _z + 0.06, between(-0.5, 0.5), pace * 0.35, between(0.3, 1.1), between(0.5, 1.3), between(0.25, 0.75), merge_colour(#c9a56a, #e8cf98, chance()), 0.13, 0.5, 0.02);
            if (_f.back < 16 && chance() < _dt * 5) dust.add(_side + between(-0.2, 0.2), _y - 0.3, _z + 0.1, between(-1, 1), pace * 0.5, between(1.2, 2.8), between(0.4, 0.9), between(0.02, 0.05), merge_colour(#6f8a30, #d8b860, chance()), 1, 6, 0.01);
        }
        if (chance() < _dt * 30) motes.add(between(-7, 7), at + between(-12, 8), between(0.2, 3), between(-0.3, 0.3), between(0, 0.8), between(-0.1, 0.3), between(1.5, 3.5), between(0.02, 0.06), #ffe6a0, between(0.3, 0.9), 0, 0);
        dust.step(_dt);
        motes.step(_dt);
        // the camera, from the first fox: aside, ahead, height; looks at: aside, ahead, height; angle
        static _keys = [[0, 1.5, 3.1, 0.50, 0.1, -1.0, 0.62, 44], [2.4, 2.5, 2.2, 0.55, 0.0, -1.2, 0.60, 42], [5.0, 5.4, -3.0, 1.0, -0.6, -4.6, 0.5, 46], [7.4, 4.2, 4.5, 3.4, -0.3, -8, 0.0, 48], [10.5, 0.5, 11, 7.6, 0, -13, -0.5, 50], [14, -5, 7, 3.2, 0, -7, 0.3, 48], [17.5, -4, 0.5, 0.8, 0, -2.0, 0.6, 44], [20, 1.5, 3.1, 0.50, 0.1, -1.0, 0.62, 44]];
        var _k = gl_keys(_keys, film ? time : time mod 20), _s = stage, _cx = _k[1] - _k[4], _cy = _k[2] - _k[5];
        _s.target = [_k[4], at + _k[5], _k[6] + land(_k[4], at + _k[5])];
        _s.eye = [_k[4] + _cx * dcos(yaw) - _cy * dsin(yaw), at + _k[5] + _cx * dsin(yaw) + _cy * dcos(yaw), 0];
        _s.eye[2] = max(_k[3], 0.25) + land(_s.eye[0], _s.eye[1]) + 0.012 * dsin(time * 1300);
        _s.fov = _k[7];
        _s.focus = [_s.target[0] * 0.6 + _s.eye[0] * 0.4, _s.target[1] * 0.7 + _s.eye[1] * 0.3, 0.5];
        _s.radius = lerp(11, 24, clamp((_k[3] - 1) / 6, 0, 1));
    };

    static things = function()
    {
        var _s = stage, _one = matrix_build_identity(), _from = floor((_s.target[1] - 70) / GL_HERD_LONG), _to = floor((_s.target[1] + 40) / GL_HERD_LONG), _d = slot.d, _it = _d.items[0];
        gpu_set_blendenable(false);
        gpu_set_cullmode(cull_noculling);
        for (var _t = _from; _t <= _to; _t++)
        {
            matrix_set(matrix_world, matrix_build(0, _t * GL_HERD_LONG, 0, 0, 0, 0, 1, 1, 1));
            _s.begin_things();
            _s.look(-1, 1, 1, 1, 1, 0, 0, 0, 0, true);
            vertex_submit(ground, pr_trianglelist, -1);
            vertex_submit(trees, pr_trianglelist, -1);
            if (_s.pass == 0) continue; // (blades are thinner than a shadow's pixels)
            _s.begin_things(false, true, 0.75);
            _s.look(-1, 0.115, 0.17, 0.030);
            vertex_submit(grass[0], pr_trianglelist, -1);
            _s.look(-1, 0.36, 0.23, 0.065);
            vertex_submit(grass[1], pr_trianglelist, -1);
            _s.look(-1, 0.85, 0.80, 0.72);
            vertex_submit(grass[2], pr_trianglelist, -1);
        }
        _s.begin_things(true);
        gpu_set_texfilter(true);
        var _mat = _d.info.materials[_it.material], _tex = _s.look(_d.image_sprite(_mat.base_color_texture.image)), _u = _s.__u("u_joints");
        for (var _i = 0; _i < array_length(foxes); _i++)
        {
            var _f = foxes[_i];
            if (_s.pass == 0 && point_distance(_f.place[12], _f.place[13], _s.focus[0], _s.focus[1]) > _s.radius * 1.5) continue;
            shader_set_uniform_f_buffer(_u, _f.joints, 0, _f.bytes div 4);
            matrix_set(matrix_world, _f.place);
            vertex_submit(_it.vb, pr_trianglelist, _tex);
        }
        matrix_set(matrix_world, _one);
    };
    static late = function()
    {
        gpu_set_blendmode(bm_normal);
        dust.draw(stage, 1);
        gpu_set_blendmode_ext(bm_src_alpha, bm_one);
        motes.draw(stage, 1);
    };
    static draw = function(_w, _h)
    {
        if (!ready) return;
        var _s = stage, _l = point_distance_3d(0, 0, 0, 0.42, 0.80, -0.30);
        _s.sun = [0.42 / _l, 0.80 / _l, -0.30 / _l];
        _s.gold = [2.35, 1.35, 0.62];
        _s.low = [0.66, 0.36, 0.20];
        _s.high = [0.11, 0.19, 0.42];
        _s.haze = 150;
        _s.clouds = 0.9;
        _s.rays = 0.42;
        _s.bloom = 0.35;
        _s.render(_w, _h, method(self, things), method(self, late));
    };
    static destroy = function()
    {
        stage.destroy();
        for (var _i = 0; _i < array_length(foxes); _i++) { gltf_pose_destroy(foxes[_i].pose); buffer_delete(foxes[_i].joints); }
        gl_slot_free(slot);
        if (ready) { vertex_delete_buffer(ground); vertex_delete_buffer(trees); for (var _i = 0; _i < 3; _i++) vertex_delete_buffer(grass[_i]); }
        ready = false;
    };
}
