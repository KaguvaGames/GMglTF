// Native test of the GMglTF core without GameMaker: loads each file given on the command line and prints what the
// GML autotest checks (counts, bounds, animations, sampled joint matrices). Build: see tests/CMakeLists.txt.
//     core_test <file> [<file>...]
#include "../src/core/gltfx_ops.h"

#include <chrono>
#include <cmath>
#include <cstdio>
#include <vector>

using namespace gltfx;

int main(int argc, char** argv)
{
    int failures = 0;
    std::printf("%s\n", api::version_string().c_str());
    for (int a = 1; a < argc; ++a)
    {
        const auto t0 = std::chrono::steady_clock::now();
        const int model = api::load(argv[a], kAxesGltf, kLoadGenerateTangents);
        const double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
        if (model <= 0)
        {
            std::printf("FAIL %s: %d %s\n", argv[a], model, api::last_error().c_str());
            ++failures;
            continue;
        }
        std::printf("== %s (%s, %.1f ms)\n", argv[a], ops::get_format(model).c_str(), ms);
        std::printf("  meshes %d nodes %d materials %d textures %d images %d skins %d animations %d cameras %d lights %d vertices %d\n",
                    ops::mesh_count(model), ops::node_count(model), ops::material_count(model), ops::texture_count(model),
                    ops::image_count(model), ops::skin_count(model), ops::animation_count(model), ops::camera_count(model),
                    ops::light_count(model), ops::vertex_count_total(model));
        std::printf("  bounds %.4f %.4f %.4f / %.4f %.4f %.4f\n", ops::get_bounds(model, 0), ops::get_bounds(model, 1), ops::get_bounds(model, 2),
                    ops::get_bounds(model, 3), ops::get_bounds(model, 4), ops::get_bounds(model, 5));
        for (int i = 0; i < ops::warning_count(model); ++i) std::printf("  warning: %s\n", ops::warning(model, i).c_str());
        for (int i = 0; i < ops::image_count(model); ++i)
            std::printf("  image %d %s %d bytes %s\n", i, ops::image_mime(model, i).c_str(), ops::image_size(model, i), ops::image_path(model, i).c_str());
        for (int i = 0; i < ops::animation_count(model); ++i)
            std::printf("  animation %d '%s' %.4f s\n", i, ops::animation_name(model, i).c_str(), ops::animation_duration(model, i));
        // every primitive with every attribute
        for (int me = 0; me < ops::mesh_count(model); ++me)
            for (int p = 0; p < ops::primitive_count(model, me); ++p)
            {
                const std::int64_t need = ops::primitive_write(model, me, p, kVtxAll, 0, -1, false, nullptr, 0);
                std::vector<std::uint8_t> buf(static_cast<std::size_t>(need > 0 ? need : 1));
                const std::int64_t got = ops::primitive_write(model, me, p, kVtxAll, 0, -1, false, buf.data(), need);
                if (got != need)
                {
                    std::printf("  FAIL write mesh %d prim %d: %lld / %lld %s\n", me, p, static_cast<long long>(got), static_cast<long long>(need),
                                api::last_error().c_str());
                    ++failures;
                }
            }
        // poses: first skin, every animation at 3 times
        if (ops::skin_count(model) > 0)
        {
            const int pose = api::pose_create(model);
            const int joints = ops::skin_joint_count(model, 0);
            std::vector<float> mats(static_cast<std::size_t>(joints) * 16);
            for (int an = 0; an < ops::animation_count(model); ++an)
            {
                const double dur = ops::animation_duration(model, an);
                for (int k = 0; k < 3; ++k)
                {
                    ops::pose_reset(pose);
                    ops::pose_apply(pose, an, dur * k / 2.0, 1.0, false);
                    ops::pose_write_skin(pose, 0, 0, reinterpret_cast<std::uint8_t*>(mats.data()), static_cast<std::int64_t>(mats.size() * 4));
                    double sum = 0;
                    for (float f : mats) sum += f;
                    std::printf("  pose anim %d t=%.3f joint0 t=(%.4f %.4f %.4f) sum=%.4f\n", an, dur * k / 2.0, mats[12], mats[13], mats[14], sum);
                }
            }
            if (ops::animation_count(model) >= 2)
            {
                ops::pose_blend(pose, 0, 0.5, 1, 0.5, 0.5, true);
                ops::pose_write_skin(pose, 0, 0, reinterpret_cast<std::uint8_t*>(mats.data()), static_cast<std::int64_t>(mats.size() * 4));
                std::printf("  blend 0/1 at 0.5: joint0 t=(%.4f %.4f %.4f)\n", mats[12], mats[13], mats[14]);
            }
            api::pose_destroy(pose);
        }
        std::string json = ops::model_info_json(model);
        std::printf("  info json %zu bytes\n", json.size());
        api::destroy(model);
    }
    std::printf("%s (%d failures)\n", failures ? "FAIL" : "PASS", failures);
    return failures ? 1 : 0;
}
