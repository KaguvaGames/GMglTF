if (!done)
{
    async_frames++;
    if (async_frames mod 60 == 0) gl_log("waiting, frame " + string(async_frames));
    if (is_struct(async_result))
    {
        checks.eq("async callback request id", async_result.request, async_request);
        if (checks.ok("async load", async_result.model > 0, string(async_result.model) + " " + async_result.message))
        {
            checks.eq("async model vertices", gltf_vertex_count(async_result.model), 14016);
            checks.eq("async error", async_result.error, GltfError.Ok);
            gltf_destroy(async_result.model);
        }
        gltf_load_async("models/does_not_exist.glb", GltfAxes.Gltf, GltfLoad.Default, method(self, function(_r) { gl_log("async missing callback: " + string(_r.model)); async_missing = _r; }));
        gl_log("async missing requested");
        async_result = -1;
    }
    else if (is_numeric(async_result) && async_missing != undefined)
    {
        checks.ok("async missing file fails", async_missing.model < 0 && async_missing.message != "", string(async_missing.model));
        done = true;
    }
    else if (async_frames > 600)
    {
        checks.ok("async load finished within 600 frames", false);
        done = true;
    }
    if (done)
    {
        global.gl_result = checks.failed == 0 ? "PASS" : "FAIL";
        gl_log("checks: " + string(checks.passed) + " passed, " + string(checks.failed) + " failed");
    }
}
if (mouse_wheel_down()) scroll += 3;
if (mouse_wheel_up()) scroll = max(scroll - 3, 0);
