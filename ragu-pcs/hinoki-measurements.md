# Hinoki's Measurements and Estimates

This page has the study's own measurements of Hinoki, on the application statements in Zakura
Common. It has what each statement occupies, its time on one worker, and an estimate of a proof's
time from its relation.

The measurements use a patched build of Zakura Common, at the revision that the model records. Its
baseline uses BLAKE2s-256 for the join-split's tree and for the prover's own hashes. The study's
patches add BLAKE3 for both as an alternative, a tree of 30 levels, join-splits of other sizes, and
a least size for the opening's layout. [Regenerating the Study's
Numbers](../book/src/proof-systems/regenerating.md#the-statements-sizes-and-times-in-the-zakura-repository)
describes them, and has the recipe for every figure here.

The repository has two statements of the join-split. One is the IronwoodJoinSplit, which its
spending key authorizes. The other it calls its payment statement. That one allows either
authorization, as this study's [IronwoodJoinSplit with Bonsai Lite
auth](auth-bonsai-lite.md#the-ironwoodjoinsplit-with-bonsai-lite-auth) does. The authorization is
the spending key or a Bonsai Lite signature, chosen by a private bit, and both derivations are
computed whichever is chosen. This page calls it the statement with Bonsai Lite auth. The
protocol's page on [application circuits](../book/src/proof-systems/hinoki/protocol/performance.md)
has the gadgets that these statements use, and the benchmark of the payment statement that Hinoki's
own document reports. That benchmark's machine and number of workers are not this page's, so its
times are not to be set beside these.

## What a statement occupies

The opening's layout is the [commitment domain](../book/src/proof-systems/hinoki/protocol/sizes.md)
of the protocol's pages: a power of two of packed words, of 128 bits each. The masked message
is <!--fig:zakura_pad_words-->3,072<!--/fig--> pad words and then the statement's words, and a
layout holds a statement if both fit. The table has the largest IronwoodJoinSplit that each layout
holds, with the words that it occupies and its proof's size. A proof's size varies by about half a
kbyte from run to run. The protocol's page also has the parameters of the keys that Hinoki's own
document lists. Its figures are of that document's revision, and this page's are of the model's.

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

## The opening's profiles

The opening's policy refuses parameters under which it would disclose more values than the
[mask](../book/src/proof-systems/hinoki/protocol/zero-knowledge.md) has pad words, less a row that
it keeps in reserve. Both statements' own profiles fold by 16
first. <!--guard:zakura_own_profiles_differ_in_second_fold:c60caf-->The second fold is 8 for the
IronwoodJoinSplit and 16 for the statement with Bonsai Lite auth, and the two profiles are otherwise
the same.<!--/guard--> <!--guard:zakura_other_profiles:2ec5aa-->Two other profiles were tried for
the latter: one with a first rate of 1/128 in place of 1/64, and one with 24 bits of query grinding
in place of 18 as well.<!--/guard--> <!--guard:zakura_mask_whole_domain:f7cb88-->Each of the four
accepts the whole domain of every layout up to $2^{18}$ words.<!--/guard--> A full domain of
$2^{18}$ words discloses <!--fig:zakura_views_18_plain-->2,952<!--/fig--> values under the
IronwoodJoinSplit's profile and <!--fig:zakura_views_18_with-->2,164<!--/fig--> values under that of
the statement with Bonsai Lite auth. Of the sizes that were tried, the policy did refuse
some. <!--guard:zakura_policy_refusals_too_large:238870-->Each of those is over $2^{18}$ words with
its pad words, and no size was accepted into a larger layout.<!--/guard-->

So the profile does not decide what a layout
holds. <!--guard:zakura_profiles_hold_the_same:2427bc-->At $2^{18}$ words the largest statement with
Bonsai Lite auth is the same under each of its three profiles, for every hash and
depth.<!--/guard--> It does change the proof's size. With BLAKE2s and 32 levels that statement's
proof is <!--fig:zakura_with_18_profile0_kb-->90.5<!--/fig--> kbytes under its own
profile, <!--fig:zakura_with_18_profile1_kb-->87.9<!--/fig--> kbytes with the first rate of 1/128,
and <!--fig:zakura_with_18_profile2_kb-->86.6<!--/fig--> kbytes with the query grinding as well.

## The times

These are on one worker of an Apple M4 Max. A figure is the mean
of <!--fig:zakura_samples-->200<!--/fig--> proofs, taken in <!--fig:zakura_rounds-->4<!--/fig-->
rounds that interleave the variants, and a time is synthesis and proof together. A cell has the
layout that the statement lands in.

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

Synthesis was timed apart, in runs of their own with the prover's trace on. A figure is the mean
of <!--fig:zakura_synthesis_samples-->100<!--/fig--> proofs,
in <!--fig:zakura_synthesis_rounds-->2<!--/fig--> rounds.

| | 2×2 | 5×5 | 7×7 |
|---|---|---|---|
| IronwoodJoinSplit | <!--fig:zakura_synthesis_ironwood_joinsplit-->4.69<!--/fig--> ms | <!--fig:zakura_synthesis_ironwood_joinsplit_5x5-->10.5<!--/fig--> ms | <!--fig:zakura_synthesis_ironwood_joinsplit_7x7-->13.9<!--/fig--> ms |
| With Bonsai Lite auth | <!--fig:zakura_synthesis_ijs_with_bonsai_lite-->4.92<!--/fig--> ms | <!--fig:zakura_synthesis_ijs_with_bonsai_lite_5x5-->10.6<!--/fig--> ms | <!--fig:zakura_synthesis_ijs_with_bonsai_lite_7x7-->15.5<!--/fig--> ms |

OrchardRecovery's synthesis is <!--fig:zakura_synthesis_orchard_recovery-->3.79<!--/fig--> ms, and
SaplingRecovery's is <!--fig:zakura_synthesis_sapling_recovery-->89.9<!--/fig--> ms. That
is <!--fig:zakura_synthesis_sapling_pct-->19<!--/fig-->% of SaplingRecovery's
time. <!--guard:zakura_synthesis_small:8bd475-->For every other statement it is under
3%.<!--/guard--> <!--guard:zakura_trace_agrees:59db86-->A traced proof's time, with its synthesis,
is within 4% of the untraced one's for each statement.<!--/guard--> The [frontier
page](pareto-template.html#hinoki) plots each of these statements at its time without synthesis, as
it does for every family, and its popup gives the synthesis.

## What a layout costs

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

## A statement's time from its relation

Hinoki compiles a statement to a [relation](hinoki-arithmetization.md): a witness of bits, equations
over Pallas that are sums of products, and a binary relation of gates on further bits. One of the
patches prints a statement's counts of these. The table has them for the statements that this
page times with BLAKE2s and 32 levels.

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
A least-squares fit was made of this page's <!--fig:zakura_fit_points-->20<!--/fig--> times with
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
priced here. The frontier page's [estimates of other circuits](pareto-template.html#hinoki) are from
the rates of an earlier build, and are not to be set beside these.

## What a gadget adds to a relation

Another of the patches makes Hinoki's compiler count what each region of a circuit adds to its
relation. [`estimates/zakura-census.tsv`](estimates/zakura-census.tsv) has that count for the same
statements. A gate is counted in the region that it is in, and a statement's rows sum to its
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
