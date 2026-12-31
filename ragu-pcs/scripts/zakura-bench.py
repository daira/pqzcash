"""The table of zakura-bench.sh, from the outputs of its rounds.

    python zakura-bench.py DIRECTORY > zakura-bench.tsv

DIRECTORY holds one directory for each round, and a round holds one output for each benchmark,
named STATEMENT-NOTES-HASH-LEVELS.out. A benchmark that was given a least layout of 2^LOG
words has -minLOG after the levels, and one that was given another opening profile than the
statement's own has -profile and the profile after that. A row is one benchmark over all
the rounds. A run's first proof is a warm-up, and is left out.

The times are in milliseconds. `prove` is synthesis and proving together, as the benchmark
reports them, and `verify` is decoding a proof and verifying it. `se` is the standard error of
the mean over the samples. It does not include the drift between rounds. `packed_words` is the
layout's size in words of 128 bits. `profile` is `own` for the statement's own opening
profile, and otherwise the profile as zakura-sizes.sh writes one.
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
    "profile",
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
STATEMENTS = ("join-split", "ijs-with-bonsai-lite", "orchard-recovery", "sapling-recovery")
LABEL = re.compile(r"(.+)-(\d+)-(blake2s|blake3)-(\d+)(?:-min(\d+))?(?:-profile(.+))?")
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
        statement, notes, hash_name, levels, least, tag = match.groups()
        # The label has a profile's `~` and `,` as underscores.
        profile = "{}~{},{},{}".format(*tag.split("_")) if tag else "own"
        sizes, proves, verifies, layouts = [], [], [], set()
        for output in files:
            text = output.read_text(errors="replace")
            # The binary names the hash and the depth that it was built with.
            assert f"hash suite {hash_name}\n" in text, f"{output}: another hash"
            if statement in ("join-split", "ijs-with-bonsai-lite"):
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
        if least:
            assert layouts == {str(1 << int(least))}, f"{label}: layout {layouts}"
        prove, verify = mean_se_median(proves), mean_se_median(verifies)
        key = (
            STATEMENTS.index(statement),
            int(notes),
            hash_name,
            -int(levels),
            profile != "own",
            int(least or 0),
        )
        rows.append(
            (
                key,
                (
                    statement,
                    notes,
                    hash_name,
                    levels,
                    profile,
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
