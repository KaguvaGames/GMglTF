// GMglTF demo: drawing a loaded model (GltfDrawable), the orbit camera and the ground grid.
// GltfDrawable is plain demo code on top of the extension: copy and change it for your game.
//
// Every model in the demo is loaded with GltfAxes.ZUpLeftHanded: +Z up, models face +Y, which matches
// matrix_build_lookat(.., 0, 0, 1) and GameMaker's left-handed projection. Front faces are then clockwise on screen
// (cull_counterclockwise), as for GameMaker's own 3D.

#macro GL_AXES GltfAxes.ZUpLeftHanded
#macro GL_MAX_JOINTS 64

/// Vertex formats, shaders' uniforms and the sun, once
function gl_render_init()
{
    global.gl_fmt_static = gltf_vertex_format_create(GltfVertex.Basic);
    global.gl_fmt_skinned = gltf_vertex_format_create(GltfVertex.Skinned);
    global.gl_u_static = gl_uniforms(sh_gl_static);
    global.gl_u_skinned = gl_uniforms(sh_gl_skinned);
    global.gl_u_skinned.joints = shader_get_uniform(sh_gl_skinned, "u_joints");
    global.gl_sun = [-0.35, -0.6, -0.72]; // the direction the light travels: from behind a camera at the front-right
    // grid: lines on the ground plane (z = 0)
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    global.gl_fmt_line = vertex_format_end();
    global.gl_grid = vertex_create_buffer();
    vertex_begin(global.gl_grid, global.gl_fmt_line);
    for (var _i = -10; _i <= 10; _i++)
    {
        var _c = _i == 0 ? c_gray : make_colour_rgb(70, 74, 82);
        vertex_position_3d(global.gl_grid, _i, -10, 0); vertex_colour(global.gl_grid, _c, 1);
        vertex_position_3d(global.gl_grid, _i, 10, 0); vertex_colour(global.gl_grid, _c, 1);
        vertex_position_3d(global.gl_grid, -10, _i, 0); vertex_colour(global.gl_grid, _c, 1);
        vertex_position_3d(global.gl_grid, 10, _i, 0); vertex_colour(global.gl_grid, _c, 1);
    }
    vertex_end(global.gl_grid);
    vertex_freeze(global.gl_grid);
}

function gl_uniforms(_sh)
{
    return {
        base: shader_get_uniform(_sh, "u_base"),
        emissive: shader_get_uniform(_sh, "u_emissive"),
        uvrect: shader_get_uniform(_sh, "u_uvrect"),
        emrect: shader_get_uniform(_sh, "u_emrect"),
        params2: shader_get_uniform(_sh, "u_params2"),
        emtex: shader_get_sampler_index(_sh, "u_emissive_tex"),
        params: shader_get_uniform(_sh, "u_params"),
        sun: shader_get_uniform(_sh, "u_sun"),
        up: shader_get_uniform(_sh, "u_up"),
    };
}

/// One model ready to draw: a vertex buffer per primitive instance (node x primitive), a sprite per used image,
/// a pose. Skinned primitives use sh_gl_skinned, the others sh_gl_static; morph targets are re-applied on the CPU
/// when the pose's weights change.
function GltfDrawable(_model) constructor
{
    model = _model;
    info = gltf_model_info(_model);
    pose = gltf_pose_create(_model);
    items = [];
    sprites = array_create(gltf_image_count(_model), -2); // -2 = not made yet
    joint_buf = buffer_create(GL_MAX_JOINTS * 12 * 4, buffer_fixed, 4);
    joint_floats = 0;
    skins_ready = [];
    anim = -1;
    vertices = 0;
    too_many_joints = false;

    var _nodes = info.nodes;
    for (var _n = 0; _n < array_length(_nodes); _n++)
    {
        var _mesh = _nodes[_n].mesh;
        if (_mesh < 0) continue;
        var _skin = _nodes[_n].skin;
        var _prims = info.meshes[_mesh].primitives;
        for (var _p = 0; _p < array_length(_prims); _p++)
        {
            var _pr = _prims[_p];
            if (_pr.vertex_count <= 0) continue;
            var _skinned = _skin >= 0 && _pr.has_skin;
            if (_skinned && gltf_skin_joint_count(_model, _skin) > GL_MAX_JOINTS)
            {
                too_many_joints = true;
                _skinned = false;
            }
            var _flags = _skinned ? GltfVertex.Skinned : GltfVertex.Basic;
            var _fmt = _skinned ? global.gl_fmt_skinned : global.gl_fmt_static;
            var _morph = _pr.targets > 0;
            var _vb = gltf_vertex_buffer_create(_model, _mesh, _p, _flags, _fmt, 0, _n, false, !_morph);
            if (_vb == -1) continue;
            vertices += _pr.vertex_count;
            array_push(items, { node: _n, mesh: _mesh, prim: _p, vb: _vb, flags: _flags, fmt: _fmt, skinned: _skinned, skin: _skin,
                                morph: _morph, material: _pr.material, weights_key: "" });
        }
    }

    /// The sprite of an image (made the first time)
    static image_sprite = function(_image)
    {
        if (_image < 0 || _image >= array_length(sprites)) return -1;
        if (sprites[_image] == -2) sprites[_image] = gltf_image_sprite(model, _image);
        return sprites[_image];
    }

    /// Plays one clip, or cross-fades from clip a to clip b (blend 0..1)
    static animate = function(_anim_a, _time_a, _anim_b = -1, _time_b = 0, _blend = 0)
    {
        if (_anim_a < 0) { gltf_pose_reset(pose); return; }
        gltf_pose_blend(pose, _anim_a, _time_a, _anim_b, _time_b, _blend, true);
    }

    /// Draws the model with a placement matrix (GameMaker matrix array)
    static draw = function(_placement, _textures = true)
    {
        gpu_push_state();
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        gpu_set_tex_filter(true);
        gpu_set_tex_repeat(true);
        var _skin_done = -1;
        var _shader = -1;
        for (var _i = 0; _i < array_length(items); _i++)
        {
            var _it = items[_i];
            if (_it.morph) __update_morph(_it);
            var _mat = _it.material >= 0 ? info.materials[_it.material] : undefined;
            var _u = _it.skinned ? global.gl_u_skinned : global.gl_u_static;
            var _sh = _it.skinned ? sh_gl_skinned : sh_gl_static;
            if (_sh != _shader) { shader_set(_sh); _shader = _sh; }
            if (_it.skinned)
            {
                if (_skin_done != _it.skin)
                {
                    var _bytes = gltf_pose_write_skin(pose, _it.skin, GltfMatrixLayout.Mat3x4, joint_buf, 0);
                    if (_bytes > 0) shader_set_uniform_f_buffer(global.gl_u_skinned.joints, joint_buf, 0, _bytes div 4);
                    _skin_done = _it.skin;
                }
                matrix_set(matrix_world, _placement);
            }
            else
            {
                matrix_set(matrix_world, matrix_multiply(gltf_pose_node_matrix(pose, _it.node), _placement));
            }
            // material
            var _base = [1, 1, 1, 1], _em = [0, 0, 0], _cut = 0, _unlit = 0, _metal = 0, _tex = -1, _rect = [0, 0, 1, 1];
            var _double = false, _blend = false, _emtex = -1, _emrect = [0, 0, 1, 1];
            if (is_struct(_mat))
            {
                _base = _mat.base_color;
                var _es = _mat.emissive_strength;
                _em = [_mat.emissive[0] * _es, _mat.emissive[1] * _es, _mat.emissive[2] * _es];
                _cut = _mat.alpha_mode == "MASK" ? _mat.alpha_cutoff : 0;
                _blend = _mat.alpha_mode == "BLEND";
                _unlit = _mat.unlit ? 1 : 0;
                _metal = _mat.metallic;
                _double = _mat.double_sided;
                var _et = _mat.emissive_texture;
                if (_textures && is_struct(_et) && _et.image >= 0)
                {
                    var _espr = image_sprite(_et.image);
                    if (_espr >= 0 && sprite_exists(_espr))
                    {
                        _emtex = sprite_get_texture(_espr, 0);
                        var _euvs = sprite_get_uvs(_espr, 0);
                        _emrect = [_euvs[0], _euvs[1], _euvs[2], _euvs[3]];
                    }
                }
                // an emissive map's factor without the map (textures off, an image sprite_add can't read) would paint it white
                if (is_struct(_et) && _emtex == -1) _em = [0, 0, 0];
                var _bt = _mat.base_color_texture;
                if (_textures && is_struct(_bt) && _bt.image >= 0)
                {
                    var _spr = image_sprite(_bt.image);
                    if (_spr >= 0 && sprite_exists(_spr))
                    {
                        _tex = sprite_get_texture(_spr, 0);
                        var _uvs = sprite_get_uvs(_spr, 0);
                        _rect = [_uvs[0], _uvs[1], _uvs[2], _uvs[3]];
                    }
                }
            }
            shader_set_uniform_f(_u.base, _base[0], _base[1], _base[2], _base[3]);
            shader_set_uniform_f(_u.emissive, _em[0], _em[1], _em[2]);
            shader_set_uniform_f(_u.uvrect, _rect[0], _rect[1], _rect[2], _rect[3]);
            shader_set_uniform_f(_u.params, _tex != -1 ? 1 : 0, _cut, _unlit, _metal);
            shader_set_uniform_f(_u.emrect, _emrect[0], _emrect[1], _emrect[2], _emrect[3]);
            shader_set_uniform_f(_u.params2, _emtex != -1 ? 1 : 0, 0, 0, 0);
            if (_emtex != -1) texture_set_stage(_u.emtex, _emtex);
            shader_set_uniform_f(_u.sun, global.gl_sun[0], global.gl_sun[1], global.gl_sun[2]);
            shader_set_uniform_f(_u.up, 0, 0, 1);
            gpu_set_cullmode(_double ? cull_noculling : cull_counterclockwise);
            gpu_set_blendenable(_blend);
            vertex_submit(_it.vb, pr_trianglelist, _tex);
        }
        shader_reset();
        matrix_set(matrix_world, matrix_build_identity());
        gpu_pop_state();
    }

    /// Re-writes a morphing primitive when its node's weights changed
    static __update_morph = function(_it)
    {
        var _key = "";
        var _n = info.meshes[_it.mesh].primitives[_it.prim].targets;
        for (var _t = 0; _t < _n; _t++) _key += string_format(gltf_pose_get_weight(pose, _it.node, _t), 1, 4) + ",";
        if (_key == _it.weights_key) return;
        _it.weights_key = _key;
        var _vb = gltf_vertex_buffer_create(model, _it.mesh, _it.prim, _it.flags, _it.fmt, pose, _it.node, false, false);
        if (_vb != -1)
        {
            vertex_delete_buffer(_it.vb);
            _it.vb = _vb;
        }
    }

    static destroy = function()
    {
        for (var _i = 0; _i < array_length(items); _i++) vertex_delete_buffer(items[_i].vb);
        items = [];
        for (var _i = 0; _i < array_length(sprites); _i++) if (sprites[_i] >= 0 && sprite_exists(sprites[_i])) sprite_delete(sprites[_i]);
        sprites = [];
        if (buffer_exists(joint_buf)) buffer_delete(joint_buf);
        gltf_destroy(model); // destroys the pose too
    }
}

/// Orbit camera: yaw / pitch (degrees) around a target point, z up
function GlOrbitCamera() constructor
{
    cam = camera_create();
    tx = 0; ty = 0; tz = 0.5;
    yaw = 60; pitch = 20; dist = 3;
    drag = false; mx = 0; my = 0;

    /// Frames a box (min / max arrays)
    static frame = function(_min, _max)
    {
        tx = (_min[0] + _max[0]) / 2;
        ty = (_min[1] + _max[1]) / 2;
        tz = (_min[2] + _max[2]) / 2;
        var _r = point_distance_3d(_min[0], _min[1], _min[2], _max[0], _max[1], _max[2]) / 2;
        dist = max(_r * 2.4, 0.01);
    }

    /// Mouse drag to orbit, wheel to zoom, arrow keys too
    static update = function(_allow_mouse = true)
    {
        if (_allow_mouse && mouse_check_button_pressed(mb_left)) { drag = true; mx = window_mouse_get_x(); my = window_mouse_get_y(); }
        if (!mouse_check_button(mb_left)) drag = false;
        if (drag)
        {
            yaw -= (window_mouse_get_x() - mx) * 0.4;
            pitch = clamp(pitch + (window_mouse_get_y() - my) * 0.3, -85, 85);
            mx = window_mouse_get_x(); my = window_mouse_get_y();
        }
        if (mouse_wheel_up()) dist *= 0.9;
        if (mouse_wheel_down()) dist /= 0.9;
        if (keyboard_check(vk_left)) yaw += 1.5;
        if (keyboard_check(vk_right)) yaw -= 1.5;
        if (keyboard_check(vk_up)) pitch = min(pitch + 1, 85);
        if (keyboard_check(vk_down)) pitch = max(pitch - 1, -85);
    }

    /// Applies the camera for 3D drawing (call in a Draw event)
    static apply = function()
    {
        var _cp = dcos(pitch);
        var _fx = tx + dist * _cp * dcos(yaw), _fy = ty + dist * _cp * dsin(yaw), _fz = tz + dist * dsin(pitch);
        var _w = max(window_get_width(), 1), _h = max(window_get_height(), 1);
        camera_set_view_mat(cam, matrix_build_lookat(_fx, _fy, _fz, tx, ty, tz, 0, 0, 1));
        camera_set_proj_mat(cam, matrix_build_projection_perspective_fov(-50, -_w / _h, dist * 0.01, dist * 100));
        camera_apply(cam);
    }

    static destroy = function() { camera_destroy(cam); }
}

/// Draws the grid at a scale (meters per cell)
function gl_draw_grid(_scale = 1)
{
    gpu_push_state();
    gpu_set_ztestenable(true);
    gpu_set_zwriteenable(true);
    matrix_set(matrix_world, matrix_build(0, 0, 0, 0, 0, 0, _scale, _scale, _scale));
    vertex_submit(global.gl_grid, pr_linelist, -1);
    matrix_set(matrix_world, matrix_build_identity());
    gpu_pop_state();
}

/// A placement matrix: position, rotation around z (degrees), uniform scale
function gl_place(_x, _y, _z, _rz = 0, _s = 1)
{
    return matrix_build(_x, _y, _z, 0, 0, _rz, _s, _s, _s);
}
