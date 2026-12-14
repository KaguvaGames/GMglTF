// GMglTF core: glTF 2.0 / GLB import through cgltf.
#include "gltfx_model.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>

#define CGLTF_IMPLEMENTATION
#if defined(_MSC_VER)
#pragma warning(push, 0)
#pragma warning(disable : 4996)
#elif defined(__clang__)
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Weverything"
#elif defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wall"
#pragma GCC diagnostic ignored "-Wextra"
#endif
#include "cgltf.h"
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

// cgltf reads external files (.bin, data: uris are handled by cgltf itself) through our FileReader
cgltf_result reader_read(const cgltf_memory_options* /*mem*/, const cgltf_file_options* file, const char* path, cgltf_size* size,
                         void** data)
{
    const FileReader* r = static_cast<const FileReader*>(file->user_data);
    std::vector<std::uint8_t> bytes;
    if (r == nullptr || r->read == nullptr || !r->read(r->user, path, bytes)) return cgltf_result_file_not_found;
    void* mem = std::malloc(bytes.empty() ? 1 : bytes.size());
    if (mem == nullptr) return cgltf_result_out_of_memory;
    if (!bytes.empty()) std::memcpy(mem, bytes.data(), bytes.size());
    *size = bytes.size();
    *data = mem;
    return cgltf_result_success;
}

void reader_release(const cgltf_memory_options* /*mem*/, const cgltf_file_options* /*file*/, void* data)
{
    std::free(data);
}

Error map_result(cgltf_result r)
{
    switch (r)
    {
    case cgltf_result_success:
        return kOk;
    case cgltf_result_file_not_found:
        return kFileNotFound;
    case cgltf_result_out_of_memory:
        return kOutOfMemory;
    case cgltf_result_io_error:
        return kMissingData;
    default:
        return kInvalidFile;
    }
}

const char* result_text(cgltf_result r)
{
    switch (r)
    {
    case cgltf_result_data_too_short:
        return "the file is too short";
    case cgltf_result_unknown_format:
        return "not a glTF / GLB file";
    case cgltf_result_invalid_json:
        return "invalid JSON";
    case cgltf_result_invalid_gltf:
        return "invalid glTF";
    case cgltf_result_invalid_options:
        return "invalid options";
    case cgltf_result_file_not_found:
        return "file not found";
    case cgltf_result_io_error:
        return "read error";
    case cgltf_result_out_of_memory:
        return "out of memory";
    case cgltf_result_legacy_gltf:
        return "glTF 1.0 is not supported (only glTF 2.0)";
    default:
        return "error";
    }
}

std::string str(const char* s)
{
    return s != nullptr ? std::string(s) : std::string();
}

std::string guess_mime(const std::string& uri, const std::vector<std::uint8_t>& data)
{
    if (data.size() >= 8 && data[0] == 0x89 && data[1] == 'P' && data[2] == 'N' && data[3] == 'G') return "image/png";
    if (data.size() >= 3 && data[0] == 0xFF && data[1] == 0xD8 && data[2] == 0xFF) return "image/jpeg";
    if (data.size() >= 12 && std::memcmp(data.data(), "RIFF", 4) == 0 && std::memcmp(data.data() + 8, "WEBP", 4) == 0) return "image/webp";
    if (data.size() >= 12 && data[0] == 0xAB && data[1] == 'K' && data[2] == 'T' && data[3] == 'X') return "image/ktx2";
    std::string ext;
    const std::size_t dot = uri.find_last_of('.');
    if (dot != std::string::npos) ext = uri.substr(dot + 1);
    for (char& c : ext) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    if (ext == "png") return "image/png";
    if (ext == "jpg" || ext == "jpeg") return "image/jpeg";
    if (ext == "webp") return "image/webp";
    if (ext == "ktx2") return "image/ktx2";
    if (ext == "dds") return "image/vnd-ms.dds";
    return "";
}

template <class T>
int index_of(const T* item, const T* base, std::size_t count)
{
    if (item == nullptr || base == nullptr || item < base || item >= base + count) return -1;
    return static_cast<int>(item - base);
}

void read_texture_view(const cgltf_data* d, const cgltf_texture_view& v, TexRef& out, float default_scale)
{
    out.texture = index_of(v.texture, d->textures, d->textures_count);
    out.texcoord = v.texcoord;
    out.scale = v.scale != 0.0f ? v.scale : default_scale;
    if (v.has_transform)
    {
        out.has_transform = true;
        out.offset[0] = v.transform.offset[0];
        out.offset[1] = v.transform.offset[1];
        out.rotation = v.transform.rotation;
        out.tscale[0] = v.transform.scale[0];
        out.tscale[1] = v.transform.scale[1];
        if (v.transform.has_texcoord) out.texcoord = v.transform.texcoord;
    }
}

std::vector<float> unpack(const cgltf_accessor* a, int& comps)
{
    std::vector<float> out;
    comps = 0;
    if (a == nullptr) return out;
    comps = static_cast<int>(cgltf_num_components(a->type));
    out.resize(a->count * static_cast<std::size_t>(comps));
    if (!out.empty() && cgltf_accessor_unpack_floats(a, out.data(), out.size()) == 0) out.clear();
    return out;
}

// Triangle list indices (into the primitive's vertices) for any triangle mode
bool triangle_indices(const cgltf_primitive& p, std::size_t vertex_count, std::vector<std::uint32_t>& out)
{
    std::vector<std::uint32_t> idx;
    if (p.indices != nullptr)
    {
        idx.resize(p.indices->count);
        for (std::size_t i = 0; i < idx.size(); ++i) idx[i] = static_cast<std::uint32_t>(cgltf_accessor_read_index(p.indices, i));
    }
    else
    {
        idx.resize(vertex_count);
        for (std::size_t i = 0; i < idx.size(); ++i) idx[i] = static_cast<std::uint32_t>(i);
    }
    out.clear();
    switch (p.type)
    {
    case cgltf_primitive_type_triangles:
        out.assign(idx.begin(), idx.begin() + static_cast<std::ptrdiff_t>(idx.size() / 3 * 3));
        break;
    case cgltf_primitive_type_triangle_strip:
        for (std::size_t i = 0; i + 2 < idx.size(); ++i)
        {
            const std::size_t odd = i % 2;
            out.push_back(idx[i]);
            out.push_back(idx[i + 1 + odd]);
            out.push_back(idx[i + 2 - odd]);
        }
        break;
    case cgltf_primitive_type_triangle_fan:
        for (std::size_t i = 1; i + 1 < idx.size(); ++i)
        {
            out.push_back(idx[i]);
            out.push_back(idx[i + 1]);
            out.push_back(idx[0]);
        }
        break;
    default:
        return false;
    }
    for (std::uint32_t i : out)
        if (i >= vertex_count) return false;
    return true;
}

// Copies an attribute (comps floats per source vertex) for each triangle-list index
void expand(const std::vector<float>& src, int src_comps, int dst_comps, const std::vector<std::uint32_t>& idx, std::vector<float>& dst,
            float fill)
{
    dst.assign(idx.size() * static_cast<std::size_t>(dst_comps), fill);
    for (std::size_t v = 0; v < idx.size(); ++v)
        for (int c = 0; c < std::min(src_comps, dst_comps); ++c)
            dst[v * static_cast<std::size_t>(dst_comps) + static_cast<std::size_t>(c)] =
                src[static_cast<std::size_t>(idx[v]) * static_cast<std::size_t>(src_comps) + static_cast<std::size_t>(c)];
}

void read_primitive(const cgltf_data* d, const cgltf_primitive& cp, Primitive& p, Model& m, const std::string& where)
{
    p.material = index_of(cp.material, d->materials, d->materials_count);
    p.source_mode = static_cast<int>(cp.type);
    const cgltf_accessor *a_pos = nullptr, *a_nrm = nullptr, *a_tan = nullptr, *a_uv0 = nullptr, *a_uv1 = nullptr, *a_col = nullptr,
                         *a_jnt = nullptr, *a_wgt = nullptr;
    bool extra_skin_sets = false;
    for (cgltf_size i = 0; i < cp.attributes_count; ++i)
    {
        const cgltf_attribute& at = cp.attributes[i];
        switch (at.type)
        {
        case cgltf_attribute_type_position:
            a_pos = at.data;
            break;
        case cgltf_attribute_type_normal:
            a_nrm = at.data;
            break;
        case cgltf_attribute_type_tangent:
            a_tan = at.data;
            break;
        case cgltf_attribute_type_texcoord:
            if (at.index == 0) a_uv0 = at.data;
            else if (at.index == 1) a_uv1 = at.data;
            break;
        case cgltf_attribute_type_color:
            if (at.index == 0) a_col = at.data;
            break;
        case cgltf_attribute_type_joints:
            if (at.index == 0) a_jnt = at.data;
            else extra_skin_sets = true;
            break;
        case cgltf_attribute_type_weights:
            if (at.index == 0) a_wgt = at.data;
            break;
        default:
            break;
        }
    }
    if (a_pos == nullptr)
    {
        m.warnings.push_back(where + ": no POSITION, skipped");
        return;
    }
    if (cp.type != cgltf_primitive_type_triangles && cp.type != cgltf_primitive_type_triangle_strip && cp.type != cgltf_primitive_type_triangle_fan)
    {
        m.warnings.push_back(where + ": points / lines are not supported, skipped");
        return;
    }
    if (cp.has_draco_mesh_compression)
    {
        m.warnings.push_back(where + ": KHR_draco_mesh_compression is not supported, skipped");
        return;
    }
    if (extra_skin_sets) m.warnings.push_back(where + ": JOINTS_1 / WEIGHTS_1 ignored (4 joints per vertex)");

    const std::size_t vcount = a_pos->count;
    std::vector<std::uint32_t> idx;
    if (!triangle_indices(cp, vcount, idx))
    {
        m.warnings.push_back(where + ": an index is out of range, skipped");
        return;
    }
    int c = 0;
    std::vector<float> src = unpack(a_pos, c);
    if (src.size() < vcount * 3)
    {
        m.warnings.push_back(where + ": could not read POSITION, skipped");
        return;
    }
    p.vertex_count = static_cast<int>(idx.size());
    expand(src, c, 3, idx, p.pos, 0.0f);
    if (a_nrm && a_nrm->count == vcount)
    {
        src = unpack(a_nrm, c);
        if (!src.empty()) expand(src, c, 3, idx, p.nrm, 0.0f);
    }
    if (a_tan && a_tan->count == vcount)
    {
        src = unpack(a_tan, c);
        if (!src.empty()) expand(src, c, 4, idx, p.tan, 1.0f);
    }
    if (a_uv0 && a_uv0->count == vcount)
    {
        src = unpack(a_uv0, c);
        if (!src.empty()) expand(src, c, 2, idx, p.uv0, 0.0f);
    }
    if (a_uv1 && a_uv1->count == vcount)
    {
        src = unpack(a_uv1, c);
        if (!src.empty()) expand(src, c, 2, idx, p.uv1, 0.0f);
    }
    if (a_col && a_col->count == vcount)
    {
        src = unpack(a_col, c);
        if (!src.empty()) expand(src, c, 4, idx, p.col, 1.0f);
    }
    if (a_jnt && a_wgt && a_jnt->count == vcount && a_wgt->count == vcount)
    {
        int cj = 0, cw = 0;
        const std::vector<float> j = unpack(a_jnt, cj);
        const std::vector<float> w = unpack(a_wgt, cw);
        if (!j.empty() && !w.empty())
        {
            std::vector<float> jj, ww;
            expand(j, cj, 4, idx, jj, 0.0f);
            expand(w, cw, 4, idx, ww, 0.0f);
            p.joints.resize(jj.size());
            p.weights.resize(ww.size());
            bool big = false;
            for (std::size_t v = 0; v < idx.size(); ++v)
            {
                float sum = 0.0f;
                for (std::size_t k = 0; k < 4; ++k) sum += std::max(ww[v * 4 + k], 0.0f);
                for (std::size_t k = 0; k < 4; ++k)
                {
                    const float jv = std::max(jj[v * 4 + k], 0.0f);
                    p.joints[v * 4 + k] = static_cast<std::uint16_t>(std::min(jv + 0.5f, 65535.0f));
                    if (jv > 255.5f) big = true;
                    p.weights[v * 4 + k] = sum > 0.0f ? std::max(ww[v * 4 + k], 0.0f) / sum : (k == 0 ? 1.0f : 0.0f);
                }
            }
            if (big) m.warnings.push_back(where + ": joint indices above 255 (the GltfVertex.Joints attribute holds 0-255)");
        }
    }
    // morph targets
    p.targets.resize(cp.targets_count);
    for (cgltf_size t = 0; t < cp.targets_count; ++t)
    {
        const cgltf_morph_target& mt = cp.targets[t];
        for (cgltf_size i = 0; i < mt.attributes_count; ++i)
        {
            const cgltf_attribute& at = mt.attributes[i];
            if (at.data == nullptr || at.data->count != vcount) continue;
            src = unpack(at.data, c);
            if (src.empty()) continue;
            if (at.type == cgltf_attribute_type_position) expand(src, c, 3, idx, p.targets[t].pos, 0.0f);
            else if (at.type == cgltf_attribute_type_normal) expand(src, c, 3, idx, p.targets[t].nrm, 0.0f);
            else if (at.type == cgltf_attribute_type_tangent) expand(src, c, 3, idx, p.targets[t].tan, 0.0f);
        }
    }
}

std::string dir_of(const std::string& path)
{
    const std::size_t s = path.find_last_of("/\\");
    return s == std::string::npos ? std::string() : path.substr(0, s + 1);
}

} // namespace

Error import_gltf(const std::string& path, const std::uint8_t* data, std::size_t size, const FileReader& reader, int flags, Model& m,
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
    cgltf_options opt{};
    opt.file.read = reader_read;
    opt.file.release = reader_release;
    opt.file.user_data = const_cast<FileReader*>(&reader);
    cgltf_data* d = nullptr;
    cgltf_result r = cgltf_parse(&opt, data, size, &d);
    if (r != cgltf_result_success)
    {
        error = std::string("glTF: ") + result_text(r);
        return map_result(r);
    }
    struct Free
    {
        cgltf_data* d;
        ~Free() { cgltf_free(d); }
    } free_guard{ d };

    m.base_dir = dir_of(path);
    m.format = d->file_type == cgltf_file_type_glb ? "glb" : "gltf";
    m.generator = str(d->asset.generator);
    m.copyright = str(d->asset.copyright);
    m.version = str(d->asset.version);

    r = cgltf_load_buffers(&opt, d, path.c_str());
    if (r != cgltf_result_success)
    {
        std::string which;
        for (cgltf_size i = 0; i < d->buffers_count; ++i)
            if (d->buffers[i].data == nullptr && d->buffers[i].uri != nullptr) which = d->buffers[i].uri;
        error = "glTF: can't read buffer " + (which.empty() ? std::string("data") : which) + " (" + result_text(r) + ")";
        return r == cgltf_result_out_of_memory ? kOutOfMemory : kMissingData;
    }
    if (cgltf_validate(d) != cgltf_result_success)
    {
        error = "glTF: the file failed validation (accessor out of bounds, bad index...)";
        return kInvalidFile;
    }
    for (cgltf_size i = 0; i < d->extensions_required_count; ++i)
    {
        const std::string ext = str(d->extensions_required[i]);
        if (ext == "KHR_draco_mesh_compression" || ext == "EXT_meshopt_compression" || ext == "KHR_mesh_quantization_unsupported")
        {
            error = "glTF: required extension " + ext + " is not supported";
            return kUnsupportedFormat;
        }
        if (ext != "KHR_texture_transform" && ext != "KHR_materials_unlit" && ext != "KHR_lights_punctual" && ext != "KHR_mesh_quantization" &&
            ext != "KHR_materials_emissive_strength" && ext != "KHR_texture_basisu" && ext != "EXT_texture_webp")
            m.warnings.push_back("required extension " + ext + " is not fully supported");
    }

    // images and textures
    m.images.resize(d->images_count);
    for (cgltf_size i = 0; i < d->images_count; ++i)
    {
        const cgltf_image& ci = d->images[i];
        Image& im = m.images[i];
        im.name = str(ci.name);
        im.mime = str(ci.mime_type);
        if (ci.buffer_view != nullptr)
        {
            const std::uint8_t* b = static_cast<const std::uint8_t*>(cgltf_buffer_view_data(ci.buffer_view));
            if (b != nullptr) im.data.assign(b, b + ci.buffer_view->size);
        }
        else if (ci.uri != nullptr && std::strncmp(ci.uri, "data:", 5) == 0)
        {
            const char* comma = std::strchr(ci.uri, ',');
            if (comma != nullptr && std::strstr(ci.uri, ";base64") != nullptr && std::strstr(ci.uri, ";base64") < comma)
            {
                const std::size_t len = std::strlen(comma + 1);
                void* out = nullptr;
                const cgltf_size bytes = len / 4 * 3 - (len >= 1 && comma[len] == '=' ? 1 : 0) - (len >= 2 && comma[len - 1] == '=' ? 1 : 0);
                if (cgltf_load_buffer_base64(&opt, bytes, comma + 1, &out) == cgltf_result_success && out != nullptr)
                {
                    im.data.assign(static_cast<std::uint8_t*>(out), static_cast<std::uint8_t*>(out) + bytes);
                    std::free(out);
                }
                if (im.mime.empty())
                {
                    const std::string head(ci.uri + 5, std::strstr(ci.uri, ";base64"));
                    im.mime = head;
                }
            }
        }
        else if (ci.uri != nullptr)
        {
            im.uri = ci.uri;
            std::string decoded = im.uri;
            decoded.resize(cgltf_decode_uri(&decoded[0]));
            im.path = m.base_dir + decoded;
            if (!(flags & kLoadNoImages) && reader.read != nullptr && !reader.read(reader.user, im.path, im.data))
                m.warnings.push_back("image file not found: " + im.path);
        }
        if (im.mime.empty()) im.mime = guess_mime(im.uri, im.data);
    }
    m.textures.resize(d->textures_count);
    for (cgltf_size i = 0; i < d->textures_count; ++i)
    {
        const cgltf_texture& ct = d->textures[i];
        Texture& t = m.textures[i];
        t.name = str(ct.name);
        const cgltf_image* img = ct.image;
        if (img == nullptr && ct.has_webp) img = ct.webp_image;
        if (img == nullptr && ct.has_basisu) img = ct.basisu_image;
        t.image = index_of(img, d->images, d->images_count);
        if (ct.sampler != nullptr)
        {
            t.mag_filter = static_cast<int>(ct.sampler->mag_filter);
            t.min_filter = static_cast<int>(ct.sampler->min_filter);
            t.wrap_s = static_cast<int>(ct.sampler->wrap_s);
            t.wrap_t = static_cast<int>(ct.sampler->wrap_t);
        }
    }

    // materials
    m.materials.resize(d->materials_count);
    for (cgltf_size i = 0; i < d->materials_count; ++i)
    {
        const cgltf_material& cm = d->materials[i];
        Material& mt = m.materials[i];
        mt.name = str(cm.name);
        if (cm.has_pbr_metallic_roughness)
        {
            const cgltf_pbr_metallic_roughness& pbr = cm.pbr_metallic_roughness;
            std::memcpy(mt.base_color, pbr.base_color_factor, sizeof(mt.base_color));
            mt.metallic = pbr.metallic_factor;
            mt.roughness = pbr.roughness_factor;
            read_texture_view(d, pbr.base_color_texture, mt.base_color_tex, 1.0f);
            read_texture_view(d, pbr.metallic_roughness_texture, mt.metallic_roughness_tex, 1.0f);
        }
        else if (cm.has_pbr_specular_glossiness)
        {
            std::memcpy(mt.base_color, cm.pbr_specular_glossiness.diffuse_factor, sizeof(mt.base_color));
            mt.metallic = 0.0f;
            mt.roughness = 1.0f - cm.pbr_specular_glossiness.glossiness_factor;
            read_texture_view(d, cm.pbr_specular_glossiness.diffuse_texture, mt.base_color_tex, 1.0f);
        }
        std::memcpy(mt.emissive, cm.emissive_factor, sizeof(mt.emissive));
        if (cm.has_emissive_strength) mt.emissive_strength = cm.emissive_strength.emissive_strength;
        read_texture_view(d, cm.normal_texture, mt.normal_tex, 1.0f);
        read_texture_view(d, cm.occlusion_texture, mt.occlusion_tex, 1.0f);
        read_texture_view(d, cm.emissive_texture, mt.emissive_tex, 1.0f);
        mt.alpha_mode = cm.alpha_mode == cgltf_alpha_mode_mask ? kAlphaMask : cm.alpha_mode == cgltf_alpha_mode_blend ? kAlphaBlend : kAlphaOpaque;
        mt.alpha_cutoff = cm.alpha_cutoff;
        mt.double_sided = cm.double_sided != 0;
        mt.unlit = cm.unlit != 0;
    }

    // meshes
    m.meshes.resize(d->meshes_count);
    for (cgltf_size i = 0; i < d->meshes_count; ++i)
    {
        const cgltf_mesh& cm = d->meshes[i];
        Mesh& me = m.meshes[i];
        me.name = str(cm.name);
        me.weights.assign(cm.weights, cm.weights + cm.weights_count);
        for (cgltf_size k = 0; k < cm.target_names_count; ++k) me.target_names.push_back(str(cm.target_names[k]));
        me.prims.resize(cm.primitives_count);
        for (cgltf_size k = 0; k < cm.primitives_count; ++k)
            read_primitive(d, cm.primitives[k], me.prims[k], m, "mesh " + std::to_string(i) + " primitive " + std::to_string(k));
        if (me.weights.empty() && !me.prims.empty() && !me.prims[0].targets.empty()) me.weights.assign(me.prims[0].targets.size(), 0.0f);
    }

    // nodes
    m.nodes.resize(d->nodes_count);
    for (cgltf_size i = 0; i < d->nodes_count; ++i)
    {
        const cgltf_node& cn = d->nodes[i];
        Node& n = m.nodes[i];
        n.name = str(cn.name);
        n.parent = index_of(cn.parent, d->nodes, d->nodes_count);
        for (cgltf_size k = 0; k < cn.children_count; ++k)
        {
            const int c = index_of(cn.children[k], d->nodes, d->nodes_count);
            if (c >= 0) n.children.push_back(c);
        }
        if (cn.has_matrix) mat_decompose(cn.matrix, n.t, n.r, n.s);
        else
        {
            if (cn.has_translation) std::memcpy(n.t, cn.translation, sizeof(n.t));
            if (cn.has_rotation)
            {
                std::memcpy(n.r, cn.rotation, sizeof(n.r));
                quat_normalize(n.r);
            }
            if (cn.has_scale) std::memcpy(n.s, cn.scale, sizeof(n.s));
        }
        n.mesh = index_of(cn.mesh, d->meshes, d->meshes_count);
        n.skin = index_of(cn.skin, d->skins, d->skins_count);
        n.camera = index_of(cn.camera, d->cameras, d->cameras_count);
        n.light = index_of(cn.light, d->lights, d->lights_count);
        n.weights.assign(cn.weights, cn.weights + cn.weights_count);
    }

    // skins
    m.skins.resize(d->skins_count);
    for (cgltf_size i = 0; i < d->skins_count; ++i)
    {
        const cgltf_skin& cs = d->skins[i];
        Skin& s = m.skins[i];
        s.name = str(cs.name);
        s.skeleton = index_of(cs.skeleton, d->nodes, d->nodes_count);
        for (cgltf_size k = 0; k < cs.joints_count; ++k) s.joints.push_back(index_of(cs.joints[k], d->nodes, d->nodes_count));
        s.inverse_bind.assign(cs.joints_count * 16, 0.0f);
        for (cgltf_size k = 0; k < cs.joints_count; ++k) mat_identity(&s.inverse_bind[k * 16]);
        if (cs.inverse_bind_matrices != nullptr && cs.inverse_bind_matrices->count >= cs.joints_count)
        {
            int c = 0;
            const std::vector<float> ibm = unpack(cs.inverse_bind_matrices, c);
            if (c == 16 && ibm.size() >= cs.joints_count * 16) std::copy(ibm.begin(), ibm.begin() + static_cast<std::ptrdiff_t>(cs.joints_count * 16), s.inverse_bind.begin());
        }
    }

    // animations
    m.animations.resize(d->animations_count);
    for (cgltf_size i = 0; i < d->animations_count; ++i)
    {
        const cgltf_animation& ca = d->animations[i];
        Animation& a = m.animations[i];
        a.name = str(ca.name);
        if (a.name.empty()) a.name = "animation_" + std::to_string(i);
        bool first = true;
        for (cgltf_size k = 0; k < ca.channels_count; ++k)
        {
            const cgltf_animation_channel& cc = ca.channels[k];
            if (cc.sampler == nullptr || cc.target_node == nullptr || cc.sampler->input == nullptr || cc.sampler->output == nullptr) continue;
            Channel ch;
            ch.node = index_of(cc.target_node, d->nodes, d->nodes_count);
            switch (cc.target_path)
            {
            case cgltf_animation_path_type_translation:
                ch.path = kPathTranslation;
                break;
            case cgltf_animation_path_type_rotation:
                ch.path = kPathRotation;
                break;
            case cgltf_animation_path_type_scale:
                ch.path = kPathScale;
                break;
            case cgltf_animation_path_type_weights:
                ch.path = kPathWeights;
                break;
            default:
                continue;
            }
            ch.interp = cc.sampler->interpolation == cgltf_interpolation_type_step           ? kInterpStep
                        : cc.sampler->interpolation == cgltf_interpolation_type_cubic_spline ? kInterpCubic
                                                                                               : kInterpLinear;
            int c = 0;
            ch.times = unpack(cc.sampler->input, c);
            std::vector<float> vals = unpack(cc.sampler->output, c);
            const std::size_t keys = ch.times.size();
            if (keys == 0 || vals.empty()) continue;
            const std::size_t per_key = vals.size() / keys / (ch.interp == kInterpCubic ? 3 : 1);
            ch.comps = ch.path == kPathWeights ? static_cast<int>(per_key) : (ch.path == kPathRotation ? 4 : 3);
            if (ch.comps <= 0 || vals.size() < keys * static_cast<std::size_t>(ch.comps) * (ch.interp == kInterpCubic ? 3u : 1u)) continue;
            ch.values = std::move(vals);
            for (float t : ch.times)
            {
                if (first || t < a.start) a.start = t;
                if (first || t > a.duration) a.duration = t;
                first = false;
            }
            a.channels.push_back(std::move(ch));
        }
    }

    // cameras, lights, scenes
    m.cameras.resize(d->cameras_count);
    for (cgltf_size i = 0; i < d->cameras_count; ++i)
    {
        const cgltf_camera& cc = d->cameras[i];
        Camera& c = m.cameras[i];
        c.name = str(cc.name);
        if (cc.type == cgltf_camera_type_orthographic)
        {
            c.type = 1;
            c.xmag = cc.data.orthographic.xmag;
            c.ymag = cc.data.orthographic.ymag;
            c.znear = cc.data.orthographic.znear;
            c.zfar = cc.data.orthographic.zfar;
        }
        else
        {
            c.type = 0;
            c.yfov = cc.data.perspective.yfov;
            c.aspect = cc.data.perspective.has_aspect_ratio ? cc.data.perspective.aspect_ratio : 0.0f;
            c.znear = cc.data.perspective.znear;
            c.zfar = cc.data.perspective.has_zfar ? cc.data.perspective.zfar : 0.0f;
        }
    }
    m.lights.resize(d->lights_count);
    for (cgltf_size i = 0; i < d->lights_count; ++i)
    {
        const cgltf_light& cl = d->lights[i];
        Light& l = m.lights[i];
        l.name = str(cl.name);
        l.type = cl.type == cgltf_light_type_point ? 1 : cl.type == cgltf_light_type_spot ? 2 : 0;
        std::memcpy(l.color, cl.color, sizeof(l.color));
        l.intensity = cl.intensity;
        l.range = cl.range;
        l.inner_cone = cl.spot_inner_cone_angle;
        l.outer_cone = cl.spot_outer_cone_angle;
    }
    m.scenes.resize(d->scenes_count);
    for (cgltf_size i = 0; i < d->scenes_count; ++i)
    {
        m.scenes[i].name = str(d->scenes[i].name);
        for (cgltf_size k = 0; k < d->scenes[i].nodes_count; ++k)
        {
            const int n = index_of(d->scenes[i].nodes[k], d->nodes, d->nodes_count);
            if (n >= 0) m.scenes[i].roots.push_back(n);
        }
    }
    m.scene = d->scene != nullptr ? index_of(d->scene, d->scenes, d->scenes_count) : (d->scenes_count > 0 ? 0 : -1);
    return kOk;
}

} // namespace gltfx
