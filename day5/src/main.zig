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

const ButtonType = enum(u8) {
    append = 1,
    multiply = 2,
    divide = 3,
    backspace = 4,
    oct = 5,
    replace = 6
};

const AppendButton = struct {
    operand: u8 = 0,

    pub fn hash(self: *const AppendButton) u16 {
        return @as(u16, @intFromEnum(ButtonType.append)) << 8 | (self.operand - '0');
    }

    pub fn call(self: *const AppendButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        if (len == 1 and display[0] == '0') {
            display[0] = self.operand;
        } else {
            const start = if (len == 0) 0 else len;
            _ = std.mem.print(display.*[start..display_len], "{c}", .{self.operand}) catch unreachable;
        }
    }

    pub fn debug(self: *const AppendButton) void {
        std.debug.print("{c}", .{self.operand});
    }
};

const MultiplyButton = struct {
    operand: u8 = 0,

    pub fn hash(self: *const MultiplyButton) u16 {
        return @as(u16, @intFromEnum(ButtonType.multiply)) << 8 | (self.operand - '0');
    }

    pub fn call(self: *const MultiplyButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        var display_val = std.fmt.parseInt(u64, display[0..len], 10) catch unreachable;
        @memset(display[0..len], 0);
        const op_val = self.operand - '0';
        display_val *= op_val;
        const new_display = std.mem.print(display, "{d}", .{display_val}) catch unreachable;
        if (new_display.len == 0) {
            std.debug.print("Failed to write out new display\n", .{});
            unreachable;
        }
    }

    pub fn debug(self: *const MultiplyButton) void {
        std.debug.print("*{c}", .{self.operand});
    }
};

const DivideButton = struct {
    operand: u8 = 0,

    pub fn hash(self: *const DivideButton) u16 {
        return @as(u16, @intFromEnum(ButtonType.divide)) << 8 | (self.operand - '0');
    }

    pub fn call(self: *const DivideButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        var display_val = std.fmt.parseInt(u64, display[0..len], 10) catch unreachable;
        @memset(display[0..len], 0);
        const op_val = self.operand - '0';
        display_val /= op_val;
        const new_display = std.mem.print(display, "{d}", .{display_val}) catch unreachable;
        if (new_display.len == 0) {
            std.debug.print("Failed to write out new display\n", .{});
            unreachable;
        }
    }

    pub fn debug(self: *const DivideButton) void {
        std.debug.print("/{c}", .{self.operand});
    }
};

const BackspaceButton = struct {

    pub fn hash(_: *const BackspaceButton) u16 {
        return @as(u16, @intFromEnum(ButtonType.backspace)) << 8;
    }

    pub fn call(_: *const BackspaceButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        if (len == 0) {
            std.debug.print("Can't backspace\n", .{});
        } else if (len == 1){
            display[0] = '0';
        } else {
            display[len-1] = 0;
        }
    }

    pub fn debug(_: *const BackspaceButton) void {
        std.debug.print("bksp", .{});
    }
};

const OctButton = struct {

    pub fn hash(_: *const OctButton) u16 {
        return @as(u16, @intFromEnum(ButtonType.oct)) << 8;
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

    pub fn debug(_: *const OctButton) void {
        std.debug.print("oct", .{});
    }
};

const ReplaceButton = struct {
    left: u8 = 0,
    right: u8 = 0,

    pub fn hash(self: *const ReplaceButton) u16 {
        return (@as(u16, @intFromEnum(ButtonType.replace)) << 8) | (@as(u16, self.left - '0') << 4) | (self.right - '0');
    }

    pub fn call(self: *const ReplaceButton, display: *[display_len]u8) void {
        const len = getRealDisplayLen(display.*);
        var start: usize = 0;
        while (std.mem.findScalar(u8, display[start..len], self.left)) |i| {
            display[start+i] = self.right; 
            start = i+1;
        }
    }

    pub fn debug(self: *const ReplaceButton) void {
        std.debug.print("{c}->{c}", .{self.left, self.right});
    }
};

const Button = union(enum) {
    append: AppendButton,
    multiply: MultiplyButton,
    divide: DivideButton,
    oct: OctButton,
    replace: ReplaceButton,
    backspace: BackspaceButton,

    pub fn call(self: *const Button, display: *[display_len]u8) void {
        switch(self.*) {
            .append => |a| a.call(display),
            .multiply => |m| m.call(display),
            .divide => |d| d.call(display),
            .oct => |o| o.call(display),
            .replace => |r| r.call(display),
            .backspace => |b| b.call(display)
        }
    }

    pub fn debug(self: *const Button) void {
        switch(self.*) {
            .append => |a| a.debug(),
            .multiply => |m| m.debug(),
            .divide => |d| d.debug(),
            .oct => |o| o.debug(),
            .replace => |r| r.debug(),
            .backspace => |b| b.debug()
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

const ButtonMap = std.AutoHashMap(u16, Button);

fn getActionButton(input: []const u8, map: *ButtonMap) void {
    const oct_match = oct_regex.match(input);
    const bksp_match = bksp_regex.match(input);
    const replace_match = replace_regex.match(input);
    const divide_match = divide_regex.match(input);
    const multiply_match = multiply_regex.match(input);
    const append_match = append_regex.match(input);

    if (divide_match) |resolved| {
        const button = DivideButton{
            .operand = resolved.slice[1]
        };
        map.put(button.hash(), Button{.divide = button}) catch unreachable;
        map.get(button.hash()).?.debug();
        std.debug.print("\n", .{});
    } else if (multiply_match) |resolved| {
        const button = MultiplyButton{
            .operand = resolved.slice[1]
        };
        map.put(button.hash(), Button{.multiply = button}) catch unreachable;
        map.get(button.hash()).?.debug();
        std.debug.print("\n", .{});
    } else if (append_match) |resolved| {
        const button = AppendButton{
            .operand = resolved.slice[0]
        };
        map.put(button.hash(), Button{.append = button}) catch unreachable;
        map.get(button.hash()).?.debug();
        std.debug.print("\n", .{});
    } else if (replace_match) |resolved| {
        const button = ReplaceButton {
            .left = resolved.slice[0],
            .right = resolved.slice[3]
        };
        map.put(button.hash(), Button{.replace = button}) catch unreachable;
        map.get(button.hash()).?.debug();
        std.debug.print("\n", .{});
    } else if (oct_match) |_| {
        const button = OctButton { };
        map.put(button.hash(), Button{.oct = button}) catch unreachable;
        map.get(button.hash()).?.debug();
        std.debug.print("\n", .{});
    } else if (bksp_match) |_| {
        const button = BackspaceButton{};
        map.put(button.hash(), Button{.backspace = button}) catch unreachable;
        map.get(button.hash()).?.debug();
        std.debug.print("\n", .{});
    } else {
        std.debug.print("Unknown button: {s}\n", .{input});
        unreachable;
    }
}

pub fn main(init: std.process.Init) u8 {
    // const io = init.io;
    const allocator = init.gpa;

    // const input = "[9] [*9] [/2] [1->9] [oct] [bksp]";
    const input = "[6] [bksp] [*8] [9] [1->9] [0->4] [/3] [*9] [oct]";
    const pattern = "\\[([^\\]]*)\\]";
    const regex: mvzr.Regex = mvzr.compile(pattern).?;

    if (regex.isMatch(input)) {
        std.debug.print("found match\n", .{});
    }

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
    var match_iter = regex.iterator(input);
    var button_map = ButtonMap.init(allocator);
    defer button_map.deinit();
    while (match_iter.next()) |match| {
        const button = match.slice[1..match.slice.len-1];
        std.debug.print("Match: {s}\n", .{button});
        // printAction(button);
        getActionButton(button, &button_map);
    }

    // var button_iter = button_map.iterator();
    // while (button_iter.next()) |button_entry| {
    //     const button_key: u16 = button_entry.key_ptr.*;
    //     std.debug.print("Button key: {d}-{d}\n", .{button_key, @as(u8, @intCast(button_key >> 8))});
    //     const b_shift = button_key >> 8 << 8;
    //     std.debug.print("Test: {d}\n", .{b_shift});
    //     const button_type: ButtonType = @enumFromInt(@as(u8, @intCast(button_key >> 8)));
    //     const button = button_entry.value_ptr.*;
    //
    //     switch (button_type) {
    //         .append => {
    //             std.debug.print("Found append: {c}\n", .{button.append.operand});
    //         },
    //         .divide => {
    //             std.debug.print("Found divide: {c}\n", .{button.divide.operand});
    //         },
    //         .multiply => {
    //             std.debug.print("Found multiply: {c}\n", .{button.multiply.operand});
    //         },
    //         .oct => {
    //             std.debug.print("Found oct\n", .{});
    //         },
    //         .replace => {
    //             std.debug.print("Found replace {c}->{c}\n", .{button.replace.left, button.replace.right});
    //         },
    //         .backspace => {
    //             std.debug.print("Found backspace\n", .{});
    //         }
    //     }
    // }

    // var display: [display_len]u8 = @splat(0);

    // how to find all valid 1-3 button combinations
    // can't start with oct, backspace, or replace (or at least there's no point)
    var first_iter = button_map.iterator();
    // const first_allowed: u16 = @intFromEnum(ButtonType.append);
// const ButtonType = enum(u16) {
//     append = 1,
//     multiply = 2,
//     divide = 3,
//     backspace = 4,
//     oct = 5,
//     replace = 6
// };
    var visited: std.AutoHashMap(u64, bool) = .init(allocator);
    var solutions: [1000]bool = @splat(false);
    defer visited.deinit();
    var sum: u64 = 0;
    while (first_iter.next()) |first_entry| {
        const first_key: u16 = first_entry.key_ptr.*;
        const first_type: ButtonType = @enumFromInt(@as(u8, @intCast(first_key >> 8)));
        // const first_type = first_key >> 16;
        if (first_type != ButtonType.append) {
        // if (first_type & first_allowed == 0) {
            std.debug.print("Disallowed first button\n", .{});
            continue;
        }
        const first_button = first_entry.value_ptr.*;
        var second_iter = button_map.iterator();
        while (second_iter.next()) |second_entry| {
            const second_key: u16 = second_entry.key_ptr.*;
            // const second_type: ButtonType = @enumFromInt(second_key >> 16);
            const second_button = second_entry.value_ptr.*;
            var third_iter = button_map.iterator();
            while (third_iter.next()) |third_entry| {
                const third_key: u16 = third_entry.key_ptr.*;
                // const third_type: ButtonType = @enumFromInt(third_key >> 16);
                const third_button = third_entry.value_ptr.*;

                // const combo_key_3 = third_key | second_key | first_key;
                const combo_key_3 = @as(u64, third_key) << 32 | @as(u64, second_key) << 16 | first_key;
                if (!visited.contains(combo_key_3)) {
                    var third_display: [display_len]u8 = @splat(0);
                    third_display[0] = '0';
                    first_button.call(&third_display);
                    second_button.call(&third_display);
                    third_button.call(&third_display);
                    first_button.debug();
                    std.debug.print(" ", .{});
                    second_button.debug();
                    std.debug.print(" ", .{});
                    third_button.debug();
                    std.debug.print(" = {s}\n", .{third_display[0..getRealDisplayLen(third_display)]});
                    const third_val = std.fmt.parseInt(u64, third_display[0..getRealDisplayLen(third_display)], 10) catch unreachable;
                    if (!solutions[third_val]) {
                        sum += third_val;
                        solutions[third_val] = true;
                        std.debug.print("\t--first\n", .{});
                    }
                    visited.put(combo_key_3, true) catch unreachable;
                }
            }

            // const combo_key_2 = second_key | first_key;
            const combo_key_2 = @as(u64, second_key) << 16 | first_key;
            if (!visited.contains(combo_key_2)) {
                var second_display: [display_len]u8 = @splat(0);
                second_display[0] = '0';
                first_button.call(&second_display);
                second_button.call(&second_display);
                first_button.debug();
                std.debug.print(" ", .{});
                second_button.debug();
                std.debug.print(" = {s}\n", .{second_display[0..getRealDisplayLen(second_display)]});
                const second_val = std.fmt.parseInt(u64, second_display[0..getRealDisplayLen(second_display)], 10) catch unreachable;
                if (!solutions[second_val]) {
                    sum += second_val;
                    solutions[second_val] = true;
                    std.debug.print("\t--first\n", .{});
                }
                visited.put(combo_key_2, true) catch unreachable;
            }
        }

        if (!visited.contains(first_key)) {
            var first_display: [display_len]u8 = @splat(0);
            first_display[0] = '0';
            first_button.call(&first_display);
            first_button.debug();
            std.debug.print(" = {s}\n", .{first_display[0..getRealDisplayLen(first_display)]});
            const first_val = std.fmt.parseInt(u64, first_display[0..getRealDisplayLen(first_display)], 10) catch unreachable;
            if (!solutions[first_val]) {
                sum += first_val;
                solutions[first_val] = true;
                std.debug.print("\t--first\n", .{});
            }
            visited.put(first_key, true) catch unreachable;
        }
    }

    std.debug.print("Solution: {d}\n", .{sum});

    return 0;
}

test "append_test" {
    var display: [display_len]u8 = @splat(0);
    const append = AppendButton{
        .operand = '5'
    };

    append.call(&display);
    try std.testing.expectEqualStrings("5", display[0..getRealDisplayLen(display)]);

    append.call(&display);
    try std.testing.expectEqualStrings("55", display[0..getRealDisplayLen(display)]);
}

test "multiply_test" {
    var display: [display_len]u8 = @splat(0);
    const multiply = MultiplyButton{
        .operand = '8'
    };
    const append = AppendButton{
        .operand = '7'
    };
    append.call(&display);

    multiply.call(&display);
    const display_val = std.fmt.parseInt(u64, display[0..getRealDisplayLen(display)], 10) catch unreachable;
    try std.testing.expect(display_val == 56);
}

test "divide_test" {
    var display: [display_len]u8 = @splat(0);
    const append = AppendButton{
        .operand = '2'
    };
    const append2 = AppendButton{
        .operand = '5'
    };
    const divide_5 = DivideButton{
        .operand = '5'
    };
    const divide_3 = DivideButton{
        .operand = '3'
    };

    append.call(&display);
    append2.call(&display);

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
        .operand = '2'
    };
    const append2 = AppendButton{
        .operand = '5'
    };
    const backspace = BackspaceButton{ };

    const start_len = getRealDisplayLen(display);
    try std.testing.expect(start_len == 0);
    backspace.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 0);

    append.call(&display);
    append2.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 2);
    backspace.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 1);
    backspace.call(&display);
    try std.testing.expect(getRealDisplayLen(display) == 0);
}

test "oct_test" {
    var display: [display_len]u8 = @splat(0);
    const append = AppendButton{
        .operand = '1'
    };
    const append2 = AppendButton{
        .operand = '2'
    };
    const append3 = AppendButton{
        .operand = '3'
    };
    const oct = OctButton{ };

    append.call(&display);
    append2.call(&display);
    append3.call(&display);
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
        .operand = '1'
    };
    const replace = ReplaceButton{
        .left = '1',
        .right = '2'
    };

    append.call(&display);
    append.call(&display);
    append.call(&display);
    replace.call(&display);

    try std.testing.expect(getRealDisplayLen(display) == 3);
    try std.testing.expect(std.mem.eql(u8, display[0..3], "222"));
}

