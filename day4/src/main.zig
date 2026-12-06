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

    var buffer: std.ArrayList(u8) = std.ArrayList(u8).initCapacity(allocator, input.len) catch unreachable;
    defer buffer.deinit(allocator);

    // find the largest repeating substring of the input 
    var sub: std.ArrayList(u8) = std.ArrayList(u8).initCapacity(allocator, input.len) catch unreachable;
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
   
    
    // what if I make a substring of 1 of each valid char in the input, in order
    // o??v???y -> ovy
    // ovyovyov
    // o??vy
    // o??vyo??
    // o?yvyo?y
    // o??v???y

    var min_instruction_length: usize = std.math.maxInt(usize);
    for (1..input.len) |end| {
        // clear old substring
        sub.clearRetainingCapacity();

        // set new substring
        sub.appendSliceAssumeCapacity(input[0..end]);
        std.debug.print("Subbed buffer: {s}\n", .{input[0..end]});

        var n: usize = 1;
        var match = true;
        var stop = false;
        while (buffer.appendSlice(allocator, sub.items)) |_| {
            if (stop) {
                break;
            }
            std.debug.print("\tBuffer state: {s}\n", .{buffer.items});
            for (0..buffer.items.len) |i| {
                if (i >= input.len) {
                    std.debug.print("\tOverwrite: {s}\n", .{buffer.items[0..buffer.items.len]});
                    match = std.mem.eql(u8, buffer.items[0..input.len], input);
                    stop = true;
                    break;
                }
                const input_at = input[i];
                const buffer_at = buffer.items[i];
                if (buffer_at == '?' or input_at == '?') {
                    if (buffer_at == '?') {
                        std.debug.print("\t\tFound wildcard in buffer at {d} -- {s}\n", .{i, buffer.items});
                    }
                    if (input_at == '?') {
                        std.debug.print("\t\tFound wildcard in input at {d} -- {s}\n", .{i, input});
                    }
                    const sub_index = i % sub.items.len;
                    // if (input_at != '?') {
                    if (buffer_at != input_at) {
                        if (sub.items[sub_index] == '?') {
                            const good_color = if (buffer_at == '?') input_at else buffer_at;
                            std.debug.print("\t\tNeed to rewrite wildcard at sub {d} with {c}\n", .{sub_index, good_color});
                            sub.items[sub_index] = good_color;
                            std.debug.print("\tNew sub: {s}\n", .{sub.items});
                            for(0..n) |j| {
                                buffer.items[j*sub.items.len + sub_index] = good_color;
                            }
                        } else if (input_at == '?') {
                            std.debug.print("\t\tJust keep going?\n", .{}); 
                        }else {
                            std.debug.print("\t\tNo available wildcard in substring at index {d}\n", .{sub_index});
                            match = false;
                            stop = true;
                            break;
                        }
                    }
                }
                if (buffer.items[i] == input[i] or input[i] == '?') {
                    continue;
                } else {
                    match = false;
                    stop = true;
                    break;
                }
            }
            if (!match) {
                break;
            }
            n += 1;
        } else |_| {
            std.debug.print("OoM?\n", .{});
        }

        if (match) {
            min_instruction_length = sub.items.len;
            break;
        }

        std.debug.print("\tEnd state: {s}\n", .{buffer.items});
        buffer.clearRetainingCapacity();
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
