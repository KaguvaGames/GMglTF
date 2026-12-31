if (global.gl_hold) exit;
scene.step();
if (global.gl_autotest && (scene.time > 14.2 || !scene.ready)) shot = true;
