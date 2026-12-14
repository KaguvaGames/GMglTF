var _d = slot.d;
gl_panel(0, 0, 330, display_get_gui_height());
gl_text(16, 14, "Model viewer");
for (var _i = 0; _i < array_length(names); _i++)
{
    if (gl_button(16, 44 + _i * 34, 296, 28, names[_i], _i == index) && _i != index)
    {
        index = _i;
        load_model();
        exit;
    }
}
var _y = 44 + array_length(names) * 34 + 10;
gl_text(16, _y, "N / P: next / previous model", c_ltgray);
gl_text(16, _y + 20, "A: next animation   T: textures " + (textures ? "on" : "off"), c_ltgray);
gl_text(16, _y + 40, "Drag / wheel / arrows: orbit", c_ltgray);
var _info = "";
if (slot.failed) _info = "Failed: " + slot.error;
else if (_d == undefined) _info = "Loading...";
else
{
    var _i = _d.info;
    _info = string_upper(_i.format) + "  " + gl_model_summary(_d);
    var _na = array_length(_i.animations);
    if (_na > 0) _info += "\nAnimation " + string(anim) + ": " + _i.animations[anim].name + " (" + string_format(_i.animations[anim].duration, 1, 2) + " s)";
    if (_d.too_many_joints) _info += "\nA skin has more than " + string(GL_MAX_JOINTS) + " joints: drawn unskinned";
    for (var _w = 0; _w < min(array_length(_i.warnings), 3); _w++) _info += "\nWarning: " + _i.warnings[_w];
}
gl_text(350, display_get_gui_height() - 30 - string_height(_info), _info);
if (auto_shot == 1)
{
    var _tag = string_replace_all(string_replace_all(filename_name(names[index]), ".", "_"), " ", "_");
    if (!gl_screenshot("viewer_" + _tag)) exit;
    auto_shot = 0;
    frames = 0;
    if (index + 1 < array_length(names)) { index++; load_model(); }
    else gl_autotest_next();
}
