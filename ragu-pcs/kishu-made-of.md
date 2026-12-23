# What Kishu is made of

[Kishu's Arithmetization](kishu-arithmetization.md) defines what a node's circuit is written over.
This page describes how Kishu realizes it: the schemes it is built from, how the witness is
committed and range-checked, and what its units and its merge cost, as the [frontier
page](pareto-template.html#kishu) shows it. Every figure is the model's ([Regenerating the Study's
Numbers](REGENERATING.md)).

Kishu expresses circuits using an arithmetization in the style of
[BitZ](pareto-template.html#bitz). It commits witness values over
[Akita](pareto-template.html#akita)'s commitment scheme.

BitZ [\[BGK+26\]](#ref-bgk26) is a hash-based commitment scheme whose witnesses are bit-decomposed:
it commits the bits and proves an evaluation claim over any ring by lifting it to the integers.

Akita [\[DBK+26\]](#ref-dbk26) is a lattice-based polynomial commitment scheme, secure under the
Module-SIS assumption: it commits to a vector of small integers, its digits, by an Ajtai hash over a
ring with a 64-bit modulus (its own digits are balanced base-8 digits, a few bits each), and it
accumulates many such commitments into one by folding, so that a proof-carrying-data scheme can
defer the expensive opening to the end.

Kishu takes BitZ's view of the witness as small integers and the constraint style of Zinc+'s
universal constraint systems [\[AGK+26\]](#ref-agk26). It commits the witness with Akita: bits where
the circuit needs bits, and Akita's range check in a small power-of-2 base (e.g. base-8) to form
integer words. So the committed vector is the witness itself, each digit shifted into Akita's
alphabet by a fixed offset; the range check certifies it, and Akita's accumulation replaces BitZ's
hashing-heavy proofs. A step's length is counted in digits, and a circuit's cost in doodads, by [the
rule of thumb](#a-rough-cost-model) below.

The arithmetizations of BitZ and Kishu are not the same. BitZ states integer relations and proves
them by projecting to random prime fields. Kishu evaluates its constraints in $\mathbb{F}_q$,
Akita's commitment modulus. It reaches the integers either by keeping each constraint's sides within
a range no larger than $q$, the limb route, or by random-prime instances as BitZ does, the
fingerprint route.

The piece that such a combination needs is a range check over the lattice's own prime field, to
certify that every digit lies in its alphabet. For the tribits that is Akita's own range sum-check,
and for the bits it is a Booleanity check, a sum-check of the same kind. [The range
check](#the-range-check) below describes the two together. So BitZ's exponent-lift
GKR, <!--fig:bitz_gkr_share_pct-->80<!--/fig-->% of its prover, goes away.

The bits' check has a potentially cheaper form that cannot be used with zero knowledge. [The
Booleanity projection](#the-booleanity-projection) describes it and says why the rule of thumb
leaves it out.

Beneath the step interface, Kishu accumulates as Ragu does: each step's proof is folded into an
accumulator rather than verified, and a step holds, beside the application's nodes, a circuit
that verifies the fold of its input proofs' accumulators, the merge, written in the same
arithmetization. The sections
below give how the witness is committed and range-checked, and price the arithmetization's units and
the merge. [Writing Kishu Circuits](kishu-circuits.md) prices hashes, arithmetic in a larger field,
and an application.

## The Booleanity projection

The Booleanity check on witness bits has a form that in principle could have been cheaper, but turns
out not to pay off for the step sizes that Zcash will likely deploy. This is described in an
internal research draft of September 2026, provisional and unreviewed. In the draft, the committed
table's bits are certified by one unweighted quadratic identity plus an integer norm bound, which a
structured random projection supplies by revealing 160 coordinates. The draft measures the reduction
alone, single-threaded at $2^{27}$ bits over $2^{64} - 59$. The Booleanity projection's prover
takes <!--fig:bool_projection_prover_ms-->113<!--/fig--> ms
against <!--fig:bool_sumcheck_prover_ms-->438<!--/fig--> ms for the optimized conventional
Booleanity sum-check, with verifiers of <!--fig:bool_projection_verify_ms-->0.85<!--/fig-->
and <!--fig:bool_sumcheck_verify_ms-->0.023<!--/fig--> ms and payloads
of <!--fig:bool_projection_kb-->2.6 kbytes<!--/fig-->
and <!--fig:bool_sumcheck_kb-->1.7 kbytes<!--/fig-->. Neither includes the commitment opening or
hiding.

The Booleanity projection reveals coordinates of the committed table, so it cannot be used with zero
knowledge. The model prices it for configurations without zero knowledge, which the frontier page
shows when zero knowledge is off; the zero-knowledge configurations, which the page shows by
default, use the sum-check. Whether the Booleanity projection can be made zero-knowledge has not
been examined. A masked projection with rejection sampling is the natural route, and would be worth
examining for large circuits of hashes, where the saving below is largest. The draft's certificates
are conditional and not yet formalized; [Kishu's Soundness Obligations](kishu-soundness.md) states
what has to be proved.

By the Booleanity projection <!--guard:projection_digits_cheaper_merge_dearer:5a6802-->a bit
costs <!--fig:projection_bit_mults-->18<!--/fig--> word multiplications where the sum-check's
costs <!--fig:sumcheck_bit_mults-->25<!--/fig-->, and a
tribit <!--fig:projection_tribit_mults-->30<!--/fig-->
against <!--fig:sumcheck_tribit_mults-->37<!--/fig-->. At a step
of <!--fig:projection_step-->$1.5 \times 2^{23}$<!--/fig--> digits a merge costs
about <!--fig:projection_merge_mults-->290 million<!--/fig-->, <!--fig:projection_merge_over_sumcheck-->3.1<!--/fig-->
times the sum-check form's.<!--/guard--> <!--guard:projection_break_even:cb0c07-->The difference,
about <!--fig:projection_merge_more_mults-->200 million<!--/fig--> word multiplications, hardly
moves with the step's length, while the saving grows with the circuits' digits. So the Booleanity
projection is the dearer form for a small transaction and the cheaper one for a large one. Without
zero knowledge, a recovery transaction of two
inputs, <!--fig:projection_recovery2_digits-->3.7 million<!--/fig--> digits,
is <!--fig:projection_recovery2_pct-->35<!--/fig-->% <!--fig:projection_recovery2_way-->dearer<!--/fig-->
by it; one of eight inputs, <!--fig:projection_recovery8_digits-->6.7 million<!--/fig--> digits,
is <!--fig:projection_recovery8_pct-->2.4<!--/fig-->% <!--fig:projection_recovery8_way-->cheaper<!--/fig-->;
and one of 32 inputs, <!--fig:projection_recovery32_digits-->27 million<!--/fig--> digits,
is <!--fig:projection_recovery32_pct-->8.2<!--/fig-->% <!--fig:projection_recovery32_way-->cheaper<!--/fig-->.<!--/guard-->
The saving has a ceiling, since a constraint's terms cost the same by either form: for a circuit of
hashes it is about <!--fig:projection_blake3_saving_pct-->16<!--/fig-->% of a BLAKE3 compression's
cost.

The reason to leave the Booleanity projection out of [the rule of thumb](#a-rough-cost-model), and
of the tables of [Writing Kishu Circuits](kishu-circuits.md), is that it cannot be used with zero
knowledge, and a transaction without zero knowledge is not a case intended for deployment.

## Committing the witness using Akita

In order to avoid complicating [the description of Kishu's
arithmetization](kishu-arithmetization.md#the-arithmetization), alphabets start at zero for all
digit widths, whatever the commitment scheme does. A scheme may hold a digit in another alphabet of
the same size. Akita holds its base-8 digits balanced, in $\{-4, \ldots, 3\}$, and Kishu commits a
tribit that way. It commits a bit as it is, in $\{0, 1\}$.
Every committed value then lies in a tribit's alphabet, so the commitment is as secure as it is for
a witness of tribits: the range check confines a tribit to its alphabet and no further, so the
commitment's security already has to hold for every vector of such values.

This is a fixed shift of each digit, $\mathbf{w} = \mathbf{w}' + \mathbf{o}$, where a digit's offset
in $\mathbf{o}$ is 4 for a tribit and 0 for a bit. Substituting the shift leaves a
constraint of the same form in the committed digits $\mathbf{w}'$, with the same $\mathbf{A}_j$ and
$\mathbf{B}_j$:

$$\innerprod{\mathbf{A}_j \mathbf{w}'}{\mathbf{B}_j \mathbf{w}'} + \mathbf{c}'_j \mathbf{w}' + s_j = \mathbf{v}_j,$$

where
$\mathbf{c}'_j = \mathbf{c}_j + (\mathbf{A}_j \mathbf{o})^{\mathsf{T}} \mathbf{B}_j + (\mathbf{B}_j \mathbf{o})^{\mathsf{T}} \mathbf{A}_j$
and $s_j = \innerprod{\mathbf{A}_j \mathbf{o}}{\mathbf{B}_j \mathbf{o}} + \mathbf{c}_j \mathbf{o}$.
The products' offset terms are linear in $\mathbf{w}'$, so they are absorbed into the coefficient
row.

The remaining constant shift $s_j$ is absorbed through the constant digit $\mathbf{w}_0 = 1$. That
digit is a tribit, so its committed value $\mathbf{w}'_0$ is $-3$, and adding $-s_j / 3$ to the
first entry of $\mathbf{c}'_j$ removes $s_j$ from the constraint.

So the offsets are a detail of the implementation, cancelled in the coefficients when the step
circuit is compiled, and the arithmetization does not depend on the commitment scheme's alphabets.

## The range check

The range check follows Akita's, extended to a witness of two widths. Akita checks one alphabet for
a whole table, and its smallest alphabet has four values. Kishu checks two alphabets, one inside the
other.

**The layout.** What is committed and range-checked is a step. The nodes that a step holds, or the
parts of them, are compiled with the step's merge into one circuit in the same arithmetization, the
**step circuit**. The threshold $\theta$ is chosen for the compiled step circuit: it is the number
of tribits that the step uses. The step circuit's positions are ordered by width, as [the circuit's
definition](kishu-arithmetization.md#the-arithmetization) has them: tribits at positions
$0 \leq i < \theta$, and bits at $\theta \leq i < N$. Without loss of generality, the description
below takes the number of positions to be a power of two, $N = 2^n$. If it is not, then we can
virtually zero-pad the committed witness vector $\mathbf{w}'$ to a power of two (it does not matter
what this makes $\mathbf{w}$ for those positions, because they are never accessed).

**The vanishing polynomials.** The check works on each digit's committed value $\mathbf{w}'_i$,
which is in $\{0, 1\}$ for a bit and $\{-4, \ldots, 3\}$ for a tribit. Write $w'(x)$ for the
committed value at position $x$. Let $R_b$ be the polynomial that vanishes exactly on the alphabet
of $b$ values:

$$R_2(T) = T\,(T - 1), \qquad R_8(T) = R_2(T)\,R_2(T - 2)\,R_2(T + 2)\,R_2(T + 4).$$

A bit's alphabet is inside a tribit's, so a bit is a root of $R_8$ too.

**The bit image.** Define the bit image of position $x$ as $a(x) = R_2(w'(x)) = w'(x)\,(w'(x) - 1)$.
$R_8$ has the bit image as a factor, and is built from it by multiplications of forms that are
linear in what came before:

$$R_8(w') = M\,(M - 16a - 32w' + 72) \;\text{ where }\; M = a\,(a + 4w' + 2).$$

So, given the bit image, the prover evaluates $R_8$ at a point with two multiplications. The two
factors of $R_8$ vanish on $\{-2, \ldots, 1\}$ and on $\{-4, -3, 2, 3\}$; they differ by a linear
form because those sets have the same sum. Fully factored, $R_8$ would take three multiplications.

**The block.** The tribit block is the first $2^\ell$ positions, with $\ell$ least such that
$2^\ell \ge \theta$: the positions whose top $n - \ell$ index bits are 0. It may hold bits besides
the tribits. The block depends on the number of tribits alone, and not on the witness's length or
its padding. A step circuit that gains tribits past a power of two takes the next larger block. That
costs the block's sum-check one more round and no more, since the bits in a block cost its check
nothing.

**The check.** Because the alphabets are nested, a bit passes a tribit's check. So a range sum-check
of Akita's kind runs over the whole block, with no selector for the positions that hold bits. There
are two claims. Write $[P]$ for 1 if $P$ holds and 0 otherwise.

1. For the tribit block, a range sum-check at basis 8. The verifier draws a point $\tau_8$, and the
   prover shows
   $$0 = \sum_{x < 2^\ell} \operatorname{eq}(\tau_8, x)\; R_8\bigl(w'(x)\bigr),$$
   with $R_8$ in the form above. The table $a$ is virtual: it is not committed. The sum-check
   ends at a point $r_8$, with values $s_8$ and $t_8$ that the prover sends for $\widetilde a$ and
   $\widetilde{w'}$ there. A step circuit whose only tribit is the constant digit has no such claim,
   since the constraint at index 0 already fixes that digit.
2. Two terms more in the constraint sum-check, for a fresh point $\tau'$ and a batching scalar
   $\alpha$:
   $$\sum_{x < N} \Bigl(\alpha \operatorname{eq}(\tau', x)\,[x \ge \theta] + \operatorname{eq}(\bar r_8, x)\Bigr)\; w'(x)\,\bigl(w'(x) - 1\bigr) = s_8,$$
   $$\sum_{x < N} \operatorname{eq}(\bar r_8, x)\; w'(x) = t_8.$$
   Here $\bar r_8$ is $r_8$ with its remaining high coordinates set to 0, so that the equality
   weight is the block's own and zero outside the block. The first part of the first sum says
   that every bit has bit image zero, which is the Booleanity check. Its second part ties $s_8$
   to the committed witness. The second sum, which is linear in the witness and has no product,
   ties $t_8$ to it.

The bits that share the block cost its sum-check nothing. Their bit image is zero, and it is a
factor of $R_8$, so to the block's check they are a run of zeros beside the tribits, which the
prover skips.

**Who checks it.** A step's proofs are verified by the merge of the next step. That merge takes
$\theta$ as a private input, bound to the step circuit's description as the coefficient matrices
are. Only the Booleanity weight reads it. Its multilinear extension at the constraint sum-check's
final point $\rho$ is $\sum_{x \ge \theta} \operatorname{eq}(\tau', x) \operatorname{eq}(\rho, x)$,
which takes a number of multiplications linear in $n$, since the interval is a union of at most $n$
blocks on each of which the sum is a product. Nothing that depends on the threshold is folded.

**Its cost.** Every digit pays one product, for its bit image in the second claim. A tribit pays two
multiplications more at each point of the first claim's sum-check. The first's summand has degree 4
in the tables $a$ and $w'$ however it is grouped, so its sum-check has the degree of Akita's at
basis 8. A product's rate is measured for a sum-check with 4 evaluation points a round and 2
multiplications at each; the tribit block's has 6 points and 3 multiplications, and 18 is 2.25 times
8. So a plain count would charge a tribit 3.25 products: one for its bit image and 2.25 for the
block.

That would be too much. The two together are the whole of Akita's range check at basis 8, its
product stages and the leaf that ties them to the witness, and Akita's check measures less than 3.25
products at every table size, since it computes its first rounds from small tables. So the model
charges a tribit 2.25 products for its whole range check, and does not charge its bit image
again. <!--guard:tribit_range_within_measured:928b2c-->At the page's rate that
is <!--fig:tribit_range_model_ns-->7.3<!--/fig--> ns a tribit, which lies within what Akita's own
range check at base 8 measures: <!--fig:range_ns_8_max-->9.05<!--/fig--> ns a digit at a table of
$2^{20}$ digits, falling to <!--fig:range_ns_8_min-->4.73<!--/fig--> ns at $2^{24}$.<!--/guard-->

**Its soundness.** Each $R_b$ has $b$ distinct roots in $\mathbb{F}_q$ and no others, so no lift to
the integers is needed. The first claim has the degree of Akita's range sum-check at basis 8, and so
its error: at most $6\ell/\lvert E \rvert$, $\ell$ for the random point and five for each variable
of the sum-check. [Kishu's Soundness Obligations](kishu-soundness.md) states the bits' part as its
Theorem B. The statement for a witness of both widths is not yet written there.

## Why tribits

A value that enters constraints only through linear combinations could be held in digits of any
width. Three things decide the width: the commitment, the mask, and the range check. They are
compared here by what one bit of a value costs the prover.

**The commitment does not depend on the width.** Akita's product of the matrix and the digits
takes the same time for digits of 1, 3, and 8 bits, to within 1%
([the frontier page](pareto-template.html#prover-work) has the measurement). So a wider digit
commits more bits of a value for the same work.

**Nor does the mask, nearly.** With zero knowledge, the masking fold samples and commits one
coordinate for each digit of the accumulator. That is the larger part of a digit's
cost: <!--fig:mask_share_ns-->18.7<!--/fig--> ns a digit in the recovery transaction,
against <!--fig:bit_image_ns-->3.26<!--/fig--> ns for a product. A wider digit makes the coordinate
a little wider, which the comparison below leaves out, in the wider digit's favour.

**The range check grows with the alphabet.** Akita's range check has a path for bases 4 and 8 whose
first four rounds are computed from small tables. A wider base gets two such rounds, and then whole
product stages ([\[DBK+26\]](#ref-dbk26), §2.3). Measured alone, on tables of $2^{20}$ to
$2^{24}$ digits, Akita's range check at base 16 takes <!--fig:range_16_over_8_min-->2.4<!--/fig-->
to <!--fig:range_16_over_8_max-->4.5<!--/fig--> times as long a digit as at base 8, and at base
64, <!--fig:range_64_over_8_min-->12<!--/fig--> to <!--fig:range_64_over_8_max-->22<!--/fig-->
times.

The table adds these up. A bit pays the measured commitment and one product, its Booleanity check. A
digit of a wider base pays the measured commitment and Akita's measured range check at its base,
which is the whole check. With zero knowledge it also pays the masked matrix's rate and the mask's
share. A transaction pays for its mask once, at the length of its steps. The last column shares that
payment over the digits of one step, the transaction's last, so it is for a digit of that step. In a
transaction of one step that is every digit. A digit of an earlier step pays the masked matrix's
rate and no mask, and its comparison is close to the one without zero knowledge. Each range is over
the three table sizes measured.

| Digit | Bits | Range check, a digit | A value bit | A value bit of the<br>last step, zk |
|---|:---:|:---:|:---:|:---:|
| a bit | 1 | none | <!--fig:per_bit_ns_2-->8.31<!--/fig--> ns | <!--fig:per_bit_ns_2_zk-->27.8<!--/fig--> ns |
| base 4 | 2 | <!--fig:range_ns_4-->2.22 to 2.31<!--/fig--> ns | <!--fig:per_bit_ns_4-->3.63 to 3.68<!--/fig--> ns | <!--fig:per_bit_ns_4_zk-->13.4<!--/fig--> ns |
| base 8, a tribit | 3 | <!--fig:range_ns_8-->4.73 to 9.05<!--/fig--> ns | <!--fig:per_bit_ns_8-->3.26 to 4.70<!--/fig--> ns | <!--fig:per_bit_ns_8_zk-->9.75 to 11.2<!--/fig--> ns |
| base 16 | 4 | <!--fig:range_ns_16-->20.6 to 21.8<!--/fig--> ns | <!--fig:per_bit_ns_16-->6.42 to 6.70<!--/fig--> ns | <!--fig:per_bit_ns_16_zk-->11.3 to 11.6<!--/fig--> ns |
| base 32 | 5 | <!--fig:range_ns_32-->51.6 to 54.0<!--/fig--> ns | <!--fig:per_bit_ns_32-->11.3 to 11.8<!--/fig--> ns | <!--fig:per_bit_ns_32_zk-->15.2 to 15.7<!--/fig--> ns |
| base 64 | 6 | <!--fig:range_ns_64-->106<!--/fig--> ns | <!--fig:per_bit_ns_64-->18.5 to 18.6<!--/fig--> ns | <!--fig:per_bit_ns_64_zk-->21.7 to 21.8<!--/fig--> ns |

The result is clear where the mask is paid and close where it is
not. <!--guard:tribits_least_per_bit_zk:f4eaa5-->With zero knowledge, in a step that pays for the
mask, a tribit is the cheapest way to hold a bit of a value, at every table size
measured.<!--/guard--> <!--guard:narrow_bases_least_per_bit:a3e781-->Without zero knowledge bases 4
and 8 are both cheaper than a bit or any wider base.<!--/guard--> Akita's authors chose the same
base for the same reason: "For prover efficiency, we choose $b = 8$" ([\[DBK+26\]](#ref-dbk26),
footnote 10).

Bits remain as the second width because bitwise operations need them: tribits have no XOR of degree
two. Base 4 as a third width <!--guard:base4_cheaper_at_smallest_only:0e0cc9-->would be dearer than
base 8 with zero knowledge, and without it cheaper at the smallest table measured
alone,<!--/guard--> and each width adds a block to the range check.

The comparison depends on the range check's cost growing with the alphabet. A range check whose
cost for each digit did not grow, such as a lookup argument, would favour wider digits. Akita has
none.

## Digits and constraints

A digit pays for its range check as well as its commitment: one product for a bit, and the
equivalent of 2.25 for a tribit ([The range check](#the-range-check)). A bit's product is its
Booleanity check, at <!--fig:bool_projection_per_bit-->2.5<!--/fig-->
or <!--fig:bool_sumcheck_per_bit-->9.8<!--/fig--> word multiplications by the Booleanity projection
or the sum-check form. Every step with zero knowledge uses the sum-check form.

A digit also has to be built: the prover turns the circuit's values into digits and packs them. That
is charged <!--fig:kishu_witness_digit_mults-->9.5<!--/fig--> word multiplications a digit, the rate
that the [Tanuki experiment](tanuki.md#an-implementation) measures for building a bit of its
witness. Running the circuit to find the values is synthesis, which is not included in any family's
time here.

A step's constraints are charged as well as its digits. The constraint PIOP is a sum-check over the
committed table, and costs about <!--fig:constraint_term_mults-->21<!--/fig--> word multiplications
for each product term of a constraint. The range check's products are charged at the Booleanity
sum-check's rate, <!--fig:bool_sumcheck_per_bit-->9.8<!--/fig-->. A nonzero coefficient of a linear
combination costs <!--fig:nonzero_small_mults-->2<!--/fig--> for a small constant,
or <!--fig:nonzero_field_mults-->4<!--/fig--> for a field constant. All of this is charged for the
application's constraints and the merge's alike, and the PIOP's transcript is absorbed and its
verifier run in the merge above.

The two rates differ because the two sum-checks do. Akita computes the first rounds of its range
check from small tables. It can do that because every entry is a small digit and the weights are an
equality polynomial. A constraint's product term has neither: its factors gather digits from
anywhere in the table, and its weight is a sum over the constraints that use it. So a term is
charged the measured rate of a weighted sum-check over the same field that has no such tables. That
is the bit sum-check of [Hinoki's hybrid
prover](hinoki-measurements.md#the-hybrid-prover), <!--fig:constraint_term_ns-->7.0<!--/fig--> ns
for each bit of its padded witness. <!--guard:constraint_term_over_range:6aa2a6-->A term's charge
is <!--fig:constraint_term_over_range_x-->2.2<!--/fig--> times that of a product of the range
check.<!--/guard-->

That rate is transplanted, and it may be generous. The hybrid's sum-check is over words whose bits
have weights in geometric progression, which is a structure of its
own. <!--guard:range_base64_over_term:6ac7f4-->Akita's range check at base 64, where it does not
take the small tables, is measured at <!--fig:akita_range_base64_ns-->106<!--/fig--> ns a digit,
which is <!--fig:range_base64_over_term_x-->15<!--/fig--> times a term's
charge.<!--/guard--> <!--guard:experiment_product_over_term:ddeba3-->The [Tanuki
experiment](tanuki.md#an-implementation) measures a product of two hash bits
at <!--fig:tanuki_experiment_product_ns-->116<!--/fig--> ns, which
is <!--fig:experiment_product_over_term_x-->16<!--/fig--> times a term's charge.<!--/guard-->
Neither program has a path made for such products, and no sum-check of constraints such as Kishu's
has been measured with one.

The nonzero's rate is derived, as one
multiplication of an element of the extension by the constant, and has not been measured. A
combination often takes a group of digits with the weights that assemble them into one value; we
call any such group of at most 64 bits a "word". A word of 64 bits can exceed the field's size, so
one is used only where a value that wraps around does no harm, as for a transcript word in [The
merge](#the-merge). A word counts as one entry, not one for each of its digits: the prover
multiplies by the constant once for the word, and spreads the result over its digits in one pass
over the witness. That holds for any fixed assignment of digits to words, whatever their order. The
pass is not charged.

Its claimed evaluations live in the 64-bit field itself, Akita's commitment modulus. A Pasta value
is held as digits like any other value, and its arithmetic is a relation over them ([Pasta
multiplication by two routes](kishu-circuits.md#pasta-multiplication-by-two-routes)). So Kishu does
not use the decoupled commitment, and its soundness rests on Akita's own at the 64-bit profile and
on the Booleanity check's: a sum-check's, or the draft's certificate where the Booleanity projection
is used. Its opening proof and decider are priced on the plan and measurement of Akita's 64‑bit
variant, the same profile, at Kishu's digit count.

## Nodes, steps, and the fold

A transaction's proof is a directed acyclic graph of **nodes**, each with a circuit: the recovery
circuit is one, and so is each of a Tachyon transaction's actions. An edge runs from a node to one
that uses its output. The prover works through the graph in **steps**, each node after the ones it
depends on. A
Kishu step is one committed witness of a chosen length in digits, the same for every step of a
transaction, and it has one evaluation claim.

The nodes' circuits are packed into the steps. If a node's circuit would not fit in a step, it is
compiled into multiple step circuits. A **first step**, one that takes in no other, holds circuits
alone. A later step takes in one or two earlier steps, and also holds a **merge**. A merge is the
succinct verifier of each step taken in, which checks that step's transcripts and leaves its claim
about its commitment unopened, and the accumulation verifier, which checks that the claims owed were
folded into one accumulator. A merge that takes in one first step has one claim before it and
nothing to fold, so it is the succinct verifier alone, and the claim is carried on as the
accumulator. So a later step has less room for the application than a first step has, by the merge's
digits.

Whatever a step holds is compiled into one circuit in Kishu's arithmetization, the step circuit,
with its tribits placed first ([the range check's layout](#the-range-check) says how). A position
that no circuit uses holds a zero digit. It costs the commitment and the range check nothing, and a
merge's sum-checks pass over it.

With zero knowledge the user ends with one **fold**, which hides the last accumulator behind a
mask before it is handed to the aggregator. The accumulator is one step long, whatever the step
holds, and the mask has a coordinate for each of its digits. So the mask's cost follows the step's
length and not the circuits in it, and a transaction pays it once.

<figure id="structure-figure">
<svg viewBox="0 0 760 480" role="img" aria-labelledby="structure-title structure-description" style="width: 100%; max-width: 760px; color: var(--fg); font-size: 14.5px">
<title id="structure-title">A Kishu transaction: a directed acyclic graph of nodes, packed into steps, a step merging the two that it takes in, and one masking fold</title>
<desc id="structure-description">Four nodes form a directed acyclic graph: node 3 uses the outputs of nodes 1 and 2, and node 4 uses those of nodes 2 and 3. The nodes are packed into three steps of equal length. Step 1 holds node 1 and some unused positions, and no merge. Step 2 holds node 2 and some unused positions, and no merge. Step 3 holds one merge, then nodes 3 and 4, then unused positions. Steps 1 and 2 each pass a proof and an accumulator to the merge in step 3, which folds the two accumulators into one. After step 3, the fold adds a mask as long as a step to the last accumulator, and the masked accumulator goes to the aggregator.</desc>
<style>#structure-figure text { fill: currentColor; } #structure-figure .small { font-size: 12.5px; } #structure-figure rect { stroke: currentColor; stroke-width: 1; } #structure-figure .node { fill: var(--table-alternate-bg, #eee); } #structure-figure .merge { fill: var(--quote-bg, #ddd); } #structure-figure .unused { fill: none; stroke-dasharray: 4 3; } #structure-figure .mask { fill: var(--links, #48c); fill-opacity: 0.25; } #structure-figure .arrow, #structure-figure .edge { fill: none; stroke: currentColor; marker-end: url(#structure-arrowhead); } #structure-figure .arrow { stroke-width: 1.2; } #structure-figure .edge { stroke-width: 0.8; }</style>
<defs><marker id="structure-arrowhead" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0 0 L10 5 L0 10 z" fill="currentColor"/></marker></defs>
<text x="20" y="22">A transaction's nodes, each with its circuit, in a directed acyclic graph</text>
<rect class="node" x="20" y="42" width="110" height="36" rx="6"/><text x="75" y="65" text-anchor="middle">node 1</text>
<rect class="node" x="20" y="94" width="70" height="36" rx="6"/><text x="55" y="117" text-anchor="middle">node 2</text>
<rect class="node" x="250" y="42" width="150" height="36" rx="6"/><text x="325" y="65" text-anchor="middle">node 3</text>
<rect class="node" x="520" y="94" width="120" height="36" rx="6"/><text x="580" y="117" text-anchor="middle">node 4</text>
<path class="edge" d="M130 60 L248 60"/>
<path class="edge" d="M90 112 L248 60"/>
<path class="edge" d="M90 112 L518 112"/>
<path class="edge" d="M400 60 L518 112"/>
<text x="20" y="180">Its steps, each one committed witness of the same chosen length</text>
<text x="20" y="212" class="small">step 1: no merge</text>
<rect class="node" x="20" y="220" width="110" height="36"/><text x="75" y="243" text-anchor="middle">node 1</text>
<rect class="unused" x="130" y="220" width="110" height="36"/>
<text x="20" y="292" class="small">step 2: no merge</text>
<rect class="node" x="20" y="300" width="70" height="36"/><text x="55" y="323" text-anchor="middle">node 2</text>
<rect class="unused" x="90" y="300" width="150" height="36"/>
<text x="420" y="252" class="small">step 3</text>
<rect class="merge" x="420" y="260" width="50" height="36"/><text x="445" y="283" text-anchor="middle">merge</text>
<rect class="node" x="470" y="260" width="85" height="36"/><text x="512.5" y="283" text-anchor="middle">node 3</text>
<rect class="node" x="555" y="260" width="65" height="36"/><text x="587.5" y="283" text-anchor="middle">node 4</text>
<rect class="unused" x="620" y="260" width="20" height="36"/>
<path class="arrow" d="M240 238 L416 270"/>
<path class="arrow" d="M240 318 L416 286"/>
<text x="330" y="222" class="small" text-anchor="middle">proofs and accumulators</text>
<path class="arrow" d="M530 296 V336"/>
<text x="20" y="380">The fold, once for the transaction</text>
<rect class="node" x="420" y="340" width="220" height="36"/><text x="530" y="363" text-anchor="middle">last accumulator</text>
<text x="406" y="399" text-anchor="end">+</text>
<rect class="mask" x="420" y="376" width="220" height="36"/><text x="530" y="399" text-anchor="middle">mask</text>
<path class="arrow" d="M530 412 V440"/>
<text x="530" y="460" class="small" text-anchor="middle">masked accumulator, to the aggregator</text>
<rect class="node" x="20" y="416" width="22" height="14"/>
<text x="50" y="428" class="small">a node's circuit: digits in use</text>
<rect class="merge" x="20" y="436" width="22" height="14"/>
<text x="50" y="448" class="small">the merge of the steps taken in</text>
<rect class="unused" x="20" y="456" width="22" height="14"/>
<text x="50" y="468" class="small">unused positions</text>
</svg>
<figcaption>A transaction of four nodes in three steps. The last accumulator is one step long, and the mask has a coordinate for each of its digits, used or not. Lengths are not to scale.</figcaption>
</figure>

[The naming survey](../book/src/proof-systems/naming-survey.md) has these terms.

## The merge

Kishu's merge is Akita's, costed in digits. A committed bit is one digit, so a BLAKE3 compression of
the transcript is <!--fig:blake3_chained_bits-->11,216<!--/fig--> digits and the images' reductions
one per bit. [Conventional hashes](kishu-circuits.md#conventional-hashes) gives a compression's
accounting, by what its output is used for.

BLAKE3 splits a message into chunks of <!--fig:blake3_chunk_bytes-->1,024<!--/fig--> bytes, each a
chain of compressions over its 64-byte blocks, and joins the chunks' outputs by a binary tree of
parent compressions, one fewer than the chunks. Over a whole transcript the parents would
be <!--fig:blake3_parent_overhead_pct-->6.25<!--/fig-->% more compressions in every merge.

So the transcript is a Merkle–Damgård chain at the application level. Each link is a keyed BLAKE3
call on one 64-byte block of the transcript, whose key is the previous call's output. Every call is
BLAKE3 as specified, in its keyed mode, on a single block, so it is one compression, and the
transcript takes exactly one compression a block. The key is the compression's chaining value, so
each output but the last is consumed as one, and the last is the hash's output. The first call's key
is fixed. It can be set to a 32-byte domain separator as a hedge against cross-protocol attacks.

The last block of input must be strictly less than 64 bytes, so a transcript whose length is a
multiple of 64 bytes ends with an empty block. This ensures that the last block is domain-separated
from the other blocks' input, which is necessary for the security of the Merkle–Damgård mode. It
also rules out length-extension attacks. A hash that pads its last block in the simple
Merkle–Damgård way has inadequate domain separation: a padded block is still a possible full block.
BLAKE3's keyed mode partitions the compression function's inputs by length and by mode, through its
inputs $b$ and $d$, the number of input bytes in the block and the domain-separation flags
([\[OANW20\]](#ref-oanw20), §2.2). So the output of a call on a short block is never the chaining
value of a longer transcript.

This chain is BLAKE3's arrangement alone. At the frontier page's [170-bit security
floor](security-floors.md#the-170-bit-floor) the transcript's hash is BLAKE2b-384, or SHA3-384, used
as it is specified. BLAKE2b is already a chain of compressions, over 128-byte blocks, with no tree
above them, and SHA3-384 is a sponge.

The merge does not check that a transcript word the prover supplies is canonical, though 59 values
of $\mathbb{F}_q$ have two representations in 64 bits. It reads a word's value as the linear form of
its bits, so the bits that are hashed determine one field element. That is what soundness needs of a
transcript: a query to the hash fixes the message it is a query for. A second representation of a
value is a second query for the same message, which costs the prover a query like any other attempt,
so it gives no advantage in grinding; where a challenge is behind a proof of work, each
representation needs its own. An honest prover supplies canonical words, so that the transcript can
be recomputed outside the circuit. Canonicity matters where equal field values are taken to mean
equal bit strings, as in the [static cap](recovery-ironwood.md#a-static-cap-for-the-merkle-path) of
the recovery circuit, which compares a digest's limbs with a table's entries.

The merge's arithmetic is over the 64-bit field and its quadratic extension, which is the PIOP's own
field. As in BitZ, the constraint PIOP runs over the ring itself, and only the final linear claim is
proved on the bits. So a multiplication there is one constraint, with no bit decomposition and no
quotient. But every wire is committed as tribits: <!--fig:fp64_digits-->22<!--/fig--> digits for a
field element and <!--fig:e_mult_digits-->44<!--/fig--> for a product in the extension. So the
sum-check's arithmetic is <!--fig:sumcheck_gates-->400<!--/fig--> such products, each step's
evaluation claim <!--fig:claim_gates-->4<!--/fig--> and the Booleanity sum-check's verifier
about <!--fig:bool_sumcheck_merge_mults-->3,000<!--/fig-->; the Booleanity projection's verifier
scans <!--fig:bool_projection_scan-->3.1 million<!--/fig--> sampled coefficients, a digit each. The
transcript's elements and each step's claimed evaluation are elements of the
extension, <!--fig:kishu_claim_bytes-->16<!--/fig--> bytes, and the Booleanity sum-check's own
transcript is absorbed with them.

Under the Poseidon option the transcript is hashed by Poseidon over the 64-bit field at width 12 and
rate 8 with the $x^3$ S-box: <!--fig:fp64_poseidon_mults-->276<!--/fig--> multiplications a
permutation at <!--fig:fp64_digits-->22<!--/fig--> digits
each. <!--guard:poseidon_fewer_digits_than_blake3:82eb62-->That
is <!--fig:poseidon_of_blake3_digits_pct-->54<!--/fig-->% of BLAKE3's committed digits per absorbed
byte, fewer because Poseidon's wires are tribits where BLAKE3's are bits.<!--/guard--> A permutation
is <!--fig:fp64_poseidon_mults-->276<!--/fig--> constraints
with <!--fig:poseidon_fp64_piop_nonzeros-->13,800<!--/fig--> nonzeros of field constants, where a
BLAKE3 compression is <!--fig:blake3_piop_terms-->7,536<!--/fig-->
with <!--fig:blake3_piop_nonzeros-->37,760<!--/fig--> of small ones, and these are charged at the
rates above. <!--guard:hash_blake3_dearer_by_under_half:44ed44-->Per 64 bytes absorbed, commitments
and constraints together, BLAKE3 costs <!--fig:blake3_64b_mults-->520,000<!--/fig--> word
multiplications and Poseidon <!--fig:poseidon_64b_mults-->280,000<!--/fig-->, so BLAKE3 is the
dearer by <!--fig:hash_64b_within_pct-->83<!--/fig-->%.<!--/guard--> BLAKE3 is the default all the
same. An arithmetic hash such as Poseidon is more exposed to cryptanalytic attack, and BLAKE3's cost
is still deployable. The rates behind both figures are rough besides, and the margin moves with
them. Both hashes are kept as variants of Kishu on the frontier page, each a family of its own in
the list and the plot. The BLAKE3 configurations appear under either hash option and the Poseidon
configurations under the arithmetic-hash option, and the frontier decides between them.

## A rough cost model

The unit costs above, gathered. A digit is one committed bit or tribit. A term is one product term
of a constraint. A digit's range check has products of its own, at their own rate. The word
multiplications are native 64-bit ones on the prover.

**A rule of thumb.** <!--guard:digit_cost_rule:d938f7-->Costs are counted in doodads, a unit of
about <!--fig:digit_rule_unit_mults-->1.9<!--/fig--> word multiplications. A bit
costs <!--fig:bit_doodads-->13<!--/fig--> doodads and a
tribit <!--fig:tribit_doodads-->19<!--/fig-->, all in: about three to commit the digit, about five
to build it, and the rest for its range check. With zero knowledge a digit costs one doodad more. A
product term of a constraint costs <!--fig:doodads_per_term-->15<!--/fig--> doodads, which covers
its coefficients.<!--/guard--> That figure is a heuristic: it allows a term a few coefficients, as a
hash's terms have. Where a constraint's linear combinations are very large, as in [selecting one of
many fixed points](kishu-circuits.md#selecting-a-fixed-point), the count is precise
instead: <!--fig:doodads_per_wide_term-->11<!--/fig--> doodads for each of the constraint's terms,
and one doodad for each of its nonzero coefficients, which is a nonzero's two word multiplications.
The model's own costs, which the rule approximates to within a twentieth, are in the table. What a
transaction pays once, for its opening and its mask, and what its merges cost, have a rule of thumb
of their own under [What the writer pays](kishu-circuits.md#what-the-writer-pays).

| What | Digits | Terms | Prover work |
|---|---|---|---|
| a committed digit | 1 | | <!--fig:kishu_digit_mults-->5.62<!--/fig--> word multiplications to commit, <!--fig:kishu_digit_mults_masked-->7.83<!--/fig--> under zero knowledge, and <!--fig:kishu_witness_digit_mults-->9.5<!--/fig--> to build; <!--fig:bool_sumcheck_per_bit-->9.8<!--/fig--> for each product of its range check, one for a bit and the equivalent of 2.25 for a tribit |
| a constraint term | | 1 | <!--fig:constraint_term_mults-->21<!--/fig--> word multiplications; a nonzero <!--fig:nonzero_small_mults-->2<!--/fig--> or <!--fig:nonzero_field_mults-->4<!--/fig--> |
| a field element of $\mathbb{F}_q$; a product in $E$ | <!--fig:fp64_digits-->22<!--/fig-->; <!--fig:e_mult_digits-->44<!--/fig--> | 1 | |
| a step | its length, chosen | | its digits' commitment and its constraints' PIOP |
| the merge of one step | <!--fig:kishu21_blake3_digits-->1.2 million<!--/fig--> in a step of $2^{21}$ digits | | as a step's |

The costs of hashes and of arithmetic in a larger field, in the same units, are in
[Writing Kishu Circuits](kishu-circuits.md#costs).

A transaction's prover work is then its steps' commitments and PIOPs, a merge for each step, the
fold's sum-checks over the accumulator, and the final opening. The frontier page's axes
[Accumulation prover](pareto-template.html#accumulation-prover), [Prover commitment
work](pareto-template.html#prover-work), and [Transaction
prover](pareto-template.html#transaction-prover) say how each is counted, and its [Step
rank](pareto-template.html#step-rank) section how the step size is chosen. Zero knowledge adds the
masked accumulation matrix's rate to every digit and the masking fold once per transaction, as [Zero
Knowledge for a Lattice Accumulation Step](zk-fiat-shamir-with-aborts.md) describes.

## Differences from Ragu

[Relation to Ragu's arithmetization](kishu-arithmetization.md#relation-to-ragus-arithmetization)
compares the two arithmetizations. In brief: a Ragu circuit of $g$ gates is over the Pallas base
field, with four wires to a gate, two fixed products in each gate, and $4g$ linear constraints. A
Kishu circuit's wires are digits of one or three bits, and its constraints are quadratic over the
64-bit field, with any number of products each.

This section compares the rest of the two schemes.

Ragu commits a step's trace as one structured polynomial of degree below $4g$, by Pedersen, and
checks the gates and constraints together by one revdot identity at random points, sound by
Schwartz–Zippel in the field. A step of step rank $r$ commits $2^r$ coefficients, so
$2^{r-2}$ gates: at step rank 13, Ragu's production step rank, 2,048 gates, which every one of
Tachyon's circuits fits. Kishu differs in these ways:

- **A value's digits cost less than a coefficient.** Ragu's gate costs about one Pallas
  multiplication of Pedersen work per wire, about <!--fig:pedersen_per_coeff_13-->4,100<!--/fig-->
  word multiplications a coefficient at step rank 13. Kishu's digit
  costs <!--fig:kishu_digit_mults-->5.62<!--/fig--> 64-bit word multiplications to commit, so a
  Pasta value's <!--fig:value_digits-->85<!--/fig--> tribits
  cost <!--fig:kishu_value_commit_mults-->477<!--/fig-->, well under one coefficient.
- **Constraints are a sum-check, not a gate identity.** Ragu's constraints are the fixed gate shape
  and linear combinations, checked by one polynomial identity over the field. Kishu's are a
  sum-check PIOP over the committed table, as in BitZ and Zinc+'s universal constraint systems, with
  integer relations projected to the 64-bit field or to random primes. A constraint is charged by
  its product terms and nonzeros rather than by gates.
- **Hashes are cheap and Pasta arithmetic is dear.** In Ragu a Poseidon permutation over Pallas is
  about 192 gates and a Pasta multiplication one gate, while a bit-oriented hash would cost a gate
  per bit operation. In Kishu a BLAKE3 compression
  is <!--fig:blake3_bits-->11,344<!--/fig--> digits, one per bit, and a Pasta
  multiplication <!--fig:mult_fingerprint_digits-->85<!--/fig-->
  or <!--fig:mult_limbs_digits-->374<!--/fig--> digits by relation, since the field is not Pasta's.
  That is why the recovery circuit
  is <!--fig:app_recovery_kishu_fingerprint-->0.83 million<!--/fig--> digits
  against <!--fig:app_recovery_pasta_poseidon-->550,000<!--/fig--> Pasta gates, and why Zoodles,
  with no Pasta arithmetic, suits it. Kishu is not specialized to Pasta at all. Given that, it does
  well on Pasta in prover time, as the frontier page's transaction measure shows, and it would do as
  well on any large-field arithmetic.
- **The checking field is small.** Ragu's claimed evaluations are Pallas elements; Kishu's are
  elements of the 64-bit field's quadratic
  extension, <!--fig:kishu_claim_bytes-->16<!--/fig--> bytes, so a Pasta value is proved through
  limbs or a fingerprint.
- **The step is larger and its size is a knob.** Ragu's step is fixed at $2^{13}$ coefficients;
  Kishu's is $2^{\text{step rank}}$ digits over a range of step ranks, and one Kishu step holds
  several of Tachyon's circuits, as the [Zoodles](zoodles.md) page's packing shows.
- **The merge verifies a lattice fold.** Ragu's merge circuits verify Pedersen-IPA accumulation with
  Poseidon transcripts over Pallas ([the frontier page](pareto-template.html#slice-budget) has their
  sizes); Kishu's verify Akita's fold, its sum-checks and images, with a BLAKE3 or Poseidon
  transcript in digits, as [The merge](#the-merge) describes.
- **Zero knowledge by masking.** Ragu rerandomizes its proofs in two steps of their own; Kishu's
  accumulation is made zero-knowledge by a masking fold with rejection sampling, paid once per
  transaction, as the [zero-knowledge note](zk-fiat-shamir-with-aborts.md) describes.

## References

- <a id="ref-agk26"></a>[AGK+26] Alexander Abdugafarov, Albert Garreta, Amit Kumar, Michał Osadnik,
  Psi Vesely, Ilia Vlasov, Kai Zhe Zheng. Zinc+: SNARKs for polynomial rings.
  2026. <https://eprint.iacr.org/2026/855>
- <a id="ref-bgk26"></a>[BGK+26] Remco Bloemen, Albert Garreta, Marcin Kostrzewa, Shreyas Londhe,
  Lev Soukhanov, John Wu. BitZ: proofs and commitments in arbitrary rings through binary fields.
  2026. <https://eprint.iacr.org/2026/2141>
- <a id="ref-dbk26"></a>[DBK+26] Quang Dao, Omid Bodaghi, Amirhossein Khajehpour, Giuseppe Vitto,
  Mohammadtaghi Badakhshan, Markos Georghiades, Fengrun Liu, Jiapeng Zhang, Justin Thaler. Akita:
  a high-performance lattice-based polynomial commitment scheme.
  2026. <https://eprint.iacr.org/2026/1983>
- <a id="ref-oanw20"></a>[OANW20] Jack O'Connor, Jean-Philippe Aumasson, Samuel Neves, Zooko
  Wilcox-O'Hearn. BLAKE3: one function, fast everywhere. 2020.
  <https://github.com/BLAKE3-team/BLAKE3-specs/blob/master/blake3.pdf>
