gl_panel(0, 0, 420, 40 + array_length(slots) * 20);
gl_text(16, 12, "Scene: " + string(array_length(slots)) + " models (drag / wheel to orbit)");
var _verts = 0;
for (var _i = 0; _i < array_length(slots); _i++)
{
    var _s = slots[_i];
    var _st = _s.failed ? "failed: " + _s.error : (_s.d == undefined ? "loading" : string(_s.d.vertices) + " vertices");
    if (_s.d != undefined) _verts += _s.d.vertices;
    gl_text(16, 36 + _i * 20, filename_name(_s.name) + "  " + _st, _s.failed ? c_orange : c_ltgray);
}
gl_text(440, 12, string(_verts) + " vertices in all", c_ltgray);
if (global.gl_autotest && frames == 90)
{
    if (!gl_screenshot("scene")) exit;
    gl_autotest_next();
}
