# Kishu's arithmetization

Kishu is a proof-carrying-data scheme in Ragu's shape. An application is a tree of nodes. Each node
is a circuit that takes the public headers of its input nodes, checks whatever the application
needs, and publishes a header of its own. The scheme attests that every node in the tree was
satisfied, so that a verifier checks one proof for the whole tree. What differs from Ragu is what a
node's circuit is written over. This page defines that arithmetization, then gives the pieces Kishu
is built from, the costs of its units and of the merge, by which the
[frontier page](pareto-template.html#kishu) prices it, and the differences from Ragu's
arithmetization. [Writing Kishu Circuits](kishu-circuits.md) describes how a computation is
expressed in it, and what hashes and arithmetic in a larger field cost. Every figure is the model's
([Regenerating the Study's Numbers](REGENERATING.md)).

## Kishu as a Proof-Carrying-Data scheme

A node's circuit has:

- a witness, the values its prover knows;
- a header, the values the node publishes, which the scheme carries to the node above; and
- the headers of its input nodes, which the scheme attests.

The circuit's writer states constraints over these three, and the scheme guarantees that a proof of
the node exists only if the constraints hold and the input nodes were proved. A transaction is
formed from a tree of nodes, as in Tachyon: a node for each spend and each output, nodes that
combine them, and a node that fixes the fee, with the root's proof the transaction's. (For
efficiency we distinguish nodes in the PCD graph from steps of the accumulation scheme, discussed
below: a step is what the prover commits at once, and several nodes can share one.)

## The arithmetization

Let $q$ be a fixed prime; $q = 2^{64} - 59$ for the modelled parameters. Write
$\innerprod{\mathbf{x}}{\mathbf{y}} = \mathbf{x}^{\mathsf{T}} \mathbf{y}$ for the inner product of
two column vectors over the field $\mathbb{F}_q$. A matrix in $\mathbb{F}_q^{r \times c}$ has $r$
rows and $c$ columns, so that premultiplying by it takes a column vector in $\mathbb{F}_q^c$ to one
in $\mathbb{F}_q^r$.

Consider a Kishu circuit over $\mathbb{F}_q$ with $m$ constraints. Its instance vector
$\mathbf{v} \in \mathbb{F}_q^m$ is indexed from 0. The first entry is the constant one,
$\mathbf{v}_0 = 1$, and the public inputs follow, padded to length $m$ with zeros.

A witness is a vector of $N$ small integers, $\mathbf{w} \in \mathbb{Z}^N$, read as elements of
$\mathbb{F}_q$. The circuit fixes each position's alphabet: a bit, in $\{0, 1\}$; a dibit, in
$\{0, \ldots, 3\}$; or a tribit, in $\{0, \ldots, 7\}$. The entries are called digits. More
specifically, a circuit orders its $N = 2^n$ positions by width: tribits at $[0, \theta_1)$, bits at
$[\theta_1, \theta_2)$, and dibits at $[\theta_2, N)$. The first position must be a tribit with
value 1, i.e. $\theta_1 > 0$ and $\mathbf{w}_0 = 1$. The order costs nothing, since digits can
always be reordered.

The circuit is defined by the positions $\theta_1$ and $\theta_2$, and for each constraint index
$j \in \{0, \ldots, m - 1\}$,

- fixed (typically sparse) coefficient matrices
  $\mathbf{A}_j, \mathbf{B}_j \in \mathbb{F}_q^{t_j \times N}$, where $t_j \geq 0$; and
- a fixed coefficient row vector $\mathbf{c}_j \in \mathbb{F}_q^{1 \times N}$.

The constraint at index $j$ requires this equality in $\mathbb{F}_q$:

$$\innerprod{\mathbf{A}_j \mathbf{w}}{\mathbf{B}_j \mathbf{w}} + \mathbf{c}_j \mathbf{w} = \mathbf{v}_j.$$

In words: each row of $\mathbf{A}_j$ and the matching row of $\mathbf{B}_j$ give two linear
combinations of the digits in $\mathbb{F}_q$, which are multiplied. These products are added up over
the $t_j$ rows, together with one more linear combination of the digits given by $\mathbf{c}_j$. The
total must equal the constraint's entry of $\mathbf{v}$. So a constraint is a polynomial of degree
at most two in the digits, with no constant term, set equal to its entry of the instance: the
constant one at index 0, then a public input, or zero. Leaving out the constant term loses no
generality. The constraint at index 0 is $\mathbf{w}_0 = \mathbf{v}_0$, which fixes the first digit
to one, and a constant term in any other constraint is then a multiple of that digit, the constant
digit. That the first position is a tribit, and not a bit, matters where the witness is committed,
as [the next subsection](#committing-the-witness-using-akita) explains.

That every entry of $\mathbf{w}$ lies in its alphabet is enforced for the whole witness at once by
[the range check](#the-range-check), not by a constraint per digit.

### Committing the witness using Akita

In order to avoid complicating the description of Kishu's arithmetization, alphabets start at zero
for all digit widths, whatever the commitment scheme does. A scheme may hold a digit in another
alphabet of the same size. Akita holds its digits balanced, and Kishu commits every digit that way:
a digit with an alphabet of $b$ values is held as $w' \in \{-b/2, \ldots, b/2 - 1\}$. That is a
fixed shift of each digit, $\mathbf{w} = \mathbf{w}' + \mathbf{o}$, where a digit's offset in
$\mathbf{o}$ is $b/2$: 1 for a bit, 2 for a dibit, and 4 for a tribit.

Substituting the shift leaves a constraint of the same form in the committed digits $\mathbf{w}'$,
with the same $\mathbf{A}_j$ and $\mathbf{B}_j$:

$$\innerprod{\mathbf{A}_j \mathbf{w}'}{\mathbf{B}_j \mathbf{w}'} + \mathbf{c}'_j \mathbf{w}' + k_j = \mathbf{v}_j,$$

where
$\mathbf{c}'_j = \mathbf{c}_j + (\mathbf{A}_j \mathbf{o})^{\mathsf{T}} \mathbf{B}_j + (\mathbf{B}_j \mathbf{o})^{\mathsf{T}} \mathbf{A}_j$
and $k_j = \innerprod{\mathbf{A}_j \mathbf{o}}{\mathbf{B}_j \mathbf{o}} + \mathbf{c}_j \mathbf{o}$.
The products' offset terms are linear in $\mathbf{w}'$, so they are absorbed into the coefficient
row.

The constant $k_j$ is absorbed through the constant digit $\mathbf{w}_0 = 1$. That digit is a
tribit, with offset 4, so its committed value is $\mathbf{w}'_0 = -3$. Subtracting $k_j / 3$ from
the first entry of $\mathbf{c}'_j$ therefore removes the constant. A bit would not serve as the
constant digit: its offset is 1, so its committed value would be zero, and in general no multiple of
zero is $k_j$.

So the offsets are a detail of the implementation, cancelled in the coefficients when the circuit is
compiled. The one trace that the commitment scheme's alphabets leave in the arithmetization is that
the constant digit is not a bit.

### The range check

The range check is Akita's, extended to digits of several widths in one witness. Akita checks one
alphabet for a whole table, and its smallest alphabet has four values. Kishu's bits follow the same
pattern at two values.

**The range image.** Every digit is committed balanced, as described above in [Committing the
witness using Akita](#committing-the-witness-using-akita). The balanced values $k$ and $-1-k$ give
the same product $w'(w'+1) = k(k+1)$. Define the range image of position $x$ as
$S(x) = w'(x)\,(w'(x)+1)$. Then $w'(x)$ is in the alphabet of $b$ values exactly when
$R_b(S(x)) = 0$, where

$$R_b(T) = \prod_{k=0}^{b/2-1} \bigl(T - k(k+1)\bigr).$$

So $R_2(T) = T$, $R_4(T) = T(T-2)$, and $R_8(T) = T(T-2)(T-6)(T-12)$. The balanced alphabets are
nested, which is why the range image is the same formula at every position. Only the polynomial
applied to it depends on the position's width.

**The layout.** The positions are ordered by width, as the circuit's definition has them: tribits at
$[0, \theta_1)$, bits at $[\theta_1, \theta_2)$, and dibits at $[\theta_2, N)$. The first tribit is
the constant digit.

Two blocks of positions follow from the thresholds. The tribit block is the first $2^j$ positions,
with $j$ least such that $2^j \ge \theta_1$: the positions whose top $n - j$ index bits are 0. The
dibit block is the last $2^k$ positions, with $k$ least such that $N - 2^k \le \theta_2$: the
positions whose top $n - k$ index bits are 1. A block may hold bits besides its own digits.

The two blocks differ in their top index bit, and so are disjoint, unless $j = n$ or $k = n$. Where
they overlap, a position in both is checked as a dibit, so it has to hold a dibit or a bit. So the
tribits have to lie outside the dibit block: $\theta_1 \le N - 2^k$. That always holds when $j < n$
and $k < n$. With $j = n$ it asks that the dibit block fit after the tribits, and with $k = n$ that
there be no tribits. A circuit for which that condition fails has to forgo the optimization for some
of its digits, which can always be done by splitting some of the longer digits into shorter ones.
(This is always more efficient than increasing $n$.)

**The check.** Because the alphabets are nested, a narrower digit passes a wider digit's check: a
bit or a dibit has range image 0 or 2, and those are roots of $R_8$. So each of Akita's range
sum-checks runs over a whole block, unchanged, with no selector for the positions that hold
narrower digits. There are three claims. Write $[P]$ for 1 if $P$ holds and 0 otherwise.

1. For the tribit block, Akita's range sum-check at basis 8. The verifier draws a point $\tau_8$,
   and the prover shows
   $$0 = \sum_{x < 2^j} \operatorname{eq}(\tau_8, x)\; R_8\bigl(S(x)\bigr).$$
   The table $S$ is virtual: it is not committed. The sum-check ends at a point $r_8$, with a value
   $s_8$ that the prover sends for $\widetilde S$ there. A circuit whose only tribit is the constant
   digit has no such claim: the constraint at index 0 fixes that digit's value, which certifies it.
2. For the dibit block, the same at basis 4, with a point $\tau_4$:
   $$0 = \sum_{x \ge N - 2^k} \operatorname{eq}(\tau_4, x)\; R_4\bigl(S(x)\bigr),$$
   ending at a point $r_4$ with a value $s_4$. A circuit with no dibits has no such claim.
3. One term more in the constraint sum-check, for a fresh point $\tau'$ and batching scalars
   $\alpha$ and $\alpha_4$:
   $$\sum_{x < N} \Bigl(\alpha \operatorname{eq}(\tau', x)\,[\theta_1 \le x < \theta_2] + \operatorname{eq}(\bar r_8, x) + \alpha_4 \operatorname{eq}(\bar r_4, x)\Bigr)\; w'(x)\,\bigl(w'(x) + 1\bigr) = s_8 + \alpha_4\, s_4.$$
   Here $\bar r_8$ is $r_8$ with its remaining high coordinates set to 0, and $\bar r_4$ is $r_4$
   with them set to 1, so that each equality weight is the block's own and zero outside the block.
   The first part of the sum says that every bit has range image zero, which is the Booleanity
   check. The other two parts tie $s_8$ and $s_4$ to the committed witness.

The bits that share a block cost its sum-check nothing. Their range image is zero, so to the
block's check they are a run of zeros beside its own digits, which the prover skips.

**Who checks it.** A step's proofs are verified by the merge of the next step. That merge takes
$\theta_1$ and $\theta_2$ as private inputs, bound to the circuit's description as the coefficient
matrices are. Only the Booleanity weight reads them. Its multilinear extension at the constraint
sum-check's final point $\rho$ is
$\sum_{\theta_1 \le x < \theta_2} \operatorname{eq}(\tau', x) \operatorname{eq}(\rho, x)$, which
takes a number of multiplications linear in $n$, since an interval is a union of at most $2n$
blocks on each of which the sum is a product. Nothing that depends on the thresholds is folded.

**Its cost.** Every digit pays one product, in the third claim. A dibit pays one more, in the
second, and a tribit three more, in the first.

**Its soundness.** In $\mathbb{F}_q$, $w'(w'+1) = k(k+1)$ forces $w' = k$ or $w' = -1-k$, so no
lift to the integers is needed. The first two claims are Akita's, with its error: at most
$6j/\lvert E \rvert$ for the tribit block, $j$ for the random point and five for each variable of
the sum-check, and $4k/\lvert E \rvert$ for the dibit block. [Kishu's Soundness
Obligations](kishu-soundness.md) states the bits' part as its Theorem B. The statement for dibits
and tribits in a mixed witness is not yet written there.

### Relation to R1CS

This is a generalization of R1CS over $\mathbb{F}_q$ with several products allowed in one
constraint. The digits' range constraints are implicit.

### Relation to CCS

CCS [\[STW23\]](#ref-stw23) writes a whole constraint system as one vector equation over
$\mathbf{z} = (\mathbf{w}, 1, \mathbf{x})$, the witness, the constant 1, and the public inputs:

$$\sum_i c_i \cdot \bigcirc_{j \in S_i} \mathbf{M}_j \mathbf{z} = \mathbf{0}.$$

The $\mathbf{M}_j$ are fixed matrices, each $S_i$ is a multiset of their indices of size at most the
degree $d$, $\bigcirc$ is the Hadamard (entrywise) product between vectors, and the $c_i$ are
constants.

Read row by row at degree two, that is the form above. Each $S_i$ then names one or two matrices.
For a pair, their rows at a constraint, the first scaled by $c_i$, are a row of $\mathbf{A}_j$ and
the matching row of $\mathbf{B}_j$. The single matrices, scaled, sum to $\mathbf{c}_j$. A $t_j$ that
varies with $j$ is the same as padding $\mathbf{A}_j$ and $\mathbf{B}_j$ with zero rows up to a
fixed number.

CCS puts the constant 1 and the public inputs inside $\mathbf{z}$, where they can enter the
products. Here the witness is small digits, and the constant 1 and the public inputs stand on the
right-hand side. A constant or an input that a product needs is first copied into witness digits by
a linear constraint. CCS allows degrees above two; here the degree is two.

### Relation to Universal Constraint Systems

Universal Constraint Systems [\[AGK+26\]](#ref-agk26) are the constraint systems of Zinc+, over
polynomial rings in general. Over the integers they are the constraint systems of Zinc
[\[GWHD25\]](#ref-gwhd25): CCS on a witness of bounded integers, with lifted moduli. The relations
are proved by projecting them to a random prime field for the PIOP, so that one constraint system
serves any moduli. That is what makes them universal. BitZ [\[BGK+26\]](#ref-bgk26) proves integer
polynomial constraints the same way.

Kishu keeps the shape of the constraints and the small integers as witness, but evaluates the
constraints in $\mathbb{F}_q$ itself. Its fingerprint route is Zinc's method, the relations checked
in instances over random primes; its limb route is not, holding the relations over the integers by
keeping the left-hand side of each constraint within a range no larger than $q$.

### Relation to Ragu

Ragu's arithmetization is the constraint system of Bootle et al. [\[BCC+16\]](#ref-bcc16), over the
Pallas base field and with a fourth wire added to each gate. A circuit of $n$ gates has four wires a
gate, each gate enforcing $\mathbf{a}_i \mathbf{b}_i = \mathbf{c}_i$ and
$\mathbf{c}_i \mathbf{d}_i = 0$, and $4n$ linear constraints, each a fixed linear combination of all
the wires equal to an instance value ([Ragu's arithmetization
chapter](https://tachyon.z.cash/ragu/protocol/construction/arithmetization.html)).

Kishu's wires are digits of one to three bits rather than field elements, so a boolean value needs
no gate. Constraints are over the 64-bit $\mathbb{F}_q$, not a Pallas-sized field. Its constraints
are not gates of a fixed shape with a fixed number of linear constraints, but quadratic constraints
with any number of products each, as above. In both Ragu and Kishu, the public inputs enter as
instance values, after a first entry that is the constant one. Ragu's `ONE` wire holds that constant
for its later constraints, as a witness digit constrained to equal it does in Kishu.

## What Kishu is made of

Kishu is an arithmetization in [BitZ](pareto-template.html#bitz)'s style over
[Akita](pareto-template.html#akita)'s commitment scheme.

Akita is a lattice-based polynomial commitment scheme, secure under the Module-SIS assumption: it
commits to a vector of small integers, its digits, by an Ajtai hash over a ring with a 64-bit
modulus (its own digits are balanced base-8 digits, a few bits each), and it accumulates many such
commitments into one by folding, so that a proof-carrying-data scheme can defer the expensive
opening to the end.

BitZ is a hash-based commitment scheme whose witnesses are bit-decomposed: it commits the bits and
proves an evaluation claim over any ring by lifting it to the integers.

Kishu takes BitZ's view of the witness as small integers and the constraint style of Zinc+'s
universal constraint systems. It commits the witness with Akita: bits where the circuit needs bits
as factors, and Akita's own base-8 digits for integer words. So the committed vector is the witness
itself, each digit shifted into Akita's alphabet by a fixed offset; the range check certifies it,
and Akita's accumulation replaces BitZ's hashing-heavy proofs. A digit is therefore the unit in
which this study counts a circuit's size. The two arithmetizations are not the same. BitZ states
integer relations and proves them by projecting to random prime fields. Kishu evaluates its
constraints in $\mathbb{F}_q$, Akita's commitment modulus. It reaches the integers either by keeping
each constraint's sides within a range no larger than $q$, the limb route, or by random-prime
instances as BitZ does, the fingerprint route.

The piece that such a combination needs is a range check over the lattice's own prime field, to
certify that every digit lies in its alphabet. For the wider digits that is Akita's own range
sum-check, and for the bits it is a Booleanity check, combined as [the range
check](#the-range-check) above describes. For the Booleanity check, an internal research draft of
September 2026, provisional and unreviewed, supplies one. The committed table's bits are certified
by one unweighted quadratic identity plus an integer norm bound, which a structured random
projection supplies by revealing 160 coordinates. So BitZ's exponent-lift
GKR, <!--fig:bitz_gkr_share_pct-->80<!--/fig-->% of its prover, is not needed. The draft measures
the reduction alone, single-threaded at $2^{27}$ bits over $2^{64} - 59$. The projection prover
takes <!--fig:bool_projection_prover_ms-->113<!--/fig--> ms
against <!--fig:bool_sumcheck_prover_ms-->438<!--/fig--> ms for the optimized conventional
Booleanity sum-check, with verifiers of <!--fig:bool_projection_verify_ms-->0.85<!--/fig-->
and <!--fig:bool_sumcheck_verify_ms-->0.023<!--/fig--> ms and payloads
of <!--fig:bool_projection_kb-->2.6 kbytes<!--/fig-->
and <!--fig:bool_sumcheck_kb-->1.7 kbytes<!--/fig-->. Neither includes the commitment opening or
hiding. The projection form reveals coordinates of the committed table, so the rows that use it have
no zero knowledge; the zero-knowledge rows use the sum-check form. The draft's certificates are
conditional and not yet formalized; [Kishu's Soundness Obligations](kishu-soundness.md) states what
has to be proved.

Beneath the step interface, Kishu accumulates as Ragu does: each step's proof is folded into an
accumulator rather than verified, and a step's circuit is accompanied by a circuit that verifies the
fold of its input proofs' accumulators, the merge, written in the same arithmetization. The sections
below price the arithmetization's units and the merge. [Writing Kishu Circuits](kishu-circuits.md)
prices hashes, arithmetic in a larger field, and an application.

## Digits and constraints

Kishu commits its digits over Akita's 64-bit modulus, plus [the range check](#the-range-check).
Every digit pays one product of it, in the constraint sum-check. For a bit that product is the
Booleanity check, at <!--fig:bool_projection_per_bit-->2.5<!--/fig-->
or <!--fig:bool_sumcheck_per_bit-->9.8<!--/fig--> word multiplications by the projection or the
sum-check form. A dibit or a tribit pays one or three products more, in Akita's range sum-check over
its block. The model charges those at the rate of a constraint's product term, with the
application's constraints. A step commits its length in digits. Its constraints are charged as well
as its digits: the constraint PIOP, a sum-check over the committed table, costs
about <!--fig:constraint_term_mults-->9.8<!--/fig--> word multiplications per product term of a
constraint, the measured rate of the Booleanity sum-check. A nonzero coefficient of a linear
combination costs <!--fig:nonzero_small_mults-->2<!--/fig--> for a small constant
or <!--fig:nonzero_field_mults-->4<!--/fig--> for a field constant, the combinations being over word
entries. This is charged for the application's constraints and the merge's alike, and the PIOP's
transcript is absorbed and its verifier run in the merge above.

Its claimed evaluations live in the 64-bit field itself, Akita's commitment modulus. A Pasta value
is held as digits like any other value, and its arithmetic is a relation over them ([Pasta
multiplication by two routes](kishu-circuits.md#pasta-multiplication-by-two-routes)). So Kishu does
not use the decoupled commitment, and its soundness rests on Akita's own at the 64-bit profile and
on the draft's Booleanity certificate. Its opening proof and decider are priced on the plan and
measurement of Akita's 64‑bit variant, the same profile, at Kishu's digit count.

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
each output but the last is consumed as one, and the last is data.

Under BLAKE3 every transcript
element the prover supplies is first checked to be below the modulus, since a 64-bit decomposition
is canonical only there, about <!--fig:range_check_digits-->22<!--/fig--> digits a word.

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
rates above. <!--guard:hash_within_quarter:de8249-->Per 64 bytes absorbed, commitments and
constraints together, BLAKE3 costs <!--fig:blake3_64b_mults-->430,000<!--/fig--> word
multiplications and Poseidon <!--fig:poseidon_64b_mults-->350,000<!--/fig-->,
within <!--fig:hash_64b_within_pct-->21<!--/fig-->% of each other, which many modelling choices
could sway either way.<!--/guard--> So both hashes are kept as variants of Kishu on the frontier
page, each a family of its own in the list and the plot. The BLAKE3 rows appear under either hash
option and the Poseidon rows under the arithmetic-hash option, and the frontier decides between
them.

## A rough cost model

The unit costs above, gathered. A digit is one committed bit, dibit, or tribit. A term is one
product term of a constraint, or one product of the range check beyond the first. The word
multiplications are native 64-bit ones on the prover.

| What | Digits | Terms | Prover work |
|---|---|---|---|
| a committed digit | 1 | 0, 1, or 3 for a bit, a dibit, or a tribit | <!--fig:kishu_digit_mults-->11.0<!--/fig--> word multiplications to commit, <!--fig:kishu_digit_mults_masked-->14.0<!--/fig--> under zero knowledge |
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

## Differences from Ragu

[Relation to Ragu](#relation-to-ragu) above gives the differences in the arithmetization itself.
Beyond it, Ragu commits a step's trace as one structured polynomial of degree below $4n$, by
Pedersen, and checks the gates and constraints together by one revdot identity at random points,
sound by Schwartz–Zippel in the field. A step of step rank $r$ commits $2^r$ coefficients, so
$2^{r-2}$ gates: at step rank 13, Ragu's production step rank, 2,048 gates, which every one of
Tachyon's circuits fits. Kishu differs in these ways:

- **A value's digits cost less than a coefficient.** Ragu's gate costs about one Pallas
  multiplication of Pedersen work per wire, about <!--fig:pedersen_per_coeff_13-->5,600<!--/fig-->
  word multiplications a coefficient at step rank 13. Kishu's digit
  costs <!--fig:kishu_digit_mults-->11.0<!--/fig--> to commit, so a Pasta
  value's <!--fig:value_digits-->85<!--/fig--> tribits
  cost <!--fig:kishu_value_commit_mults-->935<!--/fig-->, well under one coefficient.
- **Constraints are a sum-check, not a gate identity.** Ragu's constraints are the fixed gate shape
  and linear combinations, checked by one polynomial identity over the field. Kishu's are a
  sum-check PIOP over the committed table, as in BitZ and Zinc+'s universal constraint systems, with
  integer relations projected to the 64-bit field or to random primes. A constraint is charged by
  its product terms and nonzeros rather than by gates.
- **Hashes are cheap and Pasta arithmetic is dear.** In Ragu a Poseidon permutation over Pallas is
  about 192 gates and a Pasta multiplication one gate, while a bit-oriented hash would cost a gate
  per bit operation. In Kishu a BLAKE3 compression
  is <!--fig:blake3_bits-->11,344<!--/fig--> digits, one per bit, and a Pasta
  multiplication <!--fig:mult_fingerprint_digits-->170<!--/fig-->
  or <!--fig:mult_limbs_digits-->374<!--/fig--> digits by relation, since the field is not Pasta's.
  That is why the recovery circuit
  is <!--fig:app_recovery_kishu_fingerprint-->2.9 million<!--/fig--> digits
  against <!--fig:app_recovery_pasta_poseidon-->560,000<!--/fig--> Pasta gates, and why Zoodles,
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
  Poseidon transcripts over Pallas ([the frontier page's circuit
  budget](pareto-template.html#circuit-budget)); Kishu's verify Akita's fold, its sum-checks and
  images, with a BLAKE3 or Poseidon transcript in digits, as above.
- **Zero knowledge by masking.** Ragu rerandomizes its proofs in two steps of their own; Kishu's
  accumulation is made zero-knowledge by a masking fold with rejection sampling, paid once per
  transaction, as the [zero-knowledge note](zk-fiat-shamir-with-aborts.md) describes.

## References

- <a id="ref-agk26"></a>[AGK+26] Alexander Abdugafarov, Albert Garreta, Amit Kumar, Michał Osadnik,
  Psi Vesely, Ilia Vlasov, Kai Zhe Zheng. Zinc+: SNARKs for polynomial rings.
  2026. <https://eprint.iacr.org/2026/855>
- <a id="ref-bcc16"></a>[BCC+16] Jonathan Bootle, Andrea Cerulli, Pyrros Chaidos, Jens Groth,
  Christophe Petit. Efficient Zero-Knowledge Arguments for Arithmetic Circuits in the Discrete Log
  Setting. EUROCRYPT 2016. <https://eprint.iacr.org/2016/263>
- <a id="ref-bgk26"></a>[BGK+26] Remco Bloemen, Albert Garreta, Marcin Kostrzewa, Shreyas Londhe,
  Lev Soukhanov, John Wu. BitZ: proofs and commitments in arbitrary rings through binary fields.
  2026. <https://eprint.iacr.org/2026/2141>
- <a id="ref-gwhd25"></a>[GWHD25] Albert Garreta, Hendrik Waldner, Katerina Hristova, Luca Dall'Ava.
  Zinc: Succinct Arguments with Small Arithmetization Overheads from IOPs of Proximity to the
  Integers. 2025. <https://eprint.iacr.org/2025/316>
- <a id="ref-stw23"></a>[STW23] Srinath Setty, Justin Thaler, Riad Wahby. Customizable Constraint
  Systems for Succinct Arguments. 2023. <https://eprint.iacr.org/2023/552>
