const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const dvui_dep = b.dependency("dvui", .{ .target = target, .optimize = optimize, .backend = .raylib });
    
    const mod = b.addModule("RCBase", .{
        .root_source_file = b.path("base/root.zig"),
        .target = target,
    });
    
    const client_exe = b.addExecutable(.{
        .name = "RCClient",
        .root_module = b.createModule(.{
            .root_source_file = b.path("client/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "RCBase", .module = mod },
            },
        }),
    });

    client_exe.root_module.addImport("dvui", dvui_dep.module("dvui_raylib"));

    const server_exe = b.addExecutable(.{
       .name = "RCServer",
       .root_module = b.createModule(.{
           .root_source_file = b.path("server/main.zig"),
           .target = target,
           .optimize = optimize,
           .imports = &.{
               .{ .name = "RCBase", .module = mod },
           },
        }),
    });

    b.installArtifact(client_exe);
    b.installArtifact(server_exe);

//     const run_step = b.step("run", "Run the app");
// 
//     const run_cmd = b.addRunArtifact(client_exe);
//     run_step.dependOn(&run_cmd.step);
// 
//     run_cmd.step.dependOn(b.getInstallStep());
// 
//     run_cmd.addPassthruArgs();
// 
//     const mod_tests = b.addTest(.{
//         .root_module = mod,
//     });
//     const run_mod_tests = b.addRunArtifact(mod_tests);
// 
//     const test_step = b.step("test", "Run tests");
//     test_step.dependOn(&run_mod_tests.step);
}
