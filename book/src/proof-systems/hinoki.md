# Hinoki

Tal Derei's [Hinoki](https://github.com/zakura-core/common/tree/main/crates/hinoki) is a hash-based
proof system for Halo 2 circuits. It uses BitZ for the commitment and reduction and BEEP for the
opening. It produces a single proof without accumulation.

Hinoki compiles the circuit's gates, lookups, and copy constraints into equations over the Pallas
base field. A masked bit sum-check over a quadratic extension of the fp64 field connects these
equations to the committed witness. A circuit can also check hashes over a binary field. Both
checks use the same witness bits and share one opening.

[Hinoki's Arithmetization](hinoki/arithmetization.md) describes the compiled relation. [Hinoki's
Protocol](hinoki/protocol.md) follows a proof from key generation to verification and gives the
[Bonsai payment benchmarks](hinoki/protocol/performance.md#bonsai-payments). [Hinoki's Measurements
and Estimates](hinoki/measurements.md) has the study's own measurements of the application
statements, and the inputs to the [PCS frontier](pcs-frontier.md#hinoki) comparison.
