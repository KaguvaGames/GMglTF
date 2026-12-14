/// A scene of several models: each is sized and placed on the ground with gl_fit, animated ones play their first clip
// [file, size (m), x, y, turn (degrees around z)]
layout = [
    ["models/fox.glb",                 1.2,  0.0,  0.0,   0],
    ["models/cesium_man.glb",          1.6, -1.6,  0.6,  20],
    ["models/rigged_figure.glb",       1.6,  1.6,  0.8, -20],
    ["models/lantern.glb",             2.4, -2.6, -1.4,   0],
    ["models/water_bottle.glb",        0.5,  1.0, -1.2,   0],
    ["models/avocado.glb",             0.35, 1.6, -1.0,  30],
    ["models/boom_box.glb",            0.6,  2.4, -1.6, 200],
    ["models/box_animated.glb",        0.8, -0.8, -2.0,   0],
    ["models/animated_morph_cube.glb", 0.5,  0.2, -2.2,  30],
    ["models/obj/crate.obj",           0.5, -2.8,  1.6,  15],
    ["models/fbx/max7_skin.fbx",       1.2,  3.0,  1.6, -40],
    ["models/orient.glb",              1.0,  0.0,  2.4,   0],
];
slots = [];
for (var _i = 0; _i < array_length(layout); _i++) array_push(slots, gl_slot(layout[_i][0]));
cam = new GlOrbitCamera();
cam.tz = 0.5; cam.dist = 7.5; cam.pitch = 24; cam.yaw = 70;
t = 0;
frames = 0;
