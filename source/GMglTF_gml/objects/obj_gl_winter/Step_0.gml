if (global.gl_hold) exit;
scene.step();
// autotest: when the foxes run past
if (global.gl_autotest && scene.time > 4) shot = true;
