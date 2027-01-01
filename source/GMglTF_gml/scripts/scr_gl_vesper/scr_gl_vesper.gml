// GMglTF demo: Vesper, a .vrm character (tools/make_vrm.py), dances on a terrace above the clouds. The dance is a .vrma animation; her hair,
// scarf and skirts swing by themselves, her eyes follow a light, and all her moods are the file's expressions.

/// Vertices for the stage: shapes that turn around z, tubes and balls. Colours of the corners count
function GlShapes() constructor
{
    buffer = vertex_create_buffer();
    vertex_begin(buffer, global.gl_fmt_static);
    static point = function(_x, _y, _z, _nx, _ny, _nz, _c, _u = 0, _v = 0)
    {
        vertex_position_3d(buffer, _x, _y, _z);
        vertex_normal(buffer, _nx, _ny, _nz);
        vertex_colour(buffer, _c, 1);
        vertex_texcoord(buffer, _u, _v);
    };
    /// profile: [radius, height, ...] from the bottom upwards
    static lathe = function(_x, _y, _z, _profile, _sides, _c, _smooth = true)
    {
        static _order = [0, 1, 2, 2, 1, 3];
        for (var _p = 0; _p + 3 < array_length(_profile); _p += 2)
        {
            var _r0 = _profile[_p], _h0 = _profile[_p + 1], _r1 = _profile[_p + 2], _h1 = _profile[_p + 3], _dr = _r1 - _r0, _dh = _h1 - _h0, _l = max(0.00001, point_distance(0, 0, _dr, _dh)), _nr = _dh / _l, _nz = -_dr / _l;
            for (var _i = 0; _i < _sides; _i++) for (var _k = 0; _k < 6; _k++)
            {
                var _o = _order[_k], _a = 360 * (_i + (_o & 1)) / _sides, _r = _o < 2 ? _r0 : _r1, _n = _smooth ? _a : 360 * (_i + 0.5) / _sides;
                point(_x + dcos(_a) * _r, _y + dsin(_a) * _r, _z + (_o < 2 ? _h0 : _h1), dcos(_n) * _nr, dsin(_n) * _nr, _nz, _c, (_i + (_o & 1)) / _sides, _o < 2);
            }
        }
    };
    static ball = function(_x, _y, _z, _rx, _ry, _rz, _c, _low = undefined, _sides = 14, _rows = 9)
    {
        static _order = [0, 1, 2, 2, 1, 3];
        for (var _j = 0; _j < _rows; _j++) for (var _i = 0; _i < _sides; _i++) for (var _k = 0; _k < 6; _k++)
        {
            var _o = _order[_k], _a = 360 * (_i + (_o & 1)) / _sides, _b = -90 + 180 * (_j + (_o >> 1)) / _rows, _nx = dcos(_a) * dcos(_b), _ny = dsin(_a) * dcos(_b), _nz = dsin(_b);
            point(_x + _nx * _rx, _y + _ny * _ry, _z + _nz * _rz, _nx, _ny, _nz, _low == undefined ? _c : merge_colour(_low, _c, _nz * 0.5 + 0.5));
        }
    };
    /// A ring that lies flat around x, y
    static ring = function(_x, _y, _z, _radius, _thick, _tall, _c, _sides = 72, _round = 8, _from = 0, _to = 360)
    {
        static _order = [0, 1, 2, 2, 1, 3];
        for (var _i = 0; _i < _sides; _i++) for (var _j = 0; _j < _round; _j++) for (var _k = 0; _k < 6; _k++)
        {
            var _o = _order[_k], _a = _from + (_to - _from) * (_i + (_o & 1)) / _sides, _b = 360 * (_j + (_o >> 1)) / _round, _r = _radius + dcos(_b) * _thick;
            point(_x + dcos(_a) * _r, _y + dsin(_a) * _r, _z + dsin(_b) * _tall, dcos(_a) * dcos(_b), dsin(_a) * dcos(_b), dsin(_b), _c);
        }
    };
    static done = function() { vertex_end(buffer); vertex_freeze(buffer); return buffer; };
}

function GlVesper() constructor
{
    film = gl_film_is("vesper");
    take = film ? string_delete(gl_film().name, 1, 7) : ""; // "moods": her face, close. "troupe": nine of her
    stage = new GlStage();
    time = 0;
    frames = 0;
    yaw = 0;
    tapped = 0;
    old = false;
    hero = undefined;
    seed = 5;
    dance = gltf_vrm_load("vrm/dance.vrma");
    sparks = new GlDust();
    motes = new GlDust();
    lure = [0, 1, 1];
    pulse = 0;
    trail = [];
    shooting = [];
    place = matrix_build_identity();
    others = [];
    static _spots = [[-0.85, -0.55], [0.85, -0.55], [-1.7, -1.05], [1.7, -1.05], [0, -1.15], [-0.85, -1.65], [0.85, -1.65], [-2.5, -0.35], [2.5, -0.35]];
    for (var _i = 0; _i < array_length(_spots); _i++) array_push(others, matrix_build(_spots[_i][0], _spots[_i][1], 0, 0, 0, 0, 1, 1, 1));

    static chance = function() { seed = (seed * 16807) mod 2147483647; return seed / 2147483647; };
    static between = function(_a, _b) { return _a + (_b - _a) * chance(); };
    static smooth = function(_a, _b, _x) { _x = clamp((_x - _a) / (_b - _a), 0, 1); return _x * _x * (3 - 2 * _x); };

    static fetch = function(_old)
    {
        if (hero != undefined) hero.destroy();
        old = _old;
        hero = gltf_vrm_load(_old ? "vrm/vesper_0.vrm" : "vrm/vesper.vrm");
        if (hero == undefined) gl_log("vesper: " + gltf_vrm_last_error());
    };
    fetch(false);
    ready = hero != undefined && dance != undefined;

    // the floor: a map of the sky, painted once
    static paint = function(_lines)
    {
        var _n = 1024, _m = _n / 2, _fine = stage.small ? 1 : (film ? 4 : 2), _s = surface_create(_n * _fine, _n * _fine), _gold = _lines ? c_white : #e8bd62;
        surface_set_target(_s);
        draw_clear_alpha(_lines ? c_black : #2a3158, _lines ? 0 : 1);
        matrix_set(matrix_world, matrix_build(0, 0, 0, 0, 0, 0, _fine, _fine, 1));
        if (!_lines)
        {
            for (var _r = 0; _r < 4; _r++) for (var _i = 0; _i < 24; _i++)
            {
                var _a = 15 * _i + (_r & 1) * 7.5, _r1 = [118, 238, 352, 430][_r], _r2 = [238, 352, 430, 512][_r];
                draw_set_colour(merge_colour(#262c52, #3d4680, chance()));
                draw_primitive_begin(pr_trianglestrip);
                for (var _k = 0; _k <= 4; _k++) { var _b = _a + _k * 3.75 * 0.985; draw_vertex(_m + dcos(_b) * (_r1 + 1.5), _m + dsin(_b) * (_r1 + 1.5)); draw_vertex(_m + dcos(_b) * (_r2 - 1.5), _m + dsin(_b) * (_r2 - 1.5)); }
                draw_primitive_end();
            }
            draw_set_colour(#1c2146);
            draw_circle(_m, _m, 117, false);
        }
        draw_set_colour(_gold);
        draw_set_circle_precision(64);
        var _band = function(_m, _r, _w) { draw_primitive_begin(pr_trianglestrip); for (var _i = 0; _i <= 120; _i++) { draw_vertex(_m + dcos(_i * 3) * (_r - _w), _m + dsin(_i * 3) * (_r - _w)); draw_vertex(_m + dcos(_i * 3) * (_r + _w), _m + dsin(_i * 3) * (_r + _w)); } draw_primitive_end(); };
        _band(_m, 118, 2.5);
        _band(_m, 352, 1.8);
        _band(_m, 430, 3);
        _band(_m, 440, 1.2);
        for (var _i = 0; _i < 16; _i++) // a star in the middle
        {
            var _a = _i * 22.5, _long = _i mod 4 == 0 ? 340 : (_i mod 2 == 0 ? 230 : 112), _w = 7;
            draw_triangle(_m + dcos(_a) * _long, _m + dsin(_a) * _long, _m + dcos(_a + _w) * 60, _m + dsin(_a + _w) * 60, _m + dcos(_a - _w) * 60, _m + dsin(_a - _w) * 60, false);
        }
        draw_set_colour(_lines ? c_black : #1c2146);
        if (!_lines) draw_circle(_m, _m, 50, false);
        draw_set_colour(_gold);
        _band(_m, 50, 2);
        for (var _i = 0; _i < 72; _i++) { var _a = _i * 5, _l = _i mod 6 == 0 ? 26 : 10; draw_line_width(_m + dcos(_a) * 444, _m + dsin(_a) * 444, _m + dcos(_a) * (444 + _l), _m + dsin(_a) * (444 + _l), 2.4); }
        // constellations between the rings
        var _keep = seed;
        seed = 321;
        for (var _i = 0; _i < 8; _i++)
        {
            var _a = _i * 45 + 14, _px = undefined, _py = undefined;
            repeat (4)
            {
                var _r = between(255, 335), _x = _m + dcos(_a) * _r, _y = _m + dsin(_a) * _r;
                if (_px != undefined) draw_line_width(_px, _py, _x, _y, 1.4);
                draw_circle(_x, _y, between(3.5, 6), false);
                _px = _x; _py = _y;
                _a += between(6, 10);
            }
        }
        seed = _keep;
        draw_set_colour(c_white);
        matrix_set(matrix_world, matrix_build_identity());
        surface_reset_target();
        var _spr = sprite_create_from_surface(_s, 0, 0, _n * _fine, _n * _fine, false, false, 0, 0);
        surface_free(_s);
        return _spr;
    };
    floor_picture = -1;
    floor_lines = -1;

    static build = function()
    {
        var _s = new GlShapes(), _r = 3.4;
        static _order = [0, 1, 2];
        for (var _i = 0; _i < 72; _i++) for (var _k = 0; _k < 3; _k++) { var _a = (_i + (_k == 2)) * 5, _q = _k == 0 ? 0 : _r; _s.point(dcos(_a) * _q, dsin(_a) * _q, 0, 0, 0, 1, c_white, 0.5 + dcos(_a) * _q / _r * 0.5, 0.5 + dsin(_a) * _q / _r * 0.5); }
        ground = _s.done();
        _s = new GlShapes();
        var _white = #cfd2ee, _gold = #f2c468, _dark = #6d74ae;
        _s.lathe(0, 0, 0, [0.4, -2.6, 1.3, -1.7, 2.6, -0.75, 3.3, -0.30, 3.62, -0.16, 3.62, 0.0, 3.56, 0.05, 3.42, 0.05, 3.40, 0.0], 72, _dark);
        _s.ring(0, 0, 0.62, 3.5, 0.055, 0.035, _white, 96, 8);
        _s.ring(0, 0, 0.10, 3.5, 0.075, 0.05, _white, 96, 8);
        _s.ring(0, 0, 0.665, 3.5, 0.020, 0.014, _gold, 96, 6);
        for (var _i = 0; _i < 40; _i++) if (_i mod 5 != 0) _s.lathe(dcos(_i * 9) * 3.5, dsin(_i * 9) * 3.5, 0.1, [0.030, 0, 0.055, 0.08, 0.060, 0.14, 0.024, 0.26, 0.022, 0.34, 0.045, 0.42, 0.030, 0.50], 10, _white);
        for (var _i = 0; _i < 8; _i++) // posts with lanterns
        {
            var _x = dcos(_i * 45) * 3.5, _y = dsin(_i * 45) * 3.5;
            _s.lathe(_x, _y, 0, [0.13, 0, 0.13, 0.10, 0.09, 0.14, 0.085, 0.70, 0.13, 0.76, 0.13, 0.82, 0.05, 0.86, 0.05, 0.92, 0.10, 0.94], 12, _white);
            _s.lathe(_x, _y, 0, [0.12, 1.20, 0.14, 1.22, 0.015, 1.36, 0.012, 1.44, 0, 1.46], 12, _gold);
            for (var _k = 0; _k < 4; _k++) _s.lathe(_x + dcos(_k * 90 + 45) * 0.095, _y + dsin(_k * 90 + 45) * 0.095, 0.94, [0.010, 0, 0.010, 0.27], 6, _gold);
        }
        stone = _s.done();
        _s = new GlShapes();
        for (var _i = 0; _i < 8; _i++) _s.ball(dcos(_i * 45) * 3.5, dsin(_i * 45) * 3.5, 1.06, 0.075, 0.075, 0.10, c_white);
        _s.ball(0, 0, 0, 0.001, 0.001, 0.001, c_white, undefined, 4, 3);
        lanterns = _s.done();
        // the instrument of rings behind her
        _s = new GlShapes();
        _s.ring(0, 0, 0, 1, 0.030, 0.030, #f4c96c, 72, 8);
        for (var _i = 0; _i < 12; _i++) _s.ball(dcos(_i * 30), dsin(_i * 30), 0, 0.045, 0.045, 0.045, #ffe2a0, undefined, 8, 6);
        hoop = _s.done();
        _s = new GlShapes();
        _s.ball(0, 0, 0, 1, 1, 1, c_white, undefined, 24, 16);
        globe = _s.done();
        // the sea of clouds
        _s = new GlShapes();
        for (var _i = 0; _i < (stage.small ? 90 : 230); _i++)
        {
            var _a = between(0, 360), _d = 9 + 120 * power(chance(), 1.5), _x = dcos(_a) * _d, _y = dsin(_a) * _d, _big = 1.6 + _d * 0.085;
            repeat (3) { var _k = between(0.7, 1.3) * _big; _s.ball(_x + between(-1.5, 1.5) * _big, _y + between(-1.1, 1.1) * _big, -5.4 + between(-0.4, 0.5) * _big - _d * 0.018, _k * 1.6, _k * 1.35, _k * 0.62, #e6e2ff, #7d78b8, 14, 8); }
        }
        clouds = _s.done();
    };
    if (ready) build();
    begin_again = function() { time = 0; hero.springs_reset(); hero.expression_clear(); };

    static glow = function(_n) { return hero.bone(_n) < 0 ? [0, 0, 1] : matrix_transform_vertex(matrix_multiply(gltf_pose_node_matrix(hero.pose, hero.bone(_n)), hero.matrix(place)), 0, 0, 0); };

    static step = function()
    {
        if (!ready) return;
        var _dt = film ? 1 / 60 : min(delta_time / 1000000, 0.05), _s = stage;
        time += _dt;
        frames++;
        if (time > 20.6 && !film) begin_again();
        _s.time = time;
        var _t = min(time, 20);
        if (keyboard_check_pressed(ord("V")) && !film) { fetch(!old); if (hero == undefined) fetch(false); }
        if (!film && (keyboard_check_pressed(ord("M")) || tapped == 1)) take = take == "moods" ? "" : "moods";
        if (!film && (keyboard_check_pressed(ord("T")) || tapped == 2)) take = take == "troupe" ? "" : "troupe";
        tapped = 0;
        gltf_pose_apply(dance.pose, 0, take == "moods" ? 1.5 + 1.2 * dsin(time * 47) : _t, 1, true);
        hero.copy_pose(dance);
        // a small light that she looks at; at the end she looks into the camera
        var _a = _t * 74 + 20;
        lure = [dsin(_a) * lerp(0.42, 0.95, smooth(3, 6, _t)), 0.62 + dcos(_a * 0.7) * 0.25 + 0.3 * smooth(3, 6, _t), 1.02 + 0.16 * dsin(_a * 1.7)];
        if (take == "moods")
        {
            // one mood after another, and her eyes follow the light around her
            static _moods = [["surprised", 0.3, 1.9], ["happy", 2.2, 3.8], ["angry", 4.1, 5.6], ["sad", 5.9, 7.3], ["blinkRight", 7.7, 8.9], ["aa", 7.7, 8.9], ["happy", 8.9, 10.3]];
            var _m = time mod 10.4;
            hero.expression_clear();
            for (var _i = 0; _i < array_length(_moods); _i++)
            {
                var _v = smooth(_moods[_i][1], _moods[_i][1] + 0.22, _m) * (1 - smooth(_moods[_i][2] - 0.22, _moods[_i][2], _m));
                if (_v > 0) hero.expression_set(_moods[_i][0], _v * (_moods[_i][0] == "aa" ? 0.4 : 1));
            }
            var _blink = max(0, 1 - abs(_m - 2.05) * 11, 1 - abs(_m - 3.95) * 11, 1 - abs(_m - 5.75) * 11, 1 - abs(_m - 7.45) * 11);
            if (_blink > 0) hero.expression_set("blink", _blink);
            lure = [dsin(time * 118) * 0.15, 0.20, 0.955 + dcos(time * 118) * 0.078];
        }
        if (take != "moods" && (_t > 16.4 || (_t > 5.5 && _t < 7.5)) || (take == "moods" && time mod 10.4 > 7.5)) hero.look_at(_s.eye[0], _s.eye[1], _s.eye[2]); else hero.look_at(lure[0], lure[1], lure[2]);
        hero.wind_x = 0.10 + 0.10 * dsin(time * 53);
        hero.wind_y = -0.05 + 0.06 * dsin(time * 91);
        hero.light_x = _s.sun[0]; hero.light_y = _s.sun[1]; hero.light_z = _s.sun[2];
        hero.light_color = make_colour_rgb(255, 246, 246);
        hero.ambient_color = make_colour_rgb(84, 80, 124);
        hero.update(_dt, place);

        pulse *= power(0.94, _dt * 60);
        if (_t > 4 && _t < 15 && floor(_t * 2) != floor((_t - _dt) * 2)) pulse = 1;
        // sparks from the hands while she dances, more when she spins
        var _spin = smooth(8.3, 8.8, _t) * (1 - smooth(10, 10.5, _t)) + smooth(13.2, 13.6, _t) * (1 - smooth(14.4, 14.9, _t));
        if (take != "moods" && _t > 4 && _t < 15.2) for (var _i = 0; _i < 2; _i++)
        {
            var _h = glow(_i ? "leftMiddleDistal" : "rightMiddleDistal");
            if (take == "troupe") { var _w = floor(chance() * (array_length(others) + 1)) - 1; if (_w >= 0) { _h[0] += others[_w][12]; _h[1] += others[_w][13]; } }
            repeat (1 + round(_spin * 2)) sparks.add(_h[0] + between(-0.02, 0.02), _h[1] + between(-0.02, 0.02), _h[2] + between(-0.02, 0.02), between(-0.1, 0.1), between(-0.1, 0.1), between(-0.12, 0.08), between(0.5, 1.3), between(0.012, 0.045), choose_color(), 0.9, 0.15, 0.01);
        }
        if (_spin > 0.3 && take != "moods") repeat (3) { var _b = between(0, 360), _r = between(0.35, 0.6); sparks.add(dcos(_b) * _r, dsin(_b) * _r, 0.05, -dsin(_b) * 0.9, dcos(_b) * 0.9, between(0.3, 1.0), between(0.6, 1.4), between(0.015, 0.05), choose_color(), 0.9, 0.2, 0.012); }
        if (take != "moods") repeat (2) sparks.add(lure[0] + between(-0.01, 0.01), lure[1] + between(-0.01, 0.01), lure[2], between(-0.04, 0.04), between(-0.04, 0.04), between(-0.12, 0), between(0.4, 0.9), between(0.008, 0.025), #fff0b0, 0.8, 0, 0);
        if (chance() < _dt * 22) motes.add(between(-3.5, 3.5), between(-3.5, 3), between(-0.4, 2), between(-0.06, 0.06), between(-0.06, 0.06), between(0.04, 0.16), between(3, 6), between(0.015, 0.045), #ffdf98, between(0.3, 0.8));
        sparks.step(_dt);
        motes.step(_dt);
        if (chance() < _dt * 0.75) array_push(shooting, { x: between(-160, 160), y: -330, z: between(120, 210), vx: between(90, 150) * (chance() < 0.5 ? -1 : 1), vz: between(-60, -30), age: 0 });
        for (var _i = array_length(shooting) - 1; _i >= 0; _i--) { var _q = shooting[_i]; _q.age += _dt; _q.x += _q.vx * _dt; _q.z += _q.vz * _dt; if (_q.age > 1.1) array_delete(shooting, _i, 1); }

        // the camera: time, turn, distance, height of the eye, of what it looks at, sideways, angle
        static _keys = [[0, 13, 0.92, 0.96, 0.955, 0, 26], [2.9, 6, 0.98, 0.95, 0.945, 0, 26], [4.3, -14, 2.5, 0.88, 0.60, 0, 34], [8.2, 24, 2.6, 0.62, 0.62, 0, 34], [10.4, -8, 2.5, 0.46, 0.63, 0, 36], [13.0, -34, 2.5, 0.98, 0.61, 0, 34], [15.0, -8, 2.4, 0.90, 0.60, 0, 34], [16.6, 6, 1.7, 0.92, 0.76, 0, 32], [18.0, 11, 1.25, 0.95, 0.885, 0, 30], [20.6, 15, 1.12, 0.96, 0.90, 0, 30], [22, 16, 1.1, 0.96, 0.90, 0, 30]];
        var _i = 0;
        while (_i < array_length(_keys) - 2 && time > _keys[_i + 1][0]) _i++;
        var _k0 = _keys[max(0, _i - 1)], _k1 = _keys[_i], _k2 = _keys[_i + 1], _k3 = _keys[min(array_length(_keys) - 1, _i + 2)], _u = clamp((time - _k1[0]) / (_k2[0] - _k1[0]), 0, 1), _v = array_create(7, 0);
        for (var _j = 1; _j < 7; _j++)
        {
            var _long = _k2[0] - _k1[0], _m1 = _i > 0 ? (_k2[_j] - _k0[_j]) / (_k2[0] - _k0[0]) * _long : 0, _m2 = (_k3[_j] - _k1[_j]) / max(0.001, _k3[0] - _k1[0]) * _long, _u2 = _u * _u, _u3 = _u2 * _u;
            _v[_j] = (2 * _u3 - 3 * _u2 + 1) * _k1[_j] + (_u3 - 2 * _u2 + _u) * _m1 + (3 * _u2 - 2 * _u3) * _k2[_j] + (_u3 - _u2) * _m2;
        }
        if (!film) yaw += gl_drag();
        static _near_keys = [[0, -26, 0.68, 1.00, 0.948, 0, 26], [2.6, -6, 0.62, 0.95, 0.948, 0, 26], [5.2, 22, 0.66, 0.90, 0.948, 0, 26], [7.8, 8, 0.60, 0.97, 0.948, 0, 26], [10.4, -10, 0.66, 0.98, 0.948, 0, 26]];
        static _troupe_keys = [[0, -26, 2.5, 0.75, 0.62, 0, 42], [4.2, -24, 2.3, 0.62, 0.62, 0, 42], [7.0, 8, 2.8, 0.85, 0.58, 0, 42], [10.0, 26, 3.3, 1.45, 0.52, 0, 42], [13.0, 4, 3.2, 1.9, 0.48, 0, 44], [15.0, -12, 2.9, 1.0, 0.55, 0, 42], [20.6, 0, 2.4, 0.9, 0.62, 0, 40]];
        if (take == "moods") _v = gl_keys(_near_keys, time mod 10.4);
        if (take == "troupe") _v = gl_keys(_troupe_keys, time);
        _s.fov = _v[6];
        _s.target = [_v[5], 0, _v[4]];
        _s.eye = [dsin(_v[1] + yaw) * _v[2], dcos(_v[1] + yaw) * _v[2], _v[3]];
        _s.sun = [-0.52, -0.62, -0.58];
        _s.focus = [0, 0, 0.6];
        _s.radius = 4.4;
        _s.lamp_at = lure;
        _s.lamp = take == "moods" ? [0.05, 0.04, 0.02] : [0.30, 0.24, 0.12];
    };
    static choose_color = function() { var _k = chance() * 4; return _k < 1 ? #ffe49a : (_k < 2 ? #ffc2e2 : (_k < 3 ? #b8d4ff : #fff6d8)); };

    static things = function()
    {
        var _s = stage, _one = matrix_build_identity();
        gpu_set_blendenable(false);
        gpu_set_cullmode(cull_noculling);
        matrix_set(matrix_world, _one);
        _s.begin_things();
        gpu_set_texfilter(true);
        vertex_submit(ground, pr_trianglelist, _s.look(floor_picture, 1, 1, 1, 1, 0));
        var _g = 0.35 + 1.5 * pulse;
        if (_s.pass == 1)
        {
            matrix_set(matrix_world, matrix_build(0, 0, 0.003, 0, 0, 0, 1, 1, 1));
            vertex_submit(ground, pr_trianglelist, _s.look(floor_lines, 0.1, 0.08, 0.05, 1, 0.5, _g, _g * 0.72, _g * 0.30));
            matrix_set(matrix_world, _one);
        }
        _s.look(-1, 1, 1, 1, 1, 0, 0, 0, 0, true);
        vertex_submit(stone, pr_trianglelist, -1);
        if (_s.pass == 1)
        {
            vertex_submit(clouds, pr_trianglelist, -1);
            _s.look(-1, 1, 0.8, 0.5, 1, 0, 2.4, 1.45, 0.55);
            vertex_submit(lanterns, pr_trianglelist, -1);
        }
        // the instrument: three rings and a star inside
        var _w = matrix_build(0, -2.35, 1.55, 0, 0, 0, 1, 1, 1);
        _s.look(-1, 1.25, 1.15, 1, 1, 0, 0.05, 0.035, 0.01, true);
        for (var _i = 0; _i < 3; _i++)
        {
            var _k = 1.12 - _i * 0.2;
            matrix_set(matrix_world, matrix_multiply(matrix_build(0, 0, 0, 62 + _i * 50 + time * (14 - _i * 9), 20 + _i * 35 + time * (9 + _i * 8), time * 12, _k, _k, _k), _w));
            vertex_submit(hoop, pr_trianglelist, -1);
        }
        _s.look(-1, 1, 1, 1, 1, 0, 1.5, 1.2, 0.75);
        matrix_set(matrix_world, matrix_multiply(matrix_build(0, 0, 0, 0, 0, 0, 0.17, 0.17, 0.17), _w));
        vertex_submit(globe, pr_trianglelist, -1);
        matrix_set(matrix_world, _one);
        shader_reset();
        // and she
        if (_s.pass == 0)
        {
            _s.begin_things(true);
            _s.look(-1);
            hero.submit(place, _s.__u("u_joints"));
            shader_reset();
        }
        else hero.draw(place);
        if (take == "troupe") for (var _i = 0; _i < array_length(others); _i++) // the same character again, in other places
        {
            if (_s.pass == 1) { hero.draw(others[_i]); continue; }
            _s.begin_things(true);
            _s.look(-1);
            hero.submit(others[_i], _s.__u("u_joints"));
            shader_reset();
        }
    };

    static late = function()
    {
        var _s = stage;
        gpu_set_blendmode_ext(bm_src_alpha, bm_one);
        shader_set(sh_gl_stage_dot);
        shader_set_uniform_f(shader_get_uniform(sh_gl_stage_dot, "u_shape"), 0);
        for (var _i = 0; _i < array_length(shooting); _i++)
        {
            var _q = shooting[_i], _l = point_distance(0, 0, _q.vx, _q.vz), _dx = _q.vx / _l, _dz = _q.vz / _l, _long = 34 * min(1, _q.age * 3), _p = [_q.x - _dx * _long, _q.y, _q.z - _dz * _long], _w = 0.5, _f = sin(pi * min(1, _q.age / 1.1));
            var _v = vertex_create_buffer();
            vertex_begin(_v, _s.format);
            vertex_position_3d(_v, _p[0], _p[1], _p[2]); vertex_colour(_v, #9db8ff, 0); vertex_texcoord(_v, 0, 0);
            vertex_position_3d(_v, _q.x - _dz * _w, _q.y, _q.z + _dx * _w); vertex_colour(_v, c_white, _f); vertex_texcoord(_v, 0, 0);
            vertex_position_3d(_v, _q.x + _dz * _w, _q.y, _q.z - _dx * _w); vertex_colour(_v, c_white, _f); vertex_texcoord(_v, 0, 0);
            vertex_end(_v);
            vertex_submit(_v, pr_trianglelist, -1);
            vertex_delete_buffer(_v);
        }
        shader_reset();
        // halos: lanterns, the star in the rings, her light
        var _h = new GlDust();
        for (var _i = 0; _i < 8; _i++) _h.add(dcos(_i * 45) * 3.5, dsin(_i * 45) * 3.5, 1.06, 0, 0, 0, 1, 1.1, #ff9e48, 0.42);
        _h.add(0, -2.35, 1.55, 0, 0, 0, 1, 2.4, #ffc97a, 0.45);
        _h.add(lure[0], lure[1], lure[2], 0, 0, 0, 1, take == "moods" ? 0.055 : 0.20, #ffeeb0, 0.9);
        _h.add(lure[0], lure[1], lure[2], 0, 0, 0, 1, take == "moods" ? 0.014 : 0.05, c_white, 1);
        for (var _i = 0; _i < array_length(_h.parts); _i++) _h.parts[_i].age = 0.5;
        _h.draw(_s, 1);
        motes.draw(_s, 1);
        sparks.draw(_s, 1);
    };

    static draw = function(_w, _h)
    {
        if (!ready) return;
        if (floor_picture < 0) { floor_picture = paint(false); floor_lines = paint(true); }
        var _s = stage;
        _s.gold = [0.95, 0.98, 1.30];
        _s.low = [0.30, 0.20, 0.52];
        _s.high = [0.030, 0.045, 0.16];
        _s.haze = 95;
        _s.stars = 1;
        _s.clouds = 0;
        _s.rays = 0;
        _s.bloom = 0.60;
        _s.bloom_from = 0.72;
        _s.outside = 0.015;
        _s.render(_w, _h, method(self, things), method(self, late));
    };

    static destroy = function()
    {
        stage.destroy();
        if (hero != undefined) hero.destroy();
        if (dance != undefined) dance.destroy();
        if (ready) { vertex_delete_buffer(ground); vertex_delete_buffer(stone); vertex_delete_buffer(lanterns); vertex_delete_buffer(hoop); vertex_delete_buffer(globe); vertex_delete_buffer(clouds); }
        if (floor_picture >= 0) { sprite_delete(floor_picture); sprite_delete(floor_lines); }
        ready = false;
    };
}
