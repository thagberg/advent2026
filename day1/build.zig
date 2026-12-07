const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const file_util = b.addModule("file-util", .{
        .root_source_file = b.path("../libs/file_util/file_util.zig")
    });

    const exe = b.addExecutable(.{
        .name = "DayOne",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize
        })
    });

    exe.root_module.addImport("args", b.dependency("args", .{ .target = target, .optimize = optimize }).module("args"));
    exe.root_module.addImport("file-util", file_util);

    const run_exe = b.addRunArtifact(exe);
    if (b.args) |args| {
        run_exe.addArgs(args);
    }
    const run_step = b.step("run", "Run DayOne");
    run_step.dependOn(&run_exe.step);

    b.installArtifact(exe);

    // Tests. `-Dtest-filter=<substring>` limits which tests are compiled in.
    const test_filters = b.option([]const []const u8, "test-filter", "Only run tests whose name contains this") orelse &.{};
    const exe_tests = b.addTest(.{
        .name = "DayOne-tests",
        .root_module = exe.root_module,
        .filters = test_filters,
    });

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&b.addRunArtifact(exe_tests).step);

    // Installs the test binary to zig-out/bin so a debugger can launch it.
    const install_tests_step = b.step("install-tests", "Build tests into zig-out/bin for debugging");
    install_tests_step.dependOn(&b.addInstallArtifact(exe_tests, .{}).step);
}
