# Circuit Checks

## Pallas circuit reduction

The verifier batches the Pallas equations with transcript challenges. A multiplication constraint
$xy = z$ contributes the product $xy$ and a linear term $-z$. The gate sum-check reduces batched
products to evaluations of their factors. Hinoki compiles the split Sinsemilla lookup into factored
Pallas equations, so the same gate masks cover its messages.

The reduction leaves a claim about a weighted sum of witness-slot values. The bit sum-check projects
the slot weights to bit positions and carries mask corrections into the opening.

## Masked fp64 bit sum-check

Hinoki runs the bit sum-check in $\mathbb{F}_{q^2}$, with basis $(1, u)$ and $u^2 = 2$. To relate it
to the Pallas claim, the prover represents each Pallas slot weight $w_i$ and the value $x_i$ in that
slot by their 20-bit digits. Write $D_b = 2^{20}$ and let $w_{i,h}$ and $x_{i,l}$ denote the digits.
Each weight uses 13 digits, and a slot uses only the digits its width requires. Grouping the
products by powers of $D_b$ gives 25 bridge sums $S_0,\ldots,S_{24}$.

$$
\begin{gathered}
S_k = \sum_i \sum_{h+l=k} w_{i,h} \, x_{i,l}, \\[4pt]
\sum_i w_i x_i = \sum_k D_b^k S_k \quad \text{in } \Fp.
\end{gathered}
$$

For $n$ slot digits in total, each sum is at most $n(D_b - 1)^2$. Key generation sets the width
to the bit length of this bound, with a minimum of one bit, and rejects widths above 63 bits.

The prover XORs each sum with a committed pad of that width and sends it in eight bytes. The
verifier rejects masked sums that exceed the chosen width. It absorbs the masked sums and derives
coefficients in $\mathbb{F}_{q^2}$ to batch them. The bit sum-check reduces that batched claim to a
weighted evaluation of the bit table at an extension-field point, with corrections for the committed
pads. The round messages are additively masked.

The bridge sums must reconstruct the Pallas claim. The terminal claim must match the bits under
the witness commitment.

## Binary hash checks

If the circuit includes binary gates, the application supplies them at key generation and binds bit
intervals to Halo 2 cells. For Ironwood, the Pallas circuit recomputes the note commitment
coordinate `cmx` and uses the note's `rho`. The binary circuit hashes `cmx || rho` and follows the
supplied BLAKE2s-256 Merkle path. It also checks the delegated BLAKE2b calls. The circuit constrains
the computed root to the public anchor for a nonzero input. The note-tree anchor and the witness
commitment $R_0$ authenticate different objects.

| Pool | Tag | Leaf fields in order | Leaf bytes | Parent layers |
| --- | --- | --- | ---: | --- |
| Ironwood | `ZcashIRW` | `cmx`, `rho` | 64 | 0–31 |
| Orchard | `ZcashORC` | `cmx`, `rho`, `epk`, ciphertext prefix | 148 | 0–26 |
| Sapling | `ZcashSAP` | `cmu`, `epk`, ciphertext prefix | 116 | 0–26 |

The Orchard and Sapling circuits assume depth 27. Their leaves include the 32-byte `epk` and the
first 52 ciphertext bytes.

All three pools use their tags for personalization and `LE32(layer) || LE32(position)` as salt.
Leaves use layer 255 and the original position, counting dummy outputs. A parent uses its leftmost
leaf's position. It hashes the two child digests in order, or just the left digest if the right
child is absent. Ironwood binds the root in three little-endian 96-bit limbs, with 32 zero bits at
the top of the last limb.

The separated layout checks the hash bytes against canonical Pallas encodings in the binary opening.
Selected wrapping word additions use Pallas equations. The binary-only columns share the witness
commitment and skip arithmetic bit sum-check and row-fold work. A comparison with $p$ keeps each
255-bit binding canonical.
