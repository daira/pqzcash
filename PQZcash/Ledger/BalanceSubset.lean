/-
Copyright (c) 2026 Zcash Protocol Developers.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
-/
module

public import Mathlib.Data.List.FinRange
public import Mathlib.Data.List.Perm.Subperm
public import Mathlib.Data.Multiset.Defs
public import PQZcash.Ledger.Effects
import Mathlib.Data.List.Nodup
import Mathlib.Data.List.ProdSigma
import Mathlib.Data.Multiset.MapFold

/-!
# Balance-subset, from pinned spends

Balance-subset is the inclusion that the non-negativity of a pool's annotated balance rests
on (`PQZcash/Ledger/Balance.lean`): the pool's spends are among its positioned created notes,
without repeats. The name is zcash/ironwood's.

This file defines it for a ledger, and reduces such an inclusion to two facts about the
spends, with no cryptography:

* each spend is *pinned*: the created note at the spend's position is the note that it
  spends;
* no two spends have one position.

Either fact may fail for a ledger, and the argument for a statement then has to compute a
break. So the reduction is a computable function, `balanceSubsetOrBreak`. It takes a function
that shows each spend pinned or returns a break, and a function that returns a break from two
pinned spends at one position. It returns the inclusion or a break.

Spends are records in a list, each with its position and the note that it spends. A record
is whatever a statement's argument needs of a spend, such as the instance and the input.
-/

@[expose] public section

namespace PQZcash.Ledger

open PQZcash.Ledger.Model PQZcash.Ledger.Effects

/-! ## The condition

The condition is zcash/ironwood's Balance-subset, with blocks where that has transactions. A
note of value zero is left out because a statement need not tie it to the pool's tree.

The condition is stated as an inclusion of multisets. The positioned outputs do not repeat,
since each position occurs once (`nodup_positioned`). So the inclusion says that each spend is
among them, and that the spends do not repeat. A repeat among the spends is a double spend.

The inclusion is of positioned notes. So it says where each spent note was created: at the
spend's own position, in an earlier block. That is what consensus allows, except for the two
Sprout JoinSplit statements, which could also spend a note of their own transaction
(`PQZcash/Ledger/Effects.lean`, "What is not modelled"). An argument for Spendability needs
the condition to be exact, since it claims that spends can occur.

Balance-subset is where the main security arguments are. For each statement, a spend that is
not among the positioned outputs has to compute a break, and of what kind depends on the
statement's proof system and on when it was accepted. The reduction below takes the inclusion
to two facts about the spends. The reductions for each statement are not here. -/

/-- **Balance-subset** for a pool. For each transaction, the spends of nonzero value that the
ledger makes from the pool, up to and including that transaction, are among the positioned
outputs of the blocks before the transaction's block, without repeats. It is a condition on
the annotated ledger: the notes and their values are those of the annotations, and so is each
spend's position. -/
def BalanceSubset {N NF : Type} (value : N → ℕ) (ledger : TxLedger N NF) (p : ShieldedPool)
  : Prop :=
  ∀ (i : ℕ) (hi : i < ledger.length),
    nonZeroSpends value ledger p (i+1)
      ≤ ↑(positionedOutputs (blocksBefore ledger ledger[i].height) p)

namespace BalanceSubset

/-! ## The reduction from pinned spends -/

variable {S N B : Type}

/-- Notes read off a list at indices that do not repeat are among the list's notes, with
multiplicity. -/
theorem coe_map_le_of_injective {records : List S} {note : S → N} {created : List N}
    (g : Fin records.length → Fin created.length) (hg : Function.Injective g)
    (h : ∀ i, created[g i] = note records[i])
  : (↑(records.map note) : Multiset N) ≤ ↑created := by
  have hspent : records.map note = ((List.finRange records.length).map g).map created.get := by
    apply List.ext_get
    · simp
    · intro n h₁ h₂
      simpa using (h ⟨n, by simpa using h₁⟩).symm
  have hsub : ((List.finRange records.length).map g).Subperm (List.finRange created.length) :=
    List.subperm_of_subset (List.Nodup.map hg (List.nodup_finRange _)) fun _ _ =>
      List.mem_finRange _
  have hle := Multiset.map_le_map (f := created.get) (Multiset.coe_le.mpr hsub)
  rw [Multiset.map_coe, Multiset.map_coe, List.map_get_finRange, ← hspent] at hle
  exact hle

/-- A spend is pinned: the created note at the spend's position is the note that it
spends. -/
def Pinned (pos : S → ℕ) (note : S → N) (created : List N) (r : S) : Prop :=
  created[pos r]? = some (note r)

/-- Pinned spends at positions that do not repeat are among the positioned created notes,
without repeats. -/
theorem coe_map_positioned_le {pos : S → ℕ} {note : S → N} {records : List S}
    {created : List N} (pins : ∀ i : Fin records.length, Pinned pos note created records[i])
    (hinj : Function.Injective fun i : Fin records.length => pos records[i])
  : (↑(records.map fun r => (⟨pos r, note r⟩ : Positioned N)) : Multiset (Positioned N))
      ≤ ↑(positioned created) := by
  have hlt : ∀ i : Fin records.length, pos records[i] < (positioned created).length := by
    intro i
    obtain ⟨h, _⟩ := List.getElem?_eq_some_iff.mp (pins i)
    rw [length_positioned]
    exact h
  refine coe_map_le_of_injective (fun i => ⟨pos records[i], hlt i⟩)
    (fun _ _ h => hinj (Fin.mk.inj h)) fun i => ?_
  obtain ⟨_, hget⟩ := List.getElem?_eq_some_iff.mp (pins i)
  simpa [getElem_positioned] using hget

/-- Gather the results for every index, or return the first break. -/
def collect : {n : ℕ} → {p : Fin n → Prop} → (∀ i, B ⊕' p i) → B ⊕' (∀ i, p i)
  | 0, _, _ => .inr fun i => i.elim0
  | _ + 1, _, f =>
      match f 0, collect fun i => f i.succ with
      | .inl b, _ => .inl b
      | .inr _, .inl b => .inl b
      | .inr a, .inr g => .inr (Fin.cases a g)

/-- A repeat among a function's values: two different indices that the function sends to one
value. It is a fact about a list, which a search finds, and it is not a break. So it is not
called a collision, which in this package is always a break. -/
structure Repeat {n : ℕ} {α : Type} (g : Fin n → α) where
  /-- The first index. -/
  index₁ : Fin n
  /-- The second index. -/
  index₂ : Fin n
  /-- The indices differ. -/
  ne : index₁ ≠ index₂
  /-- The function has one value at both. -/
  eq : g index₁ = g index₂

/-- A repeat among a function's values, if there is one. -/
def findRepeat {n : ℕ} {α : Type} [DecidableEq α] (g : Fin n → α) : Option (Repeat g) :=
  (List.finRange n ×ˢ List.finRange n).findSome? fun (i₁, i₂) =>
    if h : i₁ ≠ i₂ ∧ g i₁ = g i₂ then some ⟨i₁, i₂, h.left, h.right⟩ else none

/-- A function with no repeat is injective. -/
theorem injective_of_findRepeat_eq_none {n : ℕ} {α : Type} [DecidableEq α] {g : Fin n → α}
    (h : findRepeat g = none)
  : Function.Injective g := by
  intro i₁ i₂ heq
  by_contra hne
  have := List.findSome?_eq_none_iff.mp h (i₁, i₂) (by simp)
  simp [hne, heq] at this

/-- **Balance-subset, or a break.** The spends are a list of records, each with its position
and the note that it spends. Take a function that shows each record pinned or returns a
break, and a function that returns a break from two pinned records at one position. Then
either:

* the positioned spends are among the positioned created notes, without repeats; or
* one of the two functions returns a break. -/
def balanceSubsetOrBreak (pos : S → ℕ) (note : S → N) (records : List S) (created : List N)
    (pin : ∀ i : Fin records.length, B ⊕' Pinned pos note created records[i])
    (repeated : ∀ i₁ i₂ : Fin records.length, Pinned pos note created records[i₁] →
      Pinned pos note created records[i₂] → i₁ ≠ i₂ →
      pos records[i₁] = pos records[i₂] → B)
  : B ⊕' ((↑(records.map fun r => (⟨pos r, note r⟩ : Positioned N)) : Multiset (Positioned N))
      ≤ ↑(positioned created)) :=
  match collect pin with
  | .inl b => .inl b
  | .inr pins =>
      let posAt : Fin records.length → ℕ := fun i => pos records[i]
      match h : findRepeat posAt with
      | some c => .inl (repeated c.index₁ c.index₂ (pins c.index₁) (pins c.index₂) c.ne c.eq)
      | none => .inr (coe_map_positioned_le pins (injective_of_findRepeat_eq_none h))

end BalanceSubset

end PQZcash.Ledger
