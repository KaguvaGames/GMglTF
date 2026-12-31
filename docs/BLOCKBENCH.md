# Blockbench files (.bbmodel)

`gltf_blockbench_load` reads a Blockbench project while the game runs. No export: the file you save in Blockbench is the file the game loads. The script `GMglTF_Blockbench` turns
it into a `.glb` in memory and gives that to GMglTF, so what comes back is an ordinary model: meshes, materials, poses and animations work with the same functions as for every
other format.

```gml
model = gltf_blockbench_load("golem.bbmodel");
if (model < 0) show_debug_message(gltf_blockbench_last_error());
pose = gltf_pose_create(model);
walk = gltf_animation_find(model, "walk");
// Step
gltf_pose_apply(pose, walk, time, 1, true);
```

Copy the script `GMglTF_Blockbench` besides the extension. It works on every platform, HTML5 too.

## Functions

| Function | What it does |
|---|---|
| `gltf_blockbench_load(filename, [axes], [options])` | A model from a file or an included file. Negative = it couldn't |
| `gltf_blockbench_load_buffer(buffer, [axes], [options], [folder])` | The same from the text in a buffer. `folder`: where pictures are that aren't inside the file |
| `gltf_blockbench_to_glb(buffer, [options], [folder])` | Only makes the `.glb`, `buffer_tell` bytes long: save it and load it with `gltf_load` next time, which is faster |
| `gltf_blockbench_last_error()` | Why the last file couldn't be read |
| `gltf_blockbench_info()` | What a `.glb` has no place for: locators, markers, sound and particle events, which animations repeat, and `warnings` |

Options, all optional:

| Option | Without it | Meaning |
|---|---|---|
| `scale` | 1 / 16 | How long one Blockbench unit is |
| `turn` | true | The model's front (north) goes where the front of `.glb` files is |
| `rate` | 30 | Samples a second for curved animation and Molang |
| `skin` | false | true = one skinned mesh for each picture, for the fewest draws. false = one mesh for each group |
| `hidden` | false | true = things that are switched off in Blockbench too |
| `transparent` | none | Array of names of pictures that are drawn see-through |
| `values` | none | Numbers for Molang's variables and queries: `{ "query.ground_speed": 2 }` |

## What is read

- **Cubes:** place, size, inflate, rotation and pivot, box UV (mirrored too) and UV for each face, turned UV, faces without a picture.
- **Meshes:** triangles, quads and smooth shading. Faces with more than four corners are left out, with a warning.
- **Groups and bones** become nodes with their names, so a sword can follow `gltf_pose_node_matrix(pose, gltf_node_find(model, "hand"))`.
- **Pictures** inside the file, or next to it. Emissive, additive and layered picture modes as far as glTF has them.
- **Animations:** rotation, position and scale, with step, linear, smooth (Catmull-Rom) and Bézier keys, two values in one key, and loops of the kinds once, hold and loop.
- **Locators, markers and events** through `gltf_blockbench_info()`.

Projects of the formats 3 to 5 of Blockbench are understood. Newer ones are tried, with a warning.

## Molang

Numbers in animations can be small formulas. These parts are read:

- numbers, `+ - * /`, brackets, `== != < > <= >=`, `&& || !`, `a ? b : c`
- `math.` with `abs sin cos asin acos atan atan2 exp ln sqrt ceil floor round trunc sign pow mod min max clamp lerp lerprotate hermite_blend min_angle pi`
- `query.anim_time` and `query.life_time`: the time in the animation
- every other `query.` and `variable.` whose value you give in `options.values`, and the project's own variable placeholders

The formulas are worked out **once, when the file is loaded**, `rate` times a second. A value that changes while the game runs, such as the real speed of a player, can't be in
them: load with two values and mix the two animations with `gltf_pose_blend`.

What isn't understood (`math.random`, loops, assignments, a query without a value) makes no wrong movement: that animation is left out, and `gltf_blockbench_info().left_out` says
which and why.

## Not read

Inverse kinematics (bake it in Blockbench first), an animation's own blend weight and speed formulas, armatures with painted weights, and rotations against the world.

Blockbench is a program under the GPL. This script was written from the files that it saves; no code of Blockbench is in it. The demo's `.bbmodel` files were made for this repository
by `tools/make_blockbench.py` and `tools/make_blockbench_scene.py`, CC0.
