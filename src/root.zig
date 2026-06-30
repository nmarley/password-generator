const std = @import("std");
const wordlist = @import("wordlist.zig");

/// Generates XKCD-style passphrases by sampling whole words from the EFF
/// large diceware wordlist and joining them with single spaces.
pub const Generator = struct {
    allocator: std.mem.Allocator,
    rng: std.Random,

    pub fn init(allocator: std.mem.Allocator, rng: std.Random) Generator {
        return .{ .allocator = allocator, .rng = rng };
    }

    /// Generate a passphrase of `word_count` words joined by single spaces.
    /// Caller owns the returned slice and must free it with the same
    /// allocator. Words are sampled independently and may repeat, which
    /// keeps the entropy per word exactly `log2(words.len)`.
    pub fn generate(self: *Generator, word_count: usize) ![]u8 {
        if (word_count == 0) return error.TooFewWords;

        var result: std.ArrayList(u8) = .empty;
        errdefer result.deinit(self.allocator);

        var i: usize = 0;
        while (i < word_count) : (i += 1) {
            if (i != 0) try result.append(self.allocator, ' ');
            const idx = self.rng.intRangeLessThan(usize, 0, wordlist.words.len);
            try result.appendSlice(self.allocator, wordlist.words[idx]);
        }

        return result.toOwnedSlice(self.allocator);
    }
};

/// Bits of entropy for a passphrase of `word_count` independently sampled
/// words drawn uniformly from the wordlist.
pub fn entropyBits(word_count: usize) f64 {
    const per_word = std.math.log2(@as(f64, @floatFromInt(wordlist.words.len)));
    return per_word * @as(f64, @floatFromInt(word_count));
}

/// Number of words available in the underlying wordlist.
pub fn wordCount() usize {
    return wordlist.words.len;
}

const testing = std.testing;

test "wordlist is non-empty and all lowercase ascii" {
    try testing.expect(wordlist.words.len > 0);
    for (wordlist.words) |word| {
        try testing.expect(word.len > 0);
        for (word) |c| {
            try testing.expect(c >= 'a' and c <= 'z');
        }
    }
}

test "generate produces the requested number of words" {
    var prng = std.Random.DefaultPrng.init(0x1234567890abcdef);
    var gen = Generator.init(testing.allocator, prng.random());

    const phrase = try gen.generate(5);
    defer testing.allocator.free(phrase);

    var spaces: usize = 0;
    for (phrase) |c| {
        if (c == ' ') spaces += 1;
    }
    try testing.expectEqual(@as(usize, 4), spaces);
}

test "generate output is only lowercase letters and single spaces" {
    var prng = std.Random.DefaultPrng.init(0xdeadbeefcafef00d);
    var gen = Generator.init(testing.allocator, prng.random());

    const phrase = try gen.generate(7);
    defer testing.allocator.free(phrase);

    try testing.expect(phrase.len > 0);
    try testing.expect(phrase[0] != ' ');
    try testing.expect(phrase[phrase.len - 1] != ' ');

    var prev_space = false;
    for (phrase) |c| {
        const is_space = c == ' ';
        try testing.expect(is_space or (c >= 'a' and c <= 'z'));
        try testing.expect(!(is_space and prev_space));
        prev_space = is_space;
    }
}

test "generate with one word has no spaces" {
    var prng = std.Random.DefaultPrng.init(42);
    var gen = Generator.init(testing.allocator, prng.random());

    const phrase = try gen.generate(1);
    defer testing.allocator.free(phrase);

    for (phrase) |c| {
        try testing.expect(c != ' ');
    }
}

test "generate rejects zero words" {
    var prng = std.Random.DefaultPrng.init(7);
    var gen = Generator.init(testing.allocator, prng.random());

    try testing.expectError(error.TooFewWords, gen.generate(0));
}

test "entropy bits scale with word count" {
    const one = entropyBits(1);
    try testing.expect(one > 12.9 and one < 13.0);
    try testing.expectApproxEqAbs(entropyBits(5), one * 5.0, 1e-9);
}
