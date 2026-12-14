/// Self-test: runs gl_run_checks, then one asynchronous load (gltf_load_async), then shows the results
checks = gl_run_checks();
async_request = -1;
async_result = undefined;
async_frames = 0;
async_missing = undefined;
done = false;
scroll = 0;
async_request = gltf_load_async(gltf_is_browser() ? "models/cesium_man.glb" : working_directory + "models/cesium_man.glb",
                                GltfAxes.Gltf, GltfLoad.Default, method(self, function(_r) { async_result = _r; }));
checks.ok("async request id", async_request > 0, string(async_request));
