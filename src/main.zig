//! attoc-zig: fail-closed scaffold. Optional host session emitter.
//! Targets Zig 0.17 (`std.process.Init` main signature and `std.Io`).
const std = @import("std");

const version_line = "attoc-zig 0.0.0-scaffold\n";
const unsupported_line = "ATTO-E-CAPABILITY-UNSUPPORTED: attoc-zig does not support this request\n";

pub fn main(init: std.process.Init) !u8 {
    var args = try init.minimal.args.iterateAllocator(init.gpa);
    defer args.deinit();
    _ = args.skip();
    if (args.next()) |first| {
        const features = @import("features");
        if (@hasDecl(features, "buffer") and features.buffer and std.mem.eql(u8, first, "--native-dep-v1")) {
            return emitBuffer(init, &args);
        }
        if (features.session and std.mem.eql(u8, first, "--native-session-v1")) {
            return emitSession(init, &args);
        }
        if (std.mem.eql(u8, first, "--version") and args.next() == null) {
            try std.Io.File.stdout().writeStreamingAll(init.io, version_line);
            return 0;
        }
    }
    try std.Io.File.stderr().writeStreamingAll(init.io, unsupported_line);
    return 2;
}

extern fn atto_check_session_v1(argc: c_int, argv: [*]const [*:0]const u8, plan: [*]u8, capacity: usize) c_int;

fn emitSession(init: std.process.Init, args: anytype) !u8 {
    var argv: [7][*:0]const u8 = undefined;
    argv[0] = "attoc-zig";
    argv[1] = "--native-session-v1";
    for (argv[2..]) |*arg| arg.* = (args.next() orelse return 1).ptr;
    if (args.next() != null) return 1;
    var plan: [196]u8 = undefined;
    if (atto_check_session_v1(7, &argv, &plan, plan.len) != 0) {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ATTO-E-BACKEND-SESSION: rejected native session\n");
        return 1;
    }
    // Only checked hex and operation triples enter the generated literals.
    var output: [1024]u8 = undefined;
    const source = try std.fmt.bufPrint(&output,
        \\extern fn atto_native_launch_session(c_int, [*][*:0]u8, [*:0]const u8, [*:0]const u8, [*:0]const u8, [*:0]const u8) c_int;
        \\export fn main(argc: c_int, argv: [*][*:0]u8) c_int {{
        \\    return atto_native_launch_session(argc, argv, "archive_store", "session_blocking", "{s}", "{s}");
        \\}}
        \\
    , .{ std.mem.span(argv[5]), std.mem.sliceTo(&plan, 0) });
    try std.Io.File.stdout().writeStreamingAll(init.io, source);
    return 0;
}

extern fn atto_check_buffer_v1(argc: c_int, argv: [*]const [*:0]const u8) c_int;

fn emitBuffer(init: std.process.Init, args: anytype) !u8 {
    var argv: [8][*:0]const u8 = undefined;
    argv[0] = "attoc-zig";
    argv[1] = "--native-dep-v1";
    for (argv[2..]) |*arg| arg.* = (args.next() orelse return 1).ptr;
    if (args.next() != null or atto_check_buffer_v1(8, &argv) != 0) {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ATTO-E-BACKEND-BUFFER: rejected native call\n");
        return 1;
    }
    // Only the checked identifiers and digest enter generated code.
    var output: [1024]u8 = undefined;
    const source = try std.fmt.bufPrint(&output,
        \\extern fn atto_native_launch_buffer(c_int, [*][*:0]u8, [*:0]const u8, [*:0]const u8, [*:0]const u8) c_int;
        \\export fn main(argc: c_int, argv: [*][*:0]u8) c_int {{
        \\    return atto_native_launch_buffer(argc, argv, "{s}", "{s}", "{s}");
        \\}}
        \\
    , .{ std.mem.span(argv[3]), std.mem.span(argv[4]), std.mem.span(argv[5]) });
    try std.Io.File.stdout().writeStreamingAll(init.io, source);
    return 0;
}
