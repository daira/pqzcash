/-
Copyright (c) 2026 Post-Quantum Zcash Contributors.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
Authors: Daira-Emma Hopwood
-/
module

public import CompElliptic.Hashing.PastaSSWU

/-!
# The hash to the twist: ρ for an output of a ToIronwood statement

The SproutToIronwood, SaplingToIronwood, and OrchardToIronwood statements take an output's ρ
from the nullifier of the note that is spent, by
`ρ = HashToTwist_x(pool^old, nf^old)`. The book's page "ρ for the ToIronwood statements'
outputs" defines it in five steps. This module has the definition and its first claim: ρ is
not a nullifier of the Ironwood pool.

A nullifier of the Ironwood pool is `Extract_ℙ` of a point of Pallas: the point's
x-coordinate, or `0` for the identity. So the claim is that ρ is not the x-coordinate of
any Pallas point, and is not `0` (`extractP_ne_hashToTwistX`). It needs no assumption about the hash
to the field, which is a parameter here, beyond one condition on each pool's constant.

## What is taken from CompElliptic

Steps 2 to 4 are a map on field elements with nothing of this protocol in it:
`Pallas.mapToTwistX`, the x-coordinate of the simplified SWU candidate that the group hash
does not take, carried across the isogeny from iso-Pallas. CompElliptic proves that for
every `u ≠ 0` its value is not the x-coordinate of any element of Pallas's group, and is
not `0` (`Pallas.x_ne_mapToTwistX`).

## What is a parameter or a hypothesis

* The hash to the field of step 1, `hashToField`. The page takes it to be the
  specification's `hash_to_field_XMD:BLAKE2b`, first element, with the domain separator
  `“z.cash:ZIP-XXXX-rho”`. Nothing here depends on which function it is.
* That the hash to the field of a pool's identifier alone is not `0`
  (`ConstantDefined`). The page requires this of each of the three constants. It can be
  checked only when the ZIP's number fixes the domain separator.
-/

@[expose] public section

open CompElliptic.CurveForms.ShortWeierstrass CompElliptic.Fields.Pasta
open CompElliptic.Curves.Pasta

namespace PQZcash.ToIronwood

/-- A pool whose notes a ToIronwood statement spends. -/
inductive OldPool where
  | sprout
  | sapling
  | orchard
deriving DecidableEq, Repr

/-- A pool's identifier: its name in US-ASCII, padded to 8 bytes with zero bytes. The
bytes are written out, so that the kernel can compute with them. -/
def OldPool.poolid : OldPool → List UInt8
  -- "Sprout"
  | .sprout => [0x53, 0x70, 0x72, 0x6f, 0x75, 0x74, 0, 0]
  -- "Sapling"
  | .sapling => [0x53, 0x61, 0x70, 0x6c, 0x69, 0x6e, 0x67, 0]
  -- "Orchard"
  | .orchard => [0x4f, 0x72, 0x63, 0x68, 0x61, 0x72, 0x64, 0]

/-- Every pool's identifier is 8 bytes. -/
theorem OldPool.poolid_length (pool : OldPool) : pool.poolid.length = 8 := by
  cases pool <;> rfl

/-- The bytes of a list of US-ASCII characters. -/
private def ascii (cs : List Char) : List UInt8 := cs.map (fun c => c.toNat.toUInt8)

/-- The identifiers are the pools' names, padded. -/
example : OldPool.sprout.poolid = ascii ['S', 'p', 'r', 'o', 'u', 't'] ++ [0, 0] := by decide
example : OldPool.sapling.poolid = ascii ['S', 'a', 'p', 'l', 'i', 'n', 'g'] ++ [0] := by decide
example : OldPool.orchard.poolid = ascii ['O', 'r', 'c', 'h', 'a', 'r', 'd'] ++ [0] := by decide

/-- Distinct pools have distinct identifiers, so one message is not another pool's. -/
theorem OldPool.poolid_injective : Function.Injective OldPool.poolid := by
  intro a b h
  cases a <;> cases b <;> first | rfl | exact absurd h (by decide)

/-- **The message determines the pool and the nullifier.** The identifiers all have 8
bytes, so the message of step 1 splits in one way only. Two outputs with different pools or
different nullifiers therefore give different inputs to the hash to the field. -/
theorem message_injective {pool pool' : OldPool} {nf nf' : List UInt8}
    (h : pool.poolid ++ nf = pool'.poolid ++ nf')
  : pool = pool' ∧ nf = nf' := by
  obtain ⟨h1, h2⟩ := List.append_inj h (by rw [pool.poolid_length, pool'.poolid_length])
  exact ⟨OldPool.poolid_injective h1, h2⟩

/-- `Extract_ℙ`: a Pallas point's x-coordinate, and `0` for the identity. A nullifier of the
Ironwood pool is a value of this function. CompElliptic stores the identity as the pair
`(0, 0)`, so this is the point's first coordinate. -/
def extractP (P : SWPoint Pallas.curve) : PallasBaseField := P.x

section

variable (hashToField : List UInt8 → PallasBaseField)

/-- A pool's constant `ρ^exc`: steps 1 to 4 on the pool's identifier alone, with no
nullifier after it. -/
def rhoExc (pool : OldPool) : PallasBaseField :=
  Pallas.mapToTwistX (hashToField pool.poolid)

/-- `HashToTwist_x(pool^old, nf^old)`. Step 1 hashes the pool's identifier followed by the
nullifier. Steps 2 to 4 are `Pallas.mapToTwistX`. Step 5 substitutes the pool's constant
when the hash to the field gives `0`. -/
def hashToTwistX (pool : OldPool) (nf : List UInt8) : PallasBaseField :=
  let u := hashToField (pool.poolid ++ nf)
  if u = 0 then rhoExc hashToField pool else Pallas.mapToTwistX u

/-- The condition on a pool's constant: the hash to the field of the pool's identifier alone
is not `0`, so that the constant is itself a value of the map at a nonzero input. -/
def ConstantDefined (pool : OldPool) : Prop := hashToField pool.poolid ≠ 0

variable {hashToField}

/-- **ρ is not a nullifier of the Ironwood pool.** For a pool whose constant is defined, and
every nullifier, `HashToTwist_x` is not `Extract_ℙ` of any element of Pallas's group. It is
not the x-coordinate of any Pallas point, and it is not `0`. This holds for every hash to the
field. -/
theorem extractP_ne_hashToTwistX {pool : OldPool} (hconst : ConstantDefined hashToField pool)
    (nf : List UInt8) (P : SWPoint Pallas.curve)
  : extractP P ≠ hashToTwistX hashToField pool nf := by
  unfold hashToTwistX extractP
  by_cases hu : hashToField (pool.poolid ++ nf) = 0
  · simpa [hu, rhoExc] using Pallas.x_ne_mapToTwistX hconst P
  · simpa [hu] using Pallas.x_ne_mapToTwistX hu P

end

end PQZcash.ToIronwood
