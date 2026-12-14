var _d = slot.d;
gl_panel(0, 0, 330, display_get_gui_height());
gl_text(16, 14, "Animated character");
for (var _i = 0; _i < array_length(chars); _i++)
{
    if (gl_button(16, 44 + _i * 34, 296, 28, chars[_i], _i == which) && _i != which) { which = _i; load_char(); exit; }
}
var _y = 44 + array_length(chars) * 34 + 16;
if (_d != undefined)
{
    var _an = _d.info.animations;
    gl_text(16, _y, "Clips (keys 1-9):"); _y += 24;
    for (var _k = 0; _k < array_length(_an); _k++)
    {
        var _label = string(_k + 1) + ": " + (_an[_k].name != "" ? _an[_k].name : "(no name)") + "  " + string_format(_an[_k].duration, 1, 2) + " s";
        if (gl_button(16, _y, 296, 28, _label, _k == clip)) play(_k);
        _y += 34;
    }
    _y += 8;
    gl_text(16, _y, "Cross-fade " + string(round(fade * 100)) + "%   speed x" + string_format(play_speed, 1, 2), c_ltgray); _y += 20;
    gl_text(16, _y, "Z / X: slower / faster", c_ltgray); _y += 20;
    gl_text(16, _y, "C: next character", c_ltgray); _y += 20;
    gl_text(16, _y, string_replace_all(gl_model_summary(_d), ", ", "\n"), c_ltgray);
    _y += 7 * 20;
    if (_d.too_many_joints) gl_text(16, _y, "More than " + string(GL_MAX_JOINTS) + " joints: drawn unskinned", c_orange);
}
else gl_text(16, _y, slot.failed ? "Failed: " + slot.error : "Loading...");
if (shot != "")
{
    if (!gl_screenshot(shot)) exit;
    shot = "";
    if (which > 0 || frames >= 80 || slot.failed)
    {
        if (which + 1 < array_length(chars)) { which++; load_char(); }
        else gl_autotest_next();
    }
}
