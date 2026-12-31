# Hinoki's Measurements and Estimates

These tables document the workloads behind the [PCS frontier](pareto-template.html#hinoki). The
study compares opening profiles, measures the cost of masking, and estimates other circuits from the
rates of the unmasked baseline. [Regenerating the Study's
Numbers](../book/src/proof-systems/regenerating.md#hinoki) gives the inputs and patches for each
run.

## The measured circuit

The baseline IronwoodJoinSplit had one signed net value and a public anchor in two limbs. Its BLAKE3
tree had <!--fig:hinoki_tree_levels-->32<!--/fig--> levels, compared with the study
statement's <!--fig:recovery_tree_height-->27<!--/fig-->. The binary circuit checked the paths and
BLAKE2b calls. The compiled relation had <!--fig:hinoki_equations-->18,836<!--/fig--> equations
with <!--fig:hinoki_products-->33,668<!--/fig--> products,
on <!--fig:hinoki_witness_bits_m-->3.70 million<!--/fig--> witness bits, of
which <!--fig:hinoki_binary_bits_m-->1.30 million<!--/fig--> were for hashes. The witness was padded
to <!--fig:hinoki_padded_bits-->$2^{22}$<!--/fig--> bits, in a grid
of <!--fig:hinoki_rows-->$2^{16}$<!--/fig--> rows.

The baseline used rates <!--fig:hinoki_rate_first-->1/64<!--/fig-->
and <!--fig:hinoki_rate_second-->1/256<!--/fig-->
with <!--fig:hinoki_query_grinding_bits-->18<!--/fig--> bits of query grinding. The frontier groups
it with the configurations derived from BEEP at the 128-bit [hash-based
soundness](pareto-template.html#hash-based-soundness) target.

The times are medians of ten proofs after a warm-up on one thread of an Apple M4 Max. With no
masking, a proof takes <!--fig:hinoki_prove_s-->0.353<!--/fig--> s and
is <!--fig:hinoki_proof_kb-->66 kbytes<!--/fig-->, and its verifier
takes <!--fig:hinoki_verify_ms-->85.3<!--/fig--> ms. The prover allocates at
most <!--fig:hinoki_prove_peak_mb-->128<!--/fig--> Mbytes beyond what is held before a proof starts,
which is <!--fig:hinoki_held_mb-->166<!--/fig--> Mbytes and mostly the key. Synthesis of the
circuit's advice, <!--fig:hinoki_synthesis_ms-->13.7<!--/fig--> ms, is not in the prover's time; the
benchmark is patched to time the two apart, and to count the allocated bytes.

At the same profile, <!--guard:hinoki_masking_cost:2a57e3-->a proof with compact masking
takes <!--fig:hinoki_masked_prove_s-->0.386<!--/fig--> s, which
is <!--fig:hinoki_masking_time_pct-->9.5<!--/fig-->% longer, and
is <!--fig:hinoki_masked_proof_kb-->72 kbytes<!--/fig-->,
about <!--fig:hinoki_masking_bytes-->5,400<!--/fig--> bytes larger. Its verifier
takes <!--fig:hinoki_masked_verify_ms-->91.0<!--/fig--> ms.<!--/guard-->

Ten traced proofs with no masking give the stages' shares, by their
medians. <!--guard:hinoki_stages:0a2c56-->The largest share went to the opening's product trees,
which in this baseline lifted a Pallas claim into the binary field,
at <!--fig:hinoki_product_trees_pct-->26<!--/fig-->%. The commitment
is <!--fig:hinoki_commitment_pct-->9<!--/fig-->%.<!--/guard--> The two sum-checks over Pallas
are <!--fig:hinoki_sumchecks_pct-->21<!--/fig-->%, the hashes' sum-check over the binary
field <!--fig:hinoki_binary_pct-->17<!--/fig-->%, and the packing of the
witness <!--fig:hinoki_witness_stage_pct-->12<!--/fig-->%. A masked proof's stages are not timed
apart: the masked prover interleaves them.

## The opening's profiles

The study measured <!--fig:hinoki_profiles-->7<!--/fig--> opening profiles on the same circuit. It
varied the masking (none, compact, or full), the two code rates, the second fold, and the shape of
the grid. The first row of each kind is the profile with the least product of a proof's time and its
size, and the others are set against it.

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

More columns increased the proof size by <!--fig:hinoki_shape_fold_bytes-->16<!--/fig--> bytes per
integer fold sum. More rows increased the work in the product trees. The baseline built a tree for
each of <!--fig:hinoki_shape_digits-->3<!--/fig--> digits of a row's weight over Pallas. A digit has
86 bits, so that its sum over a column stays below the order of the 128-bit field's multiplicative
group. <!--guard:hinoki_profile_rows:943f70-->With compact masking the product is least at the
benchmark's own <!--fig:hinoki_rows-->$2^{16}$<!--/fig-->
rows: <!--fig:hinoki_rows_wide-->$2^{15}$<!--/fig--> rows give a
proof <!--fig:hinoki_rows_wide_bytes_pct-->27<!--/fig-->% larger,
and <!--fig:hinoki_rows_tall-->$2^{17}$<!--/fig--> rows one that
takes <!--fig:hinoki_rows_tall_time_pct-->10<!--/fig-->% longer.<!--/guard-->

### The masking by layer

Starting from the unmasked baseline, the study added masking in <!--fig:hinoki_layers-->6<!--/fig-->
steps. The <!--guard:hinoki_layers:a5bb8f-->rates, folds, grinding, and grid stayed fixed. Only the
last row includes masks at every layer.<!--/guard-->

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

The study calls the masked profile with Pallas gates and an fp64 bit sum-check the *hybrid*. Prime
fingerprints connect the integer sums to the Pallas claim. The first two rows compare separate
binary columns with a layout that includes those bits in the arithmetic opening.

<table>
<thead><tr><th>Prover and profile</th><th>Proof</th><th>Verifier</th><th>Proof size</th><th>Prover's peak</th></tr></thead>
<tbody><!--fig:hinoki_hybrid_rows-->
<tr><td>hybrid, the binary witness in its own columns</td><td style="text-align: right">272 ms</td><td style="text-align: right">70 ms</td><td style="text-align: right">63.0 kbytes</td><td style="text-align: right">61 Mbytes</td></tr>
<tr><td>hybrid, the binary witness in the arithmetic opening</td><td style="text-align: right">306 ms</td><td style="text-align: right">73 ms</td><td style="text-align: right">70.0 kbytes</td><td style="text-align: right">69 Mbytes</td></tr>
<tr><td>the record's prover, compact masking (control)</td><td style="text-align: right">349 ms</td><td style="text-align: right">78 ms</td><td style="text-align: right">71.5 kbytes</td><td style="text-align: right">70 Mbytes</td></tr>
<tr><td>the record's prover, no masking (control)</td><td style="text-align: right">321 ms</td><td style="text-align: right">75 ms</td><td style="text-align: right">66.3 kbytes</td><td style="text-align: right">138 Mbytes</td></tr><!--/fig--></tbody>
</table>

The <!--guard:hinoki_hybrid_controls:1c4e84-->last two rows repeat the baseline profiles as
controls. Proving took <!--fig:hinoki_hybrid_control_faster_min_pct-->9<!--/fig-->%
to <!--fig:hinoki_hybrid_control_faster_max_pct-->10<!--/fig-->% less time than in the first
table.<!--/guard--> With separate columns, the <!--guard:hinoki_hybrid_faster:4cd72f-->hybrid
took <!--fig:hinoki_hybrid_prove_s-->0.272<!--/fig--> s, faster than both controls
and <!--fig:hinoki_hybrid_less_pct-->30<!--/fig-->% below the original compact-masking
time.<!--/guard--> It is <!--fig:hinoki_hybrid_proof_kb-->63 kbytes<!--/fig-->, its verifier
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

The study measured both hybrid profiles and the unmasked baseline at four rates of
the first code, from <!--fig:hinoki_rates_first-->1/16<!--/fig-->
to <!--fig:hinoki_rates_last-->1/128<!--/fig-->, with the rest of the profile as the benchmark's
own. These cover the full range of the policy used for the comparison.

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
search. <!--guard:hinoki_rates_grinding:40a49f-->The baseline's time is not monotone in the
rate, because the grinding that its profile needs differs from one rate to the
next.<!--/guard--> <!--guard:hinoki_rates_plotted:ec4c04-->The hybrid at the two rates above its own
is a configuration of the family as well, shown where zero knowledge is required.<!--/guard-->

A separate run used distinct queries with explicit slacks of $2^{-14}$ and $2^{-10}$ at the two
levels. Measured <!--guard:hinoki_slack_size:f5faf2-->at three rates, that changes the proof's size
by at most <!--fig:hinoki_slack_size_pct-->1.9<!--/fig-->%.<!--/guard--> The plotted runs use the
original query settings.

The estimates below use the unmasked baseline.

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

The study counted each gate and lookup row by Halo 2 region in two circuits, the baseline
IronwoodJoinSplit and Orchard's Action. <!--guard:hinoki_census_sums:11c79d-->The
IronwoodJoinSplit's regions sum to the compiled relation's totals
exactly.<!--/guard--> <!--guard:hinoki_census_action:b70134-->The Action circuit's sum to the
relation that the [replay](#checks-made-at-earlier-revisions) proved.<!--/guard-->

The measured IronwoodJoinSplit used a chip with the [cheaper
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

The <!--guard:hinoki_binary_census:2be011-->baseline binary relation covers the two inputs'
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
at this profile. The IronwoodJoinSplit supplied all these rates. In [cross-circuit
checks](#checks-made-at-earlier-revisions), the estimate for the binary relation was the least
accurate.

## Estimating another circuit

The <!--guard:hinoki_inventory:e35ad8-->model prices an unmeasured circuit by its inventory of
gadgets, using the compiled counts from the census. Its inventory of the IronwoodJoinSplit agrees
with the census for all of the circuit's fixed-base and variable-base multiplications, its
Sinsemilla chunks, its Poseidon permutations, its BLAKE2b compressions, and its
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
<tr><td>A Bonsai Lite verifier</td><td>hashes alone</td><td style="text-align: right">6.58 million</td><td style="text-align: right">0</td><td style="text-align: right">0.944 s</td><td style="text-align: right">73 kbytes</td><td style="text-align: right">298 ms</td></tr>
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
<tr><td>A Bonsai Lite verifier</td><td>hashes alone</td><td style="text-align: right">330 ms</td><td style="text-align: right">0 ms</td><td style="text-align: right">305 ms</td><td style="text-align: right">229 ms</td><td style="text-align: right">65 ms</td><td style="text-align: right">16 ms</td><td style="text-align: right">944 ms</td></tr>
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
witness, those of the binary relation among them, because the baseline carries all of them through
the Pallas bit sum-check. For a circuit of hashes alone that is
about <!--fig:hinoki_hash_bits_share_pct-->35<!--/fig-->% of the time, spent on bits that take part
in no Pallas arithmetic, and it is the largest part.<!--/guard--> With separate columns, those bits
skip the arithmetic sum-check and row folds but still enter the commitment.

For another circuit the verifier's time is taken from [the measured circuit's
stages](#the-verifiers-stages): the opening's verification as it is, since the grid's rows set it;
the bit sum-check's replay by the padded
witness; <!--fig:hinoki_verify_product_us-->0.21<!--/fig--> μs for each product;
and <!--fig:hinoki_verify_gate_ns-->39<!--/fig--> ns for each bit of the binary relation.

An estimated proof's size is the measured one's, with a growth for each doubling of the padded
witness that was [measured at an earlier revision](#checks-made-at-earlier-revisions). A circuit of
hashes alone, such as a signature's verifier, is priced by the AND gates of its Boolean circuit,
which the model counts for every hash. <!--guard:hinoki_and_bits:247ecd-->The baseline's binary
relation takes <!--fig:hinoki_and_bits_blake3-->1.10<!--/fig--> bits for each AND gate of BLAKE3
and <!--fig:hinoki_and_bits_blake2b-->0.936<!--/fig--> for each of BLAKE2b,<!--/guard--> and their
mean is taken for any hash. <!--guard:hinoki_hash_priced:0430d9-->Such a circuit is priced where its
witness pads to <!--fig:hinoki_priced_log_min-->$2^{21}$<!--/fig-->
to <!--fig:hinoki_priced_log_max-->$2^{24}$<!--/fig--> bits, which is from half the measured length
to four times it.<!--/guard--> A longer one than the measured extrapolates the rates, by up to two
doublings, and <!--fig:hinoki_hash_apps_unpriced-->8<!--/fig--> of the page's applications of that
kind lie outside the range and have no estimate.

### Limitations

- Only one circuit supplied the rates. The [cross-circuit checks](#checks-made-at-earlier-revisions)
  used other builds.
- The cost per bit of the binary relation varied most across the runs.
- The grinding is taken as the measured profile's. It is a random search, so its time varies from
  proof to proof, and it is longer at a lower rate.
- The measured witness fills <!--fig:hinoki_fill_pct-->88<!--/fig-->% of the power of two that it
  is padded to. So the measurements do not say whether a cost follows the bits in use or the padded
  length, and a circuit just over a power of two may cost up to twice its estimate.
- The <!--guard:hinoki_trace_overhead:7dff8f-->rates are of traced proofs, whose median is
  within <!--fig:hinoki_trace_overhead_pct-->0.60<!--/fig-->% of the untraced ones'.<!--/guard-->
  They measure one thread and exclude synthesis and masking.
- The counts come from the compiler used in the study. Counts taken from this study's own
  accounting of bits and multiplications would be a further approximation.

## In the Zakura repository

A separate comparison uses a patched build of Zakura Common, at the revision that the model records.
Its baseline uses BLAKE2s-256 for the join-split's tree and for the prover's own hashes. The
[study's
patches](../book/src/proof-systems/regenerating.md#the-statements-sizes-and-times-in-the-zakura-repository)
add BLAKE3 for both as an alternative, a tree of 30 levels, join-splits of other sizes, and a least
size for the opening's layout. The tables below use that build's pad words, fold schedule, and
timing method, so their times are not to be set beside the times above.

The repository has two statements of the join-split. One is the IronwoodJoinSplit, which its
spending key authorizes. The other it calls its payment statement. That one allows either
authorization, as this study's [IronwoodJoinSplit with Bonsai Lite
auth](auth-bonsai-lite.md#the-ironwoodjoinsplit-with-bonsai-lite-auth) does. The authorization is
the spending key or a Bonsai Lite signature, chosen by a private bit, and both derivations are
computed whichever is chosen. This section calls it the statement with Bonsai Lite auth.

### What a statement occupies

The opening's layout is a power of two of packed words, of 128 bits each. The masked message
is <!--fig:zakura_pad_words-->3,072<!--/fig--> pad words and then the statement's words, and a
layout holds a statement if both fit. The table has the largest IronwoodJoinSplit that each layout
holds, with the words that it occupies and its proof's size. A proof's size varies by about half a
kbyte from run to run.

| | $2^{15}$ words | $2^{16}$ words | $2^{17}$ words |
|---|---|---|---|
| BLAKE2s, 32 levels | <!--fig:zakura_plain_blake2s_32_15-->none<!--/fig--> | <!--fig:zakura_plain_blake2s_32_16-->4×4, 56,512 words, 68.9 kbytes<!--/fig--> | <!--fig:zakura_plain_blake2s_32_17-->9×9, 120,425 words, 80.8 kbytes<!--/fig--> |
| BLAKE2s, 30 levels | <!--fig:zakura_plain_blake2s_30_15-->none<!--/fig--> | <!--fig:zakura_plain_blake2s_30_16-->4×4, 55,531 words, 68.1 kbytes<!--/fig--> | <!--fig:zakura_plain_blake2s_30_17-->9×9, 118,218 words, 80.6 kbytes<!--/fig--> |
| BLAKE3, 32 levels | <!--fig:zakura_plain_blake3_32_15-->2×2, 28,616 words, 61.9 kbytes<!--/fig--> | <!--fig:zakura_plain_blake3_32_16-->4×4, 51,915 words, 67.7 kbytes<!--/fig--> | <!--fig:zakura_plain_blake3_32_17-->10×10, 121,717 words, 81.6 kbytes<!--/fig--> |
| BLAKE3, 30 levels | <!--fig:zakura_plain_blake3_30_15-->2×2, 28,265 words, 61.2 kbytes<!--/fig--> | <!--fig:zakura_plain_blake3_30_16-->4×4, 51,211 words, 66.6 kbytes<!--/fig--> | <!--fig:zakura_plain_blake3_30_17-->10×10, 119,961 words, 80.7 kbytes<!--/fig--> |

The 2×2 with BLAKE2s is <!--fig:zakura_plain_blake2s_over-->1,220<!--/fig--> words over $2^{15}$ at
32 levels and <!--fig:zakura_plain_blake2s_30_over-->730<!--/fig--> words at 30. At 30 levels it
would fit with at most <!--fig:zakura_plain_blake2s_30_pads_to_fit-->2,342<!--/fig--> pad words. The
5×5 with BLAKE3 is <!--fig:zakura_plain_blake3_over-->1,085<!--/fig--> words over $2^{16}$ at 32
levels and <!--fig:zakura_plain_blake3_30_over-->207<!--/fig--> words at 30. A level of one path
is <!--fig:zakura_level_words_blake2s-->122.5<!--/fig--> words with BLAKE2s
and <!--fig:zakura_level_words_blake3-->87.8<!--/fig--> words with BLAKE3.

The statement with Bonsai Lite auth occupies <!--fig:zakura_auth_words-->30,860<!--/fig--> words
more than the IronwoodJoinSplit at 2 notes, with BLAKE2s and 32 levels. The next table has the
largest that each layout holds, under that statement's own opening profile.

| | $2^{16}$ words | $2^{17}$ words | $2^{18}$ words |
|---|---|---|---|
| BLAKE2s, 32 levels | <!--fig:zakura_with_blake2s_32_16-->2×2, 61,776 words, 68.2 kbytes<!--/fig--> | <!--fig:zakura_with_blake2s_32_17-->7×7, 125,697 words, 77.3 kbytes<!--/fig--> | <!--fig:zakura_with_blake2s_32_18-->17×17, 253,988 words, 90.5 kbytes<!--/fig--> |
| BLAKE2s, 30 levels | <!--fig:zakura_with_blake2s_30_16-->2×2, 61,285 words, 68.0 kbytes<!--/fig--> | <!--fig:zakura_with_blake2s_30_17-->7×7, 123,980 words, 76.6 kbytes<!--/fig--> | <!--fig:zakura_with_blake2s_30_18-->17×17, 249,819 words, 89.5 kbytes<!--/fig--> |
| BLAKE3, 32 levels | <!--fig:zakura_with_blake3_32_16-->2×2, 59,478 words, 68.0 kbytes<!--/fig--> | <!--fig:zakura_with_blake3_32_17-->7×7, 117,654 words, 76.0 kbytes<!--/fig--> | <!--fig:zakura_with_blake3_32_18-->19×19, 257,711 words, 91.7 kbytes<!--/fig--> |
| BLAKE3, 30 levels | <!--fig:zakura_with_blake3_30_16-->2×2, 59,124 words, 68.0 kbytes<!--/fig--> | <!--fig:zakura_with_blake3_30_17-->8×8, 127,872 words, 77.9 kbytes<!--/fig--> | <!--fig:zakura_with_blake3_30_18-->19×19, 254,374 words, 91.0 kbytes<!--/fig--> |

The two smaller layouts hold nearly the same sizes
throughout. <!--guard:zakura_with_two_in_16:f854b4-->For every hash and depth, the largest in
$2^{16}$ words is 2×2.<!--/guard--> <!--guard:zakura_with_seven_or_eight_in_17:215588-->In $2^{17}$
words it is 7×7, except with BLAKE3 and 30 levels, where it is 8×8.<!--/guard--> With BLAKE2s and 32
levels the 2×2 has <!--fig:zakura_with_spare-->688<!--/fig--> words to spare, and the 7×7
has <!--fig:zakura_with_7_spare-->2,303<!--/fig--> words.

### The opening's profiles

The opening's policy refuses parameters under which it would disclose more values than the mask has
pad words, less a row that it keeps in reserve. Both statements' own profiles have a first fold of
16. <!--guard:zakura_own_profiles_differ_in_second_fold:c60caf-->The second fold is 8 for the
    IronwoodJoinSplit and 16 for the statement with Bonsai Lite auth, and the two profiles are
    otherwise the same.<!--/guard--> <!--guard:zakura_other_profiles:2ec5aa-->Two other profiles
    were tried for the latter: one with a first rate of 1/128 in place of 1/64, and one with 24 bits
    of query grinding in place of 18 as
    well.<!--/guard--> <!--guard:zakura_mask_whole_domain:f7cb88-->Each of the four accepts the
    whole domain of every layout up to $2^{18}$ words.<!--/guard--> A full domain of $2^{18}$ words
    discloses <!--fig:zakura_views_18_plain-->2,952<!--/fig--> values under the IronwoodJoinSplit's
    profile and <!--fig:zakura_views_18_with-->2,164<!--/fig--> values under that of the statement
    with Bonsai Lite auth. Of the sizes that were tried, the policy did refuse
    some. <!--guard:zakura_policy_refusals_too_large:238870-->Each of those is over $2^{18}$ words
    with its pad words, and no size was accepted into a larger layout.<!--/guard-->

So the profile does not decide what a layout
holds. <!--guard:zakura_profiles_hold_the_same:2427bc-->At $2^{18}$ words the largest statement with
Bonsai Lite auth is the same under each of its three profiles, for every hash and
depth.<!--/guard--> It does change the proof's size. With BLAKE2s and 32 levels that statement's
proof is <!--fig:zakura_with_18_profile0_kb-->90.5<!--/fig--> kbytes under its own
profile, <!--fig:zakura_with_18_profile1_kb-->87.9<!--/fig--> kbytes with the first rate of 1/128,
and <!--fig:zakura_with_18_profile2_kb-->86.6<!--/fig--> kbytes with the query grinding as well.

### The times

These are on one worker. A figure is the mean of <!--fig:zakura_samples-->200<!--/fig--> proofs,
taken in <!--fig:zakura_rounds-->4<!--/fig--> rounds that interleave the variants, and a time is
synthesis and proof together. A cell has the layout that the statement lands in.

| | BLAKE2s, 32 levels | BLAKE2s, 30 levels | BLAKE3, 32 levels | BLAKE3, 30 levels |
|---|---|---|---|---|
| IronwoodJoinSplit, 2×2 | <!--fig:zakura_ms_join_split_2_blake2s_32-->302 ms in $2^{16}$<!--/fig--> | <!--fig:zakura_ms_join_split_2_blake2s_30-->304 ms in $2^{16}$<!--/fig--> | <!--fig:zakura_ms_join_split_2_blake3_32-->184 ms in $2^{15}$<!--/fig--> | <!--fig:zakura_ms_join_split_2_blake3_30-->186 ms in $2^{15}$<!--/fig--> |
| IronwoodJoinSplit, 5×5 | <!--fig:zakura_ms_join_split_5_blake2s_32-->606 ms in $2^{17}$<!--/fig--> | <!--fig:zakura_ms_join_split_5_blake2s_30-->605 ms in $2^{17}$<!--/fig--> | <!--fig:zakura_ms_join_split_5_blake3_32-->496 ms in $2^{17}$<!--/fig--> | <!--fig:zakura_ms_join_split_5_blake3_30-->493 ms in $2^{17}$<!--/fig--> |
| OrchardRecovery | <!--fig:zakura_ms_orchard_recovery_2_blake2s_32-->351 ms in $2^{16}$<!--/fig--> |  | <!--fig:zakura_ms_orchard_recovery_2_blake3_32-->272 ms in $2^{16}$<!--/fig--> |  |
| SaplingRecovery | <!--fig:zakura_ms_sapling_recovery_2_blake2s_32-->480 ms in $2^{16}$<!--/fig--> |  | <!--fig:zakura_ms_sapling_recovery_2_blake3_32-->418 ms in $2^{16}$<!--/fig--> |  |

The hash matters, and the depth does not. <!--guard:zakura_blake2s_slower:742df6-->BLAKE2s takes
longer than BLAKE3 for every statement.<!--/guard--> <!--guard:zakura_shared_layouts:8ccba4-->With
32 levels the 5×5 and the two recovery statements are in one layout with either hash, and the 2×2 is
in a larger layout with BLAKE2s.<!--/guard--> Where the layout is shared, BLAKE2s
takes <!--fig:zakura_pct_js5_32-->22<!--/fig-->% longer for the
5×5, <!--fig:zakura_pct_orchard-->29<!--/fig-->% for OrchardRecovery,
and <!--fig:zakura_pct_sapling-->15<!--/fig-->% for SaplingRecovery. For the 2×2 it
takes <!--fig:zakura_pct_js2_32-->64<!--/fig-->%
longer. <!--guard:zakura_depth_same_layout:d66220-->A tree of 30 levels leaves each statement in the
layout that it has with 32 levels.<!--/guard--> <!--guard:zakura_depth_no_difference:5d0bbd-->Its
time then changes by under 1%.<!--/guard-->

The statement with Bonsai Lite auth was timed beside the IronwoodJoinSplit of its size, with BLAKE2s
and 32 levels, in rounds of their own.

| | IronwoodJoinSplit | With Bonsai Lite auth | Longer by | Verifying | Proof |
|---|---|---|---|---|---|
| 2×2 | <!--fig:zakura_with_2_js_ms-->309<!--/fig--> ms | <!--fig:zakura_with_2_ms-->406<!--/fig--> ms | <!--fig:zakura_with_2_pct-->31<!--/fig-->% | <!--fig:zakura_with_2_js_verify-->21.0<!--/fig--> ms, then <!--fig:zakura_with_2_verify-->36.0<!--/fig--> ms | <!--fig:zakura_with_2_js_kb-->59.6<!--/fig--> kbytes, then <!--fig:zakura_with_2_kb-->68.2<!--/fig--> kbytes |
| 5×5 | <!--fig:zakura_with_5_js_ms-->612<!--/fig--> ms | <!--fig:zakura_with_5_ms-->700<!--/fig--> ms | <!--fig:zakura_with_5_pct-->14<!--/fig-->% | <!--fig:zakura_with_5_js_verify-->41.5<!--/fig--> ms, then <!--fig:zakura_with_5_verify-->54.9<!--/fig--> ms | <!--fig:zakura_with_5_js_kb-->69.8<!--/fig--> kbytes, then <!--fig:zakura_with_5_kb-->73.3<!--/fig--> kbytes |
| 7×7 | <!--fig:zakura_with_7_js_ms-->694<!--/fig--> ms | <!--fig:zakura_with_7_ms-->791<!--/fig--> ms | <!--fig:zakura_with_7_pct-->14<!--/fig-->% | <!--fig:zakura_with_7_js_verify-->54.4<!--/fig--> ms, then <!--fig:zakura_with_7_verify-->72.6<!--/fig--> ms | <!--fig:zakura_with_7_js_kb-->75.4<!--/fig--> kbytes, then <!--fig:zakura_with_7_kb-->76.6<!--/fig--> kbytes |

Bonsai Lite auth adds between <!--fig:zakura_with_added_ms_least-->88<!--/fig--> ms
and <!--fig:zakura_with_added_ms_most-->97<!--/fig--> ms at each of the three
sizes. <!--guard:zakura_with_layouts:5d9342-->The 5×5 and the 7×7 are in one layout, and the 2×2 is
in the layout below it.<!--/guard--> So the 7×7
takes <!--fig:zakura_with_7_over_5_pct-->13<!--/fig-->% longer than the 5×5, and the 5×5
takes <!--fig:zakura_with_5_over_2_pct-->72<!--/fig-->% longer than the 2×2.

### What a layout costs

A statement that is just over a layout takes the whole of the next one. To measure what that costs
by itself, each statement of 2 notes was proved at its own layout of $2^{16}$ words, and at larger
ones that the prover was made to take. These runs are with BLAKE2s and 32 levels. Each was also
proved under the other statement's opening profile, which differs in its second fold alone. A figure
here is the mean of <!--fig:zakura_layout_samples-->150<!--/fig--> proofs,
in <!--fig:zakura_layout_rounds-->3<!--/fig--> rounds.

| | Second fold | $2^{16}$ words | $2^{17}$ words | $2^{18}$ words |
|---|---|---|---|---|
| IronwoodJoinSplit | 8 | <!--fig:zakura_layout_plain_fold8_16-->296<!--/fig--> ms | <!--fig:zakura_layout_plain_fold8_17-->475<!--/fig--> ms | <!--fig:zakura_layout_plain_fold8_18-->823<!--/fig--> ms |
| IronwoodJoinSplit | 16 | <!--fig:zakura_layout_plain_fold16_16-->292<!--/fig--> ms | <!--fig:zakura_layout_plain_fold16_17-->455<!--/fig--> ms |  |
| With Bonsai Lite auth | 16 | <!--fig:zakura_layout_with_fold16_16-->414<!--/fig--> ms | <!--fig:zakura_layout_with_fold16_17-->575<!--/fig--> ms | <!--fig:zakura_layout_with_fold16_18-->900<!--/fig--> ms |
| With Bonsai Lite auth | 8 | <!--fig:zakura_layout_with_fold8_16-->423<!--/fig--> ms | <!--fig:zakura_layout_with_fold8_17-->608<!--/fig--> ms |  |

The step from $2^{16}$ to $2^{17}$ words follows the second fold, and not the statement. With a
second fold of 8 it is <!--fig:zakura_layout_step_plain_fold8-->179<!--/fig--> ms for the
IronwoodJoinSplit and <!--fig:zakura_layout_step_with_fold8-->186<!--/fig--> ms with Bonsai Lite
auth. With a second fold of 16 it is <!--fig:zakura_layout_step_plain_fold16-->163<!--/fig--> ms
and <!--fig:zakura_layout_step_with_fold16-->161<!--/fig--> ms. <!--guard:zakura_layout_follows_fold:79d436-->Each
step with a second fold of 8 is larger than each with a second fold of 16.<!--/guard-->

The cost is for each word of the layout. <!--guard:zakura_layout_per_word:6a16c3-->For each
statement under its own profile, the step from $2^{17}$ to $2^{18}$ words is within 5% of twice the
step before it.<!--/guard--> That is about <!--fig:zakura_layout_us_fold8-->2.8<!--/fig--> µs for a
word with a second fold of 8, and <!--fig:zakura_layout_us_fold16-->2.5<!--/fig--> µs with a second
fold of 16.

A larger layout also takes fewer queries, since the statement is a smaller part of it. From $2^{16}$
to $2^{17}$ words, the IronwoodJoinSplit's proof
takes <!--fig:zakura_layout_verify_pct-->11<!--/fig-->% longer to verify and
is <!--fig:zakura_layout_proof_pct-->3<!--/fig-->% smaller.

### A statement's time from its relation

The prototype compiles a statement to a relation: a witness of bits, equations over Pallas that are
sums of products, and a binary relation of gates on further bits. One of the patches prints a
statement's counts of these. The table has them for the statements that this section times with
BLAKE2s and 32 levels.

<table>
<thead><tr><th>Statement</th><th>Words</th><th>Witness bits</th><th>Bits of the binary relation</th><th>Products over Pallas</th></tr></thead>
<tbody><!--fig:zakura_relation_rows-->
<tr><td>IronwoodJoinSplit, 2×2</td><td style="text-align: right">30,916</td><td style="text-align: right">3,792,238</td><td style="text-align: right">1,578,798</td><td style="text-align: right">37,522</td></tr>
<tr><td>IronwoodJoinSplit, 5×5</td><td style="text-align: right">69,332</td><td style="text-align: right">8,686,201</td><td style="text-align: right">3,720,249</td><td style="text-align: right">84,889</td></tr>
<tr><td>IronwoodJoinSplit, 7×7</td><td style="text-align: right">94,880</td><td style="text-align: right">11,948,843</td><td style="text-align: right">5,147,883</td><td style="text-align: right">116,467</td></tr>
<tr><td>With Bonsai Lite auth, 2×2</td><td style="text-align: right">61,776</td><td style="text-align: right">7,730,356</td><td style="text-align: right">5,517,997</td><td style="text-align: right">37,534</td></tr>
<tr><td>With Bonsai Lite auth, 5×5</td><td style="text-align: right">100,352</td><td style="text-align: right">12,649,949</td><td style="text-align: right">7,659,988</td><td style="text-align: right">84,901</td></tr>
<tr><td>With Bonsai Lite auth, 7×7</td><td style="text-align: right">125,697</td><td style="text-align: right">15,886,961</td><td style="text-align: right">9,087,082</td><td style="text-align: right">116,479</td></tr>
<tr><td>OrchardRecovery</td><td style="text-align: right">34,525</td><td style="text-align: right">4,243,856</td><td style="text-align: right">2,144,430</td><td style="text-align: right">46,028</td></tr>
<tr><td>SaplingRecovery</td><td style="text-align: right">51,932</td><td style="text-align: right">6,488,678</td><td style="text-align: right">1,803,018</td><td style="text-align: right">130,478</td></tr><!--/fig--></tbody>
</table>

A proof's time follows the binary relation's bits, the products over Pallas, and the layout's words.
A least-squares fit was made of this section's <!--fig:zakura_fit_points-->20<!--/fig--> times with
BLAKE2s and 32 levels. It
is <!--fig:zakura_fit_constant_ms-->33<!--/fig--> ms, <!--fig:zakura_fit_binary_bit_ns-->28<!--/fig--> ns
for each bit of the binary relation, <!--fig:zakura_fit_product_us-->1.6<!--/fig--> µs for each
product over Pallas, and <!--fig:zakura_fit_layout_us_fold8-->2.6<!--/fig--> µs
or <!--fig:zakura_fit_layout_us_fold16-->2.5<!--/fig--> µs for each word of the layout, with a
second fold of 8 or of 16. <!--guard:zakura_time_fit_within_tolerance:a05313-->It returns each of
those times within 5%.<!--/guard--> The worst is <!--fig:zakura_fit_worst_pct-->4.2<!--/fig-->% out.
OrchardRecovery is <!--fig:zakura_fit_orchard_low_pct-->4.0<!--/fig-->% low by the fit, and
SaplingRecovery is <!--fig:zakura_fit_sapling_low_pct-->4.2<!--/fig-->% low.

The witness's bits outside the binary relation have no term of their own. In these statements they
move with the products. <!--guard:zakura_fit_other_bits_negative:42641d-->A term for them comes out
with a negative rate.<!--/guard-->

So a statement's words do not give its time. SaplingRecovery
has <!--fig:zakura_sapling_products_x-->3.5<!--/fig--> times the products of the 2×2
IronwoodJoinSplit. Bonsai Lite auth is the other case: at 2 notes it
adds <!--fig:zakura_auth_binary_bits-->3.94 million<!--/fig--> bits to the binary relation
and <!--fig:zakura_auth_products-->12<!--/fig--> products.

A join-split's counts grow evenly with its
notes. <!--guard:zakura_join_split_counts_linear:d1b210-->For either kind, the products and the
binary relation's bits at 7 notes are within 0.1% of the line through those at 2 and at 5
notes.<!--/guard--> So the fit prices the sizes between the ones that were timed, each at the layout
that it lands in:

| | 3×3 | 4×4 | 6×6 |
|---|---|---|---|
| IronwoodJoinSplit | <!--fig:zakura_estimate_plain_3-->353 ms in $2^{16}$<!--/fig--> | <!--fig:zakura_estimate_plain_4-->398 ms in $2^{16}$<!--/fig--> | <!--fig:zakura_estimate_plain_6-->659 ms in $2^{17}$<!--/fig--> |
| With Bonsai Lite auth | <!--fig:zakura_estimate_with_3-->616 ms in $2^{17}$<!--/fig--> | <!--fig:zakura_estimate_with_4-->661 ms in $2^{17}$<!--/fig--> | <!--fig:zakura_estimate_with_6-->751 ms in $2^{17}$<!--/fig--> |

These are estimates, where the tables above are measurements. The fit is of one hash, one depth, one
worker, and these two opening profiles. A statement that is not built has no counts, so it is not
priced here. The [rates](#rates) and the [estimates of other circuits](#estimating-another-circuit)
earlier on this page are of an earlier revision of the prototype, and are not to be set beside
these.

### What a gadget adds to a relation

Another of the patches makes the prototype's compiler count what each region of a circuit adds to
its relation. [`estimates/zakura-census.tsv`](estimates/zakura-census.tsv) has that count for the
same statements. A gate is counted in the region that it is in, and a statement's rows sum to its
relation's counts. The binary relation's bits are not divided by hash call.

These are the gadgets of the Pallas side, from the regions of the 2×2 IronwoodJoinSplit:

| Gadget | Products over Pallas | Witness bits |
|---|---:|---:|
| A fixed-base multiplication | <!--fig:zakura_fixed_base_products-->1,755<!--/fig--> | <!--fig:zakura_fixed_base_bits-->65,029<!--/fig--> |
| A variable-base multiplication | <!--fig:zakura_variable_base_products-->6,007<!--/fig--> | <!--fig:zakura_variable_base_bits-->226,132<!--/fig--> |
| A Sinsemilla chunk | <!--fig:zakura_chunk_products-->8.6<!--/fig--> | <!--fig:zakura_chunk_bits-->1,677<!--/fig--> |
| A Poseidon permutation | <!--fig:zakura_poseidon_products-->1,586<!--/fig--> | <!--fig:zakura_poseidon_bits-->34,552<!--/fig--> |

A fixed-base multiplication is <!--fig:zakura_windows-->64<!--/fig--> windows of four bits. A
window's selection is <!--fig:zakura_window_products-->22<!--/fig--> products, an incomplete
addition between two windows is <!--fig:zakura_incomplete_products-->4<!--/fig-->, and the complete
addition of the last
is <!--fig:zakura_complete_products-->102<!--/fig-->. <!--guard:zakura_fixed_base_under_a_third:d29995-->So
a fixed-base multiplication takes under a third of a variable-base one's products.<!--/guard--> The
ratio is <!--fig:zakura_fixed_base_fewer_x-->3.4<!--/fig-->. By the fit's rate for a product, a
fixed-base multiplication is about <!--fig:zakura_fixed_base_ms-->2.7<!--/fig--> ms of a proof, and
a variable-base one about <!--fig:zakura_variable_base_ms-->9.4<!--/fig--> ms. The fit prices every
product alike, whatever its degree, so those times are less sure than the counts.

These are the gadgets that the model counts. <!--guard:zakura_inventory_is_the_census:37d9c5-->The
model's inventory of an IronwoodJoinSplit has these gadgets as the census has their regions, at 2,
5, and 7 notes, with Bonsai Lite auth and without.<!--/guard--> The four kinds
are <!--fig:zakura_gadgets_share_pct-->94<!--/fig-->% of the 2×2's products.

SaplingRecovery is of another kind. It holds Jubjub's field on limbs,
and <!--fig:zakura_sapling_jubjub_share_pct-->99.8<!--/fig-->% of its products are in that
arithmetic. They are <!--fig:zakura_sapling_congruences-->6,238<!--/fig--> congruences
at <!--fig:zakura_sapling_congruence_products-->13.6<!--/fig--> products each,
and <!--fig:zakura_sapling_selections-->582<!--/fig--> selections of a point
at <!--fig:zakura_sapling_selection_products-->78<!--/fig--> products each.

## Checks made at earlier revisions

The study checked its estimates against two archived benchmarks. The first used an IronwoodJoinSplit
with complete additions throughout and no masking. <!--guard:hinoki_earlier_slower:2f4021-->Its
witness was <!--fig:hinoki_earlier_witness_bits_m-->8.23 million<!--/fig--> bits
with <!--fig:hinoki_earlier_products-->72,691<!--/fig--> products, and a proof
took <!--fig:hinoki_earlier_prove_s-->0.594<!--/fig--> s. The unmasked baseline
took <!--fig:hinoki_earlier_less_time_pct-->41<!--/fig-->% less.<!--/guard--> It
was <!--fig:hinoki_earlier_proof_kb-->75 kbytes<!--/fig-->, and its verifier
took <!--fig:hinoki_earlier_verify_ms-->130<!--/fig--> ms. The second benchmark replayed two
circuits, an Action and an earlier recovery circuit. The Action
has <!--fig:hinoki_replay_action_bits_m-->4.16 million<!--/fig--> witness
bits, <!--fig:hinoki_replay_action_products-->44,613<!--/fig--> products, and no binary relation.
Here the measured circuit is the IronwoodJoinSplit with complete additions. The estimates use its
rates.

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
at 1/32, the rate used in the replay.<!--/guard--> <!--guard:hinoki_size_by_length:4adbba-->A proof
grows with the witness's length. At one profile the earlier recovery circuit's proof, whose witness
is padded to twice the Action circuit's, has <!--fig:hinoki_doubling_bytes_min-->6,600<!--/fig-->
to <!--fig:hinoki_doubling_bytes_max-->7,100<!--/fig--> bytes more of opening and arithmetic
reduction at each of the three rates. Its sum-check messages are fewer bytes, since its products
have a lower degree.<!--/guard--> The estimates above take the mean of those as a proof's growth for
each doubling.

### The product trees against the BitZ paper's code

The BitZ proof of concept, which is the paper's own implementation and what the model's BitZ rests
on, opens at a random prime of <!--fig:bitz_shape_prime_bits-->113<!--/fig--> bits and has one
product tree per column. The replay used a separate tree for each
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
the <!--fig:hinoki_shape_digit_ms-->63<!--/fig--> ms of one digit in the
replay.<!--/guard--> <!--guard:hinoki_shape_flat:336e17-->The replay's trees took the same time in
any shape of up to <!--fig:hinoki_shape_flat_rows-->$2^{15}$<!--/fig-->
rows, <!--fig:hinoki_shape_digit_wide_ms-->55<!--/fig--> ms a digit
at <!--fig:hinoki_shape_wide_rows-->$2^{13}$<!--/fig-->, and longer in each taller one.<!--/guard-->
A wider grid saved more time in the proof of concept than in the replay.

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
