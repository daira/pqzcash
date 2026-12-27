# Hinoki's Measurements and Estimates

Hinoki is measured on one circuit, the IronwoodJoinSplit, at seven profiles of its opening. This
page has those measurements, what each stage of a proof follows, and how the model estimates a
circuit that the prototype does not build. Its last section has the checks of that method, which
were made at earlier revisions of the prototype.
[Hinoki's Arithmetization](hinoki-arithmetization.md) describes the relation that is proved, and the
[frontier page](pareto-template.html#hinoki) says which configurations it plots.
[Regenerating the Study's Numbers](../book/src/proof-systems/regenerating.md) has the recipe for
every figure here.

The prototype changes every few hours. The section on [the hybrid prover](#the-hybrid-prover) is
of its own, later revision. Every other figure on this page but the last section's is of one
revision: [zcash/orchard#605](https://github.com/zcash/orchard/pull/605)
at <!--fig:hinoki_orchard_rev-->c454be8<!--/fig-->, which pins
[zcash/halo2#1021](https://github.com/zcash/halo2/pull/1021)
at <!--fig:hinoki_halo2_rev-->65459b3<!--/fig-->.

## The measured circuit

Hinoki's circuit for the IronwoodJoinSplit has one signed net value, as the statement has, and its
anchor is public in two limbs. Its tree is BLAKE3, of <!--fig:hinoki_tree_levels-->32<!--/fig-->
levels where the statement's has <!--fig:recovery_tree_height-->27<!--/fig-->, and its BLAKE2b
computations are checked in the binary field. The compiled relation
is <!--fig:hinoki_equations-->18,836<!--/fig--> equations
with <!--fig:hinoki_products-->33,668<!--/fig--> products,
on <!--fig:hinoki_witness_bits_m-->3.70 million<!--/fig--> witness bits, of
which <!--fig:hinoki_binary_bits_m-->1.30 million<!--/fig--> are the hashes'. The witness is padded
to <!--fig:hinoki_padded_bits-->$2^{22}$<!--/fig--> bits, in a grid
of <!--fig:hinoki_rows-->$2^{16}$<!--/fig--> rows.

The benchmark's own opening is at rates <!--fig:hinoki_rate_first-->1/64<!--/fig-->
and <!--fig:hinoki_rate_second-->1/256<!--/fig-->,
with <!--fig:hinoki_query_grinding_bits-->18<!--/fig--> bits of grinding on the queries, for a
target of 128 bits at the Johnson bound, which is the [hash-based
soundness](pareto-template.html#hash-based-soundness) level that it is shown at. The backend's own
documentation says that it still needs a soundness analysis, and the frontier ranks it with the
configurations derived from BEEP.

Its figures are measured, on one thread of an Apple M4 Max, by the revision's own benchmark: the
medians of ten proofs after a warm-up. With no masking, a proof
takes <!--fig:hinoki_prove_s-->0.353<!--/fig--> s and
is <!--fig:hinoki_proof_kb-->66 kbytes<!--/fig-->, and its verifier
takes <!--fig:hinoki_verify_ms-->85.3<!--/fig--> ms. The prover allocates at
most <!--fig:hinoki_prove_peak_mb-->128<!--/fig--> Mbytes beyond what is held before a proof starts,
which is <!--fig:hinoki_held_mb-->166<!--/fig--> Mbytes and mostly the key. Synthesis of the
circuit's advice, <!--fig:hinoki_synthesis_ms-->13.7<!--/fig--> ms, is not in the prover's time; the
benchmark is patched to time the two apart, and to count the allocated bytes.

Hinoki implements zero-knowledge masking. <!--guard:hinoki_masking_cost:2a57e3-->With its compact
form at the same profile, a proof
takes <!--fig:hinoki_masked_prove_s-->0.386<!--/fig--> s, which
is <!--fig:hinoki_masking_time_pct-->9.5<!--/fig-->% longer, and
is <!--fig:hinoki_masked_proof_kb-->72 kbytes<!--/fig-->,
about <!--fig:hinoki_masking_bytes-->5,400<!--/fig--> bytes larger. Its verifier
takes <!--fig:hinoki_masked_verify_ms-->91.0<!--/fig--> ms.<!--/guard--> The end-to-end
zero-knowledge analysis remains open.

Ten traced proofs with no masking give the stages' shares, by their
medians. <!--guard:hinoki_stages:0a2c56-->The largest is the product trees of the opening, by which
BitZ lifts a claim over Pallas into the binary field,
at <!--fig:hinoki_product_trees_pct-->26<!--/fig-->%. The commitment
is <!--fig:hinoki_commitment_pct-->9<!--/fig-->%.<!--/guard--> The two sum-checks over Pallas
are <!--fig:hinoki_sumchecks_pct-->21<!--/fig-->%, the hashes' sum-check over the binary
field <!--fig:hinoki_binary_pct-->17<!--/fig-->%, and the packing of the
witness <!--fig:hinoki_witness_stage_pct-->12<!--/fig-->%. A masked proof's stages are not timed
apart: the masked prover interleaves them.

## The opening's profiles

The same circuit was proved at <!--fig:hinoki_profiles-->7<!--/fig--> profiles: with no masking,
with compact masking, and with full masking; at two ladders of rates, each with its own arity for
the later folds; and with the grid in three shapes. The first row of each kind is the profile with
the least product of a proof's time and its size, and the others are set against it.

<table class="compact">
<thead><tr><th>Masking</th><th>Rates</th><th>Later folds</th><th>Grinding</th><th>Rows</th><th>Proof</th><th>Verifier</th><th>Proof size</th><th>Prover's peak</th><th>Time × size</th><th>Plotted</th></tr></thead>
<tbody><!--fig:hinoki_profile_rows-->
<tr><td>none</td><td style="text-align: right">1/64, 1/256</td><td style="text-align: right">by 8</td><td style="text-align: right">18 bits</td><td style="text-align: right">$2^{16}$</td><td style="text-align: right">353 ms</td><td style="text-align: right">85 ms</td><td style="text-align: right">66.3 kbytes</td><td style="text-align: right">128 Mbytes</td><td style="text-align: right">least</td><td style="text-align: right">yes</td></tr>
<tr><td>none</td><td style="text-align: right">1/32, 1/256</td><td style="text-align: right">by 16</td><td style="text-align: right">16 bits</td><td style="text-align: right">$2^{17}$</td><td style="text-align: right">367 ms</td><td style="text-align: right">93 ms</td><td style="text-align: right">68.3 kbytes</td><td style="text-align: right">108 Mbytes</td><td style="text-align: right">+7.2%</td><td style="text-align: right">yes</td></tr>
<tr><td>compact</td><td style="text-align: right">1/64, 1/256</td><td style="text-align: right">by 8</td><td style="text-align: right">18 bits</td><td style="text-align: right">$2^{16}$</td><td style="text-align: right">386 ms</td><td style="text-align: right">91 ms</td><td style="text-align: right">71.7 kbytes</td><td style="text-align: right">70 Mbytes</td><td style="text-align: right">least</td><td style="text-align: right">no</td></tr>
<tr><td>compact</td><td style="text-align: right">1/32, 1/256</td><td style="text-align: right">by 16</td><td style="text-align: right">18 bits</td><td style="text-align: right">$2^{16}$</td><td style="text-align: right">373 ms</td><td style="text-align: right">94 ms</td><td style="text-align: right">75.4 kbytes</td><td style="text-align: right">66 Mbytes</td><td style="text-align: right">+1.6%</td><td style="text-align: right">no</td></tr>
<tr><td>compact</td><td style="text-align: right">1/64, 1/256</td><td style="text-align: right">by 8</td><td style="text-align: right">18 bits</td><td style="text-align: right">$2^{17}$</td><td style="text-align: right">426 ms</td><td style="text-align: right">99 ms</td><td style="text-align: right">70.7 kbytes</td><td style="text-align: right">77 Mbytes</td><td style="text-align: right">+8.9%</td><td style="text-align: right">no</td></tr>
<tr><td>full</td><td style="text-align: right">1/64, 1/256</td><td style="text-align: right">by 8</td><td style="text-align: right">18 bits</td><td style="text-align: right">$2^{16}$</td><td style="text-align: right">454 ms</td><td style="text-align: right">91 ms</td><td style="text-align: right">78.0 kbytes</td><td style="text-align: right">80 Mbytes</td><td style="text-align: right">+28%</td><td style="text-align: right">no</td></tr>
<tr><td>compact</td><td style="text-align: right">1/64, 1/256</td><td style="text-align: right">by 8</td><td style="text-align: right">18 bits</td><td style="text-align: right">$2^{15}$</td><td style="text-align: right">461 ms</td><td style="text-align: right">95 ms</td><td style="text-align: right">90.8 kbytes</td><td style="text-align: right">65 Mbytes</td><td style="text-align: right">+51%</td><td style="text-align: right">no</td></tr><!--/fig--></tbody>
</table>

Each <!--guard:hinoki_profiles_plotted:b1928f-->profile with no masking whose product is
within <!--fig:hinoki_profile_threshold_pct-->15<!--/fig-->% of the least is a measured
configuration of the family, shown where zero knowledge is not required: both of them.<!--/guard-->
The masked configurations are [the hybrid prover's](#the-hybrid-prover), whose product is the least
of any masked profile; no masked profile in this table is within the threshold of
it. <!--guard:hinoki_masking_full:8b0f58-->Full masking is not among them: at the same profile its
proof takes <!--fig:hinoki_masked_full_ms-->454<!--/fig--> ms
for <!--fig:hinoki_masked_full_kb-->78.0<!--/fig--> kbytes, longer and larger than with compact
masking.<!--/guard--> <!--guard:hinoki_masking_peak:928ca4-->The prover's peak is lower in every
masked profile than in either unmasked one.<!--/guard-->

The shape of the grid of bits is a parameter of the profile. The witness is laid out in rows and
columns, and the opening treats the two directions differently. Down a column it proves: a product
tree shows that an integer, sent in the proof, is the sum of the rows' weights over the column's set
bits. Across the columns the verifier combines those integers itself. So a column costs bytes of
proof, <!--fig:hinoki_shape_fold_bytes-->16<!--/fig--> for each integer, and a row costs work in the
trees. Hinoki builds a tree for each of <!--fig:hinoki_shape_digits-->3<!--/fig--> digits of a row's
weight over Pallas. A digit has 86 bits, so that its sum over a column stays below the order of the
128-bit field's multiplicative group. <!--guard:hinoki_profile_rows:943f70-->With compact masking
the product is least at the benchmark's own <!--fig:hinoki_rows-->$2^{16}$<!--/fig-->
rows: <!--fig:hinoki_rows_wide-->$2^{15}$<!--/fig--> rows give a
proof <!--fig:hinoki_rows_wide_bytes_pct-->27<!--/fig-->% larger,
and <!--fig:hinoki_rows_tall-->$2^{17}$<!--/fig--> rows one that
takes <!--fig:hinoki_rows_tall_time_pct-->10<!--/fig-->% longer.<!--/guard-->

### The masking by layer

The backend can mask one layer of a proof at a time, and <!--fig:hinoki_layers-->6<!--/fig--> of
its profiles add the layers in turn. <!--guard:hinoki_layers:a5bb8f-->They were measured at the
benchmark's own rates and rows, in the full form of the masking and not the compact one. Only the
last masks everything, so only it is zero-knowledge.<!--/guard-->

<table>
<thead><tr><th>Masked so far, adding</th><th>Proof</th><th>Added</th><th>Proof size</th><th>Verifier</th><th>Prover's peak</th></tr></thead>
<tbody><!--fig:hinoki_layer_rows-->
<tr><td>none</td><td style="text-align: right">353 ms</td><td style="text-align: right"></td><td style="text-align: right">66.3 kbytes</td><td style="text-align: right">85 ms</td><td style="text-align: right">128 Mbytes</td></tr>
<tr><td>the commitment and BEEP</td><td style="text-align: right">431 ms</td><td style="text-align: right">+78 ms</td><td style="text-align: right">74.7 kbytes</td><td style="text-align: right">84 ms</td><td style="text-align: right">104 Mbytes</td></tr>
<tr><td>the binary relation's opening</td><td style="text-align: right">428 ms</td><td style="text-align: right">-3 ms</td><td style="text-align: right">74.4 kbytes</td><td style="text-align: right">86 ms</td><td style="text-align: right">104 Mbytes</td></tr>
<tr><td>the product trees' GKR, and the binary gates</td><td style="text-align: right">433 ms</td><td style="text-align: right">+5 ms</td><td style="text-align: right">75.0 kbytes</td><td style="text-align: right">87 ms</td><td style="text-align: right">61 Mbytes</td></tr>
<tr><td>the integer folds</td><td style="text-align: right">448 ms</td><td style="text-align: right">+14 ms</td><td style="text-align: right">75.6 kbytes</td><td style="text-align: right">88 ms</td><td style="text-align: right">63 Mbytes</td></tr>
<tr><td>the bit sum-check over Pallas</td><td style="text-align: right">445 ms</td><td style="text-align: right">-3 ms</td><td style="text-align: right">75.3 kbytes</td><td style="text-align: right">89 ms</td><td style="text-align: right">64 Mbytes</td></tr>
<tr><td>the gates and lookups over Pallas</td><td style="text-align: right">454 ms</td><td style="text-align: right">+10 ms</td><td style="text-align: right">78.0 kbytes</td><td style="text-align: right">91 ms</td><td style="text-align: right">80 Mbytes</td></tr><!--/fig--></tbody>
</table>

Full <!--guard:hinoki_layers_opening:f0e526-->masking
adds <!--fig:hinoki_layers_total_ms-->102<!--/fig--> ms to a proof.
Of that, <!--fig:hinoki_layer_opening_ms-->78<!--/fig--> ms,
or <!--fig:hinoki_layer_opening_pct-->77<!--/fig-->%, is the first layer: the commitment, whose
codeword gains pad words and salted leaves, and BEEP, whose grinding more than doubles. The two
layers over Pallas, the bit sum-check and the gates, together
add <!--fig:hinoki_layers_pallas_ms-->6.5<!--/fig--> ms,
or <!--fig:hinoki_layers_pallas_pct-->6<!--/fig-->%.<!--/guard--> A step of a few milliseconds
either way is within the difference between two runs, so the smaller layers' own figures are not
sure. <!--guard:hinoki_layers_compact:b64e45-->The compact form attacks the first layer: it
adds <!--fig:hinoki_compact_added_ms-->34<!--/fig--> ms in all.<!--/guard--> It was measured only
with every layer masked.

## The hybrid prover

At a later revision (orchard <!--fig:hinoki_hybrid_orchard_rev-->b869a8b<!--/fig-->, which pins
halo2 <!--fig:hinoki_hybrid_halo2_rev-->480c663<!--/fig-->) the prototype has a second prover. It
keeps Pallas for the gates and the lookups, runs the bit sum-check over a 64-bit field, and binds
that sum-check's integer sums to the claim over Pallas by fingerprints modulo primes. It is always
masked. The binary relation's witness can have columns of its own, which the arithmetic opening then
leaves out. It is a hybrid of the prover above and [Tanuki](tanuki.md), and the study calls it
Hinoki.

<table>
<thead><tr><th>Prover and profile</th><th>Proof</th><th>Verifier</th><th>Proof size</th><th>Prover's peak</th></tr></thead>
<tbody><!--fig:hinoki_hybrid_rows-->
<tr><td>hybrid, the binary witness in its own columns</td><td style="text-align: right">272 ms</td><td style="text-align: right">70 ms</td><td style="text-align: right">63.0 kbytes</td><td style="text-align: right">61 Mbytes</td></tr>
<tr><td>hybrid, the binary witness in the arithmetic opening</td><td style="text-align: right">306 ms</td><td style="text-align: right">73 ms</td><td style="text-align: right">70.0 kbytes</td><td style="text-align: right">69 Mbytes</td></tr>
<tr><td>the record's prover, compact masking (control)</td><td style="text-align: right">349 ms</td><td style="text-align: right">78 ms</td><td style="text-align: right">71.5 kbytes</td><td style="text-align: right">70 Mbytes</td></tr>
<tr><td>the record's prover, no masking (control)</td><td style="text-align: right">321 ms</td><td style="text-align: right">75 ms</td><td style="text-align: right">66.3 kbytes</td><td style="text-align: right">138 Mbytes</td></tr><!--/fig--></tbody>
</table>

The <!--guard:hinoki_hybrid_controls:1c4e84-->last two rows are the prover of the sections above,
measured again at this revision. It has become faster
too: <!--fig:hinoki_hybrid_control_faster_min_pct-->9<!--/fig-->%
and <!--fig:hinoki_hybrid_control_faster_max_pct-->10<!--/fig-->% under its own table, which is of
its own revision.<!--/guard--> A <!--guard:hinoki_hybrid_faster:4cd72f-->proof by the hybrid
takes <!--fig:hinoki_hybrid_prove_s-->0.272<!--/fig--> s, <!--fig:hinoki_hybrid_less_pct-->30<!--/fig-->%
less than that prover takes with compact masking, and less than it takes with no masking at
all.<!--/guard--> It is <!--fig:hinoki_hybrid_proof_kb-->63 kbytes<!--/fig-->, its verifier
takes <!--fig:hinoki_hybrid_verify_ms-->69.6<!--/fig--> ms, and its prover's peak
is <!--fig:hinoki_hybrid_prove_peak_mb-->61<!--/fig--> Mbytes. <!--guard:hinoki_hybrid_separate:fed616-->Without
the binary witness in its own columns a proof
takes <!--fig:hinoki_hybrid_joined_ms-->306<!--/fig--> ms, so the separate columns
save <!--fig:hinoki_hybrid_separate_ms-->34<!--/fig--> ms.<!--/guard--> <!--guard:hinoki_hybrid_plotted:858cbb-->The
hybrid with its own columns is a masked configuration of the family, shown where zero knowledge is
required. With the binary witness joined it is not.<!--/guard-->

By its traced proofs the commitment is <!--fig:hinoki_hybrid_commit_ms-->41.6<!--/fig--> ms, the
reductions over Pallas <!--fig:hinoki_hybrid_pallas_ms-->19.8<!--/fig--> ms, the bit
sum-check <!--fig:hinoki_hybrid_bits_ms-->29.6<!--/fig--> ms, and the
opening <!--fig:hinoki_hybrid_opening_ms-->152<!--/fig--> ms. Of the opening the product trees
are <!--fig:hinoki_hybrid_trees_ms-->47.5<!--/fig--> ms,
BEEP <!--fig:hinoki_hybrid_beep_ms-->40.3<!--/fig--> ms, and the
fingerprints <!--fig:hinoki_hybrid_fingerprints_ms-->2.1<!--/fig--> ms.
The <!--guard:hinoki_hybrid_binary:fb3a32-->largest part of the opening is the binary relation's
claim, the masked sum-check of the hashes, at <!--fig:hinoki_hybrid_binary_ms-->48.9<!--/fig--> ms,
which is <!--fig:hinoki_hybrid_binary_pct-->18<!--/fig-->% of the proof.<!--/guard--> The ring
switch is <!--fig:hinoki_hybrid_ring_switch_ms-->12.0<!--/fig--> ms.

### Other rates of the first code

The hybrid's two profiles and the earlier prover with no masking were also measured at four rates of
the first code, from <!--fig:hinoki_rates_first-->1/16<!--/fig-->
to <!--fig:hinoki_rates_last-->1/128<!--/fig-->, with the rest of the profile as the benchmark's
own. The prototype's policy takes no rate of the first code outside that range.

<table class="compact">
<thead><tr><th>Prover</th><th>First rate</th><th>Proof</th><th>Verifier</th><th>Proof size</th><th>Commitment</th><th>Grinding</th></tr></thead>
<tbody><!--fig:hinoki_rates_rows-->
<tr><td>hybrid, the binary witness in its own columns</td><td style="text-align: right">1/16</td><td style="text-align: right">242 ms</td><td style="text-align: right">70 ms</td><td style="text-align: right">71.6 kbytes</td><td style="text-align: right">13 ms</td><td style="text-align: right">15 ms</td></tr>
<tr><td>hybrid, the binary witness in its own columns</td><td style="text-align: right">1/32</td><td style="text-align: right">252 ms</td><td style="text-align: right">70 ms</td><td style="text-align: right">67.5 kbytes</td><td style="text-align: right">23 ms</td><td style="text-align: right">18 ms</td></tr>
<tr><td>hybrid, the binary witness in its own columns</td><td style="text-align: right">1/64</td><td style="text-align: right">272 ms</td><td style="text-align: right">70 ms</td><td style="text-align: right">63.0 kbytes</td><td style="text-align: right">42 ms</td><td style="text-align: right">22 ms</td></tr>
<tr><td>hybrid, the binary witness in its own columns</td><td style="text-align: right">1/128</td><td style="text-align: right">327 ms</td><td style="text-align: right">70 ms</td><td style="text-align: right">62.4 kbytes</td><td style="text-align: right">82 ms</td><td style="text-align: right">33 ms</td></tr>
<tr><td>hybrid, the binary witness in the arithmetic opening</td><td style="text-align: right">1/16</td><td style="text-align: right">260 ms</td><td style="text-align: right">70 ms</td><td style="text-align: right">76.7 kbytes</td><td style="text-align: right">13 ms</td><td style="text-align: right">17 ms</td></tr>
<tr><td>hybrid, the binary witness in the arithmetic opening</td><td style="text-align: right">1/32</td><td style="text-align: right">277 ms</td><td style="text-align: right">70 ms</td><td style="text-align: right">72.5 kbytes</td><td style="text-align: right">22 ms</td><td style="text-align: right">18 ms</td></tr>
<tr><td>hybrid, the binary witness in the arithmetic opening</td><td style="text-align: right">1/64</td><td style="text-align: right">306 ms</td><td style="text-align: right">73 ms</td><td style="text-align: right">70.0 kbytes</td><td style="text-align: right">42 ms</td><td style="text-align: right">21 ms</td></tr>
<tr><td>hybrid, the binary witness in the arithmetic opening</td><td style="text-align: right">1/128</td><td style="text-align: right">346 ms</td><td style="text-align: right">70 ms</td><td style="text-align: right">67.4 kbytes</td><td style="text-align: right">79 ms</td><td style="text-align: right">30 ms</td></tr>
<tr><td>the record's prover, no masking</td><td style="text-align: right">1/16</td><td style="text-align: right">304 ms</td><td style="text-align: right">77 ms</td><td style="text-align: right">72.2 kbytes</td><td style="text-align: right">9 ms</td><td style="text-align: right">15 ms</td></tr>
<tr><td>the record's prover, no masking</td><td style="text-align: right">1/32</td><td style="text-align: right">344 ms</td><td style="text-align: right">78 ms</td><td style="text-align: right">67.5 kbytes</td><td style="text-align: right">16 ms</td><td style="text-align: right">45 ms</td></tr>
<tr><td>the record's prover, no masking</td><td style="text-align: right">1/64</td><td style="text-align: right">321 ms</td><td style="text-align: right">75 ms</td><td style="text-align: right">66.3 kbytes</td><td style="text-align: right">32 ms</td><td style="text-align: right">15 ms</td></tr>
<tr><td>the record's prover, no masking</td><td style="text-align: right">1/128</td><td style="text-align: right">399 ms</td><td style="text-align: right">78 ms</td><td style="text-align: right">64.0 kbytes</td><td style="text-align: right">67 ms</td><td style="text-align: right">48 ms</td></tr><!--/fig--></tbody>
</table>

The rate moves the hybrid's time and size only a
little. <!--guard:hinoki_rates_commitment:73f352-->Its commitment follows the codeword, about
doubling at each halving of the rate, from <!--fig:hinoki_rates_commit_first_ms-->13<!--/fig--> ms
to <!--fig:hinoki_rates_commit_last_ms-->82<!--/fig--> ms.<!--/guard--> <!--guard:hinoki_rates_rest:4e24e7-->The
rest of a proof does not follow the rate: it is
between <!--fig:hinoki_rates_rest_min_ms-->229<!--/fig-->
and <!--fig:hinoki_rates_rest_max_ms-->245<!--/fig--> ms at every
rate.<!--/guard--> <!--guard:hinoki_rates_size:9be9d1-->The proof
is <!--fig:hinoki_rates_kb_first-->71.6 kbytes<!--/fig--> at the highest rate
and <!--fig:hinoki_rates_kb_last-->62.4 kbytes<!--/fig--> at the
lowest, <!--fig:hinoki_rates_size_pct-->15<!--/fig-->% more.<!--/guard--> So a rate nearer to a
half, as BitZ's proof-of-concept is measured at, would save the hybrid a few milliseconds of
commitment and no more.

The <!--guard:hinoki_rates_control:8fbea7-->hybrid at its own rate agrees with its table
above.<!--/guard--> The times are good to a few percent: the opening's grinding is a random
search. <!--guard:hinoki_rates_grinding:40a49f-->The earlier prover's time is not monotone in the
rate, because the grinding that its profile needs differs from one rate to the
next.<!--/guard--> <!--guard:hinoki_rates_plotted:ec4c04-->The hybrid at the two rates above its own
is a configuration of the family as well, shown where zero knowledge is required.<!--/guard-->

The prototype's own profile for the hybrid has since set the slack below the Johnson bound
explicitly, at $2^{-14}$ and $2^{-10}$ for the two codes, and counts its queries as distinct.
Measured <!--guard:hinoki_slack_size:f5faf2-->at three rates, that changes the proof's size by at
most <!--fig:hinoki_slack_size_pct-->1.9<!--/fig-->%.<!--/guard--> The configurations here are
without it.

The rates and the estimates below are still the earlier prover's, with no masking. No estimate
for another circuit is of the hybrid.

## The verifier's stages

The verifier was timed inside its own stages, for the same circuit with no masking: the medians of
ten verifications on one thread. <!--guard:hinoki_verify_stages:a58f84-->The stages sum
to <!--fig:hinoki_verify_stages_ms-->84.3<!--/fig--> ms, which is the benchmark's own figure within
a fiftieth. The binary relation is <!--fig:hinoki_verify_binary_ms-->50.8<!--/fig--> ms of
that, <!--fig:hinoki_verify_binary_pct-->60<!--/fig-->%,
or <!--fig:hinoki_verify_binary_gate_ns-->39<!--/fig--> ns for each of its bits: the verifier
projects the relation's forms onto the witness. The opening's verification
is <!--fig:hinoki_verify_opening_ms-->11.4<!--/fig--> ms and the bit sum-check's replay, with the
evaluation of the batched weights at its point, <!--fig:hinoki_verify_bits_ms-->14.9<!--/fig--> ms;
those two follow the witness's layout and neither the products nor the binary
relation.<!--/guard--> The batching of the equations and the checks over Pallas
are <!--fig:hinoki_verify_products_ms-->7.20<!--/fig--> ms. A masked verification's stages are not
timed apart either.

## What the circuits are made of

The prototype's compiler can be made to record what each gate and lookup row adds to the relation,
and those counts summed by the Halo 2 region that holds the gate. That was done for two circuits
that the prototype builds: the measured IronwoodJoinSplit, and Orchard's Action circuit (a separate
circuit, not part of the IronwoodJoinSplit). <!--guard:hinoki_census_sums:11c79d-->The
IronwoodJoinSplit's regions sum to the compiled relation's totals
exactly.<!--/guard--> <!--guard:hinoki_census_action:b70134-->The Action circuit's sum to the
relation that the [replay](#checks-made-at-earlier-revisions) proved.<!--/guard-->

The prototype builds the IronwoodJoinSplit with a chip of its own, which uses the [cheaper
additions](statement-ironwood-joinsplit.md#elliptic-curve-operations) that the statement allows:
incomplete ones inside a scalar multiplication, and in Sinsemilla ones that exclude the exceptional
cases by a running product of the differences of the operands'
x-coordinates. <!--guard:hinoki_census_kinds:38b59a-->Of
its <!--fig:hinoki_census_bits_m-->2.40 million<!--/fig--> witness bits outside the binary relation,
Sinsemilla has <!--fig:hinoki_census_sinsemilla_bits_pct-->37<!--/fig-->%, the fixed-base
multiplications <!--fig:hinoki_census_fixed_bits_pct-->24<!--/fig-->%, and the two variable-base
multiplications <!--fig:hinoki_census_variable_bits_pct-->22<!--/fig-->%. The fixed-base
multiplications have the most products, <!--fig:hinoki_census_fixed_products_pct-->44<!--/fig-->% of
them.<!--/guard--> A fixed-base multiplication is in windows of four bits:
the <!--fig:hinoki_census_windows-->576<!--/fig--> windows' selections are joined
by <!--fig:hinoki_census_incomplete-->558<!--/fig--> incomplete additions and a complete one at the
end of each. The circuit has <!--fig:hinoki_census_complete-->17<!--/fig--> complete additions in
all.

By the census, a full-width fixed-base multiplication is
about <!--fig:hinoki_gadget_fixed_bits-->65,000<!--/fig--> bits
and <!--fig:hinoki_gadget_fixed_products-->1,750<!--/fig--> products; a variable-base one
about <!--fig:hinoki_gadget_variable_bits-->269,500<!--/fig--> bits
and <!--fig:hinoki_gadget_variable_products-->3,590<!--/fig--> products; a Sinsemilla chunk
about <!--fig:hinoki_gadget_chunk_bits-->1,810<!--/fig--> bits
and <!--fig:hinoki_gadget_chunk_products-->9<!--/fig--> products; and a Poseidon permutation
about <!--fig:hinoki_gadget_poseidon_bits-->35,100<!--/fig--> bits
and <!--fig:hinoki_gadget_poseidon_products-->1,664<!--/fig--> products.

The <!--guard:hinoki_binary_census:2be011-->binary relation is the two inputs'
paths, <!--fig:hinoki_binary_path_bits-->379,106<!--/fig--> bits each on average for the leaf and 32
levels of BLAKE3, about <!--fig:hinoki_binary_blake3_bits-->11,500<!--/fig--> a compression, and
the <!--fig:hinoki_binary_blake2b_compressions-->16<!--/fig--> BLAKE2b compressions of the keys,
inputs, and outputs, about <!--fig:hinoki_binary_blake2b_bits-->33,900<!--/fig--> bits each. A
BLAKE2b compression's bits vary with the length of its call,
from <!--fig:hinoki_binary_blake2b_bits_min-->31,200<!--/fig-->
to <!--fig:hinoki_binary_blake2b_bits_max-->37,300<!--/fig-->.<!--/guard-->

## Rates

The stages of the proof with no masking give rates for another circuit. A proof costs
about <!--fig:hinoki_rate_bit_ns-->50<!--/fig--> ns for each witness bit, in the bit sum-check and
in the opening's product trees, folds, and BEEP; <!--fig:hinoki_rate_product_us-->0.40<!--/fig--> μs
for each product over Pallas; <!--fig:hinoki_rate_binary_gate_ns-->47<!--/fig--> ns for each bit of
the binary relation in its sum-check, and <!--fig:hinoki_rate_binary_bit_ns-->35<!--/fig--> ns for
each in packing the witness; <!--fig:hinoki_rate_codeword_ns-->0.12<!--/fig--> ns for each bit of
the codeword, in the commitment; and <!--fig:hinoki_rate_profile_ms-->16<!--/fig--> ms of grinding
at this profile. These are the measured IronwoodJoinSplit's rates alone, and no second circuit has
been measured at this revision. That rates of this kind carry from one circuit to another was
[checked at earlier revisions](#checks-made-at-earlier-revisions), where the binary relation's rate
was the least sure of them.

## Estimating another circuit

A <!--guard:hinoki_inventory:e35ad8-->circuit that the prototype does not build is priced by its
inventory of gadgets, each at what the census shows it to compile to. The model's inventory of the
IronwoodJoinSplit agrees with the census of the prototype's circuit in every kind of gadget: its
fixed-base and variable-base multiplications, its Sinsemilla chunks, its Poseidon permutations, its
BLAKE2b compressions, and its
paths.<!--/guard--> <!--guard:hinoki_inventory_share:625a4d-->The gadgets account
for <!--fig:hinoki_inventory_bits_pct-->91<!--/fig-->% of its witness bits outside the binary
relation and <!--fig:hinoki_inventory_products_pct-->91<!--/fig-->% of its products.<!--/guard-->
The rest, range checks and reductions and the like, is taken
as <!--fig:hinoki_rest_bits-->56,000<!--/fig--> bits
and <!--fig:hinoki_rest_products-->740<!--/fig--> products for each note that a circuit handles. The
estimates are of a proof with no masking, at the measured profile and with its shape of grid. The
estimated configurations are plotted where zero knowledge is not required, against the transaction's
time and the verifier's alone. Their figures are estimated, the last level of [how well a
configuration's figures are founded](pareto-template.html#requirements), so they remove no other
configuration from a frontier.

<table>
<thead><tr><th>Circuit</th><th>Design</th><th>Witness bits</th><th>Products</th><th>Proof</th><th>Proof size</th><th>Verifier</th></tr></thead>
<tbody><!--fig:hinoki_estimate_rows-->
<tr><td>The IronwoodJoinSplit</td><td>as built, measured</td><td style="text-align: right">3.70 million</td><td style="text-align: right">33,668</td><td style="text-align: right">0.353 s</td><td style="text-align: right">66 kbytes</td><td style="text-align: right">85 ms</td></tr>
<tr><td>A recovery transaction of one input</td><td>as built</td><td style="text-align: right">1.59 million</td><td style="text-align: right">16,200</td><td style="text-align: right">0.164 s</td><td style="text-align: right">59 kbytes</td><td style="text-align: right">45 ms</td></tr>
<tr><td>A Bonsai verifier</td><td>hashes alone</td><td style="text-align: right">15.8 million</td><td style="text-align: right">0</td><td style="text-align: right">2.21 s</td><td style="text-align: right">80 kbytes</td><td style="text-align: right">686 ms</td></tr>
<tr><td>A Bonsai verifier with BLAKE3 for BLAKE2s</td><td>hashes alone</td><td style="text-align: right">13.8 million</td><td style="text-align: right">0</td><td style="text-align: right">1.95 s</td><td style="text-align: right">80 kbytes</td><td style="text-align: right">608 ms</td></tr>
<tr><td>A Bonsai Lite verifier</td><td>hashes alone</td><td style="text-align: right">6.73 million</td><td style="text-align: right">0</td><td style="text-align: right">0.964 s</td><td style="text-align: right">73 kbytes</td><td style="text-align: right">304 ms</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE3</td><td>hashes alone</td><td style="text-align: right">3.16 million</td><td style="text-align: right">0</td><td style="text-align: right">0.463 s</td><td style="text-align: right">66 kbytes</td><td style="text-align: right">150 ms</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE2s</td><td>hashes alone</td><td style="text-align: right">4.52 million</td><td style="text-align: right">0</td><td style="text-align: right">0.674 s</td><td style="text-align: right">73 kbytes</td><td style="text-align: right">218 ms</td></tr>
<tr><td>A leanSPHINCS verifier with SHA-3</td><td>hashes alone</td><td style="text-align: right">10.3 million</td><td style="text-align: right">0</td><td style="text-align: right">1.49 s</td><td style="text-align: right">80 kbytes</td><td style="text-align: right">471 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by Bonsai</td><td>hashes alone</td><td style="text-align: right">16.6 million</td><td style="text-align: right">0</td><td style="text-align: right">2.33 s</td><td style="text-align: right">80 kbytes</td><td style="text-align: right">721 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE3)</td><td>hashes alone</td><td style="text-align: right">4.05 million</td><td style="text-align: right">0</td><td style="text-align: right">0.579 s</td><td style="text-align: right">66 kbytes</td><td style="text-align: right">184 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE2s)</td><td>hashes alone</td><td style="text-align: right">5.40 million</td><td style="text-align: right">0</td><td style="text-align: right">0.789 s</td><td style="text-align: right">73 kbytes</td><td style="text-align: right">252 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (SHA-3)</td><td>hashes alone</td><td style="text-align: right">11.1 million</td><td style="text-align: right">0</td><td style="text-align: right">1.61 s</td><td style="text-align: right">80 kbytes</td><td style="text-align: right">506 ms</td></tr><!--/fig--></tbody>
</table>

The same estimates by what each part of the time follows: the witness's bits, in
the bit sum-check over Pallas and the opening; the products over Pallas; the binary relation's
bits, in its sum-check and in packing the witness; the codeword, in the commitment; and the
profile's grinding.

<table class="compact">
<thead><tr><th>Circuit</th><th>Design</th><th>Witness bits</th><th>Products</th><th>Binary sum-check</th><th>Packing</th><th>Commit-<br>ment</th><th>Grinding</th><th>Proof</th></tr></thead>
<tbody><!--fig:hinoki_parts_rows-->
<tr><td>The IronwoodJoinSplit</td><td>as built, measured</td><td style="text-align: right">185 ms</td><td style="text-align: right">14 ms</td><td style="text-align: right">60 ms</td><td style="text-align: right">45 ms</td><td style="text-align: right">33 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">353 ms</td></tr>
<tr><td>A recovery transaction of one input</td><td>as built</td><td style="text-align: right">80 ms</td><td style="text-align: right">7 ms</td><td style="text-align: right">26 ms</td><td style="text-align: right">20 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">164 ms</td></tr>
<tr><td>A Bonsai verifier</td><td>hashes alone</td><td style="text-align: right">790 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">730 ms</td><td style="text-align: right">548 ms</td><td style="text-align: right">131 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">2,214 ms</td></tr>
<tr><td>A Bonsai verifier with BLAKE3 for BLAKE2s</td><td>hashes alone</td><td style="text-align: right">689 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">637 ms</td><td style="text-align: right">478 ms</td><td style="text-align: right">131 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">1,950 ms</td></tr>
<tr><td>A Bonsai Lite verifier</td><td>hashes alone</td><td style="text-align: right">337 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">312 ms</td><td style="text-align: right">234 ms</td><td style="text-align: right">65 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">964 ms</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE3</td><td>hashes alone</td><td style="text-align: right">158 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">146 ms</td><td style="text-align: right">110 ms</td><td style="text-align: right">33 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">463 ms</td></tr>
<tr><td>A leanSPHINCS verifier with BLAKE2s</td><td>hashes alone</td><td style="text-align: right">226 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">209 ms</td><td style="text-align: right">157 ms</td><td style="text-align: right">65 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">674 ms</td></tr>
<tr><td>A leanSPHINCS verifier with SHA-3</td><td>hashes alone</td><td style="text-align: right">514 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">475 ms</td><td style="text-align: right">356 ms</td><td style="text-align: right">131 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">1,491 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by Bonsai</td><td>hashes alone</td><td style="text-align: right">834 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">771 ms</td><td style="text-align: right">579 ms</td><td style="text-align: right">131 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">2,330 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE3)</td><td>hashes alone</td><td style="text-align: right">203 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">187 ms</td><td style="text-align: right">141 ms</td><td style="text-align: right">33 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">579 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (BLAKE2s)</td><td>hashes alone</td><td style="text-align: right">271 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">250 ms</td><td style="text-align: right">188 ms</td><td style="text-align: right">65 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">789 ms</td></tr>
<tr><td>Zoodles with Merkle paths, by leanSPHINCS (SHA-3)</td><td>hashes alone</td><td style="text-align: right">558 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">515 ms</td><td style="text-align: right">387 ms</td><td style="text-align: right">131 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">1,607 ms</td></tr><!--/fig--></tbody>
</table>

The <!--guard:hinoki_estimate_recovery:e5c087-->witness of a recovery transaction of one input pads
to half the measured circuit's length, and its estimated proof
takes <!--fig:hinoki_recovery_estimate_ms-->164<!--/fig--> ms.<!--/guard-->

The <!--guard:hinoki_hash_rows_pallas_side:4427aa-->first column is charged on every bit of the
witness, those of the binary relation among them, because the prototype carries all of them through
the Pallas side of the proof. For a circuit of hashes alone that is
about <!--fig:hinoki_hash_bits_share_pct-->35<!--/fig-->% of the time, spent on bits that take part
in no Pallas arithmetic, and it is the largest part.<!--/guard--> So those rows price the prototype
as it is. A system for circuits with no Pallas arithmetic would not need the first column's work,
and the prototype is not such a system: it is a prover for circuits that are mostly Pallas
arithmetic with some hashing.

For another circuit the verifier's time is taken from [the measured circuit's
stages](#the-verifiers-stages): the opening's verification as it is, since the grid's rows set it;
the bit sum-check's replay by the padded
witness; <!--fig:hinoki_verify_product_us-->0.21<!--/fig--> μs for each product;
and <!--fig:hinoki_verify_gate_ns-->39<!--/fig--> ns for each bit of the binary relation.

An estimated proof's size is the measured one's, with a growth for each doubling of the padded
witness that was [measured at an earlier revision](#checks-made-at-earlier-revisions). A circuit of
hashes alone, such as a signature's verifier, is priced by the AND gates of its Boolean circuit,
which the model counts for every hash. <!--guard:hinoki_and_bits:247ecd-->The prototype's binary
relation takes <!--fig:hinoki_and_bits_blake3-->1.10<!--/fig--> bits for each AND gate of BLAKE3
and <!--fig:hinoki_and_bits_blake2b-->0.936<!--/fig--> for each of BLAKE2b,<!--/guard--> and their
mean is taken for any hash. <!--guard:hinoki_hash_priced:0430d9-->Such a circuit is priced where its
witness pads to <!--fig:hinoki_priced_log_min-->$2^{21}$<!--/fig-->
to <!--fig:hinoki_priced_log_max-->$2^{24}$<!--/fig--> bits, which is from half the measured length
to four times it.<!--/guard--> A longer one than the measured extrapolates the rates, by up to two
doublings, and <!--fig:hinoki_hash_apps_unpriced-->8<!--/fig--> of the page's applications of that
kind lie outside the range and have no estimate.

### Limitations

An estimate by these rates has limitations:

- One circuit is measured at this revision, so nothing here checks that its rates are another
  circuit's. The [checks at earlier revisions](#checks-made-at-earlier-revisions) are of the same
  method on an earlier prover.
- The binary relation's rate was the least sure there, and the relation has been rebuilt since.
- The grinding is taken as the measured profile's. It is a random search, so its time varies from
  proof to proof, and it is longer at a lower rate.
- The measured witness fills <!--fig:hinoki_fill_pct-->88<!--/fig-->% of the power of two that it
  is padded to. So the measurements do not say whether a cost follows the bits in use or the padded
  length, and a circuit just over a power of two may cost up to twice its estimate.
- The <!--guard:hinoki_trace_overhead:7dff8f-->rates are of traced proofs, whose median is
  within <!--fig:hinoki_trace_overhead_pct-->0.60<!--/fig-->% of the untraced ones'.<!--/guard-->
  They are for one thread, leave out synthesis, and are of a proof with no masking: no estimate here
  is of a proof with zero knowledge.
- A circuit's counts come from the prototype's compiler. Counts taken from this study's own
  accounting of bits and multiplications would be a further approximation.

## In the Zakura repository

The prototype has moved to the repository zakura-core/common. This section is of that repository at
revision <!--fig:zakura_revision-->b3d85e74b4a8<!--/fig-->, with the patches that [Regenerating the
Study's
Numbers](../book/src/proof-systems/regenerating.md#the-statements-sizes-and-times-in-the-zakura-repository)
describes. There the join-split's tree is hashed with BLAKE2s-256, and so are the prover's own
messages. The patches add BLAKE3 for both as an alternative, a tree of 30 levels, and join-splits of
other sizes. The revisions that the rest of this page measures are earlier ones, so the times here
are not to be set beside the times there.

### What a statement occupies

The opening's layout is a power of two of packed words, of 128 bits each. The masked message
is <!--fig:zakura_pad_words-->2,048<!--/fig--> pad words and then the statement's words, and a
layout holds a statement if both fit. The table has the largest IronwoodJoinSplit that each layout
holds, with the words that it occupies and its proof's size. A proof's size varies by about half a
kbyte from run to run.

| | $2^{15}$ words | $2^{16}$ words | $2^{17}$ words |
|---|---|---|---|
| BLAKE2s, 32 levels | <!--fig:zakura_plain_blake2s_32_15-->none<!--/fig--> | <!--fig:zakura_plain_blake2s_32_16-->4×4, 56,512 words, 69.2 kbytes<!--/fig--> | <!--fig:zakura_plain_blake2s_32_17-->9×9, 120,425 words, 82.1 kbytes<!--/fig--> |
| BLAKE2s, 30 levels | <!--fig:zakura_plain_blake2s_30_15-->2×2, 30,426 words, 63.4 kbytes<!--/fig--> | <!--fig:zakura_plain_blake2s_30_16-->4×4, 55,531 words, 68.8 kbytes<!--/fig--> | <!--fig:zakura_plain_blake2s_30_17-->9×9, 118,218 words, 81.5 kbytes<!--/fig--> |
| BLAKE3, 32 levels | <!--fig:zakura_plain_blake3_32_15-->2×2, 28,616 words, 62.4 kbytes<!--/fig--> | <!--fig:zakura_plain_blake3_32_16-->4×4, 51,915 words, 67.5 kbytes<!--/fig--> | <!--fig:zakura_plain_blake3_32_17-->10×10, 121,717 words, 82.6 kbytes<!--/fig--> |
| BLAKE3, 30 levels | <!--fig:zakura_plain_blake3_30_15-->2×2, 28,265 words, 62.4 kbytes<!--/fig--> | <!--fig:zakura_plain_blake3_30_16-->5×5, 62,671 words, 70.6 kbytes<!--/fig--> | <!--fig:zakura_plain_blake3_30_17-->10×10, 119,961 words, 81.9 kbytes<!--/fig--> |

The 2×2 with BLAKE2s and 32 levels is <!--fig:zakura_plain_blake2s_over-->196<!--/fig--> words over
$2^{15}$, and the 5×5 with BLAKE3 and 32 levels is <!--fig:zakura_plain_blake3_over-->61<!--/fig-->
words over $2^{16}$. A level of one path is <!--fig:zakura_level_words_blake2s-->122.5<!--/fig-->
words with BLAKE2s and <!--fig:zakura_level_words_blake3-->87.8<!--/fig--> with BLAKE3.

The repository also has a statement that it calls its payment statement. It is an IronwoodJoinSplit
with Bonsai Lite auth alone: a Bonsai Lite signature authorizes it in place of the spending key. Its
signature check occupies <!--fig:zakura_signature_words-->31,364<!--/fig--> words more than the
derivation that it replaces, whatever the number of notes. This study's [IronwoodJoinSplit with
Bonsai Lite auth](auth-bonsai.md#the-ironwoodjoinsplit-with-bonsai-lite-auth) allows either
authorization in one statement. So it also derives the keys from a spending key, which
adds <!--fig:zakura_sk_words-->1,177<!--/fig--> words at up to 9 notes here, and it selects between
the two sets of keys. The selection is not built, and is not counted here. The next table is of the
statement with Bonsai Lite auth and that derivation, before the selection.

| | $2^{16}$ words | $2^{17}$ words | $2^{18}$ words |
|---|---|---|---|
| BLAKE2s, 32 levels | <!--fig:zakura_both_blake2s_32_16-->2×2, 63,457 words, 71.5 kbytes<!--/fig--> | <!--fig:zakura_both_blake2s_32_17-->7×7, 127,378 words, 83.0 kbytes<!--/fig--> | <!--fig:zakura_both_blake2s_32_18-->9×9, 152,964 words, 86.2 kbytes<!--/fig--> |
| BLAKE2s, 30 levels | <!--fig:zakura_both_blake2s_30_16-->2×2, 62,966 words, 70.4 kbytes<!--/fig--> | <!--fig:zakura_both_blake2s_30_17-->7×7, 125,661 words, 82.9 kbytes<!--/fig--> | <!--fig:zakura_both_blake2s_30_18-->9×9, 150,756 words, 85.5 kbytes<!--/fig--> |
| BLAKE3, 32 levels | <!--fig:zakura_both_blake3_32_16-->2×2, 61,159 words, 70.4 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_32_17-->7×7, 119,335 words, 82.0 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_32_18-->10×10, 154,256 words, 86.6 kbytes<!--/fig--> |
| BLAKE3, 30 levels | <!--fig:zakura_both_blake3_30_16-->2×2, 60,807 words, 69.8 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_30_17-->7×7, 118,105 words, 81.7 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_30_18-->10×10, 152,499 words, 86.6 kbytes<!--/fig--> |

The two smaller layouts hold the same sizes
throughout. <!--guard:zakura_either_two_and_seven:a4a566-->For every hash and depth, the largest is
2×2 in $2^{16}$ words and 7×7 in $2^{17}$.<!--/guard--> The 2×2 with BLAKE2s and 32 levels
has <!--fig:zakura_both_spare-->31<!--/fig--> words to spare.

### The mask's limit on the largest layout

The opening's policy refuses parameters under which it would disclose more values than the mask has
pad words. What it discloses is 16 values for each query of the first level, 7 for each of the
second, a few for each fold, and the final message. With folds of 16 and 8 the final message is the
occupied length over 128. <!--guard:zakura_mask_whole_domain:f0ca02-->Up to $2^{17}$ words the
join-split's profile accepts the whole domain.<!--/guard--> A full domain of $2^{17}$ words
discloses <!--fig:zakura_views_17-->1,926<!--/fig--> values. At $2^{18}$ words the final message
alone would approach the pad words, and the profile
accepts <!--fig:zakura_accepted_profile0-->156,032<!--/fig--> occupied words
of <!--fig:zakura_domain_18-->260,096<!--/fig-->. That is why the last column above stops where it
does. Other profiles accept more. The table has what each accepts at $2^{18}$ words, and the largest
statement with either authorization that it then holds.

| Profile | Accepts | BLAKE2s, 32 levels | BLAKE2s, 30 levels | BLAKE3, 32 levels | BLAKE3, 30 levels |
|---|---|---|---|---|---|
| The join-split's own | <!--fig:zakura_accepted_profile0-->156,032<!--/fig--> | <!--fig:zakura_both_blake2s_32_18-->9×9, 152,964 words, 86.2 kbytes<!--/fig--> | <!--fig:zakura_both_blake2s_30_18-->9×9, 150,756 words, 85.5 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_32_18-->10×10, 154,256 words, 86.6 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_30_18-->10×10, 152,499 words, 86.6 kbytes<!--/fig--> |
| A second fold of 16 | <!--fig:zakura_accepted_profile1-->234,496<!--/fig--> | <!--fig:zakura_both_blake2s_32_profile1-->15×15, 230,124 words, 89.2 kbytes<!--/fig--> | <!--fig:zakura_both_blake2s_30_profile1-->15×15, 226,445 words, 89.3 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_32_profile1-->16×16, 224,511 words, 89.3 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_30_profile1-->17×17, 233,149 words, 90.7 kbytes<!--/fig--> |
| And a first rate of 1/128 | <!--fig:zakura_accepted_profile2-->254,976<!--/fig--> | <!--fig:zakura_both_blake2s_32_profile2-->16×16, 242,897 words, 88.4 kbytes<!--/fig--> | <!--fig:zakura_both_blake2s_30_profile2-->17×17, 251,500 words, 89.3 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_32_profile2-->18×18, 247,759 words, 89.3 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_30_profile2-->18×18, 244,597 words, 89.1 kbytes<!--/fig--> |
| And 24 bits of query grinding | <!--fig:zakura_accepted_profile3-->260,096<!--/fig--> | <!--fig:zakura_both_blake2s_32_profile3-->17×17, 255,669 words, 87.1 kbytes<!--/fig--> | <!--fig:zakura_both_blake2s_30_profile3-->17×17, 251,500 words, 87.1 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_32_profile3-->19×19, 259,392 words, 88.4 kbytes<!--/fig--> | <!--fig:zakura_both_blake3_30_profile3-->19×19, 256,055 words, 87.1 kbytes<!--/fig--> |

### The times

These are on one worker. A figure is the mean of <!--fig:zakura_samples-->200<!--/fig--> proofs,
taken in <!--fig:zakura_rounds-->4<!--/fig--> rounds that interleave the variants, and a time is
synthesis and proof together. A cell has the layout that the statement lands in.

| | BLAKE2s, 32 levels | BLAKE2s, 30 levels | BLAKE3, 32 levels | BLAKE3, 30 levels |
|---|---|---|---|---|
| IronwoodJoinSplit, 2×2 | <!--fig:zakura_ms_join_split_2_blake2s_32-->345 ms in $2^{16}$<!--/fig--> | <!--fig:zakura_ms_join_split_2_blake2s_30-->251 ms in $2^{15}$<!--/fig--> | <!--fig:zakura_ms_join_split_2_blake3_32-->212 ms in $2^{15}$<!--/fig--> | <!--fig:zakura_ms_join_split_2_blake3_30-->212 ms in $2^{15}$<!--/fig--> |
| IronwoodJoinSplit, 5×5 | <!--fig:zakura_ms_join_split_5_blake2s_32-->702 ms in $2^{17}$<!--/fig--> | <!--fig:zakura_ms_join_split_5_blake2s_30-->704 ms in $2^{17}$<!--/fig--> | <!--fig:zakura_ms_join_split_5_blake3_32-->568 ms in $2^{17}$<!--/fig--> | <!--fig:zakura_ms_join_split_5_blake3_30-->418 ms in $2^{16}$<!--/fig--> |
| OrchardRecovery | <!--fig:zakura_ms_orchard_recovery_2_blake2s_32-->397 ms in $2^{16}$<!--/fig--> |  | <!--fig:zakura_ms_orchard_recovery_2_blake3_32-->300 ms in $2^{16}$<!--/fig--> |  |
| SaplingRecovery | <!--fig:zakura_ms_sapling_recovery_2_blake2s_32-->533 ms in $2^{16}$<!--/fig--> |  | <!--fig:zakura_ms_sapling_recovery_2_blake3_32-->457 ms in $2^{16}$<!--/fig--> |  |

The hash matters more than the depth. <!--guard:zakura_blake2s_slower:742df6-->BLAKE2s takes longer
than BLAKE3 for every statement.<!--/guard--> Where the two share a layout, it is
by <!--fig:zakura_pct_js2_30-->18<!--/fig-->% for the 2×2 at 30
levels, <!--fig:zakura_pct_js5_32-->24<!--/fig-->% for the 5×5 at 32
levels, <!--fig:zakura_pct_orchard-->32<!--/fig-->% for OrchardRecovery,
and <!--fig:zakura_pct_sapling-->17<!--/fig-->% for SaplingRecovery. The 2×2 at 32 levels also lands
in a larger layout with BLAKE2s, and takes <!--fig:zakura_pct_js2_32-->63<!--/fig-->%
longer. <!--guard:zakura_depth_no_difference:19d756-->Where a tree of 30 levels leaves the layout as
it was, the time changes by under 1%.<!--/guard--> Where it brings the 2×2 with BLAKE2s into the
smaller layout, the tree of 32 levels takes <!--fig:zakura_depth_pct_js2-->37<!--/fig-->% longer
than it.

The statement with Bonsai Lite auth alone was timed beside the plain IronwoodJoinSplit of its size,
with BLAKE2s and 32 levels, in rounds of their own. It costs one signature check whatever its size.

| | With the spending key | With Bonsai Lite auth alone | Longer by | Verifying | Proof |
|---|---|---|---|---|---|
| 2×2 | <!--fig:zakura_ijs_bonsai_lite_only_2_js_ms-->352<!--/fig--> ms | <!--fig:zakura_ijs_bonsai_lite_only_2_ms-->536<!--/fig--> ms | <!--fig:zakura_ijs_bonsai_lite_only_2_pct-->52<!--/fig-->% | <!--fig:zakura_ijs_bonsai_lite_only_2_js_verify-->23.9<!--/fig--> ms, then <!--fig:zakura_ijs_bonsai_lite_only_2_verify-->39.3<!--/fig--> ms | <!--fig:zakura_ijs_bonsai_lite_only_2_js_kb-->60.5<!--/fig--> kbytes, then <!--fig:zakura_ijs_bonsai_lite_only_2_kb-->70.4<!--/fig--> kbytes |
| 5×5 | <!--fig:zakura_ijs_bonsai_lite_only_5_js_ms-->700<!--/fig--> ms | <!--fig:zakura_ijs_bonsai_lite_only_5_ms-->899<!--/fig--> ms | <!--fig:zakura_ijs_bonsai_lite_only_5_pct-->29<!--/fig-->% | <!--fig:zakura_ijs_bonsai_lite_only_5_js_verify-->50.9<!--/fig--> ms, then <!--fig:zakura_ijs_bonsai_lite_only_5_verify-->65.6<!--/fig--> ms | <!--fig:zakura_ijs_bonsai_lite_only_5_js_kb-->70.8<!--/fig--> kbytes, then <!--fig:zakura_ijs_bonsai_lite_only_5_kb-->77.4<!--/fig--> kbytes |

## Checks made at earlier revisions

The method above was checked on two earlier revisions of the prototype, and the checks have not
been made again. The first is an earlier measurement of the IronwoodJoinSplit
(orchard <!--fig:hinoki_earlier_orchard_rev-->05a7fc3<!--/fig-->,
halo2 <!--fig:hinoki_earlier_halo2_rev-->63b32e6<!--/fig-->), whose circuit added by complete
additions throughout and whose proof had no
masking. <!--guard:hinoki_earlier_slower:2f4021-->Its witness
was <!--fig:hinoki_earlier_witness_bits_m-->8.23 million<!--/fig--> bits
with <!--fig:hinoki_earlier_products-->72,691<!--/fig--> products, and a proof
took <!--fig:hinoki_earlier_prove_s-->0.594<!--/fig--> s: the proof with no masking now
takes <!--fig:hinoki_earlier_less_time_pct-->41<!--/fig-->% less.<!--/guard--> It
was <!--fig:hinoki_earlier_proof_kb-->75 kbytes<!--/fig-->, and its verifier
took <!--fig:hinoki_earlier_verify_ms-->130<!--/fig--> ms. The second is a replay of the prototype's
archived benchmark at a revision before that
(orchard <!--fig:hinoki_replay_orchard_rev-->5050d27<!--/fig-->,
halo2 <!--fig:hinoki_replay_halo2_rev-->a88d251<!--/fig-->): its Action circuit, which
has <!--fig:hinoki_replay_action_bits_m-->4.16 million<!--/fig--> witness
bits, <!--fig:hinoki_replay_action_products-->44,613<!--/fig--> products, and no binary relation,
and an earlier recovery circuit. In this section "the measured circuit" is the first of these, and
its rates are that measurement's, taken as the rates above are.

### The rates

The <!--guard:hinoki_rates_hold:f2e2d6-->replay proved its two circuits at first rates of 1/16,
1/32, and 1/64. Estimated from the measured circuit's rates, each of
those <!--fig:hinoki_sweep_checked-->6<!--/fig--> proofs takes less time than was measured, by
between <!--fig:hinoki_sweep_off_pct_min-->2.2<!--/fig-->%
and <!--fig:hinoki_sweep_off_pct_max-->4.6<!--/fig-->%.<!--/guard--> Three limitations showed there:

- The <!--guard:hinoki_rates_binary:9593d9-->binary relation's rate was the least sure. The earlier
  recovery circuit's binary sum-check
  took <!--fig:hinoki_replay_binary_gate_ns-->49<!--/fig--> ns a gate, where the measured circuit's
  took <!--fig:hinoki_earlier_rate_binary_gate_ns-->59<!--/fig--> ns, so the rates overestimated it
  by <!--fig:hinoki_replay_binary_over_pct-->21<!--/fig-->%.<!--/guard--> Each revision had one
  circuit with a binary relation, so a rate that differs between the revisions cannot be told from a
  relation that changed between them.
- The grinding is longer at a lower rate: the rates gave the Action circuit's proof at a first rate
  of 1/128 <!--fig:hinoki_sweep_low_rate_off_pct-->7.6<!--/fig-->% low.
- All three circuits filled <!--fig:hinoki_fill_pct_min-->93<!--/fig-->%
  to <!--fig:hinoki_fill_pct_max-->99<!--/fig-->% of the power of two that their witness was padded
  to, so they could not tell a cost that follows the bits in use from one that follows the padded
  length. Runs in different sessions differed by up to 4% in every stage.

### The verifier's rule

The <!--guard:hinoki_verify_rule:ab2caa-->verifier's time did not move with the opening's rates,
arity, or grinding: it was <!--fig:hinoki_verify_action_ms-->35<!--/fig--> ms for the Action circuit
and <!--fig:hinoki_verify_recovery_ms-->110<!--/fig--> ms for the earlier recovery circuit at every
such profile of the replay. The rule for another circuit, taken from the measured circuit's stages
as it is above, gave the Action circuit's
verifier <!--fig:hinoki_verify_action_off_pct-->13<!--/fig-->% high and the earlier recovery
circuit's <!--fig:hinoki_verify_recovery_off_pct-->7<!--/fig-->% high.<!--/guard-->

### The opening's profile

The replay also showed what each stage follows. <!--guard:hinoki_profile_sweep:417152-->The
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

The <!--guard:hinoki_rate_knee:f9eb51-->first rate trades the proof's size against the commitment's
time. For the earlier recovery circuit a traced proof
took <!--fig:hinoki_recovery_r4_ms-->554<!--/fig--> ms
for <!--fig:hinoki_recovery_r4_kb-->79.7<!--/fig--> kbytes at
1/16, <!--fig:hinoki_recovery_r5_ms-->574<!--/fig--> ms
for <!--fig:hinoki_recovery_r5_kb-->75.7<!--/fig--> kbytes at 1/32,
and <!--fig:hinoki_recovery_r6_ms-->619<!--/fig--> ms
for <!--fig:hinoki_recovery_r6_kb-->72.5<!--/fig--> kbytes at 1/64. The product of the two was least
at 1/32, the prototype's choice then.<!--/guard--> <!--guard:hinoki_size_by_length:4adbba-->A proof
grows with the witness's length. At one profile the earlier recovery circuit's proof, whose witness
is padded to twice the Action circuit's, has <!--fig:hinoki_doubling_bytes_min-->6,600<!--/fig-->
to <!--fig:hinoki_doubling_bytes_max-->7,100<!--/fig--> bytes more of opening and arithmetic
reduction at each of the three rates. Its sum-check messages are fewer bytes, since its products
have a lower degree.<!--/guard--> The estimates above take the mean of those as a proof's growth for
each doubling.

### The product trees against the BitZ paper's code

The BitZ proof of concept, which is the paper's own implementation and what the model's BitZ rests
on, opens at a random prime of <!--fig:bitz_shape_prime_bits-->113<!--/fig--> bits and has one
product tree a column, where Hinoki has a tree for each
of <!--fig:hinoki_shape_digits-->3<!--/fig--> digits.

For <!--guard:hinoki_shape_gap:06d09a--><!--fig:hinoki_shape_bits-->$2^{23}$<!--/fig--> bits on one
thread the proof of concept's trees take <!--fig:bitz_shape_wide_ms-->20.7<!--/fig--> ms in its own
shape of <!--fig:hinoki_shape_wide_rows-->$2^{13}$<!--/fig--> rows, and the earlier recovery
circuit's took <!--fig:hinoki_shape_trees_ms-->189<!--/fig--> ms in the replay's shape
of <!--fig:hinoki_shape_own_rows-->$2^{17}$<!--/fig-->
rows: <!--fig:hinoki_shape_over_bitz_x-->9.1<!--/fig--> times.<!--/guard--> The digits account for
three of that, and the shape for the
rest. <!--guard:bitz_shape_tall:0af160-->In <!--fig:hinoki_shape_own_rows-->$2^{17}$<!--/fig--> rows
the proof of concept's trees
take <!--fig:bitz_shape_own_ms-->86.7<!--/fig--> ms, <!--fig:bitz_shape_tall_x-->4.2<!--/fig-->
times what they take in its own shape, and more than
the <!--fig:hinoki_shape_digit_ms-->63<!--/fig--> ms of one of Hinoki's
digits.<!--/guard--> <!--guard:hinoki_shape_flat:336e17-->Hinoki's trees took the same time in any
shape of up to <!--fig:hinoki_shape_flat_rows-->$2^{15}$<!--/fig-->
rows, <!--fig:hinoki_shape_digit_wide_ms-->55<!--/fig--> ms a digit
at <!--fig:hinoki_shape_wide_rows-->$2^{13}$<!--/fig-->, and longer in each taller one.<!--/guard-->
So neither is slow: the proof of concept is built for a wide grid, where Hinoki gains little.

The table gives the earlier recovery circuit by shape, with the proof of concept's
trees. <!--guard:hinoki_shape_bytes:51b4b0-->A proof grows with each halving of the rows, by nearly
the bytes of the further columns'
integers.<!--/guard--> <!--guard:hinoki_shape_knee_recovery:fd87fe-->The product of a proof's time
and its size was least at <!--fig:hinoki_shape_knee_recovery_rows-->$2^{16}$<!--/fig--> rows,
with <!--fig:hinoki_shape_own_rows-->$2^{17}$<!--/fig--> rows close behind.<!--/guard-->

<table>
<thead><tr><th>Rows</th><th>Proof</th><th>Its product trees</th><th>Proof size</th><th>Proof of concept's trees</th></tr></thead>
<tbody><!--fig:hinoki_shape_table_rows-->
<tr><td>$2^{13}$</td><td style="text-align: right">536 ms</td><td style="text-align: right">166 ms</td><td style="text-align: right">120 kbytes</td><td style="text-align: right">20.7 ms</td></tr>
<tr><td>$2^{14}$</td><td style="text-align: right">538 ms</td><td style="text-align: right">169 ms</td><td style="text-align: right">96.1 kbytes</td><td style="text-align: right">25.9 ms</td></tr>
<tr><td>$2^{15}$</td><td style="text-align: right">537 ms</td><td style="text-align: right">168 ms</td><td style="text-align: right">83.8 kbytes</td><td style="text-align: right">36.8 ms</td></tr>
<tr><td>$2^{16}$</td><td style="text-align: right">545 ms</td><td style="text-align: right">173 ms</td><td style="text-align: right">78.1 kbytes</td><td style="text-align: right">50.8 ms</td></tr>
<tr><td>$2^{17}$</td><td style="text-align: right">574 ms</td><td style="text-align: right">189 ms</td><td style="text-align: right">75.7 kbytes</td><td style="text-align: right">86.7 ms</td></tr>
<tr><td>$2^{18}$</td><td style="text-align: right">611 ms</td><td style="text-align: right">210 ms</td><td style="text-align: right">73.9 kbytes</td><td style="text-align: right">175 ms</td></tr><!--/fig--></tbody>
</table>
