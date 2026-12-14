/// Model viewer: one model at a time, orbit camera (drag / wheel / arrows), animations play
names = [
    "models/orient.glb", "models/fox.glb", "models/cesium_man.glb", "models/rigged_figure.glb", "models/lantern.glb",
    "models/water_bottle.glb", "models/avocado.glb", "models/boom_box.glb", "models/box_animated.glb",
    "models/animated_morph_cube.glb", "models/fox_gltf/fox.gltf", "models/obj/crate.obj",
    "models/fbx/max7_skin.fbx", "models/fbx/cube_anim.fbx",
];
index = 0;
slot = undefined;
cam = new GlOrbitCamera();
framed = false;
anim = 0;
t = 0;
textures = true;
frames = 0;
auto_shot = 0;
load_model = function()
{
    if (slot != undefined) gl_slot_free(slot);
    slot = gl_slot(names[index]);
    framed = false;
    anim = 0;
    t = 0;
}
load_model();
