# BEEP Authentication

BEEP extends the weights to $\widetilde M$ so the pad terms cancel, then batches the packed claim
with the two initial binding evaluations. In each fold, the prover sends DEEP evaluations and the
constant and quadratic coefficients of the fold polynomial $h$. The verifier recovers the linear
coefficient from the condition that $h(0) + h(1)$ equals the current claim.

Both parties derive a fold challenge $x$. The verifier rejects $x = 0$ on the first fold. Each
message pair $(a, b)$ becomes $(1 - x)a + xb$. The weights fold at the same challenge. The
verifier batches $h(x)$ with the interpolated DEEP evaluations.

1. **Intermediate commitment.** After four folds, the prover encodes the
   smaller message and sends a Merkle root and binding evaluations.
   The verifier authenticates sampled rows from the prior codeword and folds
   their 16 lanes. Those expected evaluations join the next packed claim.
2. **Final message.** After three or four more folds, the prover sends the
   occupied prefix of the final message. The verifier restores the zero
   suffix, computes the final inner product, and checks the folds at sampled
   positions under the intermediate root.

The verifier checks Fiat–Shamir challenges, proof-of-work messages, and Merkle multiproofs. The
public target $t$ is the inner product authenticated under $R_0$.
