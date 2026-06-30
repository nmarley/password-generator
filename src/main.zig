const std = @import("std");
const pg = @import("password_generator");
const Generator = pg.Generator;

const min_words: usize = 4;
const max_words: usize = 12;
const default_words: usize = 5;

const Args = struct {
    words: usize = default_words,
    count: usize = 1,
    entropy: bool = false,
    help: bool = false,
};

fn printUsage(writer: *std.Io.Writer) !void {
    try writer.writeAll(
        \\Usage: password-generator [OPTIONS]
        \\
        \\Generate XKCD-style passphrases from the EFF diceware wordlist.
        \\
        \\Options:
        \\  --words <N>   Words per passphrase (min: 4, max: 12, default: 5)
        \\  --count <N>   Number of passphrases to generate (default: 1)
        \\  --entropy     Print bits of entropy for each passphrase
        \\  --help        Show this help message
        \\
        \\Examples:
        \\  password-generator
        \\  password-generator --words 6
        \\  password-generator --count 5 --entropy
        \\
    );
    try writer.flush();
}

fn parseArgs(init: std.process.Init) !Args {
    var args = Args{};
    var arg_it = init.minimal.args.iterate();

    _ = arg_it.skip();

    while (arg_it.next()) |arg| {
        if (std.mem.eql(u8, arg, "--help")) {
            args.help = true;
        } else if (std.mem.eql(u8, arg, "--entropy")) {
            args.entropy = true;
        } else if (std.mem.eql(u8, arg, "--words")) {
            const value = arg_it.next() orelse return error.MissingValue;
            args.words = try std.fmt.parseInt(usize, value, 10);
            if (args.words < min_words or args.words > max_words) {
                return error.WordsOutOfRange;
            }
        } else if (std.mem.eql(u8, arg, "--count")) {
            const value = arg_it.next() orelse return error.MissingValue;
            args.count = try std.fmt.parseInt(usize, value, 10);
            if (args.count == 0) return error.InvalidCount;
        } else {
            std.debug.print("Unknown argument: {s}\n", .{arg});
            return error.UnknownArgument;
        }
    }

    return args;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;

    var stdout_buf: [4096]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writer(init.io, &stdout_buf);
    const stdout = &stdout_writer.interface;

    var stderr_buf: [4096]u8 = undefined;
    var stderr_writer = std.Io.File.stderr().writer(init.io, &stderr_buf);
    const stderr = &stderr_writer.interface;

    const args = parseArgs(init) catch |err| {
        switch (err) {
            error.MissingValue => try stderr.writeAll("Error: Missing value for argument\n\n"),
            error.InvalidCount => try stderr.writeAll("Error: Count must be greater than 0\n\n"),
            error.WordsOutOfRange => try stderr.writeAll("Error: Words must be between 4 and 12\n\n"),
            error.UnknownArgument => try stderr.writeAll("\n"),
            else => try stderr.print("Error: {}\n\n", .{err}),
        }
        try stderr.flush();
        try printUsage(stderr);
        std.process.exit(1);
    };

    if (args.help) {
        try printUsage(stdout);
        return;
    }

    var rng_source: std.Random.IoSource = .{ .io = init.io };
    var generator = Generator.init(allocator, rng_source.interface());

    var i: usize = 0;
    while (i < args.count) : (i += 1) {
        const phrase = try generator.generate(args.words);
        defer allocator.free(phrase);

        if (args.entropy) {
            try stdout.print("{s}  ({d:.1} bits)\n", .{ phrase, pg.entropyBits(args.words) });
        } else {
            try stdout.print("{s}\n", .{phrase});
        }
        try stdout.flush();
    }
}
