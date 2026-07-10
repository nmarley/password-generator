# Password Generator

A CLI tool that generates XKCD-style passphrases (correct horse battery
staple) by sampling whole words from the EFF large diceware wordlist.

## Note

I started this project to learn Zig. I stopped after reading Andrew
Kelley's post
[My Thoughts on the Bun Rust Rewrite](https://andrewkelley.me/post/my-thoughts-bun-rust-rewrite.html).
The tone put me off. Coming from Zig's creator and the head of the Zig
Software Foundation, it felt tasteless enough that I no longer wanted
to invest in the language. I rewrote the same tool in Rust:
[passphrase-generator](https://github.com/nmarley/passphrase-generator).

## Features

- Memorable passphrases built from real, common English words
- Lowercase letters and single spaces only (no numbers or special characters)
- Configurable word count (4 to 12) and number of passphrases
- Optional entropy readout in bits
- Cryptographically secure randomness via the operating system CSPRNG
- Built with Zig

## Installation

### Prerequisites

- Zig 0.16.0 or later

### Build

```bash
zig build
```

The binary will be available at `./zig-out/bin/password-generator`

## Usage

```bash
# Generate one passphrase (default: 5 words)
./zig-out/bin/password-generator

# Generate a 6-word passphrase
./zig-out/bin/password-generator --words 6

# Generate 5 passphrases
./zig-out/bin/password-generator --count 5

# Show entropy in bits alongside each passphrase
./zig-out/bin/password-generator --count 3 --entropy

# Show help
./zig-out/bin/password-generator --help
```

### Options

- `--words <N>` - Words per passphrase (min: 4, max: 12, default: 5)
- `--count <N>` - Number of passphrases to generate (default: 1)
- `--entropy` - Print bits of entropy for each passphrase
- `--help` - Show help message

## Examples

```bash
$ ./zig-out/bin/password-generator --count 5
emerald unsteady hardcore identical sarcasm
faucet visibly deskbound foothold endearing
amply brick regulate trifle earthworm
cavalier doormat capped revival contently
wildness canning laborer headband cubbyhole

$ ./zig-out/bin/password-generator --words 6 --entropy
nullify privatize heading upstream goldmine unwashed  (77.5 bits)
```

## How It Works

The generator draws words uniformly at random from the EFF large diceware
wordlist and joins them with single spaces. Each word is an independent
draw from the operating system's cryptographically secure random number
generator, so every position contributes the same amount of entropy.

The wordlist contains 7,772 words. (The published EFF list has 7,776
entries; the four hyphenated ones are omitted so every word is pure
lowercase a-z.) That gives roughly `log2(7772) = 12.92` bits of entropy
per word:

- 4 words: about 51.7 bits
- 5 words: about 64.6 bits
- 6 words: about 77.5 bits
- 7 words: about 90.5 bits

Words may repeat within a passphrase. This is intentional: it keeps each
position an independent uniform draw, which is what makes the entropy
math exact.

## Project Structure

The CLI entry point and argument parsing live in `src/main.zig`. The
passphrase generator logic lives in `src/root.zig`, exposed as a module
so it can be reused or tested independently. The wordlist is vendored as
a Zig source array in `src/wordlist.zig`, generated from the EFF large
diceware wordlist.

## Credits

Wordlist: the
[EFF large diceware wordlist](https://www.eff.org/files/2016/07/18/eff_large_wordlist.txt),
created by the Electronic Frontier Foundation and released under
Creative Commons (CC BY 3.0 US).

## License

This project is provided as-is for educational and personal use.
