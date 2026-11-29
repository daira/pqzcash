# What Kishu is made of

[Kishu's Arithmetization](kishu-arithmetization.md) defines what a node's circuit is written over.
This page describes how Kishu realizes it: the schemes it is built from, how the witness is
committed and range-checked, and what its units and its merge cost, as the [frontier
page](pareto-template.html#kishu) shows it. Every figure is the model's ([Regenerating the Study's
Numbers](REGENERATING.md)).

Kishu is an arithmetization in [BitZ](pareto-template.html#bitz)'s style over
[Akita](pareto-template.html#akita)'s commitment scheme.

Akita [\[DBK+26\]](#ref-dbk26) is a lattice-based polynomial commitment scheme, secure under the
Module-SIS assumption: it commits to a vector of small integers, its digits, by an Ajtai hash over a
ring with a 64-bit modulus (its own digits are balanced base-8 digits, a few bits each), and it
accumulates many such commitments into one by folding, so that a proof-carrying-data scheme can
defer the expensive opening to the end.

BitZ [\[BGK+26\]](#ref-bgk26) is a hash-based commitment scheme whose witnesses are bit-decomposed:
it commits the bits and proves an evaluation claim over any ring by lifting it to the integers.

Kishu takes BitZ's view of the witness as small integers and the constraint style of Zinc+'s
universal constraint systems [\[AGK+26\]](#ref-agk26). It commits the witness with Akita: bits where
the circuit needs bits, and Akita's range check in a small power-of-2 base (e.g. base-8) to form
integer words. So the committed vector is the witness itself, each digit shifted into Akita's
alphabet by a fixed offset; the range check certifies it, and Akita's accumulation replaces BitZ's
hashing-heavy proofs. A digit is therefore the unit in which this study counts a circuit's size.

The arithmetizations of BitZ and Kishu are not the same. BitZ states integer relations and proves
them by projecting to random prime fields. Kishu evaluates its constraints in $\mathbb{F}_q$,
Akita's commitment modulus. It reaches the integers either by keeping each constraint's sides within
a range no larger than $q$, the limb route, or by random-prime instances as BitZ does, the
fingerprint route.

The piece that such a combination needs is a range check over the lattice's own prime field, to
certify that every digit lies in its alphabet. For the wider digits that is Akita's own range
sum-check, and for the bits it is a Booleanity check, a sum-check of the same kind. [The range
check](#the-range-check) below describes the two together. So BitZ's exponent-lift
GKR, <!--fig:bitz_gkr_share_pct-->80<!--/fig-->% of its prover, goes away.

Where zero knowledge is not needed, the bits' check has a cheaper form, as an optimization. This is
described in an internal research draft of September 2026, provisional and unreviewed. In the draft,
the committed table's bits are certified by one unweighted quadratic identity plus an integer norm
bound, which a structured random projection supplies by revealing 160 coordinates. The draft
measures the reduction alone, single-threaded at $2^{27}$ bits over $2^{64} - 59$. The projection
prover takes <!--fig:bool_projection_prover_ms-->113<!--/fig--> ms
against <!--fig:bool_sumcheck_prover_ms-->438<!--/fig--> ms for the optimized conventional
Booleanity sum-check, with verifiers of <!--fig:bool_projection_verify_ms-->0.85<!--/fig-->
and <!--fig:bool_sumcheck_verify_ms-->0.023<!--/fig--> ms and payloads
of <!--fig:bool_projection_kb-->2.6 kbytes<!--/fig-->
and <!--fig:bool_sumcheck_kb-->1.7 kbytes<!--/fig-->. Neither includes the commitment opening or
hiding.

The projection reveals coordinates of the committed table. So the rows that use it have no zero
knowledge, and the zero-knowledge rows, which the frontier page shows by default, use the sum-check.
Whether the projection can be made zero-knowledge at all has not been examined. The draft's
certificates are conditional and not yet formalized; [Kishu's Soundness
Obligations](kishu-soundness.md) states what has to be proved.

Beneath the step interface, Kishu accumulates as Ragu does: each step's proof is folded into an
accumulator rather than verified, and a step's circuit is accompanied by a circuit that verifies the
fold of its input proofs' accumulators, the merge, written in the same arithmetization. The sections
below give how the witness is committed and range-checked, and price the arithmetization's units and
the merge. [Writing Kishu Circuits](kishu-circuits.md) prices hashes, arithmetic in a larger field,
and an application.

## Committing the witness using Akita

In order to avoid complicating [the description of Kishu's
arithmetization](kishu-arithmetization.md#the-arithmetization), alphabets start at zero for all
digit widths, whatever the commitment scheme does. A scheme may hold a digit in another alphabet of
the same size. Akita holds its base-8 digits balanced, in $\{-4, \ldots, 3\}$, and Kishu commits a
tribit that way. It commits a bit and a dibit as they are, in $\{0, 1\}$ and $\{0, \ldots, 3\}$.
Every committed value then lies in a tribit's alphabet, so the commitment is as secure as it is for
a witness of tribits: the range check confines a tribit to its alphabet and no further, so the
commitment's security already has to hold for every vector of such values.

This is a fixed shift of each digit, $\mathbf{w} = \mathbf{w}' + \mathbf{o}$, where a digit's offset
in $\mathbf{o}$ is 4 for a tribit and 0 for a bit or a dibit. Substituting the shift leaves a
constraint of the same form in the committed digits $\mathbf{w}'$, with the same $\mathbf{A}_j$ and
$\mathbf{B}_j$:

$$\innerprod{\mathbf{A}_j \mathbf{w}'}{\mathbf{B}_j \mathbf{w}'} + \mathbf{c}'_j \mathbf{w}' + s_j = \mathbf{v}_j,$$

where
$\mathbf{c}'_j = \mathbf{c}_j + (\mathbf{A}_j \mathbf{o})^{\mathsf{T}} \mathbf{B}_j + (\mathbf{B}_j \mathbf{o})^{\mathsf{T}} \mathbf{A}_j$
and $s_j = \innerprod{\mathbf{A}_j \mathbf{o}}{\mathbf{B}_j \mathbf{o}} + \mathbf{c}_j \mathbf{o}$.
The products' offset terms are linear in $\mathbf{w}'$, so they are absorbed into the coefficient
row.

The remaining constant shift $s_j$ is absorbed through the constant digit $\mathbf{w}_0 = 1$. That
digit's committed value $\mathbf{w}'_0$ is 1 if the first position holds a bit or a dibit, and $-3$
if it holds a tribit. Either way it is a known nonzero constant, and adding $s_j / \mathbf{w}'_0$ to
the first entry of $\mathbf{c}'_j$ removes $s_j$ from the constraint.

So the offsets are a detail of the implementation, cancelled in the coefficients when the circuit is
compiled, and the arithmetization does not depend on the commitment scheme's alphabets.

## The range check

The range check follows Akita's, extended to digits of several widths in one witness. Akita checks
one alphabet for a whole table, and its smallest alphabet has four values. Kishu checks three
alphabets, each inside the next.

**The layout.** The positions are ordered by width, as [the circuit's
definition](kishu-arithmetization.md#the-arithmetization) has them: dibits at $[0, \theta_1)$, bits
at $[\theta_1, \theta_2)$, and tribits at $[\theta_2, N)$. Without loss of generality, the
description below takes the number of positions to be a power of two, $N = 2^n$. If it is not, then
we can virtually zero-pad the committed witness vector $\mathbf{w}'$ to a power of two (it does not
matter what this makes $\mathbf{w}$ for those positions, because they are never accessed).

**The vanishing polynomials.** The check works on each digit's committed value $\mathbf{w}'_i$,
which is in $\{0, 1\}$ for a bit, $\{0, \ldots, 3\}$ for a dibit, and $\{-4, \ldots, 3\}$ for a
tribit. Write $w'(x)$ for the committed value at position $x$. Let $R_b$ be the polynomial that
vanishes exactly on the alphabet of $b$ values. These polynomials are nested:

$$R_2(T) = T\,(T - 1), \qquad R_4(T) = R_2(T)\,R_2(T - 2), \qquad R_8(T) = R_4(T)\,R_4(T + 4).$$

So a value in a narrower alphabet is a root of every wider alphabet's polynomial.

**The bit image.** Define the bit image of position $x$ as $a(x) = R_2(w'(x)) = w'(x)\,(w'(x) - 1)$.
Each of the other two polynomials has the bit image as a factor, and is built from it by
multiplications of forms that are linear in what came before:

$$R_4(w') = a\,(a - 4w' + 6), \qquad R_8(w') = M\,(M - 16a - 32w' + 72) \;\text{ where }\; M = a\,(a + 4w' + 2).$$

So, given the bit image, the prover evaluates $R_4$ at a point with one multiplication and $R_8$
with two. The two factors of $R_8$ vanish on $\{-2, \ldots, 1\}$ and on $\{-4, -3, 2, 3\}$; they
differ by a linear form because those sets have the same sum. Fully factored, $R_8$ would take three
multiplications.

**The blocks.** Two blocks of positions follow from the thresholds. The dibit block is the first
$2^k$ positions, with $k$ least such that $2^k \ge \theta_1$: the positions whose top $n - k$ index
bits are 0. The tribit block is the last $2^\ell$ positions, with $\ell$ least such that
$2^n - 2^\ell \le \theta_2$: the positions whose top $n - \ell$ index bits are 1. Where the witness
was padded, the padding is in this block, and the block is as large as the padded length makes it. A
block may hold bits besides its own digits.

The two blocks differ in their top index bit, and so are disjoint, unless $k = n$ or $\ell = n$.
Where they overlap, a position in both is checked as a dibit, so it has to hold a dibit or a bit. So
the tribits have to lie outside the dibit block: $2^k \le \theta_2$. That always holds when $k < n$
and $\ell < n$. With $k = n$ it asks that there be no tribits, and with $\ell = n$ that the dibit
block end before the tribits begin. A circuit for which that condition fails has to forgo the
optimization for some of its digits, which can always be done by splitting some of the longer digits
into shorter ones. (This is always more efficient than increasing $n$.) A circuit's compiler can do
the splitting automatically, and warn that it has.

The tribits are at the padded end because that is where a witness grows. One that grows within the
same $n$ and $\ell$ gains positions in the tribit block, and tribits are the more useful of the two
wider digits in the circuits priced so far. A circuit with too few tribits for its block loses
nothing, since padding and bits cost the block's check nothing. One with slightly too many can take
the next smaller block and hold each excess tribit as a bit and a dibit.

**The check.** Because the alphabets are nested, a narrower digit passes a wider digit's check. So a
range sum-check of Akita's kind runs over a whole block, with no selector for the positions that
hold narrower digits. There are three claims. Write $[P]$ for 1 if $P$ holds and 0 otherwise.

1. For the tribit block, a range sum-check at basis 8. The verifier draws a point $\tau_8$, and the
   prover shows
   $$0 = \sum_{x \ge 2^n - 2^\ell} \operatorname{eq}(\tau_8, x)\; R_8\bigl(w'(x)\bigr),$$
   with $R_8$ in the form above. The table $a$ is virtual: it is not committed. The sum-check
   ends at a point $r_8$, with values $s_8$ and $t_8$ that the prover sends for $\widetilde a$ and
   $\widetilde{w'}$ there. A circuit with no tribits has no such claim.
2. For the dibit block, the same at basis 4, with a point $\tau_4$:
   $$0 = \sum_{x < 2^k} \operatorname{eq}(\tau_4, x)\; R_4\bigl(w'(x)\bigr),$$
   ending at a point $r_4$ with values $s_4$ and $t_4$. A circuit with no dibits has no such claim.
3. Two terms more in the constraint sum-check, for a fresh point $\tau'$ and batching scalars
   $\alpha$, $\alpha_4$, $\beta_8$, and $\beta_4$:
   $$\sum_{x < N} \Bigl(\alpha \operatorname{eq}(\tau', x)\,[\theta_1 \le x < \theta_2] + \operatorname{eq}(\bar r_8, x) + \alpha_4 \operatorname{eq}(\bar r_4, x)\Bigr)\; w'(x)\,\bigl(w'(x) - 1\bigr) = s_8 + \alpha_4\, s_4,$$
   $$\sum_{x < N} \Bigl(\beta_8 \operatorname{eq}(\bar r_8, x) + \beta_4 \operatorname{eq}(\bar r_4, x)\Bigr)\; w'(x) = \beta_8\, t_8 + \beta_4\, t_4.$$
   Here $\bar r_8$ is $r_8$ with its remaining high coordinates set to 1, and $\bar r_4$ is $r_4$
   with them set to 0, so that each equality weight is the block's own and zero outside the block.
   The first part of the first sum says that every bit has bit image zero, which is the Booleanity
   check. Its other two parts tie $s_8$ and $s_4$ to the committed witness. The second sum, which is
   linear in the witness and has no product, ties $t_8$ and $t_4$ to it.

The bits that share a block cost its sum-check nothing. Their bit image is zero, and it is a factor
of both wider polynomials, so to the block's check they are a run of zeros beside its own digits,
which the prover skips.

**Who checks it.** A step's proofs are verified by the merge of the next step. That merge takes
$\theta_1$ and $\theta_2$ as private inputs, bound to the circuit's description as the coefficient
matrices are. Only the Booleanity weight reads them. Its multilinear extension at the constraint
sum-check's final point $\rho$ is
$\sum_{\theta_1 \le x < \theta_2} \operatorname{eq}(\tau', x) \operatorname{eq}(\rho, x)$, which
takes a number of multiplications linear in $n$, since an interval is a union of at most $2n$ blocks
on each of which the sum is a product. Nothing that depends on the thresholds is folded.

**Its cost.** Every digit pays one product, for its bit image in the third claim. A dibit pays one
multiplication more at each point of the second claim's sum-check, and a tribit two more at each
point of the first's. The first's summand has degree 4 in the tables $a$ and $w'$ however it is
grouped, so its sum-check has the degree of Akita's at basis 8. The model charges a tribit the
equivalent of 2.25 products beyond its bit image. A product's rate is measured for a sum-check with
4 evaluation points a round and 2 multiplications at each; the tribit block's has 6 points and 3
multiplications, and 18 is 2.25 times 8. That is a count and not a measurement, and it is to be
refined against a measurement of the block's sum-check.

**Its soundness.** Each $R_b$ has $b$ distinct roots in $\mathbb{F}_q$ and no others, so no lift to
the integers is needed. The first two claims have the degrees of Akita's range sum-checks, and so
its error: at most $6\ell/\lvert E \rvert$ for the tribit block, $\ell$ for the random point and
five for each variable of the sum-check, and $4k/\lvert E \rvert$ for the dibit block. [Kishu's
Soundness Obligations](kishu-soundness.md) states the bits' part as its Theorem B. The statement for
dibits and tribits in a mixed witness is not yet written there.

## Digits and constraints

Kishu commits its digits over Akita's 64-bit modulus, plus [the range check](#the-range-check).
Every digit pays one product of it, in the constraint sum-check. For a bit that product is the
Booleanity check, at <!--fig:bool_projection_per_bit-->2.5<!--/fig-->
or <!--fig:bool_sumcheck_per_bit-->9.8<!--/fig--> word multiplications by the projection or the
sum-check form. A dibit pays one product more and a tribit the equivalent of 2.25 more, in the range
sum-check over its block. The model charges those at the rate of a constraint's product term, with
the application's constraints. A step commits its length in digits. Its constraints are charged as
well as its digits: the constraint PIOP, a sum-check over the committed table, costs
about <!--fig:constraint_term_mults-->9.8<!--/fig--> word multiplications per product term of a
constraint, the measured rate of the Booleanity sum-check. A nonzero coefficient of a linear
combination costs <!--fig:nonzero_small_mults-->2<!--/fig--> for a small constant
or <!--fig:nonzero_field_mults-->4<!--/fig--> for a field constant, the combinations being over word
entries. The term's rate is measured. The nonzero's is derived, as one multiplication of an element
of the extension by the constant, and has not been measured. That a word counts as one entry, and
not one for each of its bits, assumes that the witness is laid out with a word's bits in a row, so
that a linear form over words has a nonzero for each word. This is charged for the application's
constraints and the merge's alike, and the PIOP's transcript is absorbed and its verifier run in the
merge above.

Its claimed evaluations live in the 64-bit field itself, Akita's commitment modulus. A Pasta value
is held as digits like any other value, and its arithmetic is a relation over them ([Pasta
multiplication by two routes](kishu-circuits.md#pasta-multiplication-by-two-routes)). So Kishu does
not use the decoupled commitment, and its soundness rests on Akita's own at the 64-bit profile and
on the Booleanity check's: a sum-check's, or the draft's certificate where the projection is used.
Its opening proof and decider are priced on the plan and measurement of Akita's 64‑bit variant, the
same profile, at Kishu's digit count.

## The merge

Kishu's merge is Akita's, costed in digits. A committed bit is one digit, so a BLAKE3 compression of
the transcript is <!--fig:blake3_chained_bits-->11,216<!--/fig--> digits and the images' reductions
one per bit. [Hashes](kishu-circuits.md#hashes) gives a compression's accounting, by what its
output is used for.

BLAKE3 splits a message into chunks of <!--fig:blake3_chunk_bytes-->1,024<!--/fig--> bytes, each a
chain of compressions over its 64-byte blocks, and joins the chunks' outputs by a binary tree of
parent compressions, one fewer than the chunks. Over a whole transcript the parents would
be <!--fig:blake3_parent_overhead_pct-->6.25<!--/fig-->% more compressions, and that would compound,
since the merge absorbs each step circuit's evaluation claim and a dearer merge needs more circuits.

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
sum-check's arithmetic is <!--fig:sumcheck_gates-->400<!--/fig--> such products, each circuit's
evaluation claim <!--fig:claim_gates-->4<!--/fig--> and the Booleanity sum-check's verifier
about <!--fig:bool_sumcheck_merge_mults-->3,000<!--/fig-->; the projection verifier
scans <!--fig:bool_projection_scan-->3.1 million<!--/fig--> sampled coefficients, a digit each. The
transcript's elements and each circuit's claimed evaluation are elements of the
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
BLAKE3 compression is <!--fig:blake3_piop_terms-->11,120<!--/fig-->
with <!--fig:blake3_piop_nonzeros-->37,760<!--/fig--> of small ones, and these are charged at the
rates above. <!--guard:hash_blake3_dearer_by_under_half:00ba86-->Per 64 bytes absorbed, commitments
and constraints together, BLAKE3 costs <!--fig:blake3_64b_mults-->420,000<!--/fig--> word
multiplications and Poseidon <!--fig:poseidon_64b_mults-->310,000<!--/fig-->, so BLAKE3 is the
dearer by <!--fig:hash_64b_within_pct-->35<!--/fig-->%.<!--/guard--> The rates behind both figures
are rough, and that margin is within what they could move. So both hashes are kept as variants of
Kishu on the frontier page, each a family of its own in the list and the plot. The BLAKE3 rows
appear under either hash option and the Poseidon rows under the arithmetic-hash option, and the
frontier decides between them.

## A rough cost model

The unit costs above, gathered. A digit is one committed bit, dibit, or tribit. A term is one
product term of a constraint, or one product of the range check beyond the first. The word
multiplications are native 64-bit ones on the prover.

**A rule of thumb.** <!--guard:digit_cost_rule:777ffc-->Costs are counted in doodads, a unit of
about <!--fig:digit_rule_unit_mults-->10<!--/fig--> word multiplications. A digit costs one doodad
for each of its bits, plus one for the digit: 2 for a bit, 3 for a dibit, and 4 for a tribit. With
zero knowledge the digit's part is six in place of one: 7, 8, and 9. A product term of a constraint
costs 5/3 of a doodad, which covers its coefficients.<!--/guard--> The model's own costs, which the
rule approximates to within a twentieth, are in the table.

| What | Digits | Terms | Prover work |
|---|---|---|---|
| a committed digit | 1 | 0, 1, or 2.25 for a bit, a dibit, or a tribit | <!--fig:kishu_digit_mults-->11.0<!--/fig--> word multiplications to commit, <!--fig:kishu_digit_mults_masked-->14.0<!--/fig--> under zero knowledge |
| a constraint term | | 1 | <!--fig:constraint_term_mults-->9.8<!--/fig--> word multiplications; a nonzero <!--fig:nonzero_small_mults-->2<!--/fig--> or <!--fig:nonzero_field_mults-->4<!--/fig--> |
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
