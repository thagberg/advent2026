const std = @import("std");

const TreePair = struct {
    line: u16 = 0,
    start: u16 = 0,
    end: u16 = 0
};

pub fn main(_: std.process.Init) u8 {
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

    var squares: u16 = 0;

    // first pass:
    // go line by line (stop before last character?)
    // cache each pair of trees
    // const num_lines = std.mem.count(u8, input, '\n');
    // const num_lines: u16 = 5;
    // const line_width: u16 = 5;
    var line_pairs = std.AutoHashMap(u64, TreePair).init(allocator);
    defer line_pairs.deinit();
    var input_lines = std.mem.splitScalar(u8, input, '\n');
    // for (input_lines, 0..) |line, i| {
    var i: usize = 0;
    while(input_lines.next()) |line| {
        var trees: std.ArrayList(usize) = .empty;
        defer trees.deinit(allocator);
        var j: usize = 0;
        while (std.mem.findScalarPos(u8, line, j, '#')) |tree_index| {
            try trees.append(allocator, tree_index);
            j = tree_index + 1;
        }
        if (trees.items.len > 1) {
            var last_tree = trees.items[0];
            const search_index: usize = 1;
            for (search_index..trees.items.len) |k| {
                // line_pairs.
                const next_tree = trees.items[k];
                const tree_pair = TreePair{
                    .line = @intCast(i),
                    .start = @intCast(last_tree),
                    .end = @intCast(next_tree)
                };
                const pair_id = tree_pair.line << 8 | tree_pair.start << 4 | tree_pair.end;
                try line_pairs.put(pair_id, tree_pair);
                last_tree = next_tree;
            }
        }
        i += 1;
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
        const search_key = (pair.line + distance) << 8 | start << 4 | end;
        if (line_pairs.contains(search_key)) {
            squares += 1;
        }
    }
    

    try std.testing.expect(squares == 1);
}
