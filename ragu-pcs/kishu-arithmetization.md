# Kishu's arithmetization

Kishu is a proof-carrying-data scheme in Ragu's shape. An application is a directed acyclic graph of
nodes. Each node is a circuit that takes the public headers of its input nodes, checks whatever the
application needs, and publishes a header of its own. The scheme attests that every node in the
graph was satisfied, so that a verifier checks one proof for the whole graph. What differs from Ragu
is what a node's circuit is written over. This page defines that arithmetization and relates it to
others, Ragu's among them. [What Kishu Is Made Of](kishu-made-of.md) describes the schemes Kishu is
built from, with the range check, the merge, and their costs. [Writing Kishu
Circuits](kishu-circuits.md) describes how a computation is expressed in the arithmetization, and
what hashes and arithmetic in a larger field cost.

## Kishu as a Proof-Carrying-Data scheme

A node's circuit has:

- a witness, the values its prover knows;
- a header, the values the node publishes, which the scheme carries to the node above; and
- the headers of its input nodes, which the scheme attests.

The circuit's writer states constraints over these three, and the scheme guarantees that a proof of
the node exists only if the constraints hold and the input nodes were proved. A transaction is
formed from a tree of nodes, as in Tachyon: a node for each spend and each output, nodes that
combine them, and a node that fixes the fee, with the root's proof the transaction's. (For
efficiency we distinguish nodes in the PCD graph from steps of the accumulation scheme, as described
in [Nodes, steps, and the fold](kishu-made-of.md#nodes-steps-and-the-fold): a step is what the
prover commits at once, and several nodes can share one.)

## The arithmetization

Let $q$ be a fixed prime; $q = 2^{64} - 59$ for the modelled parameters. Write
$\innerprod{\mathbf{x}}{\mathbf{y}} = \mathbf{x}^{\mathsf{T}} \mathbf{y}$ for the inner product of
two column vectors over the field $\mathbb{F}_q$. A matrix in $\Fqpow{r \times c}$ has $r$
rows and $c$ columns, so that premultiplying by it takes a column vector in $\Fqpow{c}$ to one
in $\Fqpow{r}$.

Consider a Kishu circuit over $\mathbb{F}_q$ with $m$ constraints. Its instance vector
$\mathbf{v} \in \Fqpow{m}$ is indexed from 0. The first entry is the constant one,
$\mathbf{v}_0 = 1$, and the public inputs follow, padded to length $m$ with zeros.

A witness is a vector of $N$ small integers, $\mathbf{w} \in \mathbb{Z}^N$, read as elements of
$\mathbb{F}_q$. For the user-facing arithmetization, we can consider each witness element
$\mathbf{w}_i$ to be an integer in the range $\{ 0\,..\,2^{k_i}-1 \}$. This range is called the
alphabet of an element. The $k_i$ are fixed by the circuit, such that for all $i$, $2^{k_i} < q$.

In practice we can compile this down to a lower-level, more restrictive model by splitting each
element into tribits in $\{0, \ldots, 7\}$, and bits in $\{0, 1\}$. Each element is split into
as many tribits as possible, with the remainder as bits. It turns out that this does not change
the expressiveness of the arithmetization: an element is a linear combination of its digits, and
the constraint system described below supports replacing any linear form with another over its
digits, without raising the degree.

Without loss of generality, assume this has been done, so that $\mathbf{w}$ now only contains
tribits and bits. Each of these entries is called a digit. More specifically, a circuit orders its
$N$ positions by width: tribits at positions $0 \leq i < \theta$, and bits at $\theta \leq i < N$.
The first digit must be a tribit with value 1, i.e. $\theta > 0$ and $\mathbf{w}_0 = 1$. The order
costs nothing, since digits can always be reordered.

The circuit is defined by the position $\theta$, and for each constraint index
$j \in \{0, \ldots, m - 1\}$,

- fixed (typically sparse) coefficient matrices
  $\mathbf{A}_j, \mathbf{B}_j \in \Fqpow{t_j \times N}$, where $t_j \geq 0$; and
- a fixed coefficient row vector $\mathbf{c}_j \in \Fqpow{1 \times N}$.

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
digit.

That every digit of $\mathbf{w}$ lies in its alphabet is enforced for the whole witness at once by
[the range check](kishu-made-of.md#the-range-check), not by a constraint per digit.

The circuit that is committed and proved is a **step circuit**: the nodes that a step holds are
compiled into it, together with the step's merge ([Nodes, steps, and the
fold](kishu-made-of.md#nodes-steps-and-the-fold)). The order by width and the threshold $\theta$
are the compiled step circuit's.

The wider digit is three bits because that is the cheapest width at which to hold a bit of a
value. A digit costs about the same to commit and to mask at any small width, which favours wide
digits, but the range check's cost for each digit grows quickly beyond eight values. [Why
tribits](kishu-made-of.md#why-tribits) has the measurements.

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

### Relation to Ragu's arithmetization

This subsection compares the two arithmetizations and nothing else. [Differences from
Ragu](kishu-made-of.md#differences-from-ragu) compares the rest of the two schemes: the commitment,
the proof of the constraints, the step, the merge, and zero knowledge.

Ragu's arithmetization is the constraint system of Bootle et al. [\[BCC+16\]](#ref-bcc16), over the
Pallas base field and with a fourth wire added to each gate. A circuit of $g$ gates has four wires a
gate, each gate enforcing $\mathbf{a}_i \mathbf{b}_i = \mathbf{c}_i$ and
$\mathbf{c}_i \mathbf{d}_i = 0$, and $4g$ linear constraints, each a fixed linear combination of all
the wires equal to an instance value ([Ragu's arithmetization
chapter](https://tachyon.z.cash/ragu/protocol/construction/arithmetization.html)).

In both Ragu and Kishu, the public inputs enter as instance values, after a first entry that is the
constant one. Ragu's `ONE` wire holds that constant for its later constraints, as a witness digit
constrained to equal it does in Kishu.

Kishu's wires are digits of one or three bits rather than field elements, so a boolean value needs
no gate. Constraints are over the 64-bit $\mathbb{F}_q$, not a Pallas-sized field. Its constraints
are not gates of a fixed shape with a fixed number of linear constraints, but quadratic constraints
with any number of products each, as above.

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
