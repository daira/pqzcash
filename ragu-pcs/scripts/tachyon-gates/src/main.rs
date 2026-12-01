//! Gate and constraint counts of Tachyon's steps at its rank.
//!
//! Each step is counted as the circuit that `ragu_pcd`'s adapter makes of it:
//! the application stage, the oracles, the step's own constraints, the
//! openings and the three padded headers. Ragu's rerandomization step is
//! counted for a transaction's header; `Application::rerandomize` fuses it
//! twice.

use ragu::{
    Rank as _, WalletRank,
    pasta::Pasta,
    pcd::counting::{rerandomize_synthesis_counts, step_synthesis_counts},
};
use tachyon::stamp::proof::{
    HEADER_SIZE, delegation, evidence, output, pool, qr, spend, spendable, summary, transaction,
};

/// The application stage's size: the largest `NUM_STAGED` any registered step
/// declares (`FeeFuse` stages five values).
const STAGE_SIZE: usize = 5;

macro_rules! count {
    ($($step:expr),* $(,)?) => {
        $(
            match step_synthesis_counts::<Pasta, _, WalletRank, HEADER_SIZE>($step, STAGE_SIZE) {
                Ok(counts) => println!(
                    "{:<36} {:>5} gates {:>6} constraints",
                    stringify!($step), counts.num_gates, counts.num_constraints
                ),
                Err(error) => println!("{:<36} error: {error:?}", stringify!($step)),
            }
        )*
    };
}

fn main() {
    println!(
        "budget at Tachyon's rank: {} gates, {} constraints; header {HEADER_SIZE}, stage {STAGE_SIZE}\n",
        WalletRank::n(),
        WalletRank::num_coeffs() - 1,
    );
    // In the order of their registration (`stamp::proof::app`).
    count!(
        delegation::NoteSeed,
        delegation::NullifierDerive,
        pool::UnspentFuse,
        pool::UnspentBind,
        spendable::SpendableInit,
        spendable::SpendableLift,
        output::OutputBind,
        transaction::OutputAction,
        spend::SpendBind,
        transaction::SpendAction,
        transaction::TransactionMerge,
        transaction::TransactionLift,
        delegation::NullifierFuse,
        summary::SummarySeed,
        summary::SummaryAdvance,
        qr::QrSummaryIntake,
        qr::QrIntakeMerge,
        qr::QrIntakeSplit,
        qr::QrSideDescend,
        qr::QrUnspentInit,
        qr::QrBucketSeal,
        qr::QrStampIntakeSeed,
        spendable::QrSpendableInit,
        qr::QrEmptyIntakeSeed,
        pool::UnspentLift,
        evidence::EvidenceTreePairFuse,
        evidence::EvidenceTreeFuse,
        evidence::EvidenceTreeCap,
        evidence::EvidenceTreeDescend,
        evidence::EvidenceTreeOpen,
        evidence::EvidenceTreeLeafPair,
        pool::AnchorSpanSeed,
        pool::AnchorSpanFuse,
        transaction::FeeFuse,
        transaction::ActionMerge,
        transaction::ActionLift,
        transaction::FeeSeed,
        transaction::TransactionUnmerge,
        qr::QrSideSelect,
    );
    match rerandomize_synthesis_counts::<Pasta, transaction::Transaction, WalletRank, HEADER_SIZE>(
        STAGE_SIZE,
    ) {
        Ok(counts) => println!(
            "{:<36} {:>5} gates {:>6} constraints",
            "Rerandomize<Transaction>", counts.num_gates, counts.num_constraints
        ),
        Err(error) => println!("{:<36} error: {error:?}", "Rerandomize<Transaction>"),
    }
}
