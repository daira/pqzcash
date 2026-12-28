# Integer Folds, Fingerprints, and GKR

Arrange the witness bits as a table $b_{i,j}$ and split the bit sum-check point into row and column
coordinates. The first $r$ coordinates give row weights $a_i$ for $2^r$ rows. The rest give column
weights $c_j$. The bit sum-check treats arithmetic pad positions and bits outside the arithmetic
prefix as zero. The witness evaluation has the form $\sum_j c_j \sum_i a_i \, b_{i,j}$. The bits in
each column select which row weights to add. The opening scales the column weights by the terminal
weight. With 16 row coordinates, the all-zero row has weight
$\prod_{k=0}^{15} (1 - r_{\mathrm{row},k})$ in every column.

## fp64 coordinates

The opening lifts the two base-field coordinates of each row weight $a_i$ to integers. For each
arithmetic column $j$ and coordinate $k$, the fold is $s_{j,k} = \sum_i d_{i,k} \, b_{i,j}$, where
$d_{i,k}$ is the lifted coordinate. Modulo $q$, the two folds of a column are the coordinates of
$\sum_i a_i \, b_{i,j}$. The prover sends these **row folds** XORed with committed pads. They depend
on the evaluation point. The **bridge sums** $S_k$ come from the slot and weight digits before the
bit sum-check.

## Prime fingerprints and product checks

Recombining the bridge sums gives the claimed Pallas weighted sum, including the corrections for the
Pallas masks. The prover lifts that congruence to a bounded integer equality of the form
$U - V = kp$, where $p$ is the Pallas modulus and $k$ is the quotient. It binds the masked quotient
before the transcript samples three distinct 64-bit primes. The verifier checks the same equality
modulo each prime. The prover sends a masked quotient per prime and one for each fp64 coordinate
congruence. The latter two check the fp64 endpoint using row folds, column weights, and pad
corrections.

Let $g$ generate $B^\times$, of order $2^{128} - 1$. A row fold satisfies

$$
g^{s_{j,k}} = \prod_i \bigl(1 + (g^{d_{i,k}} - 1) \, b_{i,j}\bigr).
$$

The bounds keep the integer exponent below the group order. Hinoki uses committed pad factors for
the masked row sums and auxiliary product trees for the bridge congruences. GKR batches the roots
and uses sum-check to move from parent products to child evaluations. The leaf factors are affine in
bits, so the endpoint is a binary weighted sum over witness and pad bits.
