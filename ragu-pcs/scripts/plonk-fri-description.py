#!/usr/bin/env python3
"""Decode a circuit description of the PLONK-FRI backend of zcash/halo2#1016.

The backend's `ReferenceKey::circuit_description` writes a magic, the key's digest, and the
constraint system: the constraint degree; the numbers of fixed, advice, and instance columns;
the columns of the copy permutation; the gates; and the lookups, each a list of input
expressions and a list of table expressions. An expression is a postfix program of steps: a
constant, a query of a column at a rotation, a negation, an addition, a multiplication, or a
scaling by a constant.

This prints the counts that an estimate of the prover's work and the proof's size needs. Give
it the path of a description, such as the one that zcash/orchard#605 pins at
`src/circuit_data/circuit_description_ironwood_recovery`.
"""

import struct
import sys
from collections import Counter

MAGIC = b"H2FRID01"
DIGEST_BYTES = 64
FIELD_BYTES = 32
CONSTANT, FIXED, ADVICE, INSTANCE, NEGATE, ADD, MULTIPLY, SCALE = range(8)
KIND = {FIXED: "fixed", ADVICE: "advice", INSTANCE: "instance"}


class Reader:
    def __init__(self, data):
        self.data, self.at = data, 0

    def take(self, n):
        out = self.data[self.at : self.at + n]
        assert len(out) == n, "the description ends early"
        self.at += n
        return out

    def u32(self):
        return struct.unpack("<I", self.take(4))[0]


def expression(reader, steps, queries):
    """Read one expression, counting its steps by kind and its queries by (kind, rotation)."""
    for _ in range(reader.u32()):
        tag = reader.take(1)[0]
        steps[tag] += 1
        if tag in (CONSTANT, SCALE):
            reader.take(FIELD_BYTES)
        elif tag in KIND:
            column = reader.u32()
            rotation = struct.unpack("<i", reader.take(4))[0]
            queries.add((tag, column, rotation))
        else:
            assert tag in (NEGATE, ADD, MULTIPLY), f"unknown step {tag}"


def expressions(reader, steps, queries):
    count = reader.u32()
    for _ in range(count):
        expression(reader, steps, queries)
    return count


def main(path):
    reader = Reader(open(path, "rb").read())
    assert reader.take(len(MAGIC)) == MAGIC, "not a circuit description"
    reader.take(DIGEST_BYTES)
    degree, fixed, advice, instance = (reader.u32() for _ in range(4))
    copy = [(reader.take(1)[0], reader.u32()) for _ in range(reader.u32())]
    steps, queries = Counter(), set()
    gates = expressions(reader, steps, queries)
    gate_steps = Counter(steps)
    lookups = []
    for _ in range(reader.u32()):
        inputs = expressions(reader, steps, queries)
        table = expressions(reader, steps, queries)
        lookups.append((inputs, table))
    assert reader.at == len(reader.data), "bytes are left over"

    rotations = Counter(rotation for _, _, rotation in queries)
    print(f"bytes\t{len(reader.data)}")
    print(f"degree\t{degree}")
    print(f"fixed columns\t{fixed}")
    print(f"advice columns\t{advice}")
    print(f"instance columns\t{instance}")
    print(f"copy columns\t{len(copy)}")
    print(f"gate polynomials\t{gates}")
    print(f"multiplications in the gates\t{gate_steps[MULTIPLY] + gate_steps[SCALE]}")
    print(f"additions in the gates\t{gate_steps[ADD] + gate_steps[NEGATE]}")
    print(f"lookups\t{len(lookups)}")
    print(f"lookup widths\t{' '.join(str(inputs) for inputs, _ in lookups)}")
    print(f"multiplications in the lookups\t{steps[MULTIPLY] + steps[SCALE] - gate_steps[MULTIPLY] - gate_steps[SCALE]}")
    print(f"queried cells\t{len(queries)}")
    print(f"advice cells queried\t{sum(1 for kind, _, _ in queries if kind == ADVICE)}")
    print(f"rotations\t{' '.join(f'{r}:{n}' for r, n in sorted(rotations.items()))}")


if __name__ == "__main__":
    main(sys.argv[1])
