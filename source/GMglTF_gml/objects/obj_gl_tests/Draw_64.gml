draw_clear(make_colour_rgb(24, 26, 32));
var _h = display_get_gui_height();
gl_text(20, 14, "Self-test: " + (done ? global.gl_result + "  (" + string(checks.passed) + " passed, " + string(checks.failed) + " failed)" : "running..."),
        done ? (checks.failed == 0 ? c_lime : c_red) : c_white);
gl_text(20, 36, "Log: " + game_save_id + "gmgltf_autotest_log.txt   (wheel to scroll)", c_gray);
var _lines = checks.lines;
var _per_col = floor((_h - 70) / 18);
var _start = min(scroll, max(array_length(_lines) - _per_col * 3, 0));
for (var _i = _start; _i < array_length(_lines); _i++)
{
    var _k = _i - _start;
    var _col = _k div _per_col;
    if (_col >= 3) break;
    var _l = _lines[_i];
    gl_text(20 + _col * 420, 62 + (_k mod _per_col) * 18, string_copy(_l.text, 1, 60), _l.good ? c_ltgray : c_red);
}
if (global.gl_autotest && done)
{
    if (!gl_screenshot("tests")) exit;
    gl_autotest_next();
}
