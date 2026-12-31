"""The table of zakura-bench.sh, from the outputs of its rounds.

    python zakura-bench.py DIRECTORY > zakura-bench.tsv
    python zakura-bench.py --synthesis DIRECTORY > zakura-synthesis.tsv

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

With `--synthesis` the table is of the set that runs with the prover's trace on. Beside each
output is the run's error output, named .err, where the trace has a line before a proof's
synthesis and one after it, each with the time of day in nanoseconds. `synthesis` is the time
between the two. `traced_prove` is synthesis and proving together under the trace.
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
SYNTHESIS_COLUMNS = (
    "statement",
    "notes",
    "hash",
    "levels",
    "rounds",
    "samples",
    "synthesis_mean_ms",
    "synthesis_se_ms",
    "synthesis_median_ms",
    "traced_prove_mean_ms",
    "traced_prove_se_ms",
)
STAGE = re.compile(r"^full_bitz completed fp64 synthesis( start)? ns=(\d+)$", re.MULTILINE)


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


def synthesis_table(directory):
    outputs = {}
    for output in sorted(pathlib.Path(directory).glob("*/*.out")):
        outputs.setdefault(output.stem, []).append(output)
    assert outputs, f"{directory}: no outputs"
    rows = []
    for label, files in outputs.items():
        match = LABEL.fullmatch(label)
        assert match, f"{label}: not a benchmark's label"
        statement, notes, hash_name, levels, least, tag = match.groups()
        assert not least and not tag, f"{label}: not the statement's own layout and profile"
        syntheses, proves = [], []
        for output in files:
            text = output.read_text(errors="replace")
            assert f"hash suite {hash_name}\n" in text, f"{output}: another hash"
            runs = RUN.findall(text)
            assert [int(run[0]) for run in runs] == list(range(len(runs))), f"{output}: runs"
            assert len(runs) > 1, f"{output}: no measured proof"
            stages = STAGE.findall(output.with_suffix(".err").read_text(errors="replace"))
            # A proof has the line before its synthesis and then the one after it.
            assert [start for start, _ in stages] == [" start", ""] * len(runs), (
                f"{output}: the trace's lines do not pair with the proofs"
            )
            times = [int(ns) for _, ns in stages]
            spans = [(end - begin) / 1e6 for begin, end in zip(times[::2], times[1::2])]
            assert all(span > 0 for span in spans), f"{output}: a synthesis that takes no time"
            syntheses.extend(spans[1:])
            proves.extend(float(run[2]) for run in runs[1:])
        synthesis, prove = mean_se_median(syntheses), mean_se_median(proves)
        rows.append(
            (
                (STATEMENTS.index(statement), int(notes), hash_name, -int(levels)),
                (
                    statement,
                    notes,
                    hash_name,
                    levels,
                    str(len(files)),
                    str(len(syntheses)),
                    f"{synthesis[0]:.2f}",
                    f"{synthesis[1]:.3f}",
                    f"{synthesis[2]:.2f}",
                    f"{prove[0]:.1f}",
                    f"{prove[1]:.2f}",
                ),
            )
        )
    print("\t".join(SYNTHESIS_COLUMNS))
    for _, row in sorted(rows):
        print("\t".join(row))


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--synthesis":
        synthesis_table(sys.argv[2])
    elif len(sys.argv) == 2:
        table(sys.argv[1])
    else:
        sys.exit(__doc__)
