#!/usr/bin/perl
# Re-apply after every extgen run (extgen rewrites ExtensionCore_api.gml).
# HTML5 bugs in extgen's ExtensionCore callback map:
#  1. ptr(<method>) is an 8-byte buffer on the web and int64() of it is 0, so every callback got handle 0.
#  2. The web ds_map does not tell int64 (Long) keys apart, so the first callback registered got every packet.
# This keeps int64(ptr()) on native targets; in a browser it uses a counter and plain number keys.
# Works on any extgen extension. Usage: perl tools/patch_extcore_web.pl <Project>_gml/scripts/ExtensionCore_api/ExtensionCore_api.gml
# Does nothing if already patched; fails (exit 255) if extgen changed the code it patches. From GMSensors; see docs/EXTGEN_BUGS.md.
use strict; use warnings;
my $f = shift or die "usage: $0 ExtensionCore_api.gml\n";
open my $in, '<', $f or die "$f: $!\n"; local $/; my $s = <$in>; close $in;
if ($s =~ /__ext_core_function_handle/) { print "already patched: $f\n"; exit 0; }
my $a = ($s =~ s/var _handle = int64\(ptr\(_callable\)\);/var _handle = __ext_core_function_handle(_callable);/);
my $b = ($s =~ s/var _handle = buffer_read\(_buf, buffer_u64\);/var _handle = buffer_read(_buf, buffer_u64);\n\t    if (os_browser != browser_not_a_browser) _handle = real(_handle); \/\/ GMSensors patch: number keys on the web/);
die "pattern not found in $f (extgen changed? register=$a dispatch=$b)\n" unless $a == 1 && $b == 1;
$s .= <<'GML';

/// @desc web patch (tools/patch_extcore_web.pl, from GMSensors): a unique handle per registration.
/// On HTML5 int64(ptr(<method>)) is 0 for every method and ds_map does not tell int64 keys apart,
/// so the browser gets a counter as a plain number (the dispatcher turns the u64 it reads back into a number).
/// @ignore
function __ext_core_function_handle(_callable) {
	if (os_browser == browser_not_a_browser) return int64(ptr(_callable));
	static __next = 1;
	return __next++;
}
GML
open my $out, '>', $f or die "$f: $!\n"; binmode $out; print $out $s; close $out;
print "patched: $f\n";
