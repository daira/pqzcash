"""The tables of zakura-sizes.sh, from its logs and from the output of the policy map's test.

    python zakura-sizes.py table DIRECTORY > zakura-sizes.tsv
    python zakura-sizes.py map < TEST_OUTPUT > zakura-policy-map.tsv
    python zakura-sizes.py relation DIRECTORY > zakura-relation-counts.tsv
    python zakura-sizes.py census DIRECTORY > zakura-census.tsv
    python zakura-sizes.py hashes DIRECTORY > zakura-hash-calls.tsv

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

A row of the third table is a statement's relation by kind, from a run that was accepted.
`bits` is the witness's bits, of which those from `binary_start` on are the binary relation's.
`products` is the products of the equations over the field, and `rows` and `advice_len` are of
the Halo 2 side. `final_lanes` is the first fold of 16 times the opening's second fold.

A row of the fourth table is what the regions of one name add to a statement's relation:
how many regions have the name, and the witness bits, products, and equations that their
gates write. A name in brackets is no region: the lookups, or what the compiler writes after
the gates, which is mostly the binary relation. A statement's rows sum to its relation's
counts.

A row of the fifth table is the hash calls of one kind, on messages of one length, in a
statement's binary relation: how many there are, and the bits of the binary relation that
they add. A kind that begins `one compression` is each compression by itself, with a
length of 0, and the calls' bits have the compressions' bits in them.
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


RELATION_COLUMNS = (
    "hash",
    "levels",
    "statement",
    "notes",
    "packed_log",
    "data_words",
    "final_lanes",
    "bits",
    "binary_start",
    "equations",
    "products",
    "bit_products",
    "slots",
    "rows",
    "advice_len",
    "binary_bits",
    "binary_gates",
    "binary_products",
)
RELATION_STATEMENTS = (*STATEMENTS, "orchard-recovery", "sapling-recovery")
LANES = re.compile(
    r"count policy packed_log=(\d+) data_words=(\d+) message_end=\d+ final_lanes=(\d+) "
)
RELATION = re.compile(r"count relation ((?:\w+=\d+ ?)+)")


def relation(directory):
    logs = sorted(pathlib.Path(directory).glob("*/*.log"))
    assert logs, f"{directory}: no logs"
    rows = []
    for log in logs:
        text = log.read_text(errors="replace")
        head, status = HEAD.match(text), STATUS.search(text)
        assert head and status, f"{log}: not a complete log of zakura-sizes.sh"
        hash_name, levels, statement, _, notes, _ = head.groups()
        if status.group(1) != "0":
            # A domain size with too few rows, after which the next size was tried.
            assert "NotEnoughRowsAvailable" in text, f"{log}: a run that failed"
            continue
        assert f"hash suite {hash_name}\n" in text, f"{log}: another hash than {hash_name}"
        policies, relations = set(LANES.findall(text)), set(RELATION.findall(text))
        assert len(policies) == 1 and len(relations) == 1, f"{log}: not one policy and relation"
        counts = dict(item.split("=") for item in relations.pop().split())
        packed_log, data_words, final_lanes = policies.pop()
        counts.update(packed_log=packed_log, data_words=data_words, final_lanes=final_lanes)
        key = (RELATION_STATEMENTS.index(statement), int(notes))
        rows.append(
            (key, (hash_name, levels, statement, notes, *(counts[c] for c in RELATION_COLUMNS[4:])))
        )
    assert len({key for key, _ in rows}) == len(rows), f"{directory}: a statement counted twice"
    print("\t".join(RELATION_COLUMNS))
    for _, row in sorted(rows):
        print("\t".join(row))


CENSUS = re.compile(r"count region\t([^\t\n]*)\t(\d+)\t(-?\d+)\t(-?\d+)\t(-?\d+)$", re.MULTILINE)


def census(directory):
    logs = sorted(pathlib.Path(directory).glob("*/*.log"))
    assert logs, f"{directory}: no logs"
    rows = []
    for log in logs:
        text = log.read_text(errors="replace")
        head, status = HEAD.match(text), STATUS.search(text)
        assert head and status, f"{log}: not a complete log of zakura-sizes.sh"
        hash_name, levels, statement, _, notes, _ = head.groups()
        if status.group(1) != "0":
            assert "NotEnoughRowsAvailable" in text, f"{log}: a run that failed"
            continue
        regions = sorted(set(CENSUS.findall(text)))
        assert regions, f"{log}: no census"
        assert len({name for name, *_ in regions}) == len(regions), f"{log}: a region twice"
        key = (RELATION_STATEMENTS.index(statement), int(notes))
        rows += [(key, (hash_name, levels, statement, notes, *region)) for region in regions]
    print("hash\tlevels\tstatement\tnotes\tregion\tregions\tbits\tproducts\tequations")
    for _, row in sorted(rows):
        print("\t".join(row))


HASH = re.compile(r"count hash\t([^\t\n]*)\t(\d+)\t(\d+)\t(\d+)$", re.MULTILINE)


def hashes(directory):
    logs = sorted(pathlib.Path(directory).glob("*/*.log"))
    assert logs, f"{directory}: no logs"
    rows = []
    for log in logs:
        text = log.read_text(errors="replace")
        head, status = HEAD.match(text), STATUS.search(text)
        assert head and status, f"{log}: not a complete log of zakura-sizes.sh"
        hash_name, levels, statement, _, notes, _ = head.groups()
        if status.group(1) != "0":
            assert "NotEnoughRowsAvailable" in text, f"{log}: a run that failed"
            continue
        calls = sorted(set(HASH.findall(text)), key=lambda c: (c[0], int(c[1])))
        assert calls, f"{log}: no hash calls"
        assert len({c[:2] for c in calls}) == len(calls), f"{log}: a kind of call twice"
        key = (RELATION_STATEMENTS.index(statement), int(notes))
        rows += [(key, (hash_name, levels, statement, notes, *call)) for call in calls]
    print("hash\tlevels\tstatement\tnotes\tkind\tmessage_bits\tcalls\tbits")
    for _, row in sorted(rows, key=lambda r: r[0]):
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
    elif sys.argv[1] == "relation":
        relation(sys.argv[2])
    elif sys.argv[1] == "census":
        census(sys.argv[2])
    elif sys.argv[1] == "hashes":
        hashes(sys.argv[2])
    else:
        sys.exit(__doc__)
