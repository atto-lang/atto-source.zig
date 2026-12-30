const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const exe = b.addExecutable(.{
        .name = "attoc-zig",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    const checker = b.option([]const u8, "session-object", "Absolute path to host checker object");
    const options = b.addOptions();
    options.addOption(bool, "session", checker != null);
    exe.root_module.addOptions("features", options);
    if (checker) |path| {
        if (target.result.os.tag != .linux or target.result.cpu.arch != .x86_64)
            @panic("session-object requires a hosted Linux x86-64 build");
        const runtime = b.option([]const u8, "session-runtime", "Path to host libstdc++.so") orelse @panic("missing session-runtime");
        const unwind = b.option([]const u8, "session-unwind", "Path to host libgcc_s.so.1") orelse @panic("missing session-unwind");
        exe.root_module.link_libc = true;
        exe.root_module.addObjectFile(.{ .cwd_relative = path });
        exe.root_module.addObjectFile(.{ .cwd_relative = runtime });
        exe.root_module.addObjectFile(.{ .cwd_relative = unwind });
    }
    b.installArtifact(exe);
}
