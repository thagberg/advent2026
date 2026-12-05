const std = @import("std");
const argParser = @import("argParser");
const file_util = @import("file_util");

// fn find_repeater(buffer: []const u8) []u8 {
fn find_repeater(buffer: []u8, allocator: std.mem.Allocator) []u8 {
    // const buffer = allocator.dupe(u8, input) catch unreachable;
    // var buffer_stream = std.io.fixedBufferStream
    var writer: std.Io.Writer = std.Io.Writer.fixed(buffer);

    std.debug.print("Input buffer: {s}\n", .{buffer});
    std.debug.print("Input length: {d}\n", .{buffer.len});

    // find the largest repeating substring of the input 
    // var i: u8 = 1;
    // while (i < input.len) |end| : (i += 1) {
    var sub: std.ArrayList(u8) = std.ArrayList(u8).initCapacity(allocator, buffer.len) catch unreachable;
    defer sub.deinit(allocator);
    for (1..buffer.len) |end| {
        std.debug.print("Original buffer: {s}\n", .{buffer});
        // const sub = buffer[0..end];
        // @memcpy(sub[0..end], buffer[0..end]) catch unreachable;
        // pub fn replaceRangeAssumeCapacity(
        //     self: *Self,
        //     start: usize,
        //     len: usize,
        //     new_items: []const T,
        // sub.appendSliceAssumeCapacity(buffer[0..end]);
        // sub.replaceRangeAssumeCapacity(0, end, buffer[0..end]);
        sub.clearRetainingCapacity();
        sub.appendSliceAssumeCapacity(buffer[0..end]);
        std.debug.print("Subbed buffer: {s}\n", .{buffer[0..end]});
        const multiple = @as(u32, @intFromFloat(@ceil(@as(f32, @floatFromInt(buffer.len)) / @as(f32, @floatFromInt(end)))));
        std.debug.print("Substring: {s}, attempt repeat {d} times:\n", .{sub.items, multiple});
        writer.splatBytesAll(sub.items, multiple) catch {
            std.debug.print("\tOverwrite: {s}\n", .{buffer});
            // return buffer;
        };
        std.debug.print("\t{s}\n", .{buffer});
        writer.end = 0;
    }
    // for (1..input.len) |end| {
    //     const sub = input[0..end];
    // }
    return buffer;
}

pub fn main(_: std.process.Init) u8 {
    return 0;
}

test "part1_1" {
    const input = "rgbrgbrgbr";

    const allocator = std.testing.allocator;
    const buffer = allocator.dupe(u8, input) catch unreachable;
    defer allocator.free(buffer);
    // const repeat = find_repeater(buffer);
    _ = find_repeater(buffer, allocator);

    // std.debug.print("Repeater: {s}\n", repeat[0..input.len]);
    // defer allocator.destroy(&repeat);

    try std.testing.expect(true);
}
