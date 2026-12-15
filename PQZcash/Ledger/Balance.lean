/-
Copyright (c) 2026 Post-Quantum Zcash Contributors.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
Authors: Daira-Emma Hopwood
-/
module

public import Mathlib.Algebra.BigOperators.Group.List.Basic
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

## Statements, proof systems, and windows

Each part of a transaction is an instance of a `Statement`. A statement here is a statement
as deployed: it has one proof system, an input pool, an output pool, and a `Window`, the
positions of the ledger from which it is accepted and, if applicable, from which it is
turned off. `WindowsRespected` is the consensus rule that each part is an instance of a
statement whose window holds the transaction's position. Every statement has a position at
which it is turned on, as in Zcash's history. A position is an index into the ledger's
transactions. Consensus turns statements on and off at block heights, and the difference is
glossed over for now.

The positions matter to the arguments and not to this definition. What an extractor's
annotation certifies depends on the proof system, as does the adversary against which it
certifies it. A discrete-logarithm-breaking adversary is assumed to exist only after the
statements whose proof systems it breaks are turned off.

## What is here

The definitions, and the part of the property that is bookkeeping: if every transaction
conserves value, then the balances sum to the issuance after every prefix
(`sum_balances_eq_issuance`). Non-negativity of each shielded pool is the part that
security arguments are for, and it is not here.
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

/-- A statement as deployed: each has one proof system, an input pool, an output pool, and
a window. A statement that was deployed under two proof systems, or for two pools, is two
entries: the Sprout JoinSplit under BCTV14 and under Groth16, and the Action statement in
the Orchard pool and in the Ironwood pool. -/
inductive Statement where
  /-- The Sprout JoinSplit statement, proved with BCTV14. -/
  | sproutJoinSplitBCTV14
  /-- The Sprout JoinSplit statement, proved with Groth16. -/
  | sproutJoinSplitGroth16
  /-- Sapling's Spend and Output statements, taken together. -/
  | saplingSpendOutput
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
  | .sproutJoinSplitGroth16 | .saplingSpendOutput => .groth16
  | .orchardAction | .ironwoodAction => .halo2
  | .ironwoodJoinSplit | .sproutToIronwood | .saplingToIronwood | .orchardToIronwood => .interim

/-- A statement's input pool: the pool that it spends notes from. -/
def Statement.inputPool : Statement → ShieldedPool
  | .sproutJoinSplitBCTV14 | .sproutJoinSplitGroth16 | .sproutToIronwood => .sprout
  | .saplingSpendOutput | .saplingToIronwood => .sapling
  | .orchardAction | .orchardToIronwood => .orchard
  | .ironwoodAction | .ironwoodJoinSplit => .ironwood

/-- A statement's output pool: the pool that it creates notes in. It is the input pool,
except for a ToIronwood statement, whose output pool is the Ironwood pool. -/
def Statement.outputPool : Statement → ShieldedPool
  | .sproutJoinSplitBCTV14 | .sproutJoinSplitGroth16 => .sprout
  | .saplingSpendOutput => .sapling
  | .orchardAction => .orchard
  | .ironwoodAction | .ironwoodJoinSplit | .sproutToIronwood | .saplingToIronwood
  | .orchardToIronwood => .ironwood

/-- One part of a transaction, annotated: the statement of which it is an accepted
instance, and the total value of the notes that it spends and creates, as the witness that
annotates it has them. The pools are the statement's. -/
structure Part where
  statement : Statement
  spent : ℕ
  created : ℕ

/-- The net value that a part adds to a shielded pool, in annotated values. -/
def Part.shieldedDelta (part : Part) (p : ShieldedPool) : ℤ :=
  (if part.statement.outputPool = p then (part.created : ℤ) else 0)
    - (if part.statement.inputPool = p then (part.spent : ℤ) else 0)

/-- A transaction: its parts, and the net value that it adds to the transparent pool, which
is declared. Issuance is not in it. -/
structure Tx where
  parts : List Part
  transparentDelta : ℤ

/-- A ledger: a list of transactions. -/
abbrev Ledger := List Tx

/-- The net value that a transaction adds to a shielded pool, in annotated values. -/
def Tx.shieldedDelta (tx : Tx) (p : ShieldedPool) : ℤ :=
  (tx.parts.map fun part => part.shieldedDelta p).sum

/-- A transaction conserves value: what it adds to the shielded pools and to the
transparent pool sums to zero. -/
def Tx.Conserves (tx : Tx) : Prop :=
  (ShieldedPool.all.map tx.shieldedDelta).sum + tx.transparentDelta = 0

/-- The annotated balance of a shielded pool after the first `i` transactions. -/
def shieldedBalance (ledger : Ledger) (p : ShieldedPool) (i : ℕ) : ℤ :=
  ((ledger.take i).zipIdx.map fun q => q.1.shieldedDelta p).sum

/-- The balance of the transparent pool after the first `i` transactions: the issuance
minted so far, plus what the transactions added. -/
def transparentBalance (issuance : ℕ → ℕ) (ledger : Ledger) (i : ℕ) : ℤ :=
  ((ledger.take i).zipIdx.map fun q => (issuance q.2 : ℤ) + q.1.transparentDelta).sum

/-- The issuance minted by the first `i` transactions. -/
def issuanceTotal (issuance : ℕ → ℕ) (ledger : Ledger) (i : ℕ) : ℤ :=
  ((ledger.take i).zipIdx.map fun q => (issuance q.2 : ℤ)).sum

/-- **Multi-pool balance integrity** after the first `i` transactions. -/
structure BalanceIntegrityAt (issuance : ℕ → ℕ) (ledger : Ledger) (i : ℕ) : Prop where
  /-- Each shielded pool's annotated balance is non-negative. -/
  shielded_nonneg : ∀ p : ShieldedPool, 0 ≤ shieldedBalance ledger p i
  /-- The transparent pool's balance is non-negative. -/
  transparent_nonneg : 0 ≤ transparentBalance issuance ledger i
  /-- The balances sum to the issuance so far. -/
  sum_eq : (ShieldedPool.all.map fun p => shieldedBalance ledger p i).sum
    + transparentBalance issuance ledger i = issuanceTotal issuance ledger i

/-- The positions between which a statement is accepted: from `on`, and before `off` if it
is turned off. -/
structure Window where
  on : ℕ
  off : Option ℕ

/-- Whether a window holds a position. -/
def Window.Holds (w : Window) (i : ℕ) : Prop := w.on ≤ i ∧ ∀ k, w.off = some k → i < k

/-- The window of each statement. -/
abbrev Windows := Statement → Window

/-- The consensus rule for the positions: each part of the transaction at position `i` is
an instance of a statement whose window holds `i`. -/
def WindowsRespected (windows : Windows) (ledger : Ledger) : Prop :=
  ∀ q ∈ ledger.zipIdx, ∀ part ∈ q.1.parts, (windows part.statement).Holds q.2

/-- The sum clause for any list of transactions with their positions, each of which
conserves value. -/
theorem sum_deltas_eq_issuance (issuance : ℕ → ℕ) :
    ∀ L : List (Tx × ℕ), (∀ q ∈ L, q.1.Conserves) →
      (ShieldedPool.all.map fun p => (L.map fun q => q.1.shieldedDelta p).sum).sum
        + (L.map fun q => (issuance q.2 : ℤ) + q.1.transparentDelta).sum
      = (L.map fun q => (issuance q.2 : ℤ)).sum
  | [], _ => by simp [ShieldedPool.all]
  | q :: L, h => by
      have ih := sum_deltas_eq_issuance issuance L fun q' hq' => h q' (List.mem_cons_of_mem _ hq')
      have hq := h q List.mem_cons_self
      simp only [Tx.Conserves, ShieldedPool.all, List.map_cons, List.map_nil, List.sum_cons,
        List.sum_nil] at hq ih ⊢
      linarith

/-- **The balances sum to the issuance.** If every transaction conserves value, then after
every prefix the shielded pools' annotated balances and the transparent pool's balance sum
to the issuance so far. -/
theorem sum_balances_eq_issuance (issuance : ℕ → ℕ) {ledger : Ledger}
    (h : ∀ tx ∈ ledger, tx.Conserves) (i : ℕ) :
    (ShieldedPool.all.map fun p => shieldedBalance ledger p i).sum
      + transparentBalance issuance ledger i = issuanceTotal issuance ledger i :=
  sum_deltas_eq_issuance issuance _ fun q hq =>
    h q.1 (List.mem_of_mem_take (List.fst_mem_of_mem_zipIdx hq))

end PQZcash.MultiPool
