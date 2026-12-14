draw_clear(make_colour_rgb(30, 33, 40));
cam.apply();
var _d = slot.d;
var _grid = 1;
if (_d != undefined)
{
    var _b = _d.info.bounds;
    var _ext = max(_b.bmax[0] - _b.bmin[0], _b.bmax[1] - _b.bmin[1], _b.bmax[2] - _b.bmin[2]);
    _grid = power(10, floor(log10(max(_ext, 0.0001))) - 1);
}
gl_draw_grid(_grid);
// stand the model on the grid
if (_d != undefined) _d.draw(matrix_build(0, 0, -_d.info.bounds.bmin[2], 0, 0, 0, 1, 1, 1), textures);
