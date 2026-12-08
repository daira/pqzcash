#!/usr/bin/env python
"""The stages of Hinoki's prover, from a traced run of its benchmark.

The benchmark of zcash/orchard#605, with the patches under scripts/patches/halo2 and
scripts/patches/orchard, prints a line as each stage of a proof ends when
HALO2_FULL_BITZ_TRACE is set, and the opening's own timers when HALO2_BITZ_OPENING_TIMINGS
is. This reads the benchmark's standard output and standard error, merged, on its standard
input as it runs, takes the time at which each line arrives, and prints the median time of
each stage over the measured proofs, in milliseconds. The warm-up proof is left out. A line
that begins with a time in milliseconds, as a saved trace's may, is read at that time.

It also reads the fixtures of the prototype's archived benchmark (scripts/hinoki-replay.sh),
whose switches begin IRONWOOD_ and whose lines differ a little. A circuit with no binary
relation, as the Action circuit's, has no stage for it.

Usage, in the orchard checkout, on one thread of an idle machine:

    RAYON_NUM_THREADS=1 HALO2_FULL_BITZ_TRACE=1 HALO2_BITZ_OPENING_TIMINGS=1 \
        target/release/deps/recovery-* --bench 2>&1 | python hinoki-stages.py
"""

import re
import statistics
import sys
import time

STAGES = (
    "witness",
    "commit",
    "product sumcheck",
    "lookup reduction",
    "bit sumcheck",
    "binary sumcheck",
    "opening",
)
OPTIONAL = "binary sumcheck"  # a circuit without hashes in the binary field has none


def main():
    runs, current, last = [], {}, None
    for line in sys.stdin:
        now = time.perf_counter() * 1000
        text = line.strip()
        # A saved trace whose lines already begin with their times, in milliseconds, is read
        # by those.
        if m := re.match(r"(\d+\.\d+) (.*)", text):
            now, text = float(m.group(1)), m.group(2)
        if m := re.match(r"full_bitz completed (.+)", text):
            stage = m.group(1).replace("binary hash sumcheck", "binary sumcheck")
            # A stage's time is from the line before it. The first stage of a proof follows
            # that proof's synthesis, which the benchmark times and which is taken off below.
            current[stage] = None if last is None else now - last
        elif m := re.match(r"bitz_integer folds_ms=([\d.]+) product_reduction_ms=([\d.]+)", text):
            current["integer folds"] = float(m.group(1))
            current["product reduction"] = float(m.group(2))
            continue
        elif m := re.match(r"beep_opening total_ms=([\d.]+)", text):
            current["BEEP opening"] = float(m.group(1))
            continue
        elif re.match(r"(recovery|action_bitz|full_bitz) run=\d+ ", text):
            for key in ("synthesis", "prove"):
                current[key] = float(re.search(rf"{key}_ms=([\d.]+)", text).group(1))
            runs.append(current)
            current = {}
        last = now
    stages = [s for s in STAGES if s != OPTIONAL or all(s in r for r in runs)]
    runs = [r for r in runs[1:] if all(r.get(s) is not None for s in stages)]
    if not runs:
        sys.exit("no traced proofs: set HALO2_FULL_BITZ_TRACE and merge standard error in")

    def median(key):
        return statistics.median(r[key] for r in runs)

    print(f"{len(runs)} measured proofs; proof {median('prove'):.1f} ms")
    for stage in stages:
        ms = median(stage) - (median("synthesis") if stage == "witness" else 0)
        print(f"{stage}\t{ms:.1f}")
    for part in ("integer folds", "product reduction", "BEEP opening"):
        if all(part in r for r in runs):
            print(f"opening: {part}\t{median(part):.1f}")


if __name__ == "__main__":
    main()
