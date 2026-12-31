// GMglTF demo: a meadow whose things are all .bbmodel files (tools/make_blockbench_scene.py): a golem that sleeps, wakes up and walks away with the
// chicks behind it. golem.bbmodel has the animations "sleep", "wake", "look" and "walk"; meadow.bbmodel is a kit: each group is a thing to place.

/// A .bbmodel ready to draw: a vertex buffer for each group and picture. The poses are the callers', so many can share one
function GlBlockModel(_file) constructor
{
    model = gltf_blockbench_load(_file, GL_AXES);
    ok = model > 0;
    if (!ok) gl_log($"{_file}: {gltf_blockbench_last_error()}");
    about = gltf_blockbench_info();
    info = ok ? gltf_model_info(model) : undefined;
    items = [];
    sprites = [];
    if (ok)
    {
        for (var _i = 0; _i < gltf_image_count(model); _i++) array_push(sprites, gltf_image_sprite(model, _i));
        for (var _n = 0; _n < array_length(info.nodes); _n++)
        {
            var _mesh = info.nodes[_n].mesh;
            if (_mesh < 0) continue;
            for (var _p = 0; _p < gltf_primitive_count(model, _mesh); _p++)
            {
                var _mat = info.materials[gltf_primitive_material(model, _mesh, _p)];
                array_push(items, { node: _n, mesh: _mesh, part: _p, vb: gltf_vertex_buffer_create(model, _mesh, _p, GltfVertex.Basic, global.gl_fmt_static),
                    sprite: is_struct(_mat.base_color_texture) ? sprites[_mat.base_color_texture.image] : -1, shines: _mat.emissive[0] > 0.5 });
            }
        }
    }

    static find = function(_name) { return gltf_animation_find(model, _name); };

    static draw = function(_stage, _pose, _place, _r = 1, _g = 1, _b = 1, _shine = 1)
    {
        for (var _i = 0; _i < array_length(items); _i++)
        {
            var _t = items[_i], _tex = _t.shines ? _stage.look(_t.sprite, 0.1, 0.1, 0.1, 1, 0.1, _shine, _shine, _shine) : _stage.look(_t.sprite, _r, _g, _b, 1, 0.3);
            matrix_set(matrix_world, matrix_multiply(gltf_pose_node_matrix(_pose, _t.node), _place));
            vertex_submit(_t.vb, pr_trianglelist, _tex);
        }
    };

    /// The corners of a group and what is in it, as they stand in the file: eight numbers each: place, normal, uv
    static corners = function(_name)
    {
        var _root = gltf_node_find(model, _name), _out = [], _pose = gltf_pose_create(model);
        for (var _i = 0; _i < array_length(items); _i++)
        {
            var _t = items[_i], _up = _t.node;
            while (_up >= 0 && _up != _root) _up = info.nodes[_up].parent;
            if (_up != _root) continue;
            var _m = gltf_pose_node_matrix(_pose, _t.node), _n = gltf_primitive_vertex_count(model, _t.mesh, _t.part), _b = buffer_create(_n * 36, buffer_fixed, 1);
            gltf_primitive_write(model, _t.mesh, _t.part, GltfVertex.Basic, _b);
            for (var _v = 0; _v < _n; _v++)
            {
                var _o = _v * 36, _p = matrix_transform_vertex(_m, buffer_peek(_b, _o, buffer_f32), buffer_peek(_b, _o + 4, buffer_f32), buffer_peek(_b, _o + 8, buffer_f32)), _q = matrix_transform_vertex(_m, buffer_peek(_b, _o + 12, buffer_f32), buffer_peek(_b, _o + 16, buffer_f32), buffer_peek(_b, _o + 20, buffer_f32), 0);
                array_push(_out, _p[0], _p[1], _p[2], _q[0], _q[1], _q[2], buffer_peek(_b, _o + 28, buffer_f32), buffer_peek(_b, _o + 32, buffer_f32));
            }
            buffer_delete(_b);
        }
        gltf_pose_destroy(_pose);
        return _out;
    };

    static destroy = function()
    {
        for (var _i = 0; _i < array_length(items); _i++) vertex_delete_buffer(items[_i].vb);
        for (var _i = 0; _i < array_length(sprites); _i++) if (sprite_exists(sprites[_i])) sprite_delete(sprites[_i]);
        if (ok) gltf_destroy(model);
        ok = false;
    };
}

#macro GL_MEADOW_PACE 1.171875 // the golem's: 30 / 16 for each round of 1.6 s

function GlMeadow() constructor
{
    var _start = get_timer();
    stage = new GlStage();
    film = !gltf_is_browser() && string_pos("meadow", environment_get_variable("GMGLTF_SHOW")) == 1;
    quick = film && environment_get_variable("GMGLTF_SHOW") == "meadow_quick";
    time = film ? 0 : 0;
    frames = 0;
    yaw = 0;
    golem = new GlBlockModel("blockbench/golem.bbmodel");
    chick = new GlBlockModel("blockbench/chick.bbmodel");
    fly = new GlBlockModel("blockbench/butterfly.bbmodel");
    kit = new GlBlockModel("blockbench/meadow.bbmodel");
    ready = golem.ok && chick.ok && fly.ok && kit.ok;
    pose = ready ? gltf_pose_create(golem.model) : 0;
    dust = new GlDust();
    lights = new GlDust();
    place = matrix_build_identity();
    walked = 0;
    power_ = 0;
    shake = 0;
    seed = 7;
    chicks = [];
    flies = [];
    ground = -1;
    plants = -1;
    trees = -1;
    clouds = -1;
    mouse_was = 0;
    rider = undefined;
    tall_at = array_create(200 * 200, undefined);

    static chance = function() { seed = (seed * 16807) mod 2147483647; return seed / 2147483647; };
    static between = function(_a, _b) { return _a + (_b - _a) * chance(); };
    static smooth = function(_a, _b, _x) { _x = clamp((_x - _a) / (_b - _a), 0, 1); return _x * _x * (3 - 2 * _x); };

    /// Steps of half a block; flat where the golem sits and walks
    static land = function(_x, _y)
    {
        var _i = clamp(floor(_x) + 100, 0, 199) * 200 + clamp(floor(_y) + 100, 0, 199);
        if (tall_at[_i] == undefined) tall_at[_i] = __land(floor(_x) + 0.5, floor(_y) + 0.5);
        return tall_at[_i];
    };
    static __land = function(_x, _y)
    {
        var _way = 3.0 * dsin(_y * 5) * smooth(4, 14, _y), _off = abs(_x - _way * 0.4), _r = min(point_distance(0, 0, _x, _y), _off + 2.5 * smooth(20, 34, _y) + 2);
        var _h = max(0, _r - 7.5) * 0.17 + 0.5 * dsin(_x * 23 + _y * 9) + 0.5 * dcos(_y * 19 - _x * 7) + 0.4;
        _h *= smooth(6.0, 10, _r);
        _h += 5.5 * smooth(15, 42, abs(_x)) + 3.5 * smooth(-14, -40, _y);
        return floor(_h * 2) / 2;
    };

    static put = function(_b, _corners, _x, _y, _z, _turn, _size, _sway, _tint, _up)
    {
        var _c = dcos(_turn) * _size, _s = dsin(_turn) * _size, _n = array_length(_corners);
        for (var _i = 0; _i < _n; _i += 8)
        {
            var _px = _corners[_i], _py = _corners[_i + 1], _pz = _corners[_i + 2], _nx = _corners[_i + 3], _ny = _corners[_i + 4];
            vertex_position_3d(_b, _x + _px * _c - _py * _s, _y + _px * _s + _py * _c, _z + _pz * _size);
            if (_up) vertex_normal(_b, 0, 0, 1); else vertex_normal(_b, (_nx * _c - _ny * _s) / _size, (_nx * _s + _ny * _c) / _size, _corners[_i + 5]);
            vertex_colour(_b, make_colour_rgb(255 * clamp(_pz * _sway, 0, 1), 255 * clamp(_up ? 0.45 + _pz * 0.9 : 0.55 + _pz * 0.5, 0, 1), _tint), 1);
            vertex_texcoord(_b, _corners[_i + 6], _corners[_i + 7]);
        }
    };

    static build = function()
    {
        var _things = {}, _names = ["tree_0", "tree_1", "tree_2", "grass_0", "grass_1", "grass_2", "flower_0", "flower_1", "flower_2", "flower_3", "rock_0", "rock_1", "rock_2", "mushroom", "log", "ground"];
        for (var _i = 0; _i < array_length(_names); _i++) _things[$ _names[_i]] = kit.corners(_names[_i]);
        // where the tiles of grass and soil are in the picture
        var _g = _things.ground, _rect = [[1, 1, 0, 0], [1, 1, 0, 0]];
        for (var _i = 0; _i < array_length(_g); _i += 8)
        {
            var _r = _rect[_g[_i + 5] > 0.5 ? 0 : 1];
            _r[0] = min(_r[0], _g[_i + 6]); _r[1] = min(_r[1], _g[_i + 7]);
            _r[2] = max(_r[2], _g[_i + 6]); _r[3] = max(_r[3], _g[_i + 7]);
        }
        var _b = vertex_create_buffer(), _x1 = -44, _x2 = 44, _y1 = -40, _y2 = 44;
        vertex_begin(_b, global.gl_fmt_static);
        var _face = function(_b, _p, _nx, _ny, _nz, _u1, _v1, _u2, _v2, _dark, _tint)
        {
            static _order = [0, 1, 2, 0, 2, 3];
            for (var _i = 0; _i < 6; _i++)
            {
                var _k = _order[_i];
                vertex_position_3d(_b, _p[_k * 3], _p[_k * 3 + 1], _p[_k * 3 + 2]);
                vertex_normal(_b, _nx, _ny, _nz);
                vertex_colour(_b, make_colour_rgb(0, 255 * (is_array(_dark) ? _dark[_k] : _dark), _tint), 1);
                vertex_texcoord(_b, _k == 1 || _k == 2 ? _u2 : _u1, _k >= 2 ? _v2 : _v1);
            }
        };
        var _su = (_rect[0][2] - _rect[0][0]) / 2, _sv = (_rect[0][3] - _rect[0][1]) / 2, _dv = _rect[1][3] - _rect[1][1], _du = (_rect[1][2] - _rect[1][0]) / 2;
        for (var _x = _x1; _x < _x2; _x++) for (var _y = _y1; _y < _y2; _y++)
        {
            var _h = land(_x + 0.5, _y + 0.5), _tint = 128 + 60 * dsin(_x * 31 + _y * 17) * dcos(_y * 13 - _x * 5) + between(-14, 14), _tu = _rect[0][0] + (_x & 1) * _su, _tv = _rect[0][1] + (_y & 1) * _sv;
            // corners beside a higher block are darker
            var _w = land(_x - 0.5, _y + 0.5) > _h, _e = land(_x + 1.5, _y + 0.5) > _h, _s = land(_x + 0.5, _y - 0.5) > _h, _n = land(_x + 0.5, _y + 1.5) > _h;
            _face(_b, [_x, _y, _h, _x + 1, _y, _h, _x + 1, _y + 1, _h, _x, _y + 1, _h], 0, 0, 1, _tu, _tv, _tu + _su, _tv + _sv, [_w || _s ? 0.62 : 1, _e || _s ? 0.62 : 1, _e || _n ? 0.62 : 1, _w || _n ? 0.62 : 1], _tint);
            for (var _k = 0; _k < 4; _k++)
            {
                static _ox = [-1, 1, 0, 0], _oy = [0, 0, -1, 1];
                var _low = land(_x + 0.5 + _ox[_k], _y + 0.5 + _oy[_k]), _uu = _rect[1][0] + (_x + _y & 1) * _du;
                if (_low >= _h) continue;
                var _ax = _k == 0 ? _x : (_k == 1 ? _x + 1 : (_k == 2 ? _x + 1 : _x)), _ay = _k == 0 ? _y : (_k == 1 ? _y + 1 : (_k == 2 ? _y : _y + 1)), _bx = _k == 0 ? _x : (_k == 1 ? _x + 1 : (_k == 2 ? _x : _x + 1)), _by = _k == 0 ? _y + 1 : (_k == 1 ? _y : (_k == 2 ? _y : _y + 1));
                _face(_b, [_ax, _ay, _h, _bx, _by, _h, _bx, _by, _low, _ax, _ay, _low], _ox[_k], _oy[_k], 0, _uu, _rect[1][1], _uu + _du, _rect[1][1] + _dv * min(1, (_h - _low) * 2), [1, 1, 0.6, 0.6], 128);
            }
        }
        vertex_end(_b);
        vertex_freeze(_b);
        ground = _b;

        _b = vertex_create_buffer();
        vertex_begin(_b, global.gl_fmt_static);
        var _many = stage.small ? 420 : 1500;
        var _name_short = false;
        for (var _i = 0; _i < _many; _i++)
        {
            var _x = between(-20, 20), _y = between(-16, 34), _near = point_distance(0, 0.6, _x, _y), _patch = dsin(_x * 27 + 40) * dcos(_y * 21), _pick = chance(), _turn = between(0, 360), _tint = between(90, 190);
            var _way = abs(_x - 1.2 * dsin(_y * 5) * smooth(4, 14, _y));
            if (_near < 2.3 || (_near < 5.4 && _y > 0.4)) { if (_near < 2.6 || _pick > 0.16) continue; _name_short = true; } else _name_short = false;
            if (_y > 0 && _way < 3.4 && _pick > 0.25) continue; // where the golem goes
            var _name = _pick < 0.62 + 0.3 * _patch ? $"grass_{floor(chance() * 3)}" : (_patch > -0.25 && _pick > 0.8 ? $"flower_{clamp(floor(dsin(_x * 11 + _y * 8) * 2 + 2), 0, 3)}" : "grass_2");
            put(_b, _things[$ _name], _x, _y, land(_x, _y), _turn, _name_short ? 0.55 : between(0.85, 1.35), 1.2, _tint, true);
        }
        vertex_end(_b);
        vertex_freeze(_b);
        plants = _b;

        _b = vertex_create_buffer();
        vertex_begin(_b, global.gl_fmt_static);
        static _fixed = [["tree_0", -8.5, -4, 1.25], ["tree_1", 8.5, -5.5, 1.35], ["tree_2", -9.5, 5, 1.05], ["tree_2", 10.5, 4, 1.15], ["tree_0", 4.5, -11, 1.4], ["tree_1", -3.5, -12, 1.2], ["tree_0", -13, 13, 1.3], ["tree_1", 12.5, 13, 1.25], ["tree_2", -11, 22, 1.2], ["tree_0", 11, 23, 1.3],
            ["rock_0", 4.6, -2.2, 1], ["rock_1", 5.6, -1.2, 1], ["rock_2", -6.4, -7.0, 1.1], ["rock_1", -4.8, 2.6, 0.9], ["mushroom", 3.6, 2.4, 0.9], ["mushroom", -4.2, -1.9, 1.1], ["mushroom", -4.4, 6.8, 0.8], ["log", -5.6, 0.6, 1.0], ["log", 6.8, 8.5, 1.1], ["rock_0", 5.8, 13.5, 1.2], ["rock_1", -5.2, 15, 1.3], ["mushroom", 5, 14.6, 1]];
        for (var _i = 0; _i < array_length(_fixed); _i++) { var _f = _fixed[_i]; put(_b, _things[$ _f[0]], _f[1], _f[2], land(_f[1], _f[2]), _i * 77, _f[3], string_pos("tree", _f[0]) ? 0.10 : 0, 90 + (_i * 53) mod 80, false); }
        for (var _i = 0; _i < 90; _i++)
        {
            var _x = between(-42, 42), _y = between(-38, 42), _kind = $"tree_{chance() < 0.16 ? 2 : (chance() < 0.4 ? 1 : 0)}", _turn = between(0, 360), _size = between(1, 1.7), _tint = between(80, 170);
            if (abs(_x) < 13 && _y > -13 || (abs(_x) < 20 && _y > 26)) continue;
            put(_b, _things[$ _kind], _x, _y, land(_x, _y), _turn, _size, 0.10, _tint, false);
        }
        vertex_end(_b);
        vertex_freeze(_b);
        trees = _b;

        // clouds: flat blocks high above
        _b = vertex_create_buffer();
        vertex_begin(_b, global.gl_fmt_static);
        for (var _i = 0; _i < 34; _i++)
        {
            var _cx = between(-260, 260), _cy = between(-300, 160), _cz = between(62, 84);
            repeat (4)
            {
                var _w = between(9, 24), _d = between(6, 14), _x = _cx + between(-14, 14), _y = _cy + between(-8, 8), _t = between(2.5, 5);
                _face(_b, [_x, _y, _cz, _x + _w, _y, _cz, _x + _w, _y + _d, _cz, _x, _y + _d, _cz], 0, 0, -1, 0, 0, 1, 1, 1, 128);
                _face(_b, [_x, _y + _d, _cz + _t, _x + _w, _y + _d, _cz + _t, _x + _w, _y + _d, _cz, _x, _y + _d, _cz], 0, 1, 0, 0, 0, 1, 1, 1, 128);
                _face(_b, [_x, _y, _cz + _t, _x, _y + _d, _cz + _t, _x, _y + _d, _cz, _x, _y, _cz], -1, 0, 0, 0, 0, 1, 1, 1, 128);
                _face(_b, [_x + _w, _y, _cz + _t, _x + _w, _y + _d, _cz + _t, _x + _w, _y + _d, _cz, _x + _w, _y, _cz], 1, 0, 0, 0, 0, 1, 1, 1, 128);
            }
        }
        vertex_end(_b);
        vertex_freeze(_b);
        clouds = _b;
    };

    static begin_again = function()
    {
        time = 0;
        walked = 0;
        chicks = [];
        seed = 99;
        static _spots = [[2.7, 2.6, 200], [-2.2, 3.3, 150], [0.6, 3.6, 190], [-3.5, 1.8, 60], [3.9, 1.0, 300], [1.7, 4.3, 230]];
        for (var _i = 0; _i < array_length(_spots); _i++)
            array_push(chicks, { x: _spots[_i][0], y: _spots[_i][1], turn: _spots[_i][2], hop: -1, phase: between(0, 2.4), pose: gltf_pose_create(chick.model), going: 0, side: [2.5, -2.4, 3.3, -3.2, 2.7, -2.6][_i], back: [2.0, 1.6, 0.6, 0.3, -0.7, -1.1][_i], size: [1, 1.1, 0.9, 1.05, 0.85, 0.95][_i] });
        rider = { pose: gltf_pose_create(chick.model) };
    };

    if (ready)
    {
        build();
        for (var _i = 0; _i < 6; _i++) array_push(flies, { pose: gltf_pose_create(fly.model), phase: between(0, 100), x: between(-4, 4), y: between(-1, 5), color: [[1, 0.62, 0.2], [0.45, 0.75, 1], [1, 0.95, 0.5], [1, 0.55, 0.75], [1, 1, 1], [0.7, 0.6, 1]][_i] });
        begin_again();
        gl_log($"meadow: 4 .bbmodel files and the scene were ready after {string_format((get_timer() - _start) / 1000, 1, 0)} ms");
    }

    static path = function(_y) { return 1.2 * dsin(_y * 5) * smooth(4, 14, _y); };

    static step = function()
    {
        if (!ready) return;
        var _dt = film ? 1 / 60 : min(delta_time / 1000000, 0.05);
        time += _dt;
        frames++;
        stage.time = time;
        if (time > 32 && !film) begin_again();
        var _wake = 3.4, _look = _wake + 5, _walk = _look + 2.6, _t = time, _g = golem;
        // the golem: one animation goes over into the next
        if (_t < _wake) gltf_pose_apply(pose, _g.find("sleep"), _t, 1, true);
        else if (_t < _look) gltf_pose_blend(pose, _g.find("sleep"), _t, _g.find("wake"), _t - _wake, smooth(0, 0.4, _t - _wake), true);
        else if (_t < _walk) gltf_pose_blend(pose, _g.find("wake"), 5, _g.find("look"), _t - _look, smooth(0, 0.4, _t - _look), true);
        else gltf_pose_blend(pose, _g.find("look"), _t - _look, _g.find("walk"), _t - _walk, smooth(0, 0.5, _t - _walk), true);
        if (_t > _walk) walked += GL_MEADOW_PACE * _dt * smooth(0.1, 0.6, _t - _walk);
        var _gy = walked, _gx = path(_gy), _dir = darctan2(path(_gy + 0.2) - path(_gy - 0.2), 0.4);
        place = matrix_build(_gx, _gy, 0, 0, 0, _dir * -1 * -1 * -1, 1, 1, 1);
        power_ = _t < _wake ? 0.12 + 0.06 * dsin(_t * 90) : 0.15 + 1.35 * smooth(_wake + 0.6, _wake + 1.2, _t);
        // steps: the ground shakes, dust
        var _beat = -1;
        if (_t > _walk + 0.2) { var _u = (_t - _walk) / 0.8; if (floor(_u) != floor(_u - _dt / 0.8)) _beat = floor(_u) & 1; }
        if (abs(_t - (_wake + 3.0)) < _dt / 2 + 0.0001) _beat = 2;
        if (_beat >= 0)
        {
            shake = _beat == 2 ? 0.05 : 0.03;
            repeat (_beat == 2 ? 46 : 16)
            {
                var _a = between(0, 360), _r = _beat == 2 ? between(1.2, 2.4) : between(0.2, 0.7), _bx = _gx + (_beat == 2 ? 0 : (_beat ? -0.6 : 0.6)), _by = _gy + (_beat == 2 ? 0.2 : 1.0), _v = between(0.5, 1.8), _s = between(0.05, 0.15);
                dust.add(_bx + dcos(_a) * _r, _by + dsin(_a) * _r, 0.06, dcos(_a) * _v, dsin(_a) * _v, between(0.4, 1.9), between(0.5, 1.1), _s, merge_colour(#8a6a48, #c9b48e, chance()), 0.9, 4.2, 0.03);
            }
        }
        // moss and soil fall while it gets up
        if (_t > _wake + 1.2 && _t < _wake + 4.6) repeat (2) dust.add(_gx + between(-1.7, 1.7), _gy + between(-1, 1.4), between(1.6, 3.6), between(-0.2, 0.2), between(-0.2, 0.2), 0, between(0.7, 1.2), between(0.05, 0.13), merge_colour(chance() < 0.6 ? #5f8a34 : #7a5c40, #9db560, chance() * 0.5), 1, 5, 0);
        shake *= power(0.9, _dt * 60);
        if (chance() < _dt * 26) { var _x = stage.target[0] + between(-7, 7), _y = stage.target[1] + between(-5, 7); lights.add(_x, _y, between(0.2, 4.5), between(-0.25, 0.25), between(-0.15, 0.3), between(-0.02, 0.18), between(3, 6), between(0.03, 0.085), #ffe9a8, between(0.35, 0.95), 0, 0); }
        dust.step(_dt);
        lights.step(_dt);

        // the chicks
        for (var _i = 0; _i < array_length(chicks); _i++)
        {
            var _c = chicks[_i], _from = _wake + 2.95 + _i * 0.05;
            if (_t < _from) { gltf_pose_apply(_c.pose, chick.find("peck"), _t + _c.phase, 1, true); continue; }
            if (_t < _from + 0.8)
            {
                gltf_pose_blend(_c.pose, chick.find("peck"), _t + _c.phase, chick.find("startle"), _t - _from, smooth(0, 0.08, _t - _from), true);
                // away from the golem, in the air
                var _a = point_direction(0, 0, _c.x, -_c.y), _k = _t - _from > 0.1 && _t - _from < 0.6 ? 2.2 : 0;
                _c.x += dcos(_a) * _k * _dt;
                _c.y += -dsin(_a) * -1 * -_k * _dt * -1 * -1;
                _c.turn += angle_difference(darctan2(-_c.x, -_c.y) * -1, _c.turn) * min(1, _dt * 8);
                continue;
            }
            var _tx = _c.x, _ty = _c.y;
            if (_t > _walk + 0.3 + _i * 0.12) { _ty = _gy + _c.back; _tx = path(_ty) + _c.side; }
            var _d = point_distance(_c.x, _c.y, _tx, _ty), _speed = clamp(_d * 1.6, 0, 2.6), _was = _c.going;
            _c.going += (clamp(_speed / 1.1, 0, 1) - _c.going) * min(1, _dt * 8);
            var _want = darctan2(-_c.x + (_t < _walk ? 0 : _gx), -_c.y + (_t < _walk ? 0 : _gy)) * -1;
            if (_d > 0.12 && _speed > 0.2)
            {
                _want = darctan2(_tx - _c.x, _ty - _c.y) * -1;
                _c.x += (_tx - _c.x) / _d * _speed * _dt;
                _c.y += (_ty - _c.y) / _d * _speed * _dt;
            }
            _c.turn += angle_difference(_want, _c.turn) * min(1, _dt * 6);
            _c.phase += _dt * (0.7 + 0.5 * _speed);
            gltf_pose_reset(_c.pose);
            gltf_pose_apply(_c.pose, chick.find("walk"), _c.phase, _c.going, true);
        }
        // one sleeps on the golem's head, and stays there
        var _jump = _wake + 1.25;
        if (_t < _jump) gltf_pose_apply(rider.pose, chick.find("doze"), _t, 1, true);
        else if (_t < _jump + 0.8) gltf_pose_blend(rider.pose, chick.find("doze"), _t, chick.find("startle"), _t - _jump, smooth(0, 0.08, _t - _jump), true);
        else { gltf_pose_reset(rider.pose); gltf_pose_apply(rider.pose, chick.find("peck"), 1.2 + ((_t - _jump) mod 1.2), 1, true); }
        for (var _i = 0; _i < array_length(flies); _i++) gltf_pose_apply(flies[_i].pose, fly.find("fly"), _t * (0.9 + _i * 0.06) + _i, 1, true);

        // the camera
        var _s = stage;
        if (film || true)
        {
            static _keys = [[0, -30, 9.6, 1.5, 0.2, 0.8, 1.5], [3.4, -20, 7.4, 1.25, 0.2, 0.8, 1.6], [6.2, -8, 7.6, 1.0, 0.1, 0.6, 1.9], [8.4, 12, 8.4, 1.2, 0, 0.3, 2.4], [10.8, 24, 7.4, 2.0, 0.2, 0.4, 2.7], [14, 32, 9.6, 2.3, 0.3, 0.8, 2.0], [19, 4, 10.6, 2.6, 0.2, 0.8, 1.9], [24, -30, 11.6, 3.0, 0, 0.6, 1.9], [32, -60, 12, 4, 0, 0, 2]];
            var _i = 0;
            while (_i < array_length(_keys) - 2 && _t > _keys[_i + 1][0]) _i++;
            var _k0 = _keys[max(0, _i - 1)], _k1 = _keys[_i], _k2 = _keys[_i + 1], _k3 = _keys[min(array_length(_keys) - 1, _i + 2)], _u = clamp((_t - _k1[0]) / (_k2[0] - _k1[0]), 0, 1), _v = array_create(7, 0);
            for (var _j = 1; _j < 7; _j++)
            {
                // the slope at a key looks at both neighbours and their times
                var _long = _k2[0] - _k1[0], _m1 = _i > 0 ? (_k2[_j] - _k0[_j]) / (_k2[0] - _k0[0]) * _long : (_k2[_j] - _k1[_j]), _m2 = (_k3[_j] - _k1[_j]) / max(0.001, _k3[0] - _k1[0]) * _long, _u2 = _u * _u, _u3 = _u2 * _u;
                _v[_j] = (2 * _u3 - 3 * _u2 + 1) * _k1[_j] + (_u3 - 2 * _u2 + _u) * _m1 + (3 * _u2 - 2 * _u3) * _k2[_j] + (_u3 - _u2) * _m2;
            }
            if (!film)
            {
                if (mouse_check_button(mb_left) && !mouse_check_button_pressed(mb_left)) yaw += (device_mouse_x_to_gui(0) - mouse_was) * 0.3;
                mouse_was = device_mouse_x_to_gui(0);
                _v[1] += yaw;
            }
            _s.target = [_gx * 0.7 + _v[4], _gy + _v[5], _v[6]];
            _s.eye = [_s.target[0] + dsin(_v[1]) * _v[2], _s.target[1] + dcos(_v[1]) * _v[2], _v[3] + shake * dsin(time * 2300)];
            _s.eye[2] = max(_s.eye[2], land(_s.eye[0], _s.eye[1]) + 0.5);
            _s.target[2] += shake * dcos(time * 2900) * 0.6;
        }
        _s.focus = [_gx, _gy + 1, 1];
        _s.lamp_at = [_gx + dsin(_dir) * 1.3, _gy + dcos(_dir) * 1.3, 2.4];
        _s.lamp = [0.04 * power_, 0.32 * power_, 0.40 * power_];
    };

    static things = function()
    {
        var _s = stage;
        gpu_set_blendenable(false);
        gpu_set_cullmode(cull_noculling);
        matrix_set(matrix_world, matrix_build_identity());
        _s.begin_things(false, true, 0);
        vertex_submit(ground, pr_trianglelist, _s.look(kit.sprites[0], 1, 1, 1, 1, 0));
        _s.begin_things(false, true, 0.55);
        vertex_submit(plants, pr_trianglelist, _s.look(kit.sprites[0], 1, 1, 1, 1, 0.5));
        _s.begin_things(false, true, 0.30);
        vertex_submit(trees, pr_trianglelist, _s.look(kit.sprites[0], 1, 1, 1, 1, 0.5));
        _s.begin_things();
        golem.draw(_s, pose, place, 1, 1, 1, power_);
        for (var _i = 0; _i < array_length(chicks); _i++)
        {
            var _c = chicks[_i];
            chick.draw(_s, _c.pose, matrix_build(_c.x, _c.y, land(_c.x, _c.y), 0, 0, _c.turn, _c.size, _c.size, _c.size), 1.05, 1, 0.95);
        }
        var _head = matrix_multiply(gltf_pose_node_matrix(pose, gltf_node_find(golem.model, "head")), place), _on = matrix_transform_vertex(_head, 0, 8 / 16, 11 / 16);
        // the rider keeps its place on the head, but stays upright
        var _rx = matrix_transform_vertex(_head, 0, 1, 0, 0);
        chick.draw(_s, rider.pose, matrix_build(_on[0], _on[1], _on[2] - 0.08, 0, 0, darctan2(_rx[0], _rx[1]) * -1, 1, 1, 1), 1.05, 1, 0.95);
        for (var _i = 0; _i < array_length(flies); _i++)
        {
            var _f = flies[_i], _a = time * 24 + _f.phase * 60, _x = _f.x * 0.6 + _s.target[0] + dcos(_a) * 2.2 + dsin(_a * 2.3) * 0.7, _y = _f.y + _s.target[1] * 0.9 + dsin(_a * 1.1) * 1.8, _z = 1.5 + 0.8 * dsin(_a * 1.7) + _i * 0.22;
            fly.draw(_s, _f.pose, matrix_build(_x, _y, _z, 12 * dsin(_a * 3), 0, _a + 90, 0.42, 0.42, 0.42), _f.color[0], _f.color[1], _f.color[2]);
        }
        if (_s.pass == 1)
        {
            matrix_set(matrix_world, matrix_build(time * 0.6, 0, 0, 0, 0, 0, 1, 1, 1));
            var _was = _s.haze;
            _s.haze = 620;
            _s.begin_things(false, true, 0.6);
            _s.look(-1, 1, 1, 1, 1, 0, 0.18, 0.2, 0.26);
            vertex_submit(clouds, pr_trianglelist, -1);
            _s.haze = _was;
        }
        matrix_set(matrix_world, matrix_build_identity());
    };

    static late = function()
    {
        gpu_set_blendmode(bm_normal);
        dust.draw(stage, 0);
        gpu_set_blendmode_ext(bm_src_alpha, bm_one);
        lights.draw(stage, 1);
    };

    static draw = function(_w, _h)
    {
        if (!ready) return;
        var _s = stage;
        _s.sun = [-0.74, -0.36, -0.44];
        var _l = point_distance_3d(0, 0, 0, _s.sun[0], _s.sun[1], _s.sun[2]);
        for (var _i = 0; _i < 3; _i++) _s.sun[_i] /= _l;
        _s.gold = [2.75, 2.05, 1.25];
        _s.low = [0.62, 0.66, 0.66];
        _s.high = [0.27, 0.35, 0.49];
        _s.haze = 92;
        _s.radius = 15;
        _s.clouds = 0;
        _s.render(_w, _h, method(self, things), method(self, late));
        if (film)
        {
            if (quick ? frames mod 60 == 1 : frames & 1) surface_save(_s.surfaces[0], $"show/{string_replace_all(string_format(frames div 2, 4, 0), " ", "0")}.png");
            if (time > 24) game_end();
        }
    };

    static destroy = function()
    {
        stage.destroy();
        golem.destroy();
        chick.destroy();
        fly.destroy();
        kit.destroy();
        if (ground != -1) { vertex_delete_buffer(ground); vertex_delete_buffer(plants); vertex_delete_buffer(trees); vertex_delete_buffer(clouds); }
    };
}
