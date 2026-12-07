const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const file_util = b.addModule("file-util", .{
        .root_source_file = b.path("../libs/file_util/file_util.zig")
    });

    const exe = b.addExecutable(.{
        .name = "DayFour",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize
        })
    });

    exe.root_module.addImport("args", b.dependency("args", .{ .target = target, .optimize = optimize }).module("args"));
    exe.root_module.addImport("file-util", file_util);
    exe.root_module.addImport("mvzr", b.dependency("mvzr", .{ .target = target, .optimize = optimize }).module("mvzr"));

    const run_exe = b.addRunArtifact(exe);
    // if (b.args) |args| {
    //     run_exe.addArgs(args);
    // }
    run_exe.addPassthruArgs();
    const run_step = b.step("run", "Run DayFour");
    run_step.dependOn(&run_exe.step);

    b.installArtifact(exe);
}
