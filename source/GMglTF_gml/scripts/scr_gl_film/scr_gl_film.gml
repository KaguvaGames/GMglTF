// GMglTF demo: pictures of a scene, for films. Environment variables (desktop):
//   GMGLTF_SHOW     the scene: herd, holo, shine, winter, meadow, vesper, vesper_moods or vesper_troupe
//   GMGLTF_FROM     the second at which it starts (0)          GMGLTF_SECONDS  how long (10)
//   GMGLTF_STILLS   "1,2.5": only the pictures at these seconds          GMGLTF_RAW=1: bare pixels (RGBA), several times faster than .png
// 60 pictures for each second, 1920 x 1080, drawn twice as large, in the folder gl_show of the save folder.

function gl_film()
{
    static _f = undefined;
    if (_f != undefined) return _f;
    var _get = function(_name, _or) { var _v = gltf_is_browser() || os_type == os_android || os_type == os_ios ? "" : environment_get_variable(_name); return _v == "" ? _or : _v; };
    _f = { name: _get("GMGLTF_SHOW", ""), from: real(_get("GMGLTF_FROM", "0")), seconds: real(_get("GMGLTF_SECONDS", "10")), stills: [], raw: _get("GMGLTF_RAW", "") == "1", count: 0, small: -1 };
    var _list = _get("GMGLTF_STILLS", "");
    if (_list != "") _f.stills = string_split(_list, ",");
    for (var _i = 0; _i < array_length(_f.stills); _i++) _f.stills[_i] = max(1, round(real(_f.stills[_i]) * 60));
    if (array_length(_f.stills) > 0) _f.seconds = _f.stills[array_length(_f.stills) - 1] / 60;
    return _f;
}

/// Is this scene being filmed? _name: the first part of its name
function gl_film_is(_name) { return string_pos(_name, gl_film().name) == 1; }

/// The draw event of a scene with a stage: in a film the size is fixed, and pictures are saved. _scene has draw(w, h), step(), film, and ready
function gl_film_draw(_scene, _surface)
{
    var _f = gl_film(), _w = window_get_width(), _h = window_get_height();
    if (!_scene.film)
    {
        _scene.draw(_w > 0 ? max(640, _w) : 1920, _w > 0 ? max(360, _h) : 1080);
    }
    else
    {
        if (_f.count == 0) repeat (round(_f.from * 60)) _scene.step();
        _f.count++;
        var _wanted = array_length(_f.stills) == 0 || array_contains(_f.stills, _f.count);
        if (_wanted)
        {
            _scene.draw(3840, 2160);
            if (!surface_exists(_f.small)) _f.small = surface_create(1920, 1080);
            surface_set_target(_f.small);
            draw_clear_alpha(c_black, 1);
            gpu_push_state();
            gpu_set_blendenable(false);
            gpu_set_texfilter(true);
            gpu_set_colorwriteenable(true, true, true, false);
            draw_surface_stretched(_surface(), 0, 0, 1920, 1080);
            gpu_pop_state();
            surface_reset_target();
            var _file = $"gl_show/{_f.name}_{string_replace_all(string_format(_f.count, 4, 0), " ", "0")}";
            if (!_f.raw) surface_save(_f.small, _file + ".png");
            else
            {
                var _raw = buffer_create(1920 * 1080 * 4, buffer_fixed, 1);
                buffer_get_surface(_raw, _f.small, 0);
                buffer_save(_raw, _file + ".raw");
                buffer_delete(_raw);
            }
        }
        if (_f.count >= _f.seconds * 60) game_end();
    }
}

/// Numbers that change over time: keys: [[second, a, b, ...], ...]. Goes smoothly through all of them
function gl_keys(_keys, _t)
{
    var _n = array_length(_keys), _m = array_length(_keys[0]), _i = 0, _v = array_create(_m, _t);
    while (_i < _n - 2 && _t > _keys[_i + 1][0]) _i++;
    var _k0 = _keys[max(0, _i - 1)], _k1 = _keys[_i], _k2 = _keys[_i + 1], _k3 = _keys[min(_n - 1, _i + 2)], _long = _k2[0] - _k1[0], _u = clamp((_t - _k1[0]) / _long, 0, 1), _u2 = _u * _u, _u3 = _u2 * _u;
    for (var _j = 1; _j < _m; _j++)
    {
        var _m1 = _i > 0 ? (_k2[_j] - _k0[_j]) / (_k2[0] - _k0[0]) * _long : 0, _m2 = _i < _n - 2 ? (_k3[_j] - _k1[_j]) / (_k3[0] - _k1[0]) * _long : 0;
        _v[_j] = (2 * _u3 - 3 * _u2 + 1) * _k1[_j] + (_u3 - 2 * _u2 + _u) * _m1 + (3 * _u2 - 2 * _u3) * _k2[_j] + (_u3 - _u2) * _m2;
    }
    return _v;
}
function gl_smooth(_a, _b, _x) { _x = clamp((_x - _a) / (_b - _a), 0, 1); return _x * _x * (3 - 2 * _x); }

/// A drag turns the camera of a scene: degrees to add
function gl_drag()
{
    static _was = 0;
    var _x = device_mouse_x_to_gui(0), _d = mouse_check_button(mb_left) && !mouse_check_button_pressed(mb_left) ? (_x - _was) * 0.35 : 0;
    _was = _x;
    return _d + keyboard_check(vk_right) * 1.2 - keyboard_check(vk_left) * 1.2;
}
