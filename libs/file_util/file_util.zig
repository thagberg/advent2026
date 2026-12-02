const std = @import("std");

pub fn getRawFromFile(relative_path: []const u8, io: std.Io, gpa: std.mem.Allocator) []u8 {
    const input = std.Io.Dir.cwd().readFileAlloc(
        io,
        relative_path,
        gpa,
        .unlimited) catch unreachable;

    return input;
}

pub fn getLinesFromFile(relative_path: []const u8, io: std.Io, gpa: std.mem.Allocator) struct { lines: std.mem.SplitIterator(u8, std.mem.DelimiterType.scalar), raw: []u8} {

    const input = std.Io.Dir.cwd().readFileAlloc(
        io,
        relative_path,
        gpa,
        .unlimited) catch unreachable;

    const input_lines = std.mem.splitScalar(u8, input, '\n');
    return .{
        .lines = input_lines,
        .raw = input
    };
}
