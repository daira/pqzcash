#!/usr/bin/env bash
# Hinoki's benchmarks in the Zakura repository: the tables of estimates/zakura-bench.tsv and
# estimates/zakura-ijs-bonsai-lite-only-bench.tsv. A run has one worker. It is a warm-up proof
# and then SAMPLES measured proofs, each of which is verified.
#
#   zakura-bench.sh build CLONE
#   zakura-bench.sh run CLONE DIRECTORY ROUND hashes|ijs_bonsai_lite_only forward|reverse SAMPLES
#   zakura-bench.sh table DIRECTORY > TABLE
#
# CLONE is as for zakura-sizes.sh. `build` compiles the benchmark of each variant, and the
# tests of the repository's own variant, under CLONE/target/bench-VARIANT. The sizes flag is
# not set here. So the variant blake2s-32 is the repository's own circuits, and its keys are
# checked against the digests that the repository pins.
#
# There are two sets of benchmarks. `hashes` proves each statement with the prover's hash and
# the statements' trees as BLAKE2s and as BLAKE3, and the join-splits also with a tree of 30
# levels. `ijs_bonsai_lite_only` proves the repository's payment statement, which has Bonsai
# Lite auth alone, beside the plain IronwoodJoinSplit of its size. Both are at 2 and at 5
# notes, with the repository's own hash and depth.
#
# `run` takes every benchmark of a set once, in the listed order or in reverse, with its
# output in DIRECTORY/ROUND/LABEL.out. Rounds in alternating order interleave the benchmarks,
# so that a drift of the machine falls on all of them. Keep each set's rounds in a directory
# of their own. `table` gives each benchmark's mean, standard error, and median over all the
# rounds in DIRECTORY. Run on an idle machine, on mains power.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)

variants=(blake2s-32 blake2s-30 blake3-32 blake3-30)
tests=recovery::ironwood_join_split::proof::payment::tests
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
ijs_bonsai_lite_only=(
    "ijs_bonsai_lite_only 2 blake2s-32"
    "ijs_bonsai_lite_only 5 blake2s-32"
    "join-split 2 blake2s-32"
    "join-split 5 blake2s-32"
)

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

# bench STATEMENT NOTES VARIANT: one run, to standard output.
bench() {
    local statement=$1 notes=$2 target=$clone/target/bench-$3 name
    local settings=(RAYON_NUM_THREADS=1 HINOKI_MASKED_FP64_SAMPLES="$samples")
    case $statement in
    ijs_bonsai_lite_only)
        case $notes in
        2) name=payment_bench_of_two_notes ;;
        5) name=payment_bench_of_five_notes ;;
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
    case $5 in
    hashes) benchmarks=("${hashes[@]}") ;;
    ijs_bonsai_lite_only) benchmarks=("${ijs_bonsai_lite_only[@]}") ;;
    *)
        echo "a set is hashes or ijs_bonsai_lite_only" >&2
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
        read -r statement notes variant <<< "${benchmarks[i]}"
        label=$statement-$notes-$variant
        bench "$statement" "$notes" "$variant" > "$directory/$label.out" 2> "$directory/$label.err"
        echo "$label status $?" >&2
    done
    ;;
table)
    python "$here/zakura-bench.py" "$2"
    ;;
*)
    echo "usage: $0 build CLONE |" \
        "run CLONE DIRECTORY ROUND hashes|ijs_bonsai_lite_only forward|reverse SAMPLES | table DIRECTORY" >&2
    exit 2
    ;;
esac
