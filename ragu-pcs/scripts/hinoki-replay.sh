#!/usr/bin/env bash
# Replays the archived benchmark of the Hinoki prototype (zcash/orchard#605): its Action
# circuit and its earlier recovery circuit, at one revision, with each stage of a proof timed.
# The model's check of Hinoki's rates (HINOKI_REPLAY) is typed from what this prints.
#
#   hinoki-replay.sh build ORCHARD_CLONE DIRECTORY
#   hinoki-replay.sh bench ORCHARD_CLONE DIRECTORY
#
# ORCHARD_CLONE is a clone of the pull request's branch that has both revisions below.
# DIRECTORY must not exist for `build`, which exports the archived revision into it, pins
# Halo 2 as the prototype's own replay does, and compiles the test binary. `bench` runs the
# two fixtures on one thread, a warm-up and five measured proofs each, prints the medians of
# the stages (hinoki-stages.py), and compares every proof's length and digest with the
# prototype's reference table. Run `bench` on an idle machine, on mains power.
#
# The prototype's own runner, benches/hinoki/bench.py, does the same export and build; it
# writes the fixtures' output to a file as it comes, so the stages' times cannot be read
# from it.
set -euo pipefail

ARCHIVED=5050d272bc9f7b9e6fce1c6044a7240a9c0d9444
# The revision whose benches/hinoki/halo2.patch pins Halo 2 for the archived one.
PIN_FROM=05a7fc3d2ba8375915528bc2ac4e4e13077c87e5
TOOLCHAIN=+1.97.1
RUNS=6

mode=$1
orchard=$(cd "$2" && pwd)
directory=$3
here=$(cd "$(dirname "$0")" && pwd)

case "$mode" in
build)
    if [ -e "$directory" ]; then
        echo "$directory exists" >&2
        exit 1
    fi
    mkdir -p "$directory"
    git -C "$orchard" archive --format=tar "$ARCHIVED" | tar -xf - -C "$directory"
    git -C "$orchard" show "$PIN_FROM:benches/hinoki/halo2.patch" |
        patch -p1 --no-backup-if-mismatch -d "$directory"
    (cd "$directory" &&
        env -u CARGO_ENCODED_RUSTFLAGS RUSTFLAGS='-C target-cpu=native' \
            CARGO_TARGET_DIR="$PWD/target" \
            cargo "$TOOLCHAIN" test --locked --release --lib --no-run)
    ;;
bench)
    directory=$(cd "$directory" && pwd)
    binary=
    for candidate in "$directory"/target/release/deps/orchard-*; do
        if [ -f "$candidate" ] && [ -x "$candidate" ]; then
            if [ -n "$binary" ]; then
                echo "more than one test binary under $directory/target" >&2
                exit 1
            fi
            binary=$candidate
        fi
    done
    if [ -z "$binary" ]; then
        echo "no test binary: run build first" >&2
        exit 1
    fi
    run() {
        local circuit=$1 fixture=$2 prefix=$3 profile=$4
        echo "== $circuit"
        env RAYON_NUM_THREADS=1 "${prefix}_RUNS=$RUNS" "${prefix}_PROFILES=$profile" \
            IRONWOOD_BLAKE2B_BACKEND=binary IRONWOOD_BITZ_OPENING_TIMINGS=1 \
            IRONWOOD_FULL_BITZ_TRACE=1 IRONWOOD_FULL_BITZ_CENSUS=1 \
            "$binary" --ignored --exact "$fixture" --test-threads=1 --nocapture 2>&1 |
            tee "$directory/replay-$circuit.log" |
            python "$here/hinoki-stages.py"
        grep -E '^(native relation|binary hash) ' "$directory/replay-$circuit.log" || true
    }
    run action circuit::tests::bitz_experiment::post_nu6_3_action_bench \
        IRONWOOD_ACTION 'beep:6-8/3/19/17/0'
    run recovery circuit::recovery::tests::full_bitz::full_recovery_bitz \
        IRONWOOD_FULL_BITZ 'beep:5-8/4/16/17/0'
    python - "$directory" "$RUNS" <<'EOF'
import csv
import re
import sys

directory, runs = sys.argv[1], int(sys.argv[2])
with open(f"{directory}/benches/hinoki/reference-proofs.tsv") as source:
    reference = {
        (row["circuit"], row["run"]): (row["proof_bytes"], row["hash"])
        for row in csv.DictReader(source, delimiter="\t")
    }
for circuit in ("action", "recovery"):
    text = open(f"{directory}/replay-{circuit}.log").read()
    proofs = re.findall(r"proof hash=([0-9a-f]{64})\n\w+ run=(\d+) bytes=(\d+)", text)
    matched = len(proofs) == runs and all(
        reference[circuit, run] == (size, digest) for digest, run, size in proofs
    )
    print(f"{circuit}: {len(proofs)} proofs, {'all match' if matched else 'DO NOT MATCH'} the reference")
    if not matched:
        sys.exit(1)
EOF
    ;;
*)
    echo "usage: $0 build|bench ORCHARD_CLONE DIRECTORY" >&2
    exit 1
    ;;
esac
