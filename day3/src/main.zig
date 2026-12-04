const std = @import("std");
const argParser = @import("args");
const file_util = @import("file-util");

const Options = struct {
    input: ?[] const u8 = null,
    verbose: bool = false,
    part: u8 = 1
};

fn calculate_tree_hash(x: u32, y: u32) u32 {
    return y << 16 | x;
}

const Tree = struct {
    x: u16 = 0,
    y: u16 = 0,

    pub fn hash(self: Tree) u32 {
        return calculate_tree_hash(@as(u32, self.x), @as(u32, self.y));
    }
};

fn calculate_pair_hash(start: Tree, end: Tree) u64 {
    return @as(u64, start.hash()) << 32 | end.hash();
}

const TreePair = struct {
    start: Tree = .{},
    end: Tree = .{},

    pub fn hash(self: TreePair) u64 {
        return calculate_pair_hash(self.start, self.end);
    }
};

const TreeMap = std.AutoHashMap(u32, Tree);
const PairMap = std.AutoHashMap(u64, TreePair);

fn findPairs(trees: *TreeMap, grid_size: u16, allocator: std.mem.Allocator, part_1: bool) PairMap {
    // how to find pairs with rotation?
    // 
    // could rotate the grid and then use the axis-aligned search on each rotation
    // a lot of data to rotate, and would need to do more iterations based on grid size
    // (calculate number of rotations based on grid size)
    //
    // or change the pair search:
    // for each tree, search every quadrant 4 direction for a pair
    // when looking to match squared pairs, do the same thing
    std.debug.print("Grid size: {d}\n", .{grid_size});

    var pairs = PairMap.init(allocator);

    var tree_iter = trees.valueIterator();
    while (tree_iter.next()) |start_tree| {
        const start_y = start_tree.y;
        const start_x = start_tree.x+1;

        const y_search = if (part_1) start_y+1 else grid_size;
        for (start_y..y_search) |search_y| {
            for (start_x..grid_size) |search_x| {
                const my_key = start_tree.hash();
                const search_key = calculate_tree_hash(@as(u32, @intCast(search_x)), @as(u32, @intCast(search_y)));
                if (my_key == search_key) {
                    continue;
                }
                if (trees.get(search_key)) |found_tree| {
                    const new_pair = TreePair{
                        .start = start_tree.*,
                        .end = found_tree
                    };
                    pairs.put(new_pair.hash(), new_pair) catch unreachable;
                }
            }
        }
    }

    return pairs;
}

fn findSquares(input: []const u8, allocator: std.mem.Allocator, part_1: bool) u16 {
    var squares: u16 = 0;

    var tree_map = TreeMap.init(allocator);
    defer tree_map.deinit();
    var input_lines = std.mem.splitScalar(u8, input, '\n');

    var i: usize = 0;
    while(input_lines.next()) |line| : (i += 1) {
        var j: usize = 0;
        while (std.mem.findScalarPos(u8, line, j, '#')) |tree_index| {
            const new_tree = Tree{
                .x = @as(u16, @intCast(tree_index)),
                .y = @as(u16, @intCast(i))
            };
            tree_map.put(new_tree.hash(), new_tree) catch unreachable;
            j = tree_index + 1;
        }
    }

    var pairs = findPairs(&tree_map, @as(u16, @intCast(i)), allocator, part_1);
    defer pairs.deinit();

    var pair_iter = pairs.valueIterator();
    while (pair_iter.next()) |pair| {
        const start = pair.start;
        const end = pair.end;
        const d_x = end.x - start.x;
        const d_y = end.y - start.y;

        // second pair should start at:
        // (start.x - d_y, start.y + d_x)
        if (start.x < d_y) {
            // would go beyond left bound
            continue;
        }
        if (end.y + d_x > i) {
            // would go beyond lower bound
            continue;
        }
        const search_start = Tree{
            .x = start.x - d_y,
            .y = start.y + d_x
        };
        const search_end = Tree{
            .x = end.x - d_y,
            .y = end.y + d_x
        };
        const search_hash = calculate_pair_hash(search_start, search_end);
        if (pairs.contains(search_hash)) {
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

test "part2_6squares" {
    const input = 
        \\..#....
        \\....#..
        \\.#....#
        \\...#...
        \\#....#.
        \\..#....
        \\....#..
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, false);
    std.debug.print("Squares found: {d}\n", .{squares});

    try std.testing.expect(squares == 6);
}

test "part2_5squares" {
    const input = 
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ;

    const allocator = std.testing.allocator;

    const squares = findSquares(input, allocator, false);
    std.debug.print("Squares found: {d}\n", .{squares});

    try std.testing.expect(squares == 5);
}
