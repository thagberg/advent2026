const std = @import("std");
const argParser = @import("argParser");
const file_util = @import("file_util");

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
        if (l[i] == '?' or r[i] == '?') {
            continue;
        }
        if (l[i] != r[i]) {
            return false;
        }
    }

    return true;
}

// fn find_repeater(input: []const u8, allocator: std.mem.Allocator) []u8 {
fn find_repeater(input: []const u8, allocator: std.mem.Allocator) usize {
    std.debug.print("Input buffer: {s}\n", .{input});
    std.debug.print("Input length: {d}\n", .{input.len});

    // currently I'm overwriting buffer with substring multiples.
    // Make input buffer immutable and create a dupe of it here for testing strings
    const buffer = allocator.dupe(u8, input) catch unreachable;
    defer allocator.free(buffer);
    var writer: std.Io.Writer = std.Io.Writer.fixed(buffer);

    // find the largest repeating substring of the input 
    var sub: std.ArrayList(u8) = std.ArrayList(u8).initCapacity(allocator, buffer.len) catch unreachable;
    defer sub.deinit(allocator);

    // how to handle wildcards?
    // Instead of using std.mem.eql to compare strings, compare per character
    // and ignore mismatches if that character is a ?
    
    // get substring
    // attempt to match substring character-by-character
    // if sub character is a wildcard, check input character at that index
    //      -- also look back to see if cached wildcard was seen? Might not need to
    // if not a wildcard, overwrite wildcard with input character
    // if both are a wildcard, keep going

    var min_instruction_length: usize = std.math.maxInt(usize);
    for (1..input.len) |end| {
        // clear old substring
        sub.clearRetainingCapacity();

        // set new substring
        sub.appendSliceAssumeCapacity(input[0..end]);
        std.debug.print("Subbed buffer: {s}\n", .{input[0..end]});

        // while (writer.splatBytesAll(sub.items, splat: usize))
        var n: usize = 0;
        var match = true;
        // while (writer.write(sub.items) != std.Io.Writer.Error) {
        while (writer.write(sub.items)) |_| {
            // for (0..sub.items.len) |i| {
            std.debug.print("\tBuffer length: {d}\n", .{buffer.len});
            std.debug.print("\tBuffer state: {s}\n", .{buffer});
            for (0..buffer.len) |i| {
                if (buffer[i] == '?') {
                    // get the index of the substring which maps to this buffer index
                    // buf3 / sub2 = 1;
                    // len(sub) * n
                    const sub_index = i % sub.items.len;
                    const input_at = input[i];
                    if (input_at != '?') {
                        // sub[sub_index] = input_at;
                        sub.items[sub_index] = input_at;
                        for(0..n) |j| {
                            buffer[j*sub_index] = input_at;
                        }
                    }
                }
                if (buffer[i] == input[i]) {
                    continue;
                } else {
                    match = false;
                    break;
                }
            }
            if (!match) {
                break;
            }
            n += 1;
        } else |_| {
            n += 1;
            std.debug.print("\tOverwrite: {s}\n", .{buffer});
            match = std.mem.eql(u8, buffer, input);
        }

        if (match) {
            min_instruction_length = sub.items.len;
            break;
        }

        // attempt to write the substring N times
        // const multiple = @as(u32, @intFromFloat(@ceil(@as(f32, @floatFromInt(buffer.len)) / @as(f32, @floatFromInt(end)))));
        // std.debug.print("Substring: {s}, attempt repeat {d} times:\n", .{sub.items, multiple});
        // writer.splatBytesAll(sub.items, multiple) catch {
        //     std.debug.print("\tOverwrite: {s}\n", .{buffer});
        // };

        // const strings_match = check_match(buffer, input);
        // if (std.mem.eql(u8, input, buffer)) {
        // if (strings_match) {
        //     std.debug.print("Found a hit: {s}\n", .{sub.items});
        //     min_instruction_length = sub.items.len;
        //     break;
        // }

        std.debug.print("\tEnd state: {s}\n", .{buffer});
        // reset buffer
        writer.end = 0;
        // _ = writer.write(input) catch unreachable;
        writer.flush() catch unreachable;
    }

    return min_instruction_length;
}

pub fn main(_: std.process.Init) u8 {
    return 0;
}

test "part1_1" {
    const input = "rgbrgbrgbr";

    const allocator = std.testing.allocator;
    const instruction_length = find_repeater(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 3);
}

test "part1_2" {
    const input = "o??v???y";

    const allocator = std.testing.allocator;
    const instruction_length = find_repeater(input, allocator);

    std.debug.print("Minimum instruction length: {d}\n", .{instruction_length});

    try std.testing.expect(instruction_length == 5);
}
