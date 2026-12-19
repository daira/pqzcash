/-
Copyright (c) 2026 Zcash Protocol Developers.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
-/
module

public import Mathlib.Algebra.BigOperators.Group.List.Basic
public import Mathlib.Algebra.BigOperators.Group.Multiset.Basic
public import Mathlib.Algebra.BigOperators.Intervals
public import PQZcash.Ledger.Effects
import Mathlib.Tactic.Linarith

/-!
# Multi-pool balance integrity

The ledger has a transparent pool and four shielded pools. *Balance integrity* after a
prefix of the ledger says three things: each shielded pool's balance is non-negative, the
transparent pool's balance is non-negative, and all the balances sum to the issuance so
far, less the value removed from circulation. It generalizes the two-pool property of
zcash/ironwood, which has one shielded pool.

The ledger is the witness-annotated one of `PQZcash/Ledger/Model.lean`. The notes that it
creates and spends are its effects, in `PQZcash/Ledger/Effects.lean`.

## Which balances

The transparent balance is the declared one, and consensus keeps it non-negative.

A shielded pool's balance is the *annotated* one: the values of the notes created in the
pool, less the values of the notes spent from it, where the values are those in the
annotations. The declared balances that the turnstiles keep non-negative are another
quantity. A spend of a counterfeit note of a closed pool leaves every declared balance as
it should be. In annotated balances it lowers the closed pool's balance by the note's value,
with no note created to match. That makes the balance negative at once if the pool has too
little left. Otherwise it does so only if enough of the pool's other notes are spent later.
So the clause for each pool is the one that such a spend can violate, though not necessarily
when it is made.

A stronger condition excludes such a spend when it is made: Balance-subset, under
[Non-negativity](#non-negativity). It implies the clause. It is not proved here. The
arguments for each statement have to establish it, and balance integrity needs conservation
as well.

## Value balances

A bundle declares a balance value for each shielded pool that it involves: the net value that
leaves that pool. A bundle's value pool delta is the sum of its balance values, and a
transaction balances when the net value that it adds to the transparent pool is the sum of its
bundles' deltas (`Tx.Balances`).

Balance integrity is about how much value each pool holds, and not about who holds it within
a pool. So one declared value for the transaction's transparent delta is enough. The value
that a transaction removes from circulation enters no pool, and so it changes the total.

## Issuance

Issuance is a function from a block height to the value issued in that block. Value removed
from circulation is subtracted from the total, and is not netted against issuance here.
Issuance is credited to the transparent pool at the transactions where the height goes up,
and the first transaction of the ledger counts as one. So each block's issuance is credited
once, and the issuance so far is that of the blocks so far (`sum_creditsFrom_none`).

## What is here

The definitions, and the two deterministic halves of the property. If every transaction
conserves value, then the balances sum to the issuance after every prefix
(`sum_balances_eq_issuance`). A transaction conserves value when each of its bundles does and
it balances (`Tx.conserves_of_bundles`). And if a pool has Balance-subset, its balance is
non-negative (`shieldedBalance_nonneg`). `balanceIntegrityAt_of_balanceSubset` puts them
together. That each statement conserves value, and that its spends have Balance-subset or
compute a break, are what the security arguments have to show, and they are not here.
-/

@[expose] public section

namespace PQZcash.Ledger.Model

variable {N NF : Type}

/-! ## Issuance -/

/-- The issuance credited at a transaction of height `h`, given the height of the transaction
before it, if there is one. It is the issuance of block `h` if `h` is the first height or is
above the previous one, and zero otherwise. -/
def credit (issuance : ℕ → ℕ) (prev : Option ℕ) (h : ℕ) : ℕ :=
  match prev with
  | none => issuance h
  | some k => if k < h then issuance h else 0

/-- The issuance credited at each transaction, from the list of heights and the height
before the first of them, if there is one. -/
def creditsFrom (issuance : ℕ → ℕ) : Option ℕ → List ℕ → List ℕ
  | _, [] => []
  | prev, h :: hs => credit issuance prev h :: creditsFrom issuance (some h) hs

/-- In a list of heights that step by zero or one, the last is at least the first. -/
theorem le_getLast_of_isChain
  : ∀ (k : ℕ) (hs : List ℕ),
    (k :: hs).IsChain (fun a b => b = a ∨ b = a+1) → k ≤ (k :: hs).getLast (by simp)
  | _, [], _ => by simp
  | k, h :: hs, hc => by
      have ih := le_getLast_of_isChain h hs (List.IsChain.of_cons hc)
      have hstep := List.IsChain.rel hc
      rw [List.getLast_cons_cons]
      omega

/-- After a transaction of height `k`, the credits for heights that step by zero or one sum
to the issuance of the blocks above `k`, up to the last height. -/
theorem sum_creditsFrom_some (issuance : ℕ → ℕ)
  : ∀ (k : ℕ) (hs : List ℕ),
    (k :: hs).IsChain (fun a b => b = a ∨ b = a+1) →
      (creditsFrom issuance (some k) hs).sum
        = ∑ h ∈ Finset.Ioc k ((k :: hs).getLast (by simp)), issuance h
  | _, [], _ => by simp [creditsFrom]
  | k, h :: hs, hc => by
      have hc' := List.IsChain.of_cons hc
      have ih := sum_creditsFrom_some issuance h hs hc'
      have hle := le_getLast_of_isChain h hs hc'
      rw [List.getLast_cons_cons, creditsFrom, List.sum_cons, ih]
      rcases List.IsChain.rel hc with rfl | rfl
      · simp [credit]
      · rw [← Finset.sum_Ioc_consecutive issuance (Nat.le_succ k) hle]
        simp [credit]

/-- **Each block's issuance is credited once.** For heights that step by zero or one, the
credits sum to the issuance of the blocks from the first height to the last. -/
theorem sum_creditsFrom_none (issuance : ℕ → ℕ) (h : ℕ) (hs : List ℕ)
    (hc : (h :: hs).IsChain fun a b => b = a ∨ b = a+1)
  : (creditsFrom issuance none (h :: hs)).sum
      = ∑ x ∈ Finset.Icc h ((h :: hs).getLast (by simp)), issuance x := by
  rw [creditsFrom, List.sum_cons, sum_creditsFrom_some issuance h hs hc,
    ← Finset.sum_Ioc_add_eq_sum_Icc (le_getLast_of_isChain h hs hc)]
  simp [credit, add_comm]

section Value

variable (value : N → ℕ)

/-- The net value that a bundle adds to a shielded pool, in annotated values. -/
def Bundle.shieldedDelta (b : Bundle N NF) (p : ShieldedPool) : ℤ :=
  (((b.createdNotes p).map value).sum : ℤ) - ((b.spentNotes p).map value).sum

/-- A bundle conserves value: for each shielded pool, the net value that it takes from the
pool, in annotated values, is the pool balance value that it declares. This is what the
argument for a bundle's statements has to establish. -/
def Bundle.Conserves (b : Bundle N NF) : Prop :=
  ∀ p : ShieldedPool, b.shieldedDelta value p = -b.poolBalance p

/-- A bundle's value pool delta: the net value that it adds to the transparent transaction
value pool, which is the sum of the pool balance values that it declares. -/
def Bundle.valuePoolDelta (b : Bundle N NF) : ℤ := (ShieldedPool.all.map b.poolBalance).sum

/-- The consensus rule that a transaction balances: the net value that it adds to the
transparent pool, and the value that it removes from circulation, sum to its bundles' value
pool deltas. -/
def Tx.Balances (tx : Tx N NF) : Prop :=
  tx.transparentDelta + tx.zip233Amount = (tx.bundles.map Bundle.valuePoolDelta).sum

/-- The net value that a transaction adds to a shielded pool, in annotated values. -/
def Tx.shieldedDelta (tx : Tx N NF) (p : ShieldedPool) : ℤ :=
  (((tx.createdNotes p).map value).sum : ℤ) - ((tx.spentNotes p).map value).sum

/-- A transaction conserves value: what it adds to the shielded pools and to the
transparent pool, and what it removes from circulation, sum to zero. -/
def Tx.Conserves (tx : Tx N NF) : Prop :=
  (ShieldedPool.all.map (tx.shieldedDelta value)).sum + tx.transparentDelta + tx.zip233Amount = 0

/-- What a list of bundles adds to a pool is the sum of what each adds. -/
theorem sum_shieldedDelta (L : List (Bundle N NF)) (p : ShieldedPool)
  : (((L.flatMap fun b => b.createdNotes p).map value).sum : ℤ)
      - ((L.flatMap fun b => b.spentNotes p).map value).sum
    = (L.map fun b => b.shieldedDelta value p).sum := by
  induction L with
  | nil => simp
  | cons b L ih =>
      simp only [List.flatMap_cons, List.map_append, List.sum_append, List.map_cons,
        List.sum_cons, Bundle.shieldedDelta] at ih ⊢
      push_cast
      linarith

/-- The pool balance values that conserving bundles declare cancel what the bundles add to
the pools. -/
theorem sum_deltas_add_valuePoolDeltas
  : ∀ (L : List (Bundle N NF)), (∀ b ∈ L, b.Conserves value) →
      (ShieldedPool.all.map fun p => (L.map fun b => b.shieldedDelta value p).sum).sum
        + (L.map Bundle.valuePoolDelta).sum = 0
  | [], _ => by simp [ShieldedPool.all]
  | b :: L, h => by
      have ih := sum_deltas_add_valuePoolDeltas L fun b' hb' => h b' (List.mem_cons_of_mem _ hb')
      have hb := h b List.mem_cons_self
      have h₁ := hb .sprout
      have h₂ := hb .sapling
      have h₃ := hb .orchard
      have h₄ := hb .ironwood
      simp only [ShieldedPool.all, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil,
        Bundle.valuePoolDelta] at ih ⊢
      linarith

/-- **A transaction conserves value when its bundles do and it balances.** -/
theorem Tx.conserves_of_bundles {tx : Tx N NF} (hb : ∀ b ∈ tx.bundles, b.Conserves value)
    (hbal : tx.Balances)
  : tx.Conserves value := by
  have h := sum_deltas_add_valuePoolDeltas value tx.bundles hb
  have hdelta : tx.shieldedDelta value
      = fun p => (tx.bundles.map fun b => b.shieldedDelta value p).sum :=
    funext fun p => sum_shieldedDelta value tx.bundles p
  rw [Tx.Conserves, add_assoc, hbal, hdelta]
  exact h

/-- The annotated balance of a shielded pool after the first `i` transactions. -/
def shieldedBalance (ledger : TxLedger N NF) (p : ShieldedPool) (i : ℕ) : ℤ :=
  ((ledger.take i).map fun tx => tx.shieldedDelta value p).sum

/-- The issuance credited at the first `i` transactions, where `issuance` gives the value
issued in each block. -/
def issuanceTotal (issuance : ℕ → ℕ) (ledger : TxLedger N NF) (i : ℕ) : ℤ :=
  ((creditsFrom issuance none (heights (ledger.take i))).sum : ℕ)

/-- The value that the first `i` transactions remove from circulation. -/
def removedTotal (ledger : TxLedger N NF) (i : ℕ) : ℤ :=
  (((ledger.take i).map fun tx => tx.zip233Amount).sum : ℕ)

/-- The balance of the transparent pool after the first `i` transactions: the issuance
credited so far, plus what the transactions added. -/
def transparentBalance (issuance : ℕ → ℕ) (ledger : TxLedger N NF) (i : ℕ) : ℤ :=
  issuanceTotal issuance ledger i + ((ledger.take i).map fun tx => tx.transparentDelta).sum

/-- **Multi-pool balance integrity** after the first `i` transactions. -/
structure BalanceIntegrityAt (issuance : ℕ → ℕ) (ledger : TxLedger N NF) (i : ℕ) : Prop where
  /-- Each shielded pool's annotated balance is non-negative. -/
  shielded_nonneg : ∀ p : ShieldedPool, 0 ≤ shieldedBalance value ledger p i
  /-- The transparent pool's balance is non-negative. -/
  transparent_nonneg : 0 ≤ transparentBalance issuance ledger i
  /-- The balances sum to the issuance so far, less the value removed from circulation. -/
  sum_eq : (ShieldedPool.all.map fun p => shieldedBalance value ledger p i).sum
    + transparentBalance issuance ledger i
      = issuanceTotal issuance ledger i - removedTotal ledger i

end Value

/-! ## The sum clause -/

/-- What a list of transactions adds to the pools sums to zero, when each of them conserves
value. -/
theorem sum_deltas_eq_zero (value : N → ℕ)
  : ∀ (L : List (Tx N NF)), (∀ tx ∈ L, tx.Conserves value) →
      (ShieldedPool.all.map fun p => (L.map fun tx => tx.shieldedDelta value p).sum).sum
        + (L.map fun tx => tx.transparentDelta).sum
        + ((L.map fun tx => tx.zip233Amount).sum : ℕ) = 0
  | [], _ => by simp [ShieldedPool.all]
  | tx :: L, h => by
      have ih := sum_deltas_eq_zero value L fun tx' htx' => h tx' (List.mem_cons_of_mem _ htx')
      have htx := h tx List.mem_cons_self
      simp only [Tx.Conserves, ShieldedPool.all, List.map_cons, List.map_nil, List.sum_cons,
        List.sum_nil] at htx ih ⊢
      push_cast
      linarith

/-- **The balances sum to the issuance, less what is removed.** If every transaction
conserves value, then after every prefix the shielded pools' annotated balances and the
transparent pool's balance sum to the issuance so far, less the value removed from
circulation. -/
theorem sum_balances_eq_issuance (value : N → ℕ) (issuance : ℕ → ℕ) {ledger : TxLedger N NF}
    (h : ∀ tx ∈ ledger, tx.Conserves value) (i : ℕ)
  : (ShieldedPool.all.map fun p => shieldedBalance value ledger p i).sum
      + transparentBalance issuance ledger i
        = issuanceTotal issuance ledger i - removedTotal ledger i := by
  have h₀ := sum_deltas_eq_zero value (ledger.take i) fun tx htx =>
    h tx (List.mem_of_mem_take htx)
  simp only [shieldedBalance, transparentBalance, removedTotal] at h₀ ⊢
  linarith

/-! ## Non-negativity

A pool's balance is non-negative when the pool has *Balance-subset*. For each transaction,
the spends of nonzero value that the ledger makes from the pool, up to and including that
transaction, are among the positioned outputs of the blocks before the transaction's block,
without repeats. This is zcash/ironwood's Balance-subset, with blocks where that has
transactions. A note of value zero is left out because a statement need not tie it to the
pool's tree.

The condition is stated as an inclusion of multisets. The positioned outputs do not repeat,
since each position occurs once (`nodup_positioned`). So the inclusion says that each spend is
among them, and that the spends do not repeat. A repeat among the spends is a double spend.

The inclusion is of positioned notes. So it says where each spent note was created: at the
spend's own position, in an earlier block. That is what consensus allows, except for the two
Sprout JoinSplit statements, which could also spend a note of their own transaction
(`PQZcash/Ledger/Effects.lean`, "What is not modelled"). An argument for Spendability needs
the condition to be exact, since it claims that spends can occur.

Balance-subset is where the security arguments are. For each statement, a spend that is not
among the positioned outputs has to compute a break, and of what kind depends on the
statement's proof system and on when it was accepted. `PQZcash/Ledger/BalanceSubset.lean`
reduces the inclusion to two facts about the spends. The reductions for each statement are
not here. -/

/-- **Balance-subset** for a pool. For each transaction, the spends of nonzero value that the
ledger makes from the pool, up to and including that transaction, are among the positioned
outputs of the blocks before the transaction's block, without repeats. -/
def BalanceSubset (value : N → ℕ) (ledger : TxLedger N NF) (p : ShieldedPool) : Prop :=
  ∀ (i : ℕ) (hi : i < ledger.length),
    nonZeroSpends value ledger p (i+1)
      ≤ ↑(positionedOutputs (blocksBefore ledger ledger[i].height) p)

/-- A balance, in terms of the notes created and spent. -/
theorem shieldedBalance_eq (value : N → ℕ) (ledger : TxLedger N NF) (p : ShieldedPool) (i : ℕ)
  : shieldedBalance value ledger p i
      = (((createdNotes (ledger.take i) p).map value).sum : ℤ)
        - ((spentNotes (ledger.take i) p).map value).sum := by
  simp only [shieldedBalance]
  induction ledger.take i with
  | nil => simp [createdNotes, spentNotes]
  | cons tx L ih =>
      simp only [createdNotes, spentNotes, List.flatMap_cons, List.map_append, List.sum_append,
        List.map_cons, List.sum_cons, Tx.shieldedDelta] at ih ⊢
      push_cast
      linarith

/-- Notes of value zero add nothing to a total. -/
theorem sum_filter_value_ne_zero (value : N → ℕ) (l : List N)
  : ((l.filter fun n => value n ≠ 0).map value).sum = (l.map value).sum := by
  induction l with
  | nil => rfl
  | cons n l ih =>
      by_cases h : value n = 0
      · simpa [h] using ih
      · simpa [h] using ih

/-- A multiset that is contained in another, with multiplicity, has no greater a total. -/
theorem sum_map_le_of_le (value : N → ℕ) {l₁ l₂ : List N}
    (h : (↑l₁ : Multiset N) ≤ ↑l₂)
  : (l₁.map value).sum ≤ (l₂.map value).sum := by
  obtain ⟨u, hu⟩ := Multiset.le_iff_exists_add.mp h
  have hsum := congrArg (fun s : Multiset N => (s.map value).sum) hu
  simp only [Multiset.map_coe, Multiset.sum_coe, Multiset.map_add, Multiset.sum_add] at hsum
  omega

/-- A pool's balance after the first `i` transactions is non-negative when the notes of
nonzero value that they spend from it are among the notes that they create in it, with
multiplicity. This is the arithmetic of non-negativity, with the positions forgotten. -/
theorem shieldedBalance_nonneg_of_covered (value : N → ℕ) (ledger : TxLedger N NF)
    {p : ShieldedPool} (i : ℕ)
    (hsub : (↑((spentNotes (ledger.take i) p).filter fun n => value n ≠ 0) : Multiset N)
      ≤ ↑(createdNotes (ledger.take i) p))
  : 0 ≤ shieldedBalance value ledger p i := by
  have h₁ := sum_map_le_of_le value hsub
  rw [sum_filter_value_ne_zero] at h₁
  rw [shieldedBalance_eq]
  have h : (((spentNotes (ledger.take i) p).map value).sum : ℤ)
      ≤ ((createdNotes (ledger.take i) p).map value).sum := by
    exact_mod_cast h₁
  linarith

/-- With Balance-subset, the notes of nonzero value that the first `i + 1` transactions spend
from a pool are among the notes that they create in it. The positions are forgotten, and the
notes of the earlier blocks are among those of the first `i + 1` transactions. -/
theorem covered_of_balanceSubset {value : N → ℕ} {ledger : TxLedger N NF} {p : ShieldedPool}
    (hsub : BalanceSubset value ledger p) {i : ℕ} (hi : i < ledger.length)
  : (↑((spentNotes (ledger.take (i+1)) p).filter fun n => value n ≠ 0) : Multiset N)
      ≤ ↑(createdNotes (ledger.take (i+1)) p) := by
  have h₁ := Multiset.map_le_map (f := Positioned.note) (hsub i hi)
  simp only [nonZeroSpends, positionedOutputs, Multiset.map_coe, map_note_positioned] at h₁
  have hspent : ((spends (ledger.take (i+1)) p).filter fun s => value s.note ≠ 0).map
      Positioned.note = (spentNotes (ledger.take (i+1)) p).filter fun n => value n ≠ 0 := by
    rw [spentNotes_eq_map, List.filter_map]
    rfl
  obtain ⟨t, ht⟩ := blocksBefore_prefix_take ledger hi
  have hcreated : createdNotes (ledger.take (i+1)) p
      = createdNotes (blocksBefore ledger ledger[i].height) p
        ++ createdNotes (t ++ [ledger[i]]) p := by
    rw [List.take_succ_eq_append_getElem hi, ← ht]
    simp [createdNotes, List.flatMap_append]
  rw [hspent] at h₁
  rw [hcreated]
  exact h₁.trans (Multiset.coe_le.mpr (List.sublist_append_left _ _).subperm)

/-- **Each pool's balance is non-negative**, when the pool has Balance-subset. -/
theorem shieldedBalance_nonneg (value : N → ℕ) {ledger : TxLedger N NF} {p : ShieldedPool}
    (hsub : BalanceSubset value ledger p) (i : ℕ)
  : 0 ≤ shieldedBalance value ledger p i := by
  have htake : ledger.take i = ledger.take (min i ledger.length) := List.take_eq_take_min
  rcases Nat.eq_zero_or_pos (min i ledger.length) with h0 | hpos
  · simp [shieldedBalance, htake, h0]
  · obtain ⟨j, hj⟩ : ∃ j, min i ledger.length = j+1 := ⟨_, (Nat.succ_pred_eq_of_pos hpos).symm⟩
    have hlt : j < ledger.length := by omega
    have h := shieldedBalance_nonneg_of_covered value ledger (j+1)
      (covered_of_balanceSubset hsub hlt)
    simpa [shieldedBalance, htake, hj] using h

/-- **Multi-pool balance integrity from its two halves**: after the first `i` transactions
it holds when every transaction conserves value, every pool has Balance-subset, and
consensus keeps the transparent balance non-negative. -/
theorem balanceIntegrityAt_of_balanceSubset (value : N → ℕ) (issuance : ℕ → ℕ)
    {ledger : TxLedger N NF}
    (hcons : ∀ tx ∈ ledger, tx.Conserves value)
    (hsub : ∀ p : ShieldedPool, BalanceSubset value ledger p) (i : ℕ)
    (htrans : 0 ≤ transparentBalance issuance ledger i)
  : BalanceIntegrityAt value issuance ledger i :=
  ⟨fun p => shieldedBalance_nonneg value (hsub p) i, htrans,
    sum_balances_eq_issuance value issuance hcons i⟩

end PQZcash.Ledger.Model
