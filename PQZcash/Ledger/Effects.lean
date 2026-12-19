/-
Copyright (c) 2026 Zcash Protocol Developers.
Released under the Apache License, Version 2.0, or the MIT license, at your option,
as described in the files LICENSE-APACHE and LICENSE-MIT.
-/
module

public import PQZcash.Ledger.Model

/-!
# Effects: the notes that a ledger creates and spends

The effects of a ledger are read off its witnesses, as in `Zcash/Security/Ledger/Effects.lean`
of zcash/ironwood. A description creates the notes of its outputs in its statement's output
pool, and spends the notes of its spends from its statement's input pool. The notes are those
of the annotation.
-/

@[expose] public section

namespace PQZcash.Ledger.Model

variable {N NF : Type}

/-- The notes that a bundle spends from a pool. -/
def Bundle.spentNotes (b : Bundle N NF) (p : ShieldedPool) : List N :=
  b.descriptions.flatMap fun d => if d.statement.inputPool = some p then d.spends else []

/-- The notes that a bundle creates in a pool. -/
def Bundle.createdNotes (b : Bundle N NF) (p : ShieldedPool) : List N :=
  b.descriptions.flatMap fun d => if d.statement.outputPool = some p then d.outputs else []

/-- The notes that a transaction spends from a pool. -/
def Tx.spentNotes (tx : Tx N NF) (p : ShieldedPool) : List N :=
  tx.bundles.flatMap fun b => b.spentNotes p

/-- The notes that a transaction creates in a pool. -/
def Tx.createdNotes (tx : Tx N NF) (p : ShieldedPool) : List N :=
  tx.bundles.flatMap fun b => b.createdNotes p

/-- The notes that a ledger spends from a pool, in order. -/
def spentNotes (ledger : TxLedger N NF) (p : ShieldedPool) : List N :=
  ledger.flatMap fun tx => tx.spentNotes p

/-- The notes that a ledger creates in a pool, in order. -/
def createdNotes (ledger : TxLedger N NF) (p : ShieldedPool) : List N :=
  ledger.flatMap fun tx => tx.createdNotes p

end PQZcash.Ledger.Model
