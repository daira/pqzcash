# Zero Knowledge

Hinoki and Longfellow both mask sum-check messages with additive pads and commit to pads alongside
the witness. Longfellow pads the Ligero rows, salts its Merkle leaves, and proves constraints on the
padded transcript. Hinoki salts only the leaves of its second BEEP tree. It uses committed
multiplication triples for masked products and batches the resulting checks into the BitZ and BEEP
opening. For fewer than four terminal products, each triple gets its own sacrifice check. Otherwise
a single check covers the batch.

Pallas and fp64 sum-checks use additive masks. Committed bit pads mask bridge sums, row folds, and
quotients. The bridge-sum pads enter both the Pallas fingerprints and the fp64 terminal check.
Binary gates, GKR, and ring switching carry pad corrections.

The compact BEEP mask uses 3,072 random pad words. Each data word draws a scaled pad from another
lane. Pads are distinct within a lane and may be reused across lanes. The disclosure count includes
one extra 16-word row for the unsalted first tree.

BitZ's reported instantiation in §7.3 omits zero knowledge. BEEP §4.2 adapts Zook's folding and code
switching (ePrint 2026/391) without its zero-knowledge layer.
