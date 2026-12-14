if (global.gl_hold) exit;
cam.update(true);
t += global.gl_autotest ? 1 / 60 : delta_time / 1000000;
var _loading = 0;
for (var _i = 0; _i < array_length(slots); _i++)
{
    var _d = slots[_i].d;
    if (_d == undefined) { if (!slots[_i].failed) _loading++; continue; }
    _d.animate(gltf_animation_count(_d.model) > 0 ? 0 : -1, t + _i * 0.37);
}
if (_loading == 0) frames++; // the autotest takes its picture once every model is there
