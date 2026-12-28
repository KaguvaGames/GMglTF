// The page "Winter night": five foxes run through a forest, fall into a walk and stop to look around. Each fox is one GltfDrawable with a
// pose of its own; gltf_pose_blend mixes its clips Run, Walk and Survey by how fast it goes. The lanterns are lantern.glb; trees, snow,
// sky and light are the demo's own.
// GMGLTF_SHOW=1 saves the page as pictures, 30 for each second, in the folder "show" of the save folder ("quick": only a few).

function GlWinter() constructor
{
    show = gltf_is_browser() ? "" : environment_get_variable("GMGLTF_SHOW");
    film = show != "";
    frames = 0;
    time = 0;
    length = 19;
    surfaces = array_create(3, -1);
    lamps = [];
    lantern = gl_slot("models/lantern.glb");
    foxes = [];
    var _side = [0.0, -0.85, 0.80, -0.30, 0.45], _behind = [0.0, 1.3, 1.9, 3.1, 4.0];
    for (var _i = 0; _i < 5; _i++) array_push(foxes, { slot: gl_slot("models/fox.glb"), side: _side[_i], behind: _behind[_i], beat: _i * 0.37, step: _i * 0.29, watch: _i * 1.1, size: _i == 0 ? 1.5 : 1.3 - _i * 0.06 });
    joints = buffer_create(GL_MAX_JOINTS * 12 * 4, buffer_fixed, 4);

    /// The path winds; it is lower than the snow beside it
    static path = function(_y) { return 3.2 * dsin(_y * 3.1) + 1.4 * dsin(_y * 7.3 + 40); };
    static ground = function(_x, _y)
    {
        var _d = abs(_x - path(_y)), _s = clamp((_d - 1.3) / 2.2, 0, 1);
        _s = _s * _s * (3 - 2 * _s);
        return _s * (0.35 + 0.28 * dsin(_x * 29 + _y * 11) + 0.28 * dsin(_y * 23 - _x * 13)) + max(0, _d - 9) * 0.16 + 0.02 * dsin(_y * 90) * (1 - _s);
    };
    static corner = function(_b, _x, _y, _z, _nx, _ny, _nz, _c = c_white, _a = 1, _u = 0, _v = 0)
    {
        vertex_position_3d(_b, _x, _y, _z);
        vertex_normal(_b, _nx, _ny, _nz);
        vertex_colour(_b, _c, _a);
        vertex_texcoord(_b, _u, _v);
    };
    static close = function(_b) { vertex_end(_b); vertex_freeze(_b); return _b; };
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_normal();
    vertex_format_add_colour();
    vertex_format_add_texcoord();
    format = vertex_format_end();
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    vertex_format_add_texcoord();
    flake_format = vertex_format_end();
    var _seed = random_get_seed();
    random_set_seed(4);

    // the ground: finer near the path
    snow = vertex_create_buffer();
    vertex_begin(snow, format);
    var _xs = [-46, -34, -25, -19, -15, -12, -10, -8.5, -7.2, -6];
    for (var _i = -11; _i <= 11; _i++) array_push(_xs, _i * 0.5);
    for (var _i = 9; _i >= 0; _i--) array_push(_xs, -_xs[_i]);
    var _rows = [], _nx = array_length(_xs);
    for (var _j = 0; _j <= 190; _j++)
    {
        var _row = [], _y = _j * 0.75 - 22;
        for (var _i = 0; _i < _nx; _i++)
        {
            var _x = _xs[_i] + path(_y) * clamp(1.4 - abs(_xs[_i]) / 20, 0, 1), _dx = ground(_x + 0.1, _y) - ground(_x - 0.1, _y), _dy = ground(_x, _y + 0.1) - ground(_x, _y - 0.1), _l = sqrt(_dx * _dx + _dy * _dy + 0.04);
            array_push(_row, [_x, _y, ground(_x, _y), -_dx / _l, -_dy / _l, 0.2 / _l]);
        }
        array_push(_rows, _row);
    }
    static _turn = [0, 1, 2, 2, 1, 3];
    for (var _j = 0; _j < 190; _j++) for (var _i = 0; _i < _nx - 1; _i++) for (var _k = 0; _k < 6; _k++)
    {
        var _q = _turn[_k], _p = _rows[_j + (_q >> 1)][_i + (_q & 1)];
        corner(snow, _p[0], _p[1], _p[2], _p[3], _p[4], _p[5]);
    }
    close(snow);

    // the trees: cones on a trunk
    trees = vertex_create_buffer();
    vertex_begin(trees, format);
    static cone = function(_b, _x, _y, _z, _r0, _r1, _h, _c, _a, _sides, _off)
    {
        var _l = sqrt(_h * _h + (_r0 - _r1) * (_r0 - _r1)), _up = (_r0 - _r1) / _l, _out = _h / _l;
        for (var _k = 0; _k < _sides; _k++)
        {
            var _a0 = _off + _k * 360 / _sides, _a1 = _a0 + 360 / _sides, _c0 = dcos(_a0), _s0 = dsin(_a0), _c1 = dcos(_a1), _s1 = dsin(_a1), _w0 = 1 + 0.16 * dsin(_k * 151 + _off), _w1 = 1 + 0.16 * dsin(((_k + 1) mod _sides) * 151 + _off);
            corner(_b, _x + _c0 * _r0 * _w0, _y + _s0 * _r0 * _w0, _z, _c0 * _out, _s0 * _out, _up, _c, _a);
            corner(_b, _x + _c1 * _r0 * _w1, _y + _s1 * _r0 * _w1, _z, _c1 * _out, _s1 * _out, _up, _c, _a);
            corner(_b, _x + _c0 * _r1, _y + _s0 * _r1, _z + _h, _c0 * _out, _s0 * _out, _up, _c, _a);
            if (_r1 < 0.01) continue;
            corner(_b, _x + _c0 * _r1, _y + _s0 * _r1, _z + _h, _c0 * _out, _s0 * _out, _up, _c, _a);
            corner(_b, _x + _c1 * _r0 * _w1, _y + _s1 * _r0 * _w1, _z, _c1 * _out, _s1 * _out, _up, _c, _a);
            corner(_b, _x + _c1 * _r1, _y + _s1 * _r1, _z + _h, _c1 * _out, _s1 * _out, _up, _c, _a);
        }
    };
    for (var _i = 0; _i < 420; _i++)
    {
        var _y = random_range(-20, 118), _far = 5.9 + power(random(1), 1.5) * 25, _x = path(_y) + (_i mod 2 == 0 ? _far : -_far), _s = random_range(0.75, 1.5) * (_far < 7 ? 0.8 : 1), _z = ground(_x, _y) - 0.1, _green = make_colour_hsv(random_range(100, 125), 150, random_range(42, 70)), _tiers = _far > 16 ? 3 : 5;
        cone(trees, _x, _y, _z, 0.16 * _s, 0.10 * _s, 1.0 * _s, #30241c, 0, 6, 0);
        for (var _t = 0; _t < _tiers; _t++)
        {
            var _f = _t / _tiers;
            cone(trees, _x, _y, _z + (0.55 + _f * 3.6) * _s, lerp(1.35, 0.42, _f) * _s, _t == _tiers - 1 ? 0 : lerp(0.35, 0.10, _f) * _s, (_t == _tiers - 1 ? 1.25 : 1.05) * _s * (_tiers == 3 ? 1.4 : 1), _green, 1, 11, random(360));
        }
    }
    close(trees);

    sky = vertex_create_buffer();
    vertex_begin(sky, format);
    for (var _i = 0; _i < 24; _i++)
    {
        var _a0 = _i * 15, _a1 = _a0 + 15;
        corner(sky, dcos(_a0) * 80, dsin(_a0) * 80, -30, 0, 0, 1); corner(sky, dcos(_a1) * 80, dsin(_a1) * 80, -30, 0, 0, 1); corner(sky, 0, 0, 120, 0, 0, 1);
    }
    close(sky);
    halo = vertex_create_buffer();
    vertex_begin(halo, format);
    for (var _k = 0; _k < 6; _k++) { var _q = _turn[_k], _u = (_q & 1) * 2 - 1, _v = (_q >> 1) * 2 - 1; corner(halo, _u, 0, _v, 0, 1, 0, c_white, 1, _u, _v); }
    close(halo);
    flakes = vertex_create_buffer();
    vertex_begin(flakes, flake_format);
    repeat (2600)
    {
        var _x = random(1), _y = random(1), _z = random(1), _c = make_colour_rgb(random(255), random(255), 0);
        for (var _k = 0; _k < 6; _k++) { var _q = _turn[_k]; vertex_position_3d(flakes, _x, _y, _z); vertex_colour(flakes, _c, 1); vertex_texcoord(flakes, (_q & 1) * 2 - 1, (_q >> 1) * 2 - 1); }
    }
    close(flakes);
    random_set_seed(_seed);

    static ready = function()
    {
        if (lantern.d == undefined) return false;
        for (var _i = 0; _i < array_length(foxes); _i++) if (foxes[_i].slot.d == undefined) return false;
        return true;
    };
    static smooth = function(_a, _b, _x) { _x = clamp((_x - _a) / (_b - _a), 0, 1); return _x * _x * (3 - 2 * _x); };
    /// How fast the foxes go, in metres a second
    static pace = function(_t) { return 4.6 - 3.5 * smooth(10.8, 12.4, _t) - 1.1 * smooth(13.6, 14.6, _t); };
    at = 0;             // how far the first fox has come
    static step = function()
    {
        if (!ready()) return;
        var _dt = film || global.gl_autotest ? 1 / 60 : min(delta_time / 1000000, 0.1);
        time += _dt;
        if (time > length && !film)
        {
            time -= length;
            at = 0;
        }
        for (var _i = 0; _i < array_length(foxes); _i++)
        {
            // each stops a little after the one before
            var _f = foxes[_i], _v = pace(time - _i * 0.10), _d = _f.slot.d;
            _f.beat += _dt * lerp(0.55, 1, clamp(_v / 4.6, 0, 1)) * 1.35;
            _f.step += _dt * clamp(_v / 1.1, 0.3, 1.4) * 0.9;
            _f.watch += _dt;
            // clips: 0 Survey, 1 Walk, 2 Run
            if (_v > 1.1) _d.animate(1, _f.step, 2, _f.beat, clamp((_v - 1.1) / 2.4, 0, 1));
            else _d.animate(0, _f.watch, 1, _f.step, clamp(_v / 0.9, 0, 1));
        }
        at += pace(time) * _dt;
    };
    static canvas = function(_i, _w, _h)
    {
        if (surface_exists(surfaces[_i]) && surface_get_width(surfaces[_i]) != _w) surface_free(surfaces[_i]);
        if (!surface_exists(surfaces[_i])) surfaces[_i] = surface_create(_w, _h);
    };
    /// Where the camera is and what it looks at, from the first fox: [seconds, aside, ahead, height, look aside, look ahead, look height]
    static camera = function(_t)
    {
        static _keys = [
            [0.0, 0.5, 6.0, 0.50, 0.0, 0.0, 0.85], [2.6, 1.1, 3.0, 0.60, 0.0, -1.2, 0.65], [5.0, 3.5, 0.4, 0.85, -0.1, -1.3, 0.70], [7.4, 1.7, -6.8, 1.5, -0.1, 2.5, 1.2],
            [9.6, 0.4, -9.0, 3.4, 0.0, 6.0, 2.6], [12.0, -1.6, -4.2, 1.5, 0.0, 0.2, 0.9], [14.8, -2.9, 1.2, 0.80, 0.0, -1.2, 0.70], [19.0, 0.7, 3.0, 0.75, 0.0, -1.6, 0.95]];
        var _i = 0, _n = array_length(_keys), _r = array_create(7);
        while (_i < _n - 2 && _t >= _keys[_i + 1][0]) _i++;
        var _a = _keys[max(_i - 1, 0)], _b = _keys[_i], _c = _keys[_i + 1], _d = _keys[min(_i + 2, _n - 1)], _s = clamp((_t - _b[0]) / (_c[0] - _b[0]), 0, 1);
        for (var _k = 1; _k < 7; _k++) _r[_k] = 0.5 * (2 * _b[_k] + (_c[_k] - _a[_k]) * _s + (2 * _a[_k] - 5 * _b[_k] + 4 * _c[_k] - _d[_k]) * _s * _s + (3 * _b[_k] - _a[_k] - 3 * _c[_k] + _d[_k]) * _s * _s * _s);
        return _r;
    };
    /// Draws a loaded model with the light of this page
    static model = function(_d, _placement, _set)
    {
        var _skin = -1, _last = -1;
        for (var _i = 0; _i < array_length(_d.items); _i++)
        {
            var _it = _d.items[_i], _sh = _it.skinned ? sh_gl_winter_skinned : sh_gl_winter, _mat = _d.info.materials[_it.material];
            if (_sh != _last) { shader_set(_sh); _set(_sh, 0); _last = _sh; }
            if (_it.skinned)
            {
                if (_skin != _it.skin)
                {
                    var _bytes = gltf_pose_write_skin(_d.pose, _it.skin, GltfMatrixLayout.Mat3x4, joints, 0);
                    if (_bytes > 0) shader_set_uniform_f_buffer(shader_get_uniform(_sh, "u_joints"), joints, 0, _bytes div 4);
                    _skin = _it.skin;
                }
                matrix_set(matrix_world, _placement);
            }
            else matrix_set(matrix_world, matrix_multiply(gltf_pose_node_matrix(_d.pose, _it.node), _placement));
            var _tex = -1, _has = [0, 0], _bt = _mat.base_color_texture, _et = _mat.emissive_texture;
            if (is_struct(_bt) && _d.image_sprite(_bt.image) >= 0)
            {
                var _s = _d.image_sprite(_bt.image), _u = sprite_get_uvs(_s, 0);
                _tex = sprite_get_texture(_s, 0);
                _has[0] = 1;
                shader_set_uniform_f(shader_get_uniform(_sh, "u_uvrect"), _u[0], _u[1], _u[2], _u[3]);
            }
            if (is_struct(_et) && _d.image_sprite(_et.image) >= 0)
            {
                var _s = _d.image_sprite(_et.image), _u = sprite_get_uvs(_s, 0);
                _has[1] = 1;
                texture_set_stage(shader_get_sampler_index(_sh, "u_emissive_tex"), sprite_get_texture(_s, 0));
                shader_set_uniform_f(shader_get_uniform(_sh, "u_emrect"), _u[0], _u[1], _u[2], _u[3]);
            }
            shader_set_uniform_f(shader_get_uniform(_sh, "u_params"), _has[0], _has[1], 0, 0);
            vertex_submit(_it.vb, pr_trianglelist, _tex);
        }
    };
    static draw = function()
    {
        if (!ready()) { draw_clear(#0a1226); return; }
        var _w = film ? 1920 : max(window_get_width(), 1), _h = film ? 1080 : max(window_get_height(), 1), _n = array_length(foxes);
        if (array_length(lamps) == 0)
        {
            // the lanterns stand beside the path, in turn left and right; their light hangs where the model's lantern is
            var _node = gltf_node_find(lantern.d.model, "LanternPole_Lantern");
            for (var _i = 0; _i < 15; _i++)
            {
                var _y = _i * 8.5 - 14, _left = _i mod 2 == 0 ? 1 : -1, _x = path(_y) + _left * 2.5, _place = matrix_multiply(gl_fit(lantern.d, 2.9, 0, 0), matrix_build(_x, _y, ground(_x, _y) - 0.05, 0, 0, _left > 0 ? 0 : 180, 1, 1, 1));
                var _light = matrix_multiply(gltf_pose_node_matrix(lantern.d.pose, _node), _place);
                array_push(lamps, { place: _place, lx: _light[12], ly: _light[13], lz: _light[14] });
            }
        }
        var _y0 = at - 4, _k = camera(time), _x0 = path(_y0), _eye = [0, _y0 + _k[2], 0], _to = [_x0 * 0.5 + path(_y0 + _k[5]) * 0.5 + _k[4], _y0 + _k[5], _k[6]];
        _eye[0] = path(_eye[1]) * 0.6 + _x0 * 0.4 + _k[1];
        _eye[2] = max(_k[3], ground(_eye[0], _eye[1]) + 0.35);
        // the lamps near the camera's view, and the foxes
        var _near = [], _lamp = array_create(24, 0), _fox = array_create(20, 0);
        for (var _i = 0; _i < array_length(lamps); _i++) array_push(_near, [point_distance(lamps[_i].lx, lamps[_i].ly, lerp(_eye[0], _to[0], 0.7), lerp(_eye[1], _to[1], 0.7)), lamps[_i]]);
        array_sort(_near, function(_a, _b) { return sign(_a[0] - _b[0]); });
        for (var _i = 0; _i < 6; _i++) { var _l = _near[_i][1]; _lamp[_i * 4] = _l.lx; _lamp[_i * 4 + 1] = _l.ly; _lamp[_i * 4 + 2] = _l.lz; _lamp[_i * 4 + 3] = 1.9 + 0.15 * dsin(time * 700 + _i * 90) * dsin(time * 431); }
        var _places = [];
        for (var _i = 0; _i < _n; _i++)
        {
            var _f = foxes[_i], _y = _y0 - _f.behind, _x = path(_y) + _f.side, _fx = path(_y + 0.4) - path(_y - 0.4), _fl = sqrt(_fx * _fx + 0.64), _fy = 0.8 / _fl;
            _fx /= _fl;
            array_push(_places, matrix_multiply(gl_fit(_f.slot.d, _f.size, 0, 0), [_fy, -_fx, 0, 0, _fx, _fy, 0, 0, 0, 0, 1, 0, _x, _y, ground(_x, _y), 1]));
            _fox[_i * 4] = _x; _fox[_i * 4 + 1] = _y; _fox[_i * 4 + 3] = 1;
        }
        var _old = [matrix_get(matrix_view), matrix_get(matrix_projection), matrix_get(matrix_world)];
        // Direct3D and OpenGL draw surfaces the other way round
        var _up = os_type == os_windows && !gltf_is_browser() ? 1 : -1;
        var _set = method({ eye: _eye, lamp: _lamp, fox: _fox, time: time }, function(_sh, _kind)
        {
            shader_set_uniform_f(shader_get_uniform(_sh, "u_kind"), _kind, time, 0, 0);
            shader_set_uniform_f(shader_get_uniform(_sh, "u_eye"), eye[0], eye[1], eye[2]);
            shader_set_uniform_f_array(shader_get_uniform(_sh, "u_lamp"), lamp);
            shader_set_uniform_f_array(shader_get_uniform(_sh, "u_fox"), fox);
            shader_set_uniform_f(shader_get_uniform(_sh, "u_base"), 1, 1, 1, 1);
            shader_set_uniform_f(shader_get_uniform(_sh, "u_params"), 0, 0, 0, 0);
        });
        gpu_push_state();
        gpu_set_cullmode(cull_noculling);
        gpu_set_tex_filter(true);
        gpu_set_blendenable(false);
        canvas(0, _w, _h);
        surface_set_target(surfaces[0]);
        draw_clear(c_black);
        matrix_set(matrix_projection, matrix_build_projection_perspective_fov(_up * 50, _up * _w / _h, 0.1, 300));
        matrix_set(matrix_view, matrix_build_lookat(_eye[0], _eye[1], _eye[2], _to[0], _to[1], _to[2], 0, 0, 1));
        shader_set(sh_gl_winter);
        gpu_set_ztestenable(false);
        gpu_set_zwriteenable(false);
        matrix_set(matrix_world, matrix_build(_eye[0], _eye[1], _eye[2], 0, 0, 0, 1, 1, 1));
        _set(sh_gl_winter, 3);
        vertex_submit(sky, pr_trianglelist, -1);
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        matrix_set(matrix_world, matrix_build_identity());
        _set(sh_gl_winter, 1);
        vertex_submit(snow, pr_trianglelist, -1);
        _set(sh_gl_winter, 2);
        vertex_submit(trees, pr_trianglelist, -1);
        for (var _i = 0; _i < array_length(lamps); _i++) model(lantern.d, lamps[_i].place, _set);
        for (var _i = 0; _i < _n; _i++) model(foxes[_i].slot.d, _places[_i], _set);
        // light in the air around the lanterns, turned to the camera
        gpu_set_blendenable(true);
        gpu_set_blendmode_ext(bm_one, bm_one);
        gpu_set_zwriteenable(false);
        shader_set(sh_gl_winter);
        _set(sh_gl_winter, 4);
        var _fx = _to[0] - _eye[0], _fy = _to[1] - _eye[1], _fl = max(0.001, sqrt(_fx * _fx + _fy * _fy)), _rx = -_fy / _fl, _ry = _fx / _fl;
        for (var _i = 0; _i < array_length(lamps); _i++)
        {
            var _l = lamps[_i], _s = 1.25;
            matrix_set(matrix_world, [_rx * _s, _ry * _s, 0, 0, _fx / _fl, _fy / _fl, 0, 0, 0, 0, _s, 0, _l.lx, _l.ly, _l.lz, 1]);
            vertex_submit(halo, pr_trianglelist, -1);
        }
        shader_set(sh_gl_snow);
        matrix_set(matrix_world, matrix_build_identity());
        shader_set_uniform_f(shader_get_uniform(sh_gl_snow, "u_eye"), _eye[0], _eye[1], _eye[2], time);
        shader_set_uniform_f(shader_get_uniform(sh_gl_snow, "u_right"), _rx, _ry, 0);
        shader_set_uniform_f(shader_get_uniform(sh_gl_snow, "u_up"), 0, 0, 1);
        vertex_submit(flakes, pr_trianglelist, -1);
        shader_reset();
        gpu_set_ztestenable(false);
        surface_reset_target();
        // the glow
        var _gw = _w div 4, _gh = _h div 4, _way = shader_get_uniform(sh_gl_glow, "u_way");
        canvas(1, _gw, _gh);
        canvas(2, _gw, _gh);
        gpu_set_blendenable(false);
        for (var _i = 0; _i < 3; _i++)
        {
            surface_set_target(surfaces[_i == 1 ? 2 : 1]);
            if (_i > 0) { shader_set(sh_gl_glow); shader_set_uniform_f(_way, _i == 1 ? 1.4 / _gw : 0, _i == 1 ? 0 : 1.4 / _gh, _i == 1 ? 0.55 : 0); }
            draw_surface_stretched(surfaces[_i == 0 ? 0 : (_i == 1 ? 1 : 2)], 0, 0, _gw, _gh);
            if (_i > 0) shader_reset();
            surface_reset_target();
        }
        surface_set_target(surfaces[0]);
        gpu_set_blendenable(true);
        gpu_set_blendmode_ext_sepalpha(bm_one, bm_inv_src_color, bm_zero, bm_one);
        draw_surface_stretched(surfaces[1], 0, 0, _w, _h);
        surface_reset_target();
        matrix_set(matrix_view, _old[0]);
        matrix_set(matrix_projection, _old[1]);
        matrix_set(matrix_world, _old[2]);
        gpu_pop_state();
        frames++;
        if (!film) return;
        if (frames mod (show == "quick" ? 60 : 2) == 1) surface_save(surfaces[0], $"show/{string_replace_all(string_format(frames div 2, 4, 0), " ", "0")}.png");
        if (frames >= length * 60) game_end();
    };
    static destroy = function()
    {
        gl_slot_free(lantern);
        for (var _i = 0; _i < array_length(foxes); _i++) gl_slot_free(foxes[_i].slot);
        var _parts = [snow, trees, sky, halo, flakes];
        for (var _i = 0; _i < 5; _i++) vertex_delete_buffer(_parts[_i]);
        vertex_format_delete(format);
        vertex_format_delete(flake_format);
        buffer_delete(joints);
        for (var _i = 0; _i < 3; _i++) if (surface_exists(surfaces[_i])) surface_free(surfaces[_i]);
    };
}
