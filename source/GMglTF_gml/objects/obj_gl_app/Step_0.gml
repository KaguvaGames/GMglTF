// HTML5: the WebAssembly module starts a few frames after the game
if (!started && gltf_web_is_ready())
{
    started = true;
    if (global.gl_bench) { gl_bench(); if (!gltf_is_browser()) game_end(); exit; }
    if (global.gl_autotest) gl_autotest_next();
    else if (!gltf_is_browser() && environment_get_variable("GMGLTF_SHOW") != "") room_goto(string_pos("meadow", environment_get_variable("GMGLTF_SHOW")) == 1 ? rm_gl_meadow : (string_pos("vesper", environment_get_variable("GMGLTF_SHOW")) == 1 ? rm_gl_vesper : rm_gl_winter));
}
if (!global.gl_autotest && keyboard_check_pressed(vk_escape) && room != rm_gl_menu) room_goto(rm_gl_menu);
