#!/usr/bin/env bash
# Akita's opening of one polynomial of bounded coefficients, by the coefficients' width, the
# polynomial's length, and how its range is filled: the time to commit, to prove, and to verify
# on one thread, and the proof's bytes.
#
# The polynomial is over the 64-bit field. Its coefficients are signed values of 3 bits, one
# balanced base-8 digit each, or of 27 bits, nine digits each: the presets fp64::Bounded3 and
# fp64::Bounded27 that patch 0009 adds (scripts/patches/akita/), with the benchmark that this
# runs, in work/akita-src, the clone that scripts/akita-checkout.sh makes. Akita's checked-in
# catalog has no schedule for these presets, so this first plans one for each width and length
# with Akita's own generator, which takes under a minute each; one that is already planned is
# not planned again. The benchmark takes seconds. Run it on an idle machine.
#
# Usage: scripts/akita-bounded-opening.sh [SIZES] [OUT_DIR]
# SIZES is a comma-separated list of the logarithms of the lengths (default 20,22,23). The
# plans and logs go under OUT_DIR (default work/akita-bounded-out), and the results are printed
# and written to estimates/akita-bounded-opening.tsv: the width in bits, the logarithm of the
# length, and the benchmark's columns, which are the fill, the share of coefficients whose top
# digit is nonzero, the milliseconds to commit, to prove, and to verify, and the proof's bytes.

set -eu -o pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
work="${RAGU_PCS_WORK:-$here/work}"
repo="$work/akita-src"
sizes="${1:-20,22,23}"
out="${2:-$work/akita-bounded-out}"
export RUSTUP_TOOLCHAIN="${RUSTUP_TOOLCHAIN:-1.96.0}"

# A width's preset is named for it, and its plans are under a prefix of their own.
prefix_of() {
    case "$1" in
        3) echo t ;;
        27) echo b ;;
    esac
}

mkdir -p "$out"
cd "$repo"
for bits in 3 27; do
    family="fp64_bounded$bits"
    for nv in ${sizes//,/ }; do
        dir="$out/$(prefix_of "$bits")$nv"
        if [ -e "$dir/$family.aks" ]; then
            echo "$family at 2^$nv is planned already"
            continue
        fi
        mkdir -p "$dir"
        cargo run --release -p akita-planner --features catalog-gen --bin gen_schedule_artifacts -- \
            "$dir" --row-progress "$family" --final-group "$family:$nv:1" > "$dir/plan.log" 2>&1
    done
done

cargo bench -p akita-pcs --bench bounded_opening --no-run > "$out/build.log" 2>&1
: > "$out/bench.err"
{
    header=
    for bits in 3 27; do
        for nv in ${sizes//,/ }; do
            RAYON_NUM_THREADS=1 AKITA_GROUPS_DIR="$out" AKITA_BOUNDED_BITS="$bits" \
                AKITA_BOUNDED_NV="$nv" cargo bench -p akita-pcs --bench bounded_opening \
                2>> "$out/bench.err" > "$out/bench-$bits-$nv.tsv"
            if [ -z "$header" ]; then
                header="$(head -1 "$out/bench-$bits-$nv.tsv")"
                printf 'bits\tlog2_coefficients\t%s\n' "$header"
            fi
            tail -n +2 "$out/bench-$bits-$nv.tsv" | while IFS= read -r row; do
                printf '%s\t%s\t%s\n' "$bits" "$nv" "$row"
            done
        done
    done
} > "$here/estimates/akita-bounded-opening.tsv"
cat "$here/estimates/akita-bounded-opening.tsv"
