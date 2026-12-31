# Bonsai

Bonsai [\[Bonsai\]](#ref-bonsai) is the stateless hash-based signature that Zcash's transparent
outputs can be spent with since NU8 [\[ZIP-280\]](#ref-zip280). In a shielded protocol it would
authorize a spend exactly as [leanSPHINCS](auth-leansphincs.md) does: the signature is made outside
the proof over the same [transaction digest](auth-leansphincs.md#the-message), and is verified
inside the transaction's proof. This page gives what its verifier costs there.

Bonsai is specified in ZIP 274 [\[ZIP-274\]](#ref-zip274), with BLAKE2s and BLAKE2b-512 as its
hashes. It has been audited by OtterSec and by Zellic.

This page's counts were made from revision <!--fig:bonsai_rev-->1459046<!--/fig--> of the scheme's
repository, before the ZIP. That revision's specification had SHA-256 and SHA-512 as its hashes,
under the name ZPQ-SHA2-160, and its authors stated there that the parameter set had no security
proof. The counts here are for the hashes that the ZIP has: BLAKE2s in place of SHA-256, and
BLAKE2b-512 in place of SHA-512. The messages and the truncation of digests are taken to be that
revision's. They have not been compared with the ZIP.

## The signature

Bonsai's nodes are 160 bits. Its hashes are BLAKE2s and BLAKE2b-512, each truncated to 20 bytes. It
has a FORS of 18 trees of height 10, and a hypertree of three layers, of heights 16, 8, and 8 from
the top. A key may make $2^{21}$ signatures, or $2^{28}$ where the signer builds the whole top tree.
A signature is <!--fig:bonsai_sig_bytes-->7,812<!--/fig--> bytes,
against <!--fig:leansphincs_sig_bytes-->4,276<!--/fig--> for leanSPHINCS's pruned key.

The one-time signature at each layer is 53 chains of seven steps with a fixed sum of digits, the
construction WOTS+C [\[KHRY22\]](#ref-khry22). The signer searches for a counter under which the
signed node's 53 digits sum to 232, and there are no checksum chains. So every signature takes the
same work to verify: <!--fig:bonsai_layer_steps-->139<!--/fig--> chain steps a layer.

## The verifier in the circuit

| Call | Hash | Calls | Compressions each |
|---|---|---:|---:|
| a chain step | BLAKE2s | <!--fig:bonsai_chain_steps-->417<!--/fig--> | 1 |
| a FORS leaf | BLAKE2s | 18 | 1 |
| a layer's digit hash | BLAKE2s | 3 | 2 |
| a tree's parent | BLAKE2b | <!--fig:bonsai_tree_parents-->212<!--/fig--> | 1 |
| the hash of the FORS roots | BLAKE2b | 1 | 3 |
| a one-time public key | BLAKE2b | 3 | 9 |
| the message digest's two stages | BLAKE2b | 2 | 1 |
| the public seed's first block | each | 1 | 1 |

A chain step or a tree's parent begins with the public seed, padded to a whole block. That block's
compression is done once for each hash, and every such call after it starts from the result. In a
circuit the seed is a private witness, so those two compressions are in the circuit. In all a
verification is <!--fig:bonsai_blake2s_compressions-->442<!--/fig--> compressions of BLAKE2s
and <!--fig:bonsai_blake2b_compressions-->245<!--/fig--> of BLAKE2b.

Three things set the cost in Kishu beyond those counts:

- A call's digest is truncated to 160 bits, so its last compression outputs five of BLAKE2s's
  eight words, or three of BLAKE2b's, and the others are not computed.
- The signature's bytes are committed as
  tribits, <!--fig:bonsai_signature_tribits-->20,832<!--/fig--> of them, since BLAKE2 only adds its
  message words.
- Which chain each of a layer's steps belongs to depends on the digits. The cost of giving the
  steps to their chains is not counted, as it is not for leanSPHINCS's chains, which have a fixed
  sum too.

The BLAKE2s compressions are <!--fig:bonsai_blake2s_digits-->7.1 million<!--/fig--> digits and the
BLAKE2b ones <!--fig:bonsai_blake2b_digits-->9.4 million<!--/fig-->. [Conventional
hashes](kishu-circuits.md#conventional-hashes) gives how a compression of each is costed; neither
count is taken from a circuit.

## The cost

A Zoodles transaction of two spends by Bonsai and two outputs
is <!--fig:app_zoodles_bonsai_kishu-->16.7 million<!--/fig--> of Kishu's digits. At the frontier
page's default floor, with zero knowledge, Kishu proves it
in <!--fig:tx_zoodles_bonsai_kishu_zk_s-->0.782<!--/fig--> s on one core,
in <!--fig:tx_zoodles_bonsai_kishu_zk_steps-->3<!--/fig--> steps of a step
of <!--fig:tx_zoodles_bonsai_kishu_zk_rank-->$1.625 \times 2^{22}$<!--/fig--> digits.
That <!--guard:bonsai_between:17b5c4-->is more than the same transaction with leanSPHINCS over
BLAKE3, at <!--fig:tx_zoodles_leansphincs_blake3_kishu_zk_s-->0.372<!--/fig--> s, and less than
with [BLINCS](auth-blincs.md),
at <!--fig:tx_zoodles_blincs_kishu_zk_s-->2.56<!--/fig--> s.<!--/guard--> BitZ with zero knowledge
proves the Bonsai transaction in <!--fig:tx_zoodles_bonsai_bitz_zk_s-->0.625<!--/fig--> s, and Flock
in <!--fig:tx_zoodles_bonsai_flock_s-->1.29<!--/fig--> s. The frontier page's transaction list has
it, so that its cost can be seen under any family and floor.

Bonsai's own hashes do not change with the proof system's security floor.

## The verifier alone

A signature may be verified in a proof of its own, beside the proof of the statement that it
authorizes. The verifier is then a circuit by itself, and the frontier page's transaction list has
it. It is <!--fig:app_bonsai_kishu-->16.5 million<!--/fig--> digits in
Kishu, <!--fig:app_bonsai_bitz-->15.5 million<!--/fig--> bits in BitZ,
and <!--fig:app_bonsai_flock-->15.5 million<!--/fig--> AND gates in Flock. Kishu and BitZ in one
proof, with [no proof-carrying data](pareto-template.html#no-pcd), and Flock at its best
configuration, at the 147-bit floor with zero knowledge, on one core:

| Proof system | Steps | Time | Proof |
|---|---|---|---|
| Kishu, in one proof | 1 | <!--fig:tx_bonsai_one_step_s-->0.958<!--/fig--> s | <!--fig:tx_bonsai_one_step_kb-->76 kbytes<!--/fig--> |
| BitZ, in one proof | <!--fig:tx_bonsai_bitz_zk_steps-->1<!--/fig--> | <!--fig:tx_bonsai_bitz_zk_s-->0.108<!--/fig--> s | <!--fig:tx_bonsai_bitz_zk_kb-->342 kbytes<!--/fig--> |
| Flock with ARC | <!--fig:tx_bonsai_flock_zk_steps-->4<!--/fig--> | <!--fig:tx_bonsai_flock_zk_s-->1.29<!--/fig--> s | <!--fig:tx_bonsai_flock_zk_kb-->378 kbytes<!--/fig--> |

A deployment with no proof-carrying data proves the verifier in one step, with no merge, and makes
the opening proof itself. <!--guard:bonsai_one_step:cff260-->Kishu's row and BitZ's are such a
proof, Flock has no configuration that proves the verifier in one step, and BitZ's takes the least
time.<!--/guard--> BitZ's time is probably optimistic, as [the IronwoodJoinSplit's
page](statement-ironwood-joinsplit.md#what-it-costs-to-prove) explains. The 170-bit floor is a
lattice floor: BitZ and Flock are hash-based and have no level that matches it. Kishu in one proof
at each floor:

| Floor | Step | Time | Proof |
|---|---|---|---|
| 170 bits | <!--fig:tx_bonsai_level3_one_step_rank-->$2^{24}$<!--/fig--> digits | <!--fig:tx_bonsai_level3_one_step_s-->1.02<!--/fig--> s | <!--fig:tx_bonsai_level3_one_step_kb-->89 kbytes<!--/fig--> |
| 147 bits | <!--fig:tx_bonsai_one_step_rank-->$2^{24}$<!--/fig--> digits | <!--fig:tx_bonsai_one_step_s-->0.958<!--/fig--> s | <!--fig:tx_bonsai_one_step_kb-->76 kbytes<!--/fig--> |

At the 170-bit floor that
is <!--guard:bonsai_over_ironwood_joinsplit:2e9d0b--><!--fig:bonsai_over_ironwood_joinsplit_x-->2.7<!--/fig-->
times Kishu's one proof of [the IronwoodJoinSplit](statement-ironwood-joinsplit.md).<!--/guard-->

## Other hashes

Three variants give what other hashes would cost, each against Bonsai: the specification's SHA-256
and SHA-512; BLAKE3 in place of BLAKE2s; and BLAKE2b-256 in place of BLAKE2s. The variants with
BLAKE3 and with BLAKE2b-256 are this study's, for costing only, and have no specification and no
analysis. Each keeps every message as it is, the public seed's padded block included, and truncates
a digest as Bonsai does.

SHA-2 pads a length into a message. So with SHA-512 the hash of the FORS roots and each of the
message digest's two stages take a compression
more, <!--fig:bonsai_sha512_compressions-->248<!--/fig--> in all where BLAKE2b
takes <!--fig:bonsai_blake2b_compressions-->245<!--/fig-->. In Kishu the signature's bytes are bits
with SHA-2, since its message schedule XORs its message words. With BLAKE2b-256 a layer's digit hash
fits one block, so there are <!--fig:bonsai_blake2b_narrow_compressions-->439<!--/fig-->
compressions of the narrow hash where BLAKE2s
takes <!--fig:bonsai_blake2s_compressions-->442<!--/fig-->, but each is a compression of BLAKE2b.

With zero knowledge, on one core, Kishu and BitZ in one proof where one step holds the verifier,
and Flock at its best configuration:

| Hashes | Kishu, 170 bits | Kishu, 147 bits | BitZ, 147 bits | Flock, 147 bits |
|---|---|---|---|---|
| BLAKE2s and BLAKE2b-512: Bonsai | <!--fig:tx_bonsai_level3_one_step_s-->1.02<!--/fig--> s | <!--fig:tx_bonsai_one_step_s-->0.958<!--/fig--> s | <!--fig:tx_bonsai_bitz_zk_s-->0.108<!--/fig--> s | <!--fig:tx_bonsai_flock_zk_s-->1.29<!--/fig--> s |
| SHA-256 and SHA-512 | <!--fig:tx_bonsai_sha2_level3_one_step_s-->1.07<!--/fig--> s, <!--fig:tx_bonsai_sha2_level3_more_pct-->5<!--/fig-->% more | <!--fig:tx_bonsai_sha2_one_step_s-->1.01<!--/fig--> s, <!--fig:tx_bonsai_sha2_more_pct-->5<!--/fig-->% more | <!--fig:tx_bonsai_sha2_bitz_zk_s-->1.25<!--/fig--> s | <!--fig:tx_bonsai_sha2_flock_zk_s-->1.93<!--/fig--> s |
| BLAKE3 and BLAKE2b-512 | <!--fig:tx_bonsai_blake3_level3_one_step_s-->0.920<!--/fig--> s, <!--fig:tx_bonsai_blake3_level3_saving_pct-->10<!--/fig-->% less | <!--fig:tx_bonsai_blake3_one_step_s-->0.869<!--/fig--> s, <!--fig:tx_bonsai_blake3_saving_pct-->9<!--/fig-->% less | <!--fig:tx_bonsai_blake3_bitz_zk_s-->0.108<!--/fig--> s | <!--fig:tx_bonsai_blake3_flock_zk_s-->1.29<!--/fig--> s |
| BLAKE2b-256 and BLAKE2b-512 | <!--fig:tx_bonsai_blake2b_level3_one_step_s-->1.48<!--/fig--> s, <!--fig:tx_bonsai_blake2b_level3_more_pct-->45<!--/fig-->% more | <!--fig:tx_bonsai_blake2b_one_step_s-->1.39<!--/fig--> s, <!--fig:tx_bonsai_blake2b_more_pct-->46<!--/fig-->% more | <!--fig:tx_bonsai_blake2b_bitz_zk_s-->1.25<!--/fig--> s | <!--fig:tx_bonsai_blake2b_flock_zk_s-->1.93<!--/fig--> s |

In Kishu <!--guard:bonsai_variants_kishu:a250c7-->the variant with BLAKE3 costs less than Bonsai,
the one with SHA-256 and SHA-512 more, and the one with BLAKE2b-256 more again.<!--/guard--> In BitZ
and in Flock <!--guard:bonsai_variants_others:3a18ad-->the variant with BLAKE3 costs the same as
Bonsai, and the other two cost more. In BitZ those two do not fit one step, and are two steps with
proof-carrying data.<!--/guard--> A difference in Flock is in whole steps.

## Bonsai Lite

Bonsai Lite [\[BonsaiLite\]](#ref-bonsailite) is a second profile of the scheme, with smaller
parameters. It is the construction of ZIP 274 with other values. It has a FORS, one-time signatures
with a fixed sum of digits, and a pruned hypertree, and each role keeps its hash.

It is experimental. Its authors describe it as opt-in and pending independent review. They have not
yet established its security level, or how many signatures a key may make. They say that Bonsai's
signing budgets and formal results do not carry over to it.

The table has the profile as its own first release has it, which is version 0.1.0-alpha.1 of the
package `zpq-blake2-144`. An earlier form was released in version 0.5.0-alpha.1 of Bonsai's own
package. It had 18 FORS trees, a top layer of height 11, six bits of the message digest that had to
be zero, and signatures of 9,134 bytes. Keys and signatures of that form do not verify under the
profile.

| | Bonsai | Bonsai Lite |
|---|---|---|
| Node | 20 bytes | 18 bytes |
| Public key | 40 bytes | 36 bytes |
| FORS | 18 trees of height 10 | 17 trees of height 10 |
| Hypertree layers, from the top | heights 16, 8, and 8 | heights 12 and 9 |
| Live heights of a regular key, from the top | 9, 7, and 7 | 10 and 7 |
| Bits of the message digest that have to be zero | none | 5 |
| One-time signature | 53 chains of seven steps, with digits that sum to 232 | 144 chains of one step, with digits that sum to 91 |
| Signature | 7,812 bytes | 8,954 bytes |

A verifier of Bonsai Lite does less chain work and more of the rest. Its digits are bits, and a
chain is hashed once where its digit is zero. So a layer takes 53 chain steps where a layer of
Bonsai takes <!--fig:bonsai_layer_steps-->139<!--/fig-->, and there are two layers where Bonsai has
three. Against that, a one-time key has 144 chain ends to hash together where a key of Bonsai
has 53.

The two profiles are not separated by the personalizations of their hashes, which are Bonsai's in
both. A key or a signature does not carry a mark of its profile either. So an application has to
choose the verifier from the protocol that it implements.

A prototype of a statement for the interim protocol verifies a Bonsai Lite signature in its circuit
[\[Payment\]](#ref-payment). An address commits to a hash of a Bonsai Lite public key. One signature
over the transaction's digest and a range of its inputs verifies under that key, whatever the number
of inputs. The key and the signature stay private. That prototype verifies the profile of the table.

The counts on the rest of this page are for Bonsai.

A verification of Bonsai Lite is <!--fig:bonsai_lite_blake2s_compressions-->317<!--/fig-->
compressions of BLAKE2s and <!--fig:bonsai_lite_blake2b_compressions-->48<!--/fig--> of BLAKE2b.
Every short hash is one block, since a node is 18 bytes. The count is made as Bonsai's is above: the
verifier's hashes, with each layer's remaining chain steps, and the signature's bytes as its input.
Two things differ. The messages are the release's own, which personalize BLAKE2 and hash a parent
with BLAKE2s, where Bonsai's count is of an earlier revision's messages. And the message is a
transaction's digest under the prototype's context
of <!--fig:bonsai_lite_context_bytes-->23<!--/fig--> bytes.

The verifier alone is <!--fig:app_bonsai_lite_kishu-->6.94 million<!--/fig--> digits in
Kishu, <!--fig:app_bonsai_lite_bitz-->6.53 million<!--/fig--> bits in BitZ,
and <!--fig:app_bonsai_lite_flock-->6.46 million<!--/fig--> AND gates in Flock. Each family is at
its best configuration, at the 147-bit floor with zero knowledge, on one core:

| Proof system | Steps | Time | Proof |
|---|---|---|---|
| Kishu, in one proof | 1 | <!--fig:tx_bonsai_lite_one_step_s-->0.553<!--/fig--> s | <!--fig:tx_bonsai_lite_one_step_kb-->75 kbytes<!--/fig--> |
| BitZ | <!--fig:tx_bonsai_lite_bitz_zk_steps-->1<!--/fig--> | <!--fig:tx_bonsai_lite_bitz_zk_s-->0.0732<!--/fig--> s | <!--fig:tx_bonsai_lite_bitz_zk_kb-->315 kbytes<!--/fig--> |
| Flock | <!--fig:tx_bonsai_lite_flock_zk_steps-->2<!--/fig--> | <!--fig:tx_bonsai_lite_flock_zk_s-->0.646<!--/fig--> s | <!--fig:tx_bonsai_lite_flock_zk_kb-->378 kbytes<!--/fig--> |

### The IronwoodJoinSplit with Bonsai Lite auth

The IronwoodJoinSplit with Bonsai Lite auth is one statement that either a spending key or a Bonsai
Lite signature authorizes. An auxiliary input, $\mathsf{derivation}$, chooses between them. Its
value is $\textsf{SK}$ or $\textsf{BONSAI\_LITE}$, and the design below takes it as one bit, the
choice's bit. So a spend of either kind is the same statement, which improves privacy. The
prototype's payment statement allows either too, with a private bit for the choice.

What follows is a design to price the statement by, and it is not the prototype's circuit. It is a
change to the [IronwoodJoinSplit](statement-ironwood-joinsplit.md):

- $\mathsf{ak}$ and $\mathsf{nk}$ are witnesses, each checked to be canonical.
- With the spending key, they have to equal the keys that are derived from it. That derivation is
  the IronwoodJoinSplit's own, with its multiplication $[\mathsf{ask}]\, \mathcal{G}$.
- With the signature, $\mathsf{qk}$ is a hash of the Bonsai Lite public key, and the external
  $\mathsf{rivk}$ is a hash of $\mathsf{ak}$ and $\mathsf{nk}$ under $\mathsf{qk}$. One signature
  verifies under the public key, whatever the number of inputs.
- The signature is over the transaction's digest and a half-open range
  $i \leq \mathsf{index} < j$ of the transaction's Ironwood input indices, each end $i, j$ a 16-bit
  integer. The digest commits to the nullifiers in their
  positions, so the range stands for those inputs. The statement has its starting index as a
  public input and the range as a witness, and it checks that the range covers all of its inputs.
  So a signature authorizes the inputs in its range and no others, and several proofs can share
  it.

Each of the spending key's three hashes is one BLAKE2b compression. It shares that compression with
a hash that only the signature needs, which is one compression too:

| With the spending key | With the signature | What the choice selects in the message |
|---|---|---|
| $\mathsf{H^{ask}}$ | the hash of the public key to $\mathsf{qk}$ | four bytes: the domain byte, or the end of the public key |
| $\mathsf{H^{nk}}$ | the block of the padded seed, which starts Bonsai Lite's wide hash | 14 bytes: the spending key beyond the seed's length, or zeros |
| $\mathsf{H^{rivk\_legacy}}$ | the hash of $\mathsf{ak}$ and $\mathsf{nk}$ under $\mathsf{qk}$ | the key, and then $\mathsf{ak}$ and $\mathsf{nk}$ or zeros |

The first two pairs' messages start with the same bytes of the witness, which are the spending key
or the start of the public key. The third pair's output is reduced to the external $\mathsf{rivk}$
under either authorization, so its reduction is shared as well. A shared compression's initial
state, counter, and last-block flag are constants of each use, and a selection between two constants
costs nothing.

With the spending key, three of the verifier's compressions hash other messages, and the signature
cannot verify. So the verifier's checks are gated by the choice: its root against the public key's,
the digest's bits that have to be zero, and each layer's digit sum.

The statement then has <!--fig:ijs_auth_blake2b_compressions-->51<!--/fig--> compressions of BLAKE2b
in its keys and its verifier, which is <!--fig:ijs_auth_shared_compressions-->three<!--/fig--> fewer
than with nothing shared. The sharing saves those and a
reduction: <!--fig:ijs_auth_shared_kishu-->116,251<!--/fig--> digits in Kishu,
and <!--fig:ijs_auth_shared_ands-->109,531<!--/fig--> AND gates in BitZ or Flock. The selection is
priced in each arithmetization by its own rules:

- In BitZ and Flock, bit logic is AND gates, and a selected or gated bit is one gate. That
  is <!--fig:ijs_auth_selection_ands-->1,585<!--/fig--> gates.
- In Kishu, a message word is an addend of one addition in each round. So a selected word is a
  product term in each, and it does not take a digit. A gated value is a term for each field element
  that it takes. That is <!--fig:ijs_auth_selection_kishu_terms-->400<!--/fig--> terms,
  and <!--fig:ijs_auth_selection_kishu_digits-->13<!--/fig--> digits for the choice's bit and the
  end of the public key.

The signed range is four 16-bit words of witness: its two ends, and the two differences that the
comparisons range-check. That is <!--fig:ijs_auth_range_kishu_digits-->24<!--/fig--> digits in
Kishu. Where bit logic is AND gates, the two additions that compare
are <!--fig:ijs_auth_range_ands-->32<!--/fig--> gates. The range follows the transaction's digest in
the signature's message. The first stage of the signature's digest then
hashes <!--fig:ijs_auth_first_stage_bytes-->123<!--/fig--> bytes, which is still one compression.

One signature authorizes every input in its
range. <!--guard:ijs_bonsai_lite_auth_adds_the_same_at_every_size:48d64d-->So Bonsai Lite auth adds
the same to the statement at every
size<!--/guard-->: <!--fig:ijs_auth_added_kishu-->6.91 million<!--/fig--> digits in Kishu.

The tables have the IronwoodJoinSplit at three sizes, and with Bonsai Lite auth at the same
three. <!--guard:ijs_largest_variant_is_largest_either_auth_in_17:5bd5d3-->Seven notes in and seven
out is the largest size at which a statement with either authorization fits the prototype's layout
of $2^{17}$ words<!--/guard-->. The [count of its
sizes](hinoki-measurements.md#in-the-zakura-repository) shows that. Each family is at its best
configuration, at the 147-bit floor with zero knowledge, on one core.

In Kishu, in one proof:

| Statement | Digits | Time | Proof |
|---|---|---|---|
| IronwoodJoinSplit, 2 in and 2 out | <!--fig:app_ironwood_joinsplit_kishu-->2.25 million<!--/fig--> | <!--fig:tx_ironwood_joinsplit_one_step_s-->0.320<!--/fig--> s | <!--fig:tx_ironwood_joinsplit_one_step_kb-->74 kbytes<!--/fig--> |
| IronwoodJoinSplit, 5 in and 5 out | <!--fig:app_ironwood_joinsplit_5x5_kishu-->5.25 million<!--/fig--> | <!--fig:tx_ironwood_joinsplit_5x5_one_step_s-->0.481<!--/fig--> s | <!--fig:tx_ironwood_joinsplit_5x5_one_step_kb-->75 kbytes<!--/fig--> |
| IronwoodJoinSplit, 7 in and 7 out | <!--fig:app_ironwood_joinsplit_7x7_kishu-->7.25 million<!--/fig--> | <!--fig:tx_ironwood_joinsplit_7x7_one_step_s-->0.580<!--/fig--> s | <!--fig:tx_ironwood_joinsplit_7x7_one_step_kb-->75 kbytes<!--/fig--> |
| With Bonsai Lite auth, 2 in and 2 out | <!--fig:app_ijs_with_bonsai_lite_kishu-->9.16 million<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_one_step_s-->0.654<!--/fig--> s | <!--fig:tx_ijs_with_bonsai_lite_one_step_kb-->76 kbytes<!--/fig--> |
| With Bonsai Lite auth, 5 in and 5 out | <!--fig:app_ijs_with_bonsai_lite_5x5_kishu-->12.2 million<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_5x5_one_step_s-->0.794<!--/fig--> s | <!--fig:tx_ijs_with_bonsai_lite_5x5_one_step_kb-->76 kbytes<!--/fig--> |
| With Bonsai Lite auth, 7 in and 7 out | <!--fig:app_ijs_with_bonsai_lite_7x7_kishu-->14.2 million<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_7x7_one_step_s-->0.888<!--/fig--> s | <!--fig:tx_ijs_with_bonsai_lite_7x7_one_step_kb-->76 kbytes<!--/fig--> |

In BitZ:

| Statement | Bits | Steps | Time | Proof |
|---|---|---|---|---|
| IronwoodJoinSplit, 2 in and 2 out | <!--fig:app_ironwood_joinsplit_bitz-->6.02 million<!--/fig--> | <!--fig:tx_ironwood_joinsplit_bitz_zk_steps-->1<!--/fig--> | <!--fig:tx_ironwood_joinsplit_bitz_zk_s-->0.0732<!--/fig--> s | <!--fig:tx_ironwood_joinsplit_bitz_zk_kb-->315 kbytes<!--/fig--> |
| IronwoodJoinSplit, 5 in and 5 out | <!--fig:app_ironwood_joinsplit_5x5_bitz-->14.2 million<!--/fig--> | <!--fig:tx_ironwood_joinsplit_5x5_bitz_zk_steps-->1<!--/fig--> | <!--fig:tx_ironwood_joinsplit_5x5_bitz_zk_s-->0.108<!--/fig--> s | <!--fig:tx_ironwood_joinsplit_5x5_bitz_zk_kb-->342 kbytes<!--/fig--> |
| IronwoodJoinSplit, 7 in and 7 out | <!--fig:app_ironwood_joinsplit_7x7_bitz-->19.6 million<!--/fig--> | <!--fig:tx_ironwood_joinsplit_7x7_bitz_zk_steps-->2<!--/fig--> | <!--fig:tx_ironwood_joinsplit_7x7_bitz_zk_s-->1.25<!--/fig--> s | <!--fig:tx_ironwood_joinsplit_7x7_bitz_zk_kb-->572 kbytes<!--/fig--> |
| With Bonsai Lite auth, 2 in and 2 out | <!--fig:app_ijs_with_bonsai_lite_bitz-->12.5 million<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_bitz_zk_steps-->1<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_bitz_zk_s-->0.108<!--/fig--> s | <!--fig:tx_ijs_with_bonsai_lite_bitz_zk_kb-->342 kbytes<!--/fig--> |
| With Bonsai Lite auth, 5 in and 5 out | <!--fig:app_ijs_with_bonsai_lite_5x5_bitz-->20.7 million<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_5x5_bitz_zk_steps-->2<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_5x5_bitz_zk_s-->1.25<!--/fig--> s | <!--fig:tx_ijs_with_bonsai_lite_5x5_bitz_zk_kb-->572 kbytes<!--/fig--> |
| With Bonsai Lite auth, 7 in and 7 out | <!--fig:app_ijs_with_bonsai_lite_7x7_bitz-->26.1 million<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_7x7_bitz_zk_steps-->2<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_7x7_bitz_zk_s-->1.25<!--/fig--> s | <!--fig:tx_ijs_with_bonsai_lite_7x7_bitz_zk_kb-->572 kbytes<!--/fig--> |

In Flock:

| Statement | AND gates | Steps | Time | Proof |
|---|---|---|---|---|
| IronwoodJoinSplit, 2 in and 2 out | <!--fig:app_ironwood_joinsplit_flock-->941 million<!--/fig--> | <!--fig:tx_ironwood_joinsplit_flock_zk_steps-->225<!--/fig--> | <!--fig:tx_ironwood_joinsplit_flock_zk_s-->72.4<!--/fig--> s | <!--fig:tx_ironwood_joinsplit_flock_zk_kb-->378 kbytes<!--/fig--> |
| IronwoodJoinSplit, 5 in and 5 out | <!--fig:app_ironwood_joinsplit_5x5_flock-->2,250 million<!--/fig--> | <!--fig:tx_ironwood_joinsplit_5x5_flock_zk_steps-->537<!--/fig--> | <!--fig:tx_ironwood_joinsplit_5x5_flock_zk_s-->173<!--/fig--> s | <!--fig:tx_ironwood_joinsplit_5x5_flock_zk_kb-->378 kbytes<!--/fig--> |
| IronwoodJoinSplit, 7 in and 7 out | <!--fig:app_ironwood_joinsplit_7x7_flock-->3,120 million<!--/fig--> | <!--fig:tx_ironwood_joinsplit_7x7_flock_zk_steps-->745<!--/fig--> | <!--fig:tx_ironwood_joinsplit_7x7_flock_zk_s-->240<!--/fig--> s | <!--fig:tx_ironwood_joinsplit_7x7_flock_zk_kb-->378 kbytes<!--/fig--> |
| With Bonsai Lite auth, 2 in and 2 out | <!--fig:app_ijs_with_bonsai_lite_flock-->947 million<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_flock_zk_steps-->226<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_flock_zk_s-->72.7<!--/fig--> s | <!--fig:tx_ijs_with_bonsai_lite_flock_zk_kb-->378 kbytes<!--/fig--> |
| With Bonsai Lite auth, 5 in and 5 out | <!--fig:app_ijs_with_bonsai_lite_5x5_flock-->2,260 million<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_5x5_flock_zk_steps-->538<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_5x5_flock_zk_s-->173<!--/fig--> s | <!--fig:tx_ijs_with_bonsai_lite_5x5_flock_zk_kb-->378 kbytes<!--/fig--> |
| With Bonsai Lite auth, 7 in and 7 out | <!--fig:app_ijs_with_bonsai_lite_7x7_flock-->3,130 million<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_7x7_flock_zk_steps-->746<!--/fig--> | <!--fig:tx_ijs_with_bonsai_lite_7x7_flock_zk_s-->240<!--/fig--> s | <!--fig:tx_ijs_with_bonsai_lite_7x7_flock_zk_kb-->378 kbytes<!--/fig--> |

The prototype's own times are measured, for its payment statement, and are in the same section of
Hinoki's measurements.

## References

- <a id="ref-zip274"></a>[ZIP-274] Dev Ojha, Roman Akhtariev. ZIP 274: Bonsai: A Post-Quantum
  Transparent Signature Scheme. <https://zips.z.cash/zip-0274>
- <a id="ref-zip280"></a>[ZIP-280] Jack Grigg. ZIP 280: Deployment of the NU8 Network Upgrade.
  <https://zips.z.cash/zip-0280>
- <a id="ref-bonsai"></a>[Bonsai] Valar Group. Bonsai (ZPQ-SHA2-160): experimental hash-based
  signatures for Zcash transparent outputs. 2026. <https://github.com/valargroup/bonsai>. Its
  specification, `docs/spec.md`, for the hash calls.
- <a id="ref-khry22"></a>[KHRY22] Mikhail Kudinov, Andreas Hülsing, Eyal Ronen, Eylon Yogev.
  SPHINCS+C: Compressing SPHINCS+ With (Almost) No Cost. IEEE Symposium on Security and Privacy
  2023. <https://eprint.iacr.org/2022/778>
- <a id="ref-bonsailite"></a>[BonsaiLite] Valar Group. Bonsai Lite. 2026. The document
  `docs/lite.md` of the Bonsai repository, at the [first release of
  `zpq-blake2-144`](https://github.com/valargroup/bonsai/blob/zpq-blake2-144-v0.1.0-alpha.1/docs/lite.md).
  The earlier form is the same document at [release 0.5.0-alpha.1 of
  `zpq-blake2-160`](https://github.com/valargroup/bonsai/blob/zpq-blake2-160-v0.5.0-alpha.1/docs/lite.md).
- <a id="ref-payment"></a>[Payment] The payment statement of the Hinoki prototype, in the repository
  zakura-core/common:
  [`bonsai_payment.rs`](https://github.com/zakura-core/common/blob/46bd38c7a3b3514ad378da983b10225801c3d321/crates/orchard/src/circuit/halo2/pq_shielded/ironwood_joinsplit/bonsai_payment.rs).
