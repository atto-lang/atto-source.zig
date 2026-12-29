//! attoc-zig: fail-closed scaffold. Prints its version; refuses every compilation request.
//! Targets Zig 0.17 (`std.process.Init` main signature and `std.Io`).
const std = @import("std");

const version_line = "attoc-zig 0.0.0-scaffold\n";
const unsupported_line = "ATTO-E-CAPABILITY-UNSUPPORTED: attoc-zig is a scaffold; no Atto frontend or backend is implemented yet\n";

pub fn main(init: std.process.Init) !u8 {
    var args = try init.minimal.args.iterateAllocator(init.gpa);
    defer args.deinit();
    _ = args.skip();
    if (args.next()) |first| {
        if (std.mem.eql(u8, first, "--version") and args.next() == null) {
            try std.Io.File.stdout().writeStreamingAll(init.io, version_line);
            return 0;
        }
    }
    try std.Io.File.stderr().writeStreamingAll(init.io, unsupported_line);
    return 2;
}
