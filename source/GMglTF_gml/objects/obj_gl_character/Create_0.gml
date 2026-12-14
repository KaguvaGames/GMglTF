/// Animated character: GPU skinning, clip switching with a cross-fade, a box attached to the head
chars = ["models/fox.glb", "models/cesium_man.glb", "models/rigged_figure.glb", "models/fbx/max7_skin.fbx"];
heads = ["b_Head_05", "Skeleton_neck_joint_2", "head", ""];
which = 0;
slot = undefined;
prop = gl_slot("models/obj/crate.obj");
cam = new GlOrbitCamera();
cam.tz = 0.6; cam.dist = 3.2; cam.pitch = 12; cam.yaw = 55;
clip = 0; clip_t = 0;      // the clip fading in
prev = -1; prev_t = 0;     // the clip fading out
fade = 1;                  // 0..1
fade_time = 0.3;
play_speed = 1;
head = -1;
frames = 0;
shot = "";
load_char = function()
{
    if (slot != undefined) gl_slot_free(slot);
    slot = gl_slot(chars[which]);
    clip = 0; clip_t = 0; prev = -1; fade = 1; head = -2;
    frames = 0;
}
play = function(_clip)
{
    if (_clip == clip) return;
    prev = clip; prev_t = clip_t;
    clip = _clip; clip_t = 0;
    fade = 0;
}
load_char();
