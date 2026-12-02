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

const ColorCount = struct {
    r: u32 = 0,
    o: u32 = 0,
    y: u32 = 0,
    g: u32 = 0,
    b: u32 = 0,
    v: u32 = 0
};

fn getCount(c: u8, counts: *const ColorCount) u32 {
    switch(c) {
        'r' => return counts.r,
        'o' => return counts.o,
        'y' => return counts.y,
        'g' => return counts.g,
        'b' => return counts.b,
        'v' => return counts.v,
        else => { return 0; }
    }
}

fn setCount(c: u8, counts: *ColorCount, n: u32) void {
    switch (c) {
        'r' => counts.r = n,
        'o' => counts.o = n,
        'y' => counts.y = n,
        'g' => counts.g = n,
        'b' => counts.b = n,
        'v' => counts.v = n,
        else => {}
    }
}

fn getColorCounts(input: []const u8) ColorCount {

    var r: u32 = 0;
    var o: u32 = 0;
    var y: u32 = 0;
    var g: u32 = 0;
    var b: u32 = 0;
    var v: u32 = 0;

    for (input) |c| {
        switch (c) {
            'r' => r += 1,
            'o' => o += 1,
            'y' => y += 1,
            'g' => g += 1,
            'b' => b += 1,
            'v' => v += 1,
            else => {} 
        } 
    }

    return .{
        .r = r,
        .o = o,
        .y = y,
        .g = g,
        .b = b,
        .v = v
    };
}

fn getMoveScore(c: u8, m: u8, travel_map: []const u8) u8 {
    const c_index = travel_map[c];
    const m_index = travel_map[m];

    var score: u8 = 0;
    if (m_index > c_index) {
        score = m_index - c_index;
    } else {
        score = @as(u8, @intCast(travel_order.len)) - c_index + m_index;
    }

    return score;
}

fn calculateDistance(input: []const u8, travel_map: []const u8) u32 {
    var distance: u16 = 0;
    var pos: u16 = 0;
    var current = travel_order[0];
    var next: u8 = input[pos];
    var loop_index: u8 = travel_map[0];

    std.debug.print("Input length: {d}\n", .{input.len});

    const trailing_newline = input[input.len-1] == '\n';
    const input_len = if (trailing_newline) input.len-1 else input.len;

    while (pos < input_len) {
        next = input[pos];
        const next_index = travel_map[next];
        const score = getMoveScore(current, next, travel_map);
        distance += score;
        loop_index = next_index;
        current = input[pos];
        pos += 1;
    }

    return distance;
}

fn calculateDistancePart2(input: []const u8, travel_map: []const u8) u32 {
    var pos: usize = 0;

    var counts = getColorCounts(input);
    const start = travel_order[0];

    var distance: u16 = 0;

    var scores: [travel_order.len]u8 = @splat(0);
    var max_score: u8 = 0;
    var high_color: u8 = 0;
    var max_count: u32 = 0;
    var current = start;
    std.debug.print("Solving: \n\t", .{});
    while (pos < input.len) {
        for (travel_order, 0..) |c, i| {
            var score = getMoveScore(current, c, travel_map);
            const count = getCount(c, &counts);
            score *= if (count > 0) 1 else 0;
            scores[i] = score;
            if (score > max_score) {
                max_score = score;
                max_count = count;
                high_color = c;
            }
        }

        // probably hit a newline
        if (max_score == 0) {
            break;
        }
        
        // based on current move scores, use counts to
        // find the next color to move to, then add count*6
        // and decrease the count of that color to 0
        // distance += 6 * max_count; 
        distance += max_score;
        setCount(high_color, &counts, max_count-1);
        current = high_color;
        std.debug.print("{c}", .{current});

        max_score = 0;
        high_color = 0;
        max_count = 0;

        pos += 1;
    }

    std.debug.print("\nDistance: {d}\n", .{distance});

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

    var distance: u32 = 0;
    if (options.options.part == 1) {
        distance = calculateDistance(input, &travel_map);
    } else {
        distance = calculateDistancePart2(input, &travel_map);
    }

    std.debug.print("Input:\n{s}\n", .{input});

    std.debug.print("Solution: {d}\n", .{distance});

    return 0;
}

test "part1_distance11" {
    const input = "roygbv\n";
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

test "part2_rearranged" {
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

test "part2_colorcounts" {
    const input = "rybryb";

    const counts = getColorCounts(input);

    try std.testing.expect(counts.r == 2);
    try std.testing.expect(counts.o == 0);
    try std.testing.expect(counts.y == 2);
    try std.testing.expect(counts.g == 0);
    try std.testing.expect(counts.b == 2);
    try std.testing.expect(counts.v == 0);
}

test "part2_movescores" {
    var travel_map: [128]u8 = undefined;
    @memset(travel_map[0..97], 0);
    @memcpy(travel_map[97..123], &alpha_index);

    try std.testing.expect(getMoveScore('r', 'r', &travel_map) == 6);
    try std.testing.expect(getMoveScore('r', 'o', &travel_map) == 1);
    try std.testing.expect(getMoveScore('r', 'v', &travel_map) == 5);
    try std.testing.expect(getMoveScore('b', 'o', &travel_map) == 3);
}

test "part2_distance32" {
    const input = "rybryb";
    // const rearranged_input = "rrbbyy";

    var travel_map: [128]u8 = undefined;
    @memset(travel_map[0..97], 0);
    @memcpy(travel_map[97..123], &alpha_index);

    const distance = calculateDistancePart2(input, &travel_map);
    try std.testing.expect(distance == 32);
}

test "part2_distance33" {
    const input = "vrvbvg";
    // const rearranged_input = "rvvvbg";

    var travel_map: [128]u8 = undefined;
    @memset(travel_map[0..97], 0);
    @memcpy(travel_map[97..123], &alpha_index);

    const distance = calculateDistancePart2(input, &travel_map);
    try std.testing.expect(distance == 33);
}

test "part2_distance103" {
    const input = "roygbvroygbvroygbv";

    var travel_map: [128]u8 = undefined;
    @memset(travel_map[0..97], 0);
    @memcpy(travel_map[97..123], &alpha_index);

    const distance = calculateDistancePart2(input, &travel_map);
    try std.testing.expect(distance == 103);
}
