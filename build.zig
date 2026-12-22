const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Library module declaration (Pure Zig, no C library is linked)
    const lib_mod = b.addModule("pbi", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    // Library installation
    const lib = b.addLibrary(.{
        .linkage = .static,
        .name = "pbi",
        .root_module = lib_mod,
    });
    b.installArtifact(lib);

    // Library unit tests
    const lib_unit_tests = b.addTest(.{
        .root_module = lib_mod,
    });
    const run_lib_unit_tests = b.addRunArtifact(lib_unit_tests);

    // Test step
    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&run_lib_unit_tests.step);

    // Playback tests. They need an audio output device, so they are separate from `test`.
    const play_exe = b.addExecutable(.{
        .name = "test_play",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tests/play.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "pbi", .module = lib_mod },
            },
        }),
    });
    // `zig build test` compiles the playback test program without running it.
    test_step.dependOn(&play_exe.step);

    const run_play = b.addRunArtifact(play_exe);
    run_play.has_side_effects = true;
    const test_play_step = b.step("test-play", "Run playback tests (needs an audio output device)");
    test_play_step.dependOn(&run_play.step);

    // Docs
    const docs_step = b.step("docs", "Emit docs");
    const docs_install = b.addInstallDirectory(.{
        .source_dir = lib.getEmittedDocs(),
        .install_dir = .prefix,
        .install_subdir = "share/pbi/docs",
    });
    docs_step.dependOn(&docs_install.step);
}
