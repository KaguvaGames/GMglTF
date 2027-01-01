// GMglTF demo: whole materials, as the files say: four .glb models with their pictures for colour, metal and roughness, bumps and light of their
// own, in a studio. gltf_model_info names the pictures, gltf_image_sprite makes them, GltfVertex.Tangent gives what the bumps need.

function GlShine() constructor
{
    film = gl_film_is("shine");
    stage = new GlStage();
    if (film) stage.shadow_size = 4096;
    time = 0;
    yaw = 0;
    ready = false;
    format = gltf_vertex_format_create(GltfVertex.Basic | GltfVertex.Tangent);
    glow = [0.5, 0.5, 0.5];
    shows = [];
    dust = new GlDust();
    // file, size, place, how it stands, how strong its own light is, the wall's colour
    static _list = [["boom_box", 1.35, 0, 0, 2.4, [0.10, 0.42, 0.52]], ["avocado", 1.15, 2.3, 0, 0, [0.52, 0.56, 0.16]], ["water_bottle", 1.5, 4.6, 0, 1.6, [0.60, 0.26, 0.12]], ["lantern", 1.9, 6.9, 0, 5, [0.16, 0.15, 0.40]]];
    for (var _i = 0; _i < 4; _i++) array_push(shows, { slot: gl_slot($"models/{_list[_i][0]}.glb"), size: _list[_i][1], x: _list[_i][2], power: _list[_i][4], wall: _list[_i][5], parts: [], turn: 0, high: 0 });

    static build = function()
    {
        for (var _i = 0; _i < 4; _i++)
        {
            var _o = shows[_i], _d = _o.slot.d;
            for (var _n = 0; _n < array_length(_d.items); _n++)
            {
                var _it = _d.items[_n], _m = _d.info.materials[_it.material], _take = function(_d, _t) { return is_struct(_t) ? _d.image_sprite(_t.image) : -1; };
                array_push(_o.parts, { node: _it.node, vb: gltf_vertex_buffer_create(_d.model, _it.mesh, _it.prim, GltfVertex.Basic | GltfVertex.Tangent, format),
                    pictures: [_take(_d, _m.base_color_texture), _take(_d, _m.metallic_roughness_texture), _take(_d, _m.normal_texture), _take(_d, _m.emissive_texture)] });
            }
        }
        var _s = new GlShapes();
        for (var _i = 0; _i < 96; _i++) for (var _k = 0; _k < 3; _k++) { var _a = (_i + (_k == 2)) * 3.75, _q = _k == 0 ? 0 : 70; _s.point(3 + dcos(_a) * _q, dsin(_a) * _q, 0, 0, 0, 1, c_white); }
        ground = _s.done();
        _s = new GlShapes();
        _s.lathe(0, 0, 0, [0.98, 0, 1.0, 0.02, 1.0, 0.13, 0.985, 0.15, 0.95, 0.155, 0, 0.155], 72, #d8d2ca);
        _s.ring(0, 0, 0.085, 1.0, 0.012, 0.012, #d8a24c, 72, 6);
        stand = _s.done();
    };

    static step = function()
    {
        if (!ready)
        {
            for (var _i = 0; _i < 4; _i++) if (shows[_i].slot.d == undefined) return;
            build();
            ready = true;
        }
        var _dt = film ? 1 / 60 : min(delta_time / 1000000, 0.05), _s = stage;
        time += _dt;
        if (!film) yaw += gl_drag();
        _s.time = time;
        var _t = time mod 14;
        for (var _i = 0; _i < 4; _i++)
        {
            // each comes down as the camera reaches it
            var _o = shows[_i], _u = clamp((_t - (_i == 0 ? -1 : _i * 2.55 - 0.75)) / 0.95, 0, 1), _fall = _u < 0.5 ? 1 - 4 * _u * _u : (_u < 0.8 ? 0.16 * (1 - sqr((_u - 0.65) / 0.15)) : 0.035 * (1 - sqr((_u - 0.9) / 0.1)));
            _o.high = 2.6 * _fall;
            _o.turn = [-35, 211, 149, 185][_i] + time * 34 + 200 * (1 - _u) + (_i == 1 ? 71 * gl_smooth(5.5, 9.5, _t) : 0);
        }
        // the camera, and the colour of the wall, go from one to the next; then all four
        static _keys = [[0, 0.65, 2.65, 1.25, 0.05, 0.66, 36], [1.9, -0.4, 2.7, 0.98, 0.0, 0.68, 36], [3.3, 2.7, 2.35, 1.30, 2.3, 0.72, 36], [4.5, 1.9, 2.15, 1.05, 2.3, 0.70, 36], [5.8, 5.1, 2.95, 1.0, 4.6, 0.85, 36], [7.0, 4.2, 2.8, 1.3, 4.6, 0.86, 36], [8.4, 7.5, 3.6, 1.25, 6.9, 1.12, 36], [9.5, 6.5, 3.5, 1.15, 6.9, 1.12, 36], [11.4, 4.2, 6.6, 1.9, 3.45, 0.85, 42], [14, 3.0, 6.3, 1.7, 3.45, 0.85, 42]];
        var _k = gl_keys(_keys, _t), _near = clamp(_k[4] / 2.3, 0, 3), _a = shows[floor(_near)].wall, _b = shows[min(3, floor(_near) + 1)].wall, _f = gl_smooth(0.2, 0.8, frac(_near)), _all = gl_smooth(9.6, 11, _t);
        static _last = [0.34, 0.16, 0.24];
        for (var _i = 0; _i < 3; _i++) glow[_i] = lerp(lerp(_a[_i], _b[_i], _f), _last[_i], _all);
        _s.target = [_k[4], 0, _k[5]];
        var _ex = _k[1] - _k[4], _ey = _k[2];
        _s.eye = [_k[4] + _ex * dcos(yaw) - _ey * dsin(yaw), _ex * dsin(yaw) + _ey * dcos(yaw), _k[3]];
        _s.fov = _k[6];
        _s.focus = [lerp(_k[4], 3.45, _all), 0, 0.6];
        _s.radius = lerp(2.6, 6.2, _all);
    };

    static things = function()
    {
        var _s = stage, _one = matrix_build_identity();
        gpu_set_blendenable(false);
        gpu_set_cullmode(cull_noculling);
        gpu_set_texfilter(true);
        matrix_set(matrix_world, _one);
        _s.begin_things();
        _s.look(-1, 0.08 + glow[0] * 0.55, 0.08 + glow[1] * 0.55, 0.08 + glow[2] * 0.55);
        vertex_submit(ground, pr_trianglelist, -1);
        _s.look(-1, 1, 1, 1, 1, 0, 0, 0, 0, true);
        for (var _i = 0; _i < 4; _i++)
        {
            matrix_set(matrix_world, matrix_build(shows[_i].x, 0, 0, 0, 0, 0, 0.72, 0.72, 1));
            vertex_submit(stand, pr_trianglelist, -1);
        }
        if (_s.pass == 1)
        {
            var _u = function(_n) { return shader_get_uniform(sh_gl_shine, _n); }, _m = shader_get_sampler_index(sh_gl_shine, "u_map");
            shader_set(sh_gl_shine);
            shader_set_uniform_f_array(_u("u_light"), _s.light);
            shader_set_uniform_f(_u("u_eye"), _s.eye[0], _s.eye[1], _s.eye[2]);
            shader_set_uniform_f(_u("u_day"), _s.sun[0], _s.sun[1], _s.sun[2]);
            shader_set_uniform_f(_u("u_gold"), _s.gold[0] * 1.6, _s.gold[1] * 1.6, _s.gold[2] * 1.6);
            shader_set_uniform_f(_u("u_glow"), glow[0], glow[1], glow[2]);
            shader_set_uniform_f(_u("u_turn"), dcos(time * 22), dsin(time * 22), 1 / _s.shadow_size, 0);
            texture_set_stage(_m, surface_get_texture(_s.surfaces[1]));
            gpu_set_texfilter_ext(_m, false);
        }
        static _names = ["", "u_rough_map", "u_bump_map", "u_glow_map"], _rects = ["u_r0", "u_r1", "u_r2", "u_r3"];
        for (var _i = 0; _i < 4; _i++)
        {
            var _o = shows[_i], _d = _o.slot.d, _place = matrix_multiply(gl_fit(_d, _o.size, 0, 0), matrix_build(_o.x, 0, 0.155 + _o.high, 0, 0, _o.turn, 1, 1, 1));
            for (var _n = 0; _n < array_length(_o.parts); _n++)
            {
                var _p = _o.parts[_n], _tex = -1;
                matrix_set(matrix_world, matrix_multiply(gltf_pose_node_matrix(_d.pose, _p.node), _place));
                if (_s.pass == 1)
                {
                    for (var _k = 0; _k < 4; _k++)
                    {
                        var _spr = _p.pictures[_k];
                        if (_spr < 0) continue;
                        var _r = sprite_get_uvs(_spr, 0);
                        shader_set_uniform_f(_u(_rects[_k]), _r[0], _r[1], _r[2] - _r[0], _r[3] - _r[1]);
                        if (_k == 0) _tex = sprite_get_texture(_spr, 0);
                        else
                        {
                            var _at = shader_get_sampler_index(sh_gl_shine, _names[_k]);
                            texture_set_stage(_at, sprite_get_texture(_spr, 0));
                            gpu_set_texfilter_ext(_at, true);
                        }
                    }
                    shader_set_uniform_f(_u("u_has"), _p.pictures[1] >= 0, _p.pictures[2] >= 0, _p.pictures[3] >= 0, _o.power);
                }
                vertex_submit(_p.vb, pr_trianglelist, _tex);
            }
        }
        matrix_set(matrix_world, _one);
        shader_reset();
    };
    static draw = function(_w, _h)
    {
        if (!ready) return;
        var _s = stage, _l = point_distance_3d(0, 0, 0, -0.5, -0.55, -0.85);
        _s.sun = [-0.5 / _l, -0.55 / _l, -0.85 / _l];
        _s.gold = [1.15, 1.06, 0.92];
        _s.low = [glow[0] * 1.15, glow[1] * 1.15, glow[2] * 1.15];
        _s.high = [glow[0] * 0.5, glow[1] * 0.5, glow[2] * 0.5];
        _s.haze = 15;
        _s.clouds = 0;
        _s.rays = 0;
        _s.bloom = 0.35;
        _s.bloom_from = 0.85;
        _s.outside = 0.012;
        _s.render(_w, _h, method(self, things));
    };
    static destroy = function()
    {
        stage.destroy();
        for (var _i = 0; _i < 4; _i++)
        {
            for (var _n = 0; _n < array_length(shows[_i].parts); _n++) vertex_delete_buffer(shows[_i].parts[_n].vb);
            gl_slot_free(shows[_i].slot);
        }
        if (ready) { vertex_delete_buffer(ground); vertex_delete_buffer(stand); }
        vertex_format_delete(format);
        ready = false;
    };
}
