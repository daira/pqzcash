# Tanuki

Tanuki is a paper variant of [Hinoki](../book/src/proof-systems/hinoki.md), taking some ideas from
[Kishu](../book/src/proof-systems/kishu.md), that we have priced. Hinoki's author has since built
his own version of it, from an earlier description, which is [reported below](#an-implementation).
"Tanuki" (named after the Japanese raccoon dog associated with legends of shape-changing) is a
codename, pending a decision of whether to merge these changes into Hinoki. It keeps Hinoki's
commitment and opening and changes the checking field.

Tanuki is priced here from parts that are measured or counted elsewhere, to see whether it is worth
building. Like Hinoki it is one proof with no accumulation. For zero knowledge it would take
Hinoki's masking, which is experimental; the estimates are without it but where they say otherwise.

Its comparison is mainly with Hinoki. Both are hash-based and rest on no lattice assumption, and
they make different trades: Hinoki proves Pallas arithmetic natively and pays for sum-checks and a
lift over Pallas, and Tanuki has a small checking field and pays to emulate Pallas. Kishu is a
different kind of candidate. Its opening is Akita's, which rests on lattice assumptions, and for one
who accepts those it reaches a higher security floor efficiently.

## What it is

- **Variables.** A variable is an integer of a declared width, as in the arithmetization that
  Kishu offers the writer of a circuit. Tanuki commits it as its bits, an interval of one committed
  string, as Hinoki's slots are. So no range check is proved, and nothing is split into tribits.
- **Constraints.** Kishu's: of degree two, over the quadratic extension of the 64-bit field. A
  Pallas value enters by limbs or by its residue, which are Kishu's
  [two routes](kishu-circuits.md#pasta-multiplication-by-two-routes) for a multiplication.
- **Hashes.** In the same arithmetization, as bits under constraints of degree two, where Hinoki
  has a relation over the binary field for them.
- **Circuits.** A Halo 2 circuit can be compiled to this arithmetization, as Hinoki compiles one to
  its own. A gate of higher degree is split into products of two, each with a slot for its
  result, and a product over Pallas is an integer relation with a quotient, checked by the
  fingerprint route, on which a circuit's products
  [share one quotient](kishu-circuits.md#the-fingerprint-route). A circuit written for the
  arithmetization needs fewer multiplications than one compiled so, and the estimates here are of
  circuits written for it.
- **Commitment and opening.** Hinoki's: the bits packed into the binary field under a hash-based
  code, and opened by BEEP. The exponent lift carries a claim over the extension, which is two
  coordinates of 64 bits, so it needs <!--fig:tanuki_digits-->2<!--/fig--> product trees for each
  column where Hinoki's Pallas element needs <!--fig:hinoki_shape_digits-->3<!--/fig-->.

## Its price

Every part of the price is taken from somewhere else.

- The witness's bits are Kishu's digits for the circuit, read as bits. Kishu holds a value of
  $k$ bits as $\lfloor k/3 \rfloor$ tribits and a bit for each bit left over, so the two designs
  count the same bits.
- The product trees are at the time that Hinoki's
  [hybrid prover](hinoki-measurements.md#the-hybrid-prover) measures for its own, which are of two
  digits, for each column of the grid that the witness fills. That measurement is of a masked
  proof.
- The bit sum-check is at the rate of the Booleanity draft's measured sum-check over the 64-bit
  field, <!--fig:tanuki_bit_sumcheck_ns-->3.3<!--/fig--> ns a bit, where Hinoki's is over
  Pallas.
- The rest of the opening, BEEP, the commitment, and the grinding are at Hinoki's measured rates.
- A circuit with Pallas multiplications also commits the fingerprint route's [column
  sums](kishu-circuits.md#the-fingerprint-route) for its witness. Tanuki is one proof and its digits
  are bits, so a sum has up to <!--fig:column_terms_bits-->$2^{19}$<!--/fig--> terms and the sums
  are few: <!--fig:tanuki_route_bits-->5,500<!--/fig--> bits for the IronwoodJoinSplit, with the
  shared quotient. Its verifier computes a weight for each term of a sum,
  which <!--guard:column_sum_verifier_share:923ca3-->is <!--fig:tanuki_verify_sums_ms-->1.4<!--/fig--> ms
  for that circuit, a small part of its time.<!--/guard-->
- The constraints are Kishu's own count for the circuit, less its range checks' products. A
  Tanuki variable is one variable where Kishu recomposes a value from its digits, so this is an
  upper estimate.

The circuits and the profile are taken as they are. The circuits are Kishu's, which were chosen
for Akita's costs, where a digit's size matters and not only the count of bits. The opening's
profile is the measured Hinoki circuit's. Neither has been chosen again for Tanuki, so its
estimates can probably be improved on.

The table gives the estimates for a proof on one thread, by part.

<table class="compact">
<thead><tr><th>Circuit</th><th>Pallas by</th><th>Witness bits</th><th>Trees</th><th>Bit sum-check</th><th>Rest of opening</th><th>Commit-<br>ment</th><th>Grinding</th><th>Constraints</th><th>Proof</th><th>Proof size</th></tr></thead>
<tbody><!--fig:tanuki_rows-->
<tr><td>The IronwoodJoinSplit</td><td>limbs</td><td style="text-align: right">10.9 million</td><td style="text-align: right">201 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">92 ms</td><td style="text-align: right">131 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">19 ms</td><td style="text-align: right">493 ms</td><td style="text-align: right">76 kbytes</td></tr>
<tr><td>The IronwoodJoinSplit</td><td>fingerprint</td><td style="text-align: right">3.98 million</td><td style="text-align: right">74 ms</td><td style="text-align: right">13 ms</td><td style="text-align: right">34 ms</td><td style="text-align: right">33 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">14 ms</td><td style="text-align: right">183 ms</td><td style="text-align: right">65 kbytes</td></tr>
<tr><td>A recovery transaction of one input</td><td>limbs</td><td style="text-align: right">4.57 million</td><td style="text-align: right">85 ms</td><td style="text-align: right">15 ms</td><td style="text-align: right">39 ms</td><td style="text-align: right">65 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">7 ms</td><td style="text-align: right">226 ms</td><td style="text-align: right">71 kbytes</td></tr>
<tr><td>A recovery transaction of one input</td><td>fingerprint</td><td style="text-align: right">1.59 million</td><td style="text-align: right">30 ms</td><td style="text-align: right">5 ms</td><td style="text-align: right">13 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">5 ms</td><td style="text-align: right">86 ms</td><td style="text-align: right">59 kbytes</td></tr>
<tr><td>A Bonsai verifier</td><td>none in it</td><td style="text-align: right">16.5 million</td><td style="text-align: right">305 ms</td><td style="text-align: right">54 ms</td><td style="text-align: right">140 ms</td><td style="text-align: right">131 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">72 ms</td><td style="text-align: right">717 ms</td><td style="text-align: right">76 kbytes</td></tr>
<tr><td>A Bonsai verifier with BLAKE3 for BLAKE2s</td><td>none in it</td><td style="text-align: right">14.4 million</td><td style="text-align: right">266 ms</td><td style="text-align: right">47 ms</td><td style="text-align: right">122 ms</td><td style="text-align: right">131 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">63 ms</td><td style="text-align: right">644 ms</td><td style="text-align: right">76 kbytes</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE3</td><td>none in it</td><td style="text-align: right">3.41 million</td><td style="text-align: right">64 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">29 ms</td><td style="text-align: right">33 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">15 ms</td><td style="text-align: right">167 ms</td><td style="text-align: right">65 kbytes</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE2s</td><td>none in it</td><td style="text-align: right">4.83 million</td><td style="text-align: right">90 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">41 ms</td><td style="text-align: right">65 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">21 ms</td><td style="text-align: right">248 ms</td><td style="text-align: right">71 kbytes</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE3)</td><td>none in it</td><td style="text-align: right">4.36 million</td><td style="text-align: right">81 ms</td><td style="text-align: right">14 ms</td><td style="text-align: right">37 ms</td><td style="text-align: right">65 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">19 ms</td><td style="text-align: right">232 ms</td><td style="text-align: right">71 kbytes</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE2s)</td><td>none in it</td><td style="text-align: right">5.77 million</td><td style="text-align: right">108 ms</td><td style="text-align: right">19 ms</td><td style="text-align: right">49 ms</td><td style="text-align: right">65 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">25 ms</td><td style="text-align: right">282 ms</td><td style="text-align: right">71 kbytes</td></tr><!--/fig--></tbody>
</table>

The <!--guard:tanuki_route:faa497-->limb route takes <!--fig:tanuki_limbs_bits_x-->2.7<!--/fig-->
times the bits of the fingerprint route for the IronwoodJoinSplit, and every cost but the grinding
follows the bits. So Tanuki's configurations take the fingerprint route.<!--/guard--> In Kishu the
two routes are closer, because Akita's cost follows a digit's size and not only the count.

For <!--guard:tanuki_parts:f6f5e8-->the IronwoodJoinSplit by the fingerprint route the product trees
are the largest part, at <!--fig:tanuki_trees_pct-->40<!--/fig-->%, even at two digits. The
constraints are <!--fig:tanuki_constraints_pct-->8<!--/fig-->%.<!--/guard--> So the estimate is
insensitive to Kishu's sum-check rates and sensitive to Hinoki's opening rates, which are measured.
One part has a rate that is transplanted to a setting that it was not measured in: the bit
sum-check, <!--fig:tanuki_transplanted_pct-->7<!--/fig-->% of the
time. <!--guard:tanuki_bit_sumcheck_bound:4f546f-->The hybrid measures a bit sum-check over the same
field, which for a witness padded as Tanuki's is
takes <!--fig:tanuki_bit_sumcheck_upper_ms-->44<!--/fig--> ms where the estimate
has <!--fig:tanuki_bit_sumcheck_ms-->13<!--/fig--> ms. With it the proof would
take <!--fig:tanuki_ijs_upper_ms-->213<!--/fig--> ms.<!--/guard--> That is an upper reference and
not a measurement of Tanuki's: the hybrid's sum-check carries weights that came from Pallas, in
limbs, where Tanuki's are native to the field.

That <!--guard:tanuki_against_others:6bed5b-->estimate, <!--fig:tanuki_ijs_ms-->183<!--/fig--> ms,
is <!--fig:tanuki_under_hinoki_pct-->48<!--/fig-->% under Hinoki's
measured <!--fig:hinoki_prove_s-->0.353<!--/fig--> s for the same statement with no
masking.<!--/guard--> Its proof is <!--fig:tanuki_ijs_kb-->65 kbytes<!--/fig-->, and its assumptions
are a hash function's, as Hinoki's are.

Against <!--guard:tanuki_against_kishu:7a3c5d-->Kishu, the estimate
is <!--fig:tanuki_over_kishu_pct-->16<!--/fig-->% above
the <!--fig:tanuki_kishu_ijs_ms-->158<!--/fig--> ms that the model gives one proof with no zero
knowledge. For a recovery transaction of one input it
is <!--fig:tanuki_recovery_ms-->86<!--/fig--> ms against
Kishu's <!--fig:tanuki_kishu_recovery_ms-->128<!--/fig--> ms: Kishu's opening has a part that does
not shrink with the circuit, and Tanuki's cost is nearly proportional to the witness, so Tanuki does
relatively better on a smaller circuit.<!--/guard-->

## Against Hinoki, part by part

The table sets Tanuki's estimate for the IronwoodJoinSplit against Hinoki's measured proof of it.

<table class="compact">
<thead><tr><th>Part</th><th>Hinoki, measured</th><th>Tanuki, estimated</th><th>Saving</th></tr></thead>
<tbody><!--fig:tanuki_against_hinoki_rows-->
<tr><td>The binary relation: its sum-check, and packing its witness</td><td style="text-align: right">105 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">105 ms</td></tr>
<tr><td>The bit sum-check</td><td style="text-align: right">62 ms</td><td style="text-align: right">13 ms</td><td style="text-align: right">49 ms</td></tr>
<tr><td>The product trees</td><td style="text-align: right">92 ms</td><td style="text-align: right">74 ms</td><td style="text-align: right">18 ms</td></tr>
<tr><td>The products over Pallas, or the constraints</td><td style="text-align: right">14 ms</td><td style="text-align: right">14 ms</td><td style="text-align: right">0 ms</td></tr>
<tr><td>The rest of the opening</td><td style="text-align: right">31 ms</td><td style="text-align: right">34 ms</td><td style="text-align: right">-2 ms</td></tr>
<tr><td>The commitment</td><td style="text-align: right">33 ms</td><td style="text-align: right">33 ms</td><td style="text-align: right">0 ms</td></tr>
<tr><td>Grinding</td><td style="text-align: right">15 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">0 ms</td></tr>
<tr><td>A proof</td><td style="text-align: right">353 ms</td><td style="text-align: right">183 ms</td><td style="text-align: right">170 ms</td></tr><!--/fig--></tbody>
</table>

Each <!--guard:tanuki_against_hinoki_sums:b5e7cb-->column sums to its proof's
time.<!--/guard--> <!--guard:tanuki_against_hinoki:804dcf-->The largest saving is that there is no
binary relation. The next is the bit sum-check, which runs over a small field, and the third is the
product trees, which have two digits where Hinoki's have three. The other parts differ
little.<!--/guard--> <!--guard:tanuki_more_bits:7dbbf4-->The two witnesses are nearly the same size:
Tanuki's has <!--fig:tanuki_bits_over_hinoki_x-->1.1<!--/fig--> times the bits of Hinoki's, and pads
to the same length.<!--/guard--> Hinoki's curve arithmetic is native, a slot for each field element.
Tanuki's commits a result of 255 bits for each product, and one quotient for all of them.

A <!--guard:tanuki_binary_lift:b863fd-->smaller change within Hinoki is to keep the binary
relation's bits out of the lift. By the stages above that would save it
between <!--fig:hinoki_binary_lift_min_ms-->32<!--/fig-->
and <!--fig:hinoki_binary_lift_max_ms-->65<!--/fig--> ms, the less if the bit sum-check and the rest
of the opening follow the padded length, of the <!--fig:tanuki_saving_ms-->170<!--/fig--> ms that
Tanuki saves.<!--/guard--> Hinoki's [hybrid prover](hinoki-measurements.md#the-hybrid-prover) has
since made that change, and measures <!--fig:hinoki_hybrid_separate_ms-->32<!--/fig--> ms for it.
Tanuki does not use the change: its hashes are bits of the one witness and go through the lift.

## With zero knowledge

Tanuki's commitment and opening are Hinoki's, so its zero knowledge is taken to be Hinoki's compact
masking. Hinoki's circuit is measured at one profile with that masking and without, and the two
traces time the same parts. <!--guard:tanuki_zk_masking:25fa30-->The masking
adds <!--fig:hinoki_masking_commitment_pct-->28<!--/fig-->% to the
commitment, <!--fig:hinoki_masking_sumcheck_pct-->18<!--/fig-->% to the bit sum-check,
and <!--fig:hinoki_masking_beep_pct-->62<!--/fig-->% to BEEP's work less its grinding. The rest of a
proof, which a masked trace times as one stage, changes
by <!--fig:hinoki_masking_rest_pct-->2.0<!--/fig-->%.<!--/guard--> Tanuki's parts are scaled so,
with its constraints' sum-check taken to mask as the bit sum-check does, and the proof and the
verifier have what the masking adds to Hinoki's.

That <!--guard:tanuki_zk:4209d6-->gives <!--fig:tanuki_zk_ijs_ms-->207<!--/fig--> ms for the
IronwoodJoinSplit, <!--fig:tanuki_zk_over_pct-->13<!--/fig-->% more than with none, against
the <!--fig:tanuki_zk_hinoki_ms-->319<!--/fig--> ms measured for Hinoki's hybrid prover, which is
masked, and the <!--fig:tanuki_zk_kishu_ijs_ms-->307<!--/fig--> ms that the model gives one proof by
Kishu with zero knowledge.<!--/guard--> Its proof is <!--fig:tanuki_zk_ijs_kb-->71 kbytes<!--/fig-->
and its verifier <!--fig:tanuki_zk_ijs_verify_ms-->27<!--/fig--> ms. A recovery transaction of one
input is <!--fig:tanuki_zk_recovery_ms-->98<!--/fig--> ms. <!--guard:tanuki_zk_points:ef6da0-->Each
of Tanuki's configurations has one with zero knowledge beside it.<!--/guard-->

Three cautions go with these figures. The masking has no security analysis that this study has seen.
It is one implementation, measured before any tuning, so its cost is probably an upper estimate. And
a part of what is measured is over Pallas: Hinoki hides the products of its sum-check over Pallas
with committed multiplication triples. Tanuki would need the same kind of mask for its constraints,
with triples in the 64-bit field's extension, and that is not what was measured. It is a small
part. <!--guard:tanuki_zk_own_masks:5f56bf-->Hinoki's masking was also measured [layer by
layer](hinoki-measurements.md#the-masking-by-layer), and the two layers over Pallas
add <!--fig:hinoki_layers_pallas_ms-->6.5<!--/fig--> ms of
the <!--fig:hinoki_layers_total_ms-->102<!--/fig--> ms that full masking adds. Tanuki's estimate
has <!--fig:tanuki_zk_own_masks_ms-->4.8<!--/fig--> ms for masking its own two
sum-checks.<!--/guard--> The rest of the masking is in the commitment and the opening, which Tanuki
has as Hinoki has them.

## Circuits of hashes alone

The table has the applications that are hashes alone, each from Kishu's count of its digits, which
for a hash are bits. <!--guard:tanuki_hash_apps:1ac106-->A Bonsai verifier is estimated
at <!--fig:tanuki_bonsai_ms-->717<!--/fig--> ms and a leanSPHINCS verifier with BLAKE3
at <!--fig:tanuki_leansphincs_blake3_ms-->167<!--/fig--> ms, where Hinoki's estimates
are <!--fig:tanuki_hinoki_bonsai_s-->2.21<!--/fig--> s
and <!--fig:tanuki_hinoki_leansphincs_blake3_s-->0.463<!--/fig--> s. For each of
the <!--fig:tanuki_hash_apps-->6<!--/fig--> such applications that both price, Tanuki's estimate is
between three tenths and a half of Hinoki's.<!--/guard--> The two commit about the same number
of bits for these hashes. The difference is that each of Hinoki's bits pays for the binary sum-check
and its packing, and for the Pallas side as well, where Tanuki's pays for a sum-check over a small
field. <!--guard:tanuki_hash_sha3:590e49-->SHA-3 is the exception. It is all bit logic and so suits
a binary relation best: Tanuki's witness for a circuit hashed with it
is <!--fig:tanuki_sha3_bits_x-->2.7<!--/fig--> times Hinoki's, and pads beyond the lengths that are
priced, so Tanuki has no estimate there.<!--/guard--> As for Hinoki, a circuit is priced only where
its witness pads to a length from half the measured circuit's to four times it, and the longer ones
extrapolate the rates.

## Its verifier

Hinoki's verifier was timed by stage for the IronwoodJoinSplit, and
[most of it](hinoki-measurements.md#the-verifiers-stages) is work that Tanuki does not have: the
binary relation and the products over Pallas. What Tanuki keeps is the opening's verification,
which is taken from that measurement with the part that the lift's digits set at two digits of
three: <!--fig:tanuki_verify_opening_ms-->8.57<!--/fig--> ms. To that is added the evaluation of
the constraints at a point, as one pass over Kishu's coefficients for the circuit and a
multiplication for each product term, <!--fig:tanuki_verify_constraints_ms-->12<!--/fig--> ms
for the IronwoodJoinSplit. That is a verifier that evaluates the constraints itself, as Hinoki's
does, with no commitment to them.

So <!--guard:tanuki_verify:67cd72-->the estimate is <!--fig:tanuki_verify_ms-->21<!--/fig--> ms for
the IronwoodJoinSplit, under a third of Hinoki's
measured <!--fig:hinoki_verify_ms-->85.3<!--/fig--> ms, and the evaluation of the constraints is the
larger part of it.<!--/guard--> For a recovery transaction of one input it
is <!--fig:tanuki_verify_recovery_ms-->14<!--/fig--> ms.

With no proof-carrying data the frontier page takes a decider to be [the whole verification of the
one proof](pareto-template.html#no-pcd), so Kishu's then has the same evaluation of its constraints
added to its check of the opening. The model has no such count for BitZ, the 𝔽₂ family, or Akita's
own fields, whose deciders stay the check of an opening and are low by that much.

## An implementation

Tal Derei, Hinoki's author, built a version of this arithmetization and [reported
it](https://github.com/zcash/halo2/pull/1021#issuecomment-7598960535) on Hinoki's pull request. It
is his reading of a description that was sent to him before this page had its present primes and
column sums. Its code is the branch `tanuki-experiment` of zcash/halo2, at revision `57624ca9`. A
compiler of his own lowers the same Halo 2 circuit of the IronwoodJoinSplit, with two inputs and two
outputs and with masking, to constraints over the small field, with the products over Pallas checked
modulo three fresh primes. On one worker of an Apple M3 Pro, the medians of ten warm proofs:

| | Proof |
|---|---|
| All of the circuit in the small field, as first compiled | about 1.02 s |
| The same, with XORs inlined into word additions and more advice eliminated | 751 ms |
| His hybrid: Pallas for the gates and lookups, the small field for the bit sum-check | 515 ms |

The first version's witness padded to twice the words of the hybrid's, and the second to the same
number. He kept the hybrid, and gives the reason: Hinoki already had XORs that are linear over the
binary field and whole-word additions checked by equations, and the version in the small field
added quadratic checks for XORs and proved the Pasta gates in three sampled fields. The cheaper
field operations did not make up for that.

This is the only measurement of anything like Tanuki, and it does not confirm the estimates on
this page. Those
give <!--fig:tanuki_zk_ijs_ms-->207<!--/fig--> ms for the same statement with zero knowledge,
on a faster machine. The two differ in more than the machine:

- His circuit is compiled from a Halo 2 circuit, and keeps that circuit's products as they are,
  of up to eight factors. The estimates assume a circuit written directly as constraints of degree
  two. Their counts are Kishu's, and a circuit written so may need fewer multiplications than a
  compiled one.
- Both share one quotient among the relations. He draws a weight of 128 bits for each relation and
  three primes of 64 bits, and his claims modulo them reach the bit sum-check through columns of
  limb products. The estimates have weights that are a tensor of challenges, four primes of 45 bits,
  and column sums that a native verifier lets be few.
- His hashes are in the small field, as the estimates' are. His first version committed each XOR's
  result with a quadratic check of its own. The version that he measured puts an XOR's expression
  into the word addition that takes it, with no bit committed for it, which is how Kishu's count,
  and so the estimates, have an XOR. What may differ is what those products cost: the estimates
  charge all of the circuit's constraints <!--fig:tanuki_constraints_ms-->14<!--/fig--> ms.

None of those is measured on this side. So the estimates are a claim about what a version written
for the arithmetization could reach, and the implementation is evidence that a compiled one does
not reach it. A way to test them is to lower the circuit's gates to degree two by hand and
reoptimize them, after which a simpler compiler suffices.

## What is not priced

- **A lookup argument.** Kishu's constraints select a table's entry with a coefficient for every
  entry, so each selection pays for the whole table, in the prover and again in this verifier.
  Hinoki has a lookup argument, and Tanuki could have one.
- **Hashes in a binary relation.** Hinoki's relation over the binary field could carry the hashes
  with its internal bits kept out of the lift. Whether that beats Kishu's way depends on the
  binary sum-check's rate, which is the least settled of Hinoki's.
- **Padding.** As for Hinoki, the measurements do not say whether a cost follows the bits in use
  or the length that they are padded to.
