/// The demo's persistent object: draws the page header, Escape goes back to the menu, runs the autotest.
global.gl_log_lines = [];
global.gl_result = "";
global.gl_hold = false;
global.gl_autotest = environment_get_variable("GMGLTF_AUTOTEST") == "1";
// "-autotest", or index.html?autotest=1 in a browser
for (var _i = 0; _i <= parameter_count(); _i++) if (string_pos("autotest", parameter_string(_i)) > 0) global.gl_autotest = true;
// phones have no environment variables: tools/windows/gl_apk.ps1 -Autotest puts this file in the APK
if (os_type == os_android && file_exists("gmgltf_run_autotest.txt")) global.gl_autotest = true;
// the speed benchmark (scr_gl_checks): GMGLTF_BENCH=1, "-bench", or index.html?bench=1
global.gl_bench = environment_get_variable("GMGLTF_BENCH") == "1";
for (var _i = 0; _i <= parameter_count(); _i++) if (string_pos("bench", parameter_string(_i)) > 0) global.gl_bench = true;
global.gl_auto_rooms = [rm_gl_tests, rm_gl_viewer, rm_gl_character, rm_gl_scene, rm_gl_winter];
global.gl_auto_index = -1;
gl_render_init();
show_debug_message("GMglTF demo: " + gltf_get_version());
started = false;
// an unhandled GML error goes to the autotest log too (the runner's message box is not seen in a test run)
exception_unhandled_handler(function(_e)
{
    gl_log("GML ERROR " + string(_e.longMessage));
    gl_log("stack " + string(_e.stacktrace));
    gl_log("done RESULT=FAIL");
    return 0;
});
