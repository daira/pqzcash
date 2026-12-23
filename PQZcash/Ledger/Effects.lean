/-
Copyright (c) 2026 Zcash Protocol Developers.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
-/
module

public import Mathlib.Data.Multiset.Defs
public import PQZcash.Ledger.Model

/-!
# Effects: the notes that a ledger creates and spends, at their positions

The effects of a ledger are read off its witnesses, as in `Zcash/Security/Ledger/Effects.lean`
of zcash/ironwood. A description creates the notes of its outputs in its statement's output
pool, and spends the notes of its spends from its statement's input pool. The notes are those
of the annotation.

## Positions

A created note's position is its index among the notes that the ledger creates in the pool.
That is its leaf index in the pool's note commitment tree. A spend's position is the one that
its witness gives: the position of its path in the tree at its anchor. A spend is of a created
note when the two are one positioned note, which is the equality of two positions and of two
notes.

## Blocks

Consensus requires a spend's anchor to be the pool's tree at the end of an earlier block. So
the notes that a transaction is allowed to spend are the positioned outputs of the blocks
before its own (`blocksBefore`). A note that another transaction of the same block created is
not among them.

## What is not modelled

Before NU7, a Sprout JoinSplit could also spend a note that an earlier JoinSplit of its own
transaction created. Its anchor is then an interstitial treestate: the tree at the end of an
earlier block, with the commitments of some of the transaction's earlier JoinSplits appended.
A position in that tree is not a position in the chain's tree. This model does not have
interstitial treestates, so a ledger with such a spend is outside it. That concerns the two
Sprout JoinSplit statements only. The statements of the interim protocol do not use
interstitial treestates.

The declarations here are in the namespace `PQZcash.Ledger.Effects`. The exceptions are the
functions that are called by dot notation on a bundle or a transaction, such as
`Bundle.spends`. Those are in the namespace of their type, under `PQZcash.Ledger.Model`.
-/

@[expose] public section

namespace PQZcash.Ledger.Effects

open PQZcash.Ledger.Model

variable {N NF : Type}

/-! ## Spends -/

/-- The spends that a bundle makes from a pool: the notes, each at the position that its
witness gives. -/
def _root_.PQZcash.Ledger.Model.Bundle.spends (b : Bundle N NF) (p : ShieldedPool)
  : List (Positioned N) :=
  b.descriptions.flatMap fun d => if d.statement.inputPool = some p then d.spends else []

/-- The spends that a transaction makes from a pool. -/
def _root_.PQZcash.Ledger.Model.Tx.spends (tx : Tx N NF) (p : ShieldedPool) : List (Positioned N) :=
  tx.bundles.flatMap fun b => b.spends p

/-- The spends that a ledger makes from a pool, in order, as its annotations have them. -/
def spends (ledger : TxLedger N NF) (p : ShieldedPool) : List (Positioned N) :=
  ledger.flatMap fun tx => tx.spends p

/-- The notes that a bundle spends from a pool. -/
def _root_.PQZcash.Ledger.Model.Bundle.spentNotes (b : Bundle N NF) (p : ShieldedPool) : List N :=
  (b.spends p).map Positioned.note

/-- The notes that a transaction spends from a pool. -/
def _root_.PQZcash.Ledger.Model.Tx.spentNotes (tx : Tx N NF) (p : ShieldedPool) : List N :=
  tx.bundles.flatMap fun b => b.spentNotes p

/-- The notes that a ledger spends from a pool, in order. -/
def spentNotes (ledger : TxLedger N NF) (p : ShieldedPool) : List N :=
  ledger.flatMap fun tx => tx.spentNotes p

/-- The notes that a ledger spends are the notes of its spends. -/
theorem spentNotes_eq_map (ledger : TxLedger N NF) (p : ShieldedPool)
  : spentNotes ledger p = (spends ledger p).map Positioned.note := by
  simp [spentNotes, spends, Tx.spentNotes, Tx.spends, Bundle.spentNotes, List.map_flatMap]

/-! ## Outputs -/

/-- The notes that a bundle creates in a pool. -/
def _root_.PQZcash.Ledger.Model.Bundle.createdNotes (b : Bundle N NF) (p : ShieldedPool) : List N :=
  b.descriptions.flatMap fun d => if d.statement.outputPool = some p then d.outputs else []

/-- The notes that a transaction creates in a pool. -/
def _root_.PQZcash.Ledger.Model.Tx.createdNotes (tx : Tx N NF) (p : ShieldedPool) : List N :=
  tx.bundles.flatMap fun b => b.createdNotes p

/-- The notes that a ledger creates in a pool, in order, as its annotations have them. -/
def createdNotes (ledger : TxLedger N NF) (p : ShieldedPool) : List N :=
  ledger.flatMap fun tx => tx.createdNotes p

/-- The notes of a list, each at its position in the list. -/
def positioned (l : List N) : List (Positioned N) := l.zipIdx.map fun p => ⟨p.2, p.1⟩

/-- A list has as many positioned notes as notes. -/
theorem length_positioned (l : List N) : (positioned l).length = l.length := by
  simp [positioned]

/-- The positioned note at a position is the list's note there, at that position. -/
theorem getElem_positioned (l : List N) (k : ℕ) (h : k < (positioned l).length)
  : (positioned l)[k] = ⟨k, l[k]'(by simpa [length_positioned] using h)⟩ := by
  simp [positioned]

/-- Forgetting the positions gives the list back. -/
theorem map_note_positioned (l : List N) : (positioned l).map Positioned.note = l := by
  simp [positioned, List.map_map, Function.comp_def]

/-- The positioned notes of a list do not repeat, since each position occurs once. -/
theorem nodup_positioned (l : List N) : (positioned l).Nodup := by
  rw [List.Nodup, List.pairwise_iff_getElem]
  intro i j hi hj hlt heq
  rw [getElem_positioned, getElem_positioned] at heq
  exact absurd (congrArg Positioned.pos heq) (Nat.ne_of_lt hlt)

/-- A note at a position is among a list's positioned notes exactly when the list has the note
at that position. -/
theorem mem_positioned_iff (l : List N) (k : ℕ) (n : N)
  : (⟨k, n⟩ : Positioned N) ∈ positioned l ↔ l[k]? = some n := by
  simp [positioned, List.mem_map, List.mk_mem_zipIdx_iff_getElem?]

/-- The positioned outputs of a ledger in a pool: each created note at its leaf index. -/
def positionedOutputs (ledger : TxLedger N NF) (p : ShieldedPool) : List (Positioned N) :=
  positioned (createdNotes ledger p)

/-! ## Blocks -/

/-- The transactions of the blocks before height `h`: the longest prefix of the ledger in
which every transaction has a height below `h`. -/
def blocksBefore (ledger : TxLedger N NF) (h : ℕ) : TxLedger N NF :=
  ledger.takeWhile fun tx => tx.height < h

/-- The longest prefix on which a test holds ends before an element at which it fails. -/
theorem takeWhile_prefix_take {α : Type} (q : α → Bool)
  : ∀ (l : List α) (i : ℕ) (hi : i < l.length), q l[i] = false → l.takeWhile q <+: l.take i
  | [], _, hi, _ => absurd hi (by simp)
  | a :: l, 0, _, h => by
      have ha : q a = false := by simpa using h
      simp [ha]
  | a :: l, i+1, hi, h => by
      rw [List.take_succ_cons, List.takeWhile_cons]
      by_cases ha : q a
      · rw [ite_eq_left ha]
        exact List.cons_prefix_cons.mpr
          ⟨rfl, takeWhile_prefix_take q l i (by simpa using hi) (by simpa using h)⟩
      · rw [ite_eq_right ha]
        exact List.nil_prefix

/-- The longest prefix on which a test holds is a prefix of the one for a weaker test. -/
theorem takeWhile_prefix_takeWhile {α : Type} {p q : α → Bool} (h : ∀ a, p a → q a)
  : ∀ l : List α, l.takeWhile p <+: l.takeWhile q
  | [] => List.prefix_rfl
  | a :: l => by
      rw [List.takeWhile_cons, List.takeWhile_cons]
      by_cases ha : p a
      · rw [ite_eq_left ha, ite_eq_left (h a ha)]
        exact List.cons_prefix_cons.mpr ⟨rfl, takeWhile_prefix_takeWhile h l⟩
      · rw [ite_eq_right ha]
        exact List.nil_prefix

/-- The transactions of the blocks before a transaction's block come before the
transaction. -/
theorem blocksBefore_prefix_take (ledger : TxLedger N NF) {i : ℕ} (hi : i < ledger.length)
  : blocksBefore ledger ledger[i].height <+: ledger.take i :=
  takeWhile_prefix_take _ ledger i hi (by simp)

/-! ## The spends of nonzero value -/

/-- The spends of nonzero value that the first `i` transactions make from a pool, as a
multiset of positioned notes. The values are those of the annotated notes. A note of value
zero is left out, because a statement need not tie it to the pool's tree. It is a multiset so
that a double spend is counted twice. -/
def nonZeroSpends (value : N → ℕ) (ledger : TxLedger N NF) (p : ShieldedPool) (i : ℕ)
  : Multiset (Positioned N) :=
  ↑((spends (ledger.take i) p).filter fun s => value s.note ≠ 0)

end PQZcash.Ledger.Effects
