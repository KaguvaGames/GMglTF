if (global.gl_hold) exit;
if (fast && scene.ready) { fast = false; scene.film = true; repeat (5.5 * 60) scene.step(); scene.film = false; }
scene.step();
if (global.gl_autotest && scene.ready && scene.time > 5.5) shot = true;
