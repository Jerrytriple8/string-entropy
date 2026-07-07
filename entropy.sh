#!/usr/bin/env bash
# string-entropy — Shannon entropy calculator
# Pure bash, zero dependencies

set -euo pipefail

VERSION="1.0.0"

usage() {
    cat <<EOF
string-entropy v${VERSION}

Usage: entropy [OPTIONS] [STRING...]
       echo "data" | entropy [OPTIONS]

Calculate Shannon entropy of strings and files.

Options:
  -f, --file FILE       Calculate entropy of file contents
  -l, --lines FILE      Per-line entropy analysis
  -v, --verbose         Show character frequency distribution
  -b, --bits            Show total bits of entropy (not per-character)
  -n, --normalize       Normalize to 0-100 scale
  -h, --help            Show this help
  --version             Show version

Examples:
  entropy "hello world"
  entropy -f /bin/ls
  entropy -l data.txt
  echo "test" | entropy -v
EOF
}

calc_entropy() {
    local input="$1"
    local label="${2:-}"

    if [[ -z "$input" ]]; then
        echo "0.000"
        return
    fi

    local len=${#input}
    if [[ "$len" -eq 0 ]]; then
        echo "0.000"
        return
    fi

    # Count character frequencies using associative array
    declare -A freq
    for (( i=0; i<len; i++ )); do
        local c="${input:$i:1}"
        freq["$c"]=$(( ${freq["$c"]:-0} + 1 ))
    done

    # Calculate Shannon entropy
    local entropy=0
    local verbose_output=""

    for c in "${!freq[@]}"; do
        local count=${freq["$c"]}
        local p=$(echo "scale=10; $count / $len" | bc -l 2>/dev/null || echo "0")
        if (( $(echo "$p > 0" | bc -l) )); then
            local contrib=$(echo "scale=10; -1 * $p * l($p) / l(2)" | bc -l 2>/dev/null || echo "0")
            entropy=$(echo "scale=10; $entropy + $contrib" | bc -l 2>/dev/null || echo "0")
        fi

        if [[ "$VERBOSE" == "true" ]]; then
            local pct=$(echo "scale=1; $count * 100 / $len" | bc -l 2>/dev/null || echo "0")
            # Represent special chars
            local display="$c"
            case "$c" in
                " ") display="<SPC>" ;;
                $'\n') display="<NL>" ;;
                $'\t') display="<TAB>" ;;
                $'\r') display="<CR>" ;;
            esac
            verbose_output+="  ${display}: ${count} (${pct}%)\n"
        fi
    done

    # Output
    if [[ -n "$label" ]]; then
        printf "%s: " "$label"
    fi

    if [[ "$BITS" == "true" ]]; then
        local total_bits=$(echo "scale=3; $entropy * $len" | bc -l 2>/dev/null || echo "0")
        printf "%.3f bits (%.3f per char)\n" "$total_bits" "$entropy"
    elif [[ "$NORMALIZE" == "true" ]]; then
        # Normalize: max entropy for byte data is 8 bits
        local normalized=$(echo "scale=1; $entropy * 100 / 8" | bc -l 2>/dev/null || echo "0")
        printf "%.1f/100 (entropy: %.3f)\n" "$normalized" "$entropy"
    else
        printf "%.3f\n" "$entropy"
    fi

    if [[ "$VERBOSE" == "true" && -n "$verbose_output" ]]; then
        echo "--- Character Distribution ---"
        echo -e "$verbose_output" | sort
    fi
}

calc_file_entropy() {
    local file="$1"

    if [[ ! -f "$file" ]]; then
        echo "Error: file not found: $file" >&2
        return 1
    fi

    local size=$(stat -c%s "$file" 2>/dev/null || stat -f%z "$file" 2>/dev/null || echo "0")
    if [[ "$size" -eq 0 ]]; then
        echo "0.000"
        return
    fi

    # Use od to get byte values and count frequencies
    declare -A freq
    while IFS= read -r byte; do
        byte=$(echo "$byte" | tr -d '[:space:]')
        [[ -z "$byte" ]] && continue
        freq["$byte"]=$(( ${freq["$byte"]:-0} + 1 ))
    done < <(od -An -tu1 "$file" | tr ' ' '\n')

    local entropy=0
    for byte in "${!freq[@]}"; do
        local count=${freq["$byte"]}
        local p=$(echo "scale=10; $count / $size" | bc -l 2>/dev/null || echo "0")
        if (( $(echo "$p > 0" | bc -l) )); then
            local contrib=$(echo "scale=10; -1 * $p * l($p) / l(2)" | bc -l 2>/dev/null || echo "0")
            entropy=$(echo "scale=10; $entropy + $contrib" | bc -l 2>/dev/null || echo "0")
        fi
    done

    if [[ "$BITS" == "true" ]]; then
        local total_bits=$(echo "scale=3; $entropy * $size" | bc -l 2>/dev/null || echo "0")
        printf "%s: %.3f bits (%.3f per byte, %d bytes)\n" "$file" "$total_bits" "$entropy" "$size"
    elif [[ "$NORMALIZE" == "true" ]]; then
        local normalized=$(echo "scale=1; $entropy * 100 / 8" | bc -l 2>/dev/null || echo "0")
        printf "%s: %.1f/100 (entropy: %.3f, %d bytes)\n" "$file" "$normalized" "$entropy" "$size"
    else
        printf "%s: %.3f\n" "$file" "$entropy"
    fi
}

calc_lines_entropy() {
    local file="$1"

    if [[ ! -f "$file" ]]; then
        echo "Error: file not found: $file" >&2
        return 1
    fi

    local lineno=0
    while IFS= read -r line || [[ -n "$line" ]]; do
        lineno=$((lineno + 1))
        calc_entropy "$line" "L${lineno}"
    done < "$file"
}

# Parse options
VERBOSE=false
BITS=false
NORMALIZE=false
MODE="string"
TARGETS=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        -f|--file)
            MODE="file"
            TARGETS+=("$2")
            shift 2
            ;;
        -l|--lines)
            MODE="lines"
            TARGETS+=("$2")
            shift 2
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -b|--bits)
            BITS=true
            shift
            ;;
        -n|--normalize)
            NORMALIZE=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        --version)
            echo "string-entropy v${VERSION}"
            exit 0
            ;;
        -*)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
        *)
            TARGETS+=("$1")
            shift
            ;;
    esac
done

# Handle stdin if no targets
if [[ ${#TARGETS[@]} -eq 0 ]]; then
    if [[ -t 0 ]]; then
        echo "Error: no input provided. Pass a string, use -f FILE, or pipe data." >&2
        usage >&2
        exit 1
    fi
    INPUT=$(cat)
    calc_entropy "$INPUT"
    exit 0
fi

# Process targets
for target in "${TARGETS[@]}"; do
    case "$MODE" in
        string) calc_entropy "$target" ;;
        file)   calc_file_entropy "$target" ;;
        lines)  calc_lines_entropy "$target" ;;
    esac
done