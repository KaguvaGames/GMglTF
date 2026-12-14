/* GMglTF for HTML5: the C++ of the native platforms compiled to WebAssembly (cgltf and ufbx included), plus this glue.
 * Made by tools/web/make_web.py: edit tools/web/bridge.js or the C++ sources, not GMglTF.js.
 *
 * GameMaker's functions pass numbers, strings, and ArrayBuffers (buffer_get_address). Numbers go straight in. Arguments
 * packed by extgen are copied into WebAssembly's memory, results out of it. For the game's own buffers the C++ says
 * which bytes it reads and writes (gmgltf_reading, gmgltf_written), so nothing else is copied.
 *
 * Contains cgltf 1.15, Copyright (c) 2018-2021 Johannes Kuhlmann, and ufbx 0.21.3, Copyright (c) 2020 Samuli Raivio: MIT
 * License (the full texts are in the extension's source/third_party).
 */
var GMglTF_wasm = (function () {
    'use strict';
    // where this script is (html5game/): GameMaker puts the included files there
    var here = typeof document !== 'undefined' && document.currentScript ? document.currentScript.src.replace(/[^\/]*$/, '') : '';
    var E = null, u8 = null, dv = null, error = '';
    var args = 0, argsSize = 0, ret = 0, retSize = 0, text = 0, textSize = 0;
    var pool = [], queued = 0; // [address, capacity, ArrayBuffer, size] for each buffer of the coming call
    var enc = new TextEncoder(), dec = new TextDecoder('utf-8');

    function mem() {
        if (u8 === null || u8.buffer !== E.memory.buffer) { u8 = new Uint8Array(E.memory.buffer); dv = new DataView(E.memory.buffer); }
        return u8;
    }
    function find(p) {
        for (var i = 0; i < queued; i++) { var r = pool[i]; if (p >= r[0] && p <= r[0] + r[3]) return r; }
        return null;
    }
    function string(p) {
        var m = mem(), e = p;
        while (m[e] !== 0) e++;
        return e === p ? '' : dec.decode(m.subarray(p, e));
    }
    function clock() { return typeof performance !== 'undefined' ? performance.now() : Date.now(); }
    var known = {
        gmgltf_reading: function (p, n) { var r = find(p); if (r) mem().set(new Uint8Array(r[2], p - r[0], n), p); },
        gmgltf_written: function (p, n) { var r = find(p); if (r) new Uint8Array(r[2], p - r[0], n).set(mem().subarray(p, p + n)); },
        // gltf_load_async: an included file, a file next to the page, or a full URL. The bytes go to gmgltf_fetched on a later frame
        gmgltf_fetch: function (id, p) {
            var name = string(p), done = function (ab) {
                if (E === null) return;
                var n = ab === null ? -1 : ab.byteLength, at = n > 0 ? E.malloc(n) : 0;
                if (at) mem().set(new Uint8Array(ab), at);
                E.gmgltf_fetched(id, api.text(name), at, n);
                if (at) E.free(at);
            };
            // names from inside a model file may hold spaces; what is already %-encoded stays as it is
            var url = encodeURI(name).replace(/%25([0-9A-Fa-f]{2})/g, '%$1').replace(/#/g, '%23');
            var get = function (u) { return fetch(u).then(function (r) { return r.ok ? r.arrayBuffer() : null; }, function () { return null; }); };
            var own = here !== '' && !/^([A-Za-z][A-Za-z0-9+.-]*:|\/)/.test(name);
            get(own ? here + url : url).then(function (ab) { return ab === null && own ? get(url) : ab; }).then(done, function () { done(null); });
        },
        emscripten_notify_memory_growth: function () { u8 = null; },
        emscripten_get_now: clock,
        clock_time_get: function (id, precision, out) { mem(); dv.setBigUint64(out, BigInt(Math.round(clock() * 1e6)), true); return 0; },
        fd_write: function (fd, iov, n, out) {
            mem(); var s = '', total = 0;
            for (var i = 0; i < n; i++) { var p = dv.getUint32(iov + i * 8, true), l = dv.getUint32(iov + i * 8 + 4, true); s += dec.decode(u8.subarray(p, p + l)); total += l; }
            dv.setUint32(out, total, true); if (s.trim() !== '') console.log('GMglTF: ' + s); return 0;
        },
        proc_exit: function (c) { throw new Error('GMglTF: the WebAssembly module stopped with code ' + c); }
    };
    // Everything else the C library names (files, environment...) is never used: 52 is "not supported"
    function imports(module) {
        var o = {};
        WebAssembly.Module.imports(module).forEach(function (i) {
            if (!o[i.module]) o[i.module] = {};
            if (i.kind === 'function') o[i.module][i.name] = known[i.name] || function () { return 52; };
        });
        return o;
    }
    function start(instance) {
        E = instance.exports;
        if (E._initialize) E._initialize();
    }
    function bytes(b64) {
        var s = atob(b64), b = new Uint8Array(s.length);
        for (var i = 0; i < s.length; i++) b[i] = s.charCodeAt(i);
        return b;
    }
    // Raw deflate (RFC 1951). The browser's own DecompressionStream can't be waited for, and the game starts right away
    function inflate(src, size) {
        var out = new Uint8Array(size), o = 0, i = 0, hold = 0, have = 0;
        function bits(n) {
            while (have < n) { hold |= src[i++] << have; have += 8; }
            var v = hold & ((1 << n) - 1);
            hold >>>= n; have -= n;
            return v;
        }
        function tree(lengths) {
            var count = new Uint16Array(16), next = new Uint16Array(16), symbols = new Uint16Array(lengths.length), k;
            for (k = 0; k < lengths.length; k++) count[lengths[k]]++;
            count[0] = 0;
            for (k = 1; k < 16; k++) next[k] = next[k - 1] + count[k - 1];
            for (k = 0; k < lengths.length; k++) if (lengths[k]) symbols[next[lengths[k]]++] = k;
            return { count: count, symbols: symbols };
        }
        function symbol(t) {
            var code = 0, first = 0, index = 0;
            for (var n = 1; n < 16; n++) {
                if (have === 0) { hold = src[i++]; have = 8; }
                code |= hold & 1; hold >>>= 1; have--;
                var c = t.count[n];
                if (code - c < first) return t.symbols[index + code - first];
                index += c; first = (first + c) << 1; code <<= 1;
            }
            throw new Error('damaged data');
        }
        var lenBase = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258];
        var lenBits = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0];
        var order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15];
        var last, type, lit, dist, k;
        do {
            last = bits(1); type = bits(2);
            if (type === 0) {
                hold = have = 0;
                var n = src[i] | src[i + 1] << 8; i += 4;
                out.set(src.subarray(i, i + n), o); o += n; i += n;
                continue;
            }
            if (type === 1) {
                var f = new Uint8Array(288);
                f.fill(8, 0, 144); f.fill(9, 144, 256); f.fill(7, 256, 280); f.fill(8, 280, 288);
                lit = tree(f); dist = tree(new Uint8Array(30).fill(5));
            } else {
                var nl = bits(5) + 257, nd = bits(5) + 1, nc = bits(4) + 4, cl = new Uint8Array(19), all = new Uint8Array(nl + nd);
                for (k = 0; k < nc; k++) cl[order[k]] = bits(3);
                var ct = tree(cl);
                for (k = 0; k < nl + nd;) {
                    var s = symbol(ct);
                    if (s < 16) all[k++] = s;
                    else { var v = s === 16 ? all[k - 1] : 0, r = s === 16 ? 3 + bits(2) : s === 17 ? 3 + bits(3) : 11 + bits(7); while (r--) all[k++] = v; }
                }
                lit = tree(all.subarray(0, nl)); dist = tree(all.subarray(nl));
            }
            for (;;) {
                var y = symbol(lit);
                if (y < 256) { out[o++] = y; continue; }
                if (y === 256) break;
                var len = lenBase[y - 257] + bits(lenBits[y - 257]), d = symbol(dist);
                var eb = d < 4 ? 0 : (d >> 1) - 1, back = d < 4 ? d + 1 : ((2 + (d & 1)) << eb) + 1 + bits(eb);
                while (len--) { out[o] = out[o - back]; o++; }
            }
        } while (!last);
        if (o !== size) throw new Error('damaged data');
        return out;
    }
    function failed(e) { error = String(e); console.error('GMglTF: WebAssembly did not start (' + error + '). It needs a browser of 2023 or later.'); }
    function load(b64, size) {
        if (typeof WebAssembly === 'undefined') { failed('no WebAssembly'); return; }
        var code;
        try { code = inflate(bytes(b64), size); } catch (e) { failed(e); return; }
        try {
            var m = new WebAssembly.Module(code);
            start(new WebAssembly.Instance(m, imports(m)));
        } catch (e) {
            // Some browsers refuse to compile on the main thread: gltf_web_is_ready() turns true a moment later
            WebAssembly.compile(code).then(function (m) { return WebAssembly.instantiate(m, imports(m)).then(start); }).catch(failed);
        }
    }

    var api = {
        load: load,
        // GameMaker's numbers; an instance id or another reference is an object here: { type, value }
        num: function (v) { return typeof v === 'number' ? v : v !== null && typeof v === 'object' && typeof v.value === 'number' ? v.value : Number(v); },
        ready: function () { return E !== null; },
        exports: function () { return E; },
        queue: function (ab, size) {
            if (E === null) return 0;
            size = Math.min(size, ab.byteLength);
            var r = pool[queued];
            if (!r) r = pool[queued] = [0, 0, null, 0];
            if (r[1] < size || r[0] === 0) {
                if (r[0]) E.free(r[0]);
                r[1] = Math.max(size + (size >> 1), 4096);
                r[0] = E.malloc(r[1]);
            }
            r[2] = ab; r[3] = size;
            queued++;
            E.__EXT_NATIVE__GMglTF_queue_buffer(r[0], size);
            return 1;
        },
        // f(args, length[, result, length]): a packed call
        packed: function (f, ab, n, rab, rn) {
            if (argsSize < n || args === 0) { if (args) E.free(args); argsSize = Math.max(n * 2, 4096); args = E.malloc(argsSize); }
            mem().set(new Uint8Array(ab, 0, n), args);
            try {
                var v = rab ? f(args, n, this.ret(rn), rn) : f(args, n);
                if (rab) this.result(rab, rn, v);
                return v;
            } finally {
                while (queued > 0) pool[--queued][2] = null;
            }
        },
        // room for an n-byte answer
        ret: function (n) {
            if (retSize < n || ret === 0) { if (ret) E.free(ret); retSize = Math.max(n, 8192); ret = E.malloc(retSize); }
            return ret;
        },
        // v 0: nothing was written
        result: function (ab, n, v) { if (v !== 0) { n = Math.min(n, ab.byteLength); new Uint8Array(ab, 0, n).set(mem().subarray(ret, ret + n)); } },
        string: string,
        text: function (s) {
            var b = enc.encode(s === undefined || s === null ? '' : String(s));
            if (textSize <= b.length || text === 0) { if (text) E.free(text); textSize = b.length * 2 + 64; text = E.malloc(textSize); }
            var m = mem(); m.set(b, text); m[text + b.length] = 0;
            return text;
        }
    };
    return api;
})();

