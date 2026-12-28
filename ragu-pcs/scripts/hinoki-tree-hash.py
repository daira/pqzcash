"""The table of Hinoki's benchmark with each tree hash, from the logs of hinoki-tree-hash.sh.

    python hinoki-tree-hash.py DIRECTORY [REPEAT_DIRECTORY] > hinoki-tree-hash.tsv

A log is HASH-THREE-twoTWO-prfPRF.log, for a hash and the three budgets of word additions. A
row has the medians of the log's measured proofs: the time to synthesize and prove, the time to
decode and verify, and the proof's bytes. Its first proof is a warm-up and is left out. It also
has the layout's packed words, of 128 bits each, and how many of the opening's columns are
arithmetic. With a second directory, a setting's time to prove there is given as `repeat_ms`.
A setting whose log has no measured proof did not fit, and its row says so.
"""

import pathlib
import re
import statistics
import sys

RUN = re.compile(
    r"recovery run=(\d+) bytes=(\d+) synthesis_prove_ms=([\d.]+) decode_verify_ms=([\d.]+)"
)
LAYOUT = re.compile(r"packed_words=(\d+) arithmetic_columns=(\d+)/(\d+)")
NAME = re.compile(r"(blake3|blake2s)-(\w+)-two(\w+)-prf(\w+)\.log")
COLUMNS = (
    "hash",
    "three",
    "two",
    "prf",
    "proofs",
    "prove_ms",
    "repeat_ms",
    "verify_ms",
    "proof_bytes",
    "packed_words",
    "arithmetic_columns",
    "columns",
)


def read(path):
    """A log's medians, or None where it has no measured proof."""
    text = path.read_text()
    measured = [m.groups() for m in RUN.finditer(text) if int(m.group(1)) > 0]
    layout = LAYOUT.search(text)
    if not measured or layout is None:
        return None
    return dict(
        proofs=len(measured),
        prove_ms=statistics.median(float(r[2]) for r in measured),
        verify_ms=statistics.median(float(r[3]) for r in measured),
        proof_bytes=statistics.median(int(r[1]) for r in measured),
        packed_words=int(layout.group(1)),
        arithmetic_columns=int(layout.group(2)),
        columns=int(layout.group(3)),
    )


def number(budget):
    return float("inf") if budget == "all" else int(budget)


def main():
    first = pathlib.Path(sys.argv[1])
    repeat = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else None
    settings = []
    for path in first.glob("*.log"):
        match = NAME.fullmatch(path.name)
        assert match is not None, path.name
        hash_, three, two, prf = match.groups()
        key = (hash_ != "blake3", number(three), number(two), number(prf))
        settings.append((key, (hash_, three, two, prf), path))
    print("\t".join(COLUMNS))
    for _, setting, path in sorted(settings):
        row = read(path)
        if row is None:
            print("\t".join((*setting, "0", *["does not fit"] * (len(COLUMNS) - 5))))
            continue
        again = read(repeat / path.name) if repeat and (repeat / path.name).exists() else None
        cells = dict(
            proofs=str(row["proofs"]),
            prove_ms=f"{row['prove_ms']:.1f}",
            repeat_ms=f"{again['prove_ms']:.1f}" if again else "",
            verify_ms=f"{row['verify_ms']:.1f}",
            proof_bytes=f"{row['proof_bytes']:.0f}",
            packed_words=str(row["packed_words"]),
            arithmetic_columns=str(row["arithmetic_columns"]),
            columns=str(row["columns"]),
        )
        print("\t".join((*setting, *(cells[c] for c in COLUMNS[4:]))))


main()
