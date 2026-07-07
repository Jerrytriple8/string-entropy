# string-entropy

Calculate [Shannon entropy](https://en.wikipedia.org/wiki/Entropy_(information_theory)) of strings and files. Pure bash, zero dependencies.

## What is Shannon Entropy?

Measures randomness/unpredictability in data. Higher entropy = more random.

| Entropy Range | Meaning |
|---|---|
| 0.0 - 2.0 | Very low (English text, structured data) |
| 2.0 - 4.0 | Low-moderate (mixed content) |
| 4.0 - 6.0 | Moderate (diverse character sets) |
| 6.0 - 8.0 | High (compressed/encoded data) |
| 8.0 | Maximum (perfectly random bytes) |

## Install

```bash
git clone https://github.com/Jerrytriple8/string-entropy.git
cd string-entropy
chmod +x entropy.sh
sudo ln -s $(pwd)/entropy.sh /usr/local/bin/entropy
```

## Usage

```bash
# String entropy
entropy "hello world"
# → 2.845

# From stdin
echo "password123" | entropy
# → 2.866

# File entropy
entropy -f /bin/ls
# → 5.923

# Per-line analysis
entropy -l file.txt

# Verbose (show character distribution)
entropy -v "test string"

# Bits of entropy (not per-character)
entropy -b "longer string here"

# Compare multiple strings
entropy "foo" "bar" "baz"
```

## Use Cases

- **Password strength**: Higher entropy = harder to guess
- **Malware analysis**: Packed/encrypted sections have high entropy
- **Data classification**: Detect encrypted vs plaintext files
- **Compression estimation**: Low entropy compresses well
- **Randomness testing**: Validate RNG output

## Examples

```bash
# Check if a file might be encrypted
entropy -f suspicious_file.dat
# → 7.998  ← almost max, likely encrypted/compressed

# Compare password strengths
entropy "password" "P@ssw0rd!" "x7$kL9#mQ2&"
# → 2.408  3.000  3.584

# Find high-entropy lines in a log
entropy -l access.log | sort -t: -k2 -rn | head
```

## License

MIT