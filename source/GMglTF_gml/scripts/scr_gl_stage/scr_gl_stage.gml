// GMglTF demo: a stage for things made of vertex buffers in GltfVertex.Basic or GltfVertex.Skinned: a camera, a sun with soft shadows, a sky, haze,
// glow and beams of light. The scenes give it a function that draws everything; it is called once for the shadows and once for the picture.

function GlStage() constructor
{
    eye = [6, 10, 4];
    target = [0, 0, 1];
    fov = 40;
    near = 0.1;
    sun = [-0.5, 0.4, -0.6];          // where its light goes
    gold = [2.4, 1.9, 1.35];          // its colour and power
    low = [0.45, 0.62, 0.85];         // the sky at the horizon
    high = [0.12, 0.26, 0.62];        // and above
    haze = 90;                        // how far one sees
    focus = [0, 0, 0];                // the middle of what has shadows
    radius = 16;                      // and how far they reach
    shadow_size = 2048;
    small = os_type == os_android || os_type == os_ios || os_browser != browser_not_a_browser;
    if (small) shadow_size = 1024;
    bloom = 0.35;
    bloom_from = 0.82;
    rays = 0.5;
    stars = 0;
    clouds = 0.8;
    lamp_at = [0, 0, -100];
    lamp = [0, 0, 0];
    outside = 0.05;                   // how far from a surface its shadow is looked up
    time = 0;
    wind = 1;
    surfaces = array_create(5, -1);
    camera = camera_create();
    light = array_create(16, 0);
    pass = 1;                         // 0: shadows, 1: the picture
    shader = -1;
    wide = 1280;
    tall = 720;
    uniforms = {};
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    vertex_format_add_texcoord();
    format = vertex_format_end();

    static picture = function(_i, _w, _h)
    {
        if (surface_exists(surfaces[_i]) && (surface_get_width(surfaces[_i]) != _w || surface_get_height(surfaces[_i]) != _h)) surface_free(surfaces[_i]);
        if (!surface_exists(surfaces[_i])) surfaces[_i] = surface_create(_w, _h);
        return surfaces[_i];
    };

    static __u = function(_name)
    {
        var _k = string(shader) + _name; // (shader_get_name gives nothing on HTML5)
        if (uniforms[$ _k] == undefined) uniforms[$ _k] = shader_get_uniform(shader, _name);
        return uniforms[$ _k];
    };

    /// The shader for what comes next. skin: with joints; plants: they move in the wind
    static begin_things = function(_skin = false, _plants = false, _through = 0)
    {
        shader = pass == 0 ? (_skin ? sh_gl_stage_skin_depth : sh_gl_stage_depth) : (_skin ? sh_gl_stage_skin : sh_gl_stage);
        shader_set(shader);
        shader_set_uniform_f_array(__u("u_light"), light);
        shader_set_uniform_f(__u("u_wind"), time, wind, outside, _plants ? 1 : 0);
        kind = [_plants ? 1 : 0, _through, 0, 0];
        if (pass == 0) return;
        shader_set_uniform_f(__u("u_eye"), eye[0], eye[1], eye[2]);
        shader_set_uniform_f(__u("u_day"), sun[0], sun[1], sun[2]);
        shader_set_uniform_f(__u("u_gold"), gold[0], gold[1], gold[2]);
        shader_set_uniform_f(__u("u_low"), low[0], low[1], low[2]);
        shader_set_uniform_f(__u("u_high"), high[0], high[1], high[2]);
        shader_set_uniform_f(__u("u_more"), 0, small ? 0 : 1, 1 / shadow_size, 1 / haze);
        shader_set_uniform_f(__u("u_lamp_at"), lamp_at[0], lamp_at[1], lamp_at[2]);
        shader_set_uniform_f(__u("u_lamp"), lamp[0], lamp[1], lamp[2]);
        var _map = shader_get_sampler_index(shader, "u_map");
        texture_set_stage(_map, surface_get_texture(surfaces[1]));
        gpu_set_texfilter_ext(_map, false);
    };

    /// The look of what comes next. sprite: -1 = no picture. colors: the corners' colours count
    static look = function(_sprite, _r = 1, _g = 1, _b = 1, _a = 1, _cut = 0, _er = 0, _eg = 0, _eb = 0, _colors = false)
    {
        var _has = _sprite >= 0 && sprite_exists(_sprite), _uv = _has ? sprite_get_uvs(_sprite, 0) : [0, 0, 1, 1];
        shader_set_uniform_f(__u("u_rect"), _uv[0], _uv[1], _uv[2] - _uv[0], _uv[3] - _uv[1]);
        shader_set_uniform_f(__u("u_shine"), _er, _eg, _eb, _cut);
        shader_set_uniform_f(__u("u_kind"), kind[0], kind[1], _has ? 0 : 1, _colors ? 1 : 0);
        if (pass == 1) shader_set_uniform_f(__u("u_tint"), _r, _g, _b, _a);
        return _has ? sprite_get_texture(_sprite, 0) : -1;
    };

    /// A flat piece of four corners in the 3D world
    static quad = function(_p, _color, _alpha)
    {
        var _v = vertex_create_buffer();
        static _order = [0, 1, 2, 0, 2, 3];
        vertex_begin(_v, format);
        for (var _i = 0; _i < 6; _i++)
        {
            var _k = _order[_i];
            vertex_position_3d(_v, _p[_k][0], _p[_k][1], _p[_k][2]);
            vertex_colour(_v, _color, _alpha);
            vertex_texcoord(_v, _k == 1 || _k == 2, _k >= 2);
        }
        vertex_end(_v);
        vertex_submit(_v, pr_trianglelist, -1);
        vertex_delete_buffer(_v);
    };

    static __shadows = function(_draw)
    {
        var _view = matrix_build_lookat(0, 0, 0, sun[0], sun[1], sun[2], 0, 0, 1), _p = matrix_transform_vertex(_view, focus[0], focus[1], focus[2]), _pixel = radius * 2 / shadow_size;
        // whole pixels: or the shadows swim when the focus moves
        _view[12] -= round(_p[0] / _pixel) * _pixel;
        _view[13] -= round(_p[1] / _pixel) * _pixel;
        _view[14] -= _p[2] - radius * 2;
        var _s = 0.5 / radius, _d = 0.25 / radius; // GameMaker turns a surface the same way in Direct3D and OpenGL
        for (var _i = 0; _i < 4; _i++)
        {
            light[_i * 4] = _view[_i * 4] * _s + (_i == 3 ? 0.5 : 0);
            light[_i * 4 + 1] = _view[_i * 4 + 1] * _s + (_i == 3 ? 0.5 : 0);
            light[_i * 4 + 2] = _view[_i * 4 + 2] * _d;
            light[_i * 4 + 3] = _i == 3;
        }
        pass = 0;
        surface_set_target(picture(1, shadow_size, shadow_size));
        draw_clear_alpha(c_white, 1);
        camera_set_view_mat(camera, _view);
        camera_set_proj_mat(camera, matrix_build_projection_ortho(radius * 2, radius * 2, 0.1, radius * 4));
        camera_apply(camera);
        gpu_set_blendenable(false);
        gpu_set_cullmode(cull_noculling);
        _draw();
        shader_reset();
        matrix_set(matrix_world, matrix_build_identity());
        surface_reset_target();
        pass = 1;
    };

    /// Draws everything. The picture is in surfaces[0]. late: after the solid things, for lights and dust (its blending is up to it)
    static render = function(_w, _h, _draw, _late = undefined)
    {
        wide = _w;
        tall = _h;
        gpu_push_state();
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        gpu_set_texfilter(false);
        gpu_set_texrepeat(false);
        __shadows(_draw);
        surface_set_target(picture(0, wide, tall));
        draw_clear(c_black);
        var _aspect = wide / tall, _view = matrix_build_lookat(eye[0], eye[1], eye[2], target[0], target[1], target[2], 0, 0, 1), _proj = matrix_build_projection_perspective_fov(-fov, -_aspect, near, 900);
        camera_set_view_mat(camera, _view);
        camera_set_proj_mat(camera, _proj);
        camera_apply(camera);
        // the sky: a wall far away that fills the picture
        var _ax = target[0] - eye[0], _ay = target[1] - eye[1], _az = target[2] - eye[2], _l = point_distance_3d(0, 0, 0, _ax, _ay, _az);
        _ax /= _l; _ay /= _l; _az /= _l;
        var _rl = max(0.0001, point_distance(0, 0, _ax, _ay)), _rx = -_ay / _rl, _ry = _ax / _rl, _ux = -_az * _ry, _uy = _az * _rx, _uz = _ax * _ry - _ay * _rx, _corners = [];
        var _hh = 800 * dtan(fov / 2) * 1.15, _ww = _hh * _aspect;
        for (var _i = 0; _i < 4; _i++)
        {
            var _a = _i == 1 || _i == 2 ? 1 : -1, _b = _i >= 2 ? 1 : -1;
            array_push(_corners, [eye[0] + _ax * 800 + _rx * _a * _ww + _ux * _b * _hh, eye[1] + _ay * 800 + _ry * _a * _ww + _uy * _b * _hh, eye[2] + _az * 800 + _uz * _b * _hh]);
        }
        gpu_set_ztestenable(false);
        gpu_set_zwriteenable(false);
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
        shader = sh_gl_stage_sky;
        shader_set(shader);
        shader_set_uniform_f(__u("u_eye"), eye[0], eye[1], eye[2]);
        shader_set_uniform_f(__u("u_day"), sun[0], sun[1], sun[2]);
        shader_set_uniform_f(__u("u_gold"), gold[0], gold[1], gold[2]);
        shader_set_uniform_f(__u("u_low"), low[0], low[1], low[2]);
        shader_set_uniform_f(__u("u_high"), high[0], high[1], high[2]);
        shader_set_uniform_f(__u("u_more"), stars, time, clouds, 0);
        quad(_corners, c_white, 1);
        shader_reset();
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        _draw();
        shader_reset();
        matrix_set(matrix_world, matrix_build_identity());
        if (_late != undefined)
        {
            gpu_set_blendenable(true);
            gpu_set_zwriteenable(false);
            gpu_set_cullmode(cull_noculling);
            _late();
            shader_reset();
            gpu_set_blendmode(bm_normal);
        }
        surface_reset_target();
        // where the sun is in the picture
        var _vp = matrix_multiply(_view, _proj), _px = -sun[0], _py = -sun[1], _pz = -sun[2], _cw = _px * _vp[3] + _py * _vp[7] + _pz * _vp[11];
        var _sx = (_px * _vp[0] + _py * _vp[4] + _pz * _vp[8]) / (abs(_cw) < 0.0001 ? 0.0001 : _cw) * 0.5 + 0.5, _sy = 0.5 - (_px * _vp[1] + _py * _vp[5] + _pz * _vp[9]) / (abs(_cw) < 0.0001 ? 0.0001 : _cw) * 0.5;
        __finish(_sx, _sy, _cw > 0);
        gpu_pop_state();
    };

    static __finish = function(_sx, _sy, _ahead)
    {
        var _w = wide div 4, _h = tall div 4;
        gpu_set_ztestenable(false);
        gpu_set_zwriteenable(false);
        gpu_set_cullmode(cull_noculling);
        gpu_set_texfilter(true);
        gpu_set_blendenable(false);
        if (bloom > 0) for (var _i = 0; _i < 2; _i++)
        {
            surface_set_target(picture(2 + _i, _w, _h));
            shader = sh_gl_stage_blur;
            shader_set(shader);
            shader_set_uniform_f(__u("u_step"), _i ? 0 : 1 / _w, _i ? 1 / _h : 0, _i ? 0 : bloom_from, 0);
            draw_surface_stretched(_i ? surfaces[2] : surfaces[0], 0, 0, _w, _h);
            shader_reset();
            surface_reset_target();
        }
        var _rays = _ahead && rays > 0 && !small;
        if (_rays)
        {
            surface_set_target(picture(4, _w, _h));
            shader = sh_gl_stage_rays;
            shader_set(shader);
            shader_set_uniform_f(__u("u_sun"), _sx, _sy, 0.70, 0.85);
            draw_surface_stretched(surfaces[0], 0, 0, _w, _h);
            shader_reset();
            surface_reset_target();
        }
        gpu_set_blendenable(true);
        surface_set_target(surfaces[0]);
        gpu_set_blendmode_ext(bm_one, bm_inv_src_colour); // light adds up without burning out
        if (bloom > 0) draw_surface_stretched_ext(surfaces[3], 0, 0, wide, tall, merge_colour(c_black, c_white, bloom), 1);
        if (_rays) draw_surface_stretched_ext(surfaces[4], 0, 0, wide, tall, merge_colour(c_black, c_white, rays), 1);
        gpu_set_blendmode(bm_normal);
        surface_reset_target();
    };

    static destroy = function()
    {
        for (var _i = 0; _i < array_length(surfaces); _i++) if (surface_exists(surfaces[_i])) surface_free(surfaces[_i]);
        camera_destroy(camera);
        vertex_format_delete(format);
    };
}

/// Little squares and lights that fly: { x, y, z, vx, vy, vz, life, age, size, color, alpha, fall, drag }
function GlDust() constructor
{
    parts = [];
    static add = function(_x, _y, _z, _vx, _vy, _vz, _life, _size, _color, _alpha = 1, _fall = 0, _drag = 0)
    {
        array_push(parts, { x: _x, y: _y, z: _z, vx: _vx, vy: _vy, vz: _vz, life: _life, age: 0, size: _size, color: _color, alpha: _alpha, fall: _fall, drag: _drag });
    };
    static step = function(_dt)
    {
        for (var _i = array_length(parts) - 1; _i >= 0; _i--)
        {
            var _p = parts[_i];
            _p.age += _dt;
            if (_p.age > _p.life) { array_delete(parts, _i, 1); continue; }
            _p.vz -= _p.fall * _dt;
            var _k = power(max(0, 1 - _p.drag), _dt * 60);
            _p.vx *= _k; _p.vy *= _k; _p.vz *= _k;
            _p.x += _p.vx * _dt; _p.y += _p.vy * _dt; _p.z += _p.vz * _dt;
        }
    };
    static draw = function(_stage, _round)
    {
        var _n = array_length(parts);
        if (_n == 0) return;
        var _t = _stage.target, _e = _stage.eye, _dx = _t[0] - _e[0], _dy = _t[1] - _e[1], _dz = _t[2] - _e[2], _l = point_distance_3d(0, 0, 0, _dx, _dy, _dz);
        _dx /= _l; _dy /= _l; _dz /= _l;
        var _q = max(0.0001, point_distance(0, 0, _dx, _dy)), _rx = -_dy / _q, _ry = _dx / _q, _ux = -_dz * _ry, _uy = _dz * _rx, _uz = _dx * _ry - _dy * _rx, _v = vertex_create_buffer();
        static _cx = [-1, 1, 1, -1, 1, -1], _cy = [-1, -1, 1, -1, 1, 1];
        vertex_begin(_v, _stage.format);
        for (var _i = 0; _i < _n; _i++)
        {
            var _p = parts[_i], _k = _p.age / _p.life, _a = _p.alpha * min(1, _k * 8) * min(1, (1 - _k) * 3), _s = _p.size / 2;
            for (var _j = 0; _j < 6; _j++)
            {
                var _x = _cx[_j] * _s, _y = _cy[_j] * _s;
                vertex_position_3d(_v, _p.x + _rx * _x + _ux * _y, _p.y + _ry * _x + _uy * _y, _p.z + _uz * _y);
                vertex_colour(_v, _p.color, _a);
                vertex_texcoord(_v, _cx[_j] * 0.5 + 0.5, _cy[_j] * 0.5 + 0.5);
            }
        }
        vertex_end(_v);
        shader_set(sh_gl_stage_dot);
        shader_set_uniform_f(shader_get_uniform(sh_gl_stage_dot, "u_shape"), _round);
        vertex_submit(_v, pr_trianglelist, -1);
        shader_reset();
        vertex_delete_buffer(_v);
    };
}
