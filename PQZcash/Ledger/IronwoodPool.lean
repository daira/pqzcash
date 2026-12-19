/-
Copyright (c) 2026 Zcash Protocol Developers.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
-/
module

public import PQZcash.Ledger.BalanceSubset
public import PQZcash.Ledger.IronwoodJoinSplit
import Mathlib.Data.Nat.Find

/-!
# Balance-subset for the Ironwood pool under the IronwoodJoinSplit

A ledger of the descriptions that create notes in the Ironwood pool, from the pool's start.
Each is an instance of the IronwoodJoinSplit statement, annotated with a witness that satisfies
the statement, or a description of another statement, with the notes that it creates taken as
given.

Take such a ledger that is valid by consensus, and a transaction `t` of it. The spends of
nonzero value that the instances of the transactions of index at most `t` make are among the
positioned notes that the pool held before the block of transaction `t`, without repeats.
Otherwise the ledger computes a break (`balanceSubsetOrBreak`).

The conclusion is an inclusion of multisets, with the shape of `Model.BalanceSubset` in
`PQZcash/Ledger/Balance.lean`. The pool's positioned notes do not repeat, since each position
occurs once. So the inclusion says that each spend is among them, and that the spends do not
repeat: no positioned note is spent twice.

The ledger here is the pool's own. This file does not relate it to the ledger of
`PQZcash/Ledger/Model.lean`.

## The model

A transaction has the height of its block and a list of descriptions. A description is an
instance of the IronwoodJoinSplit statement, or a description of another statement. Of the
latter, the model has only the notes that it creates in the pool.

The pool's rehashed tree before a height is that of the notes created in the blocks below that
height: the notes that each description of those blocks' transactions creates, in order. The
ledger starts where the pool does, so the tree at the end of any block of the pool's history is
one of these. Before the pool's first note the tree is empty. An empty tree has no root, so it
is not an anchor.

Consensus is three rules (`Valid`).

* Block heights do not decrease along the ledger.
* Every instance's anchor is the root of the pool's tree before some height, from the height
  at which the interim protocol is activated up to its transaction's height. That is the tree
  at the end of the block preceding the activation, or of a later block before the
  transaction's own. A note that another transaction of the same block created is not in it.
  The pool's tree at the end of a block further back is well defined, but a full node has no
  index of those roots (and it would be expensive to compute one). The book's page on rehashing
  the commitment trees has the rule.
* The nullifiers that the instances reveal are all different.

## What is taken as given

The notes that a description of another statement creates are annotations, as an instance's
witness is. Each has the x-coordinate of its commitment, and records how it was made. They are
the notes that Actions created in the pool, and those that the ToIronwood statements create.
Nothing is assumed of them here beyond that.

## What is not modelled

The spends that Actions made from the pool are not in the model: of an Action, it has only the
notes created. So this file does not exclude a spend, by the IronwoodJoinSplit, of a note that
an Action has spent.

The design of the IronwoodJoinSplit assumes that Actions do not add to the pool once the
interim protocol is activated. The model does not enforce that.
-/

@[expose] public section

namespace PQZcash.Ledger.IronwoodPool
open PQZcash.Statements PQZcash.Vocabulary.RehashedTree PQZcash.Vocabulary.IronwoodJoinSplit
open PQZcash.Ledger.IronwoodJoinSplit
open Orchard.Spec Halo2.Gadgets Halo2.Gadgets.Pasta Halo2.Gadgets.Ecc

variable (params : JoinSplitParams)

/-- An instance of the IronwoodJoinSplit statement that a verifier accepted, annotated with
a witness that satisfies the statement at that instance. -/
structure Instance where
  /-- The primary input. -/
  pub : JoinSplitPrimaryInput
  /-- The auxiliary input. -/
  aux : JoinSplitAuxiliaryInput
  /-- The values that the conditions define. -/
  d : JoinSplitDerived
  /-- The conditions hold. -/
  sat : JoinSplitConditions params pub aux d

variable {params}

/-- The created note of an instance's output `j`. -/
def Instance.output (inst : Instance params) (j : Fin 2) : CreatedNote params where
  creation := .interim (createdTuple inst.pub inst.aux j)
  cmx := inst.pub.cmxNew[j]
  opens := inst.sat.newNoteCommitment j

/-- The created notes of an instance's two outputs, in order. -/
def Instance.outputs (inst : Instance params) : List (CreatedNote params) :=
  [inst.output 0, inst.output 1]

/-- A spend: an input of an instance. -/
structure Spend (params : JoinSplitParams) where
  /-- The instance. -/
  inst : Instance params
  /-- The input. -/
  i : Fin 2

/-- The note that a spend spends. -/
def Spend.note (r : Spend params) : Note := spentNote params r.inst.aux r.inst.d r.i

/-- The position that a spend's witness gives for its note. -/
def Spend.pos (r : Spend params) : ℕ := r.inst.aux.pos[r.i].val

/-- The nullifier that a spend reveals. -/
def Spend.nf (r : Spend params) : Fp := r.inst.pub.nfOld[r.i]

/-- The value of the note that a spend spends. -/
def Spend.value (r : Spend params) : ℕ := r.inst.aux.vOld[r.i]

/-- An instance's two spends, in order. -/
def Instance.spends (inst : Instance params) : List (Spend params) := [⟨inst, 0⟩, ⟨inst, 1⟩]

/-- A description, as far as this pool's model has it: an instance of the IronwoodJoinSplit
statement, or a description of another statement. -/
inductive Description (params : JoinSplitParams) where
  /-- An instance of the IronwoodJoinSplit statement. -/
  | joinSplit (inst : Instance params)
  /-- A description of another statement, by the notes that it creates in the pool. They are
  taken as given. -/
  | other (outputs : List (CreatedNote params))

/-- The notes that a description creates in the pool, in order. -/
def Description.outputs : Description params → List (CreatedNote params)
  | .joinSplit inst => inst.outputs
  | .other outputs => outputs

/-- The spends that a description makes from the pool, in order. The model does not have any
spend from the pool by another statement. -/
def Description.spends : Description params → List (Spend params)
  | .joinSplit inst => inst.spends
  | .other _ => []

/-- A transaction, as far as this pool's model has it: the height of its block, and its
descriptions. -/
structure Tx (params : JoinSplitParams) where
  /-- The height of the block that holds the transaction. -/
  height : ℕ
  /-- The descriptions, in order. -/
  descriptions : List (Description params)

/-- The transactions of the blocks before height `h`: the longest prefix of the ledger in
which every transaction has a height below `h`. -/
def blocksBefore (txs : List (Tx params)) (h : ℕ) : List (Tx params) :=
  txs.takeWhile fun tx => tx.height < h

/-- The notes created in the pool before height `h`: the outputs of the transactions of the
blocks before height `h`. -/
def createdBefore (txs : List (Tx params)) (h : ℕ) : List (CreatedNote params) :=
  (blocksBefore txs h).flatMap fun tx => tx.descriptions.flatMap Description.outputs

/-- The spends that the transactions of index at most `t` make, in order. -/
def spendsUpTo (txs : List (Tx params)) (t : ℕ) : List (Spend params) :=
  (txs.take (t+1)).flatMap fun tx => tx.descriptions.flatMap Description.spends

/-- The spends of nonzero value that the transactions of index at most `t` make, in order. -/
def nonzeroSpendsUpTo (txs : List (Tx params)) (t : ℕ) : List (Spend params) :=
  (spendsUpTo txs t).filter fun r => r.value ≠ 0

/-- The root of the pool's tree before height `h`, if the pool holds a note. -/
def rootBefore (txs : List (Tx params)) (h : ℕ) : Option MerkleRehash :=
  treeRoot params.rehashNode 32 0 (rehashedLeaves params (createdBefore txs h))

/-- The consensus rules for a ledger of the pool's model, where the interim protocol is
activated at height `activation`. -/
structure Valid (activation : ℕ) (txs : List (Tx params)) : Prop where
  /-- Block heights do not decrease along the ledger. -/
  heights_monotone : txs.Pairwise fun tx₁ tx₂ => tx₁.height ≤ tx₂.height
  /-- Every instance's anchor is the root of the pool's tree before some height, from the
  activation height up to its transaction's height: the tree at the end of the block preceding
  the activation, or of a later block before the transaction's own. -/
  anchored : ∀ (u : ℕ) (hu : u < txs.length) (inst : Instance params),
    .joinSplit inst ∈ txs[u].descriptions →
      ∃ h, activation ≤ h ∧ h ≤ txs[u].height ∧ rootBefore txs h = some inst.pub.rtRehashed
  /-- The nullifiers that the instances reveal are all different. -/
  nullifiers_nodup
    : ((txs.flatMap fun tx => tx.descriptions.flatMap Description.spends).map Spend.nf).Nodup

/-- The notes created before a height begin with those created before a lower one. -/
theorem createdBefore_eq_append (txs : List (Tx params)) {h₁ h₂ : ℕ} (hle : h₁ ≤ h₂)
  : ∃ rest, createdBefore txs h₂ = createdBefore txs h₁ ++ rest := by
  obtain ⟨rest, hrest⟩ : blocksBefore txs h₁ <+: blocksBefore txs h₂ :=
    Model.takeWhile_prefix_takeWhile
      (fun _ hlt => decide_eq_true (Nat.lt_of_lt_of_le (of_decide_eq_true hlt) hle)) txs
  refine ⟨rest.flatMap fun tx => tx.descriptions.flatMap Description.outputs, ?_⟩
  simp only [createdBefore]
  rw [← List.flatMap_append, hrest]

/-- Every spend that the transactions of index at most `t` make has an anchor: the root of the
pool's tree before some height that is not above the height of transaction `t`. This is where
the rule on heights is used. -/
theorem exists_anchor {activation : ℕ} {txs : List (Tx params)} (valid : Valid activation txs)
    {t : ℕ} (ht : t < txs.length) {r : Spend params} (hr : r ∈ spendsUpTo txs t)
  : ∃ h, h ≤ txs[t].height ∧ rootBefore txs h = some r.inst.pub.rtRehashed := by
  simp only [spendsUpTo, List.mem_flatMap] at hr
  obtain ⟨tx, htx, desc, hdesc, hrdesc⟩ := hr
  obtain ⟨u, hu, rfl⟩ := List.mem_iff_getElem.mp htx
  have hu' : u < t+1 ∧ u < txs.length := by simpa [List.length_take] using hu
  have hmono : txs[u].height ≤ txs[t].height := by
    rcases Nat.lt_or_eq_of_le (Nat.le_of_lt_succ hu'.1) with hlt | heq
    · exact List.pairwise_iff_getElem.mp valid.heights_monotone u t hu'.2 ht hlt
    · subst heq
      exact Nat.le_refl _
  cases desc with
  | other outputs => simp [Description.spends] at hrdesc
  | joinSplit inst =>
      have hrw : r.inst = inst := by
        simp only [Description.spends, Instance.spends, List.mem_cons, List.not_mem_nil,
          or_false] at hrdesc
        rcases hrdesc with rfl | rfl <;> rfl
      obtain ⟨h, _, hh, hroot⟩ :=
        valid.anchored u hu'.2 inst (by simpa [List.getElem_take] using hdesc)
      exact ⟨h, Nat.le_trans hh hmono, hrw ▸ hroot⟩

/-- A balance-subset break: what a ledger computes when its spends are not among its
positioned notes. -/
inductive BalanceBreak (params : JoinSplitParams) where
  /-- A spend that is not pinned. -/
  | pin (c : PinBreak params)
  /-- Two spends of one note with two nullifiers. -/
  | key (c : KeyBindingBreak params)

/-- A spend of nonzero value is pinned among the notes created before the block of transaction
`t`, or computes a pinning break. The reduction takes the least height before which the pool's
tree has the spend's anchor as its root. The notes created before that height begin those
created before the block of transaction `t`, so a position among the former is one among the
latter. -/
def pinSpend {activation : ℕ} {txs : List (Tx params)} (valid : Valid activation txs) {t : ℕ}
    (ht : t < txs.length) (r : Spend params) (hr : r ∈ nonzeroSpendsUpTo txs t)
  : PinBreak params ⊕'
      Model.Pinned Spend.pos Spend.note
        ((createdBefore txs txs[t].height).map CreatedNote.note) r :=
  have hmem : r ∈ spendsUpTo txs t ∧ r.value ≠ 0 := by
    simpa [nonzeroSpendsUpTo] using hr
  have hex := exists_anchor valid ht hmem.1
  let h := Nat.find hex
  have hh : h ≤ txs[t].height ∧ rootBefore txs h = some r.inst.pub.rtRehashed :=
    Nat.find_spec hex
  have hv : r.inst.aux.vOld[r.i] ≠ 0 := fun hzero => hmem.2 (by simp [Spend.value, hzero])
  match pinOrBreak params (createdBefore txs h) r.inst.sat r.i hv hh.2 with
  | .inl c => .inl c
  | .inr hpin =>
      .inr (by
        obtain ⟨rest, hrest⟩ := createdBefore_eq_append txs hh.1
        obtain ⟨hlt, _⟩ := List.getElem?_eq_some_iff.mp hpin
        show ((createdBefore txs txs[t].height).map CreatedNote.note)[r.inst.aux.pos[r.i].val]?
          = some r.note
        rw [hrest, List.map_append, List.getElem?_append_left hlt]
        exact hpin)

/-- Two different spends of nonzero value reveal different nullifiers. -/
theorem nf_ne {activation : ℕ} {txs : List (Tx params)} (valid : Valid activation txs) {t : ℕ}
    {i₁ i₂ : Fin (nonzeroSpendsUpTo txs t).length} (hne : i₁ ≠ i₂)
  : (nonzeroSpendsUpTo txs t)[i₁].nf ≠ (nonzeroSpendsUpTo txs t)[i₂].nf := by
  have hsub : (spendsUpTo txs t).Sublist
      (txs.flatMap fun tx => tx.descriptions.flatMap Description.spends) := by
    conv_rhs => rw [← List.take_append_drop (t+1) txs, List.flatMap_append]
    exact List.sublist_append_left _ _
  have hnodup : ((nonzeroSpendsUpTo txs t).map Spend.nf).Nodup :=
    valid.nullifiers_nodup.sublist ((List.filter_sublist.trans hsub).map Spend.nf)
  intro heq
  apply hne
  have h := (List.Nodup.getElem_inj_iff hnodup (i := i₁.val) (j := i₂.val)
    (hi := by simp) (hj := by simp)).mp (by simpa using heq)
  exact Fin.ext h

/-- The spend at an index of the list of spends of nonzero value is pinned, or computes a
balance-subset break. -/
def pinAt {activation : ℕ} {txs : List (Tx params)} (valid : Valid activation txs) {t : ℕ}
    (ht : t < txs.length) (i : Fin (nonzeroSpendsUpTo txs t).length)
  : BalanceBreak params ⊕'
      Model.Pinned Spend.pos Spend.note
        ((createdBefore txs txs[t].height).map CreatedNote.note)
        (nonzeroSpendsUpTo txs t)[i] :=
  let pinned : PinBreak params ⊕'
      Model.Pinned Spend.pos Spend.note
        ((createdBefore txs txs[t].height).map CreatedNote.note)
        (nonzeroSpendsUpTo txs t)[i] :=
    pinSpend valid ht (nonzeroSpendsUpTo txs t)[i] (List.getElem_mem _)
  match pinned with
  | .inl c => .inl (.pin c)
  | .inr a => .inr a

/-- **Balance-subset for the Ironwood pool under the IronwoodJoinSplit, or a break.** Take a
valid ledger and a transaction `t` of it. *Either* the spends of nonzero value that the
transactions of index at most `t` make are among the positioned notes that the pool held
before the block of transaction `t`, without repeats, *or* the ledger computes a pinning
break, or two sets of keys for one address. -/
def balanceSubsetOrBreak {activation : ℕ} {txs : List (Tx params)}
    (valid : Valid activation txs) {t : ℕ} (ht : t < txs.length)
  : BalanceBreak params ⊕'
      ((↑((nonzeroSpendsUpTo txs t).map fun r => (⟨r.pos, r.note⟩ : Model.Positioned Note))
          : Multiset (Model.Positioned Note))
        ≤ ↑(Model.positioned ((createdBefore txs txs[t].height).map CreatedNote.note))) :=
  Model.balanceSubsetOrBreak Spend.pos Spend.note (nonzeroSpendsUpTo txs t)
    ((createdBefore txs txs[t].height).map CreatedNote.note)
    (pinAt valid ht)
    (fun i₁ i₂ a₁ a₂ hne hpos =>
      have hnote : (nonzeroSpendsUpTo txs t)[i₁].note = (nonzeroSpendsUpTo txs t)[i₂].note :=
        Option.some.inj (a₁.symm.trans ((congrArg _ hpos).trans a₂))
      let nullifiers : KeyBindingBreak params ⊕'
          ((nonzeroSpendsUpTo txs t)[i₁].nf = (nonzeroSpendsUpTo txs t)[i₂].nf) :=
        nullifierEqOrBreak params (nonzeroSpendsUpTo txs t)[i₁].inst.sat
          (nonzeroSpendsUpTo txs t)[i₂].inst.sat (nonzeroSpendsUpTo txs t)[i₁].i
          (nonzeroSpendsUpTo txs t)[i₂].i hnote
      match nullifiers with
      | .inl c => .key c
      | .inr hnf => absurd hnf (nf_ne valid hne))

end PQZcash.Ledger.IronwoodPool
