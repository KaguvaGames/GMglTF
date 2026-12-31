/// A meadow of .bbmodel files (scr_gl_meadow)
scene = new GlMeadow();
shot = false;
if (global.gl_autotest && scene.ready) { repeat (14 * 60) { scene.film = true; scene.step(); } scene.film = false; }
