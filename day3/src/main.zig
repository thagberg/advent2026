const std = @import("std");
const argParser = @import("args");
const file_util = @import("file-util");

const Options = struct {
    input: ?[] const u8 = null,
    verbose: bool = false,
    part: u8 = 1
};

const TreePair = struct {
    line: u16 = 0,
    start: u16 = 0,
    end: u16 = 0
};

fn findPairs() void {
    // how to find pairs with rotation?
    // 
    // could rotate the grid and then use the axis-aligned search on each rotation
    // a lot of data to rotate, and would need to do more iterations based on grid size
    // (calculate number of rotations based on grid size)
    //
    // or change the pair search:
    // for each tree, search every quadrant 4 direction for a pair
    // when looking to match squared pairs, do the same thing
}

fn findSquares(input: []const u8, allocator: std.mem.Allocator, _: bool) u16 {
    var squares: u16 = 0;

    // first pass:
    // go line by line (stop before last character?)
    // cache each pair of trees
    var line_pairs = std.AutoHashMap(u64, TreePair).init(allocator);
    defer line_pairs.deinit();
    var input_lines = std.mem.splitScalar(u8, input, '\n');

    var i: usize = 0;
    while(input_lines.next()) |line| : (i += 1) {
        var trees: std.ArrayList(usize) = .empty;
        defer trees.deinit(allocator);
        var j: usize = 0;
        var pair_count: u16 = 0;
        while (std.mem.findScalarPos(u8, line, j, '#')) |tree_index| {
            trees.append(allocator, tree_index) catch unreachable;
            j = tree_index + 1;
        }
        for (0..trees.items.len) |start_index| {
            const last_tree = trees.items[start_index];
            const search_index: usize = start_index + 1;
            for (search_index..trees.items.len) |k| {
                // line_pairs.
                const next_tree = trees.items[k];
                const tree_pair = TreePair{
                    .line = @intCast(i),
                    .start = @intCast(last_tree),
                    .end = @intCast(next_tree)
                };
                const pair_id: u64 = @as(u64, tree_pair.line) << 32 | @as(u64, tree_pair.start) << 16 | tree_pair.end;
                pair_count += 1;
                line_pairs.put(pair_id, tree_pair) catch unreachable;
            }
        }
    }

    // second pass:
    // iterate over each line's pairs
    // find distance between pair
    // look for a matching pair at line+distance
    var pair_iter = line_pairs.valueIterator();
    while (pair_iter.next()) |pair| {
        const start = pair.start;
        const end = pair.end;
        const distance = end - start;
        const search_key: u64 = @as(u64, (pair.line + distance)) << 32 | @as(u64, start) << 16 | end;
        if (line_pairs.contains(search_key)) {
            squares += 1;
        }
    }

    return squares;
}

pub fn main(init: std.process.Init) u8 {
    const io = init.io;
    const allocator = init.gpa;
    // defer _ = allocator.deinit();

    const options = argParser.parseForCurrentProcess(Options, init, .print) catch return 1;
    defer options.deinit();

    const inputPath = options.options.input.?;
    const input = file_util.getRawFromFile(
        inputPath,
        io,
        allocator
    );
    defer allocator.free(input);

    const squares = findSquares(input, allocator, options.options.part == 1);
    std.debug.print("Solution: {d}\n", .{squares});

    return 0;
}

test "part1_1square" {
    const input = 
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, true);

    try std.testing.expect(squares == 1);
}

test "part1_1square2" {
    const input = 
        \\.#..#
        \\.....
        \\.....
        \\.#..#
        \\.....    
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, true);

    try std.testing.expect(squares == 1);
}

test "part1_1square3" {
    const input = 
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, true);

    try std.testing.expect(squares == 1);
}

test "part1_2squares" {
    const input = 
        \\#...#
        \\.....
        \\..#.#
        \\.....
        \\#.#.#
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, true);
    std.debug.print("Squares found: {d}\n", .{squares});

    try std.testing.expect(squares == 2);
}

test "part1_2squares2" {
    const input = 
        \\#...#
        \\.....
        \\..#.#
        \\.....
        \\#.#.#
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, true);
    std.debug.print("Squares found: {d}\n", .{squares});

    try std.testing.expect(squares == 2);
}

test "part1_2squares3" {
    const input = 
        \\#...#..
        \\.......
        \\..#...#
        \\.......
        \\#...#..
        \\.......
        \\..#...#
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, true);
    std.debug.print("Squares found: {d}\n", .{squares});

    try std.testing.expect(squares == 2);
}

test "part1_5squares" {
    const input = 
        \\#.#.#
        \\.....
        \\#.#.#
        \\.....
        \\#.#.#
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, true);
    std.debug.print("Squares found: {d}\n", .{squares});

    try std.testing.expect(squares == 5);
}

test "part1_30squares" {
    const input = 
        \\#####
        \\#####
        \\#####
        \\#####
        \\#####
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, true);
    std.debug.print("Squares found: {d}\n", .{squares});

    try std.testing.expect(squares == 30);
}

test "part2_1square_rotated" {
    const input = 
        \\.#...
        \\....#
        \\.....
        \\#....
        \\...#.
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, false);
    std.debug.print("Squares found: {d}\n", .{squares});

    try std.testing.expect(squares == 1);
}
