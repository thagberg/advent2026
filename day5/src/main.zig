const std = @import("std");
const argParser = @import("args");
const file_util = @import("file-util");
const mvzr = @import("mvzr");

pub fn main(_: std.process.Init) u8 {

    const input = "[9] [*9] [/2] [1->9] [oct] [bksp]";
    const pattern = "\\[([^\\]]*)\\]";
    const regex: mvzr.Regex = mvzr.compile(pattern).?;
    const match = regex.match(input);

    if (match) |resolved_match| {
        std.debug.print("Match: {s}\n", resolved_match);
    }

    return 0;
}
