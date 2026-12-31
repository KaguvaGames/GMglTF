#include "gltfx_ops.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>

namespace gltfx::ops
{
using namespace gltfx::api;

namespace
{

template <class V>
bool in(const V& v, std::int32_t i, const char* what)
{
    if (i < 0 || static_cast<std::size_t>(i) >= v.size())
    {
        set_error(kOutOfRange, std::string(what) + " index " + std::to_string(i) + " out of range (0-" + std::to_string(static_cast<long long>(v.size()) - 1) + ")");
        return false;
    }
    return true;
}

const Primitive* prim_of(std::int32_t model, std::int32_t mesh, std::int32_t prim)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->meshes, mesh, "mesh")) return nullptr;
    const Mesh& me = m->meshes[static_cast<std::size_t>(mesh)];
    if (!in(me.prims, prim, "primitive")) return nullptr;
    return &me.prims[static_cast<std::size_t>(prim)];
}

const Node* node_of(std::int32_t model, std::int32_t node)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->nodes, node, "node")) return nullptr;
    return &m->nodes[static_cast<std::size_t>(node)];
}

} // namespace

std::string model_info_json(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? gltfx::model_info_json(*m) : std::string();
}

std::string get_format(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? m->format : std::string();
}

double get_bounds(std::int32_t model, std::int32_t index)
{
    const Model* m = get(model);
    if (m == nullptr) return 0.0;
    if (index < 0 || index > 5)
    {
        set_error(kOutOfRange, "bounds index is 0-5 (min x, y, z, max x, y, z)");
        return 0.0;
    }
    return index < 3 ? m->bmin[index] : m->bmax[index - 3];
}

std::int32_t scene_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->scenes.size()) : 0;
}

std::int32_t scene_default(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? m->scene : -1;
}

std::int32_t warning_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->warnings.size()) : 0;
}

std::string warning(std::int32_t model, std::int32_t index)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->warnings, index, "warning")) return std::string();
    return m->warnings[static_cast<std::size_t>(index)];
}

std::int32_t mesh_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->meshes.size()) : 0;
}

std::string mesh_name(std::int32_t model, std::int32_t mesh)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->meshes, mesh, "mesh")) return std::string();
    return m->meshes[static_cast<std::size_t>(mesh)].name;
}

std::int32_t primitive_count(std::int32_t model, std::int32_t mesh)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->meshes, mesh, "mesh")) return 0;
    return static_cast<std::int32_t>(m->meshes[static_cast<std::size_t>(mesh)].prims.size());
}

std::int32_t primitive_vertex_count(std::int32_t model, std::int32_t mesh, std::int32_t prim)
{
    const Primitive* p = prim_of(model, mesh, prim);
    return p != nullptr ? p->vertex_count : 0;
}

std::int32_t primitive_material(std::int32_t model, std::int32_t mesh, std::int32_t prim)
{
    const Primitive* p = prim_of(model, mesh, prim);
    return p != nullptr ? p->material : -1;
}

bool primitive_has(std::int32_t model, std::int32_t mesh, std::int32_t prim, std::int32_t attribute)
{
    const Primitive* p = prim_of(model, mesh, prim);
    if (p == nullptr) return false;
    switch (attribute)
    {
    case kVtxPosition:
        return p->vertex_count > 0;
    case kVtxNormal:
        return !p->nrm.empty();
    case kVtxColour:
        return !p->col.empty();
    case kVtxTexcoord:
        return !p->uv0.empty();
    case kVtxTangent:
        return !p->tan.empty();
    case kVtxTexcoord2:
        return !p->uv1.empty();
    case kVtxJoints:
    case kVtxWeights:
        return !p->joints.empty();
    default:
        set_error(kInvalidArgument, "attribute must be one GltfVertex value");
        return false;
    }
}

std::int32_t primitive_target_count(std::int32_t model, std::int32_t mesh, std::int32_t prim)
{
    const Primitive* p = prim_of(model, mesh, prim);
    return p != nullptr ? static_cast<std::int32_t>(p->targets.size()) : 0;
}

std::int32_t vertex_count_total(std::int32_t model)
{
    const Model* m = get(model);
    if (m == nullptr) return 0;
    std::int64_t n = 0;
    for (const Mesh& me : m->meshes)
        for (const Primitive& p : me.prims) n += p.vertex_count;
    return static_cast<std::int32_t>(std::min<std::int64_t>(n, 0x7FFFFFFF));
}

std::int64_t primitive_write(std::int32_t model, std::int32_t mesh, std::int32_t prim, std::int32_t flags, std::int32_t pose,
                             std::int32_t node, bool bake_transform, std::uint8_t* out, std::int64_t capacity)
{
    Model* m = get(model);
    if (m == nullptr) return kInvalidHandle;
    const Primitive* p = prim_of(model, mesh, prim);
    if (p == nullptr) return kOutOfRange;
    if ((flags & ~kVtxAll) != 0)
    {
        set_error(kInvalidArgument, "flags must be GltfVertex values combined with |");
        return kInvalidArgument;
    }
    const std::int64_t need = static_cast<std::int64_t>(vertex_stride(flags)) * p->vertex_count;
    if (out == nullptr) return need;
    if (capacity < need)
    {
        set_error(kBufferTooSmall, "the buffer needs " + std::to_string(need) + " bytes from the offset");
        return kBufferTooSmall;
    }
    Pose* ps = nullptr;
    if (pose != 0)
    {
        Model* pm = nullptr;
        ps = get_pose(pose, &pm);
        if (ps == nullptr) return kInvalidHandle;
        if (pm != m)
        {
            set_error(kInvalidArgument, "the pose belongs to another model");
            return kInvalidArgument;
        }
    }
    if ((ps != nullptr || bake_transform) && !in(m->nodes, node, "node")) return kOutOfRange;
    const float* weights = nullptr;
    int wcount = 0;
    if (ps != nullptr)
    {
        const std::vector<float>& w = ps->weights[static_cast<std::size_t>(node)];
        weights = w.data();
        wcount = static_cast<int>(w.size());
    }
    else if (node >= 0 && node < static_cast<std::int32_t>(m->nodes.size()) && !m->nodes[static_cast<std::size_t>(node)].weights.empty())
    {
        weights = m->nodes[static_cast<std::size_t>(node)].weights.data();
        wcount = static_cast<int>(m->nodes[static_cast<std::size_t>(node)].weights.size());
    }
    const float* world = nullptr;
    if (bake_transform)
    {
        if (ps != nullptr)
        {
            pose_update_world(*m, *ps);
            world = &ps->world[static_cast<std::size_t>(node) * 16];
        }
        else world = &m->rest_world[static_cast<std::size_t>(node) * 16];
    }
    static const float kNoWeights = 0.0f;
    if (weights == nullptr && ps != nullptr) weights = &kNoWeights; // pose with no weights: base shape
    const std::int64_t r = write_vertices(*m, mesh, prim, flags, weights, wcount, world, out, capacity);
    if (r < 0) set_error(static_cast<std::int32_t>(r), "could not write the vertices");
    return r;
}

std::int32_t node_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->nodes.size()) : 0;
}

std::string node_name(std::int32_t model, std::int32_t node)
{
    const Node* n = node_of(model, node);
    return n != nullptr ? n->name : std::string();
}

std::int32_t node_find(std::int32_t model, const std::string& name)
{
    const Model* m = get(model);
    if (m == nullptr) return -1;
    for (std::size_t i = 0; i < m->nodes.size(); ++i)
        if (m->nodes[i].name == name) return static_cast<std::int32_t>(i);
    set_error(kOutOfRange, "no node named " + name);
    return -1;
}

std::int32_t node_parent(std::int32_t model, std::int32_t node)
{
    const Node* n = node_of(model, node);
    return n != nullptr ? n->parent : -1;
}

std::int32_t node_child_count(std::int32_t model, std::int32_t node)
{
    const Node* n = node_of(model, node);
    return n != nullptr ? static_cast<std::int32_t>(n->children.size()) : 0;
}

std::int32_t node_child(std::int32_t model, std::int32_t node, std::int32_t index)
{
    const Node* n = node_of(model, node);
    if (n == nullptr || !in(n->children, index, "child")) return -1;
    return n->children[static_cast<std::size_t>(index)];
}

std::int32_t node_mesh(std::int32_t model, std::int32_t node)
{
    const Node* n = node_of(model, node);
    return n != nullptr ? n->mesh : -1;
}

std::int32_t node_skin(std::int32_t model, std::int32_t node)
{
    const Node* n = node_of(model, node);
    return n != nullptr ? n->skin : -1;
}

std::int32_t node_camera(std::int32_t model, std::int32_t node)
{
    const Node* n = node_of(model, node);
    return n != nullptr ? n->camera : -1;
}

std::int32_t node_light(std::int32_t model, std::int32_t node)
{
    const Node* n = node_of(model, node);
    return n != nullptr ? n->light : -1;
}

double node_world(std::int32_t model, std::int32_t node, std::int32_t element)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->nodes, node, "node")) return 0.0;
    if (element < 0 || element > 15)
    {
        set_error(kOutOfRange, "matrix element is 0-15");
        return 0.0;
    }
    return m->rest_world[static_cast<std::size_t>(node) * 16 + static_cast<std::size_t>(element)];
}

std::int32_t material_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->materials.size()) : 0;
}

std::string material_name(std::int32_t model, std::int32_t material)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->materials, material, "material")) return std::string();
    return m->materials[static_cast<std::size_t>(material)].name;
}

std::int32_t texture_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->textures.size()) : 0;
}

std::int32_t texture_image(std::int32_t model, std::int32_t texture)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->textures, texture, "texture")) return -1;
    return m->textures[static_cast<std::size_t>(texture)].image;
}

std::int32_t image_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->images.size()) : 0;
}

std::string image_mime(std::int32_t model, std::int32_t image)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->images, image, "image")) return std::string();
    return m->images[static_cast<std::size_t>(image)].mime;
}

std::string image_path(std::int32_t model, std::int32_t image)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->images, image, "image")) return std::string();
    return m->images[static_cast<std::size_t>(image)].path;
}

const std::vector<std::uint8_t>* image_data(std::int32_t model, std::int32_t image)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->images, image, "image")) return nullptr;
    return &m->images[static_cast<std::size_t>(image)].data;
}

std::int32_t image_size(std::int32_t model, std::int32_t image)
{
    const std::vector<std::uint8_t>* d = image_data(model, image);
    return d != nullptr ? static_cast<std::int32_t>(d->size()) : 0;
}

std::int64_t image_write(std::int32_t model, std::int32_t image, std::uint8_t* out, std::int64_t capacity)
{
    const std::vector<std::uint8_t>* d = image_data(model, image);
    if (d == nullptr) return last_error_code();
    if (d->empty())
    {
        set_error(kMissingData, "the image has no data (an external file that was not found, or GltfLoad.NoImages)");
        return kMissingData;
    }
    if (out == nullptr || capacity < static_cast<std::int64_t>(d->size()))
    {
        set_error(kBufferTooSmall, "the buffer needs " + std::to_string(d->size()) + " bytes from the offset");
        return kBufferTooSmall;
    }
    std::memcpy(out, d->data(), d->size());
    return static_cast<std::int64_t>(d->size());
}

std::int32_t image_save(std::int32_t model, std::int32_t image, const std::string& path)
{
    const std::vector<std::uint8_t>* d = image_data(model, image);
    if (d == nullptr) return last_error_code();
    if (d->empty())
    {
        set_error(kMissingData, "the image has no data");
        return kMissingData;
    }
    std::FILE* f = std::fopen(path.c_str(), "wb");
    if (f == nullptr)
    {
        set_error(kFileNotFound, "can't write " + path);
        return kFileNotFound;
    }
    const std::size_t n = std::fwrite(d->data(), 1, d->size(), f);
    std::fclose(f);
    if (n != d->size())
    {
        set_error(kFileNotFound, "write failed: " + path);
        return kFileNotFound;
    }
    return kOk;
}

std::int32_t skin_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->skins.size()) : 0;
}

std::int32_t skin_joint_count(std::int32_t model, std::int32_t skin)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->skins, skin, "skin")) return 0;
    return static_cast<std::int32_t>(m->skins[static_cast<std::size_t>(skin)].joints.size());
}

std::int32_t skin_joint(std::int32_t model, std::int32_t skin, std::int32_t index)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->skins, skin, "skin")) return -1;
    const Skin& s = m->skins[static_cast<std::size_t>(skin)];
    if (!in(s.joints, index, "joint")) return -1;
    return s.joints[static_cast<std::size_t>(index)];
}

std::int32_t animation_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->animations.size()) : 0;
}

std::string animation_name(std::int32_t model, std::int32_t anim)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->animations, anim, "animation")) return std::string();
    return m->animations[static_cast<std::size_t>(anim)].name;
}

double animation_duration(std::int32_t model, std::int32_t anim)
{
    const Model* m = get(model);
    if (m == nullptr || !in(m->animations, anim, "animation")) return 0.0;
    return m->animations[static_cast<std::size_t>(anim)].duration;
}

std::int32_t animation_find(std::int32_t model, const std::string& name)
{
    const Model* m = get(model);
    if (m == nullptr) return -1;
    for (std::size_t i = 0; i < m->animations.size(); ++i)
        if (m->animations[i].name == name) return static_cast<std::int32_t>(i);
    set_error(kOutOfRange, "no animation named " + name);
    return -1;
}

std::int32_t camera_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->cameras.size()) : 0;
}

std::int32_t light_count(std::int32_t model)
{
    const Model* m = get(model);
    return m != nullptr ? static_cast<std::int32_t>(m->lights.size()) : 0;
}

// ---- poses ----

std::int32_t pose_reset(std::int32_t pose)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr) return kInvalidHandle;
    gltfx::pose_reset(*m, *p);
    return kOk;
}

std::int32_t pose_apply(std::int32_t pose, std::int32_t anim, double time, double weight, bool loop)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr) return kInvalidHandle;
    if (!in(m->animations, anim, "animation")) return kOutOfRange;
    if (!std::isfinite(time) || !std::isfinite(weight))
    {
        set_error(kInvalidArgument, "time and weight must be numbers");
        return kInvalidArgument;
    }
    gltfx::pose_apply(*m, *p, anim, time, static_cast<float>(weight), loop);
    return kOk;
}

std::int32_t pose_blend(std::int32_t pose, std::int32_t anim_a, double time_a, std::int32_t anim_b, double time_b, double blend, bool loop)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr) return kInvalidHandle;
    if (!in(m->animations, anim_a, "animation")) return kOutOfRange;
    if (anim_b >= 0 && !in(m->animations, anim_b, "animation")) return kOutOfRange;
    gltfx::pose_reset(*m, *p);
    gltfx::pose_apply(*m, *p, anim_a, time_a, 1.0f, loop);
    if (anim_b >= 0) gltfx::pose_apply(*m, *p, anim_b, time_b, static_cast<float>(std::clamp(blend, 0.0, 1.0)), loop);
    return kOk;
}

std::int32_t pose_set_translation(std::int32_t pose, std::int32_t node, double x, double y, double z)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr) return kInvalidHandle;
    if (!in(m->nodes, node, "node")) return kOutOfRange;
    float* t = &p->t[static_cast<std::size_t>(node) * 3];
    t[0] = static_cast<float>(x);
    t[1] = static_cast<float>(y);
    t[2] = static_cast<float>(z);
    p->dirty = true;
    return kOk;
}

std::int32_t pose_set_rotation(std::int32_t pose, std::int32_t node, double x, double y, double z, double w)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr) return kInvalidHandle;
    if (!in(m->nodes, node, "node")) return kOutOfRange;
    float* r = &p->r[static_cast<std::size_t>(node) * 4];
    r[0] = static_cast<float>(x);
    r[1] = static_cast<float>(y);
    r[2] = static_cast<float>(z);
    r[3] = static_cast<float>(w);
    quat_normalize(r);
    p->dirty = true;
    return kOk;
}

std::int32_t pose_set_rotations(std::int32_t pose, const std::uint8_t* data, std::int64_t size, std::int32_t count)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr) return kInvalidHandle;
    if (count < 0)
    {
        set_error(kInvalidArgument, "the count of rotations is negative");
        return kInvalidArgument;
    }
    const std::int64_t need = static_cast<std::int64_t>(count) * 20;
    if (size < need || (need > 0 && data == nullptr))
    {
        set_error(kBufferTooSmall, "the rotations need " + std::to_string(need) + " bytes from the offset");
        return kBufferTooSmall;
    }
    std::int32_t node = 0;
    for (std::int64_t i = 0; i < need; i += 20)
    {
        std::memcpy(&node, data + i, 4);
        if (!in(m->nodes, node, "node")) return kOutOfRange;
    }
    for (std::int64_t i = 0; i < need; i += 20)
    {
        std::memcpy(&node, data + i, 4);
        float* r = &p->r[static_cast<std::size_t>(node) * 4];
        std::memcpy(r, data + i + 4, 16);
        quat_normalize(r);
    }
    if (count > 0) p->dirty = true;
    return kOk;
}

std::int32_t pose_set_scale(std::int32_t pose, std::int32_t node, double x, double y, double z)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr) return kInvalidHandle;
    if (!in(m->nodes, node, "node")) return kOutOfRange;
    float* s = &p->s[static_cast<std::size_t>(node) * 3];
    s[0] = static_cast<float>(x);
    s[1] = static_cast<float>(y);
    s[2] = static_cast<float>(z);
    p->dirty = true;
    return kOk;
}

std::int32_t pose_set_weight(std::int32_t pose, std::int32_t node, std::int32_t index, double value)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr) return kInvalidHandle;
    if (!in(m->nodes, node, "node")) return kOutOfRange;
    std::vector<float>& w = p->weights[static_cast<std::size_t>(node)];
    if (index < 0 || index > 1023)
    {
        set_error(kOutOfRange, "morph target index out of range");
        return kOutOfRange;
    }
    if (static_cast<std::size_t>(index) >= w.size()) w.resize(static_cast<std::size_t>(index) + 1, 0.0f);
    w[static_cast<std::size_t>(index)] = static_cast<float>(value);
    return kOk;
}

double pose_get_weight(std::int32_t pose, std::int32_t node, std::int32_t index)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr || !in(m->nodes, node, "node")) return 0.0;
    const std::vector<float>& w = p->weights[static_cast<std::size_t>(node)];
    return index >= 0 && static_cast<std::size_t>(index) < w.size() ? w[static_cast<std::size_t>(index)] : 0.0;
}

double pose_node_world(std::int32_t pose, std::int32_t node, std::int32_t element)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr || !in(m->nodes, node, "node")) return 0.0;
    if (element < 0 || element > 15)
    {
        set_error(kOutOfRange, "matrix element is 0-15");
        return 0.0;
    }
    pose_update_world(*m, *p);
    return p->world[static_cast<std::size_t>(node) * 16 + static_cast<std::size_t>(element)];
}

std::int32_t pose_model(std::int32_t pose)
{
    Pose* p = get_pose(pose, nullptr);
    return p != nullptr ? p->model : kInvalidHandle;
}

std::int64_t pose_write_skin(std::int32_t pose, std::int32_t skin, std::int32_t layout, std::uint8_t* out, std::int64_t capacity)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr) return kInvalidHandle;
    if (!in(m->skins, skin, "skin")) return kOutOfRange;
    if (layout != 0 && layout != 1)
    {
        set_error(kInvalidArgument, "layout must be a GltfMatrixLayout value");
        return kInvalidArgument;
    }
    const std::int64_t need = static_cast<std::int64_t>(m->skins[static_cast<std::size_t>(skin)].joints.size()) * (layout == 1 ? 12 : 16) * 4;
    if (out == nullptr) return need;
    if (capacity < need)
    {
        set_error(kBufferTooSmall, "the buffer needs " + std::to_string(need) + " bytes from the offset");
        return kBufferTooSmall;
    }
    std::vector<float> tmp(static_cast<std::size_t>(need / 4));
    const int r = gltfx::pose_write_skin(*m, *p, skin, layout, tmp.data(), static_cast<int>(tmp.size()));
    if (r < 0) return r;
    if (need > 0) std::memcpy(out, tmp.data(), static_cast<std::size_t>(need));
    return need;
}

std::int64_t pose_write_nodes(std::int32_t pose, std::uint8_t* out, std::int64_t capacity)
{
    Model* m = nullptr;
    Pose* p = get_pose(pose, &m);
    if (p == nullptr) return kInvalidHandle;
    const std::int64_t need = static_cast<std::int64_t>(m->nodes.size()) * 64;
    if (out == nullptr) return need;
    if (capacity < need)
    {
        set_error(kBufferTooSmall, "the buffer needs " + std::to_string(need) + " bytes from the offset");
        return kBufferTooSmall;
    }
    pose_update_world(*m, *p);
    if (need > 0) std::memcpy(out, p->world.data(), static_cast<std::size_t>(need));
    return need;
}

} // namespace gltfx::ops
