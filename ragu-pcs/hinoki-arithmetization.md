# Hinoki's Arithmetization

Hinoki compiles a Halo 2 circuit into equations over the Pallas base field and optional binary
gates. Both read from one committed string of bits. [Hinoki's
Protocol](../book/src/proof-systems/hinoki/protocol.md) describes how the prover checks them.

## The witness

The prover packs 128 bits into each element of the binary field $\mathbb{F}_{2^{128}}$.

A *slot* is an interval of those bits, read as a little-endian integer and reduced into the Pallas
base field. Its width is fixed when the circuit is compiled. A slot may be a view of bits that
another slot already holds, so one bit of a wider slot is a slot too.

A slot of width $w$ holds an integer below $2^w$. For $w < 255$ this enforces the range directly.
A 255-bit slot can also hold an integer at least as large as the Pallas modulus. When a binding
needs the canonical representative, the compiler adds a comparison with the modulus.

## From a Halo 2 circuit

The compiler reads the layout by static synthesis, without a witness.

- It substitutes selectors and fixed cells into each gate at the rows where the gate is active.
- It resolves copy constraints by identifying equal cells. They share a value, so the proof needs
  no permutation argument.
- It infers widths from range checks, running sums, and public input bounds. A circuit can also
  declare a width for a whole advice column with `require_advice_width`. The bound follows copies.
- By default, it inlines eligible private advice. If an equation defines an unrestricted cell $x$
  as $kx + f = 0$, where $k$ is a nonzero constant and $f$ is independent of $x$, the compiler can
  substitute $-f/k$ for $x$. It checks that each use stays within degree six and 64 terms.

## Equations over Pallas

An *equation* says that a constant, plus a linear combination of slots, plus a sum of products, is
zero in the Pallas base field. A *product* is a coefficient times two or more linear forms in the
slots. The compiler groups products by degree. The verifier derives weights from the transcript
to batch the equations. A masked gate sum-check reduces the products to evaluations of their
factors. Together with the linear terms, these give one weighted sum of slot values.

## Lookups

Hinoki checks the entire lookup tuple. For a Sinsemilla table, `lookup_with_key` identifies the
index in `(index, x, y)` or the flag and index in `(enabled, index, x, y)`. The compiler checks for
all 1,024 indices and, in the second form, an all-zero disabled row. It splits the index into
groups of three, three, and four bits, starting at the low end. Products within each group let
the compiler express both output coordinates as factored Pallas equations.

A complete power-of-two range table can reduce to a slot width. A complete four-bit XOR table
uses bit equations for the result and its high bit. Other lookups, including indexed lookups
without the key declaration, use one selector bit per distinct table row for each query.

## The binary relation

A circuit can check hashes with binary gates on the same witness. A gate's output is
$\ell + a \cdot b$ over $\mathbb{F}_2$, where $\ell$, $a$, and $b$ are affine forms in earlier
bits. XOR needs no gate. An ordinary product gets a committed output bit. Temporary products
can instead feed later gates without taking up witness bits.

A *binding* identifies a group of binary wires with a Halo 2 cell. The compiler can enforce it
with a Pallas equality. In a separated layout, the binary opening checks the binding bit by bit
against the cell's canonical encoding. Binary-only columns skip the arithmetic bit sum-check and
row folds.

## One opening

Hinoki splits the Pallas slot weights and values into 20-bit digits. Their products give 25
bounded sums. The prover masks these sums, and the verifier batches them for a bit sum-check
over $\mathbb{F}_{q^2}$, where $q = 2^{64} - 59$.

The sum-check point gives a weight for each row and each column of the witness. In each arithmetic
column, the set bits select the row weights to add. The two base-field coordinates of these weights
give two integer sums per column. A product tree checks each sum in $\mathbb{F}_{2^{128}}$. Let $g$
generate its multiplicative group. For a bit $b$ and a lifted coordinate $d$, the factor
$1 + (g^d - 1)b$ contributes either $1$ or $g^d$, so the root is $g$ raised to the sum.

GKR reduces these trees and the checks on the masked sums to a binary claim on witness and pad
bits. Any binary gate claim joins it. Ring switching turns the result of the opening sum-check
into a single packed inner product, which BEEP authenticates.

## Beside BitZ's paper and beside Kishu

BitZ as its paper gives it works over the integers. A multiplication in a field is an integer
relation with a quotient. A claim is taken modulo a random prime of about 113 bits before the
exponent lift, which then needs one tree for each column. Hinoki keeps the circuit equations in
Pallas. It sends masked quotients to check the bridge back to Pallas with three prime fingerprints
and to check the two fp64 coordinates of the bit sum-check's terminal claim.

[Kishu](kishu-arithmetization.md) uses one 64-bit field for both constraints and commitments. It
proves digit ranges by sum-check and checks Pallas multiplications over limbs or with prime
fingerprints. Hinoki enforces short ranges by slot widths and pays for the conversion from
Pallas to the binary commitment field.
