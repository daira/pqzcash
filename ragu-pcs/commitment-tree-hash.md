# Commitment tree rehashing

Each of the shielded pools' note commitment trees is rehashed.

For the Sapling, Orchard, and Ironwood pools that is needed for soundness. Sapling's tree is
hashed by a Pedersen hash, and Orchard's and Ironwood's by Sinsemilla. Neither is
collision-resistant against a discrete-logarithm-breaking adversary, who could then open a Merkle
path to a commitment that is not in the tree. Sprout's tree is hashed by SHA-256's compression
function, which such an adversary does not break, so for Sprout the rehashing is an optimization
to reduce circuit size.

We assume that each of the Sprout, Sapling, and Orchard pools has been *closed to note creation*
before activation of the interim PQ shielded protocol. Therefore these rehashed trees are
static, which allows additional optimizations such as a Merkle cap and reduced tree depth.

The Ironwood pool's note commitment tree is also rehashed but remains dynamic. This can be
implemented as follows: immediately preceding the upgrade, nodes maintain a parallel
Ironwood-pool commitment tree using the new hash. That allows them to immediately switch over to
this rehashed tree at activation of the interim PQ shielded protocol.

The hash is not yet chosen. BLAKE3 is a candidate because it is the most efficient well-trusted hash
function to prove in a circuit. It also supports a keyed hashing mode with no additional
compressions, allowing unique addressing of each hash.

Let $\ell^{\mathsf{pool}}_{\mathsf{MerkleRehash}}$ be the length in bits of the output of a pool's
commitment tree hash, a multiple of 8, and define
$\mathsf{MerkleRehashNode^{pool}} = \mathbb{B}^{{\kern-0.1em\tiny\mathbb{Y}}[\ell^{\mathsf{pool}}_{\mathsf{MerkleRehash}} / 8]}$.

If BLAKE3 is chosen as the commitment tree hash, it will be used as follows:

$$
\mathsf{MerkleRehash^{pool}}(l, \mathsf{pos}, \mathsf{input}) =
    \textsf{BLAKE3.keyed\_hash}(\texttt{“Zcash ZIP XXXX ”} \;||\; \mathsf{poolid} \;||\;
      \mathsf{I2LEOSP}_{32}(l) \;||\; \mathsf{I2LEOSP}_{32}(\mathsf{pos}), \mathsf{input}, \ell^{\mathsf{pool}}_{\mathsf{MerkleRehash}} / 8)
$$

where:

* $\texttt{XXXX}$ is to be filled in with the relevant ZIP number (four digits with leading
  zeros as necessary);
* $\mathsf{poolid}$ is a US-ASCII-encoded string $\texttt{“Sprout”}$, $\texttt{“Sapling”}$,
  or $\texttt{“Orchard”}$ padded to 9 bytes with zero bytes;
* for leaf hashes, $l$ is the constant $\textsf{LEAF\_TAG} = \mathtt{0xFFFFFFFF}$,
  $\mathsf{pos}$ is the zero-based position of the leaf, and $\mathsf{input}$ is a
  protocol-specific input described on each statement's page;
* for nonleaf hashes, $l$ is the height of the hash layer, $\mathsf{pos}$ is the zero-based
  position of the node's leftmost descendant leaf, and $\mathsf{input}$ is the concatenation
  of the left and right child hashes;
* the height of a nonleaf hash counts from $0$ for the bottom layer of nonleaf hashes, up to
  $\mathsf{MerkleRehashDepth^{pool}} - 1$ for the root hash.

Note: $l$ is not the layer number as defined in §3.8 ‘Note Commitment Trees’, which counts
from $0$ at the root. It is $\mathsf{MerkleRehashDepth^{pool}} - 1 - \mathsf{layer}$, which is
the same encoding convention used in Sapling, Orchard, and Ironwood's original note commitment
trees.
