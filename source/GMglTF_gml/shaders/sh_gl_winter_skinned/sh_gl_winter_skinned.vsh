// GMglTF demo: GPU skinning (GltfVertex.Skinned: position, normal, colour, texcoord, joints, weights).
// Joint matrices come from gltf_pose_write_skin(.., GltfMatrixLayout.Mat3x4, ..): 3 vec4 rows per joint.
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
attribute vec4 in_Colour1;        // joint indices (GltfVertex.Joints: 4 bytes read as a colour, 0-1)
attribute vec4 in_TextureCoord1;  // joint weights (GltfVertex.Weights)

#define MAX_JOINTS 64
uniform vec4 u_joints[MAX_JOINTS * 3];

varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_uv;

mat4 joint_matrix(float j)
{
    int i = int(j) * 3;
    vec4 r0 = u_joints[i];
    vec4 r1 = u_joints[i + 1];
    vec4 r2 = u_joints[i + 2];
    return mat4(r0.x, r1.x, r2.x, 0.0,
                r0.y, r1.y, r2.y, 0.0,
                r0.z, r1.z, r2.z, 0.0,
                r0.w, r1.w, r2.w, 1.0);
}

void main()
{
    vec4 j = floor(in_Colour1 * 255.0 + 0.5);
    vec4 w = in_TextureCoord1;
    mat4 skin = joint_matrix(j.x) * w.x + joint_matrix(j.y) * w.y + joint_matrix(j.z) * w.z + joint_matrix(j.w) * w.w;
    vec4 local = skin * vec4(in_Position, 1.0);
    vec4 world = gm_Matrices[MATRIX_WORLD] * local;
    gl_Position = gm_Matrices[MATRIX_PROJECTION] * gm_Matrices[MATRIX_VIEW] * world;
    v_world = world.xyz;
    v_normal = (gm_Matrices[MATRIX_WORLD] * (skin * vec4(in_Normal, 0.0))).xyz;
    v_colour = in_Colour;
    v_uv = in_TextureCoord;
}
