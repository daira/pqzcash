# Bonsai

Bonsai [\[Bonsai\]](#ref-bonsai), or ZPQ-SHA2-160, is an experimental stateless hash-based
signature proposed for Zcash's transparent outputs. It would authorize a spend exactly as
[leanSPHINCS](auth-leansphincs.md) does: the signature is made outside the proof over the same
[transaction digest](auth-leansphincs.md#the-message), and is verified inside the transaction's
proof. This page gives what its verifier costs there.

Bonsai's authors state that its parameter set has no security proof and no outside review. The
figures here are from its specification at revision <!--fig:bonsai_rev-->1459046<!--/fig--> of its
repository.

## The signature

Bonsai's nodes are 160 bits. Its hashes are SHA-256 and SHA-512, each truncated to 20 bytes. It has
a FORS of 18 trees of height 10, and a hypertree of three layers, of heights 16, 8, and 8 from the
top. A key may make $2^{21}$ signatures, or $2^{28}$ where the signer builds the whole top tree. A
signature is <!--fig:bonsai_sig_bytes-->7,812<!--/fig--> bytes,
against <!--fig:leansphincs_sig_bytes-->4,276<!--/fig--> for leanSPHINCS's pruned key.

The one-time signature at each layer is 53 chains of seven steps with a fixed sum of digits, the
construction WOTS+C [\[KHRY22\]](#ref-khry22). The signer searches for a counter under which the
signed node's 53 digits sum to 232, and there are no checksum chains. So every signature takes the
same work to verify: <!--fig:bonsai_layer_steps-->139<!--/fig--> chain steps a layer.

## The verifier in the circuit

| Call | Hash | Calls | Compressions each |
|---|---|---:|---:|
| a chain step | SHA-256 | <!--fig:bonsai_chain_steps-->417<!--/fig--> | 1 |
| a FORS leaf | SHA-256 | 18 | 1 |
| a layer's digit hash | SHA-256 | 3 | 2 |
| a tree's parent | SHA-512 | <!--fig:bonsai_tree_parents-->212<!--/fig--> | 1 |
| the hash of the FORS roots | SHA-512 | 1 | 4 |
| a one-time public key | SHA-512 | 3 | 9 |
| the message digest's two stages | SHA-512 | 2 | 2 |
| the public seed's first block | each | 1 | 1 |

A chain step or a tree's parent begins with the public seed, padded to a whole block. That block's
compression is done once for each hash, and every such call after it starts from the result. In a
circuit the seed is a private witness, so those two compressions are in the circuit. In all a
verification is <!--fig:bonsai_sha256_compressions-->442<!--/fig--> compressions of SHA-256
and <!--fig:bonsai_sha512_compressions-->248<!--/fig--> of SHA-512.

Three things set the cost in Kishu beyond those counts:

- A call's digest is truncated to 160 bits, so its last compression outputs five of SHA-256's
  eight words, or three of SHA-512's, and the others are not computed.
- The signature's bytes are committed as bits, <!--fig:bonsai_signature_bits-->62,496<!--/fig--> of
  them. SHA-2's message schedule XORs its message words, where BLAKE3 only adds them, so they
  cannot be tribits.
- Which chain each of a layer's steps belongs to depends on the digits. The cost of giving the
  steps to their chains is not counted, as it is not for leanSPHINCS's chains, which have a fixed
  sum too.

The SHA-256 compressions are <!--fig:bonsai_sha256_digits-->6.7 million<!--/fig--> digits and the
SHA-512 ones <!--fig:bonsai_sha512_digits-->9.5 million<!--/fig-->. [Conventional
hashes](kishu-circuits.md#conventional-hashes) gives how a compression of each is costed; neither
count is taken from a circuit.

## The cost

A Zoodles transaction of two spends by Bonsai and two outputs
is <!--fig:app_zoodles_bonsai_kishu-->16.5 million<!--/fig--> of Kishu's digits. At the frontier
page's default floor, with zero knowledge, Kishu proves it
in <!--fig:tx_zoodles_bonsai_kishu_zk_s-->0.381<!--/fig--> s on one core,
in <!--fig:tx_zoodles_bonsai_kishu_zk_steps-->2<!--/fig--> steps of a step
of <!--fig:tx_zoodles_bonsai_kishu_zk_rank-->$1.125 \times 2^{23}$<!--/fig--> digits. <!--guard:bonsai_between:17b5c4-->That
is more than the same transaction with leanSPHINCS over BLAKE3,
at <!--fig:tx_zoodles_leansphincs_blake3_kishu_zk_s-->0.0990<!--/fig--> s, and less than with
[BLINCS](auth-blincs.md), at <!--fig:tx_zoodles_blincs_kishu_zk_s-->1.60<!--/fig--> s.<!--/guard-->
The frontier page's transaction list has the Bonsai transaction, so that its cost can be seen under
any family and floor.

Bonsai's own hashes do not change with the proof system's security floor.

## The verifier alone

A signature may be verified in a proof of its own, beside the proof of the statement that it
authorizes. The verifier is then a circuit by itself, and the frontier page's transaction list has
it. In Kishu it is <!--fig:app_bonsai_kishu-->16.2 million<!--/fig--> digits. With zero knowledge,
in one step on one core:

| Floor | Step | Time | Proof |
|---|---|---|---|
| 170 bits | <!--fig:tx_bonsai_level3_one_step_rank-->$1.125 \times 2^{24}$<!--/fig--> digits | <!--fig:tx_bonsai_level3_one_step_s-->0.585<!--/fig--> s | <!--fig:tx_bonsai_level3_one_step_kb-->89 kbytes<!--/fig--> |
| 147 bits | <!--fig:tx_bonsai_one_step_rank-->$2^{24}$<!--/fig--> digits | <!--fig:tx_bonsai_one_step_s-->0.493<!--/fig--> s | <!--fig:tx_bonsai_one_step_kb-->76 kbytes<!--/fig--> |

At the 170-bit floor that
is <!--guard:bonsai_over_ironwood_joinsplit:02e4fc--><!--fig:bonsai_over_ironwood_joinsplit_x-->2.6<!--/fig-->
times the one step of [the IronwoodJoinSplit](statement-ironwood-joinsplit.md).<!--/guard-->

## Other hashes

Two variants of Bonsai give what other hashes would cost: BLAKE2s or BLAKE3 in place of SHA-256,
each with BLAKE2b-512 in place of SHA-512. They are this study's, for costing only, and have no
specification and no analysis. Each keeps every message as it is, the public seed's padded block
included, and truncates a digest as Bonsai does.

None of the three hashes pads a length into a message. So the hash of the FORS roots and each of the
message digest's two stages take a compression fewer, and a verification
is <!--fig:bonsai_blake2b_compressions-->245<!--/fig--> compressions of BLAKE2b where it
is <!--fig:bonsai_sha512_compressions-->248<!--/fig--> of SHA-512. The signature's bytes are
tribits, since these hashes only add their message words.

With zero knowledge, in one step on one core:

| Hashes | Digits | Time, 170 bits | Time, 147 bits |
|---|---|---|---|
| SHA-256 and SHA-512, as specified | <!--fig:app_bonsai_kishu-->16.2 million<!--/fig--> | <!--fig:tx_bonsai_level3_one_step_s-->0.585<!--/fig--> s | <!--fig:tx_bonsai_one_step_s-->0.493<!--/fig--> s |
| BLAKE2s and BLAKE2b-512 | <!--fig:app_bonsai_blake2_kishu-->16.5 million<!--/fig--> | <!--fig:tx_bonsai_blake2_level3_one_step_s-->0.550<!--/fig--> s, <!--fig:tx_bonsai_blake2_level3_saving_pct-->6<!--/fig-->% less | <!--fig:tx_bonsai_blake2_one_step_s-->0.457<!--/fig--> s, <!--fig:tx_bonsai_blake2_saving_pct-->7<!--/fig-->% less |
| BLAKE3 and BLAKE2b-512 | <!--fig:app_bonsai_blake3_kishu-->14.4 million<!--/fig--> | <!--fig:tx_bonsai_blake3_level3_one_step_s-->0.468<!--/fig--> s, <!--fig:tx_bonsai_blake3_level3_saving_pct-->20<!--/fig-->% less | <!--fig:tx_bonsai_blake3_one_step_s-->0.400<!--/fig--> s, <!--fig:tx_bonsai_blake3_saving_pct-->19<!--/fig-->% less |

Each
variant <!--guard:bonsai_variants_cheaper:eeaebd-->costs less than Bonsai as specified, and the one
with BLAKE3 less than the one with BLAKE2s.<!--/guard--> The proofs are the same sizes as those of
Bonsai as specified.

## References

- <a id="ref-bonsai"></a>[Bonsai] Valar Group. Bonsai (ZPQ-SHA2-160): experimental hash-based
  signatures for Zcash transparent outputs. 2026. <https://github.com/valargroup/bonsai>. Its
  specification, `docs/spec.md`, for the hash calls.
- <a id="ref-khry22"></a>[KHRY22] Mikhail Kudinov, Andreas Hülsing, Eyal Ronen, Eylon Yogev.
  SPHINCS+C: Compressing SPHINCS+ With (Almost) No Cost. IEEE Symposium on Security and Privacy
  2023. <https://eprint.iacr.org/2022/778>
