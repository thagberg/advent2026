const std = @import("std");
const argParser = @import("args");
const file_util = @import("file-util");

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

fn get_start_string(input: []const u8, allocator: std.mem.Allocator) std.ArrayList(u8) {
    var start: std.ArrayList(u8) = .empty;
    var found: std.AutoHashMap(u8, u8) = .init(allocator);
    defer found.deinit();

    var lead: usize = 0;
    var lead_done = false;
    for(0..input.len) |i| {
        const char = input[i];
        if (char == '?' and !lead_done) {
            lead += 1; 
        } else if (char != '?' and !found.contains(char)) {
            lead_done = true;
            found.put(char, char) catch unreachable;
            start.append(allocator, char) catch unreachable;
        }
    }

    // "??vy??r"
    // v is the first color found, but can't be the first in the substring
    // because there are 2 leading wildcards but 3 colors in the substring
    // vyr --> yrv
    //
    if (lead_done and lead > 0 and lead < start.items.len and input[lead] == start.items[0]) {
        std.debug.print("Rearranging\n", .{});
        std.debug.print("\tLeading wildcards: {d}\n", .{lead});
        std.debug.print("\tLead color: {c}\n", .{input[lead]});
        // const start_index = std.mem.indexOfScalar(u8, start.items, input[lead]).?;

        // const start_color = start.orderedRemove(start_index);
        // start.insert(allocator, 0, start_color) catch unreachable;
        const start_color = start.orderedRemove(0);
        start.append(allocator, start_color) catch unreachable;
        // start.insert(allocator, start_index, start_color) catch unreachable;
    }
    // if (lead_done and input[lead+1] != start.items[0]) {
    //     start.insert(allocator, 0, input[lead+1]);
    // }

    return start;
}

fn get_min_instructions(input: []const u8, allocator: std.mem.Allocator) usize {
    std.debug.print("Input: {s}\n", .{input});
    var min_length: usize = 0;
    var sub = get_start_string(input, allocator);
    defer sub.deinit(allocator);
    if (sub.items.len == 0 or sub.items.len == 1) {
        return 1;
    }

    var buffer: std.ArrayList(u8) = std.ArrayList(u8).initCapacity(allocator, input.len) catch unreachable;
    defer buffer.deinit(allocator);

    // what if I make a substring of 1 of each valid char in the input, in order
    // o??v???y -> ovy
    // ovyovyov
    // ovyv
    // o??v???y
    // ovyvovyv
    // ovyvy
    // o??v???y
    // ovyvyovy
    //
    // ??b????? -> b
    // bbbbbbbb
    //
    // r?vy?gb? -> rvygb
    // rvygbrvy -- find first failed index == 2
    // insert v at 2 -> rvvygb
    // r?vy?gb?
    // rvvygbrv -- first failure == 4
    // insert g at 4 -> rvvyggb
    // r?vy?gb?
    // rvvyggbr -- min 7

    var done = false;
    while (!done) {
        std.debug.print("\tTrying sub: {s}\n", .{sub.items});

        const n = @as(u32, @intFromFloat(@ceil(@as(f32, @floatFromInt(input.len)) / @as(f32, @floatFromInt(sub.items.len)))));
        for (0..n) |_| {
            buffer.appendSlice(allocator, sub.items) catch unreachable;
        }
        std.debug.print("\t\tBuffer: {s}\n", .{buffer.items});

        var match = true;
        // var match_length: usize = 0;
        for (0..input.len) |i| {
            const sub_index = i % sub.items.len;

            // when to insert vs append to the substring?
            // append when i % sub.len == 0 and i > sub.len?

            if (buffer.items[i] != input[i]) {
                if (input[i] != '?') {
                    std.debug.print("\t\tMiss at {d}\n", .{i});
                    std.debug.print("\t\t\t{c} != {c}\n", .{buffer.items[i], input[i]});
                    // buffer.insert(allocator, i, input[i]) catch unreachable;
                    if (i < sub.items.len-1) {
                        std.debug.print("\t\t\tInsert {c} at {d}\n", .{input[i], i});
                        sub.insert(allocator, i, input[i]) catch unreachable;
                        if (sub.items[i] != input[i]) {
                            unreachable;
                        }
                    // } else if (i == sub.items.len-1) {
                    //
                    } else {

                        buffer.insert(allocator, sub_index, input[i]) catch unreachable; 
                        const end_index = @min(sub.items.len+1, input.len);
                        if (check_match(buffer.items[0..end_index], input[0..end_index])) {
                            std.debug.print("\t\t\tTest Insert {c} at {d}\n", .{input[i], sub_index});
                            sub.insert(allocator, sub_index, input[i]) catch unreachable;
                        } else {
                            sub.append(allocator, input[i]) catch unreachable;
                        }

                        // match_length = 2
                        // (match_length / 2) % 2 =
                        // const insert = (i / sub.items.len) % sub.items.len;
                        // if (sub_index == 0) {
                        //     sub.append(allocator, input[i]) catch unreachable;
                        // } else {
                        //     std.debug.print("\t\t\tTest Insert {c} at {d}\n", .{input[i], sub_index});
                        //     sub.insert(allocator, sub_index, input[i]) catch unreachable;
                        // }
                        
                        // std.debug.print("\t\t\tInsert {c} at {d}\n", .{input[i], });
                        // sub.insert(allocator, i, input[i]) catch unreachable;
                    }
                    // match_length = i+1;
                    match = false;
                    break;
                }
            }
        }

        if (match) {
            min_length = sub.items.len;
            done = true;
            break;
        } else {
            // sub.clearRetainingCapacity();
            // sub.appendSlice(allocator, buffer.items[0..match_length]) catch unreachable;
            // match_length = 0;
            buffer.clearRetainingCapacity();
        }

    }

    std.debug.print("\tMatch: {s}\n\tSub: {s}\n", .{buffer.items, sub.items});

    return min_length;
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

    const start: usize = std.mem.findScalar(u8, input, color).?;
    for (colors) |c| {
        if (c == '?') {
            continue;
        }

        var i: usize = start+1;
        while (i < input.len) {
            const found = std.mem.findScalar(u8, input[i..input.len], c);
            if (found) |found_at| {
                const resolved_index = found_at + i;
                // std.debug.print("\t\tC1, C2: {c} - {c}\n", .{color, c});
                // std.debug.print("\t\tStart, found: {d} - {d}\n", .{start, resolved_index});
                // std.debug.print("\t\tDistance {c}->{c}: {d}\n", .{color, c, resolved_index - start});
                if (c != color or (resolved_index - start) != colors.len) {
                    distances.append(allocator, resolved_index - start) catch unreachable;
                }
                i = resolved_index+1;
            } else {
                break;
            }
        }
    }

    return distances;
}

fn get_min_3(input: []const u8, allocator: std.mem.Allocator) usize {
    var min_instructions: usize = 0;

    std.debug.print("Input: {s}\n", .{input});
    // o?y??r?
    // 3 letters -- o, y, r
    // o -> y -- 2
    // y -> r -- 3
    // o -> r -- 5
    // Solution: 4
    //
    // r?vy?gb?
    // r -> v -- 2
    // r -> y -- 3
    // r -> g -- 5
    // r -> b -- 6
    // v -> y -- 1
    // v -> g -- 3
    // v -> b -- 4
    // y -> g -- 2
    // y -> b -- 3
    // g -> b -- 1
    // Solution: 7
    //
    // o??v???y
    // o -> v -- 3
    // o -> y -- 7
    // v -> y -- 4
    //
    // rgbrgbrgb
    // if all colors have an equal distance to themselves, is that a valid min instruction?
    // rgb??????
    // r -> g -- 1
    // r -> b -- 2
    // g -> b -- 1
    // just don't include distance to self?

    var colors = get_colors(input, allocator);
    defer colors.deinit(allocator);

    std.debug.print("\tN colors: {d}\n", .{colors.items.len});
    if (colors.items.len <= 1) {
        return 1;
    }

    std.debug.print("\tColors: {s}\n", .{colors.items});

    var distances: std.AutoHashMap(u8, std.ArrayList(usize)) = .init(allocator);
    defer distances.deinit();
    
    for (input) |color| {
        if (color != '?' and !distances.contains(color)) {
            const color_distances = get_distances(input, colors.items, color, allocator);
            std.debug.print("\tDistances for {c}:\n", .{color});
            for (color_distances.items) |distance| {
                std.debug.print("\t\t{d}\n", .{distance});
            }
            distances.put(color, color_distances) catch unreachable;
        }
    }

    for(colors.items.len..input.len) |n| {
        var distance_iter = distances.valueIterator(); 
        var found = false;
        std.debug.print("\tLooking for distance {d}\n", .{n});

        if (n % colors.items.len == 0 and input[0] != '?') {
            // need to go through all multiples of n and check if it works
            var valid = true;
            for (1..input.len/n) |i| {
                if (input[n*i] != '?' and input[n*i] != input[0]) {
                    std.debug.print("\t\tSkipping a multiple of colors length\n", .{});
                    valid = false;
                    break;
                }
            }
            if (!valid) {
                continue;
            }
        }

        while (distance_iter.next()) |color_distances| {
            for (color_distances.items) |distance| {
                std.debug.print("\t\tFound distance {d}\n", .{distance});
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
            min_instructions = n;
            break;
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
    // defer _ = allocator.deinit();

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
    while (input.lines.next()) |line| {
        if (line.len > 1) {
            num_barcodes += 1;
            // const num_instructions = get_min_instructions(line, allocator);
            const num_instructions = get_min_3(line, allocator);
            std.debug.print("\tNum instructions: {d}\n", .{num_instructions});
            total_instructions += num_instructions;
        }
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
    
    // y???g?? -- 2?
    // ygygygy -- wrong
    // yggyggy -- should be 3
    //
    // can the answer not be a factor of a distance (other than 1)?
    //  nope, many correct solutions use this
    // gotta be something with the distance between y and g...
    // no multiple of the number of colors > 1?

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

// ??vy??r -- 5?
// by?ryr -- 6?
// ????ryo -- 3
// ryoryor
// yoryory
// oryoryo *
// br??oyy -- 7?
// ??goybv? -- 5?
// bvgoybvg *
// ?b?o?y? -- 3?
// obyobyo *
// grbo -- 4
// ?v?r? -- 3
// ?b?yoy? -- 5?
// yboyoyb -- yboyo
// ?o?v???b -- 3? Think this one is wrong
// vobvobvo -- vob
// bovbovbo
