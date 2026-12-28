# Hinoki's Protocol

Hinoki is a hash-based, multivariate sum-check prover built with the BitZ PCS and BEEP. The pages
in this chapter follow one proof through its stages, in the order in which the prover sends them.

## Proof at a glance

Let $\Fp$ be the Pallas base field, with $p$ a 255-bit prime, $q = 2^{64} - 59$ the fp64 prime, and
$B = \mathbb{F}_{2^{128}}$ the binary field. Pallas handles the circuit equations. The bit sum-check
runs over $\mathbb{F}_{q^2}$, and the packed witness is committed and opened over $B$.

| Stage | What the verifier carries forward |
| --- | --- |
| Commit | A Merkle root, mixer seed, and two binding evaluations of the masked message. |
| Check the circuit | A masked Pallas claim, bounded bridge sums, and the terminal claim of the fp64 bit sum-check. |
| Bridge fields | GKR reduces the integer folds, prime fingerprints, and fp64 recomposition to a binary claim on witness and pad bits. |
| Switch to packed words | The binary circuit claim, if present, joins the GKR claim. A binary sum-check and ring switching give $\sum_i q_i M_i = t$ over $B$. |
| Authenticate | BEEP checks the packed claim against the witness root. |

Both parties derive the challenges in proof order with Fiat–Shamir.

- [Key Generation and Witness Synthesis](protocol/key-generation.md)
- [Packing and Commitment](protocol/packing.md)
- [Circuit Checks](protocol/circuit-checks.md)
- [Integer Folds, Fingerprints, and GKR](protocol/integer-folds.md)
- [Binary Sum-Check and Ring Switching](protocol/ring-switching.md)
- [BEEP Authentication](protocol/beep.md)
- [Sizes and Parameter Choices](protocol/sizes.md)
- [Application Circuits and Reported Performance](protocol/performance.md)
- [Zero Knowledge](protocol/zero-knowledge.md)
- [Security](protocol/security.md)

## References

- Remco Bloemen, Albert Garreta, Marcin Kostrzewa, Shreyas Londhe, Lev
  Soukhanov, and John Wu. *BitZ: proofs and commitments in arbitrary rings
  through binary fields*. Cryptology ePrint Archive, 2026/2141.
- Remco Bloemen and Albert Garreta. *BEEP: IOPPs from List Decoding with Better
  Elimination of Pretenders*. Cryptology ePrint Archive, 2026/2930.
- Eli Ben-Sasson, Iddo Bentov, Yoni Horesh, and Michael Riabzev. *Fast
  Reed–Solomon Interactive Oracle Proofs of Proximity*. ICALP 2018.
- Matteo Frigo and abhi shelat. *Longfellow ZK*. Internet-Draft, draft-irtf-cfrg-longfellow-00.
- Matteo Frigo and abhi shelat. *Sumcheck bit packing*. Cryptology ePrint
  Archive, 2026/2770.
