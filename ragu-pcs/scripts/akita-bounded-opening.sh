#!/usr/bin/env bash
# Akita's opening of one polynomial, by its preset, its length, and how its range is filled: the
# time to commit, to prove, and to verify on one thread, and the proof's bytes.
#
# The presets are the dense ones of Akita's 64-bit and 128-bit fields, whose coefficients are
# any field element, 22 and 43 balanced base-8 digits each; and presets that patch 0009 adds
# (scripts/patches/akita/) for coefficients that are signed values of 3, 15, 21, 27, or 30 bits,
# which are one, five, seven, nine, or ten digits each. A Kishu step's digits are of the first kind, and a masked
# response's coordinates of the other two. The patch also adds the benchmark that this runs, in
# work/akita-src, the clone that scripts/akita-checkout.sh makes.
#
# Akita's checked-in catalog has no schedule for most of these shapes, so `plan` plans one for
# each preset and length with Akita's own generator, a quarter of a minute to a few minutes
# each; one that is already planned is not planned again. `bench` runs the benchmark, which
# takes some minutes in all; run it on an idle machine. `all`, the default, does both.
#
# Usage: scripts/akita-bounded-opening.sh [plan|bench|all] [OUT_DIR]
# The plans and logs go under OUT_DIR (default work/akita-bounded-out). `bench` prints the
# results and writes them to estimates/akita-bounded-opening.tsv: the preset, its digits a
# coefficient, the logarithm of the length, and the benchmark's columns, which are the fill, the
# share of coefficients whose top digit is nonzero, the milliseconds to commit, to prove, and to
# verify, and the proof's bytes.

set -eu -o pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
work="${RAGU_PCS_WORK:-$here/work}"
repo="$work/akita-src"
mode="${1:-all}"
out="${2:-$work/akita-bounded-out}"
export RUSTUP_TOOLCHAIN="${RUSTUP_TOOLCHAIN:-1.96.0}"

# Each preset with its digits a coefficient, the logarithms of the lengths to run it at, and
# the fills. The lengths span those of the frontier model's configurations: a Kishu step's
# digits and a masked response's coordinates, and the dense accumulators of Akita's two fields.
shapes="
fp64_bounded3    1  19,20,21,22,23,24,25,26  uniform,gauss14,gauss7
fp64_bounded15   5  19,20,21,22,23,24,25,26  uniform
fp64_bounded21   7  19,20,21,22,23,24,25,26  uniform
fp64_bounded27   9  19,20,21,22,23,24,25,26  uniform,gauss14,gauss7
fp64_bounded30   10 19,20,21,22,23,24,25,26  uniform
fp64_dense       22 16,17,18,19,20,21,22,23,24,25  uniform
fp128_bounded27  9  21,22,23,24,25,26  uniform
fp128_bounded30  10 21,22,23,24,25,26  uniform
fp128_dense      43 16,17,18,19,20,21,22,23,24,25  uniform
"

mkdir -p "$out"
cd "$repo"

if [ "$mode" = plan ] || [ "$mode" = all ]; then
    echo "$shapes" | while read -r family _ sizes _; do
        [ -n "$family" ] || continue
        for nv in ${sizes//,/ }; do
            dir="$out/${family}_$nv"
            if [ -e "$dir/$family.aks" ]; then
                echo "$family at 2^$nv is planned already"
                continue
            fi
            mkdir -p "$dir"
            cargo run --release -p akita-planner --features catalog-gen \
                --bin gen_schedule_artifacts -- "$dir" --row-progress "$family" \
                --final-group "$family:$nv:1" > "$dir/plan.log" 2>&1 < /dev/null
            echo "$family at 2^$nv: planned"
        done
    done
fi

if [ "$mode" = bench ] || [ "$mode" = all ]; then
    cargo bench -p akita-pcs --bench bounded_opening --no-run > "$out/build.log" 2>&1
    : > "$out/bench.err"
    {
        printf 'preset\tdigits\tlog2_coefficients\tfill\ttop_plane_nonzero\t'
        printf 'commit_ms\tprove_ms\tverify_ms\tproof_bytes\n'
        echo "$shapes" | while read -r family digits sizes fills; do
            [ -n "$family" ] || continue
            for nv in ${sizes//,/ }; do
                # A cell that fails is left out of the table, with a line in the log.
                if ! RAYON_NUM_THREADS=1 AKITA_GROUPS_DIR="$out" AKITA_OPENING_PRESET="$family" \
                    AKITA_BOUNDED_NV="$nv" AKITA_BOUNDED_FILLS="$fills" \
                    cargo bench -p akita-pcs --bench bounded_opening \
                    2>> "$out/bench.err" < /dev/null > "$out/bench-$family-$nv.tsv"; then
                    echo "$family at 2^$nv: the benchmark failed" | tee -a "$out/bench.err" >&2
                    continue
                fi
                tail -n +2 "$out/bench-$family-$nv.tsv" | while IFS= read -r row; do
                    printf '%s\t%s\t%s\t%s\n' "$family" "$digits" "$nv" "$row"
                done
            done
        done
    } > "$here/estimates/akita-bounded-opening.tsv"
    cat "$here/estimates/akita-bounded-opening.tsv"
fi
