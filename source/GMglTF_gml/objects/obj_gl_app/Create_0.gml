/// The demo's persistent object: draws the page header, Escape goes back to the menu, runs the autotest.
global.gl_log_lines = [];
global.gl_result = "";
global.gl_hold = false;
global.gl_autotest = environment_get_variable("GMGLTF_AUTOTEST") == "1";
// "-autotest", or index.html?autotest=1 in a browser
for (var _i = 0; _i <= parameter_count(); _i++) if (string_pos("autotest", parameter_string(_i)) > 0) global.gl_autotest = true;
// phones have no environment variables: tools/windows/gl_apk.ps1 -Autotest and tools/mac/gl_run_ios_sim.sh put this file in the app
var _said = "";
if ((os_type == os_android || os_type == os_ios) && file_exists("gmgltf_run_autotest.txt"))
{
    global.gl_autotest = true;
    var _f = file_text_open_read("gmgltf_run_autotest.txt");
    _said = file_text_read_string(_f); // "skip=winter": without that page (a simulator without a graphics card needs more than 20 minutes for it)
    file_text_close(_f);
}
// the speed benchmark (scr_gl_checks): GMGLTF_BENCH=1, "-bench", or index.html?bench=1
global.gl_bench = environment_get_variable("GMGLTF_BENCH") == "1";
for (var _i = 0; _i <= parameter_count(); _i++) if (string_pos("bench", parameter_string(_i)) > 0) global.gl_bench = true;
global.gl_auto_rooms = [rm_gl_tests, rm_gl_viewer, rm_gl_character, rm_gl_scene, rm_gl_winter, rm_gl_meadow, rm_gl_vesper, rm_gl_herd, rm_gl_holo, rm_gl_shine];
for (var _k = array_length(global.gl_auto_rooms) - 1; _k >= 0; _k--) if (_said == "skip=" + string_delete(room_get_name(global.gl_auto_rooms[_k]), 1, 6)) array_delete(global.gl_auto_rooms, _k, 1);
global.gl_auto_index = -1;
// index.html?autotest=1&from=meadow starts the autotest at that page (room rm_gl_meadow)
for (var _i = 0; _i <= parameter_count(); _i++) for (var _k = 0; _k < array_length(global.gl_auto_rooms); _k++) if (string_pos("from=" + string_delete(room_get_name(global.gl_auto_rooms[_k]), 1, 6), parameter_string(_i)) > 0) global.gl_auto_index = _k - 1;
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
