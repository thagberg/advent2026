const std = @import("std");
const argParser = @import("args");

const Options = struct {
    input: ?[] const u8 = null,
    verbose: bool = false,
    part: u8 = 1
};

const TopID = struct {
    index: u32 = 0,
    count: u16 = 0
};

fn juggle(new: TopID, tops: *[3]TopID) u16 {
    const Sorter = struct {
        fn greaterThan(_: void, a: TopID, b: TopID) bool {
            return a.count > b.count;
        }

        fn lessThan(_: void, a: TopID, b: TopID) bool {
            return a.count < b.count;
        }
    };

    var found = false;
    for (tops) |*top| {
        if (new.index == top.index) {
            top.count = new.count;
            found = true;
            break;
        }
    }

    if (!found) {
        var newTops: [4]TopID = undefined;
        @memcpy(newTops[0..tops.len], tops);
        newTops[3] = new;
        std.mem.sort(TopID, &newTops, {}, Sorter.greaterThan);
        @memcpy(tops, newTops[0..tops.len]);
    } else {
        std.mem.sort(TopID, tops, {}, Sorter.greaterThan);
    }
    // std.debug.print("New threshold: {d}\n", .{tops[2].count});
    return tops[2].count;
}

pub fn main(init: std.process.Init) !u8 {
    const io = init.io;
    const allocator = init.gpa;
    // defer _ = allocator.deinit();

    const options = argParser.parseForCurrentProcess(Options, init, .print) catch return 1;
    defer options.deinit();

    inline for (std.meta.fields(@TypeOf(options.options))) | fld| {
        std.debug.print("\t{s} = {any}\n", .{
            fld.name,
            @field(options.options, fld.name),
        });
    }

    const inputPath = options.options.input.?;
    const input = try std.Io.Dir.cwd().readFileAlloc(
        io, 
        inputPath, 
        allocator, 
        .unlimited);
    defer allocator.free(input);
    var inputLines = std.mem.splitScalar(u8, input, '\n');

    // while (inputLines.next()) |line| {
    //     std.debug.print("{s}\n", .{line});
    // }

    // var idCount: [1000]u16 = undefined;
    // std.math.maxInt(T)
    var idCount = std.mem.zeroes([1000]u16);
    // var topThree: [3]TopID = undefined;
    var topThree: [3]TopID = @splat(.{});
    var threshold: u16 = 0;
    // var threshold: u16 = std.math.maxInt(u16);

    // while incrementing, maintain set of most frequent IDs
    while (inputLines.next()) |idString| {
        if (idString.len > 1) {
            const idVal = try std.fmt.parseInt(u16, idString, 10);
            idCount[idVal] += 1;
            const count = idCount[idVal];
            // std.debug.print("Input: {s}, parsed: {d}, count: {d}\n", .{idString, idVal, count});
            if (count > threshold) {
                std.debug.print("New top at threshold {d}\n", .{threshold});
                const newTop = TopID{
                    .index = idVal,
                    .count = count
                };
                threshold = juggle(newTop, &topThree);
            }
        }
    }

    for (topThree) |top| {
        std.debug.print("Top:\n\tIndex: {d}\n\tCount: {d}\n", .{top.index, top.count});
    }

    const solution = topThree[0].index * topThree[1].index * topThree[2].index;
    std.debug.print("Solution: {d}\n", .{solution});

    return 0;
}
