draw_clear(make_colour_rgb(30, 33, 40));
cam.apply();
gl_draw_grid(0.5);
var _d = slot.d;
if (_d == undefined) exit;
var _place = gl_fit(_d, 1.4, 0, 0);
_d.draw(_place);
// a box that follows the head node
var _p = prop.d;
if (_p != undefined && head >= 0)
{
    var _node = gltf_pose_node_matrix(_d.pose, head);
    // keep the head's position, ignore its scale: a 12 cm box above the head
    var _wp = matrix_multiply(_node, _place);
    var _m = matrix_multiply(gl_fit(_p, 0.12, 0, 0), matrix_build(_wp[12], _wp[13], _wp[14] + 0.06, 0, 0, current_time / 10, 1, 1, 1));
    _p.draw(_m);
}
