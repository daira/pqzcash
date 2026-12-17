/-
Copyright (c) 2026 Post-Quantum Zcash Contributors.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
-/
module

public import Mathlib.Data.List.FinRange
public import Mathlib.Data.List.Perm.Subperm
public import Mathlib.Data.Multiset.Defs
import Mathlib.Data.List.Nodup
import Mathlib.Data.List.ProdSigma
import Mathlib.Data.Multiset.MapFold

/-!
# Balance-subset, from pinned spends

`PQZcash.Ledger.MultiPool.shieldedBalance_nonneg` needs a pool's spends to be *covered*: the notes
spent are among the notes created earlier, counted with multiplicity. The Ironwood formalization
calls this conclusion Balance-subset. This file reduces
covering to two facts about the spends, with no cryptography:

* each spend is *pinned*: it is the same note as one particular created note, given by its
  index in the list of created notes;
* no two spends are pinned to the same index.

Either fact may fail for a ledger, and then the argument for a statement computes a break.
So the reduction is a computable function, `balanceSubsetOrBreak`. It takes a function that pins
each spend or returns a break, and a function that returns a break from two spends pinned to
one index. It returns a break or the covering.

Spends are indexed by their position in the list, and not by their note: a note may be
created twice, and then it may be spent twice, pinned to two indices.
-/

@[expose] public section

namespace PQZcash.Ledger.MultiPool

variable {N B : Type}

/-- Notes read off a list at indices that do not repeat are among the list's notes, with
multiplicity. -/
theorem coe_le_of_injective {spent created : List N}
    (g : Fin spent.length → Fin created.length) (hg : Function.Injective g)
    (h : ∀ i, created[g i] = spent[i])
  : (↑spent : Multiset N) ≤ ↑created := by
  have hspent : spent = ((List.finRange spent.length).map g).map created.get := by
    apply List.ext_get
    · simp
    · intro n h₁ h₂
      simpa using (h ⟨n, h₁⟩).symm
  have hsub : ((List.finRange spent.length).map g).Subperm (List.finRange created.length) :=
    List.subperm_of_subset (List.Nodup.map hg (List.nodup_finRange _)) fun _ _ =>
      List.mem_finRange _
  have hle := Multiset.map_le_map (f := created.get) (Multiset.coe_le.mpr hsub)
  rw [Multiset.map_coe, Multiset.map_coe, List.map_get_finRange, ← hspent] at hle
  exact hle

/-- A spend that is pinned: an index of a created note that is the note spent. -/
abbrev Pinned (spent created : List N) (i : Fin spent.length) : Type :=
  { j : Fin created.length // created[j] = spent[i] }

/-- Gather the results for every index, or return the first break. -/
def collect : {n : ℕ} → {α : Fin n → Type} → (∀ i, B ⊕ α i) → B ⊕ (∀ i, α i)
  | 0, _, _ => .inr fun i => i.elim0
  | _ + 1, _, f =>
      match f 0, collect fun i => f i.succ with
      | .inl b, _ => .inl b
      | .inr _, .inl b => .inl b
      | .inr a, .inr g => .inr (Fin.cases a g)

/-- Two different indices that a function sends to one value, if there are any. -/
def findClash {n m : ℕ} (g : Fin n → Fin m)
  : Option { p : Fin n × Fin n // p.1 ≠ p.2 ∧ g p.1 = g p.2 } :=
  (List.finRange n ×ˢ List.finRange n).findSome? fun p =>
    if h : p.1 ≠ p.2 ∧ g p.1 = g p.2 then some ⟨p, h⟩ else none

/-- A function with no clash is injective. -/
theorem injective_of_findClash_eq_none {n m : ℕ} {g : Fin n → Fin m}
    (h : findClash g = none)
  : Function.Injective g := by
  intro i i' hii'
  by_contra hne
  have := List.findSome?_eq_none_iff.mp h (i, i') (by simp)
  simp [hne, hii'] at this

/-- **Balance-subset, or a break.** Given a function that pins each spend or returns a break, and
a function that returns a break from two spends pinned to one created note, return a break
or the fact that the spends are among the created notes, with multiplicity. -/
def balanceSubsetOrBreak (spent created : List N)
    (pin : ∀ i : Fin spent.length, B ⊕ Pinned spent created i)
    (clash : ∀ (i i' : Fin spent.length) (a : Pinned spent created i)
      (a' : Pinned spent created i'), i ≠ i' → a.1 = a'.1 → B)
  : B ⊕' ((↑spent : Multiset N) ≤ ↑created) :=
  match collect pin with
  | .inl b => .inl b
  | .inr pins =>
      match h : findClash fun i => (pins i).1 with
      | some ⟨(i, i'), hne, heq⟩ => .inl (clash i i' (pins i) (pins i') hne heq)
      | none =>
          .inr (coe_le_of_injective (fun i => (pins i).1) (injective_of_findClash_eq_none h)
            fun i => (pins i).2)

end PQZcash.Ledger.MultiPool
