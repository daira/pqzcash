#!/usr/bin/env bash
# Akita's opening of a batch of equal commitment groups, by the number of groups: the proof's
# size as its planner plans it, and the time to prove and to verify on one thread.
#
# Each group is one dense polynomial of 2^20 evaluations over the 64-bit field. Akita's
# checked-in catalog has no schedule for more than two groups, so this first plans one for each
# count with Akita's own generator, then runs the benchmark that patch 0007 adds
# (scripts/patches/akita/), in work/akita-src, the clone that scripts/akita-checkout.sh makes.
# Planning takes a quarter of an hour at eight groups; a count that is already planned is not
# planned again. The benchmark takes seconds. Run it on an idle machine.
#
# Usage: scripts/akita-group-batch.sh [COUNTS] [OUT_DIR]
# COUNTS is a comma-separated list (default 1,2,4,8); the first must be 1, since the earlier
# groups of a batch are committed under the schedule of a group alone. The plans and logs go
# under OUT_DIR (default work/akita-groups-out), and the results are printed and written to
# estimates/akita-group-batch.tsv: the groups, the planner's proof bound in bytes, the
# coefficients of the witness that the root fold passes on, and the benchmark's columns.

set -eu -o pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
work="${RAGU_PCS_WORK:-$here/work}"
repo="$work/akita-src"
counts="${1:-1,2,4,8}"
out="${2:-$work/akita-groups-out}"
group="fp64_dense:20:1"
export RUSTUP_TOOLCHAIN="${RUSTUP_TOOLCHAIN:-1.96.0}"

case "$counts" in 1|1,*) ;; *) echo "the counts must begin with 1" >&2; exit 2 ;; esac
mkdir -p "$out"
cd "$repo"
for count in ${counts//,/ }; do
    dir="$out/g$count"
    if [ -e "$dir/fp64_dense.aks" ]; then
        echo "g$count is planned already"
        continue
    fi
    mkdir -p "$dir"
    args=(--final-group "$group")
    for ((i = 1; i < count; i++)); do
        args+=(--precommitted-group "$group")
    done
    cargo run --release -p akita-planner --features catalog-gen --bin gen_schedule_artifacts -- \
        "$dir" --row-progress fp64_dense "${args[@]}" > "$dir/plan.log" 2>&1
done

cargo bench -p akita-pcs --bench group_batch --no-run > "$out/build.log" 2>&1
RAYON_NUM_THREADS=1 AKITA_GROUPS_DIR="$out" AKITA_GROUPS="$counts" \
    cargo bench -p akita-pcs --bench group_batch 2> "$out/bench.err" | tee "$out/bench.tsv"

# The planner's proof bound and the root fold's output, from each plan's log.
{
    printf 'groups\tplanned_proof_bytes\troot_output_coefficients\t'
    head -1 "$out/bench.tsv" | cut -f2-
    for count in ${counts//,/ }; do
        log="$out/g$count/plan.log"
        proof="$(grep -o 'proof=[0-9]*' "$log" | head -1 | cut -d= -f2)"
        root="$(grep -o 'root_output=[0-9]*' "$log" | head -1 | cut -d= -f2)"
        row="$(awk -F'\t' -v g="$count" '$1 == g' "$out/bench.tsv" | cut -f2-)"
        printf '%s\t%s\t%s\t%s\n' "$count" "$proof" "$root" "$row"
    done
} > "$here/estimates/akita-group-batch.tsv"
cat "$here/estimates/akita-group-batch.tsv"
