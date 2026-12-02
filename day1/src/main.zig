const std = @import("std");
const argParser = @import("args");
const file_util = @import("file-util");

const AtomicU16 = std.atomic.Value(u16);

const Options = struct {
    input: ?[] const u8 = null,
    verbose: bool = false,
    part: u8 = 1
};

const TopID = struct {
    index: u32 = 0,
    count: u16 = 0
};

const Sorter = struct {
    fn greaterThan(_: void, a: TopID, b: TopID) bool {
        return a.count > b.count;
    }

    fn lessThan(_: void, a: TopID, b: TopID) bool {
        return a.count < b.count;
    }
};

fn juggle(new: TopID, tops: *[3]TopID, comptime sorter: fn(void, TopID, TopID) bool) u16 {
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
        std.mem.sort(TopID, &newTops, {}, sorter);
        @memcpy(tops, newTops[0..tops.len]);
    } else {
        std.mem.sort(TopID, tops, {}, sorter);
    }
    return tops[2].count;
}

fn getCounts(raw: []u8, counts: []AtomicU16) void {
    var input_lines = std.mem.splitScalar(u8, raw, '\n');
    while (input_lines.next()) |idString| {
        if (idString.len > 1) {
            const idVal = std.fmt.parseInt(u16, idString, 10) catch unreachable;
            // counts[idVal] += 1;
            _ = counts[idVal].fetchAdd(1, .monotonic);
        }
    }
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
    const input = file_util.getRawFromFile(
        inputPath,
        io,
        allocator
    );
    defer allocator.free(input);

    // defer allocator.free(inputLines.raw);

    // var idCount = std.mem.zeroes([1000]u16);
    // var idCount: [1000]std.atomic.Value(u16) = undefined;
    var idCount = std.mem.zeroes([1000]AtomicU16);
    // var topThree: [3]TopID = undefined;
    var topThree: [3]TopID = undefined;
    // var topThree: [3]TopID = @splat(.{});
    if (options.options.part == 1) {
        topThree = @splat(.{});
    } else {
        topThree = @splat(.{
            .index = std.math.maxInt(u32),
            .count = std.math.maxInt(u16)
        });
    }
    var threshold: u16 = if (options.options.part == 1) 0 else std.math.maxInt(u16);

    // const thread = try std.Thread.spawn
    // for part 2 we need to find the 3 least-common IDs.
    // That likely can't be done in a single pass without a lot of extra complexity
    // Do it in 2 passes instead:
    //      Pass1: iterate over the input and make ID counts
    //      Pass2: iterate over IDs and find the 3 least common
    var threads: [8]std.Thread = undefined;
    std.debug.print("Input length: {d}\n", .{input.len});
    std.debug.print("Span length: {d}\n", .{input.len / 8});
    for (&threads, 0..) |*t, i| {
        const span_length = input.len / 8;
        const start = span_length * i;
        const end = @min(start + span_length - 1, input.len);
        std.debug.print("Span: {d}-{d}\n", .{start, end});
        if (start <= input.len) {
            std.debug.print("\tWorking...\n", .{});
            t.* = try std.Thread.spawn(.{}, getCounts, .{input[start..end], &idCount});
        }
    }
    for (threads) |t| {
        t.join();
    }

    for (idCount, 0..) |atomic_count, id| {
        const count = atomic_count.load(.monotonic);
        const threshold_met = if (options.options.part == 1) count > threshold else count > 0 and count < threshold;
        if (threshold_met) {
            const newTop = TopID{
                .index = @intCast(id),
                .count = count
            };
            if (options.options.part == 1) {
                threshold = juggle(newTop, &topThree, Sorter.greaterThan);
            } else {
                threshold = juggle(newTop, &topThree, Sorter.lessThan);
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
