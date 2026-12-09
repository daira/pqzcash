#!/usr/bin/env bash
# The BitZ proof of concept's opening at one length in several shapes of its grid of bits, on
# one thread: the table of estimates/bitz-shapes.tsv.
#
#   bitz-shape.sh run LOG_BITS ROW_LOG [ROW_LOG ...] > bitz-shapes.tsv
#   bitz-shape.sh table LOG > bitz-shapes.tsv
#
# `run` proves a claim over 2^LOG_BITS committed bits laid out in 2^ROW_LOG rows, five measured
# proofs for each shape at the profile of the paper's table (custom:1:4), keeps the benchmark's
# output under the work directory's bitz-out/shape-LOG_BITS-st.log, and prints the table.
# `table` prints it from such a log. The times are medians in milliseconds: the commitment, the
# proof, and of the proof the grand products, which are the GKR over the product trees. Build
# first with `bitz-rerun.sh build`; run on an idle machine, on mains power. RAYON_NUM_THREADS
# is set for the reason that bitz-st-sweep.sh gives.
set -euo pipefail

table() {
    python - "$1" <<'PY'
import sys

FIELDS = ("n", "t", "s", "commit_ms", "prove_ms", "prove_gp_ms", "verify_ms")
BYTES = ("proof_bytes", "proof_nonlig_bytes")
print("\t".join(("log_bits", "rows_log", "columns_log", *FIELDS[3:], *BYTES)))
for line in open(sys.argv[1]):
    if line.startswith("RESULT "):
        d = dict(kv.split("=", 1) for kv in line.split() if "=" in kv)
        print("\t".join([*(d[k] for k in FIELDS[:3]), *(f"{float(d[k]):.1f}" for k in FIELDS[3:]), *(d[k] for k in BYTES)]))
PY
}

mode=$1
case "$mode" in
table)
    table "$2"
    ;;
run)
    work="${RAGU_PCS_WORK:-$(cd "$(dirname "$0")/../work" && pwd)}"
    if command -v pmset > /dev/null && ! pmset -g batt | head -1 | grep -q 'AC Power'; then
        echo "not on mains power" >&2
        exit 3
    fi
    log_bits=$2
    shift 2
    log="$work/bitz-out/shape-$log_bits-st.log"
    : > "$log"
    cd "$work/bitz-poc"
    for rows in "$@"; do
        RAYON_NUM_THREADS=1 target/release/bitz "$log_bits" "$rows" "$((log_bits - rows))" \
            --threads 1 --reps 5 --profile custom:1:4 >> "$log" 2>&1
    done
    table "$log"
    ;;
*)
    echo "usage: $0 run LOG_BITS ROW_LOG... | table LOG" >&2
    exit 2
    ;;
esac
