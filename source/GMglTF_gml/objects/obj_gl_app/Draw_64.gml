draw_set_font(-1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
var _w = display_get_gui_width();
if (room != rm_gl_menu)
{
    var _phone = os_type == os_ios || os_type == os_android;   // no Esc key there: a button
    if (_phone)
    {
        draw_set_alpha(0.25);
        draw_roundrect(_w - 270, 4, _w - 8, 50, false);
        draw_set_alpha(1);
    }
    gl_text(_w - 260, _phone ? 18 : 10, (_phone ? "Back to menu   " : "Esc: menu   ") + string(fps) + " fps", c_ltgray);
    if (_phone && mouse_check_button_pressed(mb_left) && point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _w - 270, 0, _w, 54)) room_goto(rm_gl_menu);
}
if (!started) gl_text(20, 20, "Starting GMglTF (WebAssembly)...");
