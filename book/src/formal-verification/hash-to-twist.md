# The Hash to the Twist

The ToIronwood statements take an output's $\text{ρ}$ from the nullifier of the note that is spent,
by a hash to the x-coordinates of Pallas's quadratic twist. The page
[ρ for the ToIronwood Statements' Outputs](../interim-pq-protocol/shielded/output-rho.md) defines
it and says what it gives. This chapter is about the first of those claims.

## The property

$\text{ρ}$ is not a nullifier of the Ironwood pool. A nullifier of that pool is
$\mathsf{Extract}_{\mathbb{P}}$ of a point of Pallas: the point's x-coordinate, or $0$ for the
identity. So the claim has two parts: $\text{ρ}$ is not the x-coordinate of any Pallas point, and
$\text{ρ}$ is not $0$.

In Lean it is the theorem `extractP_ne_hashToTwistX`, in
[`PQZcash/ToIronwood/HashToTwist.lean`](https://github.com/zcash/pqzcash/blob/main/PQZcash/ToIronwood/HashToTwist.lean):
for a pool whose constant is defined, every nullifier, and every element $P$ of Pallas's group,
$\mathsf{Extract}_{\mathbb{P}}(P)$ is not $\mathsf{HashToTwist}_x$ of the pool and the nullifier.

The same module proves that the hashed message determines the pool and the nullifier
(`message_injective`), since every pool's identifier is 8 bytes.

## What it rests on

**No assumption about the hash to the field.** The hash is a parameter of the definition, and
the theorem holds for every function in its place. The claim is a fact about the map on field
elements that follows the hash.

**One hypothesis, about each pool's constant.** The definition substitutes a constant when the
hash to the field gives $0$, and the constant is the map's value at the hash of the pool's
identifier alone. The theorem assumes that this hash is not $0$ (`ConstantDefined`). It can be
checked only when the ZIP's number fixes the hash's domain separator.

**CompElliptic, for the map.** Steps 2 to 4 of the definition are `Pallas.mapToTwistX` in
[CompElliptic](https://github.com/daira/CompElliptic), at the revision that this repository's
`lakefile.toml` pins. It proves there that for every $u \neq 0$ the map's value is not the
x-coordinate of any element of Pallas's group, and is not $0$. That includes the two facts about
Pallas's constants that the definition's page lists: no $u$ gives the x-coordinate of the isogeny's
kernel, and the cubic in the isogeny's x-coordinate has no root.

**One compiled check.** The theorem rests on Lean's three standard axioms and on one fact that is
checked by compiled code and not by the kernel. The fact is the order of the root of unity that
square roots in Pallas's base field use. It enters through the definition of the simplified SWU
map's parameters, and no proof step here uses it.
[`PQZcash/TrustBoundary.lean`](https://github.com/zcash/pqzcash/blob/main/PQZcash/TrustBoundary.lean)
states this for each declaration, and the build fails if a declaration comes to rest on more.

## What it covers

The definition as the page gives it, with the pools' identifiers as written there, and Pallas, its
isogenous curve, and the isogeny with the constants of § 5.4.9.8 of the protocol specification, as
CompElliptic has them.

## What it does not cover

- That the hash to the field is the one that the page names. It is a parameter here.
- The page's second claim, that two outputs of these statements with one $\text{ρ}$ give a
  collision in the hash. `message_injective` is one step of it.
- The proportions of the twist that the map reaches, which are heuristic.
- A circuit that computes the map.
