const std = @import("std");
const argParser = @import("args");
const file_util = @import("file-util");
const mvzr = @import("mvzr");

const append_pattern = "^\\d{1}$";
const append_regex = mvzr.compile(append_pattern).?;

const multiply_pattern = "^\\*\\d{1}$";
const multiply_regex = mvzr.compile(multiply_pattern).?;

const divide_pattern = "^/\\d{1}$";
const divide_regex = mvzr.compile(divide_pattern).?;

const replace_pattern = "^\\d{1}->\\d{1}?";
const replace_regex = mvzr.compile(replace_pattern).?;

const oct_pattern = "^oct?";
const oct_regex = mvzr.compile(oct_pattern).?;

const bksp_pattern = "^bksp?";
const bksp_regex = mvzr.compile(bksp_pattern).?;

const display_len: usize = 16;

fn getRealDisplayLen(display: [display_len]u8) usize {
    var len: usize = 0;
    for (display, 0..display_len) |c, i| {
        if (c == 0) {
            len = i;
            break;
        }
    }

    return len;
}

const ButtonType = enum(u16) {
    append = 1,
    multiply = 2,
    divide = 3,
    backspace = 4,
    oct = 5,
    replace = 6
};

const AppendButton = struct {
    operand: u8 = 0,

    pub fn hash(self: *const AppendButton) u64 {
        return @as(u64, @intFromEnum(ButtonType.append)) << 16 | self.operand;
    }

    pub fn call(self: *const AppendButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        const start = if (len == 0) 0 else len;
        _ = std.mem.print(display.*[start..display_len], "{d}", .{self.operand}) catch unreachable;
    }
};

const MultiplyButton = struct {
    operand: u8 = 0,

    pub fn hash(self: *const MultiplyButton) u64 {
        return @as(u64, @intFromEnum(ButtonType.multiply)) << 16 | self.operand;
    }

    pub fn call(self: *const MultiplyButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        var display_val = std.fmt.parseInt(u64, display[0..len], 10) catch unreachable;
        @memset(display[0..len], 0);
        display_val *= self.operand;
        const new_display = std.mem.print(display, "{d}", .{display_val}) catch unreachable;
        if (new_display.len == 0) {
            std.debug.print("Failed to write out new display\n", .{});
            unreachable;
        }
    }
};

const DivideButton = struct {
    operand: u8 = 0,

    pub fn hash(self: *const DivideButton) u64 {
        return @as(u64, @intFromEnum(ButtonType.divide)) << 16 | self.operand;
    }

    pub fn call(self: *const DivideButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        var display_val = std.fmt.parseInt(u64, display[0..len], 10) catch unreachable;
        @memset(display[0..len], 0);
        display_val /= self.operand;
        const new_display = std.mem.print(display, "{d}", .{display_val}) catch unreachable;
        if (new_display.len == 0) {
            std.debug.print("Failed to write out new display\n", .{});
            unreachable;
        }
    }
};

const BackspaceButton = struct {

    pub fn hash(_: *const BackspaceButton) u64 {
        return @as(u64, @intFromEnum(ButtonType.backspace)) << 16;
    }

    pub fn call(_: *const BackspaceButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        if (len == 0) {
            std.debug.print("Can't backspace\n", .{});
        } else {
            display[len-1] = 0;
        }
    }
};

const OctButton = struct {

    pub fn hash(_: *const OctButton) u64 {
        return @as(u64, @intFromEnum(ButtonType.oct)) << 16;
    }

    pub fn call(_: *const OctButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        const display_val = std.fmt.parseInt(u64, display[0..len], 10) catch unreachable;
        @memset(display[0..len], 0);
        const oct_display = std.mem.print(display, "{o}", .{display_val}) catch unreachable;
        if (oct_display.len == 0) {
            std.debug.print("Failed to write oct value\n", .{});
            unreachable;
        }
    }
};

const ReplaceButton = struct {
    left: u8 = 0,
    right: u8 = 0,

    pub fn hash(self: *const ReplaceButton) u64 {
        return @as(u64, @intFromEnum(ButtonType.replace)) << 16 | @as(u64, self.left) << 8 | self.right;
    }

    pub fn call(self: *const ReplaceButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        var start: usize = 0;
        while (std.mem.findScalar(u8, display[start..len], self.left)) |i| {
            display[start+i] = self.right; 
            start = i+1;
        }
    }
};


fn printAction(button: []const u8) void {
    const oct_match = oct_regex.match(button);
    const bksp_match = bksp_regex.match(button);
    const replace_match = replace_regex.match(button);
    const divide_match = divide_regex.match(button);
    const multiply_match = multiply_regex.match(button);
    const append_match = append_regex.match(button);
    if (divide_match) |resolved| {
        std.debug.print("Divide {s}\n", .{resolved.slice});
    } else if (multiply_match) |resolved_match| {
        std.debug.print("Multiply {s}\n", .{resolved_match.slice});
    } else if (append_match) |resolved_match| {
        std.debug.print("Append {s}\n", .{resolved_match.slice});
    } else if (replace_match) |resolved| {
        std.debug.print("Replace {s}\n", .{resolved.slice});
    } else if (oct_match) |resolved| {
        std.debug.print("Oct {s}\n", .{resolved.slice});
    } else if (bksp_match) |resolved| {
        std.debug.print("Backspace {s}\n", .{resolved.slice});
    } else {
        std.debug.print("Unknown button: {s}\n", .{button});
    }
}

const ButtonMap = std.AutoHashMap(u64, *anyopaque);

fn getActionButton(input: []const u8, map: *ButtonMap, allocator: std.mem.Allocator) void {
    const oct_match = oct_regex.match(input);
    const bksp_match = bksp_regex.match(input);
    const replace_match = replace_regex.match(input);
    const divide_match = divide_regex.match(input);
    const multiply_match = multiply_regex.match(input);
    const append_match = append_regex.match(input);

    if (divide_match) |resolved| {
        // const button = allocator.create(DivideButton{.operand = resolved.slice[1]}) catch unreachable;
        var button = allocator.create(DivideButton) catch unreachable;
        button.operand = resolved.slice[1];
        map.put(button.hash(), button) catch unreachable;
    } else if (multiply_match) |resolved_match| {
        std.debug.print("Multiply {s}\n", .{resolved_match.slice});
    } else if (append_match) |resolved_match| {
        std.debug.print("Append {s}\n", .{resolved_match.slice});
    } else if (replace_match) |resolved| {
        std.debug.print("Replace {s}\n", .{resolved.slice});
    } else if (oct_match) |resolved| {
        std.debug.print("Oct {s}\n", .{resolved.slice});
    } else if (bksp_match) |resolved| {
        std.debug.print("Backspace {s}\n", .{resolved.slice});
    } else {
        std.debug.print("Unknown button: {s}\n", .{input});
    }
}

pub fn main(init: std.process.Init) u8 {
    // const io = init.io;
    const allocator = init.gpa;

    const input = "[9] [*9] [/2] [1->9] [oct] [bksp]";
    const pattern = "\\[([^\\]]*)\\]";
    const regex: mvzr.Regex = mvzr.compile(pattern).?;

    if (regex.isMatch(input)) {
        std.debug.print("found match\n", .{});
    }

    var match_iter = regex.iterator(input);
    // while (match_iter.next()) |match| {
    //     const button = match.slice[1..match.slice.len-1];
    //     std.debug.print("Match: {s}\n", .{button});
    //     printAction(button);
    // }

    // start by iterating inputs and create a set of ButtonActions
    // buttons could be some kind of stored dynamic function?
    // -- probably need to make my own vtable
    // -- create a struct for each button
    // -- each struct defines a call function which accepts a string and returns a string?
    // -- probably accept a mutable []u8 with a specified length
    //
    // need to iterate over all unique 3-button combinations
    //  -- create a button hash and a map of observed combinations
    // then start with display "0" and perform actions of the combinations
    // const allocator = std.testing.allocator;
    var button_map = ButtonMap.init(allocator);
    defer button_map.deinit();
    while (match_iter.next()) |match| {
        const button = match.slice[1..match.slice.len-1];
        std.debug.print("Match: {s}\n", .{button});
        // printAction(button);
        getActionButton(button, &button_map, allocator);
    }

    var button_iter = button_map.iterator();
    while (button_iter.next()) |button_entry| {
        const button_key: u64 = button_entry.key_ptr.*;
        const button_type = button_key >> 16;

        if (button_type == @intFromEnum(ButtonType.divide)) {
            const button: *DivideButton = @ptrCast(@alignCast(button_entry.value_ptr));
            std.debug.print("Found divider: {d}\n", .{button.operand});
        }
    }

    // cleanup
    var cleanup_iter = button_map.valueIterator();
    while (cleanup_iter.next()) |cleanup| {
        allocator.destroy(cleanup);
    }

    return 0;
}

test "append_test" {
    var display: [display_len]u8 = @splat(0);
    const append = AppendButton{
        .operand = 5
    };

    append.call(&display);
    try std.testing.expectEqualStrings("5", display[0..getRealDisplayLen(display)]);

    append.call(&display);
    try std.testing.expectEqualStrings("55", display[0..getRealDisplayLen(display)]);
}

test "multiply_test" {
    var display: [display_len]u8 = @splat(0);
    const multiply = MultiplyButton{
        .operand = 8
    };
    const append = AppendButton{
        .operand = 7
    };
    append.call(&display);

    multiply.call(&display);
    const display_val = std.fmt.parseInt(u64, display[0..getRealDisplayLen(display)], 10) catch unreachable;
    try std.testing.expect(display_val == 56);
}

test "divide_test" {
    var display: [display_len]u8 = @splat(0);
    const append = AppendButton{
        .operand = 25
    };
    const divide_5 = DivideButton{
        .operand = 5
    };
    const divide_3 = DivideButton{
        .operand = 3
    };

    append.call(&display);

    divide_5.call(&display);
    var display_val = std.fmt.parseInt(u64, display[0..getRealDisplayLen(display)], 10) catch unreachable;
    try std.testing.expect(display_val == 5);

    divide_3.call(&display);
    display_val = std.fmt.parseInt(u64, display[0..getRealDisplayLen(display)], 10) catch unreachable;
    try std.testing.expect(display_val == 1);
}

test "backspace_test" {
    var display: [display_len]u8 = @splat(0);
    const append = AppendButton{
        .operand = 25
    };
    const backspace = BackspaceButton{ };

    const start_len = getRealDisplayLen(display);
    try std.testing.expect(start_len == 0);
    backspace.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 0);

    append.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 2);
    backspace.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 1);
    backspace.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 0);
}

test "oct_test" {
    var display: [display_len]u8 = @splat(0);
    const append = AppendButton{
        .operand = 123
    };
    const oct = OctButton{ };

    append.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 3);
    var display_val = std.fmt.parseInt(u64, display[0..getRealDisplayLen(display)], 10) catch unreachable;
    try std.testing.expect(display_val == 123);

    oct.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 3);
    display_val = std.fmt.parseInt(u64, display[0..getRealDisplayLen(display)], 10) catch unreachable;
    try std.testing.expect(display_val == 173);

    oct.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 3);
    display_val = std.fmt.parseInt(u64, display[0..getRealDisplayLen(display)], 10) catch unreachable;
    try std.testing.expect(display_val == 255);
}

test "replace_test" {
    var display: [display_len]u8 = @splat(0);
    const append = AppendButton{
        .operand = 111
    };
    const replace = ReplaceButton{
        .left = '1',
        .right = '2'
    };

    append.call(&display);
    replace.call(&display);

    try std.testing.expect(getRealDisplayLen(display) == 3);
    try std.testing.expect(std.mem.eql(u8, display[0..3], "222"));
}

