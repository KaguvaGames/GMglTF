// GMglTF core: FBX (binary / ASCII, 6100-7700) and OBJ (+ .mtl) import through ufbx.
//
// ufbx converts the file to glTF's conventions (right-handed, +Y up, meters, cameras and lights looking down -Z), so
// the result goes through the same finalize() as a glTF file. Animation stacks are baked into linear key frames
// (30 per second plus every original key). FBX blend shapes are not imported yet (glTF morph targets are).
#include "gltfx_model.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <map>

#if defined(_MSC_VER)
#pragma warning(push, 0)
#elif defined(__clang__)
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Weverything"
#elif defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wall"
#pragma GCC diagnostic ignored "-Wextra"
#endif
#include "ufbx.h"
#if defined(_MSC_VER)
#pragma warning(pop)
#elif defined(__clang__)
#pragma clang diagnostic pop
#elif defined(__GNUC__)
#pragma GCC diagnostic pop
#endif

namespace gltfx
{
namespace
{

std::string str(const ufbx_string& s)
{
    return std::string(s.data != nullptr ? s.data : "", s.length);
}

std::string lower_ext(const std::string& path)
{
    const std::size_t dot = path.find_last_of('.');
    std::string e = dot == std::string::npos ? std::string() : path.substr(dot + 1);
    for (char& c : e) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return e;
}

std::string dir_of(const std::string& path)
{
    const std::size_t s = path.find_last_of("/\\");
    return s == std::string::npos ? std::string() : path.substr(0, s + 1);
}

// External files (.mtl, textures referenced by ufbx itself) through our reader
bool open_file(void* user, ufbx_stream* stream, const char* path, size_t path_len, const ufbx_open_file_info* /*info*/)
{
    const FileReader* r = static_cast<const FileReader*>(user);
    std::vector<std::uint8_t> bytes;
    if (r == nullptr || r->read == nullptr || !r->read(r->user, std::string(path, path_len), bytes)) return false;
    ufbx_open_memory_opts mo = {};
    mo.no_copy = false;
    return ufbx_open_memory(stream, bytes.data(), bytes.size(), &mo, nullptr);
}

void col4(const ufbx_material_map& map, float* out)
{
    out[0] = static_cast<float>(map.value_vec4.x);
    out[1] = static_cast<float>(map.value_vec4.y);
    out[2] = static_cast<float>(map.value_vec4.z);
    out[3] = map.value_components >= 4 ? static_cast<float>(map.value_vec4.w) : 1.0f;
}

void mat_from_ufbx(const ufbx_matrix& u, float* m)
{
    for (int c = 0; c < 4; ++c)
    {
        m[c * 4 + 0] = static_cast<float>(u.cols[c].x);
        m[c * 4 + 1] = static_cast<float>(u.cols[c].y);
        m[c * 4 + 2] = static_cast<float>(u.cols[c].z);
        m[c * 4 + 3] = c == 3 ? 1.0f : 0.0f;
    }
}

} // namespace

Error import_ufbx(const std::string& path, const std::uint8_t* data, std::size_t size, const FileReader& reader, int flags, Model& m,
                  std::string& error)
{
    std::vector<std::uint8_t> file;
    if (data == nullptr)
    {
        if (reader.read == nullptr || !reader.read(reader.user, path, file))
        {
            error = "can't open " + path;
            return kFileNotFound;
        }
        data = file.data();
        size = file.size();
    }
    const std::string ext = lower_ext(path);
    ufbx_load_opts opts = {};
    opts.target_axes = ufbx_axes_right_handed_y_up;
    opts.target_unit_meters = 1.0f;
    opts.space_conversion = UFBX_SPACE_CONVERSION_MODIFY_GEOMETRY;
    opts.geometry_transform_handling = UFBX_GEOMETRY_TRANSFORM_HANDLING_MODIFY_GEOMETRY;
    opts.target_camera_axes = ufbx_axes_right_handed_y_up;
    opts.target_light_axes = ufbx_axes_right_handed_y_up;
    opts.generate_missing_normals = true;
    opts.load_external_files = true;
    opts.ignore_missing_external_files = true;
    opts.open_file_cb.fn = open_file;
    opts.open_file_cb.user = const_cast<FileReader*>(&reader);
    opts.filename.data = path.c_str();
    opts.filename.length = path.size();
    if (ext == "obj") opts.file_format = UFBX_FILE_FORMAT_OBJ;
    else if (ext == "fbx") opts.file_format = UFBX_FILE_FORMAT_FBX;

    ufbx_error uerr = {};
    ufbx_scene* sc = ufbx_load_memory(data, size, &opts, &uerr);
    if (sc == nullptr)
    {
        char buf[512];
        ufbx_format_error(buf, sizeof(buf), &uerr);
        error = std::string("ufbx: ") + buf;
        const char* nl = std::strchr(buf, '\n');
        if (nl != nullptr) error = std::string("ufbx: ") + std::string(buf, static_cast<std::size_t>(nl - buf));
        return uerr.type == UFBX_ERROR_OUT_OF_MEMORY ? kOutOfMemory : (uerr.type == UFBX_ERROR_UNRECOGNIZED_FILE_FORMAT ? kUnsupportedFormat : kInvalidFile);
    }
    struct Free
    {
        ufbx_scene* s;
        ~Free() { ufbx_free_scene(s); }
    } guard{ sc };

    m.base_dir = dir_of(path);
    m.format = sc->metadata.file_format == UFBX_FILE_FORMAT_OBJ ? "obj" : "fbx";
    m.generator = str(sc->metadata.creator);
    m.version = std::to_string(sc->metadata.version);

    // textures -> images 1:1
    m.images.resize(sc->textures.count);
    m.textures.resize(sc->textures.count);
    for (size_t i = 0; i < sc->textures.count; ++i)
    {
        const ufbx_texture* t = sc->textures.data[i];
        Image& im = m.images[i];
        im.name = str(t->name);
        im.uri = str(t->relative_filename);
        im.path = str(t->filename);
        if (t->content.size > 0)
        {
            const std::uint8_t* b = static_cast<const std::uint8_t*>(t->content.data);
            im.data.assign(b, b + t->content.size);
        }
        else if (!(flags & kLoadNoImages) && !im.path.empty() && reader.read != nullptr)
        {
            if (!reader.read(reader.user, im.path, im.data))
            {
                // exporters often write absolute paths from another machine: try the file name next to the model
                const std::string base = im.path.substr(im.path.find_last_of("/\\") == std::string::npos ? 0 : im.path.find_last_of("/\\") + 1);
                if (reader.read(reader.user, m.base_dir + base, im.data)) im.path = m.base_dir + base;
                else m.warnings.push_back("texture file not found: " + im.path);
            }
        }
        const std::string e = lower_ext(im.path.empty() ? im.uri : im.path);
        im.mime = e == "png" ? "image/png" : (e == "jpg" || e == "jpeg") ? "image/jpeg" : e == "tga" ? "image/x-tga" : e == "dds" ? "image/vnd-ms.dds" : "";
        if (im.data.size() >= 4 && im.data[0] == 0x89 && im.data[1] == 'P') im.mime = "image/png";
        if (im.data.size() >= 3 && im.data[0] == 0xFF && im.data[1] == 0xD8) im.mime = "image/jpeg";
        Texture& tx = m.textures[i];
        tx.name = im.name;
        tx.image = static_cast<int>(i);
        tx.min_filter = 9987;
        tx.mag_filter = 9729;
        tx.wrap_s = t->wrap_u == UFBX_WRAP_CLAMP ? 33071 : 10497;
        tx.wrap_t = t->wrap_v == UFBX_WRAP_CLAMP ? 33071 : 10497;
    }
    auto tex_index = [&](const ufbx_texture* t) -> int {
        if (t == nullptr) return -1;
        return static_cast<int>(t->typed_id);
    };

    // materials
    m.materials.resize(sc->materials.count);
    for (size_t i = 0; i < sc->materials.count; ++i)
    {
        const ufbx_material* um = sc->materials.data[i];
        Material& mt = m.materials[i];
        mt.name = str(um->name);
        if (um->pbr.base_color.has_value) col4(um->pbr.base_color, mt.base_color);
        if (um->pbr.base_factor.has_value)
            for (int k = 0; k < 3; ++k) mt.base_color[k] *= static_cast<float>(um->pbr.base_factor.value_real);
        if (um->pbr.opacity.has_value) mt.base_color[3] = static_cast<float>(um->pbr.opacity.value_real);
        mt.metallic = um->pbr.metalness.has_value ? static_cast<float>(um->pbr.metalness.value_real) : 0.0f;
        mt.roughness = um->pbr.roughness.has_value ? static_cast<float>(um->pbr.roughness.value_real) : 0.8f;
        if (um->pbr.emission_color.has_value)
        {
            const float f = um->pbr.emission_factor.has_value ? static_cast<float>(um->pbr.emission_factor.value_real) : 1.0f;
            mt.emissive[0] = static_cast<float>(um->pbr.emission_color.value_vec3.x) * f;
            mt.emissive[1] = static_cast<float>(um->pbr.emission_color.value_vec3.y) * f;
            mt.emissive[2] = static_cast<float>(um->pbr.emission_color.value_vec3.z) * f;
        }
        mt.base_color_tex.texture = tex_index(um->pbr.base_color.texture);
        mt.normal_tex.texture = tex_index(um->pbr.normal_map.texture);
        mt.occlusion_tex.texture = tex_index(um->pbr.ambient_occlusion.texture);
        mt.emissive_tex.texture = tex_index(um->pbr.emission_color.texture);
        mt.metallic_roughness_tex.texture = tex_index(um->pbr.roughness.texture);
        if (mt.base_color[3] < 0.999f || (um->pbr.opacity.texture != nullptr)) mt.alpha_mode = kAlphaBlend;
        mt.double_sided = false;
    }

    // nodes (ufbx's root node becomes node 0)
    m.nodes.resize(sc->nodes.count);
    for (size_t i = 0; i < sc->nodes.count; ++i)
    {
        const ufbx_node* un = sc->nodes.data[i];
        Node& n = m.nodes[i];
        n.name = un->is_root ? std::string("RootNode") : str(un->name);
        n.parent = un->parent != nullptr ? static_cast<int>(un->parent->typed_id) : -1;
        for (size_t k = 0; k < un->children.count; ++k) n.children.push_back(static_cast<int>(un->children.data[k]->typed_id));
        const ufbx_transform& lt = un->local_transform;
        n.t[0] = static_cast<float>(lt.translation.x);
        n.t[1] = static_cast<float>(lt.translation.y);
        n.t[2] = static_cast<float>(lt.translation.z);
        n.r[0] = static_cast<float>(lt.rotation.x);
        n.r[1] = static_cast<float>(lt.rotation.y);
        n.r[2] = static_cast<float>(lt.rotation.z);
        n.r[3] = static_cast<float>(lt.rotation.w);
        n.s[0] = static_cast<float>(lt.scale.x);
        n.s[1] = static_cast<float>(lt.scale.y);
        n.s[2] = static_cast<float>(lt.scale.z);
        n.mesh = un->mesh != nullptr ? static_cast<int>(un->mesh->typed_id) : -1;
        n.camera = un->camera != nullptr ? static_cast<int>(un->camera->typed_id) : -1;
        n.light = un->light != nullptr ? static_cast<int>(un->light->typed_id) : -1;
    }
    m.scenes.resize(1);
    m.scenes[0].name = "Scene";
    m.scenes[0].roots.push_back(sc->root_node != nullptr ? static_cast<int>(sc->root_node->typed_id) : 0);
    m.scene = 0;

    // meshes: one primitive per material part; skins: one per skin deformer
    std::map<const ufbx_skin_deformer*, int> skin_of;
    m.meshes.resize(sc->meshes.count);
    std::vector<uint32_t> tri;
    for (size_t i = 0; i < sc->meshes.count; ++i)
    {
        const ufbx_mesh* um = sc->meshes.data[i];
        Mesh& me = m.meshes[i];
        me.name = str(um->name);
        tri.resize(um->max_face_triangles * 3);
        const ufbx_skin_deformer* skin = um->skin_deformers.count > 0 ? um->skin_deformers.data[0] : nullptr;
        if (skin != nullptr && skin_of.find(skin) == skin_of.end())
        {
            Skin s;
            s.name = str(skin->name);
            for (size_t c = 0; c < skin->clusters.count; ++c)
            {
                const ufbx_skin_cluster* cl = skin->clusters.data[c];
                s.joints.push_back(cl->bone_node != nullptr ? static_cast<int>(cl->bone_node->typed_id) : -1);
                float ibm[16];
                mat_from_ufbx(cl->geometry_to_bone, ibm);
                s.inverse_bind.insert(s.inverse_bind.end(), ibm, ibm + 16);
            }
            skin_of[skin] = static_cast<int>(m.skins.size());
            m.skins.push_back(std::move(s));
        }
        if (um->blend_deformers.count > 0) m.warnings.push_back("mesh " + me.name + ": FBX blend shapes are not imported");
        const ufbx_uv_set* uv1 = um->uv_sets.count > 1 ? &um->uv_sets.data[1] : nullptr;
        const size_t parts = um->material_parts.count > 0 ? um->material_parts.count : 1;
        for (size_t pi = 0; pi < parts; ++pi)
        {
            Primitive p;
            const ufbx_mesh_part* part = um->material_parts.count > 0 ? &um->material_parts.data[pi] : nullptr;
            if (part != nullptr && part->num_triangles == 0) continue;
            if (part != nullptr && part->index < um->materials.count && um->materials.data[part->index] != nullptr)
                p.material = static_cast<int>(um->materials.data[part->index]->typed_id);
            const size_t nfaces = part != nullptr ? part->face_indices.count : um->num_faces;
            for (size_t f = 0; f < nfaces; ++f)
            {
                const ufbx_face face = um->faces.data[part != nullptr ? part->face_indices.data[f] : f];
                const uint32_t nt = ufbx_triangulate_face(tri.data(), tri.size(), um, face);
                for (uint32_t k = 0; k < nt * 3; ++k)
                {
                    const uint32_t ix = tri[k];
                    const ufbx_vec3 pos = ufbx_get_vertex_vec3(&um->vertex_position, ix);
                    p.pos.push_back(static_cast<float>(pos.x));
                    p.pos.push_back(static_cast<float>(pos.y));
                    p.pos.push_back(static_cast<float>(pos.z));
                    if (um->vertex_normal.exists)
                    {
                        const ufbx_vec3 n = ufbx_get_vertex_vec3(&um->vertex_normal, ix);
                        p.nrm.push_back(static_cast<float>(n.x));
                        p.nrm.push_back(static_cast<float>(n.y));
                        p.nrm.push_back(static_cast<float>(n.z));
                    }
                    if (um->vertex_uv.exists)
                    {
                        const ufbx_vec2 uv = ufbx_get_vertex_vec2(&um->vertex_uv, ix);
                        p.uv0.push_back(static_cast<float>(uv.x));
                        p.uv0.push_back(1.0f - static_cast<float>(uv.y)); // FBX / OBJ v points up, glTF's down
                    }
                    if (uv1 != nullptr && uv1->vertex_uv.exists)
                    {
                        const ufbx_vec2 uv = ufbx_get_vertex_vec2(&uv1->vertex_uv, ix);
                        p.uv1.push_back(static_cast<float>(uv.x));
                        p.uv1.push_back(1.0f - static_cast<float>(uv.y));
                    }
                    if (um->vertex_color.exists)
                    {
                        const ufbx_vec4 c = ufbx_get_vertex_vec4(&um->vertex_color, ix);
                        p.col.push_back(static_cast<float>(c.x));
                        p.col.push_back(static_cast<float>(c.y));
                        p.col.push_back(static_cast<float>(c.z));
                        p.col.push_back(static_cast<float>(c.w));
                    }
                    if (skin != nullptr)
                    {
                        const uint32_t vtx = um->vertex_indices.data[ix];
                        float w[4] = { 0, 0, 0, 0 };
                        std::uint16_t j[4] = { 0, 0, 0, 0 };
                        if (vtx < skin->vertices.count)
                        {
                            const ufbx_skin_vertex sv = skin->vertices.data[vtx];
                            float sum = 0.0f;
                            for (uint32_t k2 = 0; k2 < sv.num_weights && k2 < 4; ++k2)
                            {
                                const ufbx_skin_weight sw = skin->weights.data[sv.weight_begin + k2];
                                j[k2] = static_cast<std::uint16_t>(sw.cluster_index);
                                w[k2] = static_cast<float>(sw.weight);
                                sum += w[k2];
                            }
                            if (sum > 0.0f)
                                for (float& x : w) x /= sum;
                            else w[0] = 1.0f;
                        }
                        else w[0] = 1.0f;
                        p.joints.insert(p.joints.end(), j, j + 4);
                        p.weights.insert(p.weights.end(), w, w + 4);
                    }
                }
            }
            p.vertex_count = static_cast<int>(p.pos.size() / 3);
            me.prims.push_back(std::move(p));
        }
    }
    for (size_t i = 0; i < sc->nodes.count; ++i)
    {
        const ufbx_node* un = sc->nodes.data[i];
        if (un->mesh != nullptr && un->mesh->skin_deformers.count > 0)
        {
            const auto it = skin_of.find(un->mesh->skin_deformers.data[0]);
            if (it != skin_of.end()) m.nodes[i].skin = it->second;
        }
    }

    // cameras and lights
    m.cameras.resize(sc->cameras.count);
    for (size_t i = 0; i < sc->cameras.count; ++i)
    {
        const ufbx_camera* uc = sc->cameras.data[i];
        Camera& c = m.cameras[i];
        c.name = str(uc->name);
        c.type = uc->projection_mode == UFBX_PROJECTION_MODE_ORTHOGRAPHIC ? 1 : 0;
        c.yfov = static_cast<float>(uc->field_of_view_deg.y * 3.14159265358979 / 180.0);
        c.aspect = static_cast<float>(uc->aspect_ratio);
        c.znear = static_cast<float>(uc->near_plane);
        c.zfar = static_cast<float>(uc->far_plane);
        c.xmag = static_cast<float>(uc->orthographic_size.x * 0.5);
        c.ymag = static_cast<float>(uc->orthographic_size.y * 0.5);
    }
    m.lights.resize(sc->lights.count);
    for (size_t i = 0; i < sc->lights.count; ++i)
    {
        const ufbx_light* ul = sc->lights.data[i];
        Light& l = m.lights[i];
        l.name = str(ul->name);
        l.type = ul->type == UFBX_LIGHT_DIRECTIONAL ? 0 : ul->type == UFBX_LIGHT_SPOT ? 2 : 1;
        l.color[0] = static_cast<float>(ul->color.x);
        l.color[1] = static_cast<float>(ul->color.y);
        l.color[2] = static_cast<float>(ul->color.z);
        l.intensity = static_cast<float>(ul->intensity);
        l.inner_cone = static_cast<float>(ul->inner_angle * 3.14159265358979 / 360.0);
        l.outer_cone = static_cast<float>(ul->outer_angle * 3.14159265358979 / 360.0);
    }

    // animation stacks, baked
    for (size_t i = 0; i < sc->anim_stacks.count; ++i)
    {
        const ufbx_anim_stack* st = sc->anim_stacks.data[i];
        ufbx_bake_opts bo = {};
        bo.trim_start_time = true;
        bo.resample_rate = 30.0;
        ufbx_error be = {};
        ufbx_baked_anim* bake = ufbx_bake_anim(sc, st->anim, &bo, &be);
        if (bake == nullptr)
        {
            m.warnings.push_back("animation " + str(st->name) + " could not be baked");
            continue;
        }
        Animation a;
        a.name = str(st->name);
        if (a.name.empty()) a.name = "animation_" + std::to_string(i);
        for (size_t k = 0; k < bake->nodes.count; ++k)
        {
            const ufbx_baked_node& bn = bake->nodes.data[k];
            if (bn.typed_id >= m.nodes.size()) continue;
            if (bn.translation_keys.count > 0)
            {
                Channel c;
                c.node = static_cast<int>(bn.typed_id);
                c.path = kPathTranslation;
                c.comps = 3;
                for (size_t q = 0; q < bn.translation_keys.count; ++q)
                {
                    const ufbx_baked_vec3& key = bn.translation_keys.data[q];
                    c.times.push_back(static_cast<float>(key.time));
                    c.values.push_back(static_cast<float>(key.value.x));
                    c.values.push_back(static_cast<float>(key.value.y));
                    c.values.push_back(static_cast<float>(key.value.z));
                }
                a.channels.push_back(std::move(c));
            }
            if (bn.rotation_keys.count > 0)
            {
                Channel c;
                c.node = static_cast<int>(bn.typed_id);
                c.path = kPathRotation;
                c.comps = 4;
                for (size_t q = 0; q < bn.rotation_keys.count; ++q)
                {
                    const ufbx_baked_quat& key = bn.rotation_keys.data[q];
                    c.times.push_back(static_cast<float>(key.time));
                    c.values.push_back(static_cast<float>(key.value.x));
                    c.values.push_back(static_cast<float>(key.value.y));
                    c.values.push_back(static_cast<float>(key.value.z));
                    c.values.push_back(static_cast<float>(key.value.w));
                }
                a.channels.push_back(std::move(c));
            }
            if (bn.scale_keys.count > 0)
            {
                Channel c;
                c.node = static_cast<int>(bn.typed_id);
                c.path = kPathScale;
                c.comps = 3;
                for (size_t q = 0; q < bn.scale_keys.count; ++q)
                {
                    const ufbx_baked_vec3& key = bn.scale_keys.data[q];
                    c.times.push_back(static_cast<float>(key.time));
                    c.values.push_back(static_cast<float>(key.value.x));
                    c.values.push_back(static_cast<float>(key.value.y));
                    c.values.push_back(static_cast<float>(key.value.z));
                }
                a.channels.push_back(std::move(c));
            }
        }
        a.start = 0.0f;
        a.duration = static_cast<float>(bake->playback_duration);
        for (const Channel& c : a.channels)
            if (!c.times.empty()) a.duration = std::max(a.duration, c.times.back());
        ufbx_free_baked_anim(bake);
        m.animations.push_back(std::move(a));
    }
    return kOk;
}

} // namespace gltfx
