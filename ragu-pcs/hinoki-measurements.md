# Hinoki's Measurements and Estimates

Hinoki is measured on one circuit, the IronwoodJoinSplit, and a replay of its archived benchmark
gives two more. This page has those measurements, what each stage of a proof follows, and how the
model estimates a circuit that the prototype does not build.
[Hinoki's Arithmetization](hinoki-arithmetization.md) describes the relation that is proved, and the
[frontier page](pareto-template.html#hinoki) says which configurations it plots.
[Regenerating the Study's Numbers](../book/src/proof-systems/regenerating.md) has the recipe for
every figure here.

## The measured circuit

Hinoki's circuit for the IronwoodJoinSplit
([zcash/orchard#605](https://github.com/zcash/orchard/pull/605), at
revision <!--fig:hinoki_orchard_rev-->05a7fc3<!--/fig-->) has one signed net value, as the statement
has, and its anchor is public in two limbs. Its tree is BLAKE3,
of <!--fig:hinoki_tree_levels-->32<!--/fig--> levels where the statement's
has <!--fig:recovery_tree_height-->27<!--/fig-->, and its BLAKE2b computations are checked in the
binary field. The compiled relation is <!--fig:hinoki_equations-->40,719<!--/fig--> equations
with <!--fig:hinoki_products-->72,691<!--/fig--> products,
on <!--fig:hinoki_witness_bits_m-->8.23 million<!--/fig--> witness bits, of
which <!--fig:hinoki_binary_bits_m-->2.20 million<!--/fig--> are the hashes'. The opening is at
rates <!--fig:hinoki_rate_first-->1/32<!--/fig--> and <!--fig:hinoki_rate_second-->1/256<!--/fig-->,
with <!--fig:hinoki_queries_first-->47<!--/fig--> and <!--fig:hinoki_queries_second-->30<!--/fig-->
queries and <!--fig:hinoki_query_grinding_bits-->16<!--/fig--> bits of grinding on them, for a
target of 128 bits at the Johnson bound, which is the [hash-based
soundness](pareto-template.html#hash-based-soundness) level that it is shown at. The backend's own
documentation says that it still needs a soundness analysis, and the frontier ranks it with the
configurations derived from BEEP.

Its figures are measured, on one thread of an Apple M4 Max, by the revision's own benchmark. A proof
takes <!--fig:hinoki_prove_s-->0.594<!--/fig--> s, the median of ten that agree to
within <!--fig:hinoki_prove_spread_pct-->2.8<!--/fig-->%,
and <!--fig:hinoki_prove_asm_s-->0.546<!--/fig--> s with the Pallas field's arithmetic in assembly.
The proof is <!--fig:hinoki_proof_kb-->75 kbytes<!--/fig-->, its verifier
takes <!--fig:hinoki_verify_ms-->130<!--/fig--> ms. The process's peak memory
is <!--fig:hinoki_peak_mb-->1,776<!--/fig--> Mbytes. That peak is reached while the key is prepared,
a step that includes a mock prover's check of the circuit, and the proofs that follow do not exceed
it. So the prover's own peak is at most this figure, and is not measured separately. Synthesis of
the circuit's advice, <!--fig:hinoki_synthesis_ms-->47.3<!--/fig--> ms, is not in the prover's time;
the benchmark is patched to time the two apart. <!--guard:hinoki_against_prototypes:4d500c-->That is
under a hundredth of the [PLONK with FRI prototype](pareto-template.html#plonk-fri)'s time, for a
proof under a third of the size.<!--/guard--> The two circuits are not the same: this one hashes its
tree and its BLAKE2b in the binary field, where the other's tree is Poseidon.

Ten traced proofs give the stages' shares, by their medians. <!--guard:hinoki_stages:18d057-->The
largest is the product trees of the opening, by which BitZ lifts a claim over Pallas into the binary
field, at <!--fig:hinoki_product_trees_pct-->30<!--/fig-->%. The commitment
is <!--fig:hinoki_commitment_pct-->6<!--/fig-->%.<!--/guard--> The two sum-checks over Pallas
are <!--fig:hinoki_sumchecks_pct-->23<!--/fig-->% and the hashes' sum-check over the binary
field <!--fig:hinoki_binary_pct-->21<!--/fig-->%. So the code's rate, which sets the commitment's
cost, matters little to the prover, and a low rate buys a small proof cheaply.

## The verifier's stages

The verifier was timed inside its own stages, for the same circuit: the medians of ten verifications
on one thread. <!--guard:hinoki_verify_stages:a58f84-->The stages sum
to <!--fig:hinoki_verify_stages_ms-->129<!--/fig--> ms, which is the benchmark's own figure. The
binary relation is <!--fig:hinoki_verify_binary_ms-->74.9<!--/fig--> ms of
that, <!--fig:hinoki_verify_binary_pct-->58<!--/fig-->%,
or <!--fig:hinoki_verify_binary_gate_ns-->34<!--/fig--> ns for each of its gates: the verifier
projects every gate's forms onto the witness. The opening's verification
is <!--fig:hinoki_verify_opening_ms-->21.6<!--/fig--> ms and the bit sum-check's replay, with the
evaluation of the batched weights at its point, <!--fig:hinoki_verify_bits_ms-->17.6<!--/fig--> ms;
those two follow the witness's layout and neither the products nor the gates.<!--/guard--> The
batching of the equations and the projection of the products' forms
are <!--fig:hinoki_verify_products_ms-->15.3<!--/fig--> ms, and the sum-checks' own replay is next
to nothing.

## What the circuits are made of

The prototype's compiler can be made to record what each gate and lookup row adds to the relation,
and those counts summed by the Halo 2 region that holds the gate. That was done for two circuits
that the prototype builds: the measured IronwoodJoinSplit, and Orchard's Action circuit (a separate
circuit, not part of the IronwoodJoinSplit). <!--guard:hinoki_census:41bef3-->The regions' sums are
the compiled relation's totals exactly.

Of the IronwoodJoinSplit's <!--fig:hinoki_census_bits_m-->6.03 million<!--/fig--> witness bits
outside the binary relation, <!--fig:hinoki_census_additions_bits_pct-->80<!--/fig-->% are in
its <!--fig:hinoki_census_additions-->2,565<!--/fig--> complete point additions,
with <!--fig:hinoki_census_additions_products_pct-->71<!--/fig-->% of its products:
about <!--fig:hinoki_census_addition_bits-->1,881<!--/fig--> bits
and <!--fig:hinoki_census_addition_products-->20<!--/fig--> products an addition. The prototype
builds this circuit with a chip of its own that adds by complete additions throughout: in
its <!--fig:hinoki_census_windows-->576<!--/fig--> fixed-base windows, which are of four bits, in
its two variable-base multiplications, and in Sinsemilla. The IronwoodJoinSplit's statement [allows
cheaper additions](statement-ironwood-joinsplit.md#elliptic-curve-operations): incomplete ones
inside a scalar multiplication, and in Sinsemilla ones that exclude the exceptional cases. The model
prices the other families' circuits with those, so the measured circuit is larger than it need be.

The Action circuit is built from Orchard's gadgets, whose additions are incomplete inside the scalar
multiplications. The IronwoodJoinSplit could be built from the same gadgets, and the
[estimates](#estimating-another-circuit) price it so. In the Action circuit a variable-base
multiplication is <!--fig:hinoki_census_variable_bits-->320,459<!--/fig--> bits
and <!--fig:hinoki_census_variable_products-->2,937<!--/fig--> products, and a full-width fixed-base
one about <!--fig:hinoki_census_fixed_bits-->109,200<!--/fig--> bits
and <!--fig:hinoki_census_fixed_products-->1,120<!--/fig--> products.<!--/guard-->

The <!--guard:hinoki_binary_census:0c78e5-->binary relation is the two
inputs' paths, <!--fig:hinoki_binary_path_bits-->605,648<!--/fig--> bits each for the leaf and 32
levels of BLAKE3, about <!--fig:hinoki_binary_blake3_bits-->18,400<!--/fig--> a compression, and
the <!--fig:hinoki_binary_blake2b_compressions-->16<!--/fig--> BLAKE2b compressions of the keys,
inputs, and outputs, about <!--fig:hinoki_binary_blake2b_bits-->61,800<!--/fig--> bits
each.<!--/guard-->

## Rates

The stages give rates for another circuit. <!--guard:hinoki_rates_hold:c46fb1-->A proof costs
about <!--fig:hinoki_rate_bit_ns-->44<!--/fig--> ns for each witness bit, in the bit sum-check and
in the opening's product trees, folds, and BEEP; <!--fig:hinoki_rate_product_us-->0.44<!--/fig--> μs
for each product over Pallas; <!--fig:hinoki_rate_binary_gate_ns-->59<!--/fig--> ns for each gate of
the binary relation, and <!--fig:hinoki_rate_binary_bit_ns-->16<!--/fig--> ns for each of its bits
in packing the witness; <!--fig:hinoki_rate_codeword_ns-->0.13<!--/fig--> ns for each bit of the
codeword, in the commitment; and <!--fig:hinoki_rate_profile_ms-->11<!--/fig--> ms of grinding at
this profile. These are the measured IronwoodJoinSplit's rates alone. To check that they are rates,
the prototype's archived benchmark was replayed at an earlier revision
(orchard <!--fig:hinoki_replay_orchard_rev-->5050d27<!--/fig-->,
halo2 <!--fig:hinoki_replay_halo2_rev-->a88d251<!--/fig-->): its Action circuit, which
has <!--fig:hinoki_replay_action_bits_m-->4.16 million<!--/fig--> witness
bits, <!--fig:hinoki_replay_action_products-->44,613<!--/fig--> products, and no binary relation,
and an earlier recovery circuit, each at first rates of 1/16, 1/32, and 1/64. Estimated from the
rates, each of those <!--fig:hinoki_sweep_checked-->6<!--/fig--> proofs takes less time than was
measured, by between <!--fig:hinoki_sweep_off_pct_min-->2.2<!--/fig-->%
and <!--fig:hinoki_sweep_off_pct_max-->4.6<!--/fig-->%.<!--/guard-->

## The opening's profile

The replay also shows what each stage follows. <!--guard:hinoki_profile_sweep:844c3d-->The
commitment is proportional to the codeword: <!--fig:hinoki_commit_ns_min-->0.12<!--/fig-->
to <!--fig:hinoki_commit_ns_max-->0.14<!--/fig--> ns for each of its bits, over codewords
of <!--fig:hinoki_codeword_log_min-->$2^{26}$<!--/fig-->
to <!--fig:hinoki_codeword_log_max-->$2^{29}$<!--/fig--> bits. BEEP's own work follows the witness
and not the codeword: <!--fig:hinoki_beep_work_ns_min-->2.4<!--/fig-->
to <!--fig:hinoki_beep_work_ns_max-->2.8<!--/fig--> ns a witness bit at every rate. The rest of BEEP
is grinding, which grows as the rate falls: on the Action circuit
from <!--fig:hinoki_grinding_high_rate_ms-->9.1<!--/fig--> ms at a first rate
of <!--fig:hinoki_grinding_high_rate-->1/16<!--/fig-->
to <!--fig:hinoki_grinding_low_rate_ms-->28<!--/fig--> ms
at <!--fig:hinoki_grinding_low_rate-->1/128<!--/fig-->. The grinding on the queries is cheap: at a
first rate of 1/32, 16 bits of it
cost <!--fig:hinoki_query_grinding_ms-->3.0<!--/fig--> ms, <!--fig:hinoki_query_grinding_pct-->1.3<!--/fig-->%
of the Action circuit's proof, and
save <!--fig:hinoki_query_grinding_saved-->4.9 kbytes<!--/fig-->.<!--/guard-->

The <!--guard:hinoki_rate_knee:8f80d4-->first rate trades the proof's size against the commitment's
time. For the earlier recovery circuit a traced proof
takes <!--fig:hinoki_recovery_r4_ms-->554<!--/fig--> ms
for <!--fig:hinoki_recovery_r4_kb-->79.7<!--/fig--> kbytes at
1/16, <!--fig:hinoki_recovery_r5_ms-->574<!--/fig--> ms
for <!--fig:hinoki_recovery_r5_kb-->75.7<!--/fig--> kbytes at 1/32,
and <!--fig:hinoki_recovery_r6_ms-->619<!--/fig--> ms
for <!--fig:hinoki_recovery_r6_kb-->72.5<!--/fig--> kbytes at 1/64. The product of the two is least
at 1/32, the prototype's choice.<!--/guard--> <!--guard:hinoki_size_by_length:4adbba-->A proof grows
with the witness's length. At one profile the earlier recovery circuit's proof, whose witness is
padded to twice the Action circuit's, has <!--fig:hinoki_doubling_bytes_min-->6,600<!--/fig-->
to <!--fig:hinoki_doubling_bytes_max-->7,100<!--/fig--> bytes more of opening and arithmetic
reduction at each of the three rates. Its sum-check messages are fewer bytes, since its products
have a lower degree.<!--/guard-->

### The shape of the grid of bits

The shape of the grid of bits is a parameter of the profile too. The witness is laid out in rows and
columns, and the opening treats the two directions differently. Down a column it proves: a product
tree shows that an integer, sent in the proof, is the sum of the rows' weights over the column's set
bits. Across the columns the verifier combines those integers itself. So a column costs bytes of
proof, <!--fig:hinoki_shape_fold_bytes-->16<!--/fig--> for each integer, and a row costs work in the
trees. Hinoki builds a tree for each of <!--fig:hinoki_shape_digits-->3<!--/fig--> digits of a row's
weight over Pallas. A digit has 86 bits, so that its sum over a column stays below the order of the
128-bit field's multiplicative group. The BitZ proof of concept, which is the paper's own
implementation and what the model's BitZ rests on, opens at a random prime
of <!--fig:bitz_shape_prime_bits-->113<!--/fig--> bits instead and has one tree a column.

For <!--guard:hinoki_shape_gap:06d09a--><!--fig:hinoki_shape_bits-->$2^{23}$<!--/fig--> bits on one
thread the proof of concept's trees take <!--fig:bitz_shape_wide_ms-->20.7<!--/fig--> ms in its own
shape of <!--fig:hinoki_shape_wide_rows-->$2^{13}$<!--/fig--> rows, and the earlier recovery
circuit's take <!--fig:hinoki_shape_trees_ms-->189<!--/fig--> ms in Hinoki's shape
of <!--fig:hinoki_shape_own_rows-->$2^{17}$<!--/fig-->
rows: <!--fig:hinoki_shape_over_bitz_x-->9.1<!--/fig--> times.<!--/guard--> The digits account for
three of that, and the shape for the
rest. <!--guard:bitz_shape_tall:0af160-->In <!--fig:hinoki_shape_own_rows-->$2^{17}$<!--/fig--> rows
the proof of concept's trees
take <!--fig:bitz_shape_own_ms-->86.7<!--/fig--> ms, <!--fig:bitz_shape_tall_x-->4.2<!--/fig-->
times what they take in its own shape, and more than
the <!--fig:hinoki_shape_digit_ms-->63<!--/fig--> ms of one of Hinoki's
digits.<!--/guard--> <!--guard:hinoki_shape_flat:336e17-->Hinoki's trees take the same time in any
shape of up to <!--fig:hinoki_shape_flat_rows-->$2^{15}$<!--/fig-->
rows, <!--fig:hinoki_shape_digit_wide_ms-->55<!--/fig--> ms a digit
at <!--fig:hinoki_shape_wide_rows-->$2^{13}$<!--/fig-->, and longer in each taller one.<!--/guard-->
So neither is slow: the proof of concept is built for a wide grid, where Hinoki gains little.

The table gives both of Hinoki's circuits by shape, with the proof of concept's
trees. <!--guard:hinoki_shape_bytes:7ec466-->A proof grows with each halving of the rows, by nearly
the bytes of the further columns'
integers.<!--/guard--> <!--guard:hinoki_shape_knee_recovery:fd87fe-->For the earlier recovery
circuit the product of a proof's time and its size is least
at <!--fig:hinoki_shape_knee_recovery_rows-->$2^{16}$<!--/fig--> rows,
with <!--fig:hinoki_shape_own_rows-->$2^{17}$<!--/fig--> rows close
behind.<!--/guard--> <!--guard:hinoki_shape_plotted:71a7e6-->The IronwoodJoinSplit's proof takes the
same time within <!--fig:hinoki_shape_js_spread_pct-->3.8<!--/fig-->%
from <!--fig:hinoki_shape_js_level_min_rows-->$2^{14}$<!--/fig-->
to <!--fig:hinoki_shape_own_rows-->$2^{17}$<!--/fig--> rows,
and <!--fig:hinoki_shape_js_tall_pct-->13<!--/fig-->% longer
at <!--fig:hinoki_shape_js_tall_rows-->$2^{18}$<!--/fig-->, so its product is least at the
prototype's own shape. Each shape whose product is
within <!--fig:hinoki_shape_threshold_pct-->15<!--/fig-->% of the least is a measured configuration
of the family: the <!--fig:hinoki_shape_plotted-->4<!--/fig--> shapes
from <!--fig:hinoki_shape_plotted_min_rows-->$2^{15}$<!--/fig-->
to <!--fig:hinoki_shape_plotted_max_rows-->$2^{18}$<!--/fig--> rows.<!--/guard--> The estimated
configurations keep the prototype's shape.

<table>
<thead><tr><th rowspan="2">Rows</th><th colspan="2">Earlier recovery circuit</th><th colspan="5">The IronwoodJoinSplit</th><th rowspan="2">Proof of concept's trees</th></tr>
<tr><th>Proof</th><th>Proof size</th><th>Proof</th><th>Verifier</th><th>Proof size</th><th>Time × size</th><th>Plotted</th></tr></thead>
<tbody><!--fig:hinoki_shape_table_rows-->
<tr><td>$2^{13}$</td><td style="text-align: right">536 ms</td><td style="text-align: right">120 kbytes</td><td style="text-align: right"></td><td style="text-align: right"></td><td style="text-align: right"></td><td style="text-align: right"></td><td style="text-align: right"></td><td style="text-align: right">20.7 ms</td></tr>
<tr><td>$2^{14}$</td><td style="text-align: right">538 ms</td><td style="text-align: right">96.1 kbytes</td><td style="text-align: right">578 ms</td><td style="text-align: right">121 ms</td><td style="text-align: right">95.8 kbytes</td><td style="text-align: right">+24%</td><td style="text-align: right">no</td><td style="text-align: right">25.9 ms</td></tr>
<tr><td>$2^{15}$</td><td style="text-align: right">537 ms</td><td style="text-align: right">83.8 kbytes</td><td style="text-align: right">593 ms</td><td style="text-align: right">125 ms</td><td style="text-align: right">84.3 kbytes</td><td style="text-align: right">+12%</td><td style="text-align: right">yes</td><td style="text-align: right">36.8 ms</td></tr>
<tr><td>$2^{16}$</td><td style="text-align: right">545 ms</td><td style="text-align: right">78.1 kbytes</td><td style="text-align: right">600 ms</td><td style="text-align: right">126 ms</td><td style="text-align: right">78.2 kbytes</td><td style="text-align: right">+5.4%</td><td style="text-align: right">yes</td><td style="text-align: right">50.8 ms</td></tr>
<tr><td>$2^{17}$</td><td style="text-align: right">574 ms</td><td style="text-align: right">75.7 kbytes</td><td style="text-align: right">595 ms</td><td style="text-align: right">130 ms</td><td style="text-align: right">74.8 kbytes</td><td style="text-align: right">least</td><td style="text-align: right">yes</td><td style="text-align: right">86.7 ms</td></tr>
<tr><td>$2^{18}$</td><td style="text-align: right">611 ms</td><td style="text-align: right">73.9 kbytes</td><td style="text-align: right">672 ms</td><td style="text-align: right">148 ms</td><td style="text-align: right">74.4 kbytes</td><td style="text-align: right">+12%</td><td style="text-align: right">yes</td><td style="text-align: right">175 ms</td></tr><!--/fig--></tbody>
</table>

## Estimating another circuit

A <!--guard:hinoki_inventory:4fbd29-->circuit that the prototype does not build is priced by its
inventory of gadgets, each at what the census shows it to compile to. The model's inventory of the
IronwoodJoinSplit agrees with the census of the prototype's circuit in every kind of gadget: its
fixed-base and variable-base multiplications, its Sinsemilla chunks, its Poseidon permutations, its
BLAKE2b compressions, and its paths. The gadgets account
for <!--fig:hinoki_inventory_bits_pct-->96<!--/fig-->% of its witness bits outside the binary
relation and <!--fig:hinoki_inventory_products_pct-->97<!--/fig-->% of its products.<!--/guard-->
The rest, range checks and reductions and the like, is taken
as <!--fig:hinoki_rest_bits-->60,000<!--/fig--> bits
and <!--fig:hinoki_rest_products-->510<!--/fig--> products for each note that a circuit handles. Two
designs are priced: a circuit as the prototype builds it, with complete additions throughout; and
one with the Orchard circuit's scalar multiplications, as the Action circuit compiles them, and
Orchard's Sinsemilla with the checks that exclude exceptional cases, whose cost is an estimate. The
estimated configurations are plotted where zero knowledge is not required, against the transaction's
time and the verifier's alone. Their figures are estimated, the last level of [how well a
configuration's figures are founded](pareto-template.html#requirements), so they remove no other
configuration from a frontier.

<table>
<thead><tr><th>Circuit</th><th>Design</th><th>Witness bits</th><th>Products</th><th>Proof</th><th>Proof size</th><th>Verifier</th></tr></thead>
<tbody><!--fig:hinoki_estimate_rows-->
<tr><td>The IronwoodJoinSplit</td><td>as built, measured</td><td style="text-align: right">8.23 million</td><td style="text-align: right">72,691</td><td style="text-align: right">0.594 s</td><td style="text-align: right">75 kbytes</td><td style="text-align: right">130 ms</td></tr>
<tr><td>The IronwoodJoinSplit</td><td>Orchard's gadgets</td><td style="text-align: right">5.26 million</td><td style="text-align: right">26,400</td><td style="text-align: right">0.445 s</td><td style="text-align: right">75 kbytes</td><td style="text-align: right">120 ms</td></tr>
<tr><td>A recovery transaction of one input</td><td>as built</td><td style="text-align: right">3.66 million</td><td style="text-align: right">33,800</td><td style="text-align: right">0.272 s</td><td style="text-align: right">68 kbytes</td><td style="text-align: right">70 ms</td></tr>
<tr><td>A recovery transaction of one input</td><td>Orchard's gadgets</td><td style="text-align: right">2.33 million</td><td style="text-align: right">12,400</td><td style="text-align: right">0.205 s</td><td style="text-align: right">68 kbytes</td><td style="text-align: right">66 ms</td></tr>
<tr><td>A Bonsai verifier</td><td>hashes alone</td><td style="text-align: right">26.8 million</td><td style="text-align: right">0</td><td style="text-align: right">3.26 s</td><td style="text-align: right">88 kbytes</td><td style="text-align: right">1005 ms</td></tr>
<tr><td>A Bonsai verifier with BLAKE3 for BLAKE2s</td><td>hashes alone</td><td style="text-align: right">23.4 million</td><td style="text-align: right">0</td><td style="text-align: right">2.86 s</td><td style="text-align: right">88 kbytes</td><td style="text-align: right">888 ms</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE3</td><td>hashes alone</td><td style="text-align: right">5.38 million</td><td style="text-align: right">0</td><td style="text-align: right">0.670 s</td><td style="text-align: right">75 kbytes</td><td style="text-align: right">222 ms</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE2s</td><td>hashes alone</td><td style="text-align: right">7.68 million</td><td style="text-align: right">0</td><td style="text-align: right">0.937 s</td><td style="text-align: right">75 kbytes</td><td style="text-align: right">301 ms</td></tr>
<tr><td>A leanSPHINCS verifier with SHA-3</td><td>hashes alone</td><td style="text-align: right">17.4 million</td><td style="text-align: right">0</td><td style="text-align: right">2.17 s</td><td style="text-align: right">88 kbytes</td><td style="text-align: right">686 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by preimage</td><td>hashes alone</td><td style="text-align: right">1.46 million</td><td style="text-align: right">0</td><td style="text-align: right">0.190 s</td><td style="text-align: right">61 kbytes</td><td style="text-align: right">76 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by Bonsai</td><td>hashes alone</td><td style="text-align: right">28.3 million</td><td style="text-align: right">0</td><td style="text-align: right">3.43 s</td><td style="text-align: right">88 kbytes</td><td style="text-align: right">1056 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE3)</td><td>hashes alone</td><td style="text-align: right">6.88 million</td><td style="text-align: right">0</td><td style="text-align: right">0.844 s</td><td style="text-align: right">75 kbytes</td><td style="text-align: right">273 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE2s)</td><td>hashes alone</td><td style="text-align: right">9.18 million</td><td style="text-align: right">0</td><td style="text-align: right">1.15 s</td><td style="text-align: right">82 kbytes</td><td style="text-align: right">369 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (SHA-3)</td><td>hashes alone</td><td style="text-align: right">18.9 million</td><td style="text-align: right">0</td><td style="text-align: right">2.35 s</td><td style="text-align: right">88 kbytes</td><td style="text-align: right">737 ms</td></tr><!--/fig--></tbody>
</table>

The same estimates by what each part of the time follows: the witness's bits, in
the bit sum-check over Pallas and the opening; the products over Pallas; the binary relation's
gates, in its sum-check; its bits, in packing the witness; the codeword, in the commitment; and the
profile's grinding.

<table class="compact">
<thead><tr><th>Circuit</th><th>Design</th><th>Witness bits</th><th>Products</th><th>Binary sum-check</th><th>Packing</th><th>Commit-<br>ment</th><th>Grinding</th><th>Proof</th></tr></thead>
<tbody><!--fig:hinoki_parts_rows-->
<tr><td>The IronwoodJoinSplit</td><td>as built, measured</td><td style="text-align: right">357 ms</td><td style="text-align: right">32 ms</td><td style="text-align: right">126 ms</td><td style="text-align: right">34 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">594 ms</td></tr>
<tr><td>The IronwoodJoinSplit</td><td>Orchard's gadgets</td><td style="text-align: right">228 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">126 ms</td><td style="text-align: right">34 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">445 ms</td></tr>
<tr><td>A recovery transaction of one input</td><td>as built</td><td style="text-align: right">159 ms</td><td style="text-align: right">15 ms</td><td style="text-align: right">55 ms</td><td style="text-align: right">15 ms</td><td style="text-align: right">17 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">272 ms</td></tr>
<tr><td>A recovery transaction of one input</td><td>Orchard's gadgets</td><td style="text-align: right">101 ms</td><td style="text-align: right">5 ms</td><td style="text-align: right">55 ms</td><td style="text-align: right">15 ms</td><td style="text-align: right">17 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">205 ms</td></tr>
<tr><td>A Bonsai verifier</td><td>hashes alone</td><td style="text-align: right">1,162 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">1,535 ms</td><td style="text-align: right">413 ms</td><td style="text-align: right">138 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">3,259 ms</td></tr>
<tr><td>A Bonsai verifier with BLAKE3 for BLAKE2s</td><td>hashes alone</td><td style="text-align: right">1,013 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">1,339 ms</td><td style="text-align: right">361 ms</td><td style="text-align: right">138 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">2,862 ms</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE3</td><td>hashes alone</td><td style="text-align: right">233 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">308 ms</td><td style="text-align: right">83 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">670 ms</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE2s</td><td>hashes alone</td><td style="text-align: right">333 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">440 ms</td><td style="text-align: right">119 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">937 ms</td></tr>
<tr><td>A leanSPHINCS verifier with SHA-3</td><td>hashes alone</td><td style="text-align: right">756 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">998 ms</td><td style="text-align: right">269 ms</td><td style="text-align: right">138 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">2,172 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by preimage</td><td>hashes alone</td><td style="text-align: right">63 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">84 ms</td><td style="text-align: right">23 ms</td><td style="text-align: right">9 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">190 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by Bonsai</td><td>hashes alone</td><td style="text-align: right">1,227 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">1,621 ms</td><td style="text-align: right">437 ms</td><td style="text-align: right">138 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">3,433 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE3)</td><td>hashes alone</td><td style="text-align: right">298 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">394 ms</td><td style="text-align: right">106 ms</td><td style="text-align: right">35 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">844 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE2s)</td><td>hashes alone</td><td style="text-align: right">398 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">526 ms</td><td style="text-align: right">142 ms</td><td style="text-align: right">69 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">1,146 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (SHA-3)</td><td>hashes alone</td><td style="text-align: right">821 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">1,084 ms</td><td style="text-align: right">292 ms</td><td style="text-align: right">138 ms</td><td style="text-align: right">11 ms</td><td style="text-align: right">2,346 ms</td></tr><!--/fig--></tbody>
</table>

The <!--guard:hinoki_hash_rows_pallas_side:d72e07-->first column is charged on every bit of the
witness, those of the binary relation among them, because the prototype carries all of them through
the Pallas side of the proof. For a circuit of hashes alone that is
about <!--fig:hinoki_hash_bits_share_pct-->35<!--/fig-->% of the time, spent on bits that take part
in no Pallas arithmetic, and the binary sum-check is the largest part.<!--/guard--> So those rows
price the prototype as it is. A system for circuits with no Pallas arithmetic would not need the
first column's work, and the prototype is not such a system: it is a prover for circuits that are
mostly Pallas arithmetic with some hashing.

With <!--guard:hinoki_estimates:e060da-->the Orchard circuit's gadgets the IronwoodJoinSplit's
estimated proof takes <!--fig:hinoki_orchard_joinsplit_less_pct-->25<!--/fig-->% less time than the
measured one.<!--/guard-->

The <!--guard:hinoki_verify_rule:691e50-->verifier's time does not move with the opening's rates,
arity, or grinding: it is <!--fig:hinoki_verify_action_ms-->35<!--/fig--> ms for the Action circuit
and <!--fig:hinoki_verify_recovery_ms-->110<!--/fig--> ms for the earlier recovery circuit at every
such profile of the replay. For another circuit it is taken from [the measured circuit's
stages](#the-verifiers-stages): the opening's verification as it is, since the grid's rows set it;
the bit sum-check's replay by the padded
witness; <!--fig:hinoki_verify_product_us-->0.21<!--/fig--> μs for each product;
and <!--fig:hinoki_verify_gate_ns-->34<!--/fig--> ns for each gate of the binary relation. That
gives the Action circuit's verifier <!--fig:hinoki_verify_action_off_pct-->13<!--/fig-->% high and
the earlier recovery circuit's <!--fig:hinoki_verify_recovery_off_pct-->7<!--/fig-->% high; both are
at an earlier revision.<!--/guard-->

An estimated proof's size
is the measured one's, with the measured growth for each doubling of the padded witness. A circuit
of hashes alone, such as a signature's verifier, is priced by the AND gates of its Boolean circuit,
which the model counts for every hash: the prototype's binary relation
takes <!--fig:hinoki_and_bits_blake3-->1.76<!--/fig--> bits for each AND gate of BLAKE3
and <!--fig:hinoki_and_bits_blake2b-->1.70<!--/fig--> for each of BLAKE2b, and their mean is taken
for any hash. Such a circuit is priced where its witness pads
to <!--fig:hinoki_priced_log_min-->$2^{21}$<!--/fig-->
to <!--fig:hinoki_priced_log_max-->$2^{25}$<!--/fig--> bits. The measured lengths are $2^{22}$ and
$2^{23}$, so a longer one extrapolates the rates, by up to two doublings,
and <!--fig:hinoki_hash_apps_unpriced-->7<!--/fig--> of the page's applications of that kind lie
outside the range and have no estimate.

### Limitations

An estimate by these rates has limitations, which the replay does not remove:

- The binary relation's rate is the least sure. The earlier recovery circuit's binary sum-check
  takes <!--fig:hinoki_replay_binary_gate_ns-->49<!--/fig--> ns a gate, and the rates overestimate
  it by <!--fig:hinoki_replay_binary_over_pct-->21<!--/fig-->%. Each revision has one circuit with a
  binary relation, so a rate that differs between the revisions cannot be told from a relation that
  changed between them.
- The grinding is taken as the measured profile's. It is a random search, so its time varies from
  proof to proof, and it is longer at a lower rate: the rates give the Action circuit's proof at a
  first rate of 1/128 <!--fig:hinoki_sweep_low_rate_off_pct-->7.6<!--/fig-->% low.
- All three circuits fill <!--fig:hinoki_fill_pct_min-->93<!--/fig-->%
  to <!--fig:hinoki_fill_pct_max-->99<!--/fig-->% of the power of two that their witness is padded
  to. So the measurements do not say whether a cost follows the bits in use or the padded length,
  and a circuit just over a power of two may cost up to twice its estimate.
- The rates are of traced proofs, which take <!--fig:hinoki_trace_overhead_pct-->1.3<!--/fig-->%
  longer than untraced ones. They are for one thread, leave out synthesis, and say nothing of memory
  or of a proof with zero knowledge, which Hinoki does not have. Runs in different sessions have
  differed by up to 4% in every stage.
- A circuit's counts come from the prototype's compiler. Counts taken from this study's own
  accounting of bits and multiplications would be a further approximation.
