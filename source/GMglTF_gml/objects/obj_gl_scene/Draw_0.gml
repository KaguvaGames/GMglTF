draw_clear(make_colour_rgb(30, 33, 40));
cam.apply();
gl_draw_grid(1);
for (var _i = 0; _i < array_length(slots); _i++)
{
    var _d = slots[_i].d;
    if (_d == undefined) continue;
    var _l = layout[_i];
    _d.draw(gl_fit(_d, _l[1], _l[2], _l[3], _l[4]));
}
