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

As a rule of thumb, <!--guard:digit_cost_rule:858eec-->costs are counted in doodads, a unit of about
ten word multiplications on the prover. A digit costs one doodad for each of its bits, plus one for
the digit: 2 for a bit and 4 for a tribit. With zero knowledge the digit's part is six in place of
one: 7 and 9. A product term of a constraint costs 5/3 of a doodad, which covers its
coefficients.<!--/guard--> [A rough cost model](kishu-made-of.md#a-rough-cost-model) has the costs
that the rule approximates, with those of a step and of the merge.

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
wider digit is still the cheaper way to hold a value. By the rule of thumb, three bits cost 6
doodads, and a tribit that holds them costs 4. With zero knowledge that is 21 against 9.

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

So a BLAKE3 compression is <!--fig:blake3_bits-->11,344<!--/fig--> bits of witness
and <!--fig:blake3_piop_terms-->11,120<!--/fig--> terms: <!--fig:blake3_doodads-->41,221<!--/fig-->
doodads, or <!--fig:blake3_doodads_zk-->97,941<!--/fig--> with zero knowledge. A multiplication in
$\mathbb{F}_q$ is one term over 64-bit operands, with its result
committed: <!--fig:fp64_mult_doodads-->88<!--/fig--> doodads,
or <!--fig:fp64_mult_doodads_zk-->198<!--/fig-->. A Pasta multiplication
is <!--fig:mult_fingerprint_digits-->170<!--/fig-->
or <!--fig:mult_limbs_digits-->374<!--/fig--> digits by one of two
routes: <!--fig:mult_fingerprint_doodads-->685<!--/fig-->
or <!--fig:mult_limbs_doodads-->1,625<!--/fig--> doodads,
or <!--fig:mult_fingerprint_doodads_zk-->1,535<!--/fig-->
or <!--fig:mult_limbs_doodads_zk-->3,495<!--/fig--> with zero knowledge. The circuits that suit
Kishu are the hash-heavy ones.

## Hashes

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
is <!--fig:blake3_chained_bits-->11,216<!--/fig--> digits a compression.

Where the output is data, all eight words are committed at one term a bit. A Merkle node's output
and a hash call's are message words of the next compression, addends in each of its seven rounds,
and a transcript's last output is a challenge. That
is <!--fig:blake3_data_more_digits-->128<!--/fig--> digits
more, <!--fig:blake3_bits-->11,344<!--/fig-->. <!--guard:blake3_output_same_constraints:80a8b3-->Either
way a compression is <!--fig:blake3_piop_terms-->11,120<!--/fig--> constraints,<!--/guard-->
with <!--fig:blake3_piop_nonzeros-->37,760<!--/fig--> nonzeros where the output is data.

BLAKE2b has the same G function at 64 bits, each addition in two halves since a 64-bit sum can wrap
modulo $q$. Its finalisation differs: it XORs the old chaining word in with the two state words, a
chain of two XORs. So all eight output words are committed, each bit certified at two terms. That
gives BLAKE2b <!--fig:blake2b_bits_kishu-->38,528<!--/fig--> digits
and <!--fig:blake2b_piop_terms-->38,272<!--/fig--> constraints.

A Poseidon permutation over $\mathbb{F}_q$, at width 12 and rate 8 with the $x^3$ S-box,
is <!--fig:fp64_poseidon_mults-->276<!--/fig--> multiplications, each a constraint of one term
whose output is <!--fig:fp64_digits-->22<!--/fig--> digits. [The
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
product terms. By the fingerprint route the relation is one constraint in each
of <!--fig:fingerprint_instances-->3<!--/fig--> PIOP instances over random 52-bit primes, as BitZ
checks it, at <!--fig:mult_fingerprint_digits-->170<!--/fig--> digits. The price is per step that
has multiplications, so a step of hashes alone pays nothing and the routes tie on the path
applications. Each instance's evaluation claim becomes about $\sqrt{2^{\text{step rank}}}$ integer
column sums by BitZ's tensor split, each exact as one linear claim in the 64-bit field and committed
as a word
of <!--fig:column_sum_bits-->61<!--/fig--> bits, <!--fig:column_sum_digits-->21<!--/fig--> digits.
That is <!--fig:fingerprint_step_digits_21-->91,287<!--/fig--> digits a step at step rank 21, with
three more transcripts for the merge above. So the recovery circuit
is <!--fig:app_recovery_kishu_limbs-->5.9 million<!--/fig--> digits by the limb route
and <!--fig:app_recovery_kishu_fingerprint-->2.9 million<!--/fig--> by the fingerprint route. Its
constraint PIOPs take <!--fig:piop_recovery_kishu_limbs_s-->0.0126<!--/fig-->
and <!--fig:piop_recovery_kishu_fingerprint_s-->0.00469<!--/fig--> s on one core. The range checks
of its tribits take <!--fig:range_recovery_kishu_limbs_s-->0.0382<!--/fig-->
and <!--fig:range_recovery_kishu_fingerprint_s-->0.0183<!--/fig--> s more, beyond the one product a
digit that every digit pays.

## The recovery circuit

The Ironwood recovery circuit itself is hash-heavy: its expensive parts are seven BLAKE2b-512
compressions (the cost section of [\[ZIP-2005\]](#ref-zip2005); beside two Sinsemilla commitments,
two full-width Pallas scalar multiplications, a Merkle path, and a BLAKE3 compression in the
quantum-key signature). In Kishu a bit-oriented hash is one bit per wire against many Pasta gates
per round in the others, and the integer arithmetic simulates $\mathbb{F}_p$ without a bit
decomposition per operation, with range checks free. A Sinsemilla chunk selects one of 1,024
generators by ten bits, each coordinate a fixed linear form in the subset products of the bits. Only
a product that is a factor of another is committed:
the <!--fig:sinsemilla_committed_products-->52<!--/fig--> subsets within each half of the bits.
The <!--fig:sinsemilla_cross_products-->961<!--/fig--> subsets spanning both halves are terms of the
two coordinate constraints. So a chunk is <!--fig:sinsemilla_chunk_digits-->222<!--/fig--> digits
with its coordinates. Costed component by component in this arithmetization, with a committed bit at
one digit and a multiplication at <!--fig:mult_limbs_digits-->374<!--/fig--> digits by the limb
route or <!--fig:mult_fingerprint_digits-->170<!--/fig--> by the fingerprint route, the recovery
circuit is <!--fig:app_recovery_kishu_limbs-->5.9 million<!--/fig-->
or <!--fig:app_recovery_kishu_fingerprint-->2.9 million<!--/fig--> digits. In Pasta arithmetic it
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
randomizer or blinding wire is needed. Not available: lookup arguments, which the study does not
model.

## Costs

The costs of the techniques above, in the units of [the arithmetization's cost
model](kishu-made-of.md#a-rough-cost-model). A digit is one committed bit or tribit.
A term is one product term of a constraint, or one product of the range check beyond the first.

| What | Digits | Terms | Prover work |
|---|---|---|---|
| a Pasta value, as tribits | <!--fig:value_digits-->85<!--/fig--> | | <!--fig:kishu_value_commit_mults-->935<!--/fig--> word multiplications to commit |
| an XOR of two 32-bit words, committed | 32 | 32, or 64 when the next XOR's word is left uncommitted | |
| an XOR of two 32-bit words, uncommitted | 0 | 32, inside the constraint that consumes it | |
| a 32-bit addition | 33, or 34 with three addends | 1 | |
| a BLAKE3 compression | <!--fig:blake3_bits-->11,344<!--/fig--> | <!--fig:blake3_piop_terms-->11,120<!--/fig--> | |
| a Poseidon permutation over $\mathbb{F}_q$ | <!--fig:fp64_poseidon_mults-->276<!--/fig--> × <!--fig:fp64_digits-->22<!--/fig--> | <!--fig:fp64_poseidon_mults-->276<!--/fig--> | |
| a Pasta multiplication | <!--fig:mult_fingerprint_digits-->170<!--/fig--> by fingerprint, <!--fig:mult_limbs_digits-->374<!--/fig--> by limbs | 3 or <!--fig:mult_limbs_terms-->98<!--/fig--> | the fingerprint route's column sums per step besides |

## References

- <a id="ref-zip2005"></a>[ZIP-2005] Daira-Emma Hopwood, Jack Grigg. ZIP 2005: Ironwood Quantum
  Recoverability. <https://zips.z.cash/zip-2005>
