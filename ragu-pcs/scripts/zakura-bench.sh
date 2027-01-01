#!/usr/bin/env bash
# Hinoki's benchmarks in the Zakura repository: the tables of estimates/zakura-bench.tsv,
# estimates/zakura-ijs-with-bonsai-lite-bench.tsv, estimates/zakura-layout-bench.tsv, and
# estimates/zakura-synthesis.tsv. A run has one worker. It is a warm-up proof and then SAMPLES measured proofs, each of which is
# verified.
#
#   zakura-bench.sh build CLONE
#   zakura-bench.sh run CLONE DIRECTORY ROUND SET forward|reverse SAMPLES
#   zakura-bench.sh table DIRECTORY > TABLE
#   zakura-bench.sh synthesis-table DIRECTORY > TABLE
#
# CLONE is as for zakura-sizes.sh. `build` compiles the benchmark of each variant, and the
# tests of the repository's own variant, under CLONE/target/bench-VARIANT. The sizes flag is
# not set here. So the variant blake2s-32 is the repository's own circuits, and its keys are
# checked against the digests that the repository pins.
#
# There are four sets of benchmarks. `hashes` proves each statement with the prover's hash and
# the statements' trees as BLAKE2s and as BLAKE3, and the join-splits also with a tree of 30
# levels. `ijs-with-bonsai-lite` proves the IronwoodJoinSplit with Bonsai Lite auth, which
# the repository calls its payment statement, beside the plain IronwoodJoinSplit of its
# size. Both are at 2 and at 5 notes, with the repository's own hash and depth.
#
# A third set, `seven-notes`, proves the same two statements at 7 notes, which is the largest
# size with Bonsai Lite auth that fits a layout of 2^17 words. The repository compiles only 2
# and 5 notes without the sizes flag, so this set takes the binaries of
# `zakura-sizes.sh build CLONE blake2s-32`. Its rounds go in the directory of
# `ijs-with-bonsai-lite`, and that set's table then has all three sizes.
#
# A fourth set, `layout-up`, measures what a layout costs by itself. It proves each statement
# of 2 notes at its own layout of 2^16 words and at layouts of 2^17 and 2^18. At the first
# two it also proves each under the other statement's opening profile, which differs in its
# second fold. A benchmark of this set has a fourth word, the least layout as a logarithm,
# and may have a fifth, the profile. All its runs are of the binaries of
# `zakura-sizes.sh build CLONE blake2s-32`. Its table is estimates/zakura-layout-bench.tsv.
#
# A fifth set, `synthesis`, times synthesis apart from proving. It proves each statement that
# the other sets time with the repository's own hash and depth, with the prover's trace on.
# The trace has a line before a proof's synthesis and one after it, each with the time of
# day, in the run's error output. `synthesis-table` gives each statement's synthesis time
# from those lines, as estimates/zakura-synthesis.tsv. A traced proof's own time is in that
# table only to be set beside the untraced one.
#
# `run` takes every benchmark of a set once, in the listed order or in reverse, with its
# output in DIRECTORY/ROUND/LABEL.out. Rounds in alternating order interleave the benchmarks,
# so that a drift of the machine falls on all of them. Keep each set's rounds in a directory
# of their own. `table` gives each benchmark's mean, standard error, and median over all the
# rounds in DIRECTORY. Run on an idle machine, on mains power.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)

variants=(blake2s-32 blake2s-30 blake3-32 blake3-30)
tests=pq_shielded::ironwood_joinsplit::proof::payment::tests
# A benchmark is a statement, its number of notes, and a variant.
hashes=(
    "join-split 2 blake2s-32"
    "join-split 2 blake2s-30"
    "join-split 2 blake3-32"
    "join-split 2 blake3-30"
    "join-split 5 blake2s-32"
    "join-split 5 blake2s-30"
    "join-split 5 blake3-32"
    "join-split 5 blake3-30"
    "orchard-recovery 2 blake2s-32"
    "orchard-recovery 2 blake3-32"
    "sapling-recovery 2 blake2s-32"
    "sapling-recovery 2 blake3-32"
)
with_bonsai_lite=(
    "ijs-with-bonsai-lite 2 blake2s-32"
    "ijs-with-bonsai-lite 5 blake2s-32"
    "join-split 2 blake2s-32"
    "join-split 5 blake2s-32"
)
seven_notes=(
    "ijs-with-bonsai-lite 7 blake2s-32"
    "join-split 7 blake2s-32"
)
synthesis=(
    "join-split 2 blake2s-32"
    "join-split 5 blake2s-32"
    "join-split 7 blake2s-32"
    "ijs-with-bonsai-lite 2 blake2s-32"
    "ijs-with-bonsai-lite 5 blake2s-32"
    "ijs-with-bonsai-lite 7 blake2s-32"
    "orchard-recovery 2 blake2s-32"
    "sapling-recovery 2 blake2s-32"
)
layout_up=(
    "join-split 2 blake2s-32 16"
    "join-split 2 blake2s-32 17"
    "join-split 2 blake2s-32 18"
    "join-split 2 blake2s-32 16 6-8~14-10,4,18"
    "join-split 2 blake2s-32 17 6-8~14-10,4,18"
    "ijs-with-bonsai-lite 2 blake2s-32 16"
    "ijs-with-bonsai-lite 2 blake2s-32 17"
    "ijs-with-bonsai-lite 2 blake2s-32 18"
    "ijs-with-bonsai-lite 2 blake2s-32 16 6-8~14-10,3,18"
    "ijs-with-bonsai-lite 2 blake2s-32 17 6-8~14-10,3,18"
)

# sized_rows STATEMENT NOTES: the domain size of the Halo 2 side that a binary of the sizes
# flag is given. At 2 notes it is the repository's own for the statement. At 7 notes it is
# the least that has rows enough, as `zakura-sizes.sh count` finds it.
sized_rows() {
    case "$1 $2" in
    "join-split 2") echo 16 ;;
    "ijs-with-bonsai-lite 2") echo 13 ;;
    *" 7") echo 15 ;;
    *) return 2 ;;
    esac
}

flags() {
    local flags=''
    case $1 in
    blake3-*) flags+=' --cfg hinoki_hash="blake3"' ;;
    esac
    case $1 in
    *-30) flags+=' --cfg ironwood_tree_depth="30"' ;;
    esac
    printf '%s' "$flags"
}

# compile VARIANT NAME ARGUMENTS...: compile a benchmark or a test binary of zakura-orchard,
# and copy it to target/bench-VARIANT/NAME.
compile() {
    local variant=$1 name=$2 target=target/bench-$1 binary
    shift 2
    binary=$(RUSTFLAGS=$(flags "$variant") cargo +1.97.1 "$@" --locked -p zakura-orchard \
        --features recovery-circuit --no-run --target-dir "$target" --message-format=json |
        python -c '
import json
import sys

binary = None
for line in sys.stdin:
    try:
        message = json.loads(line)
    except ValueError:
        continue
    if message.get("reason") == "compiler-message":
        sys.stderr.write(message["message"].get("rendered") or "")
    elif message.get("reason") == "compiler-artifact" and message["profile"]["test"]:
        binary = message.get("executable") or binary
print(binary or "")
') || return 1
    if [ -z "$binary" ]; then
        echo "$variant: $name did not compile" >&2
        return 1
    fi
    cp "$binary" "$target/$name"
}

# bench STATEMENT NOTES VARIANT [LEAST [PROFILE]]: one run, to standard output.
bench() {
    local statement=$1 notes=$2 target=$clone/target/bench-$3 least=${4:-} profile=${5:-}
    local name rows
    local settings=(RAYON_NUM_THREADS=1 HINOKI_MASKED_FP64_SAMPLES="$samples")
    # Only the sizes flag compiles 7 notes or takes a least layout.
    if [ "$notes" = 7 ] || [ -n "$least" ]; then
        target=$clone/target/sizes-$3
        rows=$(sized_rows "$statement" "$notes") || return 2
        settings+=(IRONWOOD_ROW_LOG="$rows")
    fi
    if [ -n "$least" ]; then
        settings+=(HINOKI_MIN_PACKED_LOG="$least")
    fi
    if [ -n "$profile" ]; then
        settings+=(IRONWOOD_PROFILE="$profile")
    fi
    if [ -n "$trace" ]; then
        settings+=(HALO2_FULL_BITZ_TRACE=1)
    fi
    case $statement in
    ijs-with-bonsai-lite)
        case $notes in
        2) name=payment_bench_of_two_notes ;;
        5) name=payment_bench_of_five_notes ;;
        7) name=payment_bench_of_size_7 ;;
        *) return 2 ;;
        esac
        env "${settings[@]}" caffeinate -i -s "$target/payment-tests" --ignored --nocapture \
            --test-threads=1 --exact "$tests::$name"
        ;;
    join-split)
        env "${settings[@]}" RECOVERY_NOTES="$notes" caffeinate -i -s "$target/circuit" --recovery
        ;;
    *)
        env "${settings[@]}" caffeinate -i -s "$target/circuit" "--$statement"
        ;;
    esac
}

mode=${1:-}
case "$mode" in
build)
    clone=$(cd "$2" && pwd)
    cd "$clone" || exit 1
    for variant in "${variants[@]}"; do
        compile "$variant" circuit bench --bench circuit || exit 1
        echo "$variant: built" >&2
    done
    compile blake2s-32 payment-tests test --release --lib || exit 1
    ;;
run)
    clone=$(cd "$2" && pwd)
    mkdir -p "$3/$4"
    directory=$(cd "$3/$4" && pwd)
    trace=''
    case $5 in
    hashes) benchmarks=("${hashes[@]}") ;;
    ijs-with-bonsai-lite) benchmarks=("${with_bonsai_lite[@]}") ;;
    seven-notes) benchmarks=("${seven_notes[@]}") ;;
    layout-up) benchmarks=("${layout_up[@]}") ;;
    synthesis)
        benchmarks=("${synthesis[@]}")
        trace=1
        ;;
    *)
        echo "a set is hashes, ijs-with-bonsai-lite, seven-notes, layout-up, or synthesis" >&2
        exit 2
        ;;
    esac
    order=$6
    samples=$7
    if command -v pmset > /dev/null && ! pmset -g batt | head -1 | grep -q 'AC Power'; then
        echo "not on mains power" >&2
        exit 3
    fi
    indices=("${!benchmarks[@]}")
    if [ "$order" = reverse ]; then
        indices=()
        for ((i = ${#benchmarks[@]} - 1; i >= 0; i--)); do
            indices+=("$i")
        done
    fi
    # The benchmark and the tests read the crate's files by relative paths.
    cd "$clone/crates/orchard" || exit 1
    for i in "${indices[@]}"; do
        read -r statement notes variant least profile <<< "${benchmarks[i]}"
        label=$statement-$notes-$variant${least:+-min$least}
        label+=${profile:+-profile${profile//[~,]/_}}
        bench "$statement" "$notes" "$variant" "$least" "$profile" \
            > "$directory/$label.out" 2> "$directory/$label.err"
        echo "$label status $?" >&2
    done
    ;;
table)
    python "$here/zakura-bench.py" "$2"
    ;;
synthesis-table)
    python "$here/zakura-bench.py" --synthesis "$2"
    ;;
*)
    echo "usage: $0 build CLONE |" \
        "run CLONE DIRECTORY ROUND SET forward|reverse SAMPLES | table DIRECTORY |" \
        "synthesis-table DIRECTORY" >&2
    exit 2
    ;;
esac
