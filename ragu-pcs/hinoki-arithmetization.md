# Hinoki's Arithmetization

Hinoki takes a Halo 2 circuit and does not prove it in its Plonkish form. A compiler turns the
circuit into a relation of Hinoki's own, over a witness of bits, and the prover proves that
relation. This page describes the relation as the prototype's source has it, at the halo2 revision
that the model names. The backend is experimental, and this is a description of what it does, not a
specification. [Hinoki's Measurements and Estimates](hinoki-measurements.md) has what the relation
costs to prove.

## The witness

The witness is one string of bits. It is committed packed, 128 bits to an element of the binary
field $\mathbb{F}_{2^{128}}$, under a hash-based code.

A *slot* is an interval of those bits, read as a little-endian integer and reduced into the Pallas
base field. Its width is fixed when the circuit is compiled. A slot may be a view of bits that
another slot already holds, so one bit of a wider slot is a slot too.

Every variable of the relation is a slot. So a value that the circuit confines to $w$ bits needs no
range check: a slot of width $w$ holds nothing else. The one exception is a slot of the field's
full width, 255 bits, which can hold an integer that is not below the modulus. Where such a slot
must be the canonical representative, the compiler adds a comparison with the modulus, one product
for each bit.

## From a Halo 2 circuit

The compiler reads the circuit by static synthesis, with no witness. It does four things that the
Plonkish form leaves to the prover or does not do.

- It specializes each gate at each row where the gate is active, with the selectors and the fixed
  cells substituted. The relation has an equation for each such row and no selector.
- It resolves each copy cycle to a single wire, its fixed and instance endpoints included. Cells
  that Halo 2 constrains to be equal are one slot, so there is no permutation argument.
- It infers each cell's width: from the gates that it recognizes as range checks or as the
  Boolean check of a running sum, from the bounds declared for the public inputs, and by
  propagation through equalities. A gate that only confines a cell to a power of two's range is
  then dropped, since the slot's width enforces it.
- It removes a private advice cell that an equation defines as a linear combination of other cells,
  where nothing else restricts the cell, and substitutes that combination wherever the cell is
  used. So such a cell takes no bits of the witness.

## Equations over Pallas

An *equation* says that a constant, plus a linear combination of slots, plus a sum of products, is
zero in the Pallas base field. A *product* is a coefficient times two or more linear forms in the
slots. A gate of degree $d$ compiles to products of up to $d$ forms, with no intermediate
variables, so the relation's degree is the circuit's.

The measured IronwoodJoinSplit compiles
to <!--fig:hinoki_equations-->18,836<!--/fig--> equations
with <!--fig:hinoki_products-->33,668<!--/fig--> products,
on <!--fig:hinoki_witness_bits_m-->3.70 million<!--/fig--> witness bits.

The prover batches the equations by random weights into one. Its linear part is a linear claim on
the slots. Its products are proved by one sum-check over Pallas, grouped by their degree, which
ends in the evaluations of the linear forms: more linear claims on the slots.

## Lookups

A lookup is into a fixed table by an index. The argument is LogUp over Pallas. The multiplicities
are slots of the same witness. A GKR reduction over Pallas checks the sum of reciprocals on the
side of the queries, and the table's side is a public linear form in the multiplicities.

The compiler recognizes two formats of table, of a row's index with two values and of the same
with an enabling flag, which are the formats of Sinsemilla's table of generators in the Orchard
circuit. A lookup into any other table is compiled to gates that select the row.

## The binary relation

A circuit may hand part of its work to a *binary relation* on further bits of the same witness:
the hashes, in the measured circuit, which
take <!--fig:hinoki_binary_bits_m-->1.30 million<!--/fig--> of its bits. Its bits are inputs and
the outputs of gates. A gate's output is $\ell + a \cdot b$ over $\mathbb{F}_2$, where $\ell$, $a$,
and $b$ are affine forms in earlier bits. So an XOR is free, and an AND is one gate and one bit.

The two relations meet in *bindings*. A binding names a contiguous group of the binary relation's
bits and a cell of the Halo 2 circuit, and compiles to an equation over Pallas: the slot that views
those bits equals the cell's value. A group of the field's full width must be canonical.

The gates are batched and proved by a sum-check over the binary field, whose final claims are on
the same committed bits.

## One opening

Every claim above is in the end a linear claim on the witness's bits. A claim on slots is one,
since a slot is a sum of its bits weighted by powers of two. A sum-check over Pallas, on the bits,
reduces the batch of these claims to one evaluation of the witness's multilinear extension at a
point of Pallas.

That evaluation has weights in Pallas and a commitment in the binary field. BitZ's exponent lift
joins them. The bits are laid out in a grid of rows and columns. For each column the prover sends
the integer sum of the rows' weights over the column's set bits. It proves that sum by a product
tree in $\mathbb{F}_{2^{128}}$: the leaf for a bit $b$ in a row of weight $w$ is $1 + (g^w - 1) b$,
so the root is $g$ to the sum. A row's weight is an element of Pallas, too wide for the sum to stay
below the group's order. So it is split into three digits of 86 bits, with a tree for each. GKR runs
down the trees and ends in a claim on the bits over the binary field. That claim and the binary
relation's share one opening of the commitment, by BEEP. [The shape of the
grid](hinoki-measurements.md#the-openings-profiles) is a parameter of the opening, and the
product trees are the largest stage of a proof.

The prototype can also mask the proof for zero knowledge. That part is experimental, and this page
does not describe it.

## Beside BitZ's paper and beside Kishu

BitZ as its paper gives it works over the integers. A multiplication in a field is an integer
relation with a quotient. A claim is taken modulo a random prime of about 113 bits before the
exponent lift, which then needs one tree for each column. Hinoki commits no quotients and opens over
Pallas itself, with three trees.

[Kishu](kishu-arithmetization.md) has the same shape as Hinoki in outline: a witness of small
digits, and constraints over them. The differences are in what is native. Kishu's commitment and
its constraints share a field of 64 bits, so it needs no lift. But its digits' ranges are proved by
a sum-check, its constraints have degree two, and Pallas arithmetic is emulated in limbs. Hinoki's
constraints are native to Pallas at the circuit's own degree and its ranges are free, and it pays
for the lift between the field of its constraints and the field of its commitment.
