# Hinoki

Hinoki is a prototype by Tal Derei of a hash-based proof system for Halo 2 circuits: BitZ's
commitment and reduction, from [BitZ](https://eprint.iacr.org/2026/2141), with BEEP for the
opening, as a backend in [zcash/halo2#1021](https://github.com/zcash/halo2/pull/1021). It compiles
a circuit's gates, lookups, and copy constraints into equations over the Pallas base field, on
variables that are intervals of one committed string of bits. It proves those equations by
sum-checks over Pallas, and a circuit's hashes by a sum-check over the binary field on the same
bits. It is one proof with no accumulation. It has a masking of the proof for zero knowledge, which
is experimental. Its latest revision adds a second prover, which runs the bit sum-check over a
64-bit field.

Unlike every other family in the comparison but one, Hinoki exists and is measured, on its circuit
for the IronwoodJoinSplit in [zcash/orchard#605](https://github.com/zcash/orchard/pull/605). Its
own documentation says that it still needs a soundness analysis.

[Hinoki's Arithmetization](hinoki/arithmetization.md) describes the relation that it proves, and
how a Halo 2 circuit becomes one. [Hinoki's Measurements and Estimates](hinoki/measurements.md) has
the measured circuit at several profiles of its opening, what each stage of a proof follows, and
the model's estimates for circuits that the prototype does not build. The
frontier page's [Hinoki section](pcs-frontier.md#hinoki) says which configurations it plots, and on
what terms.
