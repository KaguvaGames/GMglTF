if (global.gl_hold) exit;
var _d = slot.d;
if (_d != undefined && !framed)
{
    framed = true;
    var _b = _d.info.bounds;
    cam.frame(_b.bmin, _b.bmax);
    cam.tz -= _b.bmin[2];
    cam.yaw = 60;
    cam.pitch = 18;
}
cam.update(!gl_mouse_over_ui(0, 0, 330, display_get_gui_height()));
var _change = 0;
if (keyboard_check_pressed(ord("N")) || keyboard_check_pressed(vk_pagedown)) _change = 1;
if (keyboard_check_pressed(ord("P")) || keyboard_check_pressed(vk_pageup)) _change = -1;
if (_change != 0)
{
    index = (index + _change + array_length(names)) mod array_length(names);
    load_model();
    exit;
}
if (keyboard_check_pressed(ord("T"))) textures = !textures;
if (_d != undefined)
{
    var _na = gltf_animation_count(_d.model);
    if (keyboard_check_pressed(ord("A")) && _na > 0) { anim = (anim + 1) mod _na; t = 0; }
    t += delta_time / 1000000;
    _d.animate(_na > 0 ? anim : -1, t);
}
// autotest: a screenshot of every model
frames++;
if (global.gl_autotest && (_d != undefined || slot.failed) && frames > 20)
{
    auto_shot = 1;
}
