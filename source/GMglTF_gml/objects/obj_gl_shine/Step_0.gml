if (global.gl_hold) exit;
if (fast && scene.ready) { fast = false; scene.film = true; repeat (11.9 * 60) scene.step(); scene.film = false; }
scene.step();
if (global.gl_autotest && scene.ready && scene.time > 11.9) shot = true;
