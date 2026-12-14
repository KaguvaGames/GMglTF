// GMglTF core: math, axis conversion and the clean-up after import (finalize).
#include "gltfx_model.h"

#include <algorithm>
#include <cmath>
#include <cstring>

namespace gltfx
{

// ---------------------------------------------------------------------------------------------------------------------
// Math (column-major: m[col * 4 + row])
// ---------------------------------------------------------------------------------------------------------------------

void mat_identity(float* m)
{
    std::memset(m, 0, 16 * sizeof(float));
    m[0] = m[5] = m[10] = m[15] = 1.0f;
}

void mat_mul(const float* a, const float* b, float* out)
{
    for (int c = 0; c < 4; ++c)
        for (int r = 0; r < 4; ++r)
        {
            float v = 0.0f;
            for (int k = 0; k < 4; ++k) v += a[k * 4 + r] * b[c * 4 + k];
            out[c * 4 + r] = v;
        }
}

void mat_from_trs(const float* t, const float* q, const float* s, float* m)
{
    const float x = q[0], y = q[1], z = q[2], w = q[3];
    const float xx = x * x, yy = y * y, zz = z * z, xy = x * y, xz = x * z, yz = y * z, wx = w * x, wy = w * y, wz = w * z;
    m[0] = (1 - 2 * (yy + zz)) * s[0];
    m[1] = (2 * (xy + wz)) * s[0];
    m[2] = (2 * (xz - wy)) * s[0];
    m[3] = 0;
    m[4] = (2 * (xy - wz)) * s[1];
    m[5] = (1 - 2 * (xx + zz)) * s[1];
    m[6] = (2 * (yz + wx)) * s[1];
    m[7] = 0;
    m[8] = (2 * (xz + wy)) * s[2];
    m[9] = (2 * (yz - wx)) * s[2];
    m[10] = (1 - 2 * (xx + yy)) * s[2];
    m[11] = 0;
    m[12] = t[0];
    m[13] = t[1];
    m[14] = t[2];
    m[15] = 1;
}

bool mat_invert(const float* m, float* out)
{
    float inv[16];
    inv[0] = m[5] * m[10] * m[15] - m[5] * m[11] * m[14] - m[9] * m[6] * m[15] + m[9] * m[7] * m[14] + m[13] * m[6] * m[11] - m[13] * m[7] * m[10];
    inv[4] = -m[4] * m[10] * m[15] + m[4] * m[11] * m[14] + m[8] * m[6] * m[15] - m[8] * m[7] * m[14] - m[12] * m[6] * m[11] + m[12] * m[7] * m[10];
    inv[8] = m[4] * m[9] * m[15] - m[4] * m[11] * m[13] - m[8] * m[5] * m[15] + m[8] * m[7] * m[13] + m[12] * m[5] * m[11] - m[12] * m[7] * m[9];
    inv[12] = -m[4] * m[9] * m[14] + m[4] * m[10] * m[13] + m[8] * m[5] * m[14] - m[8] * m[6] * m[13] - m[12] * m[5] * m[10] + m[12] * m[6] * m[9];
    inv[1] = -m[1] * m[10] * m[15] + m[1] * m[11] * m[14] + m[9] * m[2] * m[15] - m[9] * m[3] * m[14] - m[13] * m[2] * m[11] + m[13] * m[3] * m[10];
    inv[5] = m[0] * m[10] * m[15] - m[0] * m[11] * m[14] - m[8] * m[2] * m[15] + m[8] * m[3] * m[14] + m[12] * m[2] * m[11] - m[12] * m[3] * m[10];
    inv[9] = -m[0] * m[9] * m[15] + m[0] * m[11] * m[13] + m[8] * m[1] * m[15] - m[8] * m[3] * m[13] - m[12] * m[1] * m[11] + m[12] * m[3] * m[9];
    inv[13] = m[0] * m[9] * m[14] - m[0] * m[10] * m[13] - m[8] * m[1] * m[14] + m[8] * m[2] * m[13] + m[12] * m[1] * m[10] - m[12] * m[2] * m[9];
    inv[2] = m[1] * m[6] * m[15] - m[1] * m[7] * m[14] - m[5] * m[2] * m[15] + m[5] * m[3] * m[14] + m[13] * m[2] * m[7] - m[13] * m[3] * m[6];
    inv[6] = -m[0] * m[6] * m[15] + m[0] * m[7] * m[14] + m[4] * m[2] * m[15] - m[4] * m[3] * m[14] - m[12] * m[2] * m[7] + m[12] * m[3] * m[6];
    inv[10] = m[0] * m[5] * m[15] - m[0] * m[7] * m[13] - m[4] * m[1] * m[15] + m[4] * m[3] * m[13] + m[12] * m[1] * m[7] - m[12] * m[3] * m[5];
    inv[14] = -m[0] * m[5] * m[14] + m[0] * m[6] * m[13] + m[4] * m[1] * m[14] - m[4] * m[2] * m[13] - m[12] * m[1] * m[6] + m[12] * m[2] * m[5];
    inv[3] = -m[1] * m[6] * m[11] + m[1] * m[7] * m[10] + m[5] * m[2] * m[11] - m[5] * m[3] * m[10] - m[9] * m[2] * m[7] + m[9] * m[3] * m[6];
    inv[7] = m[0] * m[6] * m[11] - m[0] * m[7] * m[10] - m[4] * m[2] * m[11] + m[4] * m[3] * m[10] + m[8] * m[2] * m[7] - m[8] * m[3] * m[6];
    inv[11] = -m[0] * m[5] * m[11] + m[0] * m[7] * m[9] + m[4] * m[1] * m[11] - m[4] * m[3] * m[9] - m[8] * m[1] * m[7] + m[8] * m[3] * m[5];
    inv[15] = m[0] * m[5] * m[10] - m[0] * m[6] * m[9] - m[4] * m[1] * m[10] + m[4] * m[2] * m[9] + m[8] * m[1] * m[6] - m[8] * m[2] * m[5];
    const float det = m[0] * inv[0] + m[1] * inv[4] + m[2] * inv[8] + m[3] * inv[12];
    if (std::fabs(det) < 1e-30f)
    {
        mat_identity(out);
        return false;
    }
    const float k = 1.0f / det;
    for (int i = 0; i < 16; ++i) out[i] = inv[i] * k;
    return true;
}

void quat_normalize(float* q)
{
    const float l = std::sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2] + q[3] * q[3]);
    if (l < 1e-20f)
    {
        q[0] = q[1] = q[2] = 0.0f;
        q[3] = 1.0f;
        return;
    }
    for (int i = 0; i < 4; ++i) q[i] /= l;
}

void mat_decompose(const float* m, float* t, float* r, float* s)
{
    t[0] = m[12];
    t[1] = m[13];
    t[2] = m[14];
    float c[3][3];
    for (int i = 0; i < 3; ++i)
    {
        s[i] = std::sqrt(m[i * 4] * m[i * 4] + m[i * 4 + 1] * m[i * 4 + 1] + m[i * 4 + 2] * m[i * 4 + 2]);
        for (int k = 0; k < 3; ++k) c[i][k] = s[i] > 1e-20f ? m[i * 4 + k] / s[i] : 0.0f; // c[col][row]
    }
    // a mirrored matrix: put the mirror in the x scale
    const float det = c[0][0] * (c[1][1] * c[2][2] - c[2][1] * c[1][2]) - c[1][0] * (c[0][1] * c[2][2] - c[2][1] * c[0][2]) +
                      c[2][0] * (c[0][1] * c[1][2] - c[1][1] * c[0][2]);
    if (det < 0)
    {
        s[0] = -s[0];
        for (int k = 0; k < 3; ++k) c[0][k] = -c[0][k];
    }
    // rotation matrix R[row][col] = c[col][row] -> quaternion
    const float m00 = c[0][0], m11 = c[1][1], m22 = c[2][2];
    const float tr = m00 + m11 + m22;
    if (tr > 0)
    {
        const float k = 0.5f / std::sqrt(tr + 1.0f);
        r[3] = 0.25f / k;
        r[0] = (c[1][2] - c[2][1]) * k;
        r[1] = (c[2][0] - c[0][2]) * k;
        r[2] = (c[0][1] - c[1][0]) * k;
    }
    else if (m00 > m11 && m00 > m22)
    {
        const float k = 2.0f * std::sqrt(1.0f + m00 - m11 - m22);
        r[3] = (c[1][2] - c[2][1]) / k;
        r[0] = 0.25f * k;
        r[1] = (c[1][0] + c[0][1]) / k;
        r[2] = (c[2][0] + c[0][2]) / k;
    }
    else if (m11 > m22)
    {
        const float k = 2.0f * std::sqrt(1.0f + m11 - m00 - m22);
        r[3] = (c[2][0] - c[0][2]) / k;
        r[0] = (c[1][0] + c[0][1]) / k;
        r[1] = 0.25f * k;
        r[2] = (c[2][1] + c[1][2]) / k;
    }
    else
    {
        const float k = 2.0f * std::sqrt(1.0f + m22 - m00 - m11);
        r[3] = (c[0][1] - c[1][0]) / k;
        r[0] = (c[2][0] + c[0][2]) / k;
        r[1] = (c[2][1] + c[1][2]) / k;
        r[2] = 0.25f * k;
    }
    quat_normalize(r);
}

void quat_slerp(const float* a, const float* b, float k, float* out)
{
    float bb[4] = { b[0], b[1], b[2], b[3] };
    float d = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3];
    if (d < 0)
    {
        d = -d;
        for (float& v : bb) v = -v;
    }
    float ka, kb;
    if (d > 0.9995f)
    {
        ka = 1.0f - k;
        kb = k;
    }
    else
    {
        const float th = std::acos(d);
        const float sn = std::sin(th);
        ka = std::sin((1.0f - k) * th) / sn;
        kb = std::sin(k * th) / sn;
    }
    for (int i = 0; i < 4; ++i) out[i] = a[i] * ka + bb[i] * kb;
    quat_normalize(out);
}

int vertex_stride(std::int32_t flags)
{
    int s = 12; // position is always there
    if (flags & kVtxNormal) s += 12;
    if (flags & kVtxColour) s += 4;
    if (flags & kVtxTexcoord) s += 8;
    if (flags & kVtxTangent) s += 16;
    if (flags & kVtxTexcoord2) s += 8;
    if (flags & kVtxJoints) s += 4;
    if (flags & kVtxWeights) s += 16;
    return s;
}

// ---------------------------------------------------------------------------------------------------------------------
// Axis conversion: a signed permutation C, new[i] = sign[i] * old[perm[i]]
// ---------------------------------------------------------------------------------------------------------------------
namespace
{

struct Basis
{
    int perm[3] = { 0, 1, 2 };
    float sign[3] = { 1, 1, 1 };
    float det = 1;

    void vec(float* v) const
    {
        const float o[3] = { v[0], v[1], v[2] };
        for (int i = 0; i < 3; ++i) v[i] = sign[i] * o[perm[i]];
    }
    void quat(float* q) const
    {
        vec(q);
        for (int i = 0; i < 3; ++i) q[i] *= det;
    }
    void scale(float* s) const
    {
        const float o[3] = { s[0], s[1], s[2] };
        for (int i = 0; i < 3; ++i) s[i] = o[perm[i]];
    }
    void mat(float* m) const // C M C^T
    {
        float o[16];
        std::memcpy(o, m, sizeof(o));
        auto at = [&](int row, int col) -> float { return o[col * 4 + row]; };
        for (int r = 0; r < 3; ++r)
        {
            for (int c = 0; c < 3; ++c) m[c * 4 + r] = sign[r] * sign[c] * at(perm[r], perm[c]);
            m[12 + r] = sign[r] * at(perm[r], 3);
            m[r * 4 + 3] = sign[r] * at(3, perm[r]);
        }
        m[15] = o[15];
    }
};

Basis basis_for(int axes)
{
    Basis b;
    switch (axes)
    {
    case kAxesYUpLeftHanded:
        b.sign[2] = -1;
        break;
    case kAxesZUpLeftHanded:
        b.perm[1] = 2;
        b.perm[2] = 1;
        break;
    case kAxesZUpRightHanded:
        b.perm[1] = 2;
        b.perm[2] = 1;
        b.sign[1] = -1;
        break;
    default:
        break;
    }
    // determinant of a signed permutation: product of signs times the permutation's parity
    float parity = 1;
    for (int i = 0; i < 3; ++i)
        for (int j = i + 1; j < 3; ++j)
            if (b.perm[i] > b.perm[j]) parity = -parity;
    b.det = parity * b.sign[0] * b.sign[1] * b.sign[2];
    return b;
}

void convert_vec_array(const Basis& b, std::vector<float>& a, int stride)
{
    for (std::size_t i = 0; i + 2 < a.size(); i += static_cast<std::size_t>(stride)) b.vec(&a[i]);
}

template <class T>
void swap_winding(std::vector<T>& a, int comps, int vertex_count)
{
    if (a.empty()) return;
    for (int v = 0; v + 2 < vertex_count; v += 3)
        for (int c = 0; c < comps; ++c) std::swap(a[static_cast<std::size_t>((v + 1) * comps + c)], a[static_cast<std::size_t>((v + 2) * comps + c)]);
}

void apply_axes(Model& m, int axes)
{
    const Basis b = basis_for(axes);
    m.axes = axes;
    float fwd[3] = { 0, 0, 1 }, up[3] = { 0, 1, 0 }, cam[3] = { 0, 0, -1 };
    b.vec(fwd);
    b.vec(up);
    b.vec(cam);
    std::memcpy(m.forward, fwd, sizeof(fwd));
    std::memcpy(m.up, up, sizeof(up));
    std::memcpy(m.cam_forward, cam, sizeof(cam));
    if (axes == kAxesGltf) return;

    for (Mesh& mesh : m.meshes)
        for (Primitive& p : mesh.prims)
        {
            convert_vec_array(b, p.pos, 3);
            convert_vec_array(b, p.nrm, 3);
            for (std::size_t i = 0; i + 3 < p.tan.size(); i += 4)
            {
                b.vec(&p.tan[i]);
                p.tan[i + 3] *= b.det;
            }
            for (MorphTarget& t : p.targets)
            {
                convert_vec_array(b, t.pos, 3);
                convert_vec_array(b, t.nrm, 3);
                convert_vec_array(b, t.tan, 3);
            }
            if (b.det < 0)
            {
                const int n = p.vertex_count;
                swap_winding(p.pos, 3, n);
                swap_winding(p.nrm, 3, n);
                swap_winding(p.tan, 4, n);
                swap_winding(p.uv0, 2, n);
                swap_winding(p.uv1, 2, n);
                swap_winding(p.col, 4, n);
                swap_winding(p.joints, 4, n);
                swap_winding(p.weights, 4, n);
                for (MorphTarget& t : p.targets)
                {
                    swap_winding(t.pos, 3, n);
                    swap_winding(t.nrm, 3, n);
                    swap_winding(t.tan, 3, n);
                }
            }
        }
    for (Node& n : m.nodes)
    {
        b.vec(n.t);
        b.quat(n.r);
        b.scale(n.s);
    }
    for (Skin& s : m.skins)
        for (std::size_t i = 0; i + 15 < s.inverse_bind.size(); i += 16) b.mat(&s.inverse_bind[i]);
    for (Animation& a : m.animations)
        for (Channel& c : a.channels)
        {
            if (c.path == kPathWeights) continue;
            for (std::size_t i = 0; i + static_cast<std::size_t>(c.comps) <= c.values.size(); i += static_cast<std::size_t>(c.comps))
            {
                if (c.path == kPathTranslation) b.vec(&c.values[i]);
                else if (c.path == kPathRotation) b.quat(&c.values[i]);
                else b.scale(&c.values[i]);
            }
        }
}

void make_flat_normals(Primitive& p)
{
    p.nrm.assign(static_cast<std::size_t>(p.vertex_count) * 3, 0.0f);
    for (int v = 0; v + 2 < p.vertex_count; v += 3)
    {
        const float* a = &p.pos[static_cast<std::size_t>(v) * 3];
        const float* b = a + 3;
        const float* c = a + 6;
        const float e1[3] = { b[0] - a[0], b[1] - a[1], b[2] - a[2] };
        const float e2[3] = { c[0] - a[0], c[1] - a[1], c[2] - a[2] };
        float n[3] = { e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0] };
        const float l = std::sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
        if (l > 1e-20f)
            for (float& x : n) x /= l;
        for (int k = 0; k < 3; ++k) std::memcpy(&p.nrm[static_cast<std::size_t>(v + k) * 3], n, sizeof(n));
    }
}

// Per-triangle tangents from the uv gradient, made orthogonal to each vertex normal.
void make_tangents(Primitive& p)
{
    p.tan.assign(static_cast<std::size_t>(p.vertex_count) * 4, 0.0f);
    for (int v = 0; v + 2 < p.vertex_count; v += 3)
    {
        const float* p0 = &p.pos[static_cast<std::size_t>(v) * 3];
        const float* t0 = &p.uv0[static_cast<std::size_t>(v) * 2];
        const float e1[3] = { p0[3] - p0[0], p0[4] - p0[1], p0[5] - p0[2] };
        const float e2[3] = { p0[6] - p0[0], p0[7] - p0[1], p0[8] - p0[2] };
        const float du1 = t0[2] - t0[0], dv1 = t0[3] - t0[1], du2 = t0[4] - t0[0], dv2 = t0[5] - t0[1];
        float r = du1 * dv2 - du2 * dv1;
        r = std::fabs(r) < 1e-20f ? 1.0f : 1.0f / r;
        const float sdir[3] = { (dv2 * e1[0] - dv1 * e2[0]) * r, (dv2 * e1[1] - dv1 * e2[1]) * r, (dv2 * e1[2] - dv1 * e2[2]) * r };
        const float tdir[3] = { (du1 * e2[0] - du2 * e1[0]) * r, (du1 * e2[1] - du2 * e1[1]) * r, (du1 * e2[2] - du2 * e1[2]) * r };
        for (int k = 0; k < 3; ++k)
        {
            const float* n = &p.nrm[static_cast<std::size_t>(v + k) * 3];
            const float d = n[0] * sdir[0] + n[1] * sdir[1] + n[2] * sdir[2];
            float t[3] = { sdir[0] - n[0] * d, sdir[1] - n[1] * d, sdir[2] - n[2] * d };
            const float l = std::sqrt(t[0] * t[0] + t[1] * t[1] + t[2] * t[2]);
            if (l > 1e-20f)
                for (float& x : t) x /= l;
            else
            {
                t[0] = 1;
                t[1] = t[2] = 0;
            }
            const float c[3] = { n[1] * t[2] - n[2] * t[1], n[2] * t[0] - n[0] * t[2], n[0] * t[1] - n[1] * t[0] };
            const float w = (c[0] * tdir[0] + c[1] * tdir[1] + c[2] * tdir[2]) < 0.0f ? -1.0f : 1.0f;
            float* o = &p.tan[static_cast<std::size_t>(v + k) * 4];
            o[0] = t[0];
            o[1] = t[1];
            o[2] = t[2];
            o[3] = w;
        }
    }
}

void grow(float* bmin, float* bmax, const float* v, bool& first)
{
    for (int k = 0; k < 3; ++k)
    {
        if (first || v[k] < bmin[k]) bmin[k] = v[k];
        if (first || v[k] > bmax[k]) bmax[k] = v[k];
    }
    first = false;
}

void xform_point(const float* m, const float* v, float* o)
{
    for (int r = 0; r < 3; ++r) o[r] = m[r] * v[0] + m[4 + r] * v[1] + m[8 + r] * v[2] + m[12 + r];
}

} // namespace

void finalize(Model& m, int axes, int flags)
{
    m.flags = flags;
    // flip v / missing normals before the axis change (they're computed from positions in the file's space)
    for (Mesh& mesh : m.meshes)
        for (Primitive& p : mesh.prims)
        {
            if (flags & kLoadFlipV)
            {
                for (std::size_t i = 1; i < p.uv0.size(); i += 2) p.uv0[i] = 1.0f - p.uv0[i];
                for (std::size_t i = 1; i < p.uv1.size(); i += 2) p.uv1[i] = 1.0f - p.uv1[i];
            }
            if (p.nrm.empty() && p.vertex_count > 0) make_flat_normals(p);
            if ((flags & kLoadGenerateTangents) && p.tan.empty() && !p.uv0.empty() && p.vertex_count > 0) make_tangents(p);
            bool first = true;
            for (int v = 0; v < p.vertex_count; ++v) grow(p.bmin, p.bmax, &p.pos[static_cast<std::size_t>(v) * 3], first);
        }
    apply_axes(m, axes);
    // primitive bounds again in the new axes
    for (Mesh& mesh : m.meshes)
        for (Primitive& p : mesh.prims)
        {
            bool first = true;
            for (int v = 0; v < p.vertex_count; ++v) grow(p.bmin, p.bmax, &p.pos[static_cast<std::size_t>(v) * 3], first);
        }

    // node order (parents first) and the rest pose
    const int n = static_cast<int>(m.nodes.size());
    m.order.clear();
    m.order.reserve(static_cast<std::size_t>(n));
    for (int i = 0; i < n; ++i)
        if (m.nodes[static_cast<std::size_t>(i)].parent < 0) m.order.push_back(i);
    for (std::size_t k = 0; k < m.order.size() && m.order.size() <= static_cast<std::size_t>(n); ++k)
        for (int c : m.nodes[static_cast<std::size_t>(m.order[k])].children) m.order.push_back(c);
    if (m.order.size() != static_cast<std::size_t>(n)) m.warnings.push_back("node hierarchy has a cycle or shared children");

    Pose rest;
    pose_reset(m, rest);
    pose_update_world(m, rest);
    m.rest_world = rest.world;

    // bounds of the default scene in its rest pose (skinned meshes: skinned in the rest pose)
    bool first = true;
    std::vector<int> stack;
    if (m.scene >= 0 && m.scene < static_cast<int>(m.scenes.size())) stack = m.scenes[static_cast<std::size_t>(m.scene)].roots;
    else
        for (int i = 0; i < n; ++i)
            if (m.nodes[static_cast<std::size_t>(i)].parent < 0) stack.push_back(i);
    std::vector<float> skin_mats;
    int guard = 0;
    while (!stack.empty() && guard++ < 1000000)
    {
        const int ni = stack.back();
        stack.pop_back();
        if (ni < 0 || ni >= n) continue;
        const Node& node = m.nodes[static_cast<std::size_t>(ni)];
        for (int c : node.children) stack.push_back(c);
        if (node.mesh < 0 || node.mesh >= static_cast<int>(m.meshes.size())) continue;
        const float* world = &m.rest_world[static_cast<std::size_t>(ni) * 16];
        const bool skinned = node.skin >= 0 && node.skin < static_cast<int>(m.skins.size());
        if (skinned)
        {
            const Skin& sk = m.skins[static_cast<std::size_t>(node.skin)];
            skin_mats.assign(sk.joints.size() * 16, 0.0f);
            pose_write_skin(m, rest, node.skin, 0, skin_mats.data(), static_cast<int>(skin_mats.size()));
        }
        for (const Primitive& p : m.meshes[static_cast<std::size_t>(node.mesh)].prims)
        {
            if (skinned && !p.joints.empty())
            {
                for (int v = 0; v < p.vertex_count; ++v)
                {
                    const float* pos = &p.pos[static_cast<std::size_t>(v) * 3];
                    float acc[3] = { 0, 0, 0 };
                    for (int k = 0; k < 4; ++k)
                    {
                        const float w = p.weights[static_cast<std::size_t>(v) * 4 + static_cast<std::size_t>(k)];
                        const std::size_t j = p.joints[static_cast<std::size_t>(v) * 4 + static_cast<std::size_t>(k)];
                        if (w == 0.0f || j * 16 >= skin_mats.size()) continue;
                        float o[3];
                        xform_point(&skin_mats[j * 16], pos, o);
                        for (int c = 0; c < 3; ++c) acc[c] += o[c] * w;
                    }
                    grow(m.bmin, m.bmax, acc, first);
                }
            }
            else if (p.vertex_count > 0)
            {
                for (int c = 0; c < 8; ++c)
                {
                    const float corner[3] = { (c & 1) ? p.bmax[0] : p.bmin[0], (c & 2) ? p.bmax[1] : p.bmin[1], (c & 4) ? p.bmax[2] : p.bmin[2] };
                    float o[3];
                    xform_point(world, corner, o);
                    grow(m.bmin, m.bmax, o, first);
                }
            }
        }
    }
    m.has_bounds = !first;
}

} // namespace gltfx
