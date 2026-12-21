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

The ledger has a transparent pool and four shielded pools. *Balance integrity* at the end of a
block says three things about their chain value pool balances: each shielded pool's balance is
non-negative, the transparent pool's balance is non-negative, and all the balances sum to the
issuance so far, less the value removed from circulation (`BalanceIntegrityBefore`). Each of
those balances is computed from public data. The property generalizes the two-pool property of
zcash/ironwood, which has one shielded pool.

## Which balances

A shielded pool's chain value pool balance is the net value that has entered it, by the pool
balance values that transactions declare (`chainValuePoolBalance`). The transparent pool's is
the net value that transactions have added to it (`transparentBalance`). Lockboxes are treated
as part of the transparent pool.

The model does not have the consensus rule that a shielded pool's chain value pool balance is
non-negative. That is what is to be proved. The non-negativity of the transparent pool's
balance is a hypothesis here.

## The annotated balance, which is for the proof

The argument is made over the witness-annotated ledger of `PQZcash/Ledger/Model.lean`, which is
an abstraction for the proof. The notes that it creates and spends are its effects, in
`PQZcash/Ledger/Effects.lean`. In the annotated ledger, a pool also has an *annotated balance*:
the values of the notes created in the pool, less the values of the notes spent from it, where
the values are those in the annotations (`shieldedBalance`). Nobody can observe that quantity,
and balance integrity is not stated in it. A pool's non-negativity is to be proved through it,
from two premisses.

* **Conservation**: each bundle takes from each pool, in annotated values, the balance value
  that it declares for that pool (`Bundle.Conserves`). If every bundle does, then a pool's
  chain value pool balance is its annotated balance
  (`chainValuePoolBalance_eq_shieldedBalance`). This is for each pool separately. With several
  shielded pools, it would not be enough for the totals to agree.
* **Balance-subset**, under [Non-negativity](#non-negativity). If a pool has it, then the
  pool's annotated balance is non-negative.

Neither premiss is proved here for any statement. The arguments for each statement have to
establish them.

## Counterfeit notes

A spend of a counterfeit note does not make a pool's balance negative at once. It lowers the
balance by the note's value, and the balance stays non-negative while the pool has enough left.

Balance integrity excludes such a spend all the same, because it is required of every ledger.
In the model, no honest user's keys are hidden from the adversary. So an adversary who can
create a note of nonzero value illegitimately, or raise a note's value by even one zatoshi, can
go on to spend every note in the pool, and that makes the pool's balance negative. An attack
that balance integrity does not exclude could only lower the value of some notes.

Balance-subset is the condition on one ledger that excludes a counterfeit spend when it is
made.

## Value balances

A bundle declares a balance value for each shielded pool that it involves: the net value that
leaves that pool. A bundle's value pool delta is the sum of its balance values. A transaction's
other values are as the v7 transaction format of ZIP 248 has them. In that format every flow of
value is a value pool delta, and a transaction's deltas sum to zero.

* The fee bundle's value is the negation of the fee that a transaction pays. For a coinbase
  transaction, it is the fees that the transaction collects.
* A coinbase transaction has the block subsidy.
* A transaction can remove value from circulation. That is ZIP 233's amount, and for a coinbase
  transaction also the part of the block's fees that ZIP 235 removes. Before ZIP 236 a miner
  could claim less than the subsidy and the fees, and what was not claimed counts as removed.

A transaction *balances* when its bundles' deltas, its subsidy, and its fee bundle's value sum
to the net value that it adds to the transparent pool and the value that it removes
(`Tx.Balances`). That is a public rule of consensus. ZIP 235's rule for how much of the fees is
removed is not in the model, since no balance depends on it.

Balance integrity is about how much value each pool holds, and not about who holds it within
a pool. So one value for the transaction's transparent delta is enough. A deposit into a
lockbox is in that delta, since lockboxes are treated as part of the transparent pool. The
value that a transaction removes from circulation enters no pool, and so it changes the total.

## Blocks, issuance, and fees

Issuance is a function from a block height to the value issued in that block, which is the
block subsidy. The rule on subsidies is that the first transaction of each block, its coinbase
transaction, has that subsidy, and that no other transaction has one (`SubsidiesIssued`). So
each block's issuance enters once, and the issuance so far is that of the blocks so far
(`sum_creditsFrom_none`). Value removed from circulation is subtracted from the total, and is
not netted against issuance here.

The rule on fees is that the fee bundles' values of each block sum to zero (`FeesBalance`). A
block's coinbase transaction is its first, and it collects fees that the block's later
transactions pay. So within a block the balances do not sum to the issuance, and balance
integrity is stated at the end of each block. ZIP 209's rule is about the chain at the end of a
block as well.

## What is here

The definitions, and the deterministic steps.

* If every transaction balances, and the subsidies and the fees are as their rules have them,
  then the balances sum as required at the end of each block
  (`sum_chainValuePoolBalances_eq_issuance`). That is about public data only.
* If every bundle conserves value, each pool's chain value pool balance is its annotated
  balance.
* If a pool has Balance-subset, its annotated balance is non-negative
  (`shieldedBalance_nonneg`).

`balanceIntegrityBefore_of_balanceSubset` puts them together. That each statement's bundles
conserve value, and that its spends have Balance-subset or compute a break, are what the
security arguments have to show, and they are not here.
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

/-- The consensus rule that a transaction balances. What enters the transaction is its bundles'
value pool deltas, its block subsidy, and the value of its fee bundle. That equals what leaves
it: the net value that it adds to the transparent pool, and the value that it removes from
circulation. This is the v7 transaction format's rule that a transaction's value pool deltas
sum to zero, and it reads public data only. -/
def Tx.Balances (tx : Tx N NF) : Prop :=
  (tx.bundles.map Bundle.valuePoolDelta).sum + tx.subsidy + tx.feeDelta
    = tx.transparentDelta + tx.valueRemoved

/-- The net value that a transaction's bundles declare as leaving a shielded pool. -/
def Tx.poolBalance (tx : Tx N NF) (p : ShieldedPool) : ℤ :=
  (tx.bundles.map fun b => b.poolBalance p).sum

/-- The net value that a transaction adds to a shielded pool, in annotated values. -/
def Tx.shieldedDelta (tx : Tx N NF) (p : ShieldedPool) : ℤ :=
  (((tx.createdNotes p).map value).sum : ℤ) - ((tx.spentNotes p).map value).sum

/-- What a list of bundles adds to a pool, in annotated values, is the sum of what each adds. -/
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

/-- If a transaction's bundles conserve value, then the net annotated value that the transaction
takes from each pool is the value that its bundles declare for that pool. -/
theorem Tx.shieldedDelta_eq_neg_poolBalance {tx : Tx N NF}
    (h : ∀ b ∈ tx.bundles, b.Conserves value) (p : ShieldedPool)
  : tx.shieldedDelta value p = -tx.poolBalance p := by
  have hsum : ∀ L : List (Bundle N NF), (∀ b ∈ L, b.Conserves value) →
      (L.map fun b => b.shieldedDelta value p).sum = -(L.map fun b => b.poolBalance p).sum := by
    intro L hL
    induction L with
    | nil => simp
    | cons b L ih =>
        have hb := hL b List.mem_cons_self p
        have ih₂ := ih fun c hc => hL c (List.mem_cons_of_mem _ hc)
        simp only [List.map_cons, List.sum_cons]
        linarith
  have hdelta : tx.shieldedDelta value p = (tx.bundles.map fun b => b.shieldedDelta value p).sum :=
    sum_shieldedDelta value tx.bundles p
  rw [hdelta, Tx.poolBalance]
  exact hsum tx.bundles h

/-- The annotated balance of a shielded pool after the first `i` transactions. It is a quantity
of the annotated ledger, which nobody can observe. So balance integrity is not stated in terms
of it. -/
def shieldedBalance (ledger : TxLedger N NF) (p : ShieldedPool) (i : ℕ) : ℤ :=
  ((ledger.take i).map fun tx => tx.shieldedDelta value p).sum

end Value

/-! ## Chain value pool balances -/

/-- The chain value pool balance of a shielded pool after the first `i` transactions: the net
value that has entered the pool, by the pool balance values that the bundles declare. It is
computed from public data. -/
def chainValuePoolBalance (ledger : TxLedger N NF) (p : ShieldedPool) (i : ℕ) : ℤ :=
  -((ledger.take i).map fun tx => tx.poolBalance p).sum

/-- The issuance credited at the first `i` transactions, where `issuance` gives the value
issued in each block. -/
def issuanceTotal (issuance : ℕ → ℕ) (ledger : TxLedger N NF) (i : ℕ) : ℤ :=
  ((creditsFrom issuance none (heights (ledger.take i))).sum : ℕ)

/-- The value that the first `i` transactions remove from circulation. -/
def removedTotal (ledger : TxLedger N NF) (i : ℕ) : ℤ :=
  (((ledger.take i).map fun tx => tx.valueRemoved).sum : ℕ)

/-- The chain value pool balance of the transparent pool after the first `i` transactions: the
net value that they have added to it. A coinbase transaction's outputs hold what it receives of
its block's subsidy, so issuance enters here through the transactions. Lockboxes are treated as
part of this pool. It is computed from public data. -/
def transparentBalance (ledger : TxLedger N NF) (i : ℕ) : ℤ :=
  ((ledger.take i).map fun tx => tx.transparentDelta).sum

/-! ## Blocks

Balance integrity is stated at the end of each block. Within a block, the balances do not sum
to the issuance: the coinbase transaction comes first, and it collects fees that the block's
later transactions have not yet paid. -/

/-- The number of transactions in the blocks before height `h`. -/
def blockEnd (ledger : TxLedger N NF) (h : ℕ) : ℕ := (blocksBefore ledger h).length

/-- The first `blockEnd ledger h` transactions are those of the blocks before height `h`. -/
theorem take_blockEnd (ledger : TxLedger N NF) (h : ℕ)
  : ledger.take (blockEnd ledger h) = blocksBefore ledger h :=
  (List.prefix_iff_eq_take.mp (List.takeWhile_prefix _)).symm

/-- The consensus rule on subsidies: the first transaction of each block, which is its
coinbase transaction, has the block's issuance as its subsidy, and no other transaction has a
subsidy. -/
def SubsidiesIssued (issuance : ℕ → ℕ) (ledger : TxLedger N NF) : Prop :=
  (ledger.map fun tx => tx.subsidy) = creditsFrom issuance none (heights ledger)

/-- The consensus rule on fees: in each block, the values of the fee bundles sum to zero. So
the fees that a block's coinbase transaction collects are the fees that the block's other
transactions pay. -/
def FeesBalance (ledger : TxLedger N NF) : Prop :=
  ∀ h, ((ledger.filter fun tx => tx.height = h).map fun tx => tx.feeDelta).sum = 0

/-- **Multi-pool balance integrity** of the chain of the blocks before height `h`. It is stated
over the chain value pool balances, which are computed from public data. -/
structure BalanceIntegrityBefore (issuance : ℕ → ℕ) (ledger : TxLedger N NF) (h : ℕ) : Prop where
  /-- Each shielded pool's chain value pool balance is non-negative. -/
  shielded_nonneg : ∀ p : ShieldedPool, 0 ≤ chainValuePoolBalance ledger p (blockEnd ledger h)
  /-- The transparent pool's chain value pool balance is non-negative. -/
  transparent_nonneg : 0 ≤ transparentBalance ledger (blockEnd ledger h)
  /-- The balances sum to the issuance so far, less the value removed from circulation. -/
  sum_eq : (ShieldedPool.all.map fun p => chainValuePoolBalance ledger p (blockEnd ledger h)).sum
    + transparentBalance ledger (blockEnd ledger h)
      = issuanceTotal issuance ledger (blockEnd ledger h) - removedTotal ledger (blockEnd ledger h)

/-! ## The sum clause -/

/-- A transaction's value pool deltas sum to the pool balance values that it declares, over the
pools. -/
theorem Tx.sum_valuePoolDelta (tx : Tx N NF)
  : (tx.bundles.map Bundle.valuePoolDelta).sum = (ShieldedPool.all.map tx.poolBalance).sum := by
  simp only [Tx.poolBalance, ShieldedPool.all, List.map_cons, List.map_nil, List.sum_cons,
    List.sum_nil]
  induction tx.bundles with
  | nil => simp
  | cons b L ih =>
      have hb : b.valuePoolDelta = b.poolBalance .sprout + b.poolBalance .sapling
          + b.poolBalance .orchard + b.poolBalance .ironwood := by
        simp only [Bundle.valuePoolDelta, ShieldedPool.all, List.map_cons, List.map_nil,
          List.sum_cons, List.sum_nil]
        omega
      simp only [List.map_cons, List.sum_cons] at ih ⊢
      linarith

/-- If all transactions in a list balance, then what they declare as leaving the shielded
pools, with their subsidies and the values of their fee bundles, is what they add to the
transparent pool and remove from circulation. -/
theorem sum_poolBalances_eq
  : ∀ (L : List (Tx N NF)), (∀ tx ∈ L, tx.Balances) →
      (ShieldedPool.all.map fun p => (L.map fun tx => tx.poolBalance p).sum).sum
        + ((L.map fun tx => tx.subsidy).sum : ℕ) + (L.map fun tx => tx.feeDelta).sum
        = (L.map fun tx => tx.transparentDelta).sum
          + ((L.map fun tx => tx.valueRemoved).sum : ℕ)
  | [], _ => by simp [ShieldedPool.all]
  | tx :: L, h => by
      have ih := sum_poolBalances_eq L fun t ht => h t (List.mem_cons_of_mem _ ht)
      have htx : (ShieldedPool.all.map tx.poolBalance).sum + tx.subsidy + tx.feeDelta
          = tx.transparentDelta + tx.valueRemoved := by
        rw [← Tx.sum_valuePoolDelta]
        exact h tx List.mem_cons_self
      simp only [ShieldedPool.all, List.map_cons, List.map_nil, List.sum_cons,
        List.sum_nil] at htx ih ⊢
      push_cast
      linarith

/-- The credits for a prefix of a list of heights are a prefix of the credits for the list. -/
theorem creditsFrom_take (issuance : ℕ → ℕ)
  : ∀ (prev : Option ℕ) (hs : List ℕ) (i : ℕ),
      creditsFrom issuance prev (hs.take i) = (creditsFrom issuance prev hs).take i
  | _, [], _ => by simp [creditsFrom]
  | _, _ :: _, 0 => by simp [creditsFrom]
  | prev, h :: hs, i+1 => by
      simp only [List.take_succ_cons, creditsFrom]
      rw [creditsFrom_take issuance (some h) hs i]

/-- If the subsidies are as the rule on subsidies has them, then the subsidies of the first `i`
transactions sum to the issuance credited at those transactions. -/
theorem sum_subsidy_take {issuance : ℕ → ℕ} {ledger : TxLedger N NF}
    (hsubsidy : SubsidiesIssued issuance ledger) (i : ℕ)
  : ((((ledger.take i).map fun tx => tx.subsidy).sum : ℕ) : ℤ)
      = issuanceTotal issuance ledger i := by
  have hheights : heights (ledger.take i) = (heights ledger).take i := List.map_take
  have hcredits : ((ledger.take i).map fun tx => tx.subsidy)
      = (creditsFrom issuance none (heights ledger)).take i := by
    rw [← hsubsidy, List.map_take]
  rw [issuanceTotal, hheights, creditsFrom_take, hcredits]

/-- In a list of transactions with heights that do not decrease, the longest prefix with
heights below `h` has all the transactions with heights below `h`. -/
theorem takeWhile_eq_filter_of_pairwise (h : ℕ)
  : ∀ L : List (Tx N NF), (L.Pairwise fun a b => a.height ≤ b.height) →
      (L.takeWhile fun tx => tx.height < h) = L.filter fun tx => tx.height < h
  | [], _ => rfl
  | a :: L, hp => by
      have hL := List.pairwise_cons.mp hp
      have ih := takeWhile_eq_filter_of_pairwise h L hL.2
      by_cases ha : a.height < h
      · simp [ha, ih]
      · have hnil : (L.filter fun tx => tx.height < h) = [] :=
          List.filter_eq_nil_iff.mpr fun b hb => by
            have := hL.1 b hb
            simp only [decide_eq_true_eq]
            omega
        simp [ha, hnil]

/-- The transactions of the blocks before height `h` are those with heights below `h`, when
heights do not decrease along the ledger. -/
theorem blocksBefore_eq_filter {ledger : TxLedger N NF} (hmono : HeightsMonotone ledger) (h : ℕ)
  : blocksBefore ledger h = ledger.filter fun tx => tx.height < h :=
  takeWhile_eq_filter_of_pairwise h ledger (List.pairwise_map.mp hmono)

/-- A sum over the transactions with heights below `h + 1` is the sum over those with heights
below `h`, plus the sum over those of height `h`. -/
theorem sum_filter_lt_succ (f : Tx N NF → ℤ) (h : ℕ)
  : ∀ L : List (Tx N NF),
      ((L.filter fun tx => tx.height < h+1).map f).sum
        = ((L.filter fun tx => tx.height < h).map f).sum
          + ((L.filter fun tx => tx.height = h).map f).sum
  | [] => by simp
  | a :: L => by
      have ih := sum_filter_lt_succ f h L
      rcases Nat.lt_trichotomy a.height h with hlt | heq | hgt
      · have h₁ : a.height < h+1 := by omega
        have h₂ : a.height ≠ h := by omega
        simp only [List.filter_cons, hlt, h₁, h₂, decide_true, decide_false, ite_true,
          Bool.false_eq_true, ite_false, List.map_cons, List.sum_cons, ih]
        omega
      · subst heq
        simp only [List.filter_cons, Nat.lt_add_one, Nat.lt_irrefl, decide_true, decide_false,
          ite_true, Bool.false_eq_true, ite_false, List.map_cons, List.sum_cons, ih]
        omega
      · have h₁ : ¬ a.height < h+1 := by omega
        have h₂ : ¬ a.height < h := by omega
        have h₃ : a.height ≠ h := by omega
        simp only [List.filter_cons, h₁, h₂, h₃, decide_false, Bool.false_eq_true, ite_false, ih]

/-- If the fee bundles' values of each block sum to zero, and heights do not decrease, then the
fee bundles' values of the blocks before any height sum to zero. -/
theorem sum_feeDelta_blocksBefore {ledger : TxLedger N NF} (hmono : HeightsMonotone ledger)
    (hfees : FeesBalance ledger)
  : ∀ h : ℕ, ((blocksBefore ledger h).map fun tx => tx.feeDelta).sum = 0
  | 0 => by simp [blocksBefore_eq_filter hmono]
  | h+1 => by
      have ih := sum_feeDelta_blocksBefore hmono hfees h
      rw [blocksBefore_eq_filter hmono] at ih ⊢
      rw [sum_filter_lt_succ, ih, hfees h, add_zero]

/-- **The balances sum to the issuance, less what is removed, at the end of each block.**
Suppose that every transaction balances, that the subsidies and the fees are as their rules
have them, and that heights do not decrease. Then after the blocks before any height, the
shielded pools' chain value pool balances and the transparent pool's sum to the issuance so
far, less the value removed from circulation. This is about public data only. -/
theorem sum_chainValuePoolBalances_eq_issuance (issuance : ℕ → ℕ) {ledger : TxLedger N NF}
    (hbal : ∀ tx ∈ ledger, tx.Balances) (hsubsidy : SubsidiesIssued issuance ledger)
    (hmono : HeightsMonotone ledger) (hfees : FeesBalance ledger) (h : ℕ)
  : (ShieldedPool.all.map fun p => chainValuePoolBalance ledger p (blockEnd ledger h)).sum
      + transparentBalance ledger (blockEnd ledger h)
        = issuanceTotal issuance ledger (blockEnd ledger h)
          - removedTotal ledger (blockEnd ledger h) := by
  have h₀ := sum_poolBalances_eq (ledger.take (blockEnd ledger h))
    fun tx htx => hbal tx (List.mem_of_mem_take htx)
  have hissued := sum_subsidy_take hsubsidy (blockEnd ledger h)
  have hfee := sum_feeDelta_blocksBefore hmono hfees h
  rw [← take_blockEnd] at hfee
  simp only [chainValuePoolBalance, transparentBalance, removedTotal, ShieldedPool.all,
    List.map_cons, List.map_nil, List.sum_cons, List.sum_nil] at h₀ ⊢
  linarith

/-! ## Conservation

A bundle *conserves value* when, for each shielded pool, the net annotated value that it takes
from the pool is what it declares for that pool (`Bundle.Conserves`).

Precisely, let `value` give each note's annotated value. For a bundle `b` and a shielded pool
`p`, write `spent` for the total of `value` over the notes that `b` spends from `p`, and
`created` for the total over the notes that `b` creates in `p`. Then `b` conserves value when,
for every `p`, `spent - created = b.poolBalance p` as an equation of integers.

The note values on the left-hand side are those of the witness annotations. The right-hand
side is the pool balance value that the bundle declares for `p`, which is public. Either side
can be negative.

Conservation is a condition on each bundle, and for each pool separately. It is a hypothesis
in this file. The argument for a bundle's statements has to establish it. -/

/-- **If every bundle conserves value, then a pool's chain value pool balance is its
annotated balance.** Conservation is for each pool separately, and so is this. -/
theorem chainValuePoolBalance_eq_shieldedBalance (value : N → ℕ) {ledger : TxLedger N NF}
    (h : ∀ tx ∈ ledger, ∀ b ∈ tx.bundles, b.Conserves value) (p : ShieldedPool) (i : ℕ)
  : chainValuePoolBalance ledger p i = shieldedBalance value ledger p i := by
  have hsum : ∀ L : List (Tx N NF), (∀ tx ∈ L, ∀ b ∈ tx.bundles, b.Conserves value) →
      (L.map fun tx => tx.shieldedDelta value p).sum
        = -(L.map fun tx => tx.poolBalance p).sum := by
    intro L hL
    induction L with
    | nil => simp
    | cons tx L ih =>
        have htx := Tx.shieldedDelta_eq_neg_poolBalance value (hL tx List.mem_cons_self) p
        have ih₂ := ih fun t ht => hL t (List.mem_cons_of_mem _ ht)
        simp only [List.map_cons, List.sum_cons]
        linarith
  rw [chainValuePoolBalance, shieldedBalance,
    hsum (ledger.take i) fun tx htx => h tx (List.mem_of_mem_take htx)]

/-! ## Non-negativity

A pool's annotated balance is non-negative when the pool has *Balance-subset*. That is the
condition that, for each transaction, the spends of nonzero value that the ledger makes from
the pool, up to and including that transaction, are among the positioned outputs of the
blocks before the transaction's block, without repeats. It is zcash/ironwood's Balance-subset,
with blocks where that has transactions. A note of value zero is left out because a statement
need not tie it to the pool's tree.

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
statement's proof system and on when it was accepted. `PQZcash/Ledger/BalanceSubset.lean`
reduces the inclusion to two facts about the spends. The reductions for each statement are
not here. -/

/-- **Balance-subset** for a pool. For each transaction, the spends of nonzero value that the
ledger makes from the pool, up to and including that transaction, are among the positioned
outputs of the blocks before the transaction's block, without repeats. It is a condition on
the annotated ledger: the notes and their values are those of the annotations, and so is each
spend's position. -/
def BalanceSubset (value : N → ℕ) (ledger : TxLedger N NF) (p : ShieldedPool) : Prop :=
  ∀ (i : ℕ) (hi : i < ledger.length),
    nonZeroSpends value ledger p (i+1)
      ≤ ↑(positionedOutputs (blocksBefore ledger ledger[i].height) p)

/-- An annotated balance, in terms of the notes created and spent on the annotated
ledger. -/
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

/-- A multiset that is contained in another, with multiplicity, has no greater total. -/
theorem sum_map_le_of_le (value : N → ℕ) {l₁ l₂ : List N}
    (h : (↑l₁ : Multiset N) ≤ ↑l₂)
  : (l₁.map value).sum ≤ (l₂.map value).sum := by
  obtain ⟨u, hu⟩ := Multiset.le_iff_exists_add.mp h
  have hsum := congrArg (fun s : Multiset N => (s.map value).sum) hu
  simp only [Multiset.map_coe, Multiset.sum_coe, Multiset.map_add, Multiset.sum_add] at hsum
  omega

/-- A pool's annotated balance after the first `i` transactions is non-negative when the notes of
nonzero value that they spend from it are among the notes that they create in it, with
multiplicity. The positions are forgotten. -/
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

/-- With Balance-subset, the notes of nonzero value on the annotated ledger that the
first `i + 1` transactions spend from a pool are among the notes that they create in it.
The positions are forgotten, and the notes of the earlier blocks are among those of the
first `i + 1` transactions. -/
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

/-- **Each pool's annotated balance is non-negative**, when the pool has Balance-subset. -/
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

/-- **Multi-pool balance integrity of the chain of the blocks before height `h`** holds when
every annotated bundle conserves value, every pool has Balance-subset, the public rules hold,
and consensus keeps the transparent chain value pool balance non-negative. The public rules are
that every transaction balances, that the subsidies and the fees are as their rules have them,
and that heights do not decrease. -/
theorem balanceIntegrityBefore_of_balanceSubset (value : N → ℕ) (issuance : ℕ → ℕ)
    {ledger : TxLedger N NF}
    (hcons : ∀ tx ∈ ledger, ∀ b ∈ tx.bundles, b.Conserves value)
    (hsub : ∀ p : ShieldedPool, BalanceSubset value ledger p)
    (hbal : ∀ tx ∈ ledger, tx.Balances) (hsubsidy : SubsidiesIssued issuance ledger)
    (hmono : HeightsMonotone ledger) (hfees : FeesBalance ledger) (h : ℕ)
    (htrans : 0 ≤ transparentBalance ledger (blockEnd ledger h))
  : BalanceIntegrityBefore issuance ledger h :=
  ⟨fun p => by
      rw [chainValuePoolBalance_eq_shieldedBalance value hcons p]
      exact shieldedBalance_nonneg value (hsub p) _,
    htrans, sum_chainValuePoolBalances_eq_issuance issuance hbal hsubsidy hmono hfees h⟩

end PQZcash.Ledger.Model
