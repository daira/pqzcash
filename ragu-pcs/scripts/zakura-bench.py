"""The table of zakura-bench.sh, from the outputs of its rounds.

    python zakura-bench.py DIRECTORY > zakura-bench.tsv

DIRECTORY holds one directory for each round, and a round holds one output for each benchmark,
named STATEMENT-NOTES-HASH-LEVELS.out. A row is one benchmark over all the rounds. A run's
first proof is a warm-up, and is left out.

The times are in milliseconds. `prove` is synthesis and proving together, as the benchmark
reports them, and `verify` is decoding a proof and verifying it. `se` is the standard error of
the mean over the samples. It does not include the drift between rounds. `packed_words` is the
layout's size in words of 128 bits.
"""

import pathlib
import re
import statistics
import sys

COLUMNS = (
    "statement",
    "notes",
    "hash",
    "levels",
    "packed_words",
    "rounds",
    "samples",
    "prove_mean_ms",
    "prove_se_ms",
    "prove_median_ms",
    "verify_mean_ms",
    "verify_se_ms",
    "verify_median_ms",
    "proof_bytes_median",
)
STATEMENTS = ("join-split", "ijs_with_bonsai_lite", "orchard-recovery", "sapling-recovery")
LABEL = re.compile(r"(.+)-(\d+)-(blake2s|blake3)-(\d+)")
RUN = re.compile(
    r"^recovery run=(\d+) bytes=(\d+) synthesis_prove_ms=([0-9.]+) decode_verify_ms=([0-9.]+)$",
    re.MULTILINE,
)
LAYOUT = re.compile(r" layout notes=\d+ packed_words=(\d+)")


def mean_se_median(values):
    return (
        statistics.fmean(values),
        statistics.stdev(values) / len(values) ** 0.5,
        statistics.median(values),
    )


def table(directory):
    outputs = {}
    for output in sorted(pathlib.Path(directory).glob("*/*.out")):
        outputs.setdefault(output.stem, []).append(output)
    assert outputs, f"{directory}: no outputs"
    rows = []
    for label, files in outputs.items():
        match = LABEL.fullmatch(label)
        assert match, f"{label}: not a benchmark's label"
        statement, notes, hash_name, levels = match.groups()
        sizes, proves, verifies, layouts = [], [], [], set()
        for output in files:
            text = output.read_text(errors="replace")
            # The binary names the hash and the depth that it was built with.
            assert f"hash suite {hash_name}\n" in text, f"{output}: another hash"
            if statement in ("join-split", "ijs_with_bonsai_lite"):
                assert f"join-split tree depth {levels}\n" in text, f"{output}: another depth"
            layouts.update(LAYOUT.findall(text))
            runs = RUN.findall(text)
            assert [int(run[0]) for run in runs] == list(range(len(runs))), f"{output}: runs"
            assert len(runs) > 1, f"{output}: no measured proof"
            for _, size, prove, verify in runs[1:]:
                sizes.append(int(size))
                proves.append(float(prove))
                verifies.append(float(verify))
        assert len(layouts) == 1, f"{label}: layouts {sorted(layouts)}"
        prove, verify = mean_se_median(proves), mean_se_median(verifies)
        key = (STATEMENTS.index(statement), int(notes), hash_name, -int(levels))
        rows.append(
            (
                key,
                (
                    statement,
                    notes,
                    hash_name,
                    levels,
                    layouts.pop(),
                    str(len(files)),
                    str(len(proves)),
                    f"{prove[0]:.1f}",
                    f"{prove[1]:.2f}",
                    f"{prove[2]:.1f}",
                    f"{verify[0]:.2f}",
                    f"{verify[1]:.2f}",
                    f"{verify[2]:.2f}",
                    f"{statistics.median(sizes):.0f}",
                ),
            )
        )
    print("\t".join(COLUMNS))
    for _, row in sorted(rows):
        print("\t".join(row))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    table(sys.argv[1])
