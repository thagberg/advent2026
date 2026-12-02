const std = @import("std");
const argParser = @import("args");
const file_util = @import("file-util");

const travel_order = "roygbv";
const alpha_index = [26]u8{
    0,  //a
    4,  //b
    0,  //c
    0,  //d
    0,  //e
    0,  //f
    3,  //g
    0,  //h
    0,  //i
    0,  //j
    0,  //k
    0,  //l
    0,  //m
    0,  //n
    1,  //o
    0,  //p
    0,  //q
    0,  //r
    0,  //s
    0,  //t
    0,  //u
    5,  //v
    0,  //w
    0,  //x
    2,  //y
    0,  //z
};

const Options = struct {
    input: ?[] const u8 = null,
    verbose: bool = false,
    part: u8 = 1
};

fn calculateDistance(input: []const u8, travel_map: []const u8) u16 {
    var distance: u16 = 0;
    var pos: u16 = 0;
    var current = input[pos];
    var next: u8 = input[pos];
    var loop_index: u8 = travel_map[0];

    std.debug.print("Input length: {d}\n", .{input.len});

    const trailing_newline = input[input.len-1] == '\n';
    const input_len = if (trailing_newline) input.len-1 else input.len;

    while (pos < input_len) {
        next = input[pos];
        const next_index = travel_map[next];
        if (next_index > loop_index) {
            distance += next_index - loop_index;
            loop_index = next_index;
        } else {
            distance += @as(u8, @intCast(travel_order.len)) - loop_index + next_index;
            loop_index = next_index;
        }
        current = input[pos];
        pos += 1;
    }

    return distance;
}

pub fn main(init: std.process.Init) !u8 {
    const io = init.io;
    const allocator = init.gpa;
    // defer _ = allocator.deinit();

    const options = argParser.parseForCurrentProcess(Options, init, .print) catch return 1;
    defer options.deinit();

    var travel_map: [128]u8 = undefined;
    @memset(travel_map[0..97], 0);
    @memcpy(travel_map[97..123], &alpha_index);

    const inputPath = options.options.input.?;
    const input = file_util.getRawFromFile(
        inputPath,
        io,
        allocator
    );
    defer allocator.free(input);

    const distance = calculateDistance(input, &travel_map);

    std.debug.print("Input:\n{s}\n", .{input});

    std.debug.print("Solution: {d}\n", .{distance});

    return 0;
}

test "part1_distance11" {
    const input = "roygbv";
    var travel_map: [128]u8 = undefined;
    @memset(travel_map[0..97], 0);
    @memcpy(travel_map[97..123], &alpha_index);

    const distance = calculateDistance(input, &travel_map);

    std.debug.print("Distance: {d}\n", .{distance});

    try std.testing.expect(distance == 11);
}

test "part1_distance30" {
    const input = "vbgyor";

    var travel_map: [128]u8 = undefined;
    @memset(travel_map[0..97], 0);
    @memcpy(travel_map[97..123], &alpha_index);

    const distance = calculateDistance(input, &travel_map);

    std.debug.print("Distance: {d}\n", .{distance});

    try std.testing.expect(distance == 30);
}

test "part1_distance35" {
    const input = "vvvvvv";

    var travel_map: [128]u8 = undefined;
    @memset(travel_map[0..97], 0);
    @memcpy(travel_map[97..123], &alpha_index);

    const distance = calculateDistance(input, &travel_map);

    std.debug.print("Distance: {d}\n", .{distance});

    try std.testing.expect(distance == 35);
}

test "part1_distance16" {
    const input = "obbvb";

    var travel_map: [128]u8 = undefined;
    @memset(travel_map[0..97], 0);
    @memcpy(travel_map[97..123], &alpha_index);

    const distance = calculateDistance(input, &travel_map);

    std.debug.print("Distance: {d}\n", .{distance});

    try std.testing.expect(distance == 16);
}

test "part2_distance32" {
    const input = "rybryb";
    const rearranged_input = "rrbbyy";

    var travel_map: [128]u8 = undefined;
    @memset(travel_map[0..97], 0);
    @memcpy(travel_map[97..123], &alpha_index);

    const distance = calculateDistance(input, &travel_map);
    const rearranged_distance = calculateDistance(rearranged_input, &travel_map);

    std.debug.print("Distance: {d}\n", .{distance});
    std.debug.print("Rearranged Distance: {d}\n", .{rearranged_distance});

    try std.testing.expect(distance == 16);
    try std.testing.expect(rearranged_distance == 32);
}
