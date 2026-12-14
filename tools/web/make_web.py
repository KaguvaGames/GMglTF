"""Makes extensions/GMglTF/GMglTF.js: the WebAssembly module (deflated, base64), tools/web/bridge.js and one function per export.

    python tools/web/make_web.py <GMglTF.wasm>   writes GMglTF.js (tools/web/build_wasm.sh calls it)
GMglTF.js's entry in GMglTF.yy comes from tools/gen_project.py.
"""
import base64, gzip, pathlib, re, sys, zlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
EXT = ROOT / 'source/GMglTF_gml/extensions/GMglTF'


def exports():
    text = (EXT / 'source/code_gen/native/GMglTFInternal_exports.h').read_text(encoding='utf-8')
    for ret, name, params in re.findall(r'^GMEXPORT (double|char\*) (__EXT_NATIVE__\w+)\((.*?)\);', text, re.M):
        params = [p.strip().rsplit(' ', 1) for p in params.split(',') if p.strip()]
        yield ret, name, [(t, n) for t, n in params]


def function(ret, name, params):
    if name.endswith('_queue_buffer'):
        return f'function {name}(b, n) {{ return GMglTF_wasm.queue(b, n); }}'
    names = [n for _, n in params]
    none = "''" if ret == 'char*' else '0'
    if names[:1] == ['__arg_buffer']:
        sig = 'b, n, r, m' if '__ret_buffer' in names else 'b, n'
        assert ret == 'double'
        return f'function {name}({sig}) {{ var e = GMglTF_wasm.exports(); return e === null ? 0 : GMglTF_wasm.packed(e.{name}, {sig}); }}'
    has_ret = '__ret_buffer' in names
    js, call = [], []
    for i, (t, n) in enumerate(params):
        v = chr(97 + i)
        js.append(v)
        call.append(f'GMglTF_wasm.ret({chr(98 + i)})' if n == '__ret_buffer' else f'GMglTF_wasm.text({v})' if t == 'char*' else v if n.startswith('__ret') else f'GMglTF_wasm.num({v})')
    expr = f'GMglTF_wasm.exports().{name}({", ".join(call)})'
    if ret == 'char*':
        expr = f'GMglTF_wasm.string({expr})'
    if has_ret:
        body = f'var v = {expr}; GMglTF_wasm.result({js[-2]}, {js[-1]}, v); return v;'
    else:
        body = f'return {expr};'
    return f'function {name}({", ".join(js)}) {{ if (!GMglTF_wasm.ready()) return {none}; {body} }}'


def make(wasm):
    data = pathlib.Path(wasm).read_bytes()
    out = (ROOT / 'tools/web/bridge.js').read_text(encoding='utf-8')
    out += '\n'.join(function(*e) for e in exports())
    packer = zlib.compressobj(9, zlib.DEFLATED, -15)
    packed = packer.compress(data) + packer.flush()
    out += "\n\nGMglTF_wasm.load('" + base64.b64encode(packed).decode() + f"', {len(data)});\n"
    (EXT / 'GMglTF.js').write_text(out, encoding='utf-8', newline='\n')
    print(f'GMglTF.js: {len(out) / 1024:.0f} KB, {len(gzip.compress(out.encode(), 9)) / 1024:.0f} KB gzipped '
          f'(wasm alone {len(data) / 1024:.0f} KB, {len(gzip.compress(data, 9)) / 1024:.0f} KB gzipped)')


if __name__ == '__main__':
    make(sys.argv[1])
