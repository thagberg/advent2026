const std = @import("std");
const argParser = @import("args");
const file_util = @import("file-util");
const mvzr = @import("mvzr");

const Options = struct {
    input: ?[] const u8 = null,
    verbose: bool = false,
    part: u8 = 1
};

fn check_match(l: []const u8, r: []const u8) bool {
    if (l.len != r.len) {
        return false;
    }

    // Find wildcards. If this is the first time encountering this wildcard index and 
    // it's the same index as a valid color on the right, set this wildcare to the value on the right
    // If left and right are both wildcards, continue on for now
    //
    // Maybe should move this back to find_repeater during substring creation and then
    // just go back to using std.mem.eql

    for (0..l.len) |i| {
        if (r[i] == '?') {
            continue;
        }
        if (l[i] != r[i]) {
            return false;
        }
    }

    return true;
}

fn get_colors(input: []const u8, allocator: std.mem.Allocator) std.ArrayList(u8) {
    var colors: std.ArrayList(u8) = .empty;
    var found: std.AutoHashMap(u8, u8) = .init(allocator);
    defer found.deinit();

    for (0..input.len) |i| {
        const char = input[i];
        if (char != '?' and char > 96 and !found.contains(char)) {
            found.put(char, char) catch unreachable;
            colors.append(allocator, char) catch unreachable;
        }
    }

    return colors;
}

fn get_distances(input: []const u8, colors: []const u8, color: u8, allocator: std.mem.Allocator) std.ArrayList(usize) {
    var distances: std.ArrayList(usize) = .empty;

    // find distances from each instance of the color
    var start_at: usize = 0;
    while (std.mem.findScalar(u8, input[start_at..input.len], color)) |start| {
        for (colors) |c| {
            if (c == '?') {
                continue;
            }

            // i is where to start searching for each other color
            var i: usize = start_at+start+1;
            while (i < input.len) {
                const found = std.mem.findScalar(u8, input[i..input.len], c);
                if (found) |found_at| {
                    const resolved_index = found_at + i;
                    const start_index = start_at+start;
                    const distance = resolved_index - start_index;
                    if (c != color) {
                        distances.append(allocator, distance) catch unreachable;
                    }
                    i = resolved_index+1;
                } else {
                    break;
                }
            }
        }
        start_at += start+1;
    }

    return distances;
}

fn validate(n: usize, input: []const u8) bool {
    var valid = true;

    for (0..n) |i| {
        var this_color: u8 = 0;
        if (i > input.len/n) {
            break;
        }
        for (0..input.len/n+1) |j| {
            if ((j*n + i) >= input.len) {
                break;
            }
            const char_at = input[j*n + i];
            if (char_at == '?') {
                continue;
            }
            if (this_color == 0) {
                this_color = char_at;
            } else {
                if (char_at != this_color) {
                    valid = false;
                    break;
                }
            }
        }
        if (!valid) {
            break;
        }
    }

    return valid;
}

fn get_min_3(input: []const u8, allocator: std.mem.Allocator) usize {
    var min_instructions: usize = 0;

    std.debug.print("Input: {s}\n", .{input});

    var colors = get_colors(input, allocator);
    defer colors.deinit(allocator);

    std.debug.print("\tN colors: {d}\n", .{colors.items.len});
    if (colors.items.len <= 1) {
        return 1;
    }

    var distances: std.AutoHashMap(u8, std.ArrayList(usize)) = .init(allocator);
    defer distances.deinit();
    
    for (input) |color| {
        if (color != '?' and !distances.contains(color)) {
            const color_distances = get_distances(input, colors.items, color, allocator);
            distances.put(color, color_distances) catch unreachable;
        }
    }

    for(colors.items.len..input.len) |n| {
        var distance_iter = distances.valueIterator(); 
        var found = false;

        while (distance_iter.next()) |color_distances| {
            for (color_distances.items) |distance| {
                if (n == distance) {
                    found = true;
                    break;
                } 
            }
            if (found) {
                break;
            }
        }
        if (!found) {
            // validate
            if (validate(n, input)) {
                min_instructions = n;
                break;
            }
        }
    }

    if (min_instructions == 0) {
        min_instructions = input.len;
    }

    var cleanup_iter = distances.valueIterator();
    while (cleanup_iter.next()) |cleanup| {
        cleanup.deinit(allocator);
    }

    return min_instructions;
}

pub fn main(init: std.process.Init) u8 {
    const io = init.io;
    const allocator = init.gpa;

    const options = argParser.parseForCurrentProcess(Options, init, .print) catch return 1;
    defer options.deinit();

    const inputPath = options.options.input.?;
    var input = file_util.getLinesFromFile(
        inputPath,
        io,
        allocator
    );
    defer allocator.free(input.raw);

    var total_instructions: usize = 0;
    var num_barcodes: usize = 0;
    var one_line: std.ArrayList(u8) = .empty;
    defer one_line.deinit(allocator);
    if (options.options.part == 1) {
        while (input.lines.next()) |line| {
            if (line.len > 1) {
                num_barcodes += 1;
                // const num_instructions = get_min_instructions(line, allocator);
                const clean_line = std.mem.trimEnd(u8, std.mem.trimEnd(u8, line, "\n"), "\r");
                const num_instructions = get_min_3(clean_line, allocator);
                std.debug.print("\tNum instructions: {d}\n", .{num_instructions});
                total_instructions += num_instructions;
            }
        }
    } else {
        while (input.lines.next()) |line| {
            if (line.len > 1) {
                const clean_line = std.mem.trimEnd(u8, std.mem.trimEnd(u8, line, "\n"), "\r");
                one_line.appendSlice(allocator, clean_line[0..clean_line.len]) catch unreachable;
            }
        }
        num_barcodes = 1;
        total_instructions = get_min_3(one_line.items, allocator);
    }

    std.debug.print("Barcodes created: {d}\n", .{num_barcodes});
    std.debug.print("Solution: {d}\n", .{total_instructions});

    return 0;
}

test "part1_1" {
    const input = "rgbrgbrgbr";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 3);
}

test "part1_2" {
    const input = "o??v???y";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 5);
}

test "part1_3" {
    const input = "r?vy?gb?";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 7);
}

test "part1_4" {
    const input = "???y?b?";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 3);
}

test "part1_5" {
    const input = "??vy??r";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 5);
}

test "part1_6" {
    const input = "o?y??r?";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 4);
}

test "part1_7" {
    const input = "y??y???";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 1);
}

test "part1_8" {
    const input = "y???g??";
    
    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 3);
}

test "part1_9" {
    const input = "o?rr";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 4);
}

test "part1_10" {
    const input = "roy??";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 3);
}

test "part1_11" {
    const input = "?o?v???b";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 5);
}

test "part1_12" {
    const input = "?vv??b??";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 5);
}

test "part1_13" {
    const input = "??b?vy?";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 4);
}

test "part1_14" {
    const input = "o??ry??";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 5);
}

test "part1_15" {
    const input = "v?v????y";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 2);
}

test "part1_16" {
    const input = "vvr???";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 3);
}

test "part1_17" {
    const input = "??y?g?o?";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 3);
}

test "part1_18" {
    const input = "?o?y";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 3);
}

test "part1_19" {
    const input = "???ybr??";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 3);
}

test "part1_20" {
    const input = "??ro??v?";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 5);
}

test "part1_21" {
    const input = "vr?v?o\n";

    const allocator = std.testing.allocator;
    const clean_input = std.mem.trimEnd(u8, std.mem.trimEnd(u8, input, "\n"), "\r");
    const instruction_length = get_min_3(clean_input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 3);
}

test "part1_22" {
    const input = "?byoyyb?";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 5);
}

test "part1_23" {
    const input = "?y????yv";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 4);
}

test "part1_24" {
    const input = "?govr?r";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 6);
}

test "part2_1" {
    const input = "rro???g?g?????r???????g???yy?v?o???vb?g???y??v?or????r?o????????r??v?r";

    const allocator = std.testing.allocator;
    const instruction_length = get_min_3(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 16);
}
