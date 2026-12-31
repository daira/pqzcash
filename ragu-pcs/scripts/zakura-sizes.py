"""The tables of zakura-sizes.sh, from its logs and from the output of the policy map's test.

    python zakura-sizes.py table DIRECTORY > zakura-sizes.tsv
    python zakura-sizes.py map < TEST_OUTPUT > zakura-policy-map.tsv

A row of the first table is one run: a statement of some number of notes, under one opening
profile, at one domain size of the Halo 2 side. `accepted` says whether a key was compiled and
a proof was made and verified. Otherwise `reason` says why not: `rows` if the domain size has
too few rows, in which case the next size was tried; `policy` if the opening's policy refuses
its parameters; `domain` if the statement does not fit the largest layout; `other` for anything
else. The policy refuses parameters under which it would disclose more values than the mask has
pad words. It also refuses a statement that is a little over the largest layout, and the
table's refusals are all of that kind.

The sizes are in packed words of 128 bits. `data_words` is what the statement occupies,
`message_end` is that with the pad words, in whole blocks of the final fold, and `views` is
the number of values that the opening discloses. A proof's size varies a little from run to
run, with the positions that are queried.
"""

import pathlib
import re
import sys

COLUMNS = (
    "hash",
    "levels",
    "statement",
    "profile",
    "notes",
    "rows",
    "accepted",
    "reason",
    "packed_log",
    "data_words",
    "message_end",
    "first_queries",
    "second_queries",
    "views",
    "proof_bytes",
)
STATEMENTS = ("plain", "ijs-with-bonsai-lite")
HEAD = re.compile(
    r"sizes variant=(\S+)-(\d+) statement=(\S+) profile=(\S+) notes=(\d+) rows=(\d+)\n"
)
STATUS = re.compile(r"^sizes status=(\d+)$", re.MULTILINE)
POLICY = re.compile(
    r"count policy packed_log=(\d+) data_words=(\d+) message_end=(\d+) final_lanes=\d+ "
    r"queries=(\d+)\+(\d+) positions=\d+\+\d+ views=(\d+)"
)
PROOF = re.compile(r"^recovery run=0 bytes=(\d+) ", re.MULTILINE)
REASONS = (
    ("NotEnoughRowsAvailable", "rows"),
    ("invalid BEEP parameters", "policy"),
    ("invalid BitZ witness shape", "domain"),
    ("do not fit the witness geometry", "domain"),
)


def run(log):
    text = log.read_text(errors="replace")
    head, status = HEAD.match(text), STATUS.search(text)
    assert head and status, f"{log}: not a complete log of zakura-sizes.sh"
    hash_name, levels, statement, profile, notes, rows = head.groups()
    policy, proof = POLICY.search(text), PROOF.search(text)
    accepted = status.group(1) == "0"
    if accepted:
        assert policy and proof, f"{log}: no policy or no proof in an accepted run"
        # The binary names the hash and the depth that it was built with.
        assert f"hash suite {hash_name}\n" in text, f"{log}: another hash than {hash_name}"
        assert f"join-split tree depth {levels}\n" in text, f"{log}: another depth than {levels}"
        reason, sizes, proof_bytes = "", policy.groups(), proof.group(1)
    else:
        reason = next((name for mark, name in REASONS if mark in text), "other")
        sizes, proof_bytes = ("",) * 6, ""
    key = (hash_name, -int(levels), STATEMENTS.index(statement), profile, int(notes), int(rows))
    return key, (
        hash_name,
        levels,
        statement,
        profile,
        notes,
        rows,
        "yes" if accepted else "no",
        reason,
        *sizes,
        proof_bytes,
    )


def table(directory):
    logs = sorted(pathlib.Path(directory).glob("*/*.log"))
    assert logs, f"{directory}: no logs"
    print("\t".join(COLUMNS))
    for _, row in sorted(run(log) for log in logs):
        print("\t".join(row))


def policy_map(lines):
    # The test prints its first line after its own name, on one line.
    rows = [line.split("map\t", 1)[1].rstrip("\n") for line in lines if "map\t" in line]
    assert rows and rows[0].startswith("packed_log\t"), "no map in the test's output"
    print("\n".join(rows))


if __name__ == "__main__":
    if sys.argv[1] == "table":
        table(sys.argv[2])
    elif sys.argv[1] == "map":
        policy_map(sys.stdin)
    else:
        sys.exit(__doc__)
