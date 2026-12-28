# Packing and Commitment

Write $b_a \in \{0, 1\}$ for the bit at Boolean address $a \in \{0, 1\}^m$. For a field $T$ used in
the proof, its multilinear extension is

$$
\begin{gathered}
\mathrm{W}_T(x) = \sum_{a \in \{0,1\}^m} b_a\, \mathrm{eq}_T(x, a), \\[4pt]
\mathrm{eq}_T(x, a) = \prod_{k=0}^{m-1}
\begin{cases} 1 - x_k & \text{if } a_k = 0 \\ x_k & \text{if } a_k = 1 \end{cases}.
\end{gathered}
$$

The prover packs each group of 128 bits into one element of $B$. With $\beta_j$ the binary basis
element at bit position $j$, the packed word is $M_i = \sum_{j=0}^{127} b_{128i+j}\, \beta_j$.

The prover keeps the words through the last arithmetic pad and appends masks for GKR, any binary
circuit, the opening sum-check, and ring switching. The resulting vector $M$ has length
`data_words`. The compact mask mixes in 3,072 random pad words and extends the message to a power of
two, giving $\widetilde M$.

The prover interleaves $\widetilde M$ into $L = 16$ lanes. Each lane holds a polynomial in the
additive FFT basis, which the encoder evaluates on the expanded domain. At rate $\rho$, a masked
message of $N$ words yields $\frac{N}{\rho}$ field symbols in $\frac{N}{\rho L}$ rows. The prover
hashes each row with BLAKE2s-256, without a salt, and sends the Merkle root $R_0$. Only the second
BEEP tree uses salts, 32 bytes per leaf from a keyed BLAKE2Xs stream.

The root, six-byte opening frame, number of data words, and compact mixer seed determine two
evaluation points. The prover sends the seed and both evaluations of $\widetilde M$ in the encoder
basis. These claims enter the transcript before the circuit challenges and are authenticated by
BEEP.
