# GMglTF

3D models for GameMaker:
- **glTF 2.0** (`.gltf` + `.bin` + images, `.glb`) through [cgltf](https://github.com/jkuhlmann/cgltf) 1.15.
- **FBX** (binary and ASCII) and **OBJ** (+ `.mtl`) through [ufbx](https://github.com/ufbx/ufbx) 0.21.3.

- **Blockbench** (`.bbmodel`): the project file itself, with its bones, pictures and animations. [docs/BLOCKBENCH.md](docs/BLOCKBENCH.md)
- **VRM** (`.vrm` 1.0 and 0.x, `.vrma`): characters with faces, eyes that follow, swinging hair, toon look, and a licence that your game can read. [docs/VRM.md](docs/VRM.md)

All of them fill the same model, so every format has the same API. Function names keep the `gltf_` prefix. Blockbench and VRM are read by scripts in GML on top of the native part.

![Five foxes run through a snowy night, under northern lights](docs/winter.jpg)

The demo's page "Winter night": five foxes run, fall into a walk and stop to look around. Each is `fox.glb` with a pose of its own, and `gltf_pose_blend` mixes its clips by how fast it goes. The lanterns are `lantern.glb`; the trees, snow, sky and light are made by the demo. `GMGLTF_SHOW=winter` saves the page as pictures.

![A stone giant with a garden on its back wakes in a meadow of blocks, and chicks run around it](docs/meadow.jpg)

[The film](docs/meadow.mp4) (24 s): everything alive in this meadow is a `.bbmodel` file, loaded while the game runs: `gltf_blockbench_load("golem.bbmodel")`.

![Vesper dances on a terrace above the clouds](docs/vesper.jpg)

[The film](docs/vesper.mp4) (20 s): one `.vrm` file dances a `.vrma` file. Her eyes follow a light, her face changes, hair and dress swing.

What you get from a file:
- Vertex data ready for `vertex_create_buffer_from_buffer`: plain triangle lists with no index buffer, in a
  [documented format](#vertex-format) whose attributes you choose.
- Materials: PBR factors, texture slots, alpha mode, unlit, emissive strength and texture transforms. Images come as the
  original png / jpeg bytes, to make sprites from.
- The node hierarchy: names, parents and children, rest-pose TRS and world matrices, cameras and lights.
- Skins (joints and inverse bind matrices) and animations. Clips are sampled on the native side into a **pose**, which
  can cross-fade two clips. The joint matrices go into a buffer for a GPU skinning shader.
- Morph targets: weights are animated and set per node, and applied when vertices are written.
- An axis conversion done once at load, so models arrive in GameMaker's usual Z-up 3D setup.

## When to use it

**A good choice for:**

- Loading glTF, FBX and OBJ models straight from the file, while the game runs.
- Drawing models your own way: you get the vertices, materials, bones and animations, and write the shader yourself.
- Models that players or mods bring, or that are downloaded during play. Blockbench models and VRM characters are the ones they are most likely to have.

**Better with something else:**

- A ready 3D look with light and shadows: GMRender3D loads .glb files and draws them, with no drawing code of your own.
- Characters that mix many animations, aim or place their feet on slopes: GMOzz is made for that and reads .glb itself.
- A few still models that never change: vertex buffers exported beforehand and loaded with buffer_load need no extension.

## Status (2027-01-01)

The self-test has 565 checks and 24 pictures of the demo's pages: 148 checks for the native part, 417 for Blockbench and VRM files. HTML5 has two fewer, because a browser decodes pictures later. Windows, Linux and HTML5 ran again on 2027-01-01, with the newest pages. The native libraries are those of 2026-12-30.

| Platform | Built | Self-test |
|---|---|---|
| Windows x64 | yes (VS 2022 Build Tools) | **passes**, 565 of 565 |
| macOS universal (arm64 + x86_64) | yes (Apple clang) | **passes** on an M1, 565 of 565 |
| Linux x64 | yes (clang, built on Ubuntu 22.04) | **passes**, 565 of 565 (Ubuntu 24.04 virtual machine) |
| HTML5 | yes ([WebAssembly](#html5), 200 KB gzipped) | **passes**, 563 of 563 (headless Edge, Intel Iris Xe). No Firefox, Safari or phone browser yet |
| Android arm64-v8a, armeabi-v7a, x86_64 | yes (NDK r27, 16 KB page aligned) | **passes**, 565 of 565 (arm64, Android 15 emulator). The armeabi-v7a and x86_64 libraries were not run |
| iOS xcframework (arm64; simulator arm64 + x86_64) | yes | **passes**, 565 of 565 (iOS 27 simulator; the page "Winter night" was left out there, it is too slow without a graphics card) |
| A real iPhone 13 | yes | **passes**, 565 of 565 (2026-12-31) |
| A real Pixel 9 (Android 17) | yes | **passes**, 565 of 565 (2026-12-31) |

Never tried: other phones, 32-bit ARM and x86_64 Android, Firefox, Safari and phone browsers. FBX blend shapes are not imported.

A damaged `.vrm` or `.bbmodel` is refused with a reason. For `.gltf`, `.glb`, `.fbx` and `.obj` from strangers: names with broken letters (no valid UTF-8) stop an Android app that runs under the system's checks, such as an emulator.

## Speed

Measured on the Windows PC (desktop, VM build, runtime 2024.14.4.268). The median of several rounds after a warm-up.
Lower is faster.

| Case | GMglTF | Plain GML |
|---|---|---|
| Load fox.glb (163 KB, skinned, 3 clips) | 0.43 ms | no built-in way |
| Load lantern.glb (654 KB, 3 meshes, 4 images) | 1.54 ms | no built-in way |
| Vertex buffers of boom_box.glb (18,108 vertices) | 1.01 ms | 20.3 ms |
| One animated fox, one frame (24 joints, cross-fade + skin matrices) | 12.9 µs | no built-in way |
| 100 animated foxes, one frame | 1.29 ms | no built-in way |
| Load vesper.vrm (a whole VRM character, ready to draw) | 38.8 ms | no built-in way |
| Vesper, one frame: copying a dance from a .vrma | 1.2 ms | no built-in way |
| Vesper, one frame: eyes, face, hair, scarf and skirt | 2.8 ms | no built-in way |
| Load the 4 .bbmodel files of the meadow and build its scene | 0.8 to 0.9 s | no built-in way |

- On an iPhone 13: vesper.vrm loads in 17.9 ms, the dance costs 0.51 ms a frame, eyes, face, hair and clothes 1.12 ms, and the meadow is ready after 0.34 s.
- On a Pixel 9: vesper.vrm loads in 31.0 ms, the dance costs 0.98 ms a frame, eyes, face, hair and clothes 1.95 ms.
- The VRM and Blockbench rows are single runs of the self-test, not medians. They are written in GML, so they cost more than the native part.
- Loads are timed from a buffer already in memory: reading the file is not counted.
- Images stay as compressed PNG / JPEG bytes when a model loads. `gltf_image_sprite` decodes them later, which is not counted.
- The plain GML vertex buffers start from vertex data already decoded into GML arrays, and are built with
  `vertex_begin`, `vertex_position_3d`, `vertex_normal`, `vertex_colour` and `vertex_texcoord`. The decoding is not
  counted, which favours GML.
- GameMaker has no glTF loader or skeletal animation of its own, so the other rows have nothing to compare with.
- Run it yourself: start the demo with `GMGLTF_BENCH=1` (or `-bench`, or `index.html?bench=1`). It logs `BENCH` lines
  to `gmgltf_autotest_log.txt`. `tools/windows/gl_task.ps1 -Bench` builds and runs it on Windows.

## Quick start

```gml
// Create: load, then build one vertex buffer per primitive
global.fmt = gltf_vertex_format_create(GltfVertex.Basic);         // position, normal, colour, uv
model = gltf_load_included("models/fox.glb", GltfAxes.ZUpLeftHanded, GltfLoad.Default);
if (model < 0) show_debug_message("glTF: " + gltf_last_error());
info = gltf_model_info(model);                                      // a struct: nodes, meshes, materials...
vbs = [];
for (var _n = 0; _n < array_length(info.nodes); _n++)
{
    var _mesh = info.nodes[_n].mesh;
    if (_mesh < 0) continue;
    for (var _p = 0; _p < gltf_primitive_count(model, _mesh); _p++)
    {
        var _vb = gltf_vertex_buffer_create(model, _mesh, _p, GltfVertex.Basic, global.fmt, 0, _n, true);  // baked at the node
        if (_vb != -1) array_push(vbs, _vb);
    }
}
tex = sprite_get_texture(gltf_image_sprite(model, 0), 0);

// Draw (3D camera: matrix_build_lookat(..., 0, 0, 1), cull_counterclockwise)
for (var _i = 0; _i < array_length(vbs); _i++) vertex_submit(vbs[_i], pr_trianglelist, tex);

// Clean Up
array_foreach(vbs, vertex_delete_buffer);
gltf_destroy(model);
```

A Blockbench project, and a VRM character:

```gml
golem = gltf_blockbench_load("golem.bbmodel");              // then the same functions as above
hero = gltf_vrm_load("hero.vrm");                           // a struct that draws itself

hero.expression_set("happy", 1);                            // Step
hero.look_at(player_x, player_y, player_z);
hero.update(delta_time / 1000000, placement);

hero.draw(placement);                                       // Draw
```

Animated (GPU skinning; the demo's `scr_gl_render` and `sh_gl_skinned` are a complete example):

```gml
// Create
pose = gltf_pose_create(model);
joints = buffer_create(64 * 48, buffer_fixed, 4);
u_joints = shader_get_uniform(sh_gl_skinned, "u_joints");

// Step: play "Run", cross-fading from "Walk" over 0.3 s
gltf_pose_blend(pose, walk, t_walk, run, t_run, fade, true);

// Draw
var _bytes = gltf_pose_write_skin(pose, 0, GltfMatrixLayout.Mat3x4, joints, 0);
shader_set(sh_gl_skinned);
shader_set_uniform_f_buffer(u_joints, joints, 0, _bytes div 4);
matrix_set(matrix_world, placement);
vertex_submit(skinned_vb, pr_trianglelist, tex);
shader_reset();
```

## Concepts

**Handles and errors.** A model or a pose is a number `> 0`. Failures are negative `GltfError` values:
- `InvalidHandle`, `InvalidArgument`, `FileNotFound`, `InvalidFile`, `UnsupportedFormat` (glTF 1.0, Draco, meshopt)
- `MissingData`, `OutOfRange`, `BufferTooSmall`, `OutOfMemory`, `TooManyOpen`, `NotReady`, `Busy`, `Internal`

Counts return 0, names `""`, indices -1 and matrix elements 0 when something is wrong. Every call sets
`gltf_last_error_code()` and `gltf_last_error()`, which say why. `gltf_destroy_all()` runs by itself at game end.

**Axes** (`GltfAxes`, chosen at load). glTF is right-handed, +Y up, and models face +Z. ufbx brings FBX and OBJ to the
same convention, in meters.

| Value | Result | Use it for |
|---|---|---|
| `Gltf` | as in the file | your own math in glTF space |
| `YUpLeftHanded` | Z mirrored: +Y up, models face -Z | Y-up left-handed engines |
| `ZUpLeftHanded` | Y and Z swapped: +Z up, models face +Y | **GameMaker's usual 3D**: `matrix_build_lookat(..., 0, 0, 1)` and a perspective projection |
| `ZUpRightHanded` | +Z up, models face -Y | Blender's convention |

The conversion also changes rotations, inverse bind matrices, animation keys, cameras, lights and bounds. When it
mirrors (both left-handed values), the triangle winding is swapped so that front faces stay front faces. With
`ZUpLeftHanded`, front faces are clockwise on screen: cull with `gpu_set_cullmode(cull_counterclockwise)`, as for
GameMaker's own 3D. `datafiles/models/orient.glb` is a one-sided quad that says which way you are looking at it.
The demo shows it reading left to right from the front, on Direct3D and OpenGL.

**Matrices** are 16 numbers, column-major, with the translation in elements 12-14: GameMaker's matrix arrays. They work
with `matrix_set` and `matrix_multiply` as they are.

## Vertex format

`gltf_primitive_write` writes the attributes you ask for, in this order. Combine `GltfVertex` flags with `|`.
`gltf_vertex_format_create(flags)` builds the matching GameMaker vertex format.

| Flag | Bytes | Data | Vertex format call | Shader attribute |
|---|---|---|---|---|
| `Position` (1) | 12 | 3 × f32 | `vertex_format_add_position_3d` | `in_Position` |
| `Normal` (2) | 12 | 3 × f32 (flat normals when the file has none) | `vertex_format_add_normal` | `in_Normal` |
| `Colour` (4) | 4 | RGBA u8 (white when the file has none) | `vertex_format_add_colour` | `in_Colour` |
| `Texcoord` (8) | 8 | 2 × f32 (glTF's v: 0 = top, like GameMaker) | `vertex_format_add_texcoord` | `in_TextureCoord` |
| `Tangent` (16) | 16 | 4 × f32, w = bitangent sign | `vertex_format_add_custom(vertex_type_float4, vertex_usage_texcoord)` | next `in_TextureCoordN` |
| `Texcoord2` (32) | 8 | 2 × f32: the second uv set (the first when there is only one) | `vertex_format_add_texcoord` | next `in_TextureCoordN` |
| `Joints` (64) | 4 | 4 × u8 joint indices | `vertex_format_add_custom(vertex_type_colour, vertex_usage_colour)` | `in_Colour1`: `floor(v * 255.0 + 0.5)` |
| `Weights` (128) | 16 | 4 × f32, sum 1 | `vertex_format_add_custom(vertex_type_float4, vertex_usage_texcoord)` | next `in_TextureCoordN` |

Shortcuts:
- `Basic` = 15: GameMaker's built-in 3D attributes, 36 bytes.
- `Skinned` = 207: Basic, Joints and Weights, 56 bytes. In the shader the weights are `in_TextureCoord1`.
- `All` = 255: 80 bytes.

Notes:
- Joint indices above 255 are dropped, with a warning.
- Weights are normalized.
- Strips and fans are expanded to triangle lists.
- `gltf_primitive_write(.., pose, node, bake)`:
  - `pose` and `node` apply that node's morph weights.
  - `bake` transforms positions, normals and tangents by the node's world matrix (rest pose, or the pose's).

The `GMglTF_Tools` write functions grow the buffer's used size to the end of what they wrote. An extension writing into
a buffer doesn't move the used size by itself, and `vertex_create_buffer_from_buffer` reads only up to it.

## API

The functions in **bold** come from the `GMglTF_Tools` script: they take buffers, structs or callbacks, and they also
work on HTML5. Everything else is in `GMglTF_API`.

| Area | Functions |
|---|---|
| Errors | `gltf_get_version`, `gltf_last_error_code`, `gltf_last_error` |
| Loading | `gltf_load(path, axes, flags)`, **`gltf_load_included(name, [axes], [flags])`**, **`gltf_load_buffer(buffer, name, [axes], [flags], [offset], [size])`**, **`gltf_load_async(path, axes, flags, callback)`**, `gltf_destroy`, `gltf_destroy_all`, `gltf_is_valid`, `gltf_model_count` |
| Memory files | **`gltf_file_add(name, buffer, [offset], [size])`**, `gltf_file_remove`, `gltf_file_clear`, `gltf_file_count` |
| Model | **`gltf_model_info(model)`** (struct) / `gltf_model_info_json`, `gltf_get_format`, `gltf_get_bounds(model, 0-5)`, `gltf_scene_count`, `gltf_scene_default`, `gltf_warning_count`, `gltf_warning` |
| Meshes | `gltf_mesh_count`, `gltf_mesh_name`, `gltf_primitive_count`, `gltf_primitive_vertex_count`, `gltf_primitive_material`, `gltf_primitive_has`, `gltf_primitive_target_count`, `gltf_vertex_count`, `gltf_vertex_stride` |
| Vertices | **`gltf_vertex_format_create(flags)`**, **`gltf_primitive_write(model, mesh, prim, flags, buffer, [offset], [pose], [node], [bake])`**, **`gltf_vertex_buffer_create(model, mesh, prim, flags, format, [pose], [node], [bake], [freeze])`** |
| Nodes | `gltf_node_count`, `gltf_node_name`, `gltf_node_find`, `gltf_node_parent`, `gltf_node_child_count`, `gltf_node_child`, `gltf_node_mesh`, `gltf_node_skin`, `gltf_node_camera`, `gltf_node_light`, `gltf_node_world(model, node, 0-15)` |
| Materials, images | `gltf_material_count`, `gltf_material_name`, `gltf_texture_count`, `gltf_texture_image`, `gltf_image_count`, `gltf_image_mime`, `gltf_image_path`, `gltf_image_size`, `gltf_image_save`, **`gltf_image_write`**, **`gltf_image_sprite(model, image)`** |
| Skins, clips | `gltf_skin_count`, `gltf_skin_joint_count`, `gltf_skin_joint`, `gltf_animation_count`, `gltf_animation_name`, `gltf_animation_duration`, `gltf_animation_find`, `gltf_camera_count`, `gltf_light_count` |
| Poses | `gltf_pose_create`, `gltf_pose_destroy`, `gltf_pose_reset`, `gltf_pose_apply(pose, anim, time, weight, loop)`, `gltf_pose_blend(pose, a, time_a, b, time_b, blend, loop)`, `gltf_pose_set_translation / _rotation / _scale / _weight`, **`gltf_pose_set_rotations(pose, buffer, count, [offset])`** (many in one call), `gltf_pose_get_weight`, `gltf_pose_node_world`, `gltf_pose_model`, **`gltf_pose_node_matrix(pose, node)`**, **`gltf_pose_write_skin(pose, skin, layout, buffer, [offset])`**, **`gltf_pose_write_nodes(pose, buffer, [offset])`** |

| Blockbench | **`gltf_blockbench_load`**, **`gltf_blockbench_load_buffer`**, **`gltf_blockbench_to_glb`**, **`gltf_blockbench_info`**, **`gltf_blockbench_last_error`** (script `GMglTF_Blockbench`): [docs/BLOCKBENCH.md](docs/BLOCKBENCH.md) |
| VRM | **`gltf_vrm_load`**, **`gltf_vrm_load_buffer`**, **`gltf_vrm_last_error`** and the functions of the character (script `GMglTF_VRM`): [docs/VRM.md](docs/VRM.md) |

`docs/extgen_docs.js` has every function with its parameters (generated from `spec.gmidl`).

### Loading

- `gltf_load(path, ...)` reads the file and everything it refers to:
  - `.gltf`: the `.bin` files and external images, or data URIs.
  - `.obj`: the `.mtl` and its textures.
  - `.fbx`: textures next to the file.
- **Memory files** come first. `gltf_file_add("Fox.bin", buffer)` makes a file that any load finds by full name or by
  file name. This is how files from the network, an archive or the APK are loaded.
- **Included files:** `gltf_load_included("models/fox.glb", ...)` works everywhere except HTML5.
  - Desktop and iOS read `working_directory`.
  - Android reads from the APK with `buffer_load`. For a `.gltf`, it first adds the `.bin` and image files the JSON
    lists as memory files.
- **Async:** `gltf_load_async(path, axes, flags, callback)`.
  - Desktop and mobile import on one worker thread, requests in order.
  - `callback(result)` runs exactly once on a later frame, also on failure, with a `GltfLoadResult`:
    `request`, `model`, `error`, `message`, `path`.
  - It arrives through extgen's function callback, not a poll function.
- Unsupported features give an error or a warning (`gltf_warning`), never a crash:
  - Draco and meshopt compression: `UnsupportedFormat`.
  - KTX2 / WebP images: loaded and reported by mime; `sprite_add` can't read them.
  - FBX blend shapes: not imported yet (warning).
  - More than 4 joint weights per vertex: the 4 largest are kept.

### Animation

1. `gltf_pose_create(model)` starts in the rest pose.
2. Each frame, write the pose in one of three ways:
   - `gltf_pose_apply(pose, anim, time, weight, loop)` layers clips (weight 1 replaces, less blends; rotations slerp).
   - `gltf_pose_blend(...)` is a ready-made two-clip cross-fade.
   - The `gltf_pose_set_*` functions override single nodes, for procedural turns and look-at.
3. Read the pose back:
   - `gltf_pose_write_skin(pose, skin, layout, buffer)` writes each joint's `world(joint) × inverse bind matrix`, in
     the model's space. Draw skinned meshes with the model's placement only (glTF ignores the skinned node's own
     transform). `Mat3x4` (12 floats per joint) fits 64 joints in 192 `vec4` uniforms; `Mat4` writes 16.
   - Turning many bones yourself? Use `gltf_pose_set_rotations`: on Android each call into an extension costs about 0.05 ms, and four times that in a debuggable build.
   - `gltf_pose_node_matrix(pose, node)` attaches props to bones, like the box on the fox's head in the demo.
   - Morph weights are applied by `gltf_primitive_write(.., pose, node)`: rewrite the morphing primitives' vertex
     buffers when their weights change.
- Sampling: LINEAR, STEP and CUBICSPLINE. Time wraps when looping, otherwise it clamps.
- FBX animation is baked by ufbx at 30 keys per second.

## Demo

`source/GMglTF_gml/GMglTF.yyp` is the demo project:
- **Model viewer**:
  - 14 sample files: glTF, GLB, `.gltf` with external files, OBJ, FBX.
  - Orbit camera (drag / wheel / arrows); N / P switch models.
  - Animations play (A switches clips); T turns textures on and off.
- **Animated character**:
  - GPU skinning (`sh_gl_skinned`).
  - Clips on keys 1-9 with 0.3 s cross-fades; Z / X change the speed.
  - A box attached to the head joint.
  - Four rigs: Fox, CesiumMan, RiggedFigure, an FBX.
- **Scene**: 12 models sized with `gl_fit` and animated together.
- **Meadow (.bbmodel)** and **Vesper (.vrm)**: the scenes of the films. In Vesper, M shows her face with the file's expressions and T shows her ten times.
- **A herd of foxes**: one `fox.glb`, many foxes, each with a pose of its own.
- **Inside a fox**: its bones and triangles; a ring of light turns them into the finished fox.
- **Materials**: four `.glb` models with all their pictures (colour, metal and roughness, bumps, own light).
- **Films**: `GMGLTF_SHOW` with `winter`, `meadow`, `vesper`, `vesper_moods`, `vesper_troupe`, `herd`, `holo` or `shine` saves that page as pictures in the folder `gl_show`. `GMGLTF_SECONDS`, `GMGLTF_FROM` and `GMGLTF_STILLS` (such as `1,4.5`) choose which.
- **Self-test**: the autotest checks:
  - counts, names, durations and bounds (all four axis modes)
  - vertex layouts and their bytes
  - joint-matrix sums at fixed times, checked against the native core test
  - loop wrap, blending, and Mat3x4 against Mat4
  - CPU-skinned rest bounds
  - morph targets
  - FBX, OBJ, memory files and async loading
  - errors

The demo's renderer (`scr_gl_render`: `GltfDrawable`, `GlOrbitCamera`) is plain GML on top of the extension, made to be
copied:
- one vertex buffer per node × primitive
- static meshes drawn at their pose node matrix; skinned meshes with joint uniforms
- morph primitives rewritten when their weights change
- base colour and emissive textures, alpha mask / blend, unlit, double-sided

Its shaders are simple lit shaders (sun + sky / ground ambient + emissive), not full PBR.

**Autotest:** set `GMGLTF_AUTOTEST=1` (or pass `-autotest`).
- The demo runs the self-test, then takes a screenshot of every viewer model, the character page and the scene.
- On Android the switch is an included file that `tools/windows/gl_apk.ps1 -Autotest` adds; in a browser it is
  `index.html?autotest=1`.
- It writes `gmgltf_autotest_log.txt`, ending in `done RESULT=PASS` (or `FAIL`), and the `gmgltf_autotest_*.png`
  screenshots to the save area.
- Scripts:
  - `tools/windows/gl_task.ps1`: run on the Windows test PC (Igor build plus a run in the desktop session).
  - `tools/mac/gl_run_mac.sh`: run on the Mac.
  - `tools/windows/gl_apk.ps1 -Autotest` (with `-Speed` for true times, `-ArmOnly` to build faster), then `tools/mac/gl_run_emu.sh <apk>`: run on the Android emulator.
  - `tools/web/run_web.sh` (everything on one PC) or `tools/web/serve_run.sh` (Edge on another PC): run in a browser.
  - `tools/contact.py <folder>`: the screenshots on contact sheets.

## Building

The native code is `extensions/GMglTF/source`:
- Generated by extgen:
  - from `spec.gmidl`: `code_gen/`, `CMakeLists.txt`, `CMakePresets.json`, `cmake/`
  - the wrappers in `scripts/GMglTF_API`
- Ours:
  - `src/core/`: the model, importers, poses and operations, the same code for native and WebAssembly
  - `src/native/GMglTF_native.cpp`: extgen's entry points and the async worker
  - `third_party/`: cgltf and ufbx, unchanged
  - `tests/core_test.cpp`: a command-line test of the core

| Target | Command (in `extensions/GMglTF/source`) | Output |
|---|---|---|
| Windows | `cmake --preset win-x64-release` then `cmake --build --preset win-x64-release` (or `tools/windows/gl_build.ps1`) | `GMglTF.dll` |
| macOS | `cmake --preset macos-release` then `cmake --build --preset macos-release` | `libGMglTF.dylib` (universal) |
| iOS | `cmake --preset ios-xcframework-native-release` then `cmake --build out/build/ios-xcframework-native-release --target package_ios_xcframework` | `iOSSourceFromMac/GMglTF.zip` |
| Android | `tools/windows/gl_android.ps1 -Root <repo> -Ndk <NDK r27+>` | `AndroidSource/libs/<abi>/libGMglTF.so` |
| Linux | `cmake --preset linux-clang-x64-release` then `cmake --build --preset linux-clang-x64-release` (Ubuntu 22.04, clang; or `tools/linux/gl_build.sh`) | `libGMglTF.so` |
| HTML5 | `tools/web/build_wasm.sh` (emscripten 4.0.15) | `GMglTF.js` |
| Core test | `cmake -S tests -B out/tests -G Ninja && cmake --build out/tests && out/tests/core_test <files>` | counts, bounds, pose sums |

After changing `spec.gmidl`:
1. Run extgen.
2. Run `perl tools/patch_extcore_web.pl source/GMglTF_gml/scripts/ExtensionCore_api/ExtensionCore_api.gml` (callbacks in
   a browser need it).
3. Run `python tools/gen_project.py`, which puts `GMglTF.js` back into `GMglTF.yy`.
4. Run `tools/web/build_wasm.sh`. It is also needed after any C++ change, or HTML5 keeps the old code.

`tools/gen_project.py` writes the demo's `.yy` files. Never use `gm-cli resourcetool` on this project.

## HTML5

The same C++ as everywhere else, extgen's entry points included, compiled to WebAssembly inside one `GMglTF.js`. The API
is the same, with these differences:
- **Prefer `gltf_load_async`.** It downloads the model, then the files it refers to, without stopping the game. A
  relative path is an included file first, then a file next to the page; a full URL works if its server allows it (CORS).
- `gltf_load_included` works, but the page waits while the file downloads.
- `gltf_load` only finds memory files (`gltf_file_add`), and `gltf_image_save` fails: a browser has no disk.
- `gltf_image_sprite` returns a sprite at once, but the browser decodes the picture a few frames later.
- `gltf_web_is_ready()` is true from the start in most browsers. If it is false, loads answer `NotReady`.
- Keep the `GMglTF_web` script: it works around two HTML5 bugs in extgen's generated callback code.

## Files that refer to other files

A `.gltf` may use a `.bin` and images, an `.obj` an `.mtl` and textures.
- Windows ignores capitals in file names, and GameMaker for Linux ships included files in lower case. On macOS, Linux,
  Android and iOS a name that isn't found is looked up again ignoring capitals.
- On Android, GameMaker reads included files out of the APK first. `gltf_load_included` and `gltf_load_async` do this for
  the model and the files it names; for an `.fbx` with external textures, add those with `gltf_file_add`.

## Support

GMglTF is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licences

- GMglTF: free to use, also in games you sell. Your game's credits must say "Uses GMglTF by Kaguva". See [LICENSE](LICENSE).
- Bundled: cgltf (MIT, Johannes Kuhlmann) and ufbx (MIT / public domain, Samuli Raivio). Their licence files are in
  `third_party/`.
- Blockbench's and VRM's readers were written for GMglTF from the files and from the public specification; no code of others is in them. Every VRM character has its own licence: read `meta`.
- Sample models: CC0 or CC BY 4.0, credited in `datafiles/models/CREDITS.txt`.
