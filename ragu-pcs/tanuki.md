# Tanuki

Tanuki is a design that has not been built:
[Kishu's arithmetization](kishu-arithmetization.md) over
[Hinoki's commitment and opening](hinoki-arithmetization.md#one-opening). It is priced here from
parts that are measured or counted elsewhere, to see whether it is worth building. Like Hinoki
it is one proof with no accumulation, and it is not zero-knowledge.

## What it is

- **Variables.** A variable is an integer of a declared width, as in the arithmetization that
  Kishu offers the writer of a circuit. Tanuki commits it as its bits, an interval of one committed
  string, as Hinoki's slots are. So no range check is proved, and nothing is split into tribits.
- **Constraints.** Kishu's: of degree two, over the quadratic extension of the 64-bit field. A
  Pallas value enters by limbs or by its residue, which are Kishu's
  [two routes](kishu-circuits.md#pasta-multiplication-by-two-routes) for a multiplication.
- **Hashes.** In the same arithmetization, as bits under constraints of degree two, where Hinoki
  has a relation over the binary field for them.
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
<tr><td>A recovery transaction of one input</td><td>fingerprint</td><td style="text-align: right">2.53 million</td><td style="text-align: right">37 ms</td><td style="text-align: right">8 ms</td><td style="text-align: right">19 ms</td><td style="text-align: right">17 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">5 ms</td><td style="text-align: right">98 ms</td><td style="text-align: right">67 kbytes</td></tr><!--/fig--></tbody>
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

- **Zero knowledge**, which neither Hinoki nor this design has.
- **Other circuits.** Only the IronwoodJoinSplit and a recovery transaction of one input are
  priced.
- **Hashes in a binary relation.** Hinoki's relation over the binary field could carry the hashes
  with its internal bits kept out of the lift. Whether that beats Kishu's way depends on the
  binary sum-check's rate, which is the least settled of Hinoki's.
- **Padding.** As for Hinoki, the measurements do not say whether a cost follows the bits in use
  or the length that they are padded to.
