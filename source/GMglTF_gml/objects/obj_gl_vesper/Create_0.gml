/// Vesper, a .vrm character, dances (scr_gl_vesper)
scene = new GlVesper();
shot = false;
if (global.gl_autotest && scene.ready) { repeat (9 * 60) { scene.film = true; scene.step(); } scene.film = false; }
