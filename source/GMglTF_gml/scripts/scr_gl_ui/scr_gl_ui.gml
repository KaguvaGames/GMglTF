// GMglTF demo: a few GUI helpers (text panel, buttons) and the autotest / screenshot switches.

/// Draws text with a dark shadow
function gl_text(_x, _y, _str, _col = c_white, _alpha = 1)
{
    draw_set_alpha(_alpha);
    draw_set_colour(c_black);
    draw_text(_x + 1, _y + 1, _str);
    draw_set_colour(_col);
    draw_text(_x, _y, _str);
    draw_set_alpha(1);
}

/// A dark panel behind text
function gl_panel(_x1, _y1, _x2, _y2)
{
    draw_set_alpha(0.55);
    draw_set_colour(c_black);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

/// A button in GUI space; returns true when clicked this frame
function gl_button(_x, _y, _w, _h, _label, _selected = false)
{
    var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
    var _over = point_in_rectangle(_mx, _my, _x, _y, _x + _w, _y + _h);
    draw_set_alpha(0.8);
    draw_set_colour(_selected ? make_colour_rgb(60, 120, 200) : (_over ? make_colour_rgb(70, 76, 90) : make_colour_rgb(40, 44, 52)));
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);
    draw_set_alpha(1);
    draw_set_colour(c_white);
    draw_rectangle(_x, _y, _x + _w, _y + _h, true);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text(_x + _w / 2, _y + _h / 2, _label);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    return _over && mouse_check_button_pressed(mb_left);
}

/// true when the mouse is over GUI controls (the orbit camera ignores those clicks)
function gl_mouse_over_ui(_x1, _y1, _x2, _y2)
{
    return point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _x1, _y1, _x2, _y2);
}

/// A model's info line: vertices, materials, animations
function gl_model_summary(_d)
{
    var _i = _d.info;
    return string(_d.vertices) + " vertices, " + string(array_length(_i.meshes)) + " meshes, "
         + string(array_length(_i.materials)) + " materials, " + string(array_length(_i.images)) + " images, "
         + string(array_length(_i.skins)) + " skins, " + string(array_length(_i.animations)) + " animations, "
         + string(array_length(_i.nodes)) + " nodes";
}

// HTML5: where the included files are, relative to the game's page

/// A model slot: { name, d (a GltfDrawable once loaded), failed, error }. Desktop / mobile load the included file at
/// once; HTML5 downloads it (gltf_load_async) and fills the slot a few frames later. Free with gl_slot_free.
function gl_slot(_name, _flags = GltfLoad.Default)
{
    var _s = { name: _name, d: undefined, failed: false, error: "", dead: false };
    if (!gltf_is_browser())
    {
        var _m = gltf_load_included(_name, GL_AXES, _flags);
        if (_m > 0) _s.d = new GltfDrawable(_m);
        else
        {
            _s.failed = true;
            _s.error = string(_m) + " " + gltf_last_error();
            show_debug_message("GMglTF demo: " + _name + ": " + _s.error);
        }
        return _s;
    }
    gltf_load_async(_name, GL_AXES, _flags, method(_s, function(_r)
    {
        if (_r.model <= 0) { failed = true; error = string(_r.model) + " " + _r.message; return; }
        if (dead) { gltf_destroy(_r.model); return; }
        d = new GltfDrawable(_r.model);
    }));
    return _s;
}

function gl_slot_free(_s)
{
    _s.dead = true;
    if (_s.d != undefined) _s.d.destroy();
    _s.d = undefined;
}

/// Autotest: the pages it visits, in order; then it logs the result and ends the game
function gl_autotest_next()
{
    global.gl_auto_index++;
    if (global.gl_auto_index < array_length(global.gl_auto_rooms))
    {
        room_goto(global.gl_auto_rooms[global.gl_auto_index]);
        return;
    }
    global.gl_autotest = false; // game_end() does not close an app on iOS: this ends once
    gl_log("done RESULT=" + global.gl_result);
    game_end();
}

/// Uniform scale that makes a model's largest side _size long, and the placement that stands it on the ground at x, y
function gl_fit(_d, _size, _x, _y, _rz = 0)
{
    var _b = _d.info.bounds;
    var _ext = max(_b.bmax[0] - _b.bmin[0], _b.bmax[1] - _b.bmin[1], _b.bmax[2] - _b.bmin[2], 0.0001);
    var _s = _size / _ext;
    var _cx = (_b.bmin[0] + _b.bmax[0]) / 2, _cy = (_b.bmin[1] + _b.bmax[1]) / 2;
    // centre the model on x, y and stand it on z = 0, then turn it
    var _m = matrix_build(-_cx * _s, -_cy * _s, -_b.bmin[2] * _s, 0, 0, 0, _s, _s, _s);
    return matrix_multiply(_m, matrix_build(_x, _y, 0, 0, 0, _rz, 1, 1, 1));
}

/// Autotest: saves a screenshot of the window in the save area and returns true. In a browser it stands
/// still instead (false until then: call it again next frame) while tools/web/gl_cdp.mjs takes the picture and presses F9.
function gl_screenshot(_tag)
{
    static _until = 0;
    if (gltf_is_browser())
    {
        if (_until == 0)
        {
            _until = current_time + 30000;
            global.gl_hold = true;
            gl_log("hold " + _tag);
        }
        if (current_time < _until && !keyboard_check_pressed(vk_f9)) return false;
        _until = 0;
        global.gl_hold = false;
        return true;
    }
    var _file = game_save_id + "gmgltf_autotest_" + _tag + ".png";
    screen_save(_file);
    gl_log("screenshot " + _file);
    return true;
}

/// One line to the debug output and the autotest log file (save area: gmgltf_autotest_log.txt)
function gl_log(_str)
{
    show_debug_message("GMGLTF " + _str);
    array_push(global.gl_log_lines, _str);
    var _f = file_text_open_write(game_save_id + "gmgltf_autotest_log.txt");
    if (_f < 0) return;
    for (var _i = 0; _i < array_length(global.gl_log_lines); _i++)
    {
        file_text_write_string(_f, global.gl_log_lines[_i]);
        file_text_writeln(_f);
    }
    file_text_close(_f);
}
