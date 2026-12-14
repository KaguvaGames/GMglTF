if (global.gl_hold) exit;
cam.update(!gl_mouse_over_ui(0, 0, 330, display_get_gui_height()));
if (keyboard_check_pressed(ord("C"))) { which = (which + 1) mod array_length(chars); load_char(); exit; }
var _d = slot.d;
if (_d == undefined) { if (global.gl_autotest && slot.failed && shot == "") shot = "character_" + string(which) + "_failed"; exit; }
if (head == -2)
{
    head = heads[which] != "" ? gltf_node_find(_d.model, heads[which]) : -1;
    if (array_length(_d.info.skins) > 0 && head < 0)
    {
        var _j = _d.info.skins[0].joints;
        head = _j[array_length(_j) - 1];
    }
}
var _na = gltf_animation_count(_d.model);
for (var _k = 0; _k < min(_na, 9); _k++) if (keyboard_check_pressed(ord("1") + _k)) play(_k);
if (keyboard_check_pressed(vk_add) || keyboard_check_pressed(ord("X"))) play_speed = min(play_speed * 1.25, 4);
if (keyboard_check_pressed(vk_subtract) || keyboard_check_pressed(ord("Z"))) play_speed = max(play_speed / 1.25, 0.1);
var _dt = delta_time / 1000000 * play_speed;
if (global.gl_autotest) _dt = 1 / 60;
clip_t += _dt;
prev_t += _dt;
fade = min(fade + _dt / fade_time, 1);
if (_na == 0) _d.animate(-1, 0);
else if (fade < 1 && prev >= 0) _d.animate(prev, prev_t, clip, clip_t, fade);
else _d.animate(clip, clip_t);

// autotest: Fox walking, Fox half-way into Run, then each other character
frames++;
if (global.gl_autotest)
{
    if (which == 0 && frames == 30) play(min(1, _na - 1));
    if (which == 0 && frames == 70) shot = "character_fox_walk";
    if (which == 0 && frames == 71) play(min(2, _na - 1));
    if (which == 0 && frames == 80) shot = "character_fox_walk_to_run";
    if (which > 0 && frames == 40) shot = "character_" + string(which);
}
