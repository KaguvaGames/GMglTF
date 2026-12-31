# VRM characters (.vrm, .vrma)

A `.vrm` is a `.glb` of a person, with more in it: which bone is which, expressions, how the eyes move, what swings, toon materials, and a licence that a program can read. Characters
of VRoid Studio and many others come as `.vrm`. The script `GMglTF_VRM` reads that part of versions **1.0** and **0.x**; both end up the same: one set of names, one way to look.

```gml
// Create
hero = gltf_vrm_load("hero.vrm");
if (hero == undefined) show_debug_message(gltf_vrm_last_error());
dance = gltf_vrm_load("dance.vrma");                       // an animation for any VRM

// Step
time += delta_time / 1000000;
placement = matrix_build(x, y, 0, 0, 0, direction, 1, 1, 1);
gltf_pose_apply(dance.pose, 0, time, 1, true);
hero.copy_pose(dance);                                     // the bones, and the animation's expressions
hero.expression_set("happy", 1);
hero.look_at(player_x, player_y, player_z);
hero.update(delta_time / 1000000, placement);              // eyes, face, hair, clothes

// Draw, with a 3D camera applied
hero.draw(placement);

// Clean Up
hero.destroy();
dance.destroy();
```

Copy the script `GMglTF_VRM` and the shaders `sh_gltf_mtoon` and `sh_gltf_mtoon_large` besides the extension. Characters look to +y, as all models of `GltfAxes.ZUpLeftHanded`.

## The licence comes first

Every VRM says what may be done with it. Read it before you ship one, and show it when players bring their own:

```gml
if (hero.meta.commercialUsage == "corporation" && hero.meta.allowRedistribution) { /* fine for a game that is sold */ }
```

| `meta.` | Values |
|---|---|
| `name`, `version`, `authors`, `references`, `contactInformation`, `copyrightInformation`, `thirdPartyLicenses`, `licenseUrl`, `licenseName` | texts and arrays of texts |
| `avatarPermission` | `onlyAuthor`, `onlySeparatelyLicensedPerson`, `everyone`: who may play this character |
| `commercialUsage` | `personalNonProfit`, `personalProfit`, `corporation` |
| `creditNotation` | `required`, `unnecessary` |
| `modification` | `prohibited`, `allowModification`, `allowModificationRedistribution` |
| `allowRedistribution`, `allowExcessivelyViolentUsage`, `allowExcessivelySexualUsage`, `allowPoliticalOrReligiousUsage`, `allowAntisocialOrHateUsage` | true or false |

What a file doesn't say counts as not allowed. The older fields of 0.x are brought to these names. The script only reads: keeping to the licence is up to you.

## Fields and functions of the character

| | |
|---|---|
| `model`, `pose` | GMglTF's own, for all its functions |
| `version` | `"1.0"`, `"0.x"` or `"animation"` |
| `bone(name)`, `bone_names()` | Node numbers by the names of VRM 1.0, also for 0.x files. -1 = it hasn't got that bone |
| `bone_turn(name, side, up, front)` | Turns a bone from its rest by degrees: the same call does the same to every VRM. `bone_turn("leftUpperArm", 0, 0, 90)` lifts the left arm |
| `copy_pose(other, [move])` | The pose of another VRM or of a `.vrma`, bone by bone, whatever their sizes are |
| `reset_pose()` | Back to rest |
| `expression_names()`, `expression_set(name, 0..1)`, `expression_get(name)`, `expression_clear()` | The face. Usual names: `happy angry sad relaxed surprised`, `aa ih ou ee oh`, `blink blinkLeft blinkRight`, and the file's own |
| `look_at(x, y, z)`, `look(left, down)`, `look_off()` | The eyes, by bones or by expressions, as the file wants it |
| `wind_x`, `wind_y`, `wind_z`, `spring_power`, `springs_reset()` | What swings. Call `springs_reset` after you put the character somewhere else |
| `update(seconds, placement)` | Once a frame, after the pose |
| `draw(placement)` | Toon look with outlines. Light: `light_x light_y light_z light_color ambient_color`. `outline = false`: without outlines |
| `submit(placement, joints)` | Only the triangles, with a shader of yours: shadows, for example |
| `first_person`, `hidden` | true = leaves out what a camera in the head must not see; names of nodes that aren't drawn |
| `thumbnail()` | The small picture for menus, a sprite |
| `meta`, `warnings` | See above; what couldn't be read |

Bones: `hips spine chest upperChest neck head leftEye rightEye jaw`, and for `left` and `right`: `UpperLeg LowerLeg Foot Toes Shoulder UpperArm LowerArm Hand`, `ThumbMetacarpal ThumbProximal
ThumbDistal`, and `Proximal Intermediate Distal` of `Index Middle Ring Little`.

## What is read

- **Expressions:** morph targets, colours of materials, moves of the picture; which mood holds back the lids, the mouth and the eyes.
- **Eyes** with the ranges of the file.
- **Bones that follow others:** roll, aim and rotation constraints of 1.0.
- **Hair and clothes:** chains with stiffness, weight and drag, balls and capsules that they don't go through, and a centre. The rule is the specification's, with the frame's time in it, so
  30 and 120 frames a second swing alike.
- **MToon:** lit and shade colours and pictures, where the shade starts and how sharp it is, matcap, rim, outlines in metres or by the screen, moving pictures, drawing order.
- **`.vrma`:** the bones and the expressions.

Not read: the pictures that shift MToon's shade and mask its moving parts (with a warning), the eyes of a `.vrma`, and more than 160 bones in one mesh.

## Cost

GameMaker's own language does the swinging and the face, so it costs more than the rest of GMglTF; the README has numbers. For characters far away call `update` less often, or set
`spring_power = 0`, which leaves the chains as they are.

`vesper.vrm`, `vesper_0.vrm` and `dance.vrma` were made for this repository by `tools/make_vrm.py`, CC0. Written from the public specification,
[vrm-c/vrm-specification](https://github.com/vrm-c/vrm-specification).
