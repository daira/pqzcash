#!/usr/bin/env bash
# Where join-splits of each size land in Hinoki's layouts, in the Zakura repository: the tables
# of estimates/zakura-sizes.tsv and estimates/zakura-policy-map.tsv. It compiles a key for each
# size and makes one proof with it, which it verifies. It is a count: nothing here is a timing.
#
#   zakura-sizes.sh build CLONE [VARIANT...]
#   zakura-sizes.sh count CLONE DIRECTORY [VARIANT...]
#   zakura-sizes.sh table DIRECTORY > zakura-sizes.tsv
#   zakura-sizes.sh map CLONE > zakura-policy-map.tsv
#
# CLONE is a clone of zakura-core/common at the revision that the regeneration chapter names,
# with patches/zakura/* applied. The patches add three compiler flags, and with none of them
# set the circuits and their keys are the repository's own.
#
# A VARIANT is a hash and a depth of the join-split's tree: blake2s-32, blake2s-30, blake3-32,
# or blake3-30. The repository's own is blake2s-32. With no variant named, all four are taken.
# `build` compiles a variant's benchmark and tests under CLONE/target/sizes-VARIANT.
#
# There are three statements:
#   - `plain` is the IronwoodJoinSplit authorized by its spending key.
#   - `ijs_bonsai_lite_only` is the same authorized by a Bonsai Lite signature alone, which the
#     repository calls its payment statement.
#   - `both` is the payment statement with the option to derive its keys from a spending
#     key. It is counted with both sets of keys, and without the selection between them. So
#     it is what such a statement occupies before that selection.
#
# `count` takes each statement at 2 to 11 notes under the join-split's own opening profile.
# Then, for the last two, and for each of three other profiles, it looks for the
# largest size that the profile accepts, from 20 notes down. A profile is its rates and Johnson
# slacks, its second fold, and its query grinding. For each size it tries domain sizes of the
# Halo 2 side in turn, and stops at the first one that has rows enough. A run's log is
# DIRECTORY/VARIANT/STATEMENT-PROFILE-nNOTES-kROWS.log. `table` reads the logs.
#
# `map` prints, for each packed length and each of ten profiles, the most occupied words that
# a policy accepts. A test computes it with the prover's own constructor of a policy.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)

variants=(blake2s-32 blake2s-30 blake3-32 blake3-30)
# The join-split's own profile, and the three others: a second fold of 16; with a first rate
# of 1/128 as well; and with 24 bits of query grinding as well.
own='6-8~14-10,3,18'
others=('6-8~14-10,4,18' '7-8~14-10,4,18' '7-8~14-10,4,24')
tests=recovery::ironwood_join_split::proof::payment::tests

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
    if [ "$profile" != "$own" ]; then
        settings+=(IRONWOOD_PROFILE="$profile")
    fi
    printf 'sizes variant=%s statement=%s profile=%s notes=%s rows=%s\n' \
        "$variant" "$statement" "$profile" "$notes" "$rows" > "$log"
    if [ "$statement" = plain ]; then
        env "${settings[@]}" RECOVERY_NOTES="$notes" "$target/circuit" --recovery >> "$log" 2>&1
        status=$?
    else
        if [ "$statement" = both ]; then
            settings+=(IRONWOOD_BOTH_ROUTES=1)
        fi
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
        # The other two have rows enough at 2^16 up to 20 notes, and what a statement
        # occupies does not depend on the rows.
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
        for statement in plain ijs_bonsai_lite_only both; do
            for notes in 2 3 4 5 6 7 8 9 10 11; do
                first_fit "$variant" "$statement" "$own" "$notes"
            done
        done
        for statement in ijs_bonsai_lite_only both; do
            for profile in "${others[@]}"; do
                for notes in 20 19 18 17 16 15 14 13 12; do
                    if first_fit "$variant" "$statement" "$profile" "$notes"; then
                        break
                    fi
                done
            done
        done
    done
    ;;
table)
    python "$here/zakura-sizes.py" table "$2"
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
        "table DIRECTORY | map CLONE" >&2
    exit 2
    ;;
esac
