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
relation, as the Action circuit's, has no stage for it. The Tanuki experiment's prover marks
its own stages, of which its constraints are one, with their three parts timed inside it.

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
    "Pallas reductions",
    "constraints",
    "bit sumcheck",
    "binary sumcheck",
    "opening",
)
TANUKI_STAGES = {"arithmetic": "constraints", "bits": "bit sumcheck"}


def main():
    runs, current, last = [], {}, None
    for line in sys.stdin:
        now = time.perf_counter() * 1000
        text = line.strip()
        # A saved trace whose lines already begin with their times, in milliseconds, is read
        # by those.
        if m := re.match(r"(\d+\.\d+) (.*)", text):
            now, text = float(m.group(1)), m.group(2)
        # A later revision ends a stage's line with its own time, which is not read here.
        if m := re.match(r"full_bitz completed (.+?)(?: ns=\d+)?$", text):
            stage = m.group(1).replace("binary hash sumcheck", "binary sumcheck")
            # The prover that runs the bit sum-check over the 64-bit field prefixes its stages.
            stage = stage.removeprefix("Akita ")
            # The Tanuki experiment's prover prefixes its own, and names two differently.
            if stage.startswith("Tanuki "):
                stage = stage.removeprefix("Tanuki ")
                stage = TANUKI_STAGES.get(stage, stage)
            # A later revision marks where synthesis starts and ends, so that the stage after
            # it is the witness alone.
            if stage == "synthesis start":
                last = now
                continue
            if stage == "synthesis":
                current["synthesis marked"] = True
                last = now
                continue
            # A stage's time is from the line before it. The first stage of a proof follows
            # that proof's synthesis, which the benchmark times and which is taken off below.
            current[stage] = None if last is None else now - last
        elif m := re.match(r"bitz_integer folds_ms=([\d.]+) product_reduction_ms=([\d.]+)", text):
            current["integer folds"] = float(m.group(1))
            current["product reduction"] = float(m.group(2))
            continue
        elif m := re.match(
            r"akita_opening folds_ms=([\d.]+) fingerprints_ms=([\d.]+) gkr_ms=([\d.]+)", text
        ):
            current["integer folds"] = float(m.group(1))
            current["fingerprints"] = float(m.group(2))
            current["product reduction"] = float(m.group(3))
            continue
        elif m := re.match(
            r"tanuki_arithmetic integer_ms=([\d.]+) projections_ms=([\d.]+) native_ms=([\d.]+)",
            text,
        ):
            # The constraints' parts: the shared quotient over the integers, the sum-checks
            # modulo the primes, and the hashes' and lookups' over the 64-bit field.
            current["constraints: integer quotient"] = float(m.group(1))
            current["constraints: projections"] = float(m.group(2))
            current["constraints: native"] = float(m.group(3))
            continue
        elif m := re.match(r"bitz_opening binary_claim_ms=([\d.]+) ring_switch_ms=([\d.]+)", text):
            current["binary claim"] = float(m.group(1))
            current["ring switch"] = float(m.group(2))
            continue
        elif m := re.match(r"beep_opening total_ms=([\d.]+)(.*)", text):
            current["BEEP opening"] = float(m.group(1))
            # The searches for the grinding nonces, whose times are random.
            current["BEEP grinding"] = sum(
                float(ms) for ms in re.findall(r"_grind_ms=([\d.]+)", m.group(2))
            )
            continue
        elif m := re.match(
            r"proof census checks=(\d+) arithmetic_reduction=(\d+) shared_opening=(\d+) total=(\d+)",
            text,
        ):
            names = ("checks bytes", "reduction bytes", "opening bytes", "proof bytes")
            current.update(zip(names, map(int, m.groups())))
            continue
        elif m := re.match(r"bitz_prove synthesis_ms=([\d.]+) prove_ms=([\d.]+)", text):
            # The backend's own timing of the two, where the benchmark times them together.
            current["synthesis"], current["prove"] = float(m.group(1)), float(m.group(2))
            continue
        elif m := re.match(r"bitz_verify (.*)", text):
            # The verifier's stages, timed inside it.
            for key, ms in re.findall(r"(\w+)_ms=([\d.]+)", m.group(1)):
                current[f"verify: {key.replace('_', ' ')}"] = float(ms)
            continue
        elif re.match(r"(recovery|action_bitz|full_bitz) run=\d+ ", text):
            for key in ("synthesis", "prove"):
                if found := re.search(rf"(?<![a-z_]){key}_ms=([\d.]+)", text):
                    current[key] = float(found.group(1))
            runs.append(current)
            current = {}
        last = now
    # A stage that a proof does not mark is left out: a circuit without hashes in the binary
    # field has no binary sum-check, and a masked proof marks fewer stages.
    stages = [s for s in STAGES if all(s in r for r in runs)]
    runs = [r for r in runs[1:] if all(r.get(s) is not None for s in stages)]
    if not runs:
        sys.exit("no traced proofs: set HALO2_FULL_BITZ_TRACE and merge standard error in")

    def median(key):
        return statistics.median(r[key] for r in runs)

    print(f"{len(runs)} measured proofs; proof {median('prove'):.1f} ms")
    for stage in stages:
        within = stage == "witness" and not all("synthesis marked" in r for r in runs)
        ms = median(stage) - (median("synthesis") if within else 0)
        print(f"{stage}\t{ms:.1f}")
    for part in ("integer quotient", "projections", "native"):
        if all(f"constraints: {part}" in r for r in runs):
            print(f"constraints: {part}\t{median(f'constraints: {part}'):.1f}")
    for part in (
        "integer folds",
        "fingerprints",
        "product reduction",
        "binary claim",
        "ring switch",
        "BEEP opening",
        "BEEP grinding",
    ):
        if all(part in r for r in runs):
            print(f"opening: {part}\t{median(part):.1f}")
    for part in ("checks bytes", "reduction bytes", "opening bytes", "proof bytes"):
        if all(part in r for r in runs):
            print(f"{part}\t{median(part):.0f}")
    for part in sorted(
        {k for r in runs for k in r if k.startswith("verify: ")}, key=list(runs[0]).index
    ):
        if all(part in r for r in runs):
            print(f"{part}\t{median(part):.1f}")


if __name__ == "__main__":
    main()
