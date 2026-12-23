/-
Copyright (c) 2026 Zcash Protocol Developers.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
-/
module

public import PQZcash.Vocabulary.IronwoodJoinSplit
public import PQZcash.Ledger.Merkle

/-!
# Pinning a spend of the IronwoodJoinSplit, and one nullifier for one note

A spend is *pinned* when the created note at its position is the note that it spends. A spend
of nonzero value by an instance of the IronwoodJoinSplit statement is pinned, or the instance
and the pool's created notes compute a break. `pinOrBreak` is that reduction. Two spends of
one note reveal one nullifier, or the two instances compute a break. `nullifierEqOrBreak` is
that reduction. These are the two steps that `PQZcash.Ledger.BalanceSubset.balanceSubsetOrBreak`
asks of each statement. The second has a form for a note that an Action spent and that an
instance spends again, which is `actionNullifierEqOrBreak`.

## The tree

The pool's rehashed tree at an anchor is a function of the list of created notes, one for
each note created in the pool, in order. A created note has a note and the x-coordinate of
the note's commitment. A note here is what a commitment opens to: the address, the value,
`ρ`, `ψ`, and the commitment's randomness. The leaf of the created note at position `k` is
the hash of `k`, that x-coordinate, and the note's `ρ`.

A created note is an annotation, like a description's witness, and it records how the note
was created (`PQZcash/Vocabulary/IronwoodJoinSplit.lean`). For a note that an
IronwoodJoinSplit created, it is that instance's output, with its note tuple. For a note
that was in the pool before, it is taken as given.

## The breaks

A spend that is not pinned computes one of three things.

* A collision in the hash of a node of the tree (`RehashedTree.NodeCollision`), when the
  path does not open the tree's leaf at its position.
* A collision in the hash of a leaf, when it opens that leaf with another x-coordinate or
  another `ρ`.
* A `NoteCommitBreak`, when it opens that leaf with the same x-coordinate and `ρ`, as
  another note. It holds the created note and the spend's note tuple.

Two notes with one commitment are not a break for an adversary who can find discrete
logarithms. What is expected to bound the third depends on the spend's tuple, and on how the
created note was made. The vocabulary's module has the cases. No reduction from it is made
here: this file computes the break.
-/

@[expose] public section

namespace PQZcash.Ledger.IronwoodJoinSplit
open PQZcash.Statements.IronwoodJoinSplit
open PQZcash.Vocabulary.RehashedTree PQZcash.Vocabulary.IronwoodJoinSplit
open PQZcash.Ledger.Merkle
open Orchard.Spec Halo2.Gadgets Halo2.Gadgets.Pasta Halo2.Gadgets.Ecc

variable (params : JoinSplitParams)

/-- The note tuple of an instance's input `i`. -/
def spentTuple (aux : JoinSplitAuxiliaryInput) (d : JoinSplitDerived) (i : Fin 2) : NoteTuple where
  rseed := aux.rseedOld[i]
  gd := aux.gdOld[i]
  pkd := pkdOld aux d i
  v := aux.vOld[i]
  rho := aux.rhoOld[i]

/-- The note that an instance's input `i` spends: the note of its tuple. -/
def spentNote (aux : JoinSplitAuxiliaryInput) (d : JoinSplitDerived) (i : Fin 2) : Note :=
  (spentTuple aux d i).note params

/-- The note tuple of an instance's output `j`. Its `ρ` is the nullifier of input `j`. -/
def createdTuple (pub : JoinSplitPrimaryInput) (aux : JoinSplitAuxiliaryInput) (j : Fin 2)
  : NoteTuple where
  rseed := aux.rseedNew[j]
  gd := aux.gdNew[j]
  pkd := aux.pkdNew[j]
  v := aux.vNew[j]
  rho := pub.nfOld[j]

/-- The leaves of the rehashed tree of a list of created notes. -/
def rehashedLeaves (created : List (CreatedNote params)) : List MerkleRehash :=
  created.mapIdx fun k e => params.rehashLeaf k e.cmx e.note.rho

/-- A spent note's commitment has the x-coordinate of `cm^old`. -/
theorem spentNote_cmx {pub : JoinSplitPrimaryInput} {aux : JoinSplitAuxiliaryInput}
    {d : JoinSplitDerived} (sat : JoinSplitConditions params pub aux d) (i : Fin 2)
  : (spentNote params aux d i).cmx params = some (extract d.cmOld[i]) := by
  show (noteCommit params.toParams (rcmOld params aux d i) aux.gdOld[i] (pkdOld aux d i)
    aux.vOld[i] aux.rhoOld[i] (psiOld params aux i)).map extract = some (extract d.cmOld[i])
  rw [sat.oldNoteCommitment i]
  rfl

/-- **A spend is pinned, or computes a break.** Take an input of nonzero value of an instance
of the IronwoodJoinSplit statement, and a list of created notes with the instance's anchor
as the root of its rehashed tree. Then either:

* the note at the input's position in the list is the note that the input spends; or
* the instance and the list compute a `PinBreak`. -/
def pinOrBreak (created : List (CreatedNote params)) {pub : JoinSplitPrimaryInput}
    {aux : JoinSplitAuxiliaryInput} {d : JoinSplitDerived}
    (sat : JoinSplitConditions params pub aux d) (i : Fin 2) (hv : aux.vOld[i] ≠ 0)
    (hroot : treeRoot params.rehashNode 32 0 (rehashedLeaves params created)
      = some pub.rtRehashed)
  : PinBreak params ⊕'
      ((created.map CreatedNote.note)[aux.pos[i].val]? = some (spentNote params aux d i)) :=
  have hpath : pathRoot params.rehashNode (fun level => aux.path[i][level]?.join)
      (0 + aux.pos[i].val) (params.rehashLeaf aux.pos[i] (extract d.cmOld[i]) aux.rhoOld[i]) 32
      = some pub.rtRehashed := by
    rw [Nat.zero_add]
    exact (sat.merklePath i).resolve_left hv
  let opened : NodeCollision params.rehashNode
      ⊕' ((rehashedLeaves params created)[aux.pos[i].val]?
        = some (params.rehashLeaf aux.pos[i] (extract d.cmOld[i]) aux.rhoOld[i])) :=
    leafOrCollision params.rehashNode 32 0 (rehashedLeaves params created)
      (fun level => aux.path[i][level]?.join) aux.pos[i].val
      (params.rehashLeaf aux.pos[i] (extract d.cmOld[i]) aux.rhoOld[i]) pub.rtRehashed
      (Nat.dvd_zero _) aux.pos[i].isLt hpath hroot
  match opened with
  | .inl c => .inl (.node c)
  | .inr hleaf =>
      if hlt : aux.pos[i].val < created.length then
        let e := created[aux.pos[i].val]
        have heq : params.rehashLeaf aux.pos[i] e.cmx e.note.rho
            = params.rehashLeaf aux.pos[i] (extract d.cmOld[i]) aux.rhoOld[i] := by
          have := hleaf
          simp only [rehashedLeaves, List.getElem?_mapIdx, List.getElem?_eq_getElem hlt,
            Option.map_some, Option.some.injEq] at this
          exact this
        if hin : e.cmx = extract d.cmOld[i] ∧ e.note.rho = aux.rhoOld[i] then
          if hn : e.note = spentNote params aux d i then
            .inr (by
              rw [List.getElem?_map, List.getElem?_eq_getElem hlt]
              exact congrArg some hn)
          else
            .inl (.noteCommit
              { created := e
                spend := spentTuple aux d i
                rho_eq := hin.2
                ne := hn
                opens := hin.1 ▸ spentNote_cmx params sat i })
        else
          .inl (.leaf
            ⟨aux.pos[i], e.cmx, e.note.rho, extract d.cmOld[i], aux.rhoOld[i],
              fun h => hin (Prod.mk.inj h), heq⟩)
      else
        absurd hleaf (by
          simp [rehashedLeaves, List.getElem?_eq_none (Nat.le_of_not_lt (by simpa using hlt))])

/-! ## One note, one nullifier

Two spends that are pinned to one created note spend one note. Their nullifiers are then equal,
which consensus forbids, unless their nullifier keys differ. In that case the two instances
hold two sets of keys for one address. Each set is derived from a spending key, and has a
commitment to an incoming viewing key. The nullifier keys differ, and the two incoming
viewing keys take the note's `g_d` to the same `pk_d`. That is the break that the derivation
of the keys from the spending key is there to prevent, by ZIP 2005's argument for its key
binding. The break carries the derivations, which that argument needs. The reduction from it
to a collision of a random oracle is not made here. -/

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

/-- The keys of an instance's input `i`, with their derivation from the spending key. -/
def derivedKeys {pub : JoinSplitPrimaryInput} {aux : JoinSplitAuxiliaryInput}
    {d : JoinSplitDerived} (sat : JoinSplitConditions params pub aux d) (i : Fin 2)
  : DerivedKeys params where
  sk := aux.sk
  rivk := rivk params aux d i
  ak := d.ak
  nk := d.nk
  ivk := ivk aux d i
  ak_eq := sat.ak
  nk_eq := sat.nk
  rivk_eq := by
    by_cases h : aux.internal[i]
    · exact .inr (by simp [rivk, rivkInt, rivkExt, h])
    · exact .inl (by simp [rivk, rivkExt, h])
  commits := commitIvk_rivk params sat i
  ivk_ne := by
    by_cases h : aux.internal[i]
    · simpa [ivk, h] using sat.ivkIntNonzero
    · simpa [ivk, h] using sat.ivkExtNonzero

/-- **One note has one nullifier, or two sets of keys.** If two inputs of instances of the
IronwoodJoinSplit statement spend one note, then either:

* they reveal one nullifier; or
* the two instances compute a `KeyBindingBreak`. -/
def nullifierEqOrBreak {pub₁ pub₂ : JoinSplitPrimaryInput} {aux₁ aux₂ : JoinSplitAuxiliaryInput}
    {d₁ d₂ : JoinSplitDerived} (sat₁ : JoinSplitConditions params pub₁ aux₁ d₁)
    (sat₂ : JoinSplitConditions params pub₂ aux₂ d₂) (i₁ i₂ : Fin 2)
    (hnote : spentNote params aux₁ d₁ i₁ = spentNote params aux₂ d₂ i₂)
  : KeyBindingBreak params ⊕' (pub₁.nfOld[i₁] = pub₂.nfOld[i₂]) :=
  have hgd : (aux₁.gdOld[i₁] : Point) = aux₂.gdOld[i₂] := congrArg Note.gd hnote
  have hpkd : pkdOld aux₁ d₁ i₁ = pkdOld aux₂ d₂ i₂ := congrArg Note.pkd hnote
  if hnk : d₁.nk = d₂.nk then
    .inr (by
      have hrho : aux₁.rhoOld[i₁] = aux₂.rhoOld[i₂] := congrArg Note.rho hnote
      have hpsi : psiOld params aux₁ i₁ = psiOld params aux₂ i₂ := congrArg Note.psi hnote
      have hcm : d₁.cmOld[i₁] = d₂.cmOld[i₂] := by
        have h₁ := sat₁.oldNoteCommitment i₁
        have h₂ := sat₂.oldNoteCommitment i₂
        have hv : (aux₁.vOld[i₁] : ℕ) = aux₂.vOld[i₂] := congrArg (fun n => n.v.val) hnote
        have hrcm : rcmOld params aux₁ d₁ i₁ = rcmOld params aux₂ d₂ i₂ :=
          congrArg (fun n => n.rcm.val) hnote
        rw [hgd, hpkd, hv, hrho, hpsi, hrcm, h₂] at h₁
        exact (Option.some.inj h₁).symm
      rw [sat₁.nullifier i₁, sat₂.nullifier i₂, hnk, hrho, hpsi, hcm])
  else
    .inl
      { gd := aux₁.gdOld[i₁]
        gd_ne := aux₁.gdOld[i₁].property
        keys₁ := derivedKeys params sat₁ i₁
        keys₂ := derivedKeys params sat₂ i₂
        same := by
          have h := hpkd
          simp only [pkdOld] at h
          show (ivk aux₁ d₁ i₁).val • (aux₁.gdOld[i₁] : Point)
            = (ivk aux₂ d₂ i₂).val • (aux₁.gdOld[i₁] : Point)
          rw [h, hgd]
        ne := hnk }

/-- **An Action's spend and an IronwoodJoinSplit's spend of one note reveal one nullifier, or
two sets of keys.** If an Action's spend and an input of an instance of the IronwoodJoinSplit
statement spend one note, then either:

* they reveal one nullifier; or
* they compute an `ActionKeyBindingBreak`. -/
def actionNullifierEqOrBreak (a : ActionSpend params) {pub : JoinSplitPrimaryInput}
    {aux : JoinSplitAuxiliaryInput} {d : JoinSplitDerived}
    (sat : JoinSplitConditions params pub aux d) (i : Fin 2)
    (hnote : a.note = spentNote params aux d i)
  : ActionKeyBindingBreak params ⊕' (a.nf = pub.nfOld[i]) :=
  if hnk : a.nk = d.nk then
    .inr (by
      have hcm : d.cmOld[i] = a.cm := a.commitment _ (by rw [hnote]; exact sat.oldNoteCommitment i)
      have hrho : a.note.rho = aux.rhoOld[i] := by rw [hnote]; rfl
      have hpsi : a.note.psi = psiOld params aux i := by rw [hnote]; rfl
      rw [a.nullifier, sat.nullifier i, hnk, hrho, hpsi, hcm])
  else
    .inl
      { gd := aux.gdOld[i]
        gd_ne := aux.gdOld[i].property
        pkd := pkdOld aux d i
        ak := a.ak
        nk := a.nk
        rivk := a.rivk
        address := fun ivk hivk => by
          have h := a.address ivk hivk
          rw [hnote] at h
          exact h
        derived := derivedKeys params sat i
        derived_pkd := rfl
        ne := hnk }

end PQZcash.Ledger.IronwoodJoinSplit
