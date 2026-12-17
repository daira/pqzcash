/-
Copyright (c) 2026 Post-Quantum Zcash Contributors.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
Authors: Daira-Emma Hopwood
-/
module

public import PQZcash.Statements.IronwoodJoinSplit
public import PQZcash.Ledger.Merkle

/-!
# Pinning a spend of the IronwoodJoinSplit, and one nullifier for one note

A spend of nonzero value by an instance of the IronwoodJoinSplit statement is *pinned*: it
is the note at its position in the pool's tree, or the instance and the tree compute a
break. `pinOrBreak` is that reduction. Two spends of one note reveal one nullifier, or the
two instances compute a break: `nullifierEqOrBreak`. These are the two steps that
`PQZcash.Ledger.MultiPool.coveredOrBreak` asks of each statement.

## The tree

The tree at an anchor is a list of entries, one for each note created in the pool, in
order. An entry is a note with the x-coordinate of its commitment. A note here is what a
commitment opens to: the address, the value, `ρ`, `ψ`, and the commitment's randomness.
The leaf of the entry at position `k` is the hash of `k`, that x-coordinate, and the note's
`ρ`.

An entry is an annotation, like a part's witness. For a note that an IronwoodJoinSplit
created it is that instance's output. For a note that was in the pool before, it is taken
as given.

## The breaks

A spend that is not pinned computes one of three things.

* A collision in the hash of a node of the tree (`Merkle.NodeCollision`), when the
  path does not open the tree's leaf at its position.
* A collision in the hash of a leaf, when it opens that leaf with another x-coordinate or
  another `ρ`.
* Two different notes with one commitment x-coordinate, when it opens that leaf with the
  same x-coordinate and `ρ`, as another note.

The third is not a break of a standard assumption for an adversary who can find discrete
logarithms. What makes it hard is that the statement derives each note's randomness by
hashing the note. That argument is ZIP 2005's, and it is not here: this file computes the
two notes.
-/

@[expose] public section

namespace PQZcash.Ledger.IronwoodJoinSplit
open PQZcash.Statements PQZcash.Vocabulary.RehashedTree PQZcash.Ledger.Merkle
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

/-- The note that an instance's input `i` spends. -/
def spentNote (aux : JoinSplitAuxiliaryInput) (d : JoinSplitDerived) (i : Fin 2) : Note where
  gd := aux.gdOld[i]
  pkd := pkdOld aux d i
  v := aux.vOld[i]
  rho := aux.rhoOld[i]
  psi := psiOld params aux i
  rcm := rcmOld params aux d i

/-- The note that an instance's output `j` creates. -/
def createdNote (pub : JoinSplitPrimaryInput) (aux : JoinSplitAuxiliaryInput) (j : Fin 2)
  : Note where
  gd := aux.gdNew[j]
  pkd := aux.pkdNew[j]
  v := aux.vNew[j]
  rho := pub.nfOld[j]
  psi := psiNew params pub aux j
  rcm := rcmNew params pub aux j

/-- An entry of the pool's tree: a note, with the x-coordinate of its commitment. -/
structure Entry where
  /-- The note. -/
  note : Note
  /-- The x-coordinate of its commitment. -/
  cmx : Fp
  /-- The note's commitment has that x-coordinate. -/
  opens : note.cmx params = some cmx

/-- The leaves of the tree of a list of entries. -/
def leaves (entries : List (Entry params)) : List MerkleRehash :=
  entries.mapIdx fun k e => params.rehashLeaf k e.cmx e.note.rho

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

/-- A spent note's commitment has the x-coordinate of `cm^old`. -/
theorem spentNote_cmx {pub : JoinSplitPrimaryInput} {aux : JoinSplitAuxiliaryInput}
    {d : JoinSplitDerived} (sat : JoinSplitConditions params pub aux d) (i : Fin 2)
  : (spentNote params aux d i).cmx params = some (extract d.cmOld[i]) := by
  simp only [Note.cmx, spentNote]
  rw [sat.oldNoteCommitment i]
  rfl

/-- **A spend is pinned, or computes a break.** An input of nonzero value of an instance of
the IronwoodJoinSplit statement, whose anchor is the root of the tree of a list of entries,
spends the note of the entry at its position. Otherwise the instance and the entries compute
a `PinBreak`. -/
def pinOrBreak (entries : List (Entry params)) {pub : JoinSplitPrimaryInput}
    {aux : JoinSplitAuxiliaryInput} {d : JoinSplitDerived}
    (sat : JoinSplitConditions params pub aux d) (i : Fin 2) (hv : aux.vOld[i] ≠ 0)
    (hroot : treeRoot params.rehashNode 32 0 (leaves params entries) = some pub.rtRehashed)
  : PinBreak params ⊕
      { k : Fin entries.length // entries[k].note = spentNote params aux d i } :=
  have hpath : pathRoot params.rehashNode (fun level => aux.path[i][level]?.join)
      (0 + aux.pos[i].val) (params.rehashLeaf aux.pos[i] (extract d.cmOld[i]) aux.rhoOld[i]) 32
      = some pub.rtRehashed := by
    rw [Nat.zero_add]
    exact (sat.merklePath i).resolve_left hv
  let opened : NodeCollision params.rehashNode ⊕' ((leaves params entries)[aux.pos[i].val]?
      = some (params.rehashLeaf aux.pos[i] (extract d.cmOld[i]) aux.rhoOld[i])) :=
    leafOrCollision params.rehashNode 32 0 (leaves params entries)
      (fun level => aux.path[i][level]?.join) aux.pos[i].val
      (params.rehashLeaf aux.pos[i] (extract d.cmOld[i]) aux.rhoOld[i]) pub.rtRehashed
      (Nat.dvd_zero _) aux.pos[i].isLt hpath hroot
  match opened with
  | .inl c => .inl (.node c)
  | .inr hleaf =>
      if hlt : aux.pos[i].val < entries.length then
        let e := entries[aux.pos[i].val]
        have heq : params.rehashLeaf aux.pos[i] e.cmx e.note.rho
            = params.rehashLeaf aux.pos[i] (extract d.cmOld[i]) aux.rhoOld[i] := by
          have := hleaf
          simp only [leaves, List.getElem?_mapIdx, List.getElem?_eq_getElem hlt, Option.map_some,
            Option.some.injEq] at this
          exact this
        if hin : e.cmx = extract d.cmOld[i] ∧ e.note.rho = aux.rhoOld[i] then
          if hn : e.note = spentNote params aux d i then .inr ⟨⟨aux.pos[i].val, hlt⟩, hn⟩
          else
            .inl (.noteCommit
              ⟨e.note, spentNote params aux d i, e.cmx, hn, e.opens,
                hin.1 ▸ spentNote_cmx params sat i⟩)
        else
          .inl (.leaf
            ⟨aux.pos[i], e.cmx, e.note.rho, extract d.cmOld[i], aux.rhoOld[i],
              not_and_or.mp hin, heq⟩)
      else
        absurd hleaf (by
          simp [leaves, List.getElem?_eq_none (Nat.le_of_not_lt (by simpa using hlt))])

/-! ## One note, one nullifier

Two spends that are pinned to one entry spend one note. Their nullifiers are then equal,
which consensus forbids, unless their nullifier keys differ. In that case the two instances
hold two sets of keys for one address: two openings of commitments to an incoming viewing
key, with different nullifier keys, whose incoming viewing keys take the note's `g_d` to the
same `pk_d`. That is the break that the derivation of the keys from the spending key is
there to prevent, by ZIP 2005's argument for its key binding, which is not formalized
here. -/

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

/-- The `rivk` of an instance's input `i`: `rivk_int` or `rivk_ext`. -/
def rivk (aux : JoinSplitAuxiliaryInput) (d : JoinSplitDerived) (i : Fin 2) : ℕ :=
  if aux.internal[i] then rivkInt params aux d else rivkExt params aux

/-- An input's `ivk` is the commitment to the instance's keys, under the input's `rivk`. -/
theorem commitIvk_rivk {pub : JoinSplitPrimaryInput} {aux : JoinSplitAuxiliaryInput}
    {d : JoinSplitDerived} (sat : JoinSplitConditions params pub aux d) (i : Fin 2)
  : commitIvk params.toParams (rivk params aux d i) d.ak d.nk = some (ivk aux d i) := by
  by_cases h : aux.internal[i]
  · simpa [rivk, ivk, h] using sat.ivkInt
  · simpa [rivk, ivk, h] using sat.ivkExt

/-- **One note has one nullifier, or two sets of keys.** If two inputs of instances of the
IronwoodJoinSplit statement spend one note, then they reveal one nullifier, or the two
instances compute a `KeyBindingBreak`. -/
def nullifierEqOrBreak {pub pub' : JoinSplitPrimaryInput} {aux aux' : JoinSplitAuxiliaryInput}
    {d d' : JoinSplitDerived} (sat : JoinSplitConditions params pub aux d)
    (sat' : JoinSplitConditions params pub' aux' d') (i i' : Fin 2)
    (hnote : spentNote params aux d i = spentNote params aux' d' i')
  : KeyBindingBreak params ⊕' (pub.nfOld[i] = pub'.nfOld[i']) :=
  have hgd : (aux.gdOld[i] : Point) = aux'.gdOld[i'] := congrArg Note.gd hnote
  have hpkd : pkdOld aux d i = pkdOld aux' d' i' := congrArg Note.pkd hnote
  if hnk : d.nk = d'.nk then
    .inr (by
      have hrho : aux.rhoOld[i] = aux'.rhoOld[i'] := congrArg Note.rho hnote
      have hpsi : psiOld params aux i = psiOld params aux' i' := congrArg Note.psi hnote
      have hcm : d.cmOld[i] = d'.cmOld[i'] := by
        have h := sat.oldNoteCommitment i
        have h' := sat'.oldNoteCommitment i'
        have hv : (aux.vOld[i] : ℕ) = aux'.vOld[i'] := congrArg Note.v hnote
        have hrcm : rcmOld params aux d i = rcmOld params aux' d' i' := congrArg Note.rcm hnote
        rw [hgd, hpkd, hv, hrho, hpsi, hrcm, h'] at h
        exact (Option.some.inj h).symm
      rw [sat.nullifier i, sat'.nullifier i', hnk, hrho, hpsi, hcm])
  else
    .inl
      { gd := aux.gdOld[i]
        gd_ne := aux.gdOld[i].property
        rivk := rivk params aux d i
        ak := d.ak
        nk := d.nk
        ivk := ivk aux d i
        rivk' := rivk params aux' d' i'
        ak' := d'.ak
        nk' := d'.nk
        ivk' := ivk aux' d' i'
        commits := commitIvk_rivk params sat i
        commits' := commitIvk_rivk params sat' i'
        same := by
          have h := hpkd
          simp only [pkdOld] at h
          rw [h, hgd]
        ne := hnk }

end PQZcash.Ledger.IronwoodJoinSplit
