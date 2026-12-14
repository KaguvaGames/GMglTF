// GMglTF core: animation sampling, blending, world matrices, skinning matrices, vertex output.
#include "gltfx_model.h"

#include <algorithm>
#include <cmath>
#include <cstring>

namespace gltfx
{

void pose_reset(const Model& m, Pose& p)
{
    const std::size_t n = m.nodes.size();
    p.t.resize(n * 3);
    p.r.resize(n * 4);
    p.s.resize(n * 3);
    p.weights.resize(n);
    p.world.assign(n * 16, 0.0f);
    for (std::size_t i = 0; i < n; ++i)
    {
        const Node& node = m.nodes[i];
        std::memcpy(&p.t[i * 3], node.t, sizeof(node.t));
        std::memcpy(&p.r[i * 4], node.r, sizeof(node.r));
        std::memcpy(&p.s[i * 3], node.s, sizeof(node.s));
        if (!node.weights.empty()) p.weights[i] = node.weights;
        else if (node.mesh >= 0 && node.mesh < static_cast<int>(m.meshes.size())) p.weights[i] = m.meshes[static_cast<std::size_t>(node.mesh)].weights;
        else p.weights[i].clear();
    }
    p.dirty = true;
}

namespace
{

// Index k of the last key with times[k] <= t (0 when t is before the first key)
std::size_t find_key(const std::vector<float>& times, float t)
{
    if (times.size() < 2 || t <= times.front()) return 0;
    if (t >= times.back()) return times.size() - 1;
    const auto it = std::upper_bound(times.begin(), times.end(), t);
    return static_cast<std::size_t>(it - times.begin()) - 1;
}

// Samples a channel into out (comps floats)
void sample(const Channel& c, float t, float* out)
{
    const std::size_t comps = static_cast<std::size_t>(c.comps);
    const std::size_t keys = c.times.size();
    if (keys == 0) return;
    const bool cubic = c.interp == kInterpCubic;
    const std::size_t stride = cubic ? comps * 3 : comps;
    const std::size_t voff = cubic ? comps : 0; // the value sits between the in- and out-tangents
    if (c.values.size() < keys * stride) return;
    const std::size_t k = find_key(c.times, t);
    if (k + 1 >= keys || t <= c.times[k] || c.interp == kInterpStep)
    {
        std::memcpy(out, &c.values[k * stride + voff], comps * sizeof(float));
        if (c.path == kPathRotation) quat_normalize(out);
        return;
    }
    const float t0 = c.times[k], t1 = c.times[k + 1];
    const float dt = t1 - t0;
    const float u = dt > 0 ? (t - t0) / dt : 0.0f;
    const float* a = &c.values[k * stride + voff];
    const float* b = &c.values[(k + 1) * stride + voff];
    if (cubic)
    {
        const float* out_tan = &c.values[k * stride + 2 * comps];
        const float* in_tan = &c.values[(k + 1) * stride];
        const float u2 = u * u, u3 = u2 * u;
        const float h00 = 2 * u3 - 3 * u2 + 1, h10 = u3 - 2 * u2 + u, h01 = -2 * u3 + 3 * u2, h11 = u3 - u2;
        for (std::size_t i = 0; i < comps; ++i) out[i] = h00 * a[i] + h10 * dt * out_tan[i] + h01 * b[i] + h11 * dt * in_tan[i];
        if (c.path == kPathRotation) quat_normalize(out);
        return;
    }
    if (c.path == kPathRotation)
    {
        quat_slerp(a, b, u, out);
        return;
    }
    for (std::size_t i = 0; i < comps; ++i) out[i] = a[i] + (b[i] - a[i]) * u;
}

} // namespace

void pose_apply(const Model& m, Pose& p, int anim, double time, float weight, bool loop)
{
    if (anim < 0 || anim >= static_cast<int>(m.animations.size()) || weight <= 0.0f) return;
    const Animation& a = m.animations[static_cast<std::size_t>(anim)];
    double t = time;
    const double dur = a.duration;
    if (dur > 0.0)
    {
        if (loop)
        {
            t = std::fmod(t, dur);
            if (t < 0) t += dur;
        }
        else t = std::clamp(t, 0.0, dur);
    }
    else t = 0.0;
    const float ft = static_cast<float>(t);
    const float w = std::min(weight, 1.0f);
    std::vector<float> tmp;
    for (const Channel& c : a.channels)
    {
        if (c.node < 0 || c.node >= static_cast<int>(m.nodes.size())) continue;
        const std::size_t ni = static_cast<std::size_t>(c.node);
        tmp.assign(static_cast<std::size_t>(c.comps), 0.0f);
        sample(c, ft, tmp.data());
        switch (c.path)
        {
        case kPathTranslation:
        case kPathScale:
        {
            float* dst = c.path == kPathTranslation ? &p.t[ni * 3] : &p.s[ni * 3];
            for (int i = 0; i < 3; ++i) dst[i] += (tmp[static_cast<std::size_t>(i)] - dst[i]) * w;
            break;
        }
        case kPathRotation:
        {
            float* dst = &p.r[ni * 4];
            if (w >= 1.0f) std::memcpy(dst, tmp.data(), 4 * sizeof(float));
            else
            {
                float o[4];
                quat_slerp(dst, tmp.data(), w, o);
                std::memcpy(dst, o, sizeof(o));
            }
            break;
        }
        case kPathWeights:
        {
            std::vector<float>& dst = p.weights[ni];
            if (dst.size() < tmp.size()) dst.resize(tmp.size(), 0.0f);
            for (std::size_t i = 0; i < tmp.size(); ++i) dst[i] += (tmp[i] - dst[i]) * w;
            break;
        }
        default:
            break;
        }
    }
    p.dirty = true;
}

void pose_update_world(const Model& m, Pose& p)
{
    if (!p.dirty) return;
    const std::size_t n = m.nodes.size();
    p.world.resize(n * 16);
    float local[16];
    for (int ni : m.order)
    {
        const std::size_t i = static_cast<std::size_t>(ni);
        mat_from_trs(&p.t[i * 3], &p.r[i * 4], &p.s[i * 3], local);
        const int parent = m.nodes[i].parent;
        if (parent >= 0) mat_mul(&p.world[static_cast<std::size_t>(parent) * 16], local, &p.world[i * 16]);
        else std::memcpy(&p.world[i * 16], local, sizeof(local));
    }
    p.dirty = false;
}

int pose_write_skin(const Model& m, Pose& p, int skin, int layout, float* out, int max_floats)
{
    if (skin < 0 || skin >= static_cast<int>(m.skins.size())) return kOutOfRange;
    pose_update_world(m, p);
    const Skin& s = m.skins[static_cast<std::size_t>(skin)];
    const int per = layout == 1 ? 12 : 16;
    const int count = static_cast<int>(s.joints.size());
    if (count * per > max_floats) return kBufferTooSmall;
    float jm[16];
    for (int j = 0; j < count; ++j)
    {
        const int node = s.joints[static_cast<std::size_t>(j)];
        float ibm[16];
        if (static_cast<std::size_t>(j) * 16 + 16 <= s.inverse_bind.size()) std::memcpy(ibm, &s.inverse_bind[static_cast<std::size_t>(j) * 16], sizeof(ibm));
        else mat_identity(ibm);
        if (node >= 0 && node < static_cast<int>(m.nodes.size())) mat_mul(&p.world[static_cast<std::size_t>(node) * 16], ibm, jm);
        else std::memcpy(jm, ibm, sizeof(jm));
        float* o = out + j * per;
        if (per == 16) std::memcpy(o, jm, sizeof(jm));
        else
            for (int r = 0; r < 3; ++r)
                for (int c = 0; c < 4; ++c) o[r * 4 + c] = jm[c * 4 + r];
    }
    return count * per;
}

// ---------------------------------------------------------------------------------------------------------------------
// Vertex output
// ---------------------------------------------------------------------------------------------------------------------
namespace
{

inline void put_f(std::uint8_t*& o, float v)
{
    std::memcpy(o, &v, 4);
    o += 4;
}

inline std::uint8_t to_u8(float v)
{
    const float c = std::clamp(v, 0.0f, 1.0f) * 255.0f + 0.5f;
    return static_cast<std::uint8_t>(c);
}

void normalize3(float* v)
{
    const float l = std::sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
    if (l > 1e-20f)
        for (int i = 0; i < 3; ++i) v[i] /= l;
}

} // namespace

std::int64_t write_vertices(const Model& m, int mesh, int prim, int flags, const float* morph_weights, int morph_count,
                            const float* world, std::uint8_t* out, std::int64_t capacity)
{
    if (mesh < 0 || mesh >= static_cast<int>(m.meshes.size())) return kOutOfRange;
    const Mesh& me = m.meshes[static_cast<std::size_t>(mesh)];
    if (prim < 0 || prim >= static_cast<int>(me.prims.size())) return kOutOfRange;
    const Primitive& p = me.prims[static_cast<std::size_t>(prim)];
    const int stride = vertex_stride(flags);
    const std::int64_t need = static_cast<std::int64_t>(stride) * p.vertex_count;
    if (out == nullptr || capacity < need) return kBufferTooSmall;

    if (morph_weights == nullptr)
    {
        morph_weights = me.weights.data();
        morph_count = static_cast<int>(me.weights.size());
    }
    morph_count = std::min(morph_count, static_cast<int>(p.targets.size()));
    bool any_morph = false;
    for (int i = 0; i < morph_count; ++i)
        if (morph_weights[i] != 0.0f) any_morph = true;

    float nm[9] = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }; // normal matrix (inverse transpose of world's 3x3), column-major
    if (world != nullptr)
    {
        float inv[16];
        mat_invert(world, inv);
        for (int c = 0; c < 3; ++c)
            for (int r = 0; r < 3; ++r) nm[c * 3 + r] = inv[r * 4 + c];
    }

    std::uint8_t* o = out;
    for (int v = 0; v < p.vertex_count; ++v)
    {
        const std::size_t i3 = static_cast<std::size_t>(v) * 3, i4 = static_cast<std::size_t>(v) * 4, i2 = static_cast<std::size_t>(v) * 2;
        float pos[3] = { p.pos[i3], p.pos[i3 + 1], p.pos[i3 + 2] };
        float nrm[3] = { 0, 0, 1 };
        if (!p.nrm.empty()) std::memcpy(nrm, &p.nrm[i3], sizeof(nrm));
        float tan[4] = { 1, 0, 0, 1 };
        if (!p.tan.empty()) std::memcpy(tan, &p.tan[i4], sizeof(tan));
        if (any_morph)
        {
            for (int t = 0; t < morph_count; ++t)
            {
                const float w = morph_weights[t];
                if (w == 0.0f) continue;
                const MorphTarget& mt = p.targets[static_cast<std::size_t>(t)];
                if (!mt.pos.empty())
                    for (int k = 0; k < 3; ++k) pos[k] += mt.pos[i3 + static_cast<std::size_t>(k)] * w;
                if (!mt.nrm.empty())
                    for (int k = 0; k < 3; ++k) nrm[k] += mt.nrm[i3 + static_cast<std::size_t>(k)] * w;
                if (!mt.tan.empty())
                    for (int k = 0; k < 3; ++k) tan[k] += mt.tan[i3 + static_cast<std::size_t>(k)] * w;
            }
            normalize3(nrm);
            normalize3(tan);
        }
        if (world != nullptr)
        {
            float q[3];
            for (int r = 0; r < 3; ++r) q[r] = world[r] * pos[0] + world[4 + r] * pos[1] + world[8 + r] * pos[2] + world[12 + r];
            std::memcpy(pos, q, sizeof(q));
            for (int r = 0; r < 3; ++r) q[r] = nm[r] * nrm[0] + nm[3 + r] * nrm[1] + nm[6 + r] * nrm[2];
            std::memcpy(nrm, q, sizeof(q));
            normalize3(nrm);
            for (int r = 0; r < 3; ++r) q[r] = world[r] * tan[0] + world[4 + r] * tan[1] + world[8 + r] * tan[2];
            std::memcpy(tan, q, sizeof(q));
            normalize3(tan);
        }
        put_f(o, pos[0]);
        put_f(o, pos[1]);
        put_f(o, pos[2]);
        if (flags & kVtxNormal)
        {
            put_f(o, nrm[0]);
            put_f(o, nrm[1]);
            put_f(o, nrm[2]);
        }
        if (flags & kVtxColour)
        {
            if (!p.col.empty())
                for (int k = 0; k < 4; ++k) *o++ = to_u8(p.col[i4 + static_cast<std::size_t>(k)]);
            else
                for (int k = 0; k < 4; ++k) *o++ = 255;
        }
        if (flags & kVtxTexcoord)
        {
            put_f(o, p.uv0.empty() ? 0.0f : p.uv0[i2]);
            put_f(o, p.uv0.empty() ? 0.0f : p.uv0[i2 + 1]);
        }
        if (flags & kVtxTangent)
            for (float x : tan) put_f(o, x);
        if (flags & kVtxTexcoord2)
        {
            const std::vector<float>& uv = p.uv1.empty() ? p.uv0 : p.uv1;
            put_f(o, uv.empty() ? 0.0f : uv[i2]);
            put_f(o, uv.empty() ? 0.0f : uv[i2 + 1]);
        }
        if (flags & kVtxJoints)
        {
            for (int k = 0; k < 4; ++k)
            {
                const unsigned j = p.joints.empty() ? 0u : p.joints[i4 + static_cast<std::size_t>(k)];
                *o++ = static_cast<std::uint8_t>(j > 255u ? 255u : j);
            }
        }
        if (flags & kVtxWeights)
        {
            if (p.weights.empty())
            {
                put_f(o, 1.0f);
                put_f(o, 0.0f);
                put_f(o, 0.0f);
                put_f(o, 0.0f);
            }
            else
                for (int k = 0; k < 4; ++k) put_f(o, p.weights[i4 + static_cast<std::size_t>(k)]);
        }
    }
    return static_cast<std::int64_t>(o - out);
}

} // namespace gltfx
