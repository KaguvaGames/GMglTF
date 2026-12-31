if (surface_exists(scene.stage.surfaces[0])) { gpu_set_blendenable(false); draw_surface_stretched(scene.stage.surfaces[0], 0, 0, display_get_gui_width(), display_get_gui_height()); gpu_set_blendenable(true); }
if (shot && gl_screenshot("meadow")) { shot = false; gl_autotest_next(); }
