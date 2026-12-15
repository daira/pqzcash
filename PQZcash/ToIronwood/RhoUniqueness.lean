/-
Copyright (c) 2026 Post-Quantum Zcash Contributors.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
Authors: Daira-Emma Hopwood
-/
module

public import PQZcash.ToIronwood.HashToTwist

/-!
# ρ-uniqueness across the statements

Faerie Gold needs two notes of the Ironwood pool with one ρ. An output's ρ comes from the
nullifier of an input of the same spend, in one of two ways. A spend in the Ironwood pool,
by an Action or the IronwoodJoinSplit, gives its output the input's nullifier itself, which
is `Extract_ℙ` of a point of Pallas. A spend by a ToIronwood statement gives the hash to the
twist of the old pool and the old nullifier. `RhoSource` records which.

Consensus keeps one nullifier set for each pool, so no two spends have the same `key`: the
nullifier for the Ironwood pool, or the old pool with its nullifier. This module shows that
two spends with different keys and one ρ compute a collision in the hash to the twist
(`collisionOfRhoEq`). There are three cases, as in the table of the book's page that
sketches the security argument:

* two spends in the Ironwood pool: their ρ values are their keys, so they differ;
* one of each kind: an `Extract_ℙ` value against a value of the hash to the twist, which
  differ by `extractP_ne_hashToTwistX`, with no assumption about the hash to the field;
* two ToIronwood spends: the collision.

`HashToTwistCollision.classify` then says what a collision is in terms of the hash to the
field: two messages with one hash, a message whose hash is `0`, or two field elements with
one image under `Pallas.mapToTwistX`. The first two are events about the hash to the field
alone. The third is a property of the map, which is few-to-one.

This follows the convention of the Ironwood formalization: a violation computes a break, as
data, and no probability or hardness assumption appears here.
-/

@[expose] public section

open CompElliptic.CurveForms.ShortWeierstrass CompElliptic.Fields.Pasta
open CompElliptic.Curves.Pasta

namespace PQZcash.ToIronwood

/-- Where an output note of the Ironwood pool takes its ρ from. -/
inductive RhoSource where
  /-- A spend in the Ironwood pool: ρ is the spent note's nullifier, `Extract_ℙ` of a point. -/
  | ironwood (P : SWPoint Pallas.curve)
  /-- A spend by a ToIronwood statement: ρ is the hash to the twist of the old pool and the
  spent note's nullifier there. -/
  | old (pool : OldPool) (nf : List UInt8)

/-- What consensus keeps unique for a spend: its nullifier, in its pool's nullifier set. Two
points with one `Extract_ℙ` are one nullifier, so the key of a spend in the Ironwood pool is
the extracted value and not the point. -/
def RhoSource.key : RhoSource → PallasBaseField ⊕ (OldPool × List UInt8)
  | .ironwood P => .inl (extractP P)
  | .old pool nf => .inr (pool, nf)

section

variable (hashToField : List UInt8 → PallasBaseField)

/-- The ρ of the output. -/
def RhoSource.rho : RhoSource → PallasBaseField
  | .ironwood P => extractP P
  | .old pool nf => hashToTwistX hashToField pool nf

/-- A collision in the hash to the twist, as data: two different inputs with one result. -/
structure HashToTwistCollision where
  pool₁ : OldPool
  nf₁ : List UInt8
  pool₂ : OldPool
  nf₂ : List UInt8
  ne : (pool₁, nf₁) ≠ (pool₂, nf₂)
  eq : hashToTwistX hashToField pool₁ nf₁ = hashToTwistX hashToField pool₂ nf₂

/-- Two messages with one hash to the field, as data. -/
structure FieldHashCollision where
  msg₁ : List UInt8
  msg₂ : List UInt8
  ne : msg₁ ≠ msg₂
  eq : hashToField msg₁ = hashToField msg₂

/-- A message that a spend hashes, whose hash to the field is `0`, as data. -/
structure ZeroPreimage where
  pool : OldPool
  nf : List UInt8
  eq : hashToField (pool.poolid ++ nf) = 0

/-- Two different field elements, neither `0`, with one image under the map to the twist,
as data. Each is the hash to the field of a message. -/
structure MapCollision where
  msg₁ : List UInt8
  msg₂ : List UInt8
  ne : hashToField msg₁ ≠ hashToField msg₂
  ne_zero₁ : hashToField msg₁ ≠ 0
  ne_zero₂ : hashToField msg₂ ≠ 0
  eq : Pallas.mapToTwistX (hashToField msg₁) = Pallas.mapToTwistX (hashToField msg₂)

variable {hashToField}

/-- **Two spends with different keys and one ρ compute a collision in the hash to the
twist.** Every pool's constant is assumed to be defined. -/
def collisionOfRhoEq (hconst : ∀ pool, ConstantDefined hashToField pool)
    {s₁ s₂ : RhoSource} (hne : s₁.key ≠ s₂.key)
    (heq : s₁.rho hashToField = s₂.rho hashToField) : HashToTwistCollision hashToField :=
  match s₁, s₂, hne, heq with
  | .ironwood _, .ironwood _, hne, heq => absurd (congrArg Sum.inl heq) hne
  | .ironwood P, .old pool nf, _, heq => absurd heq (extractP_ne_hashToTwistX (hconst pool) nf P)
  | .old pool nf, .ironwood P, _, heq =>
      absurd heq.symm (extractP_ne_hashToTwistX (hconst pool) nf P)
  | .old pool₁ nf₁, .old pool₂ nf₂, hne, heq =>
      ⟨pool₁, nf₁, pool₂, nf₂, fun h => hne (congrArg Sum.inr h), heq⟩

/-- **ρ-uniqueness.** If no collision in the hash to the twist exists, then spends with
pairwise different keys give outputs with pairwise different ρ. -/
theorem rho_nodup (hconst : ∀ pool, ConstantDefined hashToField pool)
    (hno : IsEmpty (HashToTwistCollision hashToField)) {spends : List RhoSource}
    (hkeys : (spends.map RhoSource.key).Nodup) :
    (spends.map (RhoSource.rho hashToField)).Nodup := by
  have hinj := List.inj_on_of_nodup_map hkeys
  refine List.Nodup.map_on (fun x hx y hy hxy => hinj hx hy ?_) (List.Nodup.of_map _ hkeys)
  by_contra hne
  exact hno.false (collisionOfRhoEq hconst hne hxy)

/-- The message that the hash to the field takes for a collision's first input. -/
def HashToTwistCollision.msg₁ (c : HashToTwistCollision hashToField) : List UInt8 :=
  c.pool₁.poolid ++ c.nf₁

/-- The message that the hash to the field takes for a collision's second input. -/
def HashToTwistCollision.msg₂ (c : HashToTwistCollision hashToField) : List UInt8 :=
  c.pool₂.poolid ++ c.nf₂

/-- **What a collision in the hash to the twist is.** One of its two messages hashes to
`0`, or the two messages have one hash to the field, or their hashes are two different
nonzero field elements with one image under the map to the twist. -/
def HashToTwistCollision.classify (c : HashToTwistCollision hashToField) :
    FieldHashCollision hashToField ⊕' (ZeroPreimage hashToField ⊕' MapCollision hashToField) :=
  if h₁ : hashToField c.msg₁ = 0 then .inr (.inl ⟨c.pool₁, c.nf₁, h₁⟩)
  else if h₂ : hashToField c.msg₂ = 0 then .inr (.inl ⟨c.pool₂, c.nf₂, h₂⟩)
  else if hu : hashToField c.msg₁ = hashToField c.msg₂ then
    .inl ⟨c.msg₁, c.msg₂,
      fun h => c.ne (by obtain ⟨hp, hn⟩ := message_injective h; rw [hp, hn]), hu⟩
  else
    .inr (.inr ⟨c.msg₁, c.msg₂, hu, h₁, h₂, by
      have h := c.eq
      simp only [msg₁, msg₂] at h₁ h₂
      simpa [hashToTwistX, msg₁, msg₂, h₁, h₂] using h⟩)

end

end PQZcash.ToIronwood
