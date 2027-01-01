// HTML5: the WebAssembly module starts a few frames after the game
if (!started && gltf_web_is_ready())
{
    started = true;
    if (global.gl_bench) { gl_bench(); if (!gltf_is_browser()) game_end(); exit; }
    if (global.gl_autotest) gl_autotest_next();
    else if (gl_film().name != "") room_goto(gl_film_is("meadow") ? rm_gl_meadow : (gl_film_is("vesper") ? rm_gl_vesper : (gl_film_is("herd") ? rm_gl_herd : (gl_film_is("holo") ? rm_gl_holo : (gl_film_is("shine") ? rm_gl_shine : rm_gl_winter)))));
}
if (!global.gl_autotest && keyboard_check_pressed(vk_escape) && room != rm_gl_menu) room_goto(rm_gl_menu);
