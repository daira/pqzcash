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

A ledger of the descriptions that create notes in the Ironwood pool or spend from it, from
the pool's start. Each is an instance of the IronwoodJoinSplit statement, annotated with a
witness that satisfies the statement, or an Action, or a description of another statement. What
the model has of the last two is taken as given.

A spend from the pool is of one of two kinds: an input of an instance of the IronwoodJoinSplit
statement, or an Action's spend. The model does not have any spend from the pool by another
statement.

Take such a ledger and one of its transactions `t`. Suppose that the ledger is valid by consensus,
and that its Actions' spends have Balance-subset. Then either:

* the spends of nonzero value, of both kinds, that the transactions of index at most `t` make
  are among the positioned notes that the pool held before the block of transaction `t`,
  without repeats; or
* the ledger computes a break.

This is `balanceSubsetOrBreak`. So Balance-subset for the Actions' spends is a hypothesis, and
the result is Balance-subset for the spends of both kinds together, or a break.

The conclusion is an inclusion of multisets, with the shape of `BalanceSubset` in
`PQZcash/Ledger/BalanceSubset.lean`. The pool's positioned notes do not repeat, since each position
occurs once. So the inclusion says that each spend is among them, and that the spends do not
repeat: no positioned note is spent twice.

The ledger here is the pool's own. This file does not relate it to the ledger of
`PQZcash/Ledger/Model.lean`.

## The model

A transaction has the height of its block and a list of descriptions. A description is one of
three things.

* An instance of the IronwoodJoinSplit statement, which spends two notes and creates two.
* An Action, of which the model has its spend and the note that it creates.
* A description of another statement, of which the model has only the notes that it creates in
  the pool.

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
* The nullifiers that the spends reveal are all different. The pool has one nullifier set, for
  the Actions' spends and the instances'.

## What is taken as given

The notes that an Action or a description of another statement creates are annotations, as
an instance's witness is. Each has the x-coordinate of its commitment, and records how it was
made. Nothing is assumed of them here beyond that.

An Action's spend is an annotation too: what the Action's witness held for it, with three
conditions of the Action statement (`ActionSpend`).

Balance-subset for the Actions' spends is taken as given (`ActionsBalanceSubset`). It says
that each Action's spend of nonzero value is the pool's note at its position, and that no two
of them are at one position. It corresponds to zcash/ironwood's Balance-subset, which is about
a ledger of Actions. Here it is a hypothesis, and this package does not relate it to that
result.

## The breaks

A spend by an instance that is not pinned computes a `PinBreak`. Two spends of one note have
two nullifiers only if their nullifier keys differ, and then there are two sets of keys for the
note's address.

* If both spends are by instances, each set is derived from a spending key. That is a
  `KeyBindingBreak`.
* If one is an Action's spend, only the instance's set is derived from a spending key. That is
  an `ActionKeyBindingBreak`. It is what this file computes from a spend, by the
  IronwoodJoinSplit, of a note that an Action has spent.
* If both are Actions' spends, there is no break: what is taken as given excludes it.

What is expected to bound each break is said where it is defined, in
`PQZcash/Vocabulary/IronwoodJoinSplit.lean`. No bound is proved.

## What the model does not enforce

The design of the IronwoodJoinSplit assumes that Actions do not add to the pool once the
interim protocol is activated. The model does not enforce that.
-/

@[expose] public section

namespace PQZcash.Ledger.IronwoodPool
open PQZcash.Statements.IronwoodJoinSplit
open PQZcash.Vocabulary.RehashedTree PQZcash.Vocabulary.IronwoodJoinSplit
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

/-- A spend from the pool: an input of an instance of the IronwoodJoinSplit statement, or an
Action's spend. -/
inductive Spend (params : JoinSplitParams) where
  /-- Input `i` of an instance. -/
  | joinSplit (inst : Instance params) (i : Fin 2)
  /-- An Action's spend. -/
  | action (a : ActionSpend params)

/-- The note that a spend spends, as its witness has it. -/
def Spend.note : Spend params → Note
  | .joinSplit inst i => spentNote params inst.aux inst.d i
  | .action a => a.note

/-- The position that a spend's witness gives for its note. -/
def Spend.pos : Spend params → ℕ
  | .joinSplit inst i => inst.aux.pos[i].val
  | .action a => a.pos

/-- The nullifier that a spend reveals. -/
def Spend.nf : Spend params → Fp
  | .joinSplit inst i => inst.pub.nfOld[i]
  | .action a => a.nf

/-- The value of the note that a spend spends, as its witness has it. -/
def Spend.value : Spend params → ℕ
  | .joinSplit inst i => inst.aux.vOld[i]
  | .action a => a.note.v

/-- The Action's spend, if a spend is one. -/
def Spend.action? : Spend params → Option (ActionSpend params)
  | .joinSplit _ _ => none
  | .action a => some a

/-- An instance's two spends, in order. -/
def Instance.spends (inst : Instance params) : List (Spend params) :=
  [.joinSplit inst 0, .joinSplit inst 1]

/-- A description, as far as this pool's model has it: an instance of the IronwoodJoinSplit
statement, an Action, or a description of another statement. -/
inductive Description (params : JoinSplitParams) where
  /-- An instance of the IronwoodJoinSplit statement. -/
  | joinSplit (inst : Instance params)
  /-- An Action, by its spend and the note that it creates. Both are taken as given. -/
  | action (spend : ActionSpend params) (output : CreatedNote params)
  /-- A description of another statement, by the notes that it creates in the pool. They are
  taken as given. -/
  | other (outputs : List (CreatedNote params))

/-- The notes that a description creates in the pool, in order. -/
def Description.outputs : Description params → List (CreatedNote params)
  | .joinSplit inst => inst.outputs
  | .action _ output => [output]
  | .other outputs => outputs

/-- The spends that a description makes from the pool, in order. The model does not have any
spend from the pool by another statement. -/
def Description.spends : Description params → List (Spend params)
  | .joinSplit inst => inst.spends
  | .action spend _ => [.action spend]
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

/-- The Actions' spends of nonzero value that the transactions of index at most `t` make, in
order. -/
def actionSpendsUpTo (txs : List (Tx params)) (t : ℕ) : List (ActionSpend params) :=
  (nonzeroSpendsUpTo txs t).filterMap Spend.action?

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
  /-- The nullifiers that the spends reveal are all different. The pool has one nullifier set,
  for the Actions' spends and the instances'. -/
  nullifiers_nodup
    : ((txs.flatMap fun tx => tx.descriptions.flatMap Description.spends).map Spend.nf).Nodup

/-- **Balance-subset for the Actions' spends**, which is taken as given. For each transaction
`t`, the Actions' spends of nonzero value that the transactions of index at most `t` make are
among the positioned notes that the pool held before the block of transaction `t`, without
repeats. -/
def ActionsBalanceSubset (txs : List (Tx params)) : Prop :=
  ∀ (t : ℕ) (ht : t < txs.length),
    (↑((actionSpendsUpTo txs t).map fun a => (⟨a.pos, a.note⟩ : Model.Positioned Note))
        : Multiset (Model.Positioned Note))
      ≤ ↑(Effects.positioned ((createdBefore txs txs[t].height).map CreatedNote.note))

/-- The notes created before a height begin with those created before a lower one. -/
theorem createdBefore_eq_append (txs : List (Tx params)) {h₁ h₂ : ℕ} (hle : h₁ ≤ h₂)
  : ∃ rest, createdBefore txs h₂ = createdBefore txs h₁ ++ rest := by
  obtain ⟨rest, hrest⟩ : blocksBefore txs h₁ <+: blocksBefore txs h₂ :=
    Effects.takeWhile_prefix_takeWhile
      (fun _ hlt => decide_eq_true (Nat.lt_of_lt_of_le (of_decide_eq_true hlt) hle)) txs
  refine ⟨rest.flatMap fun tx => tx.descriptions.flatMap Description.outputs, ?_⟩
  simp only [createdBefore]
  rw [← List.flatMap_append, hrest]

/-- Every spend that an instance in the transactions of index at most `t` makes has an anchor:
the root of the pool's tree before some height that is not above the height of transaction
`t`. This is where the rule on heights is used. -/
theorem exists_anchor {activation : ℕ} {txs : List (Tx params)} (valid : Valid activation txs)
    {t : ℕ} (ht : t < txs.length) {inst : Instance params} {i : Fin 2}
    (hr : .joinSplit inst i ∈ spendsUpTo txs t)
  : ∃ h, h ≤ txs[t].height ∧ rootBefore txs h = some inst.pub.rtRehashed := by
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
  | action spend output => simp [Description.spends] at hrdesc
  | joinSplit inst₂ =>
      have hrw : inst = inst₂ := by
        simp only [Description.spends, Instance.spends, List.mem_cons, List.not_mem_nil,
          or_false, Spend.joinSplit.injEq] at hrdesc
        rcases hrdesc with ⟨rfl, _⟩ | ⟨rfl, _⟩ <;> rfl
      obtain ⟨h, _, hh, hroot⟩ :=
        valid.anchored u hu'.2 inst₂ (by simpa [List.getElem_take] using hdesc)
      exact ⟨h, Nat.le_trans hh hmono, hrw ▸ hroot⟩

/-- A balance-subset break: what a ledger computes when its spends are not among its
positioned notes. -/
inductive BalanceBreak (params : JoinSplitParams) where
  /-- A spend that is not pinned. -/
  | pin (c : PinBreak params)
  /-- Two spends of one note by the IronwoodJoinSplit, with two nullifiers. -/
  | key (c : KeyBindingBreak params)
  /-- An Action's spend and an IronwoodJoinSplit's spend of one note, with two nullifiers. -/
  | actionKey (c : ActionKeyBindingBreak params)

/-- A spend of nonzero value is pinned among the notes created before the block of transaction
`t`, or computes a pinning break. An Action's spend is pinned by what is taken as given. For
an instance's spend, the reduction takes the least height before which the pool's tree has the
spend's anchor as its root. The notes created before that height begin those created before
the block of transaction `t`, so a position among the former is one among the latter. -/
def pinSpend {activation : ℕ} {txs : List (Tx params)} (valid : Valid activation txs)
    (hactions : ActionsBalanceSubset txs) {t : ℕ} (ht : t < txs.length)
  : (r : Spend params) → r ∈ nonzeroSpendsUpTo txs t →
      PinBreak params ⊕'
        BalanceSubset.Pinned Spend.pos Spend.note
          ((createdBefore txs txs[t].height).map CreatedNote.note) r
  | .action a, hr =>
      .inr (by
        have hmem : a ∈ actionSpendsUpTo txs t := List.mem_filterMap.mpr ⟨_, hr, rfl⟩
        have hpos : (⟨a.pos, a.note⟩ : Model.Positioned Note)
            ∈ Effects.positioned ((createdBefore txs txs[t].height).map CreatedNote.note) :=
          Multiset.mem_coe.mp (Multiset.mem_of_le (hactions t ht)
            (Multiset.mem_coe.mpr (List.mem_map.mpr ⟨a, hmem, rfl⟩)))
        exact (Effects.mem_positioned_iff _ _ _).mp hpos)
  | .joinSplit inst i, hr =>
      have hmem : Spend.joinSplit inst i ∈ spendsUpTo txs t
          ∧ (Spend.joinSplit inst i).value ≠ 0 := by
        simpa [nonzeroSpendsUpTo] using hr
      have hex := exists_anchor valid ht hmem.1
      let h := Nat.find hex
      have hh : h ≤ txs[t].height ∧ rootBefore txs h = some inst.pub.rtRehashed :=
        Nat.find_spec hex
      have hv : inst.aux.vOld[i] ≠ 0 := fun hzero => hmem.2 (by simp [Spend.value, hzero])
      match pinOrBreak params (createdBefore txs h) inst.sat i hv hh.2 with
      | .inl c => .inl c
      | .inr hpin =>
          .inr (by
            obtain ⟨rest, hrest⟩ := createdBefore_eq_append txs hh.1
            obtain ⟨hlt, _⟩ := List.getElem?_eq_some_iff.mp hpin
            show ((createdBefore txs txs[t].height).map CreatedNote.note)[inst.aux.pos[i].val]?
              = some (spentNote params inst.aux inst.d i)
            rw [hrest, List.map_append, List.getElem?_append_left hlt]
            exact hpin)

/-- In a valid ledger, two different spends of nonzero value reveal different nullifiers. -/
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

/-- Two Actions' spends at different indices of the list of spends of nonzero value are
different positioned notes. This is the second half of what is taken as given about Actions:
their spends do not repeat. The proof is stepped through in the body. -/
theorem action_positioned_ne {txs : List (Tx params)} (hactions : ActionsBalanceSubset txs)
    {t : ℕ} (ht : t < txs.length) {i₁ i₂ : Fin (nonzeroSpendsUpTo txs t).length} (hne : i₁ ≠ i₂)
    {a₁ a₂ : ActionSpend params} (h₁ : (nonzeroSpendsUpTo txs t)[i₁] = .action a₁)
    (h₂ : (nonzeroSpendsUpTo txs t)[i₂] = .action a₂)
  : (⟨a₁.pos, a₁.note⟩ : Model.Positioned Note) ≠ ⟨a₂.pos, a₂.note⟩ := by
  -- The Actions' positioned spends are among the pool's positioned notes, as multisets. The
  -- pool's positioned notes do not repeat, so the Actions' positioned spends do not either.
  have hnodup : ((actionSpendsUpTo txs t).map
      fun a => (⟨a.pos, a.note⟩ : Model.Positioned Note)).Nodup :=
    Multiset.coe_nodup.mp (Multiset.nodup_of_le (hactions t ht)
      (Multiset.coe_nodup.mpr (Effects.nodup_positioned _)))
  -- The Actions' spends are the list of all spends with the others filtered out. So "do not
  -- repeat" is a statement about the whole list: of two spends at indices `i < j`, if both are
  -- Actions' spends, then their positioned notes differ.
  rw [actionSpendsUpTo, List.map_filterMap, List.Nodup, List.pairwise_filterMap,
    List.pairwise_iff_getElem] at hnodup
  -- The two spends here are Actions' spends, and these are their positioned notes.
  have e₁ : ((nonzeroSpendsUpTo txs t)[i₁.val].action?).map
      (fun a => (⟨a.pos, a.note⟩ : Model.Positioned Note)) = some ⟨a₁.pos, a₁.note⟩ :=
    congrArg (fun r => (Spend.action? r).map _) h₁
  have e₂ : ((nonzeroSpendsUpTo txs t)[i₂.val].action?).map
      (fun a => (⟨a.pos, a.note⟩ : Model.Positioned Note)) = some ⟨a₂.pos, a₂.note⟩ :=
    congrArg (fun r => (Spend.action? r).map _) h₂
  -- Apply that to the two indices, in whichever order they come.
  rcases Nat.lt_or_gt_of_ne (Fin.val_ne_of_ne hne) with hlt | hgt
  · exact hnodup i₁ i₂ i₁.isLt i₂.isLt hlt _ e₁ _ e₂
  · exact (hnodup i₂ i₁ i₂.isLt i₁.isLt hgt _ e₂ _ e₁).symm

/-- Two different spends of one note, with different nullifiers, compute a break, unless both
are Actions' spends. Two spends by the IronwoodJoinSplit give two sets of derived keys. An
Action's spend and an IronwoodJoinSplit's give the Action's keys and a set of derived keys. -/
def repeatBreak (r₁ r₂ : Spend params) (hnote : r₁.note = r₂.note) (hnf : r₁.nf ≠ r₂.nf)
    (hactions : ∀ a₁ a₂, r₁ = .action a₁ → r₂ = .action a₂ → False)
  : BalanceBreak params :=
  match r₁, r₂, hnote, hnf, hactions with
  | .joinSplit inst₁ j₁, .joinSplit inst₂ j₂, hnote, hnf, _ =>
      match nullifierEqOrBreak params inst₁.sat inst₂.sat j₁ j₂ hnote with
      | .inl c => .key c
      | .inr h => absurd h hnf
  | .action a₁, .joinSplit inst₂ j₂, hnote, hnf, _ =>
      match actionNullifierEqOrBreak params a₁ inst₂.sat j₂ hnote with
      | .inl c => .actionKey c
      | .inr h => absurd h hnf
  | .joinSplit inst₁ j₁, .action a₂, hnote, hnf, _ =>
      match actionNullifierEqOrBreak params a₂ inst₁.sat j₁ hnote.symm with
      | .inl c => .actionKey c
      | .inr h => absurd h.symm hnf
  | .action a₁, .action a₂, _, _, hactions => (hactions a₁ a₂ rfl rfl).elim

/-- The spend at an index of the list of spends of nonzero value is pinned, or computes a
balance-subset break. -/
def pinAt {activation : ℕ} {txs : List (Tx params)} (valid : Valid activation txs)
    (hactions : ActionsBalanceSubset txs) {t : ℕ} (ht : t < txs.length)
    (i : Fin (nonzeroSpendsUpTo txs t).length)
  : BalanceBreak params ⊕'
      BalanceSubset.Pinned Spend.pos Spend.note
        ((createdBefore txs txs[t].height).map CreatedNote.note)
        (nonzeroSpendsUpTo txs t)[i] :=
  let pinned : PinBreak params ⊕'
      BalanceSubset.Pinned Spend.pos Spend.note
        ((createdBefore txs txs[t].height).map CreatedNote.note)
        (nonzeroSpendsUpTo txs t)[i] :=
    pinSpend valid hactions ht (nonzeroSpendsUpTo txs t)[i] (List.getElem_mem _)
  match pinned with
  | .inl c => .inl (.pin c)
  | .inr a => .inr a

/-- **Balance-subset for the Ironwood pool under the IronwoodJoinSplit, or a break.** Take a
ledger and one of its transactions `t`. Suppose that the ledger is valid, and that its
Actions' spends have Balance-subset. Then either:

* the spends of nonzero value that the transactions of index at most `t` make are among the
  positioned notes that the pool held before the block of transaction `t`, without repeats; or
* the ledger computes a pinning break, or two sets of keys for one address. -/
def balanceSubsetOrBreak {activation : ℕ} {txs : List (Tx params)}
    (valid : Valid activation txs) (hactions : ActionsBalanceSubset txs) {t : ℕ}
    (ht : t < txs.length)
  : BalanceBreak params ⊕'
      ((↑((nonzeroSpendsUpTo txs t).map fun r => (⟨r.pos, r.note⟩ : Model.Positioned Note))
          : Multiset (Model.Positioned Note))
        ≤ ↑(Effects.positioned ((createdBefore txs txs[t].height).map CreatedNote.note))) :=
  BalanceSubset.balanceSubsetOrBreak Spend.pos Spend.note (nonzeroSpendsUpTo txs t)
    ((createdBefore txs txs[t].height).map CreatedNote.note)
    (pinAt valid hactions ht)
    (fun i₁ i₂ p₁ p₂ hne hpos =>
      have hnote : (nonzeroSpendsUpTo txs t)[i₁].note = (nonzeroSpendsUpTo txs t)[i₂].note :=
        Option.some.inj (p₁.symm.trans ((congrArg _ hpos).trans p₂))
      repeatBreak (nonzeroSpendsUpTo txs t)[i₁] (nonzeroSpendsUpTo txs t)[i₂] hnote
        (nf_ne valid hne)
        (fun a₁ a₂ h₁ h₂ =>
          action_positioned_ne hactions ht hne h₁ h₂ (by
            have hp : a₁.pos = a₂.pos := by simpa [h₁, h₂, Spend.pos] using hpos
            have hn : a₁.note = a₂.note := by simpa [h₁, h₂, Spend.note] using hnote
            rw [hp, hn])))

end PQZcash.Ledger.IronwoodPool
