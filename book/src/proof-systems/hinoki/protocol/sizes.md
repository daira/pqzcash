# Sizes and Parameter Choices

The commitment domain is the smallest power of two that covers both the packed grid and the data
words plus 3,072 compact pads. **Columns** gives the arithmetic and total column counts. **Final
words** gives the transmitted and full folded lengths. **Queries** lists the number of distinct rows
opened in the first and second trees.

| Circuit | Columns | Data words | Domain words | Second fold | Final words | Queries |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Bonsai payment 2×2 | 36/128 | 60,599 | 65,536 | 16× | 249/256 | 37, 28 |
| Bonsai payment 5×5 | 77/256 | 98,839 | 131,072 | 16× | 399/512 | 35, 27 |
| Signed recovery 2×2 | 37/64 | 30,916 | 65,536 | 8× | 266/512 | 32, 25 |
| Signed recovery 5×5 | 79/256 | 69,332 | 131,072 | 8× | 566/1,024 | 33, 26 |
| Key switch authorization | 16/64 | 3,692 | 8,192 | 8× | 53/64 | 54, 32 |
| Ironwood key switch validity 10×2 | 125/256 | 114,581 | 131,072 | 16× | 460/512 | 37, 28 |
| Orchard key switch (10 inputs) | 138/256 | 125,201 | 131,072 | 8× | 1,003/1,024 | 37, 28 |
| Sapling withdrawal (2 inputs) | 98/128 | 51,931 | 65,536 | 8× | 430/512 | 36, 28 |

All eight keys use a 16× first fold. A first-level query carries 16 words. For a second fold of size
$s$, each final-level query transmits $s - 1$ words and a 32-byte salt. The verifier reconstructs
the lane with the first nonzero fold weight. Merkle proofs and fold messages also contribute to the
proof size.

The prover folds a dense vector of weights. The verifier reads the initial weights once and defers
the additional evaluations until the terminal check. FRI's proximity test uses repeated folding with
polylogarithmic verifier work in the committed codeword size.
