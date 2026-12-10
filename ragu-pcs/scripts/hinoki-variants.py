#!/usr/bin/env python
"""The table of Hinoki's benchmark by opening profile, from the logs of hinoki-variants.sh.

Reads variant-NAME.log and variant-NAME-traced.log in the directory named and prints one row
for each profile, tab-separated: the profile's settings; from the untraced run, the medians of
the times and of the proof's size with its least and greatest, the prover's peak of allocated
bytes above what was held before a proof, and the relation's counts; and from the traced run,
the medians of the prover's stages and of the verifier's (hinoki-stages.py). A line of a log
may begin with the time at which it arrived, which is dropped here.
"""

import pathlib
import re
import statistics
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
RUN = re.compile(
    r"recovery run=(\d+) bytes=(\d+) synthesis_prove_ms=([\d.]+) decode_verify_ms=([\d.]+)"
    r" prove_peak_bytes=(\d+) held_bytes=(\d+)"
)
PROVE = re.compile(r"bitz_prove synthesis_ms=([\d.]+) prove_ms=([\d.]+)")
RELATION = re.compile(
    r"native relation equations=(\d+) linear_terms=\d+ products=(\d+) slots=(\d+)"
    r" packed_bits=(\d+) padded_bits=(\d+)"
)
STAGES = (
    "witness",
    "commit",
    "product sumcheck",
    "lookup reduction",
    "Pallas reductions",
    "bit sumcheck",
    "binary sumcheck",
    "opening",
    "opening: integer folds",
    "opening: fingerprints",
    "opening: product reduction",
    "opening: binary claim",
    "opening: ring switch",
    "opening: BEEP opening",
    "opening: BEEP grinding",
    "verify: batch",
    "verify: pallas",
    "verify: bits",
    "verify: binary",
    "verify: opening weights",
    "verify: opening",
)


def text_of(path):
    return re.sub(r"(?m)^\d+\.\d+ ", "", path.read_text())


def median(values):
    return statistics.median(values)


def main():
    directory = pathlib.Path(sys.argv[1])
    columns = (
        "variant",
        "ladder",
        "fold",
        "grinding",
        "rows_log",
        "proofs",
        "synthesis_ms",
        "prove_ms",
        "verify_ms",
        "proof_bytes",
        "proof_bytes_min",
        "proof_bytes_max",
        "prove_peak_bytes",
        "held_bytes",
        "equations",
        "products",
        "slots",
        "witness_bits",
        "padded_bits",
        "traced_prove_ms",
        *(s.replace(": ", "_").replace(" ", "_") + "_ms" for s in STAGES),
    )
    print("\t".join(columns))
    rows = []
    for path in sorted(directory.glob("variant-*.log")):
        if path.stem.endswith("-traced"):
            continue
        text = text_of(path)
        header = re.match(
            r"== variant (\S+) ladder=(\S+) fold=(\d+) grinding=(\d+) rows_log=(\d+)", text
        )
        runs = [m for m in RUN.findall(text) if int(m[0]) >= 1]
        timings = PROVE.findall(text)[1:]
        relation = RELATION.search(text)
        sizes = [int(m[1]) for m in runs]
        row = [
            *header.groups(),
            len(runs),
            f"{median(float(a) for a, _ in timings):.1f}",
            f"{median(float(b) for _, b in timings):.1f}",
            f"{median(float(m[3]) for m in runs):.1f}",
            round(median(sizes)),
            min(sizes),
            max(sizes),
            round(median(int(m[4]) for m in runs)),
            round(median(int(m[5]) for m in runs)),
            *relation.groups(),
        ]
        traced = path.with_name(path.stem + "-traced.log")
        stages, traced_prove = {}, ""
        if traced.exists():
            out = subprocess.run(
                [sys.executable, str(HERE / "hinoki-stages.py")],
                input=traced.read_text(),
                capture_output=True,
                text=True,
                check=True,
            ).stdout
            stages = dict(line.split("\t") for line in out.splitlines() if "\t" in line)
            traced_prove = re.match(r"\d+ measured proofs; proof ([\d.]+) ms", out).group(1)
        row += [traced_prove, *(stages.get(s, "") for s in STAGES)]
        rows.append(row)
    for row in rows:
        print("\t".join(str(field) for field in row))


if __name__ == "__main__":
    main()
