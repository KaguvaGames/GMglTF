// GMglTF core: the model description as JSON (gltf_model_info).
#include "gltfx_model.h"

#include <cmath>
#include <cstdio>

namespace gltfx
{
namespace
{

struct Json
{
    std::string s;
    void raw(const char* t) { s += t; }
    void str(const std::string& v)
    {
        s += '"';
        for (unsigned char c : v)
        {
            switch (c)
            {
            case '"':
                s += "\\\"";
                break;
            case '\\':
                s += "\\\\";
                break;
            case '\n':
                s += "\\n";
                break;
            case '\r':
                s += "\\r";
                break;
            case '\t':
                s += "\\t";
                break;
            default:
                if (c < 0x20)
                {
                    char b[8];
                    std::snprintf(b, sizeof(b), "\\u%04x", c);
                    s += b;
                }
                else s += static_cast<char>(c);
            }
        }
        s += '"';
    }
    void num(double v)
    {
        if (!std::isfinite(v)) v = 0.0;
        char b[32];
        std::snprintf(b, sizeof(b), "%.7g", v);
        s += b;
    }
    void key(const char* k)
    {
        if (!s.empty() && s.back() != '{' && s.back() != '[') s += ',';
        s += '"';
        s += k;
        s += "\":";
    }
    void comma()
    {
        if (!s.empty() && s.back() != '{' && s.back() != '[') s += ',';
    }
    void kstr(const char* k, const std::string& v)
    {
        key(k);
        str(v);
    }
    void knum(const char* k, double v)
    {
        key(k);
        num(v);
    }
    void kbool(const char* k, bool v)
    {
        key(k);
        raw(v ? "true" : "false");
    }
    void karr(const char* k, const float* v, std::size_t n)
    {
        key(k);
        s += '[';
        for (std::size_t i = 0; i < n; ++i)
        {
            if (i) s += ',';
            num(v[i]);
        }
        s += ']';
    }
    void kints(const char* k, const std::vector<int>& v)
    {
        key(k);
        s += '[';
        for (std::size_t i = 0; i < v.size(); ++i)
        {
            if (i) s += ',';
            num(v[i]);
        }
        s += ']';
    }
};

void tex(Json& j, const char* k, const Model& m, const TexRef& t)
{
    j.key(k);
    if (t.texture < 0)
    {
        j.raw("null");
        return;
    }
    j.raw("{");
    j.knum("texture", t.texture);
    const int img = t.texture < static_cast<int>(m.textures.size()) ? m.textures[static_cast<std::size_t>(t.texture)].image : -1;
    j.knum("image", img);
    j.knum("texcoord", t.texcoord);
    j.knum("scale", t.scale);
    j.kbool("has_transform", t.has_transform);
    j.karr("offset", t.offset, 2);
    j.knum("rotation", t.rotation);
    j.karr("uv_scale", t.tscale, 2);
    j.raw("}");
}

} // namespace

std::string model_info_json(const Model& m)
{
    Json j;
    j.raw("{");
    j.kstr("format", m.format);
    j.kstr("generator", m.generator);
    j.kstr("copyright", m.copyright);
    j.kstr("version", m.version);
    j.knum("axes", m.axes);
    j.karr("forward", m.forward, 3);
    j.karr("up", m.up, 3);
    j.karr("camera_forward", m.cam_forward, 3);
    j.knum("scene", m.scene);
    j.key("bounds");
    j.raw("{");
    j.karr("bmin", m.bmin, 3);
    j.karr("bmax", m.bmax, 3);
    j.raw("}");

    j.key("scenes");
    j.raw("[");
    for (const Scene& s : m.scenes)
    {
        j.comma();
        j.raw("{");
        j.kstr("name", s.name);
        j.kints("nodes", s.roots);
        j.raw("}");
    }
    j.raw("]");

    j.key("nodes");
    j.raw("[");
    for (std::size_t i = 0; i < m.nodes.size(); ++i)
    {
        const Node& n = m.nodes[i];
        j.comma();
        j.raw("{");
        j.kstr("name", n.name);
        j.knum("parent", n.parent);
        j.kints("children", n.children);
        j.karr("translation", n.t, 3);
        j.karr("rotation", n.r, 4);
        j.karr("scale", n.s, 3);
        j.knum("mesh", n.mesh);
        j.knum("skin", n.skin);
        j.knum("camera", n.camera);
        j.knum("light", n.light);
        if (i * 16 + 16 <= m.rest_world.size()) j.karr("world", &m.rest_world[i * 16], 16);
        j.raw("}");
    }
    j.raw("]");

    j.key("meshes");
    j.raw("[");
    for (const Mesh& me : m.meshes)
    {
        j.comma();
        j.raw("{");
        j.kstr("name", me.name);
        j.karr("weights", me.weights.data(), me.weights.size());
        j.key("target_names");
        j.raw("[");
        for (std::size_t k = 0; k < me.target_names.size(); ++k)
        {
            if (k) j.raw(",");
            j.str(me.target_names[k]);
        }
        j.raw("]");
        j.key("primitives");
        j.raw("[");
        for (const Primitive& p : me.prims)
        {
            j.comma();
            j.raw("{");
            j.knum("material", p.material);
            j.knum("vertex_count", p.vertex_count);
            j.knum("mode", p.source_mode);
            j.kbool("has_normal", !p.nrm.empty());
            j.kbool("has_tangent", !p.tan.empty());
            j.kbool("has_texcoord", !p.uv0.empty());
            j.kbool("has_texcoord2", !p.uv1.empty());
            j.kbool("has_colour", !p.col.empty());
            j.kbool("has_skin", !p.joints.empty());
            j.knum("targets", static_cast<double>(p.targets.size()));
            j.karr("bmin", p.bmin, 3);
            j.karr("bmax", p.bmax, 3);
            j.raw("}");
        }
        j.raw("]");
        j.raw("}");
    }
    j.raw("]");

    static const char* kAlpha[] = { "OPAQUE", "MASK", "BLEND" };
    j.key("materials");
    j.raw("[");
    for (const Material& mt : m.materials)
    {
        j.comma();
        j.raw("{");
        j.kstr("name", mt.name);
        j.karr("base_color", mt.base_color, 4);
        j.knum("metallic", mt.metallic);
        j.knum("roughness", mt.roughness);
        j.karr("emissive", mt.emissive, 3);
        j.knum("emissive_strength", mt.emissive_strength);
        j.kstr("alpha_mode", kAlpha[mt.alpha_mode < 0 || mt.alpha_mode > 2 ? 0 : mt.alpha_mode]);
        j.knum("alpha_cutoff", mt.alpha_cutoff);
        j.kbool("double_sided", mt.double_sided);
        j.kbool("unlit", mt.unlit);
        tex(j, "base_color_texture", m, mt.base_color_tex);
        tex(j, "metallic_roughness_texture", m, mt.metallic_roughness_tex);
        tex(j, "normal_texture", m, mt.normal_tex);
        tex(j, "occlusion_texture", m, mt.occlusion_tex);
        tex(j, "emissive_texture", m, mt.emissive_tex);
        j.raw("}");
    }
    j.raw("]");

    j.key("textures");
    j.raw("[");
    for (const Texture& t : m.textures)
    {
        j.comma();
        j.raw("{");
        j.kstr("name", t.name);
        j.knum("image", t.image);
        j.knum("mag_filter", t.mag_filter);
        j.knum("min_filter", t.min_filter);
        j.knum("wrap_s", t.wrap_s);
        j.knum("wrap_t", t.wrap_t);
        j.raw("}");
    }
    j.raw("]");

    j.key("images");
    j.raw("[");
    for (const Image& im : m.images)
    {
        j.comma();
        j.raw("{");
        j.kstr("name", im.name);
        j.kstr("uri", im.uri);
        j.kstr("path", im.path);
        j.kstr("mime", im.mime);
        j.knum("size", static_cast<double>(im.data.size()));
        j.raw("}");
    }
    j.raw("]");

    j.key("skins");
    j.raw("[");
    for (const Skin& s : m.skins)
    {
        j.comma();
        j.raw("{");
        j.kstr("name", s.name);
        j.kints("joints", s.joints);
        j.knum("skeleton", s.skeleton);
        j.raw("}");
    }
    j.raw("]");

    j.key("animations");
    j.raw("[");
    for (const Animation& a : m.animations)
    {
        j.comma();
        j.raw("{");
        j.kstr("name", a.name);
        j.knum("duration", a.duration);
        j.knum("channels", static_cast<double>(a.channels.size()));
        j.raw("}");
    }
    j.raw("]");

    j.key("cameras");
    j.raw("[");
    for (const Camera& c : m.cameras)
    {
        j.comma();
        j.raw("{");
        j.kstr("name", c.name);
        j.kstr("type", c.type == 1 ? "orthographic" : "perspective");
        j.knum("yfov", c.yfov);
        j.knum("aspect", c.aspect);
        j.knum("znear", c.znear);
        j.knum("zfar", c.zfar);
        j.knum("xmag", c.xmag);
        j.knum("ymag", c.ymag);
        j.raw("}");
    }
    j.raw("]");

    static const char* kLight[] = { "directional", "point", "spot" };
    j.key("lights");
    j.raw("[");
    for (const Light& l : m.lights)
    {
        j.comma();
        j.raw("{");
        j.kstr("name", l.name);
        j.kstr("type", kLight[l.type < 0 || l.type > 2 ? 0 : l.type]);
        j.karr("color", l.color, 3);
        j.knum("intensity", l.intensity);
        j.knum("range", l.range);
        j.knum("inner_cone", l.inner_cone);
        j.knum("outer_cone", l.outer_cone);
        j.raw("}");
    }
    j.raw("]");

    j.key("warnings");
    j.raw("[");
    for (std::size_t k = 0; k < m.warnings.size(); ++k)
    {
        if (k) j.raw(",");
        j.str(m.warnings[k]);
    }
    j.raw("]");
    j.raw("}");
    return j.s;
}

} // namespace gltfx
