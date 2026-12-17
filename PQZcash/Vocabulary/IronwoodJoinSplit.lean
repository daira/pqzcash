/-
Copyright (c) 2026 Post-Quantum Zcash Contributors.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
Authors: Daira-Emma Hopwood
-/
module

public import PQZcash.Statements.IronwoodJoinSplit

/-!
# Notes of the Ironwood pool, and the breaks of the IronwoodJoinSplit's arguments

A note as a commitment opens to it, an entry of the pool's tree, and the breaks that the
arguments about the IronwoodJoinSplit statement compute. The reductions that produce the
breaks are in `PQZcash/Ledger/IronwoodJoinSplit.lean`.
-/

@[expose] public section

namespace PQZcash.Vocabulary.IronwoodJoinSplit
open PQZcash.Statements PQZcash.Vocabulary.RehashedTree
open Orchard.Spec Halo2.Gadgets Halo2.Gadgets.Pasta Halo2.Gadgets.Ecc

variable (params : JoinSplitParams)

/-- An Ironwood note, as a commitment opens to it. -/
structure Note where
  /-- `g_d`. -/
  gd : Point
  /-- `pk_d`. -/
  pkd : Point
  /-- `v`. -/
  v : ℕ
  /-- `ρ`. -/
  rho : Fp
  /-- `ψ`. -/
  psi : Fp
  /-- `rcm`. -/
  rcm : ℕ
deriving DecidableEq

/-- The x-coordinate of a note's commitment, if the commitment is not `⊥`. -/
def Note.cmx (n : Note) : Option Fp :=
  (noteCommit params.toParams n.rcm n.gd n.pkd n.v n.rho n.psi).map extract

/-- An entry of the pool's tree: a note, with the x-coordinate of its commitment. -/
structure Entry where
  /-- The note. -/
  note : Note
  /-- The x-coordinate of its commitment. -/
  cmx : Fp
  /-- The note's commitment has that x-coordinate. -/
  opens : note.cmx params = some cmx

/-! ## Breaks -/

/-- A collision in the hash of a leaf: two different inputs at one position with one
output. -/
structure LeafCollision where
  /-- The position of the two leaves. -/
  pos : ℕ
  /-- The commitment x-coordinate of the first. -/
  cmx : Fp
  /-- The `ρ` of the first. -/
  rho : Fp
  /-- The commitment x-coordinate of the second. -/
  cmx' : Fp
  /-- The `ρ` of the second. -/
  rho' : Fp
  /-- The inputs differ. -/
  ne : cmx ≠ cmx' ∨ rho ≠ rho'
  /-- The outputs are equal. -/
  eq : params.rehashLeaf pos cmx rho = params.rehashLeaf pos cmx' rho'

/-- Two different notes whose commitments have one x-coordinate. -/
structure NoteCommitBreak where
  /-- The first note. -/
  note : Note
  /-- The second note. -/
  note' : Note
  /-- The x-coordinate of both commitments. -/
  cmx : Fp
  /-- The notes differ. -/
  ne : note ≠ note'
  /-- The first note's commitment has that x-coordinate. -/
  opens : note.cmx params = some cmx
  /-- The second note's commitment has that x-coordinate. -/
  opens' : note'.cmx params = some cmx

/-- What a spend that is not pinned computes. -/
inductive PinBreak where
  /-- A collision in the hash of a node of the tree. -/
  | node (c : NodeCollision params.rehashNode)
  /-- A collision in the hash of a leaf. -/
  | leaf (c : LeafCollision params)
  /-- Two different notes with one commitment x-coordinate. -/
  | noteCommit (c : NoteCommitBreak params)

/-- Two sets of keys for one address, with different nullifier keys. -/
structure KeyBindingBreak where
  /-- The address's `g_d`. -/
  gd : Point
  /-- `g_d` is not the identity. -/
  gd_ne : gd ≠ 0
  /-- The first set's `rivk`. -/
  rivk : ℕ
  /-- The first set's `ak`. -/
  ak : Fp
  /-- The first set's `nk`. -/
  nk : Fp
  /-- The first set's `ivk`. -/
  ivk : Fp
  /-- The second set's `rivk`. -/
  rivk' : ℕ
  /-- The second set's `ak`. -/
  ak' : Fp
  /-- The second set's `nk`. -/
  nk' : Fp
  /-- The second set's `ivk`. -/
  ivk' : Fp
  /-- The first `ivk` is the commitment to the first set's keys. -/
  commits : commitIvk params.toParams rivk ak nk = some ivk
  /-- The second `ivk` is the commitment to the second set's keys. -/
  commits' : commitIvk params.toParams rivk' ak' nk' = some ivk'
  /-- The two incoming viewing keys give one `pk_d`. -/
  same : ivk.val • gd = ivk'.val • gd
  /-- The nullifier keys differ. -/
  ne : nk ≠ nk'

end PQZcash.Vocabulary.IronwoodJoinSplit
