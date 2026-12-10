# Tanuki

Tanuki is a paper variant of [Hinoki](../book/src/proof-systems/hinoki.md), taking some ideas from
[Kishu](../book/src/proof-systems/kishu.md), that we have priced but not built.
"Tanuki" (named after the Japanese raccoon dog associated with legends of shape-changing) is a
codename, pending a decision of whether to merge these changes into Hinoki. It keeps Hinoki's
commitment and opening and changes the checking field.

Tanuki is priced here from parts that are measured or counted elsewhere, to see whether it is
worth building. Like Hinoki it is one proof with no accumulation, and the current design does
not consider zero-knowledge.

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
  fingerprint route. A circuit written for the arithmetization needs fewer multiplications than
  one compiled so, and the estimates here are of circuits written for it.
- **Commitment and opening.** Hinoki's: the bits packed into the binary field under a hash-based
  code, and opened by BEEP. The exponent lift carries a claim over the extension, which is two
  coordinates of 64 bits, so it needs <!--fig:tanuki_digits-->2<!--/fig--> product trees for each
  column where Hinoki's Pallas element needs <!--fig:hinoki_shape_digits-->3<!--/fig-->.

## Its price

Every part of the price is taken from somewhere else.

- The witness's bits are Kishu's digits for the circuit, read as bits. Kishu holds a value of
  $k$ bits as $\lfloor k/3 \rfloor$ tribits and a bit for each bit left over, so the two designs
  count the same bits.
- The product trees are at Hinoki's measured time for each witness bit, for two digits of three.
- The bit sum-check is at the rate of the Booleanity draft's measured sum-check over the 64-bit
  field, <!--fig:tanuki_bit_sumcheck_ns-->3.3<!--/fig--> ns a bit, where Hinoki's is over
  Pallas.
- The rest of the opening, BEEP, the commitment, and the grinding are at Hinoki's measured rates.
- The constraints are Kishu's own count for the circuit, less its range checks' products. A
  Tanuki variable is one variable where Kishu recomposes a value from its digits, so this is an
  upper estimate.

The table gives the estimates for a proof on one thread, by part.

<table class="compact">
<thead><tr><th>Circuit</th><th>Pallas by</th><th>Witness bits</th><th>Trees</th><th>Bit sum-check</th><th>Rest of opening</th><th>Commit-<br>ment</th><th>Grinding</th><th>Constraints</th><th>Proof</th><th>Proof size</th></tr></thead>
<tbody><!--fig:tanuki_rows-->
<tr><td>The IronwoodJoinSplit</td><td>limbs</td><td style="text-align: right">10.9 million</td><td style="text-align: right">160 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">83 ms</td><td style="text-align: right">69 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">19 ms</td><td style="text-align: right">377 ms</td><td style="text-align: right">80 kbytes</td></tr>
<tr><td>The IronwoodJoinSplit</td><td>fingerprint</td><td style="text-align: right">6.14 million</td><td style="text-align: right">90 ms</td><td style="text-align: right">20 ms</td><td style="text-align: right">47 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">14 ms</td><td style="text-align: right">217 ms</td><td style="text-align: right">74 kbytes</td></tr>
<tr><td>A recovery transaction of one input</td><td>limbs</td><td style="text-align: right">4.57 million</td><td style="text-align: right">67 ms</td><td style="text-align: right">15 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">7 ms</td><td style="text-align: right">170 ms</td><td style="text-align: right">74 kbytes</td></tr>
<tr><td>A recovery transaction of one input</td><td>fingerprint</td><td style="text-align: right">2.53 million</td><td style="text-align: right">37 ms</td><td style="text-align: right">8 ms</td><td style="text-align: right">19 ms</td><td style="text-align: right">17 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">5 ms</td><td style="text-align: right">98 ms</td><td style="text-align: right">67 kbytes</td></tr>
<tr><td>A Bonsai verifier</td><td>none in it</td><td style="text-align: right">16.5 million</td><td style="text-align: right">243 ms</td><td style="text-align: right">54 ms</td><td style="text-align: right">126 ms</td><td style="text-align: right">69 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">72 ms</td><td style="text-align: right">575 ms</td><td style="text-align: right">80 kbytes</td></tr>
<tr><td>A Bonsai verifier with BLAKE3 for BLAKE2s</td><td>none in it</td><td style="text-align: right">14.4 million</td><td style="text-align: right">212 ms</td><td style="text-align: right">47 ms</td><td style="text-align: right">110 ms</td><td style="text-align: right">69 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">63 ms</td><td style="text-align: right">512 ms</td><td style="text-align: right">80 kbytes</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE3</td><td>none in it</td><td style="text-align: right">3.41 million</td><td style="text-align: right">50 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">26 ms</td><td style="text-align: right">17 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">15 ms</td><td style="text-align: right">131 ms</td><td style="text-align: right">67 kbytes</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE2s</td><td>none in it</td><td style="text-align: right">4.83 million</td><td style="text-align: right">71 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">37 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">21 ms</td><td style="text-align: right">191 ms</td><td style="text-align: right">74 kbytes</td></tr>
<tr><td>A leanSPHINCS verifier with SHA-3</td><td>none in it</td><td style="text-align: right">28.2 million</td><td style="text-align: right">416 ms</td><td style="text-align: right">92 ms</td><td style="text-align: right">215 ms</td><td style="text-align: right">138 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">222 ms</td><td style="text-align: right">1094 ms</td><td style="text-align: right">84 kbytes</td></tr>
<tr><td>Zoodles with Merkle paths, by Bonsai</td><td>none in it</td><td style="text-align: right">17.4 million</td><td style="text-align: right">257 ms</td><td style="text-align: right">57 ms</td><td style="text-align: right">133 ms</td><td style="text-align: right">138 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">76 ms</td><td style="text-align: right">672 ms</td><td style="text-align: right">84 kbytes</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE3)</td><td>none in it</td><td style="text-align: right">4.36 million</td><td style="text-align: right">64 ms</td><td style="text-align: right">14 ms</td><td style="text-align: right">33 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">19 ms</td><td style="text-align: right">176 ms</td><td style="text-align: right">74 kbytes</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE2s)</td><td>none in it</td><td style="text-align: right">5.77 million</td><td style="text-align: right">85 ms</td><td style="text-align: right">19 ms</td><td style="text-align: right">44 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">25 ms</td><td style="text-align: right">219 ms</td><td style="text-align: right">74 kbytes</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (SHA-3)</td><td>none in it</td><td style="text-align: right">29.1 million</td><td style="text-align: right">430 ms</td><td style="text-align: right">95 ms</td><td style="text-align: right">222 ms</td><td style="text-align: right">138 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">226 ms</td><td style="text-align: right">1122 ms</td><td style="text-align: right">84 kbytes</td></tr><!--/fig--></tbody>
</table>

The <!--guard:tanuki_route:faa497-->limb route takes <!--fig:tanuki_limbs_bits_x-->1.8<!--/fig-->
times the bits of the fingerprint route for the IronwoodJoinSplit, and every cost but the grinding
follows the bits. So Tanuki's configurations take the fingerprint route.<!--/guard--> In Kishu the
two routes are closer, because Akita's cost follows a digit's size and not only the count.

For <!--guard:tanuki_parts:f6f5e8-->the IronwoodJoinSplit by the fingerprint route the product
trees are the largest part, at <!--fig:tanuki_trees_pct-->42<!--/fig-->%, even at two digits. The
constraints are <!--fig:tanuki_constraints_pct-->6<!--/fig-->%.<!--/guard--> So the estimate is
insensitive to Kishu's sum-check rates and sensitive to Hinoki's opening rates, which are measured.
The two parts whose rates are transplanted to a setting that they were not measured in, the trees
at two digits and the bit sum-check, are <!--fig:tanuki_transplanted_pct-->51<!--/fig-->% of the
time.

That <!--guard:tanuki_against_others:7dd307-->estimate, <!--fig:tanuki_ijs_ms-->217<!--/fig--> ms,
is under half of Hinoki's measured <!--fig:hinoki_prove_s-->0.594<!--/fig--> s for the same
statement, and <!--fig:tanuki_over_kishu_pct-->11<!--/fig-->% above
the <!--fig:tanuki_kishu_ijs_ms-->195<!--/fig--> ms that the model gives one proof by Kishu with no
zero knowledge. For a recovery transaction of one input it
is <!--fig:tanuki_recovery_ms-->98<!--/fig--> ms against
Kishu's <!--fig:tanuki_kishu_recovery_ms-->133<!--/fig--> ms: Kishu's opening has a part that does
not shrink with the circuit, and Tanuki's cost is nearly proportional to the witness, so Tanuki does
relatively better on a smaller circuit.<!--/guard--> Its proof
is <!--fig:tanuki_ijs_kb-->74 kbytes<!--/fig-->, and its assumptions are a hash function's.

## Against Hinoki, part by part

The table sets Tanuki's estimate for the IronwoodJoinSplit against Hinoki's measured proof of it.

<table class="compact">
<thead><tr><th>Part</th><th>Hinoki, measured</th><th>Tanuki, estimated</th><th>Saving</th></tr></thead>
<tbody><!--fig:tanuki_against_hinoki_rows-->
<tr><td>The binary relation: its sum-check, and packing its witness</td><td style="text-align: right">160 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">160 ms</td></tr>
<tr><td>The bit sum-check</td><td style="text-align: right">112 ms</td><td style="text-align: right">20 ms</td><td style="text-align: right">92 ms</td></tr>
<tr><td>The product trees</td><td style="text-align: right">182 ms</td><td style="text-align: right">90 ms</td><td style="text-align: right">92 ms</td></tr>
<tr><td>The products over Pallas, or the constraints</td><td style="text-align: right">32 ms</td><td style="text-align: right">14 ms</td><td style="text-align: right">18 ms</td></tr>
<tr><td>The rest of the opening</td><td style="text-align: right">63 ms</td><td style="text-align: right">47 ms</td><td style="text-align: right">16 ms</td></tr>
<tr><td>The commitment</td><td style="text-align: right">35 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">0 ms</td></tr>
<tr><td>Grinding</td><td style="text-align: right">11 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">0 ms</td></tr>
<tr><td>A proof</td><td style="text-align: right">594 ms</td><td style="text-align: right">217 ms</td><td style="text-align: right">377 ms</td></tr><!--/fig--></tbody>
</table>

The <!--guard:tanuki_against_hinoki:d4533a-->largest saving is that there is no binary relation,
and the next two are the bit sum-check, which runs over a small field, and the product trees,
which have two digits and fewer bits under them. A smaller change, which Hinoki could make as it
is, is to keep the binary relation's bits out of the lift: that would save it
between <!--fig:hinoki_binary_lift_min_ms-->49<!--/fig-->
and <!--fig:hinoki_binary_lift_max_ms-->95<!--/fig--> ms, the less if the bit sum-check and the
rest of the opening follow the padded length, and is under a third of Tanuki's
saving.<!--/guard--> Tanuki does not use that change: its hashes are bits of the one witness and
go through the lift.

## Circuits of hashes alone

The table has the applications that are hashes alone, each from Kishu's count of its digits, which
for a hash are bits. <!--guard:tanuki_hash_apps:9b9c8c-->A Bonsai verifier is estimated
at <!--fig:tanuki_bonsai_ms-->575<!--/fig--> ms and a leanSPHINCS verifier with BLAKE3
at <!--fig:tanuki_leansphincs_blake3_ms-->131<!--/fig--> ms, where Hinoki's estimates
are <!--fig:tanuki_hinoki_bonsai_s-->3.26<!--/fig--> s
and <!--fig:tanuki_hinoki_leansphincs_blake3_s-->0.670<!--/fig--> s: under a quarter in each
case.<!--/guard--> Two things make the difference. Hinoki's [binary
relation](hinoki-measurements.md#what-the-circuits-are-made-of) commits more bits for these hashes
than Kishu's arithmetization does, since an addition is a carry chain over the binary field and one
linear constraint over a prime field. And each of Hinoki's bits pays for the binary sum-check and
for the Pallas side as well. The <!--guard:tanuki_hash_sha3:8f8005-->gap is narrowest for SHA-3,
which is all bit logic and so suits a binary relation best: there Tanuki's estimate is about half of
Hinoki's. For the other hashes of these applications, which are BLAKE3, BLAKE2s, and BLAKE2b, it is
under a third.<!--/guard--> As for Hinoki, a circuit is priced only where its witness pads to a
length within two doublings of the measured circuits', and the longer ones extrapolate the rates.

## Its verifier

Hinoki's verifier was timed by stage for the IronwoodJoinSplit, and
[most of it](hinoki-measurements.md#the-verifiers-stages) is work that Tanuki does not have: the
binary relation and the products over Pallas. What Tanuki keeps is the opening's verification,
which is taken from that measurement with the part that the lift's digits set at two digits of
three: <!--fig:tanuki_verify_opening_ms-->15.5<!--/fig--> ms. To that is added the evaluation of
the constraints at a point, as one pass over Kishu's coefficients for the circuit and a
multiplication for each product term, <!--fig:tanuki_verify_constraints_ms-->11<!--/fig--> ms
for the IronwoodJoinSplit. That is a verifier that evaluates the constraints itself, as Hinoki's
does, with no commitment to them.

So <!--guard:tanuki_verify:b239b2-->the estimate is <!--fig:tanuki_verify_ms-->27<!--/fig--> ms for
the IronwoodJoinSplit, under a third of Hinoki's
measured <!--fig:hinoki_verify_ms-->130<!--/fig--> ms, and the opening is the larger part of
it.<!--/guard--> For a recovery transaction of one input it
is <!--fig:tanuki_verify_recovery_ms-->20<!--/fig--> ms.

With no proof-carrying data the frontier page takes a decider to be [the whole verification of the
one proof](pareto-template.html#no-pcd), so Kishu's then has the same evaluation of its constraints
added to its check of the opening. The model has no such count for BitZ, the 𝔽₂ family, or Akita's
own fields, whose deciders stay the check of an opening and are low by that much.

## What is not priced

- **Zero knowledge**, which neither the currently modelled Hinoki nor this design has.
- **Hashes in a binary relation.** Hinoki's relation over the binary field could carry the hashes
  with its internal bits kept out of the lift. Whether that beats Kishu's way depends on the
  binary sum-check's rate, which is the least settled of Hinoki's.
- **Padding.** As for Hinoki, the measurements do not say whether a cost follows the bits in use
  or the length that they are padded to.
