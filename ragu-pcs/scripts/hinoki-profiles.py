#!/usr/bin/env python
"""The table of Hinoki's stages by opening profile, from a sweep of hinoki-replay.sh.

Reads the files sweep-*.txt that the sweep leaves in the directory named, each the output of
hinoki-stages.py for one fixture at one profile, and prints one row for each, tab-separated:
the profile's parts, the medians of the stages in milliseconds, and of the proof's parts in
bytes. The verifier's time is the median of what the fixture itself reports for each measured
proof, to decode and verify it, in the run's log beside the file.
"""

import pathlib
import re
import statistics
import sys

COLUMNS = (
    ("proofs", None),
    ("prove_ms", None),
    ("commit_ms", "commit"),
    ("product_sumcheck_ms", "product sumcheck"),
    ("bit_sumcheck_ms", "bit sumcheck"),
    ("binary_sumcheck_ms", "binary sumcheck"),
    ("opening_ms", "opening"),
    ("product_reduction_ms", "opening: product reduction"),
    ("integer_folds_ms", "opening: integer folds"),
    ("beep_ms", "opening: BEEP opening"),
    ("beep_grinding_ms", "opening: BEEP grinding"),
    ("checks_bytes", "checks bytes"),
    ("reduction_bytes", "reduction bytes"),
    ("opening_bytes", "opening bytes"),
    ("proof_bytes", "proof bytes"),
    ("verify_ms", None),
)
PROFILE = ("first_rate_log", "second_rate_log", "fold_arity_log", "grinding_bits", "rows_log")


def main():
    rows = []
    for path in sorted(pathlib.Path(sys.argv[1]).glob("sweep-*.txt")):
        lines = path.read_text().splitlines()
        circuit, profile = re.fullmatch(r"== (\w+) beep:(\S+)", lines[0]).groups()
        rates, arity, grinding, rows_log, _ = profile.split("/")
        proofs, prove = re.fullmatch(r"(\d+) measured proofs; proof ([\d.]+) ms", lines[1]).groups()
        values = dict(line.split("\t") for line in lines[2:] if "\t" in line)
        log = path.with_suffix(".log").read_text()
        verify = [float(ms) for ms in re.findall(r"decode_verify_ms=([\d.]+)", log)][1:]
        values.update(proofs=proofs, prove_ms=prove, verify_ms=f"{statistics.median(verify):.1f}")
        rows.append(
            (
                circuit,
                *(int(x) for x in (*rates.split("-"), arity, grinding, rows_log)),
                *(values.get(key or name, "0") for name, key in COLUMNS),
            )
        )
    print("\t".join(("circuit", *PROFILE, *(name for name, _ in COLUMNS))))
    for row in sorted(rows):
        print("\t".join(str(field) for field in row))


if __name__ == "__main__":
    main()
