# BLINCS

BLINCS [\[BLINCS\]](#ref-blincs) is a stateless hash-based signature in the SPHINCS+ family, over
keyed BLAKE3. It would authorize a spend exactly as [leanSPHINCS](auth-leansphincs.md) does: the
signature is made outside the proof over the same [transaction
digest](auth-leansphincs.md#the-message), and is verified inside the transaction's proof. This page
gives what its verifier costs there.

BLINCS is an experimental research specification, which its authors describe as awaiting independent
cryptographic audit. The figures here are from its specification at
revision <!--fig:blincs_rev-->e5e72bd<!--/fig--> of its repository.

## The signature

The parameter set is BLINCS-BLAKE3-q40-7-7-7-7-14. Its nodes are 128 bits, and a key may make up to
$2^{40}$ signatures. It has a FORS of 15 trees of height 12, and a hypertree of five layers, of
heights 7, 7, 7, 7, and 14 from the bottom. A signature
is <!--fig:blincs_sig_bytes-->5,760<!--/fig--> bytes,
against <!--fig:leansphincs_sig_bytes-->4,276<!--/fig--> for leanSPHINCS's pruned key.

Every public hash is one compression of BLAKE3: the public seed is in the hash's key, and a wide
hash is a binary tree of two-input ones.

The one-time signature at each layer is a set of 24 Winternitz chains of 63 steps: 22 for the
signed value's digits and 2 for a checksum. It is this checksum that matters to a circuit.

## The verifier in the circuit

A verification is <!--fig:blincs_verify_fixed-->370<!--/fig--> compressions that every signature
takes, the message's, and the chains' steps. The verifier walks each chain from the revealed value
to the chain's end, so the steps of a layer depend on the value that the layer signs. They are
between 60 and <!--fig:blincs_layer_steps_max-->1,386<!--/fig-->,
and <!--fig:blincs_layer_steps_mean-->705.3<!--/fig--> on average. For a message of one compression,
as a transaction digest is, a verification is <!--fig:blincs_verify_mean-->3,898<!--/fig-->
compressions on average and <!--fig:blincs_verify_max-->7,301<!--/fig--> at most.

A circuit's size cannot depend on the signature, which is a private witness. So the verifier in a
circuit is costed at the largest count. <!--guard:blincs_verifier_dearer:94fbe8-->That is nearly
twice BLINCS's own average, and <!--fig:blincs_over_leansphincs-->24<!--/fig--> times
leanSPHINCS's <!--fig:leansphincs_blake3_calls-->298<!--/fig--> compressions.<!--/guard--> The
count takes each layer as provisioned for its largest sum of steps, with each step given to
whichever chain needs it. The cost of that assignment is not counted. Provisioning every chain for
all 63 steps would be 1,512 steps a layer.

A one-time signature with a fixed sum of digits, as leanSPHINCS's and [Bonsai](auth-bonsai.md)'s
have, takes the same steps for every signature: the checksum chains go, and the verifier's work is a
constant that a circuit can use as it is.

## The cost

A Zoodles transaction of two spends by BLINCS and two outputs
is <!--fig:app_zoodles_blincs_kishu-->83.1 million<!--/fig--> of Kishu's digits. At the frontier
page's default floor, with zero knowledge, Kishu proves it
in <!--fig:tx_zoodles_blincs_kishu_zk_s-->1.60<!--/fig--> s on one core,
in <!--fig:tx_zoodles_blincs_kishu_zk_steps-->3<!--/fig--> steps of a step
of <!--fig:tx_zoodles_blincs_kishu_zk_rank-->$1.75 \times 2^{24}$<!--/fig--> digits. The same
transaction with leanSPHINCS over BLAKE3
takes <!--fig:tx_zoodles_leansphincs_blake3_kishu_zk_s-->0.0990<!--/fig--> s. BitZ with zero
knowledge proves the BLINCS transaction in <!--fig:tx_zoodles_blincs_bitz_zk_s-->3.12<!--/fig--> s,
and Flock in <!--fig:tx_zoodles_blincs_flock_s-->6.11<!--/fig--> s. The frontier page's transaction
list has it, so that its cost can be seen under any family and floor.

BLINCS's own hash does not change with the proof system's security floor. A variant with 144-bit
nodes, BLINCS-144, has a specification of its own and is not costed here.

## References

- <a id="ref-blincs"></a>[BLINCS] BLINCS (BLINCS-BLAKE3-q40-7-7-7-7-14, PID 0x56): specification,
  version 1.0, release v2026.12. <https://github.com/servil-software-factory/blincs-paper>. Its
  section "Exact BLAKE3 Compression Counts" for the verifier's counts.
