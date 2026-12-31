var _w = display_get_gui_width();
gl_text(40, 30, "GMglTF demo", c_white);
gl_text(40, 54, gltf_get_version(), c_ltgray);
gl_text(40, 78, "glTF 2.0 / GLB (cgltf), FBX / OBJ (ufbx): meshes, materials, skins, animations, morph targets", c_ltgray);
var _pages = [
    ["Model viewer", rm_gl_viewer, "Every sample model with an orbit camera"],
    ["Animated character", rm_gl_character, "GPU skinning, clip switching with cross-fades, a node attachment"],
    ["Scene", rm_gl_scene, "Several models placed together, animated"],
    ["Winter night", rm_gl_winter, "Five foxes run, walk and look around: blended clips, lanterns, snow, northern lights"],
    ["Meadow (.bbmodel)", rm_gl_meadow, "Blockbench files: a golem wakes up and walks away with the chicks"],
    ["Vesper (.vrm)", rm_gl_vesper, "A VRM character dances: moods, eyes, hair and clothes that swing"],
    ["Self-test", rm_gl_tests, "Counts, bounds, poses, FBX / OBJ, errors"],
];
for (var _i = 0; _i < array_length(_pages); _i++)
{
    var _y = 108 + _i * 56;
    if (gl_button(40, _y, 300, 50, _pages[_i][0]) && obj_gl_app.started) room_goto(_pages[_i][1]);
    gl_text(360, _y + 16, _pages[_i][2], c_ltgray);
}
gl_text(40, display_get_gui_height() - 40, "Sample models: see datafiles/models/CREDITS.txt", c_gray);
