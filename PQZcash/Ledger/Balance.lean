/-
Copyright (c) 2026 Post-Quantum Zcash Contributors.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
Authors: Daira-Emma Hopwood
-/
module

public import Mathlib.Algebra.BigOperators.Group.List.Basic
public import Mathlib.Algebra.BigOperators.Group.Multiset.Basic
import Mathlib.Tactic.Linarith

/-!
# Multi-pool balance integrity

The ledger has a transparent pool and four shielded pools. *Balance integrity* after a
prefix of the ledger says three things: each shielded pool's balance is non-negative, the
transparent pool's balance is non-negative, and all the balances sum to the issuance so
far. It generalizes the two-pool property of the Ironwood formalization, which has one
shielded pool.

## A witness-annotated ledger

The model is the one that the Ironwood formalization uses for its ledger games. A part of
a transaction is an instance of a statement that a verifier accepted, annotated with a
witness that satisfies the statement at that instance. The annotations are not part of the
public ledger, and they are not a function of it: a commitment hides its opening. They are
what the knowledge-soundness extractor of the statement's proof system returns from the
prover's run. So the property here is stated for ledgers that already carry their
witnesses, and it says nothing by itself about ledgers that carry only proofs.

Connecting the two is knowledge soundness, and not soundness: the arguments use the
witness, and not only that one exists. An extractor is a computable function from a
prover's run to a witness or to a failure. The arguments about this model are computable
reductions too, from a violation to a break as data. So the connection is made by composing
functions, one proof system at a time, and the probabilities are taken once, at the end.
That composition is not here.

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

A stronger condition would exclude such a spend when it is made: that a pool's spends are
among the notes created in it earlier, with multiplicity. It is the condition under
[Non-negativity](#non-negativity), and it implies the clause. It is not proved here. The
arguments for each statement have to establish it, and balance integrity needs conservation
as well.

## Statements, proof systems, and windows

Each part of a transaction is an instance of a `Statement`. A statement here is a statement
as deployed: it has one proof system, at most one pool that it spends notes from, at most
one that it creates notes in, and a `Window`, the block heights from which it is accepted
and, if applicable, from which it is turned off. Every statement has a height at which it is
turned on, as in Zcash's history. A transaction has the height of its block, and heights do
not decrease along the ledger (`HeightsMonotone`). `WindowsRespected` is the consensus rule
that each part is an instance of a statement whose window holds its transaction's height.

The windows matter to the arguments and not to this definition. What an extractor's
annotation certifies depends on the proof system, as does the adversary against which it
certifies it. A discrete-logarithm-breaking adversary is assumed to exist only after the
statements whose proof systems it breaks are turned off.

## What is here

The definitions, and the two deterministic halves of the property. If every transaction
conserves value, then the balances sum to the issuance after every prefix
(`sum_balances_eq_issuance`). And if a pool's spends are covered by the notes created in it
earlier, then its balance is non-negative (`shieldedBalance_nonneg`).
`balanceIntegrityAt_succ` puts them together. That each statement conserves value, and that
its spends are covered or compute a break, are what the security arguments have to show,
and they are not here.
-/

@[expose] public section

namespace PQZcash.MultiPool

/-- A shielded pool. -/
inductive ShieldedPool where
  | sprout
  | sapling
  | orchard
  | ironwood
deriving DecidableEq, Repr

/-- The shielded pools, as a list, so that a sum over them is a sum of a list. -/
def ShieldedPool.all : List ShieldedPool := [.sprout, .sapling, .orchard, .ironwood]

/-- Every shielded pool is in the list. -/
theorem ShieldedPool.mem_all (p : ShieldedPool) : p ∈ ShieldedPool.all := by
  cases p <;> simp [ShieldedPool.all]

/-- A proof system, in the ordinary sense. It says which knowledge-soundness extractor
returns a part's annotation, and for which adversaries. -/
inductive ProofSystem where
  | bctv14
  | groth16
  | halo2
  /-- The interim protocol's proof system. -/
  | interim
deriving DecidableEq, Repr

/-- A statement as deployed: each has one proof system and a window, and at most one pool
that it spends notes from and one that it creates notes in. A statement that was deployed
under two proof systems, or for two pools, is two entries: the Sprout JoinSplit under BCTV14
and under Groth16, and the Action statement in the Orchard pool and in the Ironwood pool. -/
inductive Statement where
  /-- The Sprout JoinSplit statement, proved with BCTV14. -/
  | sproutJoinSplitBCTV14
  /-- The Sprout JoinSplit statement, proved with Groth16. -/
  | sproutJoinSplitGroth16
  /-- Sapling's Spend statement, which spends one note and creates none. -/
  | saplingSpend
  /-- Sapling's Output statement, which creates one note and spends none. -/
  | saplingOutput
  /-- The Action statement in the Orchard pool. -/
  | orchardAction
  /-- The Action statement in the Ironwood pool. -/
  | ironwoodAction
  | ironwoodJoinSplit
  | sproutToIronwood
  | saplingToIronwood
  | orchardToIronwood
deriving DecidableEq, Repr

/-- A statement's proof system. -/
def Statement.proofSystem : Statement → ProofSystem
  | .sproutJoinSplitBCTV14 => .bctv14
  | .sproutJoinSplitGroth16 | .saplingSpend | .saplingOutput => .groth16
  | .orchardAction | .ironwoodAction => .halo2
  | .ironwoodJoinSplit | .sproutToIronwood | .saplingToIronwood | .orchardToIronwood => .interim

/-- A statement's input pool: the pool that it spends notes from, if it spends any. Sapling's
Output statement spends none. -/
def Statement.inputPool : Statement → Option ShieldedPool
  | .sproutJoinSplitBCTV14 | .sproutJoinSplitGroth16 | .sproutToIronwood => some .sprout
  | .saplingSpend | .saplingToIronwood => some .sapling
  | .saplingOutput => none
  | .orchardAction | .orchardToIronwood => some .orchard
  | .ironwoodAction | .ironwoodJoinSplit => some .ironwood

/-- A statement's output pool: the pool that it creates notes in, if it creates any. It is
the input pool, except that Sapling's Spend statement creates none, and that a ToIronwood
statement's output pool is the Ironwood pool. -/
def Statement.outputPool : Statement → Option ShieldedPool
  | .sproutJoinSplitBCTV14 | .sproutJoinSplitGroth16 => some .sprout
  | .saplingOutput => some .sapling
  | .saplingSpend => none
  | .orchardAction => some .orchard
  | .ironwoodAction | .ironwoodJoinSplit | .sproutToIronwood | .saplingToIronwood
  | .orchardToIronwood => some .ironwood

/-- One part of a transaction, annotated: the statement of which it is an accepted
instance, the notes that it spends and the notes that it creates, as the witness that
annotates it has them, and the nullifiers that it reveals, which are public. The notes
spent are in the statement's input pool and the notes created in its output pool. A
statement with no input pool spends none, and one with no output pool creates none.

This is the view of an instance and its witness that balance consumes. A statement's
instance and witness have more in them, and what it means for the witness to satisfy the
statement is specified with each statement. -/
structure Part (N NF : Type) where
  statement : Statement
  spends : List N
  nullifiers : List NF
  outputs : List N

/-- A transaction: the height of the block that holds it, its parts, and the net value that
it adds to the transparent pool, which is declared. Issuance is not in it. -/
structure Tx (N NF : Type) where
  height : ℕ
  parts : List (Part N NF)
  transparentDelta : ℤ

/-- A ledger: a list of transactions. -/
abbrev Ledger (N NF : Type) := List (Tx N NF)

variable {N NF : Type}

/-- The notes that a transaction spends from a pool. -/
def Tx.spentNotes (tx : Tx N NF) (p : ShieldedPool) : List N :=
  tx.parts.flatMap fun part => if part.statement.inputPool = some p then part.spends else []

/-- The nullifiers that a transaction reveals for a pool. -/
def Tx.nullifiers (tx : Tx N NF) (p : ShieldedPool) : List NF :=
  tx.parts.flatMap fun part => if part.statement.inputPool = some p then part.nullifiers else []

/-- The notes that a transaction creates in a pool. -/
def Tx.createdNotes (tx : Tx N NF) (p : ShieldedPool) : List N :=
  tx.parts.flatMap fun part => if part.statement.outputPool = some p then part.outputs else []

/-- The notes that a ledger spends from a pool, in order. -/
def spentNotes (ledger : Ledger N NF) (p : ShieldedPool) : List N :=
  ledger.flatMap fun tx => tx.spentNotes p

/-- The nullifiers that a ledger reveals for a pool, in order: the pool's nullifier set. -/
def nullifiers (ledger : Ledger N NF) (p : ShieldedPool) : List NF :=
  ledger.flatMap fun tx => tx.nullifiers p

/-- The notes that a ledger creates in a pool, in order. -/
def createdNotes (ledger : Ledger N NF) (p : ShieldedPool) : List N :=
  ledger.flatMap fun tx => tx.createdNotes p

section Value

variable (value : N → ℕ)

/-- The net value that a transaction adds to a shielded pool, in annotated values. -/
def Tx.shieldedDelta (tx : Tx N NF) (p : ShieldedPool) : ℤ :=
  (((tx.createdNotes p).map value).sum : ℤ) - ((tx.spentNotes p).map value).sum

/-- A transaction conserves value: what it adds to the shielded pools and to the
transparent pool sums to zero. -/
def Tx.Conserves (tx : Tx N NF) : Prop :=
  (ShieldedPool.all.map (tx.shieldedDelta value)).sum + tx.transparentDelta = 0

/-- The annotated balance of a shielded pool after the first `i` transactions. -/
def shieldedBalance (ledger : Ledger N NF) (p : ShieldedPool) (i : ℕ) : ℤ :=
  ((ledger.take i).map fun tx => tx.shieldedDelta value p).sum

/-- The balance of the transparent pool after the first `i` transactions: the issuance
minted so far, plus what the transactions added. -/
def transparentBalance (issuance : ℕ → ℕ) (ledger : Ledger N NF) (i : ℕ) : ℤ :=
  ((ledger.take i).zipIdx.map fun q => (issuance q.2 : ℤ) + q.1.transparentDelta).sum

/-- The issuance minted by the first `i` transactions. -/
def issuanceTotal (issuance : ℕ → ℕ) (ledger : Ledger N NF) (i : ℕ) : ℤ :=
  ((ledger.take i).zipIdx.map fun q => (issuance q.2 : ℤ)).sum

/-- **Multi-pool balance integrity** after the first `i` transactions. -/
structure BalanceIntegrityAt (issuance : ℕ → ℕ) (ledger : Ledger N NF) (i : ℕ) : Prop where
  /-- Each shielded pool's annotated balance is non-negative. -/
  shielded_nonneg : ∀ p : ShieldedPool, 0 ≤ shieldedBalance value ledger p i
  /-- The transparent pool's balance is non-negative. -/
  transparent_nonneg : 0 ≤ transparentBalance issuance ledger i
  /-- The balances sum to the issuance so far. -/
  sum_eq : (ShieldedPool.all.map fun p => shieldedBalance value ledger p i).sum
    + transparentBalance issuance ledger i = issuanceTotal issuance ledger i

end Value

/-- The block heights between which a statement is accepted: from `on`, and before `off` if
it is turned off. -/
structure Window where
  on : ℕ
  off : Option ℕ

/-- Whether a window holds a block height. -/
def Window.Holds (w : Window) (h : ℕ) : Prop := w.on ≤ h ∧ ∀ k, w.off = some k → h < k

/-- The window of each statement. -/
abbrev Windows := Statement → Window

/-- The consensus rule that block heights do not decrease along the ledger. Several
transactions may share a height. -/
def HeightsMonotone (ledger : Ledger N NF) : Prop :=
  (ledger.map fun tx => tx.height).Pairwise (· ≤ ·)

/-- The consensus rule for the windows: each part of a transaction is an instance of a
statement whose window holds the transaction's height. -/
def WindowsRespected (windows : Windows) (ledger : Ledger N NF) : Prop :=
  ∀ tx ∈ ledger, ∀ part ∈ tx.parts, (windows part.statement).Holds tx.height

/-! ## The sum clause -/

/-- The sum clause for a list of transactions at positions from `k`, each of which
conserves value. -/
theorem sum_deltas_eq_issuance (value : N → ℕ) (issuance : ℕ → ℕ) :
    ∀ (L : List (Tx N NF)) (k : ℕ), (∀ tx ∈ L, tx.Conserves value) →
      (ShieldedPool.all.map fun p => (L.map fun tx => tx.shieldedDelta value p).sum).sum
        + ((L.zipIdx k).map fun q => (issuance q.2 : ℤ) + q.1.transparentDelta).sum
      = ((L.zipIdx k).map fun q => (issuance q.2 : ℤ)).sum
  | [], _, _ => by simp [ShieldedPool.all]
  | tx :: L, k, h => by
      have ih := sum_deltas_eq_issuance value issuance L (k + 1)
        fun tx' htx' => h tx' (List.mem_cons_of_mem _ htx')
      have htx := h tx List.mem_cons_self
      simp only [Tx.Conserves, ShieldedPool.all, List.map_cons, List.map_nil, List.sum_cons,
        List.sum_nil, List.zipIdx_cons] at htx ih ⊢
      linarith

/-- **The balances sum to the issuance.** If every transaction conserves value, then after
every prefix the shielded pools' annotated balances and the transparent pool's balance sum
to the issuance so far. -/
theorem sum_balances_eq_issuance (value : N → ℕ) (issuance : ℕ → ℕ) {ledger : Ledger N NF}
    (h : ∀ tx ∈ ledger, tx.Conserves value) (i : ℕ) :
    (ShieldedPool.all.map fun p => shieldedBalance value ledger p i).sum
      + transparentBalance issuance ledger i = issuanceTotal issuance ledger i :=
  sum_deltas_eq_issuance value issuance (ledger.take i) 0 fun tx htx =>
    h tx (List.mem_of_mem_take htx)

/-! ## Non-negativity

A pool's balance is non-negative when its spends are *covered*: the notes that the first
`i + 1` transactions spend from the pool, leaving out those of value zero, are among the
notes that the first `i` transactions created in it, counted with multiplicity. This is the
Ironwood formalization's Balance-subset conclusion, for each pool. A note of value zero
is left out because a statement need not tie it to the pool's tree. Multiplicity is counted
so that a double spend is not covered.

Covering is where the security arguments are. For each statement, a spend that is not
covered has to compute a break, and of what kind depends on the statement's proof system
and on when it was accepted. Those reductions are not here: this is the conclusion that
they serve. -/

/-- A balance, in terms of the notes created and spent. -/
theorem shieldedBalance_eq (value : N → ℕ) (ledger : Ledger N NF) (p : ShieldedPool) (i : ℕ) :
    shieldedBalance value ledger p i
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
theorem sum_filter_value_ne_zero (value : N → ℕ) (l : List N) :
    ((l.filter fun n => value n ≠ 0).map value).sum = (l.map value).sum := by
  induction l with
  | nil => rfl
  | cons n l ih =>
      by_cases h : value n = 0
      · simpa [h] using ih
      · simpa [h] using ih

/-- A multiset that is contained in another, with multiplicity, has no greater a total. -/
theorem sum_map_le_of_le (value : N → ℕ) {l₁ l₂ : List N}
    (h : (↑l₁ : Multiset N) ≤ ↑l₂) : (l₁.map value).sum ≤ (l₂.map value).sum := by
  obtain ⟨u, hu⟩ := Multiset.le_iff_exists_add.mp h
  have hsum := congrArg (fun s : Multiset N => (s.map value).sum) hu
  simp only [Multiset.map_coe, Multiset.sum_coe, Multiset.map_add, Multiset.sum_add] at hsum
  omega

/-- The notes created by a prefix are among those created by a longer one. -/
theorem sum_createdNotes_mono (value : N → ℕ) (ledger : Ledger N NF) (p : ShieldedPool)
    (i : ℕ) : ((createdNotes (ledger.take i) p).map value).sum
      ≤ ((createdNotes (ledger.take (i + 1)) p).map value).sum := by
  rw [List.take_add, show createdNotes (ledger.take i ++ (ledger.drop i).take 1) p
      = createdNotes (ledger.take i) p ++ createdNotes ((ledger.drop i).take 1) p by
    simp [createdNotes], List.map_append, List.sum_append]
  omega

/-- **Each pool's balance is non-negative**, when its spends are covered: the notes of
nonzero value that the first `i + 1` transactions spend from the pool are among the notes
that the first `i` transactions created in it, with multiplicity. -/
theorem shieldedBalance_nonneg (value : N → ℕ) (ledger : Ledger N NF) {p : ShieldedPool}
    (i : ℕ)
    (hsub : (↑((spentNotes (ledger.take (i + 1)) p).filter fun n => value n ≠ 0) : Multiset N)
      ≤ ↑(createdNotes (ledger.take i) p)) :
    0 ≤ shieldedBalance value ledger p (i + 1) := by
  have h₁ := sum_map_le_of_le value hsub
  rw [sum_filter_value_ne_zero] at h₁
  have h₂ := sum_createdNotes_mono value ledger p i
  rw [shieldedBalance_eq]
  have h : (((spentNotes (ledger.take (i + 1)) p).map value).sum : ℤ)
      ≤ ((createdNotes (ledger.take (i + 1)) p).map value).sum := by
    exact_mod_cast le_trans h₁ h₂
  linarith

/-- **Multi-pool balance integrity from its two halves**: after the first `i + 1`
transactions it holds when every transaction conserves value, every pool's spends are
covered, and consensus keeps the transparent balance non-negative. -/
theorem balanceIntegrityAt_succ (value : N → ℕ) (issuance : ℕ → ℕ) {ledger : Ledger N NF}
    (hcons : ∀ tx ∈ ledger, tx.Conserves value) (i : ℕ)
    (hsub : ∀ p : ShieldedPool,
      (↑((spentNotes (ledger.take (i + 1)) p).filter fun n => value n ≠ 0) : Multiset N)
        ≤ ↑(createdNotes (ledger.take i) p))
    (htrans : 0 ≤ transparentBalance issuance ledger (i + 1)) :
    BalanceIntegrityAt value issuance ledger (i + 1) :=
  ⟨fun p => shieldedBalance_nonneg value ledger i (hsub p), htrans,
    sum_balances_eq_issuance value issuance hcons (i + 1)⟩

end PQZcash.MultiPool
