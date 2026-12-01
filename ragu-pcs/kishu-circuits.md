# Writing Kishu circuits

[Kishu's Arithmetization](kishu-arithmetization.md) defines what a node's circuit is written over: a
witness of bits and tribits, and constraints of degree two over them. This page is about
expressing a computation in that arithmetization, and what it costs.

Nothing on this page is part of Kishu as a proof system. How a value is held in digits, how a hash
is laid out, and how arithmetic in a field larger than Kishu's own is checked are techniques, and a
circuit's writer may use others. The page describes the ones that the study's circuits use and that
its model prices. Every figure is the model's
([Regenerating the Study's Numbers](REGENERATING.md)).

## What the writer pays

As a rule of thumb, <!--guard:digit_cost_rule:c35a3c-->costs are counted in doodads, a unit of about
ten word multiplications on the prover. A digit costs its bits plus a
half: <!--fig:bit_doodads-->1.5<!--/fig--> for a bit and <!--fig:tribit_doodads-->3.5<!--/fig--> for
a tribit. With zero knowledge it costs its bits plus six: <!--fig:bit_doodads_zk-->7<!--/fig-->
and <!--fig:tribit_doodads_zk-->9<!--/fig-->. A product term of a constraint costs 5/3 of a
doodad, which covers its coefficients.<!--/guard--> Where a constraint's linear combinations are
very large, its terms are counted at one doodad and its nonzero coefficients at a fifth of a doodad
each. [A rough cost model](kishu-made-of.md#a-rough-cost-model) has the costs that the rule
approximates, with those of a step and of the merge.

At the frontier page's rate of <!--fig:word_mults_per_s_billions-->3<!--/fig--> billion word
multiplications a second on one core, a doodad is about <!--fig:doodad_ns-->3.4<!--/fig--> ns, so a
million doodads are about <!--fig:million_doodads_ms-->3.4<!--/fig--> ms of single-core work for the
prover. Proving should scale very well across multiple cores, but Kishu is not yet implemented and
so this has not been demonstrated.

A nonzero coefficient costs less when it is small, as are the powers of two that assemble a word
from its digits. A sum-check could take higher degrees at a cost per degree, but the model charges
degree two. Fusing Keccak's steps into cubic constraints was found not to pay; a term of higher
degree costs an intermediate witness value instead.

## Choosing a digit's width

A digit's width is the writer's choice, position by position. A value that is a factor of a product
needs the width the product needs: a bit, in the hashes. A value that enters constraints only
through linear combinations is written in tribits. That is any integer word: a limb, a quotient, a
carry, an amount, or an element of $\mathbb{F}_q$. Bits take the remainder if the width is not a
multiple of three. The commitment, the fold, and the mask cost the same per digit at either width.

[The range check](kishu-made-of.md#the-range-check) is what makes a wider digit cost more, and a
wider digit is still the cheaper way to hold a value. By the rule of thumb, three bits
cost <!--fig:three_bits_doodads-->4.5<!--/fig--> doodads, and a tribit that holds them
costs <!--fig:tribit_doodads-->3.5<!--/fig-->. With zero knowledge that
is <!--fig:three_bits_doodads_zk-->21<!--/fig-->
against <!--fig:tribit_doodads_zk-->9<!--/fig-->.

## Words and integer arithmetic

A word of $\ell < 64$ bits is a linear combination of its digits, which costs nothing to form. Bit
vectors of any fixed length can be represented directly, as can elements of $\mathbb{F}_q$
(non-canonically, in <!--fig:fp64_digits-->22<!--/fig--> digits). A range check is free: a value
held in digits of $\ell$ bits in all is below $2^\ell$ by construction.

Since a word is a linear combination in certified digits, a relation holds over the integers
whenever it holds in $\mathbb{F}_q$, provided that its two sides, as integers, both lie in a range
no larger than $q$, so that they cannot differ by a multiple of $q$. That is how integer arithmetic
is written. Adding a value in $[0, u]$ to one in $[0, v]$ is safe whenever $u + v < q$, for example.
A 32-bit addition is $a + b = s + 2^{32} c$ with the sum and the carry committed, and a comparison
is a subtraction's carry. A multiplication of two words costs one product term; a constant costs by
its nonzeros.

## Bit operations

Bit operations are a term each: XOR is $z = x + y - 2xy$ and AND is $z = xy$; rotations and shifts
are wiring and cost nothing. A result needs committing only where it is a factor of a later product.
A result used linearly, as an addend or as a hash's output, stays an expression inside the
constraint that uses it. In a chain of XORs every other word is committed, each certified against
both XORs' inputs at once at two terms a bit. A third XOR in a chain would need degree three.
Bitwise operations keep bits: tribits have no degree-two XOR.

## Costs

The costs of the operations above and of the higher-level ones built from them, by the rule of thumb
of [the arithmetization's cost model](kishu-made-of.md#a-rough-cost-model), each to a whole doodad.
A digit is one committed bit or tribit. A term is one product term of a
constraint. <!--guard:costs_table_order:1403db-->The rows are in increasing order of doodads without
zero knowledge.<!--/guard--> The sections after the table say how the higher-level counts are
obtained.

| What | Digits | Terms | Doodads | With zero knowledge |
|---|:---:|:---:|---:|---:|
| a 32-bit addition | 33 | 1 | <!--fig:add32_doodads-->51<!--/fig--> | <!--fig:add32_doodads_zk-->233<!--/fig--> |
| a 32-bit addition of three addends | 34 | 1 | <!--fig:add32_three_doodads-->53<!--/fig--> | <!--fig:add32_three_doodads_zk-->240<!--/fig--> |
| an XOR of two 32-bit words, uncommitted | 0 | 32, inside the constraint that consumes it | <!--fig:xor32_uncommitted_doodads-->53<!--/fig--> | <!--fig:xor32_uncommitted_doodads_zk-->53<!--/fig--> |
| a multiplication in $\mathbb{F}_q$, its result committed | <!--fig:fp64_digits-->22<!--/fig--> | 1 | <!--fig:fp64_mult_doodads-->77<!--/fig--> | <!--fig:fp64_mult_doodads_zk-->198<!--/fig--> |
| an XOR of two 32-bit words, committed | 32 | 32 | <!--fig:xor32_committed_doodads-->101<!--/fig--> | <!--fig:xor32_committed_doodads_zk-->277<!--/fig--> |
| the same, where the next XOR's word is left uncommitted | 32 | 64 | <!--fig:xor32_committed_chain_doodads-->155<!--/fig--> | <!--fig:xor32_committed_chain_doodads_zk-->331<!--/fig--> |
| a Pasta value, as tribits | <!--fig:value_digits-->85<!--/fig--> | | <!--fig:value_doodads-->298<!--/fig--> | <!--fig:value_doodads_zk-->765<!--/fig--> |
| a Pasta multiplication by the fingerprint route | <!--fig:mult_fingerprint_digits-->170<!--/fig--> | <!--fig:fingerprint_instances-->3<!--/fig--> | <!--fig:mult_fingerprint_doodads-->600<!--/fig--> | <!--fig:mult_fingerprint_doodads_zk-->1,535<!--/fig--> |
| a Pasta multiplication by the limb route | <!--fig:mult_limbs_digits-->374<!--/fig--> | <!--fig:mult_limbs_terms-->98<!--/fig--> | <!--fig:mult_limbs_doodads-->1,438<!--/fig--> | <!--fig:mult_limbs_doodads_zk-->3,495<!--/fig--> |
| a Sinsemilla chunk | <!--fig:sinsemilla_chunk_digits-->222<!--/fig--> | <!--fig:sinsemilla_chunk_terms-->610<!--/fig--> | <!--fig:sinsemilla_chunk_doodads-->5,040<!--/fig--> | <!--fig:sinsemilla_chunk_doodads_zk-->6,261<!--/fig--> |
| a Poseidon permutation over $\mathbb{F}_q$ | <!--fig:fp64_poseidon_mults-->276<!--/fig--> × <!--fig:fp64_digits-->22<!--/fig--> | <!--fig:fp64_poseidon_mults-->276<!--/fig--> | <!--fig:poseidon_fp64_doodads-->21,160<!--/fig--> | <!--fig:poseidon_fp64_doodads_zk-->54,556<!--/fig--> |
| a BLAKE3 compression | <!--fig:blake3_bits-->11,344<!--/fig--> | <!--fig:blake3_piop_terms-->11,120<!--/fig--> | <!--fig:blake3_doodads-->35,549<!--/fig--> | <!--fig:blake3_doodads_zk-->97,941<!--/fig--> |
| a BLAKE2s compression | <!--fig:blake2s_bits-->16,096<!--/fig--> | <!--fig:blake2s_piop_terms-->16,032<!--/fig--> | <!--fig:blake2s_doodads-->50,864<!--/fig--> | <!--fig:blake2s_doodads_zk-->139,392<!--/fig--> |
| a BLAKE2b compression | <!--fig:blake2b_bits_kishu-->38,528<!--/fig--> | <!--fig:blake2b_piop_terms-->38,272<!--/fig--> | <!--fig:blake2b_doodads-->121,579<!--/fig--> | <!--fig:blake2b_doodads_zk-->333,483<!--/fig--> |
| the fingerprint route's column sums, for a step of $2^{21}$ digits | <!--fig:fingerprint_step_digits_21-->91,287<!--/fig--> | | <!--fig:fingerprint_step_21_doodads-->310,810<!--/fig--> | <!--fig:fingerprint_step_21_doodads_zk-->812,889<!--/fig--> |
| a Keccak-f[1600] permutation, as in SHA-3 | <!--fig:keccak_bits-->92,160<!--/fig--> | <!--fig:keccak_piop_terms-->184,320<!--/fig--> | <!--fig:keccak_doodads-->445,440<!--/fig--> | <!--fig:keccak_doodads_zk-->952,320<!--/fig--> |
| the recovery circuit by the fingerprint route | <!--fig:app_recovery_kishu_fingerprint-->2.2 million<!--/fig--> | | <!--fig:app_recovery_kishu_fingerprint_doodads-->8.94 million<!--/fig--> | <!--fig:app_recovery_kishu_fingerprint_doodads_zk-->21.2 million<!--/fig--> |
| the recovery circuit by the limb route | <!--fig:app_recovery_kishu_limbs-->4.2 million<!--/fig--> | | <!--fig:app_recovery_kishu_limbs_doodads-->17.6 million<!--/fig--> | <!--fig:app_recovery_kishu_limbs_doodads_zk-->40.7 million<!--/fig--> |

So the circuits that suit Kishu are the hash-heavy ones.

## Conventional hashes

A BLAKE3 compression is seven rounds of eight G functions. Every word of a G
function is used once as a factor, in an XOR, and once linearly, in an addition, and only a factor
needs committing:

- each 32-bit addition is one relation $a + b = s + 2^{32} c$ over word entries, with the 32 sum
  bits and the carry committed, two bits of carry where there are three addends;
- of each chain of two XORs in a G function, the first's word is left uncommitted: its bits are the
  expressions $x + y - 2xy$ inside the addition that takes the word, 32 terms there;
- the second's word is committed, each bit certified against both XORs' inputs at two terms;
- rotations are free, being wiring; and
- the finalisation XORs two state words into each of the eight output words, and what is committed
  depends on what consumes them.

Where the output is the next compression's chaining value, within one message, four of its words are
that compression's factors in its first round and are committed at one term a bit. The other four
enter its first additions as expressions. That
is <!--fig:blake3_chained_bits-->11,216<!--/fig--> digits a compression,
or <!--fig:blake3_chained_doodads-->35,357<!--/fig--> doodads.

Where the output is data, all eight words are committed at one term a bit. A Merkle node's output
and a hash call's are message words of the next compression, addends in each of its seven rounds,
and a transcript's last output is a challenge. That
is <!--fig:blake3_data_more_digits-->128<!--/fig--> digits
more, <!--fig:blake3_bits-->11,344<!--/fig-->, and <!--fig:blake3_doodads-->35,549<!--/fig-->
doodads. <!--guard:blake3_output_same_constraints:80a8b3-->Either way a compression
is <!--fig:blake3_piop_terms-->11,120<!--/fig--> constraints,<!--/guard-->
with <!--fig:blake3_piop_nonzeros-->37,760<!--/fig--> nonzeros where the output is data.

BLAKE2b has the same G function at 64 bits, each addition in two halves since a 64-bit sum can wrap
modulo $q$. Its finalisation differs: it XORs the old chaining word in with the two state words, a
chain of two XORs. So all eight output words are committed, each bit certified at two terms. That
gives BLAKE2b <!--fig:blake2b_bits_kishu-->38,528<!--/fig--> digits
and <!--fig:blake2b_piop_terms-->38,272<!--/fig-->
constraints: <!--fig:blake2b_doodads-->121,579<!--/fig--> doodads,
or <!--fig:blake2b_doodads_zk-->333,483<!--/fig--> with zero knowledge.

SHA-3's permutation, Keccak-f[1600], has no additions: it is XORs, rotations, and one AND a bit in
each round. Each of its <!--fig:keccak_rounds-->24<!--/fig--> rounds
commits <!--fig:keccak_round_lanes-->60<!--/fig--> lanes of 64 bits: in the step $\theta$, two
parity lanes for each of the five columns and then the 25 lanes of the state; and the 25 output
lanes of the step $\chi$. Each committed bit is certified against three inputs at two terms. The
steps $\rho$ and $\pi$ are wiring, and $\iota$ is a constant. So a permutation
is <!--fig:keccak_bits-->92,160<!--/fig--> digits and <!--fig:keccak_piop_terms-->184,320<!--/fig-->
terms: <!--fig:keccak_doodads-->445,440<!--/fig--> doodads,
or <!--fig:keccak_doodads_zk-->952,320<!--/fig--> with zero knowledge. SHA3-256 absorbs 136 bytes a
permutation, where a BLAKE3 compression takes 64.

## Poseidon

A Poseidon permutation over $\mathbb{F}_q$, at width 12 and rate 8 with the $x^3$ S-box,
is <!--fig:fp64_poseidon_mults-->276<!--/fig--> multiplications, each a constraint of one term whose
output is <!--fig:fp64_digits-->22<!--/fig--> digits. That
is <!--fig:poseidon_fp64_doodads-->21,160<!--/fig--> doodads a permutation,
or <!--fig:poseidon_fp64_doodads_zk-->54,556<!--/fig--> with zero knowledge. [The
merge](kishu-made-of.md#the-merge) compares it with BLAKE3 as the transcript's hash.

## Arithmetic in a larger field

Arithmetic in a prime field other than $\mathbb{F}_q$, such as Pasta's base field, is a relation
with a committed quotient. Each multiplication carries a quotient and carries, which Kishu commits
as tribits. An R1CS emulation of the same arithmetic pays mostly for the boolean constraints on the
bits of those values, which Kishu's digits do not need, so in Kishu's arithmetization it is
expensive but not prohibitively so.

The study prices two ways of checking such a relation, with Pasta's field as its example. Both are
techniques for a circuit's writer. The limbs' width and the primes' size are choices that suit a
255-bit field over Kishu's 64-bit one, and another field or another writer could choose
differently.

### Pasta multiplication by two routes

Akita's claimed evaluations are in one fixed field, so a Pasta multiplication
$a \cdot b = k \cdot p + r$ over committed digits cannot be checked modulo that field alone: the
prover could choose $r$. Kishu's rows therefore come in two routes, each a row. By the limb route
the relation is checked coefficient by coefficient over 29-bit limbs, which are linear in the digits
and cost nothing to commit. That is <!--fig:mult_coefficients-->17<!--/fig--> constraints of up to
nine product terms each, bounded below half the modulus so that they hold over the integers, with a
committed carry of <!--fig:mult_carry_bits-->34<!--/fig--> bits each. A multiplication is
then <!--fig:mult_limbs_digits-->374<!--/fig--> digits and <!--fig:mult_limbs_terms-->98<!--/fig-->
product terms, <!--fig:mult_limbs_doodads-->1,438<!--/fig--> doodads. By the fingerprint route the
relation is one constraint in each of <!--fig:fingerprint_instances-->3<!--/fig--> PIOP instances
over random 52-bit primes, as BitZ checks it,
at <!--fig:mult_fingerprint_digits-->170<!--/fig--> digits, <!--fig:mult_fingerprint_doodads-->600<!--/fig-->
doodads. The route has a further price for each step that has multiplications, so a step of hashes
alone pays nothing and the routes tie on the path applications. Each instance's evaluation claim
becomes about $\sqrt{2^{\text{step rank}}}$ integer column sums by BitZ's tensor split, each exact
as one linear claim in the 64-bit field and committed as a word
of <!--fig:column_sum_bits-->61<!--/fig--> bits, <!--fig:column_sum_digits-->21<!--/fig--> digits.
For a step of rank 21 that is <!--fig:fingerprint_step_digits_21-->91,287<!--/fig--> digits,
or <!--fig:fingerprint_step_21_doodads-->310,810<!--/fig--> doodads, with three more transcripts for
the merge above. So the recovery circuit
is <!--fig:app_recovery_kishu_limbs-->4.2 million<!--/fig--> digits by the limb route
and <!--fig:app_recovery_kishu_fingerprint-->2.2 million<!--/fig--> by the fingerprint
route: <!--fig:app_recovery_kishu_limbs_doodads-->17.6 million<!--/fig-->
and <!--fig:app_recovery_kishu_fingerprint_doodads-->8.94 million<!--/fig--> doodads,
or <!--fig:app_recovery_kishu_limbs_doodads_zk-->40.7 million<!--/fig-->
and <!--fig:app_recovery_kishu_fingerprint_doodads_zk-->21.2 million<!--/fig--> with zero knowledge.
Its constraint PIOPs take <!--fig:piop_recovery_kishu_limbs_s-->0.0139<!--/fig-->
and <!--fig:piop_recovery_kishu_fingerprint_s-->0.00684<!--/fig--> s on one core. The range checks
of its tribits take <!--fig:range_recovery_kishu_limbs_s-->0.0261<!--/fig-->
and <!--fig:range_recovery_kishu_fingerprint_s-->0.0129<!--/fig--> s more, beyond the one product a
digit that every digit pays.

### Selecting a fixed point

Sinsemilla and fixed-base scalar multiplication both select one of a table of fixed curve points by
some bits of the witness. For $w$ bits the table has $2^w$ points.

A coordinate of the selected point is a 255-bit value, which one constraint in $\mathbb{F}_q$
cannot pin. So both coordinates are committed, as tribits, and each is checked limb by limb, in the
nine limbs of the limb route. A limb of the selected coordinate is a fixed linear form in the subset
products of the $w$ bits, with one small coefficient for each subset. It is an exact integer, since
exactly one point is selected, so the limb's constraint holds over the integers.

Only a subset product that is a factor of another has to be committed. The bits are split into two
halves, and the subset products within each half are committed as bits, at one term each. A subset
that spans both halves is the product of one from each half, and is not committed. A limb's
constraint is then a sum of products: for each nonempty subset of the smaller half, that subset's
product times a linear form in the subsets of the other half. So it has
$2^{\lfloor w/2 \rfloor} - 1$ terms, and a nonzero coefficient for every subset of the $w$ bits,
$2^w$ in all.

These linear forms are far larger than the few coefficients that the rule of thumb allows a term. So
a selection's terms and nonzeros are counted precisely, as [A rough cost
model](kishu-made-of.md#a-rough-cost-model) says. Its cost is close to linear in the table's size:
each further point of the table adds <!--fig:selection_doodads_per_point-->3.6<!--/fig--> doodads,
the nonzeros of the <!--fig:selection_limb_constraints-->18<!--/fig--> limb constraints. The rest is
the two committed coordinates, and the constraints' terms and the committed subset products, which
grow with the square root of the table size.

| Bits | Points in the table | Doodads | With zk | Doodads<br>per point | With zk |
|---:|---:|---:|---:|---:|---:|
| 3 | <!--fig:selection_3_points-->8<!--/fig--> | <!--fig:selection_3_doodads-->681<!--/fig--> | <!--fig:selection_3_doodads_zk-->1,621<!--/fig--> | <!--fig:selection_3_doodads_per_point-->85<!--/fig--> | <!--fig:selection_3_doodads_per_point_zk-->200<!--/fig--> |
| 6 | <!--fig:selection_6_points-->64<!--/fig--> | <!--fig:selection_6_doodads-->1,013<!--/fig--> | <!--fig:selection_6_doodads_zk-->1,992<!--/fig--> | <!--fig:selection_6_doodads_per_point-->16<!--/fig--> | <!--fig:selection_6_doodads_per_point_zk-->31<!--/fig--> |
| 9 | <!--fig:selection_9_points-->512<!--/fig--> | <!--fig:selection_9_doodads-->2,861<!--/fig--> | <!--fig:selection_9_doodads_zk-->4,000<!--/fig--> | <!--fig:selection_9_doodads_per_point-->5.6<!--/fig--> | <!--fig:selection_9_doodads_per_point_zk-->7.8<!--/fig--> |
| 10 | <!--fig:selection_10_points-->1,024<!--/fig--> | <!--fig:selection_10_doodads-->5,040<!--/fig--> | <!--fig:selection_10_doodads_zk-->6,261<!--/fig--> | <!--fig:selection_10_doodads_per_point-->4.9<!--/fig--> | <!--fig:selection_10_doodads_per_point_zk-->6.1<!--/fig--> |
| 11 | <!--fig:selection_11_points-->2,048<!--/fig--> | <!--fig:selection_11_doodads-->8,825<!--/fig--> | <!--fig:selection_11_doodads_zk-->10,216<!--/fig--> | <!--fig:selection_11_doodads_per_point-->4.3<!--/fig--> | <!--fig:selection_11_doodads_per_point_zk-->5.0<!--/fig--> |
| 12 | <!--fig:selection_12_points-->4,096<!--/fig--> | <!--fig:selection_12_doodads-->16,872<!--/fig--> | <!--fig:selection_12_doodads_zk-->18,434<!--/fig--> | <!--fig:selection_12_doodads_per_point-->4.1<!--/fig--> | <!--fig:selection_12_doodads_per_point_zk-->4.5<!--/fig--> |

**Compared with a lookup in Halo 2.** The Orchard circuit selects a Sinsemilla generator with Halo
2's [lookup argument](https://zcash.github.io/halo2/design/proving-system/lookup.html)
[\[Halo2\]](#ref-halo2). There a lookup costs about as much as a few of the circuit's other
constraints, whatever the table's size, so long as the table fits in the circuit's rows: the prover
commits the cells that are looked up, and the argument adds a fixed number of committed columns. The
looked-up coordinates are native to Halo 2's field, and need no limbs. So in Halo 2 a selection from
a large table is cheap relative to arithmetic, and a table's size is limited only by the circuit's.

Kishu has no lookup argument, and a selection is built from the same constraints as everything else.
Its cost grows in proportion to the table, so a table's size is a trade: a wider window of a scalar
multiplication saves complete additions and pays for a larger selection. A selection is still cheap
beside a complete addition here, for a different reason than in Halo 2. Arithmetic in Pasta's field
is not cheaper in Kishu to the same extent as bit operations are, and a selection is made of bit
operations and linear forms.

### Curve operations

The elliptic-curve operations of the Orchard and Ironwood circuits, as this page's techniques would
write them. These costs are provisional: the counts of field multiplications are from
straightforward affine formulas, not optimized for this arithmetization, and not checked against an
implementation. Each operation's name links to its description in the Halo 2 book
[\[Halo2\]](#ref-halo2), which says how the Orchard circuit implements it. A field multiplication is
costed as a Pasta multiplication by either route above. The fingerprint route's further price for
each step that has multiplications, its column sums, is not in these figures. For a step
of <!--fig:tx_recovery_kishu_zk_rank-->$1.5 \times 2^{21}$<!--/fig--> digits, the length that is
best for the Ironwood recovery transaction with zero knowledge, the column sums
are <!--fig:fingerprint_step_recovery_digits-->111,762<!--/fig--> digits, which
is <!--fig:fingerprint_step_recovery_doodads-->380,523<!--/fig--> doodads,
or <!--fig:fingerprint_step_recovery_doodads_zk-->995,214<!--/fig--> with zero knowledge.

| Addition | Field muls | Doodads,<br>fingerprint route | With zk | Doodads,<br>limb route | With zk |
|---|---:|---:|---:|---:|---:|
| [incomplete](https://zcash.github.io/halo2/design/gadgets/ecc/addition.html#incomplete-addition) | <!--fig:curve_incomplete_addition_mults_fingerprint-->3<!--/fig--> | <!--fig:curve_incomplete_addition_doodads_fingerprint-->1,800<!--/fig--> | <!--fig:curve_incomplete_addition_doodads_fingerprint_zk-->4,605<!--/fig--> | <!--fig:curve_incomplete_addition_doodads_limbs-->4,315<!--/fig--> | <!--fig:curve_incomplete_addition_doodads_limbs_zk-->10,486<!--/fig--> |
| [complete](https://zcash.github.io/halo2/design/gadgets/ecc/addition.html#complete-addition) | <!--fig:curve_complete_addition_mults_fingerprint-->15<!--/fig--> | <!--fig:curve_complete_addition_doodads_fingerprint-->9,000<!--/fig--> | <!--fig:curve_complete_addition_doodads_fingerprint_zk-->23,025<!--/fig--> | <!--fig:curve_complete_addition_doodads_limbs-->21,575<!--/fig--> | <!--fig:curve_complete_addition_doodads_limbs_zk-->52,430<!--/fig--> |

The modelling assumptions:

- An incomplete addition takes one multiplication each for the slope, which is a witness, and for
  the sum's two coordinates.
- A complete addition takes both slopes, with their inverses as multiplication checks; the selection
  between them; the sum's coordinates; and the identity cases.

| Scalar multiplication | Field muls | Doodads,<br>fingerprint route | With zk | Doodads,<br>limb route | With zk |
|---|---:|---:|---:|---:|---:|
| [fixed-base, short](https://zcash.github.io/halo2/design/gadgets/ecc/fixed-base-scalar-mul.html#short-signed-scalar) | <!--fig:curve_fixed_base_short_mults_fingerprint-->105<!--/fig--> or <!--fig:curve_fixed_base_short_mults_limbs-->90<!--/fig--> | <!--fig:curve_fixed_base_short_doodads_fingerprint-->85,304<!--/fig--> | <!--fig:curve_fixed_base_short_doodads_fingerprint_zk-->191,883<!--/fig--> | <!--fig:curve_fixed_base_short_doodads_limbs-->174,925<!--/fig--> | <!--fig:curve_fixed_base_short_doodads_limbs_zk-->368,415<!--/fig--> |
| [fixed-base, full-width](https://zcash.github.io/halo2/design/gadgets/ecc/fixed-base-scalar-mul.html#full-width-scalar) | <!--fig:curve_fixed_base_full_mults_fingerprint-->390<!--/fig--> or <!--fig:curve_fixed_base_full_mults_limbs-->345<!--/fig--> | <!--fig:curve_fixed_base_full_doodads_fingerprint-->354,531<!--/fig--> | <!--fig:curve_fixed_base_full_doodads_fingerprint_zk-->751,917<!--/fig--> | <!--fig:curve_fixed_base_full_doodads_limbs-->715,668<!--/fig--> | <!--fig:curve_fixed_base_full_doodads_limbs_zk-->1,459,081<!--/fig--> |
| [variable-base, full-width](https://zcash.github.io/halo2/design/gadgets/ecc/var-base-scalar-mul.html) | <!--fig:curve_variable_base_full_mults_fingerprint-->5,355<!--/fig--> | <!--fig:curve_variable_base_full_doodads_fingerprint-->3,213,382<!--/fig--> | <!--fig:curve_variable_base_full_doodads_fingerprint_zk-->8,221,710<!--/fig--> | <!--fig:curve_variable_base_full_doodads_limbs-->7,702,658<!--/fig--> | <!--fig:curve_variable_base_full_doodads_limbs_zk-->18,719,295<!--/fig--> |

The modelling assumptions:

- Every addition inside a scalar multiplication is complete, as [\[ZIP-2005\]](#ref-zip2005)
  requires of the recovery circuit.
- A fixed-base multiplication has a window for each few bits of the scalar. A window selects one of
  a table of fixed points by its bits and adds it. The selection is as [Selecting a fixed
  point](#selecting-a-fixed-point) describes, and it is cheap beside a complete addition. The
  Orchard circuit uses windows of three bits, but for Kishu it pays to use wider windows. The
  scalar's bits are divided among the windows as evenly as they go, so that the widths differ by at
  most a bit. That costs less than equal windows with a short last one, since a selection's cost
  about doubles with each bit. The model takes the number of windows of least cost with zero
  knowledge. For a full-width scalar that
  is <!--fig:curve_fixed_base_full_windows_fingerprint-->26<!--/fig--> windows by the fingerprint
  route, <!--fig:curve_fixed_base_full_widths_fingerprint-->21 of 10 bits and 5 of 9 bits<!--/fig-->,
  and <!--fig:curve_fixed_base_full_windows_limbs-->23<!--/fig--> windows by the limb
  route, <!--fig:curve_fixed_base_full_widths_limbs-->2 of 12 bits and 21 of 11 bits<!--/fig-->. A
  short scalar is of 64 bits, and its windows are divided the same
  way: <!--fig:curve_fixed_base_short_windows_fingerprint-->7<!--/fig--> by the fingerprint route
  and <!--fig:curve_fixed_base_short_windows_limbs-->6<!--/fig--> by the limb route. Its sign is not
  counted.
- A variable-base multiplication takes <!--fig:curve_variable_base_mults_per_bit-->21<!--/fig-->
  field multiplications a bit: a doubling, a complete addition, and the selection between them. Its
  overflow check is not counted.
- The scalar's bits are committed.

The recovery circuit's curve arithmetic is five full-width fixed-base multiplications, one
variable-base multiplication, and 160 complete additions for its Sinsemilla chunks. Each window of a
fixed-base multiplication costs it a complete
addition. <!--guard:curve_operations_match_recovery:c495ee-->So its count of field multiplications
falls with the number of windows, which differs by arithmetization.<!--/guard-->

| Arithmetization | Windows for a full-width scalar | Field muls in the recovery circuit |
|---|---|---:|
| Boolean circuits, the Flock rows | <!--fig:recovery_boolean_windows-->19<!--/fig-->: <!--fig:recovery_boolean_widths-->8 of 14 bits and 11 of 13 bits<!--/fig--> | <!--fig:recovery_boolean_mults-->9,550<!--/fig--> |
| Kishu, limb route | <!--fig:curve_fixed_base_full_windows_limbs-->23<!--/fig-->: <!--fig:curve_fixed_base_full_widths_limbs-->2 of 12 bits and 21 of 11 bits<!--/fig--> | <!--fig:recovery_kishu_mults_limbs-->9,850<!--/fig--> |
| BitZ | <!--fig:recovery_bitz_windows-->25<!--/fig-->: <!--fig:recovery_bitz_widths-->5 of 11 bits and 20 of 10 bits<!--/fig--> | <!--fig:recovery_bitz_mults-->10,000<!--/fig--> |
| Kishu, fingerprint route | <!--fig:curve_fixed_base_full_windows_fingerprint-->26<!--/fig-->: <!--fig:curve_fixed_base_full_widths_fingerprint-->21 of 10 bits and 5 of 9 bits<!--/fig--> | <!--fig:recovery_kishu_mults_fingerprint-->10,075<!--/fig--> |
| over a prime field | <!--fig:recovery_estimate_windows-->85<!--/fig--> of <!--fig:estimate_window_bits-->3<!--/fig--> bits | <!--fig:recovery_estimate_mults-->14,500<!--/fig--> |

In a Boolean circuit and in BitZ a selection costs only the subset products of a window's bits, as
AND gates. Their windows are capped at <!--fig:max_window_bits-->14<!--/fig--> bits, the widest that
Kishu tries, because a count of AND gates does not see the cost of the XORs that assemble a
coordinate from a large table. BitZ's windows are narrower than a Boolean circuit's because its
multiplication is cheaper, so a selection's cost matters sooner.

The rows of the arithmetizations over prime fields have not had their scalar multiplications
optimized to the same extent as Kishu; they keep the Orchard circuit's windows of three bits, and
their costs for selection have not been fully modelled.

## Sinsemilla

A Sinsemilla chunk selects one of 1,024 generators by ten bits, as [Selecting a fixed
point](#selecting-a-fixed-point) describes. The committed products are
the <!--fig:sinsemilla_committed_products-->52<!--/fig--> subsets within the two halves of five
bits, and each of the <!--fig:sinsemilla_limb_constraints-->18<!--/fig--> limb constraints
has <!--fig:sinsemilla_limb_terms-->31<!--/fig--> terms. A chunk is
then <!--fig:sinsemilla_chunk_digits-->222<!--/fig--> digits with its
coordinates, <!--fig:sinsemilla_chunk_terms-->610<!--/fig--> terms,
and <!--fig:sinsemilla_chunk_nonzeros-->18,612<!--/fig--> nonzeros, which
is <!--fig:sinsemilla_chunk_doodads-->5,040<!--/fig--> doodads.

The chunk's point is then added to the running sum by a complete addition, as [Curve
operations](#curve-operations) costs it.

Every chunk selects from the same table, and each pays for it again. The table's part of a chunk,
the nonzeros of its limb constraints, is <!--fig:sinsemilla_chunk_table_doodads-->3,686<!--/fig-->
doodads, so the recovery circuit's 160 chunks
pay <!--fig:recovery_sinsemilla_table_doodads-->589,824<!--/fig--> doodads for one table, which a
lookup argument would pay for once. <!--guard:sinsemilla_table_share_small:23540b-->That
is <!--fig:recovery_sinsemilla_table_pct-->6.6<!--/fig--> percent of the recovery circuit by the
fingerprint route, or <!--fig:recovery_sinsemilla_table_zk_pct-->2.8<!--/fig--> percent with zero
knowledge.<!--/guard--> It is the only table in these circuits that is used many times. A window of
a fixed-base multiplication uses its table once, or twice where two multiplications share a base,
and the Zoodles circuits themselves have no curve arithmetic. So a lookup argument would gain little
here, and the study does not model one.

## The recovery circuit

The Ironwood recovery circuit itself is hash-heavy: its expensive parts are seven BLAKE2b-512
compressions (the cost section of [\[ZIP-2005\]](#ref-zip2005); beside two Sinsemilla commitments,
two full-width Pallas scalar multiplications, a Merkle path, and a BLAKE3 compression in the
quantum-key signature). In Kishu a bit-oriented hash is one bit per wire against many Pasta gates
per round in the others, and the integer arithmetic simulates $\mathbb{F}_p$ without a bit
decomposition per operation, with range checks free. Costed component by component in this
arithmetization, with a committed bit at <!--fig:bit_doodads-->1.5<!--/fig--> doodads and a
multiplication at <!--fig:mult_limbs_doodads-->1,438<!--/fig--> doodads by the limb route
or <!--fig:mult_fingerprint_doodads-->600<!--/fig--> by the fingerprint route, the recovery circuit
is <!--fig:app_recovery_kishu_limbs_doodads-->17.6 million<!--/fig-->
or <!--fig:app_recovery_kishu_fingerprint_doodads-->8.94 million<!--/fig--> doodads,
in <!--fig:app_recovery_kishu_limbs-->4.2 million<!--/fig-->
or <!--fig:app_recovery_kishu_fingerprint-->2.2 million<!--/fig--> digits. In Pasta arithmetic it
is <!--fig:app_recovery_pasta_poseidon-->560,000<!--/fig--> gates. The frontier page's transaction
measure uses those counts together with the constraint PIOP's work.

## Filling a step

A step is one committed witness of a chosen length in digits, with one evaluation claim, since the
constraints are a sum-check over the whole table. The frontier page's rows are at lengths
from <!--fig:kishu_fp64_blake3_min_step-->$1.5 \times 2^{20}$<!--/fig-->
to <!--fig:kishu_max_step-->$1.875 \times 2^{25}$<!--/fig--> digits. A transaction's first step
holds the application alone. In each later step the merge's digits take the first part, and the
application's nodes fill the rest, as many as fit, as the [Zoodles](zoodles.md) page's packing
shows. Zero knowledge asks nothing of the circuit's writer: the scheme hides the witness, and no
randomizer or blinding wire is needed.

## References

- <a id="ref-halo2"></a>[Halo2] Zcash developers. The halo2 Book. <https://zcash.github.io/halo2/>
- <a id="ref-zip2005"></a>[ZIP-2005] Daira-Emma Hopwood, Jack Grigg. ZIP 2005: Ironwood Quantum
  Recoverability. <https://zips.z.cash/zip-2005>
