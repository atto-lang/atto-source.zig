//! attoc-zig: fail-closed scaffold. Prints its version; refuses every compilation request.
const std = @import("std");

pub fn main() !void {
    var args = std.process.args();
    _ = args.skip();
    const first = args.next();
    if (first) |a| {
        if (std.mem.eql(u8, a, "--version") and args.next() == null) {
            std.debug.print("attoc-zig 0.0.0-scaffold\n", .{});
            return;
        }
    }
    std.debug.print("ATTO-E-CAPABILITY-UNSUPPORTED: attoc-zig is a scaffold; no Atto frontend or backend is implemented yet\n", .{});
    std.process.exit(2);
}
