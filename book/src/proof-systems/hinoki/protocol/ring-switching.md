# Binary Sum-Check and Ring Switching

If the circuit has binary bits, the prover runs a masked binary gate sum-check after GKR. It
reduces ordinary products first, then any temporary product layers from deepest to shallowest. One
challenge block batches four mask checks per layer. The verifier includes any separated cell
bindings and batches the binary claim with the GKR leaf claim. Other circuits use the GKR claim
alone.

A binary opening sum-check reduces this weighted sum to an evaluation of the unpacked bits at a
point $z$ over $B$, with mask corrections.

Split $z$ into the seven coordinates for a bit within a word and the remaining word-address
coordinates. For the packed witness and arithmetic pads, let $e_i$ be the word interpolation weight
and $\ell_j$ the bit interpolation weight. Define the $\Ftwo$-linear map
$L(M_i) = \sum_j \ell_j \, b_{128i+j}$. The unmasked evaluation is $u = \sum_i e_i \, L(M_i)$.

Write $e_i = \sum_k \beta_k \, e_{i,k}$ with binary $e_{i,k}$. The 128 tensor slices are
$s_k = \sum_i e_{i,k} M_i$. Each slice is the XOR of the words selected by one bit of the word
weights, and $u = \sum_k \beta_k \, L(s_k)$. The prover keeps the slices local.

The terminal weight scales the bit weights $\ell_j$. The product of the coordinates of $z$ scales
the inherited mask weights. The opening sum-check adds its own mask corrections.

Using trace packing (Frigo and shelat), the prover sends 128 trace-zero field elements, one per bit
of the claimed evaluation. It computes them from the slices and masks them with committed seeds. The
verifier checks the 128 traces before sampling 128 batch weights. The prover sends a blinded linear
combination of the seeds. The verifier samples a fresh challenge and batches the checks into one
packed claim $\sum_i q_i M_i = t$. The claim covers the witness words, sum-check masks, trace seeds,
and two blinding words.
