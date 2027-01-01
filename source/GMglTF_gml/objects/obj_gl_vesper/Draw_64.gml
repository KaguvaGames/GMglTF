if (surface_exists(scene.stage.surfaces[0])) { gpu_set_blendenable(false); draw_surface_stretched(scene.stage.surfaces[0], 0, 0, display_get_gui_width(), display_get_gui_height()); gpu_set_blendenable(true); }
if (!scene.film && !global.gl_autotest && scene.ready)
{
    if (gl_button(12, 10, 150, 42, "Her face (M)", scene.take == "moods")) scene.tapped = 1;
    if (gl_button(170, 10, 150, 42, "Ten of her (T)", scene.take == "troupe")) scene.tapped = 2;
}
if (shot && gl_screenshot("vesper")) { shot = false; gl_autotest_next(); }
