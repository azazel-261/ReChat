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
}
