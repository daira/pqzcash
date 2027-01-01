#!/usr/bin/env bash
# Where join-splits of each size land in Hinoki's layouts, in the Zakura repository: the tables
# of estimates/zakura-sizes.tsv and estimates/zakura-policy-map.tsv. It also counts a
# statement's relation by kind, by region, and by hash call, for
# estimates/zakura-relation-counts.tsv, estimates/zakura-census.tsv, and
# estimates/zakura-hash-calls.tsv. It compiles a key for each statement and makes one proof
# with it, which it verifies. It is a count: nothing here is a timing.
#
#   zakura-sizes.sh build CLONE [VARIANT...]
#   zakura-sizes.sh count CLONE DIRECTORY [VARIANT...]
#   zakura-sizes.sh table DIRECTORY > zakura-sizes.tsv
#   zakura-sizes.sh map CLONE > zakura-policy-map.tsv
#   zakura-sizes.sh relation CLONE DIRECTORY
#   zakura-sizes.sh relation-table DIRECTORY > zakura-relation-counts.tsv
#   zakura-sizes.sh census-table DIRECTORY > zakura-census.tsv
#   zakura-sizes.sh hash-table DIRECTORY > zakura-hash-calls.tsv
#
# CLONE is a clone of zakura-core/common at the revision that the regeneration chapter names,
# with patches/zakura/* applied. The patches add three compiler flags, and with none of them
# set the circuits and their keys are the repository's own.
#
# A VARIANT is a hash and a depth of the join-split's tree: blake2s-32, blake2s-30, blake3-32,
# or blake3-30. The repository's own is blake2s-32. With no variant named, all four are taken.
# `build` compiles a variant's benchmark and tests under CLONE/target/sizes-VARIANT.
#
# There are two statements:
#   - `plain` is the IronwoodJoinSplit authorized by its spending key.
#   - `ijs-with-bonsai-lite` is the IronwoodJoinSplit with Bonsai Lite auth: either its
#     spending key or a Bonsai Lite signature authorizes it, and a proof does not show
#     which. The repository calls it its payment statement.
#
# `count` takes each statement at 2 to 11 notes under its own opening profile. Then, for
# the second, under its own profile and under each of two others, it looks for the largest
# size that the profile accepts, from 20 notes down. A profile is its rates and Johnson
# slacks, its second fold, and its query grinding. For each size it tries domain sizes of the
# Halo 2 side in turn, and stops at the first one that has rows enough. A run's log is
# DIRECTORY/VARIANT/STATEMENT-PROFILE-nNOTES-kROWS.log. `table` reads the logs.
#
# `map` prints, for each packed length and each of ten profiles, the most occupied words that
# a policy accepts. A test computes it with the prover's own constructor of a policy.
#
# `relation` counts the relation of each statement that the benchmarks time with the
# repository's own hash and depth: each join-split statement at 2, 5, and 7 notes, and the
# OrchardRecovery and SaplingRecovery statements. The counts are the witness's bits and where
# the binary relation starts in them, the equations, the products, and the binary relation's
# bits, gates, and products. It takes the binaries of `build CLONE blake2s-32`. Its logs go in
# DIRECTORY/blake2s-32, in a DIRECTORY of their own, and `relation-table` reads them.
#
# The same logs have a census: what each region of a statement's circuit adds to its relation,
# by the region's name, with lines for the lookups and for what is written after the gates.
# `census-table` reads it. Its rows sum to the relation's counts.
#
# They also have what the BLAKE2 gadgets' hash calls add to the binary relation, by the kind
# of call and its message's length, and what each compression adds. `hash-table` reads that.
# A call's count has its compressions' counts in it.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)

variants=(blake2s-32 blake2s-30 blake3-32 blake3-30)
# Each statement's own profile: the plain one's, and for the one with Bonsai Lite auth the
# same with a second fold of 16. Then the two others: with a first rate of 1/128 as well,
# and with 24 bits of query grinding as well.
own_plain='6-8~14-10,3,18'
own_with='6-8~14-10,4,18'
others=('7-8~14-10,4,18' '7-8~14-10,4,24')
tests=pq_shielded::ironwood_joinsplit::proof::payment::tests

# own STATEMENT: the statement's own profile.
own() {
    case $1 in
    plain) printf '%s' "$own_plain" ;;
    *) printf '%s' "$own_with" ;;
    esac
}

flags() {
    local flags='--cfg ironwood_sizes'
    case $1 in
    blake3-*) flags+=' --cfg hinoki_hash="blake3"' ;;
    esac
    case $1 in
    *-30) flags+=' --cfg ironwood_tree_depth="30"' ;;
    esac
    printf '%s' "$flags"
}

# compile VARIANT NAME ARGUMENTS...: compile a benchmark or a test binary of zakura-orchard,
# and copy it to target/sizes-VARIANT/NAME.
compile() {
    local variant=$1 name=$2 target=target/sizes-$1 binary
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

# run VARIANT STATEMENT PROFILE NOTES ROWS LOG: one key and one proof. The log's first line
# and last line are this script's, and the rest is the binary's.
run() {
    local variant=$1 statement=$2 profile=$3 notes=$4 rows=$5 log=$6 name status
    local target=$clone/target/sizes-$variant
    local settings=(IRONWOOD_ROW_LOG="$rows" HINOKI_COUNT=1 HINOKI_MASKED_FP64_SAMPLES=0
        RAYON_NUM_THREADS=1)
    if [ "$profile" != "$(own "$statement")" ]; then
        settings+=(IRONWOOD_PROFILE="$profile")
    fi
    printf 'sizes variant=%s statement=%s profile=%s notes=%s rows=%s\n' \
        "$variant" "$statement" "$profile" "$notes" "$rows" > "$log"
    if [ "$statement" = plain ]; then
        env "${settings[@]}" RECOVERY_NOTES="$notes" "$target/circuit" --recovery >> "$log" 2>&1
        status=$?
    else
        case $notes in
        2) name=payment_bench_of_two_notes ;;
        5) name=payment_bench_of_five_notes ;;
        *) name=payment_bench_of_size_$notes ;;
        esac
        env "${settings[@]}" "$target/payment-tests" --ignored --nocapture --test-threads=1 \
            --exact "$tests::$name" >> "$log" 2>&1
        status=$?
    fi
    printf 'sizes status=%s\n' "$status" >> "$log"
    return "$status"
}

# first_fit VARIANT STATEMENT PROFILE NOTES: try each domain size until one has rows enough.
# It succeeds if a proof was made and verified.
first_fit() {
    local variant=$1 statement=$2 profile=$3 notes=$4 rows log
    local tag=${profile//[~,]/_}
    for rows in 14 15 16 17 18; do
        # The one with Bonsai Lite auth has rows enough at 2^16 up to 20 notes, and what a
        # statement occupies does not depend on the rows.
        if [ "$statement" != plain ] && [ "$rows" -lt 16 ]; then
            continue
        fi
        log=$directory/$variant/$statement-$tag-n$notes-k$rows.log
        if run "$variant" "$statement" "$profile" "$notes" "$rows" "$log"; then
            echo "$variant $statement $profile n=$notes rows=$rows: accepted" >&2
            return 0
        fi
        if ! grep -q NotEnoughRowsAvailable "$log"; then
            echo "$variant $statement $profile n=$notes rows=$rows: refused" >&2
            return 1
        fi
    done
    echo "$variant $statement $profile n=$notes: no domain size has rows enough" >&2
    return 1
}

mode=${1:-}
case "$mode" in
build)
    clone=$(cd "$2" && pwd)
    shift 2
    if [ $# -eq 0 ]; then
        set -- "${variants[@]}"
    fi
    cd "$clone" || exit 1
    for variant; do
        compile "$variant" circuit bench --bench circuit || exit 1
        compile "$variant" payment-tests test --release --lib || exit 1
        echo "$variant: built" >&2
    done
    ;;
count)
    clone=$(cd "$2" && pwd)
    mkdir -p "$3"
    directory=$(cd "$3" && pwd)
    shift 3
    if [ $# -eq 0 ]; then
        set -- "${variants[@]}"
    fi
    # The benchmark and the tests read the crate's files by relative paths.
    cd "$clone/crates/orchard" || exit 1
    for variant; do
        mkdir -p "$directory/$variant"
        for statement in plain ijs-with-bonsai-lite; do
            for notes in 2 3 4 5 6 7 8 9 10 11; do
                first_fit "$variant" "$statement" "$(own "$statement")" "$notes"
            done
        done
        for profile in "$own_with" "${others[@]}"; do
            for notes in 20 19 18 17 16 15 14 13 12; do
                if first_fit "$variant" ijs-with-bonsai-lite "$profile" "$notes"; then
                    break
                fi
            done
        done
    done
    ;;
table)
    python "$here/zakura-sizes.py" table "$2"
    ;;
relation)
    clone=$(cd "$2" && pwd)
    mkdir -p "$3"
    directory=$(cd "$3" && pwd)
    variant=blake2s-32
    mkdir -p "$directory/$variant"
    cd "$clone/crates/orchard" || exit 1
    for notes in 2 5 7; do
        first_fit "$variant" plain "$own_plain" "$notes" || exit 1
        first_fit "$variant" ijs-with-bonsai-lite "$own_with" "$notes" || exit 1
    done
    # A recovery statement has one size, and its own domain size, which is written as 0.
    for statement in orchard-recovery sapling-recovery; do
        log=$directory/$variant/$statement.log
        printf 'sizes variant=%s statement=%s profile=own notes=2 rows=0\n' \
            "$variant" "$statement" > "$log"
        env HINOKI_COUNT=1 HINOKI_MASKED_FP64_SAMPLES=0 RAYON_NUM_THREADS=1 \
            "$clone/target/sizes-$variant/circuit" "--$statement" >> "$log" 2>&1
        status=$?
        printf 'sizes status=%s\n' "$status" >> "$log"
        if [ "$status" -ne 0 ]; then
            echo "$variant $statement: failed" >&2
            exit 1
        fi
        echo "$variant $statement: counted" >&2
    done
    ;;
relation-table)
    python "$here/zakura-sizes.py" relation "$2"
    ;;
census-table)
    python "$here/zakura-sizes.py" census "$2"
    ;;
hash-table)
    python "$here/zakura-sizes.py" hashes "$2"
    ;;
map)
    clone=$(cd "$2" && pwd)
    cd "$clone" || exit 1
    RUSTFLAGS=$(flags blake2s-32) cargo +1.97.1 test --locked -p zakura-hinoki --lib \
        --target-dir target/sizes-blake2s-32 pcs::beep::tests::opening_policy_map \
        -- --ignored --nocapture --exact 2>&1 | python "$here/zakura-sizes.py" map
    ;;
*)
    echo "usage: $0 build CLONE [VARIANT...] | count CLONE DIRECTORY [VARIANT...] |" \
        "table DIRECTORY | map CLONE | relation CLONE DIRECTORY | relation-table DIRECTORY |" \
        "census-table DIRECTORY | hash-table DIRECTORY" >&2
    exit 2
    ;;
esac
