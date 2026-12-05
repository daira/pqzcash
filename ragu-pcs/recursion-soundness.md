# Soundness under recursion

Zoodles proves a transaction by proof-carrying data: each step proves its own part, and also that
the steps before it were verified. A wallet's proof of a note's history, and a block's proof of the
transactions in it, are chains and directed acyclic graphs of such steps. This page is about what
it takes to believe the last proof of a long chain, which is more than it takes to believe one
proof.

This page has no proofs. We state the problem, what the literature settles, and the design choices
in Zoodles that narrow what has to be assumed. Where a claim is an argument sketched here and not
a result from a paper, the text says so.

## The problem

### Why it matters more for a shielded protocol

A proof system that accepts a false statement lets an attacker create money. In a transparent
protocol the result is visible on the chain. In a shielded one it is not: balances are hidden,
so counterfeiting can go undetected for as long as the attacker is careful. Pool accounting
[\[ZIP-209\]](#ref-zip209) bounds only the loss across pools. So the soundness of the proof
system is critical to the protocol's defence against inflation, and it is worth knowing exactly
which assumptions it rests on.

### Three gaps, which are easy to run together

A single non-interactive proof is believed because of a reduction: an adversary that makes the
verifier accept a false statement can be turned into one that breaks a cryptographic hardness
assumption. For recursive proofs against a quantum attacker, that reduction has three separate
gaps.

1. **The base argument against a quantum attacker.** A non-interactive argument is an interactive
   one with its challenges taken from a hash. Its security is proved with the hash modelled as a
   random oracle. A quantum attacker can query the hash in superposition, which is the quantum
   random oracle model (QROM), and the classical proofs do not carry over as they are. To the
   extent that they do carry over, it may require different assumptions or arguments, and result
   in a different security bound.
2. **The recursion step.** A step that verifies another proof computes that proof's challenges,
   so its circuit evaluates the hash. But no proof system can prove a statement about an oracle.
   Every recursive construction therefore replaces the oracle by a concrete hash function and
   argues heuristically that nothing is lost. This holds classically and quantumly alike.
3. **Depth.** Many security proofs extract a witness by running the attacker several times with
   different challenges, which is called rewinding. To extract from a proof of a proof, the
   extractor must rewind an attacker that is itself an extractor. The cost multiplies at each
   level, so it is a polynomial raised to the depth. An extractor that reads the witness from the
   attacker's oracle queries, without rewinding, is called straight-line, and its cost does not
   multiply.

The second gap has no known remedy for a plain random oracle. Chen, Chiesa, Gur, O'Connor, and
Spooner [\[CCGOS2023\]](#ref-ccgos2023) give proof-carrying data without the heuristic in a model
where the oracle has a low-degree extension, which a circuit can check. Against a quantum attacker
they claim only that their scheme "is plausibly post-quantum secure", and leave provable security
with quantum access to that oracle "to future work".

The heuristic is also known to fail in one setting. Khovratovich, Rothblum, and Soukhanov
[\[KRS2025\]](#ref-krs2025) attack a Fiat–Shamir-compiled argument by choosing a circuit that
computes the argument's own challenge. The attacker there chooses the circuit. It is commonly
believed that circuits fixed by honest designers are safe to use with recursion, but nobody has a
principled account of why; there is an absence of attacks, and no more.

### Where Kishu stands

Kishu's commitments are Akita's [\[DBK+2026\]](#ref-dbk2026). Three facts set its position.

**Akita's theorem is classical.** Its authors "prove noninteractive knowledge soundness of Akita in
the classical random oracle model", and say that "a proof in the quantum random oracle model (QROM)
remains future work". They name the obstacle as "a QROM Fiat–Shamir theorem for this multi-round,
coordinate-wise extraction tree".

**The generic quantum route is closed by a lower bound.** Don, Fehr, and Majenz
[\[DFM2020\]](#ref-dfm2020) show that the Fiat–Shamir transformation of a generic public-coin
interactive proof system of $2n + 1$ rounds loses a factor of order $q^{2n}$ in the QROM, for
$q$ queries. This is for a public-coin proof system about which nothing further is known than
its interactive soundness. They also show, by an attack built on Grover's search, that this loss
"is in general optimal, up to a constant that depends on the number of rounds only".

For a protocol of many rounds, this bound would say nothing. So a quantum knowledge soundness
theorem for Akita cannot come from treating it as a generic protocol of many rounds. It would have
to use structure that the lower bound's example lacks.

In terms of positive results, Lai, Malavolta, and Spooner [\[LMS2022\]](#ref-lms2022) prove
knowledge soundness of lattice folding protocols against quantum attackers, by a quantum form of
rewinding. They say that all their results "concern the protocol in the interactive setting". By
combining a technique of Bitansky, Brakerski, and Kalai [\[BBK2022\]](#ref-bbk2022) with rewinding,
Cini, Malavolta, Nguyen, and Wee [\[CMNW2024\]](#ref-cmnw2024) do reach a knowledge soundness
result in the QROM. Their extractor runs in polynomial time "for constant-round protocols", and
they note that "for log-round protocol, the runtime of the extractor is slightly super-polynomial".
Their concrete scheme has a constant number of rounds, and pays for it: its proofs are about
0.5 Mbytes at degree $2^{20}$ and 5 Mbytes at $2^{30}$, where Akita's are under 0.1 Mbytes.

The structure known to get around the \[DFM2020\] lower bound in the case of hash-based arguments
is round-by-round soundness, where each challenge has a small error of its own
[\[CMS2019\]](#ref-cms2019). Akita's classical Fiat–Shamir theorem is built on it.

Its proof has two kinds of stage. A stage that "only tests a witness already fixed by the transcript
needs no rewinding", and is charged by round-by-round soundness: each oracle query pays the error of
the challenge that it addresses. A stage that recovers the witness combines several transcripts by
special soundness, which is rewinding. The theorem composes the opening with "any public-coin
reduction from an application relation" to a row of evaluations that is "round-by-round sound for
the committed vectors". Its bound is the interactive protocol's error, plus the number of queries
times the largest error of a challenge.

So the part of Akita's analysis that tests a fixed witness has the shape that the QROM results for
hash-based arguments use. The part that recovers the witness is where a quantum proof would need
rewinding over correlated challenges, as that of \[CMNW2024\] does.

A parameter question follows for the first part. A quantum attacker searching the oracle for a good
challenge succeeds with about $q^2 \varepsilon$ where a classical one has $q \varepsilon$, for an
error $\varepsilon$ a challenge. So an error of $2^{-128}$ a challenge gives about 64 bits against
quantum queries, not 128. Akita's stated bounds "take no credit for proof-of-work".

**Kishu cannot have a straight-line extractor in the plain random oracle model.** This is an
argument from counting, sketched here. A straight-line extractor must read the witness from
something that the prover sent or queried. A succinct proof is too short to hold it. A Merkle
commitment is extractable because the prover must hash the witness to commit to it. An Ajtai
commitment compresses the witness without any oracle query on it, so there is nowhere to read it
from. Nor can the commitment itself be modelled as a random oracle: it is a public linear map, which
the prover evaluates without a query, and the proof system relies on its being linear. A trapdoor
for the commitment's matrix does not help: it finds some short preimage, not the prover's, and an
arbitrary preimage does not satisfy the claimed evaluations.

So for Kishu, extraction is by rewinding, and depth is a second assumption beside the recursion
heuristic. For the hash-based families depth is not an assumption, since their extraction is
straight-line. The frontier page ranks the families by their hardness assumptions, and does not
show this difference.

## What the design can do

None of the following removes the recursion heuristic. Each narrows who relies on it, or how deep
the rewinding goes, or what an attack could reach.

### Count the depth, and bound it

A step's header can carry two counters: a private depth and a public depth.

- A step with zero knowledge adds one to the private depth. A merge sets it to one more than the
  larger of its inputs' depths.
- The fold that hands a transaction to a public aggregator checks that the private depth is within a
  fixed bound. It then erases the depth, so that nothing shows how many private steps the
  transaction took.
- From then on each step adds to the public depth in the same way. A private step does not accept
  an input that has a public depth, so a chain cannot alternate between the two and escape both
  bounds.

With the private depth bounded by a constant, rewinding costs a polynomial, and knowledge
soundness of one step is what is needed, with the bound written into the theorem. The public
aggregation can be built as a tree, so that its depth is logarithmic in the number of blocks.

The counters are maintained by fixed circuits and are as sound as the steps that keep them, which
is consistent by induction within the bound.

A note's lineage is the case this does not yet fit. It advances once an epoch for as long as the
note lives, privately. As a chain it exceeds any constant bound. Kept as a tree, in the arrangement
that holds a logarithmic number of partial proofs, its depth is logarithmic in the note's age.

### Publish the intermediate proofs

Extraction exists to get an inner proof out of the prover of an outer one. Where the inner proofs
are published, nobody needs to extract them.

A node that sees every intermediate proof verified as it appears needs much less. Each published
proof's statement has only public inputs, so it is a deterministic statement, and the soundness of
that one proof establishes it. The correctness of the latest state follows by induction over the
published proofs, and no level's loss multiplies another's. A published proof also has to be
checkable by anyone, so it carries a real opening and not a deferred one. Each publication
therefore discharges the accumulated claims about commitments.

So full nodes do not rely on public depth at all. They do rely on the bound on private depth.

### Give light clients a second line

A light client that verifies only the latest proof does rely on the recursion, to the sum of the
public and private depths. It can be given a second, independent reason to believe the state:
that the proof belongs to a chain with at least a given amount of work. That is shown by sampling
the chain's history, as FlyClient does [\[BKLZ2020\]](#ref-bklz2020). Zcash's block headers
commit to that history [\[ZIP-221\]](#ref-zip221).

To deceive such a client an attacker must forge a recursive proof and also have it committed in a
chain of enough work. The second needs a majority of work to build on a block that full nodes
reject, and full nodes are not exposed to an attack on public depth. So the client's assurance is
the recursion's soundness or the honest majority's validation, whichever holds.

Two things are needed for it. The proof's statement must name the chain, by taking the history's
root as a public input. And the history must bind the state that each block's proof attests.

Sampling the intermediate proofs themselves adds little. Sampling works for work because a forger
must fake a large fraction of it; one false step is enough for an invalid state.

### Keep chosen circuits out of the steps

The known attack needs the attacker to choose the circuit. Zoodles' circuits are fixed, and that
is a property to keep.

This applies differently in Kishu than in a system that gives each circuit a step of its own. A
Kishu step is one committed witness and one constraint check over everything packed into it, its
merge included. An attacker-chosen circuit in a step would put the whole step's relation in doubt,
and a step whose relation is broken can assert falsely that the steps before it verified.

A programmable predicate, such as a contract's, can still be supported without sharing a step.
Our aim here is to ensure that any problem in the recursion due to attacker-chosen circuits cannot
affect balance integrity. The following argument is only a sketch.

Such a proof would be made on its own, as a first step with no merge in it, and a fixed step
would verify that proof. If the attack succeeds against the predicate's proof, then the fixed
step's statement, that the verifier accepts, is true, and nothing false has been proved about
the fixed relation. The damage is that a predicate was accepted falsely. We can then design the
system so that nothing that balance integrity relies on comes from the predicate's outputs.

The following additional conditions must hold:

1. the predicate's step contains no merge;
2. the two transcripts are domain-separated; and
3. a faked range check in the predicate's proof, which leaves its committed witness long, makes
   the accumulated witness fail the final norm check and does not corrupt it.

The last condition is the one place where the predicate's unsoundness touches the shared
accumulator, and it needs a real argument.

### Pin what the security argument needs

A security proof for a shielded protocol needs particular values: a note's fields, its keys. The
ordinary way to get them from an attacker is to extract the whole witness. A weaker demand on the
proof system is possible if those values are determined by what is public.

**A compressing hash determines nothing.** A note commitment is a 256-bit hash of 104 bytes. Every
digest has a vast number of preimages, with every value among them. So the statement that some
opening of a commitment has a given value is almost always true, and plain soundness, which
establishes only that a witness exists, says nothing about it.

If the hash is modelled as a random oracle, a security proof can read the points at which the
attacker queried it, and so read a commitment's opening. That is one way to pin a note's fields. Its
price is that the circuit also proves facts about that hash, which is the recursion heuristic again,
applied to the application's hash.

**A tag can stand in for knowledge of a key.** The statement that a quantum key has a preimage,
$\mathsf{qk} = \mathsf{H^{qk}}(\mathsf{qsk})$, is true for every honest key, so soundness alone
does not stop a forger. Adding a public tag
$t = \mathsf{PRF}_{\mathsf{qsk}}(\mathsf{digest})$ to the statement changes that: only the tags of
the key's few preimages make it true, so a forger must predict the function without the key.
Unforgeability then follows from soundness, zero knowledge, and the function's security, with no
extraction. This is Bellare and Goldwasser's construction of a signature from a non-interactive
proof [\[BG1989\]](#ref-bg1989). It costs one keyed compression and the tag. In a shielded spend
the quantum key is itself hidden, so the tag pins $\mathsf{qsk}$ only relative to $\mathsf{qk}$,
and something else must pin $\mathsf{qk}$.

**A second commitment that can be read back.** The values to pin could be committed, inside the
proof system, under a commitment of the kind that an encryption is: linear, like Ajtai's, and not
compressing. As deployed its key is a hash output with no trapdoor. In a security proof the key is
replaced by one with a trapdoor, which the hardness of learning with errors makes undetectable, and
the reduction decrypts the commitment, with no rewinding. Being linear, it folds as Ajtai's does,
and Kishu's opening already keeps several groups of commitments apart.

| Part of the witness | Commitment | How a security proof obtains it |
|---|---|---|
| a note's short secret, a step's header, the inner proof's messages | of the encryption kind | by decrypting |
| the trace of the hashing | Ajtai | it is determined by the above |
| the accumulated claims about commitments | Ajtai | by rewinding, to the bounded private depth |

Each level's argument is then about one proof whose statement is determined, so the levels' losses
add. The commitment's cost has not been counted. It is at least as large as what it holds, which
for the inner proof's messages is a few kilobytes a step.

**The transcript already hashes the inner proof.** In the random oracle model there is a cheaper
form of the same idea. A merge recomputes the inner proof's transcript, which is a hash chain over
that proof's messages, and the inner prover made the same queries. So the chain's last output is a
hash of the inner proof whose correctness the merge already proves. A random first key for the
chain keeps it from confirming a guess, and the proof's last message, which no challenge follows,
would have to be absorbed too. An extractor can then read the inner proof's messages from the
queries.

This does not make plain soundness enough. Accepting proofs of false statements exist at points
that nobody has queried. What the argument needs is that an accepted outer proof implies that the
inputs to its hash gates were queried by the attacker. That is a claim about knowledge, though only
of those inputs. Whether it can be proved for each level separately is open, and so is any form of
it in the QROM.

## Open questions

- Whether the round-by-round part of Akita's Fiat–Shamir analysis carries over to the QROM as the
  results for hash-based arguments do, what error a challenge then needs, and how its stages that
  recover the witness can be handled.
- Whether the lemma about hash gates' inputs holds, level by level.
- The cost in Kishu of a commitment of the encryption kind, for a few kilobytes a step.
- Whether a note's lineage, which is determined by the note's secret and the public epoch trees,
  can be argued from pinned values and so need not count against the private depth.
- An argument for the last condition on a programmable predicate.
- The frontier page does not show which families extract in a straight line.

## References

- <a id="ref-bbk2022"></a>[BBK2022] Nir Bitansky, Zvika Brakerski, Yael Tauman Kalai. Constructive
  post-quantum reductions. 2022. <https://arxiv.org/abs/2203.02314>
- <a id="ref-bg1989"></a>[BG1989] Mihir Bellare, Shafi Goldwasser. New paradigms for digital
  signatures and message authentication based on non-interactive zero knowledge proofs. CRYPTO 1989,
  pages 194–211. <https://doi.org/10.1007/0-387-34805-0_19>
- <a id="ref-bklz2020"></a>[BKLZ2020] Benedikt Bünz, Lucianna Kiffer, Loi Luu, Mahdi Zamani.
  Flyclient: super-light clients for cryptocurrencies. IEEE Symposium on Security and Privacy
  2020. <https://eprint.iacr.org/2019/226>
- <a id="ref-ccgos2023"></a>[CCGOS2023] Megan Chen, Alessandro Chiesa, Tom Gur, Jack O'Connor,
  Nicholas Spooner. Proof-carrying data from arithmetized random oracles. EUROCRYPT
  2023. <https://eprint.iacr.org/2023/587>
- <a id="ref-cmnw2024"></a>[CMNW2024] Valerio Cini, Giulio Malavolta, Ngoc Khanh Nguyen, Hoeteck
  Wee. Polynomial commitments from lattices: post-quantum security, fast verification and
  transparent setup. CRYPTO 2024. <https://eprint.iacr.org/2024/281>
- <a id="ref-cms2019"></a>[CMS2019] Alessandro Chiesa, Peter Manohar, Nicholas Spooner. Succinct
  arguments in the quantum random oracle model. TCC 2019. <https://eprint.iacr.org/2019/834>
- <a id="ref-dbk2026"></a>[DBK+2026] Quang Dao, Omid Bodaghi, Amirhossein Khajehpour, Giuseppe
  Vitto, Mohammadtaghi Badakhshan, Markos Georghiades, Fengrun Liu, Jiapeng Zhang, Justin Thaler.
  Akita: a high-performance lattice-based polynomial commitment scheme.
  2026. <https://eprint.iacr.org/2026/1983>
- <a id="ref-dfm2020"></a>[DFM2020] Jelle Don, Serge Fehr, Christian Majenz. The
  measure-and-reprogram technique 2.0: multi-round Fiat–Shamir and more. CRYPTO
  2020. <https://eprint.iacr.org/2020/282>
- <a id="ref-krs2025"></a>[KRS2025] Dmitry Khovratovich, Ron D. Rothblum, Lev Soukhanov. How to
  prove false statements: practical attacks on Fiat–Shamir. 2025. <https://eprint.iacr.org/2025/118>
- <a id="ref-lms2022"></a>[LMS2022] Russell W. F. Lai, Giulio Malavolta, Nicholas Spooner. Quantum
  rewinding for many-round protocols. TCC 2022. <https://eprint.iacr.org/2022/889>
- <a id="ref-zip209"></a>[ZIP-209] Sean Bowe. ZIP 209: Prohibit Out-of-Range Chain Value Pool
  Balances. <https://zips.z.cash/zip-0209>
- <a id="ref-zip221"></a>[ZIP-221] Jack Grigg. ZIP 221: FlyClient - Consensus-Layer Changes.
  <https://zips.z.cash/zip-0221>
