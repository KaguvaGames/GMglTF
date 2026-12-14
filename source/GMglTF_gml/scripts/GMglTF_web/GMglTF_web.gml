// GMglTF on HTML5 (extensions/GMglTF/GMglTF.js): two fixes for extgen's generated code in the web
// runner. This script is part of the extension (copy it with GMglTF_API). Its code runs once at game start.
// The same fixes as GMRtMidi / GMSensors / GMMaps (extgen has no web target; they belong in extgen's templates).
//
// 1) GMglTF_API hands the extension function __GMglTF_invocation_handler to ExtensionCore's callback dispatcher
//    as a value. The HTML5 compiler turns an extension function used as a value into a variable lookup on `self`, so
//    the dispatcher got undefined and its first tick stopped the game ("unable to call function undefined").
//    The dispatcher is a static made on first use: making it here, inside a struct whose field of that name holds a
//    real function, gives it a callable handler.
// 2) buffer_read(buffer_string) on HTML5 stops at the buffer's used size, and bytes written by the extension's
//    JavaScript don't move it: strings in callbacks came back "". Filling the shared return and callback
//    buffers once makes their used size their full size.
// (A third fix, unique callback handles in a browser, is in ExtensionCore_api: tools/patch_extcore_web.pl.)
if (os_browser != browser_not_a_browser && extension_exists("GMglTF"))
{
    with ({ __GMglTF_invocation_handler: function(_address, _size) { return __GMglTF_invocation_handler(_address, _size); } })
    {
        __GMglTF_get_dispatcher();
    }
    var _ret = __ext_core_get_ret_buffer();
    buffer_fill(_ret, 0, buffer_u8, 0, buffer_get_size(_ret));
    var _async = __ext_core_get_async_buffer();
    buffer_fill(_async, 0, buffer_u8, 0, buffer_get_size(_async));
}
