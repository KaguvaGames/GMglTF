// GMglTF core: the model kept in memory after import (glTF 2.0 / GLB through cgltf, FBX / OBJ through ufbx).
//
// Everything is converted at import time into one simple representation that the rest of the extension uses:
//  - primitives are triangle lists without indices (strips and fans are expanded, indices resolved),
//  - every node has a translation / rotation / scale (a node matrix is decomposed),
//  - animations are channels of key frames per node property (FBX animation is baked into such channels),
//  - the axis conversion asked for at load (GltfAxes) is applied to all of it once.
// This file and the other files of src/core are plain C++17 with no GameMaker dependency: they are compiled into the
// native library and into the WebAssembly module of the HTML5 build.
#pragma once

#include <cstdint>
#include <string>
#include <vector>

namespace gltfx
{

// Error codes, the same numbers as the GltfError enum of the GML API.
enum Error : std::int32_t
{
    kOk = 0,
    kInvalidHandle = -1,
    kInvalidArgument = -2,
    kFileNotFound = -3,
    kInvalidFile = -4,
    kUnsupportedFormat = -5,
    kMissingData = -6,
    kOutOfRange = -7,
    kBufferTooSmall = -8,
    kOutOfMemory = -9,
    kTooManyOpen = -10,
    kNotReady = -11,
    kBusy = -12,
    kInternal = -13,
};

// Axis conventions offered at load (the GltfAxes enum).
enum Axes : std::int32_t
{
    kAxesGltf = 0,           // as in the file: right-handed, +Y up, models face +Z
    kAxesYUpLeftHanded = 1,  // Z mirrored: left-handed, +Y up, models face -Z
    kAxesZUpLeftHanded = 2,  // Y and Z swapped: left-handed, +Z up, models face +Y (GameMaker's usual 3D setup)
    kAxesZUpRightHanded = 3, // rotated: right-handed, +Z up, models face -Y (Blender's convention)
};

// Load flags (the GltfLoad enum, combined with |).
enum LoadFlags : std::int32_t
{
    kLoadDefault = 0,
    kLoadGenerateTangents = 1,   // make tangents for primitives that have normals and texcoords but no tangents
    kLoadFlipV = 2,              // v = 1 - v on every texcoord (glTF's v already matches GameMaker's: top = 0)
    kLoadNoImages = 4,           // skip reading external image files (the uri is still reported)
    kLoadMergeFbxMaterials = 8,  // reserved
};

// Vertex attributes (the GltfVertex enum). The attributes of a vertex are written in this order.
enum VertexFlags : std::int32_t
{
    kVtxPosition = 1,   // 3 x f32
    kVtxNormal = 2,     // 3 x f32
    kVtxColour = 4,     // 4 x u8 (r, g, b, a): vertex_format_add_colour
    kVtxTexcoord = 8,   // 2 x f32: vertex_format_add_texcoord
    kVtxTangent = 16,   // 4 x f32 (xyz, w = bitangent sign)
    kVtxTexcoord2 = 32, // 2 x f32 (second uv set)
    kVtxJoints = 64,    // 4 x u8 joint indices (normalized colour in shaders: index = value * 255)
    kVtxWeights = 128,  // 4 x f32 joint weights (sum 1)
    kVtxAll = 255,
};

int vertex_stride(std::int32_t flags);

struct TexRef
{
    int texture = -1;   // index into Model::textures, -1 = none
    int texcoord = 0;   // which uv set (0 or 1)
    float scale = 1.0f; // normal texture scale / occlusion strength
    bool has_transform = false; // KHR_texture_transform
    float offset[2] = { 0, 0 };
    float rotation = 0;
    float tscale[2] = { 1, 1 };
};

enum AlphaMode : int { kAlphaOpaque = 0, kAlphaMask = 1, kAlphaBlend = 2 };

struct Material
{
    std::string name;
    float base_color[4] = { 1, 1, 1, 1 };
    float metallic = 1.0f;
    float roughness = 1.0f;
    float emissive[3] = { 0, 0, 0 };
    float emissive_strength = 1.0f;
    int alpha_mode = kAlphaOpaque;
    float alpha_cutoff = 0.5f;
    bool double_sided = false;
    bool unlit = false;
    TexRef base_color_tex, metallic_roughness_tex, normal_tex, occlusion_tex, emissive_tex;
};

struct Image
{
    std::string name;
    std::string uri;         // as written in the file ("" when embedded)
    std::string path;        // the external file resolved against the model's folder ("" when embedded)
    std::string mime;        // "image/png", "image/jpeg", "image/webp", "image/ktx2"... ("" = unknown)
    std::vector<std::uint8_t> data; // the encoded file (embedded images, and external ones that were read)
};

// Sampler filters / wraps use the glTF numbers (9728 nearest, 9729 linear, 33071 clamp, 33648 mirror, 10497 repeat)
struct Texture
{
    std::string name;
    int image = -1;
    int mag_filter = 0, min_filter = 0;
    int wrap_s = 10497, wrap_t = 10497;
};

struct MorphTarget
{
    std::vector<float> pos, nrm, tan; // 3 floats per vertex each (deltas), empty when the target has none
};

struct Primitive
{
    int material = -1;
    int vertex_count = 0;         // triangle list: 3 per triangle
    std::vector<float> pos;       // 3 per vertex
    std::vector<float> nrm;       // 3 (empty = none)
    std::vector<float> tan;       // 4
    std::vector<float> uv0, uv1;  // 2
    std::vector<float> col;       // 4, 0..1
    std::vector<std::uint16_t> joints; // 4
    std::vector<float> weights;   // 4
    std::vector<MorphTarget> targets;
    float bmin[3] = { 0, 0, 0 }, bmax[3] = { 0, 0, 0 };
    int source_mode = 4;          // glTF mode it came from (4 triangles, 5 strip, 6 fan)
};

struct Mesh
{
    std::string name;
    std::vector<Primitive> prims;
    std::vector<float> weights;           // default morph weights
    std::vector<std::string> target_names; // from extras.targetNames when present
};

struct Node
{
    std::string name;
    int parent = -1;
    std::vector<int> children;
    float t[3] = { 0, 0, 0 };
    float r[4] = { 0, 0, 0, 1 }; // quaternion x y z w
    float s[3] = { 1, 1, 1 };
    int mesh = -1, skin = -1, camera = -1, light = -1;
    std::vector<float> weights; // morph weights of this node's mesh instance (rest)
};

struct Skin
{
    std::string name;
    std::vector<int> joints;
    std::vector<float> inverse_bind; // 16 per joint, column-major
    int skeleton = -1;
};

enum ChannelPath : int { kPathTranslation = 0, kPathRotation = 1, kPathScale = 2, kPathWeights = 3 };
enum Interp : int { kInterpLinear = 0, kInterpStep = 1, kInterpCubic = 2 };

struct Channel
{
    int node = -1;
    int path = kPathTranslation;
    int interp = kInterpLinear;
    int comps = 3;             // floats per key value (3, 4, or morph target count)
    std::vector<float> times;
    std::vector<float> values; // comps per key, or 3 * comps per key for cubic (in-tangent, value, out-tangent)
};

struct Animation
{
    std::string name;
    std::vector<Channel> channels;
    float start = 0.0f;    // first key time (times are kept as in the file)
    float duration = 0.0f; // last key time
};

struct Camera
{
    std::string name;
    int type = 0; // 0 perspective, 1 orthographic
    float yfov = 0.8f, aspect = 0.0f, znear = 0.1f, zfar = 0.0f; // zfar 0 = infinite
    float xmag = 1.0f, ymag = 1.0f;
};

struct Light
{
    std::string name;
    int type = 0; // 0 directional, 1 point, 2 spot
    float color[3] = { 1, 1, 1 };
    float intensity = 1.0f;
    float range = 0.0f; // 0 = infinite
    float inner_cone = 0.0f, outer_cone = 0.7853982f;
};

struct Scene
{
    std::string name;
    std::vector<int> roots;
};

struct Model
{
    std::string format;   // "gltf", "glb", "fbx", "obj"
    std::string base_dir; // folder external files are read from (with a trailing separator, or "")
    std::string generator, copyright, version;
    int axes = kAxesGltf;
    int flags = 0;
    float forward[3] = { 0, 0, 1 }, up[3] = { 0, 1, 0 }; // where the file's front (+Z) and up (+Y) ended up
    float cam_forward[3] = { 0, 0, -1 };                  // the local direction cameras and lights point to

    std::vector<Material> materials;
    std::vector<Image> images;
    std::vector<Texture> textures;
    std::vector<Mesh> meshes;
    std::vector<Node> nodes;
    std::vector<Skin> skins;
    std::vector<Animation> animations;
    std::vector<Camera> cameras;
    std::vector<Light> lights;
    std::vector<Scene> scenes;
    int scene = 0; // default scene

    std::vector<std::string> warnings;

    // filled by finalize(): rest pose world matrices and bounds of the default scene in world space
    std::vector<float> rest_world; // 16 per node
    std::vector<int> order;        // nodes, parents before children
    float bmin[3] = { 0, 0, 0 }, bmax[3] = { 0, 0, 0 };
    bool has_bounds = false;
};

// ---- math helpers (column-major 4x4, quaternions x y z w) ----
void mat_identity(float* m);
void mat_mul(const float* a, const float* b, float* out); // out = a * b (out may not alias)
void mat_from_trs(const float* t, const float* r, const float* s, float* out);
bool mat_invert(const float* m, float* out);
void mat_decompose(const float* m, float* t, float* r, float* s);
void quat_normalize(float* q);
void quat_slerp(const float* a, const float* b, float k, float* out);

// ---- import (gltfx_import_gltf.cpp / gltfx_import_ufbx.cpp) ----
// Reads files through read_file so the native build can read real files and the web build its memory files.
struct FileReader
{
    // Returns true and fills out with the whole file, or false when it can't be read
    bool (*read)(void* user, const std::string& path, std::vector<std::uint8_t>& out) = nullptr;
    void* user = nullptr;
};

// path: used to resolve external files (folder) and to guess the format when data is given.
// data: the whole file when already in memory (nullptr = read path through reader).
Error import_gltf(const std::string& path, const std::uint8_t* data, std::size_t size, const FileReader& reader, int flags,
                  Model& out, std::string& error);
Error import_ufbx(const std::string& path, const std::uint8_t* data, std::size_t size, const FileReader& reader, int flags,
                  Model& out, std::string& error);

// After import: axis conversion, missing normals / tangents, bounds, node order, rest pose.
void finalize(Model& m, int axes, int flags);

// ---- poses (gltfx_pose.cpp) ----
struct Pose
{
    int model = 0;   // the model handle it belongs to
    std::vector<float> t, r, s;  // 3 / 4 / 3 per node
    std::vector<std::vector<float>> weights; // per node (morph)
    std::vector<float> world;    // 16 per node, valid when !dirty
    bool dirty = true;
};

void pose_reset(const Model& m, Pose& p);
// Samples an animation at time (seconds, clamped or wrapped) and blends it in: weight 1 replaces, 0.5 is halfway.
void pose_apply(const Model& m, Pose& p, int anim, double time, float weight, bool loop);
void pose_update_world(const Model& m, Pose& p);
// Skinning matrices of skin: world(joint) * inverse_bind; layout 0 = 16 floats column-major, 1 = 12 floats (3 rows)
int pose_write_skin(const Model& m, Pose& p, int skin, int layout, float* out, int max_floats);

// ---- vertex output (gltfx_vertices.cpp) ----
// Writes the primitive as a triangle list with the attributes of flags. morph_weights: nullptr = mesh defaults.
// world: nullptr, or a 16-float matrix the positions / normals / tangents are transformed with.
// Returns the number of bytes written, or a negative Error.
std::int64_t write_vertices(const Model& m, int mesh, int prim, int flags, const float* morph_weights, int morph_count,
                            const float* world, std::uint8_t* out, std::int64_t capacity);

// ---- info (gltfx_info.cpp) ----
std::string model_info_json(const Model& m);

} // namespace gltfx
