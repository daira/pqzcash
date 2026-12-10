# Hardware wallets

A hardware wallet can use either authorization method of [this section](spend-authorization.md) on
its own: the [hash preimage](auth-preimage.md) as a Kishu leaf of the transaction's proof, or a
[leanSPHINCS](auth-leansphincs.md) signature that the host verifies in its transaction. This page
asks what the wallet has to compute and transfer for each, and what a channel allows. It was written
for ZIP 2005's Recovery Statement [\[ZIP-2005\]](#ref-zip2005), whose Option A keeps $\mathsf{qsk}$
on a hardware wallet and has the networked host prove the rest ([Recovery from
Ironwood](recovery-ironwood.md)). It takes the device split from an analysis of FROST members
recovering from a seed phrase. The costs are the same for a native Zoodles spend. The figures come
from [the PCS frontier page](pareto-template.html), which prices the wallet's part as applications
of its transaction measure.

## The device split

The model to reason in makes the hardware wallets the only honest parties and treats every networked
device as the adversary. A wallet holds the spending key $\mathsf{sk}$, or with FROST its signing
share and the common $\mathsf{sk}$, and so $\mathsf{qsk}$. It exports $\mathsf{nk}$ and
$\mathsf{qk}$ and nothing else that is derived from the secret. $\mathsf{ak}$ is derived from
$\mathsf{sk}$ and exported by a single-signer wallet; with FROST it is the output of the distributed
key generation. $\mathsf{rivk\_ext}$ and the incoming and outgoing viewing keys follow from those,
so the host can scan, build transactions and produce the main Recovery proof, whose witness is
viewing-key material plus the note and its path. ZIP 2005's other path,
$\mathsf{use\_qsk} = \mathsf{false}$, has the Recovery Statement prove the key derivations from
$\mathsf{sk}$ itself. The priced circuit takes either value; this page follows the
$\mathsf{use\_qsk} = \mathsf{true}$ path, the one whose costs a hardware wallet is meant to
optimize.

The wallet signs FROST shares and makes $\mathsf{SoK^{qsk}}$, each after verifying the transaction
and asking the user, and the user's confirmation is the adversary's choice of message. Two adversary
classes share one win condition: a consensus-valid recovery spend on an unapproved SigHash.

- A pre-quantum adversary corrupts up to $t - 1$ wallets. It is bounded by the unforgeability of
  re-randomized FROST.
- A discrete-log-breaking adversary is given every host's state and every network message, but no
  wallet. It is bounded by the unforgeability of $\mathsf{SoK^{qsk}}$ as a signature scheme with key
  $\mathsf{qk}$. That bound is 1-of-$n$, since every wallet holds the same $\mathsf{qsk}$.

Option A is the statement that the second class learns nothing from a wallet but its interface's
outputs.

## What the wallet can prove

Two shapes are priced. The wallet can prove the preimage statement as a leaf of the transaction's
own proof system, [Kishu on the frontier page](pareto-template.html#kishu): one BLAKE3
compression, <!--fig:app_qk_bits-->11,344<!--/fig--> committed digits, with the linking commitment
of ZIP 2005's hardware-wallet section left out for now. Or the wallet can sign with leanSPHINCS and
leave the verification to the host, which proves the verifier inside its own transaction with the
signature and the public key as witnesses, so the spends stay unlinkable.

### A Kishu leaf

The handoff is the whole question. The host folds the wallet's leaf into the transaction's
accumulator, and split accumulation needs the witness of whatever it folds ([where split
accumulation is used](../book/src/proof-systems.md#where-split-accumulation-is-used)). So the wallet
hands over a masked witness: the response $z = y + cs$ of the [zero-knowledge
note](zk-fiat-shamir-with-aborts.md) (the zk note), a Gaussian mask $y$ added to the leaf's digits
$s$ under a challenge $c$. Rejection sampling makes the accepted $z$ independent of the secret. The
mask covers the leaf's $2^{\text{step rank}}$ digits alone, since the wallet hands over no
accumulator of its own. The transaction measure charges the user's handoff the host's merge that
folds the leaf, and a small merge of the handoff's own: the challenge derivation, the commitment
identity, and the fold of the evaluation claims. The decomposition and the range and norm proofs are
deferred to the host (the zk note's [§5.8](zk-fiat-shamir-with-aborts.md#58-the-users-online-cost)).
For a one-compression leaf the host's merge is most of the
cost. <!--guard:qk_merge_and_fold:86f493-->The
measure's <!--fig:tx_qk_kishu_zk_s-->0.0123<!--/fig--> s in a step
of <!--fig:tx_qk_kishu_zk_rank-->$1.625 \times 2^{20}$<!--/fig--> digits
is <!--fig:tx_qk_kishu_zk_merges_pct-->81.7<!--/fig--> percent merge
and <!--fig:tx_qk_kishu_zk_fold_pct-->17.4<!--/fig--> percent fold, and the circuit itself
is <!--fig:tx_qk_kishu_zk_circuit_pct-->0.949<!--/fig--> percent.<!--/guard-->

The wallet need not prove that fold. The zk note's
[§4.2](zk-fiat-shamir-with-aborts.md#42-what-the-proof-needs) lists the handoff merge's witness as
simulatable: the hiding commitment, the mask's commitment, the challenge, the evaluation claims, and
the obligation transcripts. So the host can derive the challenge, prove the fold's merge and the
obligations (the zk note's [§5.8](zk-fiat-shamir-with-aborts.md#58-the-users-online-cost) deferral),
and verify the leaf's sum-checks in its own merge. The wallet keeps what touches the secret. It
commits to the leaf under the matrix that binds the masked response $z$, whose coordinates are
larger than the leaf's digits. It appends uniformly random bits to the leaf's bits. The commitment
hides the leaf only if there are enough of them: <!--fig:hiding_padding_bits-->4,800<!--/fig--> bits
at the 147-bit floor, for a computational argument that is given below. It proves its constraint and
Booleanity sum-checks under Libra-style masking polynomials, since the host sees their
transcripts: <!--fig:qk_sumcheck_mask_elements-->120<!--/fig--> committed elements of
$\mathbb{F}_q$, the polynomials' coefficients.

So the vector that the wallet commits has three parts: the leaf's bits, which are the circuit's
witness; the padding's bits; and the digits of the masking coefficients. The last two are the
zero-knowledge layer's own randomness. [The range check](kishu-made-of.md#the-range-check) is a
statement about the circuit's witness, and no claim of it covers the coefficients' digits. Soundness
needs only that the committed digits determine each coefficient. They do, because the commitment is
binding by the norm check on the masked response, whatever the digits are. The digits' size matters
to the wallet alone. The mask's width is set for the honest vector's norm, and the rejection
sampling hides a vector of at most that norm, so a wallet whose vector was larger would only weaken
its own zero knowledge.

The coefficients' digit set is therefore chosen for the vector's norm and length alone. A base's
digits are the consecutive integers nearest zero, and a coefficient is written as its representative
of least absolute value.

The mask's width is set for a bound on the honest vector's norm. The leaf's bits are the witness,
and the bound takes them at their worst case, a one in every bit. The padding and the coefficients
are the wallet's to sample. <!--guard:device_randomness_tail:f6f98d-->So the bound takes their
squared norm at a value that it exceeds with probability at most $2^{-128}$, by a Chernoff bound
from the exact distribution of a coefficient's digits.<!--/guard--> The wallet checks that its
randomness is within the bound, but if it is not, this should be reported as a likely implementation
error rather than resampling. In any case, this adds a term of less than $2^{-128}$ to the
statistical error of the zero-knowledge argument.

The base is chosen for the response's size. <!--guard:device_element_digit_sets:78e71a-->Each
coefficient is written in the base that gives the least response among those that keep the vector's
matrix at the padding sweep's rows: <!--fig:qk_device_element_digits-->28<!--/fig--> digits in
base <!--fig:qk_device_element_base-->5<!--/fig-->, from $-2$ to 2, at the two lower
floors.<!--/guard--> It samples and commits the mask in idle time, and computes the response with
the rejection test.

The padding is computational rather than the zk note's [leftover-hash
one](zk-fiat-shamir-with-aborts.md#42-what-the-proof-needs). $A\rho$ for $\rho$
of <!--fig:hiding_padding_bits-->4,800<!--/fig--> uniform bits at the 147-bit floor, the page's
default, or <!--fig:hiding_padding_bits_128-->4,400<!--/fig--> at 128, is pseudorandom if
knapsack-LWE is hard at the commitment's rows. By the Micciancio–Mol duality that is LWE of the
padding's bits less the rows, with the rows as samples and binary secret and error at the 64-bit
modulus (the zk note's [§5.10](zk-fiat-shamir-with-aborts.md#510-a-computational-hiding-padding)
gives the argument). <!--guard:hiding_padding_secure:9c67ae-->The lattice estimator puts the
cheapest attack on the padding at the matrix's <!--fig:qk_device_matrix_rows-->1,024<!--/fig--> rows
at <!--fig:hiding_padding_attack_bits-->149<!--/fig-->
and <!--fig:hiding_padding_attack_bits_128-->128<!--/fig--> quantum bits at the two lower floors'
paddings, under the page's cost model, a dual hybrid attack on the binary secret. The primal attacks
are a hundred bits dearer, so a primal estimate alone would overstate the margin. The padding is the
least on the sweep's grid, 50 bits where the floors are crossed, that reaches the floor, so the
hedge of the 147-bit floor applies to it too. At the zk note's 1,385 rows 5,000 bits
give <!--fig:hiding_padding_attack_bits_1385-->140<!--/fig--> bits, and at 2,048 rows they would
fall short of the 128-bit floor. The frontier page's [170-bit security
floor](security-floors.md#the-170-bit-floor) is in that case: the wallet's matrix there
has <!--fig:hiding_padding_rows_level3-->2,048<!--/fig--> rows at every digit width, so its padding
comes from a sweep at those rows. It
is <!--fig:hiding_padding_bytes_level3-->780<!--/fig--> bytes, <!--fig:hiding_padding_bits_level3-->6,240<!--/fig--> bits,
where the cheapest attack is at <!--fig:hiding_padding_attack_bits_level3-->170.9<!--/fig--> quantum
bits. The least whole number of bytes that reaches that floor
is <!--fig:hiding_padding_least_bytes_level3-->778<!--/fig-->, and two more are taken for a little
margin: there the primal attack is
at <!--fig:hiding_padding_primal_bits_level3-->200.1<!--/fig--> bits.<!--/guard--> The statistical
padding would be <!--fig:hiding_padding_statistical_kbits-->66<!--/fig--> thousand
bits, <!--fig:hiding_padding_statistical_over_statement-->5.8<!--/fig--> times the statement.

The paddings at the three floors: the wallet's matrix's rows, the padding, the work of the cheapest
attack on it under the quantum cost model, and the handoff that results, the wallet's masked
response:

| Floor | Matrix rows | Padding | Cheapest attack | Handoff |
|---|---|---|---|---|
| 128 bits | <!--fig:hiding_padding_table_rows_128-->1,024<!--/fig--> | <!--fig:hiding_padding_table_padding_128-->4,400 bits<br>(550 bytes)<!--/fig--> | <!--fig:hiding_padding_table_attack_128-->$2^{128.3}$<!--/fig--> | <!--fig:hiding_padding_table_handoff_128-->47.8 kbytes<!--/fig--> |
| 147 bits, the default | <!--fig:hiding_padding_table_rows_147-->1,024<!--/fig--> | <!--fig:hiding_padding_table_padding_147-->4,800 bits<br>(600 bytes)<!--/fig--> | <!--fig:hiding_padding_table_attack_147-->$2^{148.9}$<!--/fig--> | <!--fig:hiding_padding_table_handoff_147-->48.8 kbytes<!--/fig--> |
| 170 bits | <!--fig:hiding_padding_table_rows_170-->2,048<!--/fig--> | <!--fig:hiding_padding_table_padding_170-->6,240 bits<br>(780 bytes)<!--/fig--> | <!--fig:hiding_padding_table_attack_170-->$2^{170.9}$<!--/fig--> | <!--fig:hiding_padding_table_handoff_170-->53.1 kbytes<!--/fig--> |

So the wallet
commits <!--fig:qk_device_digits-->19,504<!--/fig--> digits. <!--guard:qk_device_share_small:35dfe3-->That
is <!--fig:qk_device_online_ms-->0.187<!--/fig--> ms of online work on one M4
core, <!--fig:qk_device_share_pct-->9<!--/fig--> percent of the handoff fold that the measure
charges the user,<!--/guard--> with <!--fig:qk_device_idle_ms-->0.276<!--/fig--> ms in idle time,
and a response of <!--fig:qk_device_z_kbytes-->49 kbytes<!--/fig-->
at <!--fig:qk_device_z_bits-->20<!--/fig--> bits a coordinate. No merge circuit and no accumulator
sit on the device, and the witness is <!--fig:qk_device_witness_kbytes-->3.0 kbytes<!--/fig-->
packed.

That amount of prover work, apart from being quoted for a much more powerful device than a typical
hardware wallet, is for a prover with memory to spare. A hardware wallet does not have that. So the
wallet's memory comes first below, then the transfer of its response, and then its times on three
devices, in the memory that each has.

#### The wallet's memory

This count is an estimate from the protocol's shape, not from an implementation.

| What the wallet holds | Size |
|---|---:|
| the mask, which the response overwrites | <!--fig:qk_device_z_kbytes-->49 kbytes<!--/fig--> |
| the witness, packed | <!--fig:qk_device_witness_kbytes-->3.0 kbytes<!--/fig--> |
| its two commitments while they are accumulated | <!--fig:wallet_commitments_kbytes-->16.4 kbytes<!--/fig--> |
| working buffers for the matrix products | <!--fig:wallet_buffers_kbytes-->24.6 kbytes<!--/fig--> |
| the sum-checks' tables, in a prover with memory to spare | <!--fig:wallet_tables_kbytes-->786 kbytes<!--/fig--> |

The commitments are a 64-bit coefficient for each of the matrix's rows, and the buffers are taken as
three vectors of that size. The tables are the largest part. The wallet's two sum-checks run over
the vector's padded length, <!--fig:wallet_rounds-->15<!--/fig--> rounds each, and a prover with
memory to spare keeps <!--fig:wallet_sumcheck_tables-->3<!--/fig--> tables of half that length after
its first round, with an element of the extension in each entry. Without the tables the wallet
needs <!--fig:wallet_fixed_kbytes-->93 kbytes<!--/fig-->, and with
them <!--fig:wallet_full_kbytes-->879 kbytes<!--/fig-->.

A device with less memory streams the sum-checks' first rounds. A streamed round keeps no table and
recomputes its sums in one pass over the whole vector, and the prover switches to tables at the
first round whose tables fit. Each streamed round costs a pass, where a round with tables costs half
of the round before it.

A device that cannot hold even the mask keeps only a seed for it. The mask is the output of a
pseudorandom generator on the seed, and the device expands the seed three times:

1. In idle time it expands the seed and commits to the mask as its coordinates are produced. It
   keeps the seed and the commitment.
2. Once the challenge is known, it expands the seed again and runs the rejection test over the
   response's coordinates, keeping none of them. No part of the response may leave the device before
   the test passes.
3. If the test passes, it expands the seed a third time and writes the response out to the host, a
   coordinate at a time.

If the test fails, the device discards the seed and starts again with a fresh one, as it would with
a stored mask. So a mask from a seed costs two sampling passes more than a stored one.

#### Over an animated QR code

An airgapped wallet of the Keystone kind exchanges data by animated QR codes, fountain-coded
fragments read by a phone camera from the wallet's screen. Keystone's firmware sends fragments
of <!--fig:qr_fragment_bytes-->200<!--/fig--> bytes at <!--fig:qr_frames_per_s-->5<!--/fig--> frames
a second, <!--fig:qr_kbytes_per_s-->1<!--/fig--> kbyte a second. So the response
takes <!--fig:qk_qr_current_s-->49<!--/fig--> s with no frame missed, and the fountain code's
redundancy after missed frames can double or treble that. Denser codes would cut it: a fragment
of <!--fig:qr_dense_fragment_bytes-->800<!--/fig--> bytes at the same rate
gives <!--fig:qk_qr_dense_s-->12<!--/fig--> s, and the format's ceiling, a version-40 symbol holding
about <!--fig:qr_max_fragment_bytes-->2,100<!--/fig--> bytes of
fragment, <!--fig:qk_qr_max_s-->4.6<!--/fig--> s. Whether a camera reads the denser codes reliably
depends on the screen, the light, and the camera, and gets worse toward the ceiling. So the transfer
is slow at today's settings and within reach with denser codes on some devices.

The response cannot be made much
smaller, and the reason is not an encoding choice. <!--guard:qk_qr_channel_too_big:94cc38-->The
accepted $z$ is a Gaussian of width $\sigma$ on every coordinate of the leaf, about
$\log_2(\sigma\sqrt{2\pi e})$ bits of information each. It is secret-dependent, so it cannot be
regenerated from a seed as the mask can. With no padding and no masking elements the leaf's
own <!--fig:app_qk_bits-->11,344<!--/fig--> coordinates still
make <!--fig:qk_z_floor_kbytes-->28 kbytes<!--/fig-->. A succinct Kishu proof of the leaf in place
of the response would be about <!--fig:qk_succinct_proof_kbytes-->72 kbytes<!--/fig-->, whatever the
step rank from <!--fig:qk_min_rank-->14<!--/fig--> up, since nearly all of it is the opening's fixed
parts, the compression levels and the terminal.<!--/guard--> A narrower mask saves two or three bits
a coordinate at the price of idle-time attempts, and a lighter challenge set a fraction of a bit.
The transfer cannot be avoided by moving the fold elsewhere: split accumulation needs the host to
hold a witness of the wallet's accumulator, and that witness is $z$. A wallet on today's QR settings
is better served by the signature of the [next section](#a-hash-based-signature).

#### On three devices

The device rates are assumptions, scaled from the hash rates that [\[Wam26\]](#ref-wam26)'s
hardware-wallet benchmark measured on a Ledger Nano
S+: <!--fig:device_mcu_rate-->10 million<!--/fig--> word multiplications a second for an MCU-class
device and <!--fig:device_se_rate-->3 million<!--/fig--> for a secure element. Both are a scaling
from hashing, not a measurement of 64-bit modular multiplication on these cores.

The Ledger Nano Gen5's secure element is an ST33K1M5 [\[Led25\]](#ref-led25), the chip of the Nano
S+ that the benchmark measured [\[LedHW\]](#ref-ledhw), and a Ledger app runs on the secure element.
So the secure-element rate applies to it without a further assumption. ST gives the family's core as
a Cortex-M35P clocked at 63 MHz, with <!--fig:st33_user_ram_kib-->64<!--/fig--> KiB of user RAM
[\[ST33\]](#ref-st33). The operating system shares that memory, and an app's part of it was not
found, so the table gives the least that the wallet could do with. A Ledger
device transfers the response over USB, at the benchmark's
measured <!--fig:device_link_kbytes_s-->21<!--/fig--> kbytes a second, or
in <!--fig:qk_device_link_pipelined_s-->0.84<!--/fig--> s with a pipelined transport; its Bluetooth
and NFC are not priced here.

The Keystone 3 Pro's firmware runs on a Megahunt MH1903 microcontroller, and its secure elements
hold keys and run no application code [\[Key3\]](#ref-key3). The MCU-class rate is taken for it.
That is the less certain of the two: the MH1903's clock is not confirmed here, and its core's
multiplier may be slower than the M35P's. The MH1903 has 1 MiB of SRAM, and the part that is free
for the wallet is an assumption. The Keystone is air-gapped, and transfers the response by its QR
codes alone.

The Trezor Safe 3, Safe 5, and Safe 7 run their firmware on STM32U5 microcontrollers, with
Cortex-M33 cores [\[TrzFW\]](#ref-trzfw), beside a secure element, or two in the Safe 7
[\[Trz7\]](#ref-trz7). That core is of the same generation as the ST33K1M5's, and the STM32U5 family
is clocked at up to 160 MHz [\[STU5\]](#ref-stu5). So its rate is taken as the secure element's
scaled by the two clocks, <!--fig:trezor_rate-->7.6 million<!--/fig--> word multiplications a
second. Each device's exact part and its memory are not confirmed here, and the memory free for the
wallet is an assumption. They transfer the response over USB, taken at the Ledger's measured rate;
the Safe 7's Bluetooth is not priced here.

| Device | Wallet<br>memory | Rounds<br>streamed | Memory used | Online | Idle time | Transfer of the response |
|---|---|---:|---:|---:|---:|---|
| Keystone 3 Pro | <!--fig:keystone_ram_kbytes-->200 kbytes<!--/fig-->, assumed | <!--fig:keystone_streamed-->3<!--/fig--> | <!--fig:keystone_memory_kbytes-->191 kbytes<!--/fig--> | <!--fig:keystone_online_s-->0.075<!--/fig--> s | <!--fig:qk_device_idle_mcu_s-->0.083<!--/fig--> s | <!--fig:qk_qr_current_s-->49<!--/fig--> s by<br>QR code |
| Trezor Safe 3, 5, or 7 | <!--fig:trezor_ram_kbytes-->200 kbytes<!--/fig-->, assumed | <!--fig:trezor_streamed-->3<!--/fig--> | <!--fig:trezor_memory_kbytes-->191 kbytes<!--/fig--> | <!--fig:trezor_online_s-->0.099<!--/fig--> s | <!--fig:trezor_idle_s-->0.11<!--/fig--> s | <!--fig:qk_device_link_s-->2.3<!--/fig--> s<br>over USB |
| Ledger Nano Gen5 or S+ | least the<br>wallet needs | all but<br>the last | <!--fig:wallet_least_kbytes-->44 kbytes<!--/fig--> | <!--fig:ledger_least_online_s-->1.1<!--/fig--> s | <!--fig:qk_device_idle_secure_element_s-->0.28<!--/fig--> s | <!--fig:qk_device_link_s-->2.3<!--/fig--> s<br>over USB |

In the Keystone's and the Trezor's rows the mask is held in memory. In the Ledger's row it is
regenerated from a seed, since the mask alone would take most of that chip's memory.

Taken together, <!--guard:wallet_memory_fits:ba97be-->the Keystone can run the wallet with the mask
held and a few rounds streamed. The Ledger devices could run it only with the mask from a seed, and
even the least memory is over half of what the chip has.<!--/guard--> An app does not get most of a
chip's memory, so a Ledger device is likely ruled out as the prover of a Kishu leaf: memory, more
than time, is what decides whether a secure element can be the prover. A Ledger device can instead
sign with leanSPHINCS, as [\[Wam26\]](#ref-wam26)'s benchmark on the Nano S+ shows, which is the
route of [A hash-based signature](#a-hash-based-signature).

So a Kishu signature of knowledge is within reach of a wallet with a few hundred kilobytes of
memory, and there the transfer is by far the larger part of it.

#### The host's work

The transaction that a wallet's user makes is the host's Recovery Statement with the wallet's leaf
folded in. The wallet proves the quantum key's BLAKE3 compression and the host proves the rest, so
the circuit is the recovery circuit's, whoever proves each part. What the handoff adds for the host
is a step of its own, which holds only the merge that takes in the wallet's leaf with the circuit's
accumulator, and the handoff's fold beside the fold of the host's own accumulator. A merge in the
circuit's first step instead would lengthen the step that the mask covers, and costs more.

The frontier page has this as an application. With zero knowledge it
takes <!--fig:tx_recovery_wallet_kishu_zk_s-->0.308<!--/fig--> s in Kishu,
in <!--fig:tx_recovery_wallet_kishu_zk_steps-->2<!--/fig--> steps
of <!--fig:tx_recovery_wallet_kishu_zk_rank-->$1.875 \times 2^{20}$<!--/fig--> digits. <!--guard:wallet_handoff_costs:611950-->That
is <!--fig:tx_recovery_wallet_over_alone_pct-->12<!--/fig--> percent more than the recovery
transaction alone.<!--/guard--> Most of the difference is the merge, whose sum-checks run over the
recovery circuit's digits: it is <!--fig:tx_recovery_wallet_merge_s-->0.0315<!--/fig--> s of that,
and the handoff's fold <!--fig:tx_recovery_wallet_fold_leaf_s-->0.00213<!--/fig--> s. The handoff's
fold is taken over a whole step's digits, as the device statement's is, which is more than the
wallet's vector. So the figure is an upper estimate.

### A hash-based signature

leanSPHINCS fits the QR channel: a signature
of <!--fig:leansphincs_sig_bytes-->4,276<!--/fig--> bytes with the pruned
key, <!--fig:leansphincs_layered_sig_bytes-->6,332<!--/fig--> with the layered forest key,
or <!--fig:leansphincs_ethereum_bytes-->7,740<!--/fig--> with Ethereum's provisional set
[\[EIP-8288\]](#ref-eip8288) [\[Lit26\]](#ref-lit26) is a few seconds of scanning. Its signing is
hashing alone, measured on a Nano S+ by [\[Wam26\]](#ref-wam26)'s benchmark. The pruned
key's <!--fig:leansphincs_grind-->16,384<!--/fig--> grinding digests per signature
take <!--fig:leansphincs_grind_keccak_s-->2.8<!--/fig--> s with Keccak on that device
and <!--fig:leansphincs_grind_blake2s_s-->0.50<!--/fig--> s with BLAKE2s; BLAKE3, with seven rounds
to BLAKE2s's ten, was not in the benchmark and should be no slower. The grind is the wallet's: it is
keyed, and the key cannot leave the wallet without revealing which leaves it kept. A full tree can
take the host's help instead. The wallet produces the leaf hashes at key generation, the host builds
and stores the tree and supplies the authentication paths, and signing then has no grind.

How much of the tree the signer keeps is a choice. <!--guard:leansphincs_pruning_table:da04e8-->The
kept subtree's height sets the trade between the key's proved lifetime, its generation, and the
grind.<!--/guard--> For a tree of height <!--fig:leansphincs_tree_height-->26<!--/fig-->, with the
lifetimes proved at <!--fig:leansphincs_security_bits-->127<!--/fig--> bits and the times on a Nano
S+ with BLAKE2s:

| Kept subtree's height | Signatures proved safe | Key generation | Grinding cost per signature |
|---|---|---|---|
| 12, as priced here | <!--fig:leansphincs_b12_lifetime-->126,900<!--/fig--> | <!--fig:leansphincs_b12_keygen-->991,260 compressions<br>(30 s)<!--/fig--> | <!--fig:leansphincs_b12_grind-->16,384 compressions<br>(0.50 s)<!--/fig--> |
| 14 | <!--fig:leansphincs_b14_lifetime-->480,100<!--/fig--> | <!--fig:leansphincs_b14_keygen-->3.96 million compressions<br>(2.0 minutes)<!--/fig--> | <!--fig:leansphincs_b14_grind-->4,096 compressions<br>(0.13 s)<!--/fig--> |
| 20 | <!--fig:leansphincs_b20_lifetime-->26.0 million<!--/fig--> | <!--fig:leansphincs_b20_keygen-->254 million compressions<br>(2.2 hours)<!--/fig--> | <!--fig:leansphincs_b20_grind-->64 compressions<br>(0.0020 s)<!--/fig--> |
| 26, the full tree | <!--fig:leansphincs_b26_lifetime-->1.38 billion<!--/fig--> | <!--fig:leansphincs_b26_keygen-->16.2 billion compressions<br>(5.8 days)<!--/fig--> | <!--fig:leansphincs_b26_grind-->none<!--/fig--> |

The signature is the same size, <!--fig:leansphincs_sig_bytes-->4,276<!--/fig--> bytes, in every
row: the verifier cannot tell a pruned key from a full one.

leanSPHINCS is stateless and deterministic, which matters when every member's wallet holds the same
seed: a stateful scheme's index would be reused across wallets, and the deterministic randomizer
makes the members' signatures identical. The verifier's cost in the host's transaction is on the
[leanSPHINCS](auth-leansphincs.md) page.

## References

- <a id="ref-eip8288"></a>[EIP-8288] Vitalik Buterin, Thomas Coratger. EIP-8288: in-mempool
  signature and proof aggregation. Draft, 2026. <https://eips.ethereum.org/EIPS/eip-8288>
- <a id="ref-key3"></a>[Key3] Keystone. Keystone 3 firmware.
  <https://github.com/KeystoneHQ/keystone3-firmware>
- <a id="ref-led25"></a>[Led25] Ledger. Ledger Nano Gen5. 2025.
  <https://shop.ledger.com/products/ledger-nano-gen5>
- <a id="ref-ledhw"></a>[LedHW] Ledger. Hardware architecture. Ledger developer documentation.
  <https://developers.ledger.com/docs/device-app/explanation/ledger-os/hardware-architecture>
- <a id="ref-lit26"></a>[Lit26] Ivan Litteri. Dependency frames for leanSPHINCS signatures. Draft
  EIP-8504, 2026. <https://github.com/ethereum/EIPs/pull/12672>
- <a id="ref-st33"></a>[ST33] STMicroelectronics. ST33K1M5M data brief.
  <https://www.st.com/resource/en/data_brief/st33k1m5m.pdf>
- <a id="ref-stu5"></a>[STU5] STMicroelectronics. STM32U5 series.
  <https://www.st.com/en/microcontrollers-microprocessors/stm32u5-series.html>
- <a id="ref-trz7"></a>[Trz7] Trezor. How Trezor Safe 7's three hardware layers protect your
  wallet. <https://trezor.io/guides/trezor-devices/trezor-safe-7/how-trezor-safe-7-s-three-hardware-layers-protect-your-wallet>
- <a id="ref-trzfw"></a>[TrzFW] Trezor. Trezor firmware documentation: embedded architecture.
  <https://docs.trezor.io/trezor-firmware/core/embed-arch/embed-arch.html>
- <a id="ref-wam26"></a>[Wam26] Tom Wambsgans. leanSPHINCS: a hash-based stateless signature scheme
  for post-quantum Ethereum, with security proofs in Lean 4. 2026. <https://sphincs.art/>; the
  hardware-wallet benchmark at <https://github.com/TomWambsgans/hardware-wallet-benchmark>
- <a id="ref-zip2005"></a>[ZIP-2005] Daira-Emma Hopwood, Jack Grigg. ZIP 2005: Ironwood Quantum
  Recoverability. <https://zips.z.cash/zip-2005>
