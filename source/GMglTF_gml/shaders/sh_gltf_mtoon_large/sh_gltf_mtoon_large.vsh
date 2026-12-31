// VRM characters: the toon look of the MToon material (public specification, VRMC_materials_mtoon). Vertices: GltfVertex.Skinned.
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;         // not used by MToon
attribute vec2 in_TextureCoord;
attribute vec4 in_Colour1;        // joint numbers
attribute vec4 in_TextureCoord1;  // joint weights
#define MAX_JOINTS 160
uniform vec4 u_joints[MAX_JOINTS * 3];
uniform vec3 u_push;              // outline: width in the room, width on the screen, width / height of the screen
varying vec3 v_world;
varying vec3 v_normal;
varying vec2 v_uv;
void main()
{
    vec4 w = in_TextureCoord1;
    w.x += 1.0 - dot(w, vec4(1.0)); // without bones everything follows the first one
    vec4 j = floor(in_Colour1 * 255.0 + 0.5) * 3.0;
    ivec4 i = ivec4(int(j.x), int(j.y), int(j.z), int(j.w));
    vec4 r0 = u_joints[i.x] * w.x + u_joints[i.y] * w.y + u_joints[i.z] * w.z + u_joints[i.w] * w.w;
    vec4 r1 = u_joints[i.x + 1] * w.x + u_joints[i.y + 1] * w.y + u_joints[i.z + 1] * w.z + u_joints[i.w + 1] * w.w;
    vec4 r2 = u_joints[i.x + 2] * w.x + u_joints[i.y + 2] * w.y + u_joints[i.z + 2] * w.z + u_joints[i.w + 2] * w.w;
    vec4 p = vec4(in_Position, 1.0);
    vec4 world = gm_Matrices[MATRIX_WORLD] * vec4(dot(r0, p), dot(r1, p), dot(r2, p), 1.0);
    vec3 n = normalize((gm_Matrices[MATRIX_WORLD] * vec4(dot(r0.xyz, in_Normal), dot(r1.xyz, in_Normal), dot(r2.xyz, in_Normal), 0.0)).xyz + in_Colour.rgb * 0.0);
    world.xyz += n * u_push.x;
    vec4 clip = gm_Matrices[MATRIX_PROJECTION] * (gm_Matrices[MATRIX_VIEW] * world);
    vec2 side = (gm_Matrices[MATRIX_PROJECTION] * (gm_Matrices[MATRIX_VIEW] * vec4(n, 0.0))).xy;
    clip.xy += normalize(side * vec2(u_push.z, 1.0) + vec2(0.000001)) * vec2(1.0 / u_push.z, 1.0) * u_push.y * clip.w;
    gl_Position = clip;
    v_world = world.xyz;
    v_normal = n;
    v_uv = in_TextureCoord;
}
