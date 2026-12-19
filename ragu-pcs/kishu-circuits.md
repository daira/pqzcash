# Writing Kishu circuits

[Kishu's Arithmetization](kishu-arithmetization.md) defines what a node's circuit is written over: a
witness of bits and tribits, and constraints of degree two over them. This page is about
expressing a computation in that arithmetization, and what it costs.

Nothing on this page is part of Kishu as a proof system. How a value is held in digits, how a hash
is laid out, and how arithmetic in a field larger than Kishu's own is checked are techniques, and a
circuit's writer may use others. The page describes the ones that the study's circuits use and that
its model prices. Every figure is the model's
([Regenerating the Study's Numbers](REGENERATING.md)).

## What the writer pays

As a rule of thumb, <!--guard:digit_cost_rule:d938f7-->costs are counted in doodads, a unit of a
little under two word multiplications on the prover. A bit costs <!--fig:bit_doodads-->13<!--/fig-->
doodads and a tribit <!--fig:tribit_doodads-->19<!--/fig-->, all in: about three to
commit the digit, about five to build it, and the rest for its range check. With zero knowledge a
digit costs one doodad more. A product
term of a constraint costs <!--fig:doodads_per_term-->15<!--/fig--> doodads, which covers its
coefficients.<!--/guard--> Where a constraint's linear combinations are very large, its terms are
counted at <!--fig:doodads_per_wide_term-->11<!--/fig--> doodads and its
nonzero coefficients at one doodad each. [A rough cost
model](kishu-made-of.md#a-rough-cost-model) has the costs that the rule approximates, with those of
a step and of the merge.

A transaction also pays once for the opening that makes its proof succinct, and with zero knowledge
for its mask, at the length of its steps and whatever they
hold. <!--guard:once_rule:2deb72-->Without zero knowledge that is
about <!--fig:once_doodads_base-->200 million<!--/fig--> doodads at a step of $2^{21}$ digits,
and <!--fig:once_doodads_doubling-->72 million<!--/fig--> more for each doubling of the step. With
zero knowledge it is <!--fig:once_zk_doodads_digit-->38<!--/fig--> doodads for each digit of the
step's length, <!--fig:doodads_per_mask_digit-->30<!--/fig--> of them the mask, plus
about <!--fig:once_zk_doodads_base-->340 million<!--/fig--> at $2^{21}$ digits
and <!--fig:once_zk_doodads_doubling-->38 million<!--/fig--> more for each doubling. A step of one
and a half times a power of two counts as ~<!--fig:once_half_step-->0.58<!--/fig--> of a doubling
(<!--fig:once_half_step_doodads-->42 million<!--/fig--> without
zk, <!--fig:once_zk_half_step_doodads-->22 million<!--/fig--> with). A transaction of more than one
step pays a merge in each step after the first:
about <!--fig:merge_first_rule_doodads-->24 million<!--/fig--> doodads in the second step, and in
each later one about <!--fig:merge_rule_doodads-->52 million<!--/fig-->
and <!--fig:merge_in_use_doodads-->11<!--/fig--> for each digit in use in the step that it
merges.<!--/guard--> A transaction without proof-carrying data is one step, long enough for all its
circuits, and pays no merge. The table under [Filling a step](#filling-a-step) has the costs that
these approximate: to within an eighth, and to within 3% for what is paid once with zero knowledge.
The rule is for a range check by sum-check, which every step with zero knowledge uses; [The
Booleanity projection](kishu-made-of.md#the-booleanity-projection) says why the other form is left
out.

At the frontier page's rate of <!--fig:word_mults_per_s_billions-->3<!--/fig--> billion word
multiplications a second on one core, a doodad is about <!--fig:doodad_ns-->0.64<!--/fig--> ns, so a
million doodads are about <!--fig:million_doodads_ms-->0.64<!--/fig--> ms of single-core work for
the prover. Proving should scale very well across multiple cores, but Kishu is not yet implemented
and so this has not been demonstrated.

A nonzero coefficient costs less when it is small, as are the powers of two that assemble a word
from its digits. A sum-check could take higher degrees at a cost per degree, but the model charges
degree two. Fusing Keccak's steps into cubic constraints was found not to pay; a term of higher
degree costs an intermediate witness value instead.

## Choosing a digit's width

A digit's width is the writer's choice, position by position. A value that is a factor of a product
needs the width the product needs: a bit, in the hashes. A value that enters constraints only
through linear combinations is written in tribits. That is any integer word: a limb, a quotient, a
carry, an amount, or an element of $\mathbb{F}_q$. Bits take the remainder if the width is not a
multiple of three. The commitment, the fold, and the mask cost the same per digit at either width.

[The range check](kishu-made-of.md#the-range-check) is what makes a wider digit cost more, and a
wider digit is still the cheaper way to hold a value. By the rule of thumb, three bits
cost <!--fig:three_bits_doodads-->39<!--/fig--> doodads, and a tribit that holds them
costs <!--fig:tribit_doodads-->19<!--/fig-->. With zero knowledge that
is <!--fig:three_bits_doodads_zk-->42<!--/fig-->
against <!--fig:tribit_doodads_zk-->20<!--/fig-->.

A wider digit also helps zero knowledge indirectly, in a way that the rule's figures for a digit do
not show. What a transaction pays once follows the step's length in digits, and three bits are three
digits where a tribit is one. If circuits have fewer digits in general, a shorter step holds them
without more merges, and the mask and the opening shrink with the
step. <!--guard:mask_digit_over_own:69f280-->Where the step's length follows the circuits' digits,
that is up to <!--fig:once_zk_doodads_digit-->38<!--/fig--> doodads for each digit saved, which is
more than any digit's own cost.<!--/guard-->

## Words and integer arithmetic

A word of $\ell < 64$ bits is a linear combination of its digits, which costs nothing to form. Bit
vectors of any fixed length can be represented directly, as can elements of $\mathbb{F}_q$
(non-canonically, in <!--fig:fp64_digits-->22<!--/fig--> digits). A range check is free: a value
held in digits of $\ell$ bits in all is below $2^\ell$ by construction.

Since a word is a linear combination in certified digits, a relation holds over the integers
whenever it holds in $\mathbb{F}_q$, provided that its two sides, as integers, both lie in a range
no larger than $q$, so that they cannot differ by a multiple of $q$. That is how integer arithmetic
is written. Adding a value in $\{ 0\,..\,u \}$ to one in $\{ 0\,..\,v \}$ is safe whenever
$u + v < q$, for example. A 32-bit addition is $a + b = s + 2^{32} c$ with the sum and the carry
committed, and a comparison is a subtraction's carry. A multiplication of two words costs one
product term; a constant costs by its nonzeros.

## Bit operations

Bit operations are a term each: XOR is $z = x + y - 2xy$ and AND is $z = xy$; rotations and shifts
are wiring and cost nothing. A result needs committing only where it is a factor of a later product.
A result used linearly, as an addend or as a hash's output, stays an expression inside the
constraint that uses it. In a chain of XORs every other word is committed. A committed word is
then the XOR of three bits a bit, $z = x \oplus y \oplus w$, and one term certifies it: with
$S = x + y + w$, the product $(S - z)(S - z - 2)$ is zero. Since $z$ is a bit, $S - z$ is then 0 or
2, so $z$ is the parity of $S$. The same term certifies a committed majority $m$ of three bits:
$(S - 2m)(S - 2m - 1)$ is zero. Such a term has eight coefficients, which the doodad count takes
one by one. A third XOR in a chain would need degree three.
Bitwise operations keep bits: tribits have no degree-two XOR.

## Costs

The costs of the operations above and of the higher-level ones built from them, by the rule of thumb
of [Kishu's cost model](kishu-made-of.md#a-rough-cost-model), each to a whole doodad. A digit is one
committed bit or tribit. A term is one product term of a
constraint. <!--guard:costs_table_order:1403db-->The rows are in increasing order of doodads without
zero knowledge.<!--/guard--> The last column is a circuit's own cost with zero knowledge, in
whichever step it sits. What a transaction pays once, its opening and its mask, is not in it: the
rule of thumb under [What the writer pays](#what-the-writer-pays) gives that. The sections after the
table say how the higher-level counts are obtained.

| What | Digits | Terms | Doodads | With zk,<br>less what is<br>paid once |
|---|:---:|:---:|---:|---:|
| a multiplication in $\mathbb{F}_q$, its result committed | <!--fig:fp64_digits-->22<!--/fig--> | 1 | <!--fig:fp64_mult_doodads-->427<!--/fig--> | <!--fig:fp64_mult_doodads_zk-->449<!--/fig--> |
| a 32-bit addition | 33 | 1 | <!--fig:add32_doodads-->444<!--/fig--> | <!--fig:add32_doodads_zk-->477<!--/fig--> |
| a 32-bit addition of three addends | 34 | 1 | <!--fig:add32_three_doodads-->457<!--/fig--> | <!--fig:add32_three_doodads_zk-->491<!--/fig--> |
| an XOR of two 32-bit words, uncommitted | 0 | 32, inside the constraint that consumes it | <!--fig:xor32_uncommitted_doodads-->480<!--/fig--> | <!--fig:xor32_uncommitted_doodads_zk-->480<!--/fig--> |
| an XOR of two 32-bit words, committed | 32 | 32 | <!--fig:xor32_committed_doodads-->896<!--/fig--> | <!--fig:xor32_committed_doodads_zk-->928<!--/fig--> |
| an XOR of three 32-bit words, committed, as a chain of two XORs ends in | 32 | 32 | <!--fig:xor32_committed_chain_doodads-->1,024<!--/fig--> | <!--fig:xor32_committed_chain_doodads_zk-->1,056<!--/fig--> |
| a Pasta value, as tribits | <!--fig:value_digits-->85<!--/fig--> | | <!--fig:value_doodads-->1,615<!--/fig--> | <!--fig:value_doodads_zk-->1,700<!--/fig--> |
| a Pasta multiplication by the fingerprint route | <!--fig:mult_fingerprint_digits-->85<!--/fig--> | <!--fig:fingerprint_instances-->4<!--/fig--> | <!--fig:mult_fingerprint_doodads-->1,675<!--/fig--> | <!--fig:mult_fingerprint_doodads_zk-->1,760<!--/fig--> |
| a Pasta multiplication by the limb route | <!--fig:mult_limbs_digits-->374<!--/fig--> | <!--fig:mult_limbs_terms-->98<!--/fig--> | <!--fig:mult_limbs_doodads-->8,474<!--/fig--> | <!--fig:mult_limbs_doodads_zk-->8,848<!--/fig--> |
| a Sinsemilla chunk | <!--fig:sinsemilla_chunk_digits-->222<!--/fig--> | <!--fig:sinsemilla_chunk_terms-->610<!--/fig--> | <!--fig:sinsemilla_chunk_doodads-->29,436<!--/fig--> | <!--fig:sinsemilla_chunk_doodads_zk-->29,658<!--/fig--> |
| a Poseidon permutation over $\mathbb{F}_q$ | <!--fig:fp64_poseidon_mults-->276<!--/fig--> × <!--fig:fp64_digits-->22<!--/fig--> | <!--fig:fp64_poseidon_mults-->276<!--/fig--> | <!--fig:poseidon_fp64_doodads-->117,852<!--/fig--> | <!--fig:poseidon_fp64_doodads_zk-->123,924<!--/fig--> |
| a BLAKE3 compression | <!--fig:blake3_bits-->11,344<!--/fig--> | <!--fig:blake3_piop_terms-->7,536<!--/fig--> | <!--fig:blake3_doodads-->274,848<!--/fig--> | <!--fig:blake3_doodads_zk-->286,192<!--/fig--> |
| a BLAKE2s compression | <!--fig:blake2s_bits-->16,096<!--/fig--> | <!--fig:blake2s_piop_terms-->10,656<!--/fig--> | <!--fig:blake2s_doodads-->390,592<!--/fig--> | <!--fig:blake2s_doodads_zk-->406,688<!--/fig--> |
| a SHA-256 compression | <!--fig:sha256_bits-->15,160<!--/fig--> | <!--fig:sha256_piop_terms-->13,364<!--/fig--> | <!--fig:sha256_doodads-->435,448<!--/fig--> | <!--fig:sha256_doodads_zk-->450,608<!--/fig--> |
| a BLAKE2b-384 compression that ends a message | <!--fig:blake2b_384_bits_kishu-->38,400<!--/fig--> | <!--fig:blake2b_384_piop_terms-->25,344<!--/fig--> | <!--fig:blake2b_384_doodads-->930,048<!--/fig--> | <!--fig:blake2b_384_doodads_zk-->968,448<!--/fig--> |
| a BLAKE2b compression with all eight words output, as BLAKE2b-512's | <!--fig:blake2b_bits_kishu-->38,528<!--/fig--> | <!--fig:blake2b_piop_terms-->25,472<!--/fig--> | <!--fig:blake2b_doodads-->934,144<!--/fig--> | <!--fig:blake2b_doodads_zk-->972,672<!--/fig--> |
| a SHA-512 compression | <!--fig:sha512_bits-->38,608<!--/fig--> | <!--fig:sha512_piop_terms-->33,928<!--/fig--> | <!--fig:sha512_doodads-->1,107,696<!--/fig--> | <!--fig:sha512_doodads_zk-->1,146,304<!--/fig--> |
| a Keccak-f[1600] permutation, as in SHA-3 | <!--fig:keccak_bits-->92,160<!--/fig--> | <!--fig:keccak_piop_terms-->122,880<!--/fig--> | <!--fig:keccak_doodads-->3,264,000<!--/fig--> | <!--fig:keccak_doodads_zk-->3,356,160<!--/fig--> |
| the recovery circuit by the fingerprint route | <!--fig:app_recovery_kishu_fingerprint-->0.83 million<!--/fig--> | | <!--fig:app_recovery_kishu_fingerprint_doodads-->23.7 million<!--/fig--> | <!--fig:app_recovery_kishu_fingerprint_doodads_zk-->24.5 million<!--/fig--> |
| the recovery circuit by the limb route | <!--fig:app_recovery_kishu_limbs-->1.9 million<!--/fig--> | | <!--fig:app_recovery_kishu_limbs_doodads-->48.3 million<!--/fig--> | <!--fig:app_recovery_kishu_limbs_doodads_zk-->50.2 million<!--/fig--> |

So the circuits that suit Kishu are the hash-heavy ones.

## Filling a step

A step is one committed witness of a chosen length in digits, with one evaluation claim, since the
constraints are a sum-check over the whole table. The frontier page's configurations are at lengths
from <!--fig:kishu_fp64_conventional_min_step-->$1.5 \times 2^{20}$<!--/fig-->
to <!--fig:kishu_max_step-->$1.875 \times 2^{25}$<!--/fig--> digits. A transaction's first step
holds the application alone. In each later step the merge's digits take the first part, and the
application's nodes fill the rest, as many as fit, as the [Zoodles](zoodles.md) page's packing
shows. Zero knowledge asks nothing of the circuit's writer: the scheme hides the witness, and no
randomizer or blinding wire is needed.

Four costs follow a step's length and not the circuits in it: the opening that makes a transaction's
proof succinct, the zk mask, the merge, and the fingerprint route's column sums. The table gives the
model's costs for them in doodads, with BLAKE3 as the merge's hash, for the step lengths that are a
power of two or one and a half times one. A length between two of the table's can be interpolated. A
dash marks a length that has no configuration.

<table>
<thead>
<tr><th rowspan="2">Step length,<br>digits</th><th colspan="2">Once a transaction,<br>doodads</th><th colspan="2">Merge of a first step,<br>doodads</th><th colspan="2">Any other merge,<br>doodads</th><th colspan="3">Fingerprint route</th></tr>
<tr><th>without zk</th><th>with zk</th><th>without zk</th><th>with zk</th><th>without zk</th><th>with zk</th><th>digits</th><th>doodads</th><th>with zk, less what is paid once</th></tr>
</thead>
<tbody><!--fig:step_costs_rows-->
<tr><td style="text-align: center">$1.5 \times 2^{20}$</td><td style="text-align: right">186,541,586</td><td style="text-align: right">–</td><td style="text-align: right">22,608,061</td><td style="text-align: right">–</td><td style="text-align: right">48,250,014</td><td style="text-align: right">–</td><td style="text-align: right">1,423,495</td><td style="text-align: right">26,720,200</td><td style="text-align: right">–</td></tr>
<tr><td style="text-align: center">$2^{21}$</td><td style="text-align: right">186,903,752</td><td style="text-align: right">416,906,221</td><td style="text-align: right">22,608,061</td><td style="text-align: right">23,859,830</td><td style="text-align: right">48,250,014</td><td style="text-align: right">51,563,896</td><td style="text-align: right">1,558,223</td><td style="text-align: right">29,159,977</td><td style="text-align: right">30,962,372</td></tr>
<tr><td style="text-align: center">$1.5 \times 2^{21}$</td><td style="text-align: right">247,225,726</td><td style="text-align: right">482,050,999</td><td style="text-align: right">23,027,605</td><td style="text-align: right">24,305,729</td><td style="text-align: right">48,931,005</td><td style="text-align: right">52,271,241</td><td style="text-align: right">1,801,471</td><td style="text-align: right">34,201,689</td><td style="text-align: right">36,285,448</td></tr>
<tr><td style="text-align: center">$2^{22}$</td><td style="text-align: right">306,241,071</td><td style="text-align: right">546,786,587</td><td style="text-align: right">23,027,605</td><td style="text-align: right">24,305,729</td><td style="text-align: right">48,931,005</td><td style="text-align: right">52,271,241</td><td style="text-align: right">2,026,311</td><td style="text-align: right">38,996,770</td><td style="text-align: right">41,340,600</td></tr>
<tr><td style="text-align: center">$1.5 \times 2^{22}$</td><td style="text-align: right">320,245,784</td><td style="text-align: right">643,669,003</td><td style="text-align: right">23,447,149</td><td style="text-align: right">24,751,627</td><td style="text-align: right">49,611,995</td><td style="text-align: right">52,978,585</td><td style="text-align: right">2,494,839</td><td style="text-align: right">48,842,945</td><td style="text-align: right">51,728,722</td></tr>
<tr><td style="text-align: center">$2^{23}$</td><td style="text-align: right">334,305,139</td><td style="text-align: right">740,431,232</td><td style="text-align: right">23,447,149</td><td style="text-align: right">24,751,627</td><td style="text-align: right">49,611,995</td><td style="text-align: right">52,978,585</td><td style="text-align: right">2,764,735</td><td style="text-align: right">53,731,885</td><td style="text-align: right">56,929,850</td></tr>
<tr><td style="text-align: center">$1.5 \times 2^{23}$</td><td style="text-align: right">371,233,767</td><td style="text-align: right">914,482,938</td><td style="text-align: right">23,866,693</td><td style="text-align: right">25,197,526</td><td style="text-align: right">50,292,986</td><td style="text-align: right">53,685,930</td><td style="text-align: right">3,233,263</td><td style="text-align: right">63,578,060</td><td style="text-align: right">67,317,971</td></tr>
<tr><td style="text-align: center">$2^{24}$</td><td style="text-align: right">408,089,058</td><td style="text-align: right">1,088,512,361</td><td style="text-align: right">24,191,126</td><td style="text-align: right">25,197,526</td><td style="text-align: right">50,720,728</td><td style="text-align: right">53,685,930</td><td style="text-align: right">3,683,383</td><td style="text-align: right">74,216,251</td><td style="text-align: right">77,438,168</td></tr>
<tr><td style="text-align: center">$1.5 \times 2^{24}$</td><td style="text-align: right">458,005,296</td><td style="text-align: right">1,444,391,148</td><td style="text-align: right">24,617,095</td><td style="text-align: right">25,643,424</td><td style="text-align: right">51,408,143</td><td style="text-align: right">54,393,275</td><td style="text-align: right">4,602,471</td><td style="text-align: right">93,930,521</td><td style="text-align: right">97,956,379</td></tr>
<tr><td style="text-align: center">$2^{25}$</td><td style="text-align: right">507,863,657</td><td style="text-align: right">1,790,210,602</td><td style="text-align: right">24,617,095</td><td style="text-align: right">25,643,424</td><td style="text-align: right">51,408,143</td><td style="text-align: right">54,393,275</td><td style="text-align: right">5,142,703</td><td style="text-align: right">103,870,119</td><td style="text-align: right">108,368,527</td></tr>
<tr><td style="text-align: center">$1.5 \times 2^{25}$</td><td style="text-align: right">569,906,881</td><td style="text-align: right">2,458,010,671</td><td style="text-align: right">25,043,063</td><td style="text-align: right">26,089,323</td><td style="text-align: right">52,095,558</td><td style="text-align: right">55,100,620</td><td style="text-align: right">6,061,791</td><td style="text-align: right">123,584,389</td><td style="text-align: right">128,886,739</td></tr><!--/fig--></tbody>
</table>

A transaction pays once for the opening that makes its proof succinct, and with zero knowledge for
one mask as well. The table gives the opening without zero knowledge, and the mask and the opening
of the masked accumulator together with it. Both are at the length of the transaction's steps,
whatever they hold and whichever route its multiplications
take. <!--guard:once_mask_share_grows:508339-->The mask
is <!--fig:once_mask_pct_min-->15<!--/fig-->% of the two at the table's shortest step
and <!--fig:once_mask_pct_max-->55<!--/fig-->% at its longest.<!--/guard--> The opening's times are
[measured](../book/src/proof-systems/regenerating.md), and the model interpolates between them.

A merge is paid in each step after the first. The steps are a chain, so the first merge takes in a
first step. That step's claim is carried on as it stands, and the merge has nothing to fold: it is
the succinct verifier of the first step
alone. <!--guard:merge_first_under_half:1455b7-->It
costs <!--fig:merge_first_pct_min-->46<!--/fig-->% to <!--fig:merge_first_pct_max-->48<!--/fig-->%
of a merge that has a fold.<!--/guard--> Every later merge takes in a step and the accumulator, and
checks their fold as well. <!--guard:merge_rate_one:d3ae89-->Such a merge also
pays <!--fig:merge_in_use_doodads-->11<!--/fig--> doodads for each digit in use in the step that it
merges, since the fold's sum-checks run over those digits, and that rate is the same at every
length.<!--/guard--> [The merge](kishu-made-of.md#the-merge) says what a merge consists of.

The last three columns are specific to [The fingerprint route](#the-fingerprint-route). Each step
that has multiplications by that route pays for its column sums and for their transcripts, which the
next merge absorbs, and their digits take room in the step.

So a transaction's cost has four parts:

- its circuits, by the rule of thumb, from the table under [Costs](#costs);
- a merge in each step after the first: of a first step in the second, and in each later one a
  merge with a fold, with the digits in use in the step that it merges;
- the fingerprint route's cost in each step that has multiplications by that route; and
- what is paid once: the opening, and with zero knowledge the mask.

For a recovery transaction with zero knowledge, <!--guard:transaction_in_four_parts:241ba3-->of one,
two, or four inputs proved separately, the four parts sum to within a twentieth of the model's
transaction.<!--/guard-->

## Conventional hashes

A BLAKE3 compression is seven rounds of eight G functions. Every word of a G
function is used once as a factor, in an XOR, and once linearly, in an addition, and only a factor
needs committing:

- each 32-bit addition is one relation $a + b = s + 2^{32} c$ over word entries, with the 32 sum
  bits and the carry committed, two bits of carry where there are three addends;
- of each chain of two XORs in a G function, the first's word is left uncommitted: its bits are the
  expressions $x + y - 2xy$ inside the addition that takes the word, 32 terms there;
- the second's word is committed, each bit certified as the XOR of three bits at one term;
- rotations are free, being wiring; and
- the finalisation XORs two state words into each of the eight output words, and what is committed
  depends on what consumes them.

Where the output is the next compression's chaining value, within one message, four of its words are
that compression's factors in its first round and are committed at one term a bit. The other four
enter its first additions as expressions. That
is <!--fig:blake3_chained_bits-->11,216<!--/fig--> digits a compression,
or <!--fig:blake3_chained_doodads-->273,184<!--/fig--> doodads.

Where the output is data, all eight words are committed at one term a bit. A Merkle node's output
and a hash call's are message words of the next compression, addends in each of its seven rounds,
and a transcript's last output is a challenge. That
is <!--fig:blake3_data_more_digits-->128<!--/fig--> digits
more, <!--fig:blake3_bits-->11,344<!--/fig-->, and <!--fig:blake3_doodads-->274,848<!--/fig-->
doodads. <!--guard:blake3_output_same_constraints:80a8b3-->Either way a compression
is <!--fig:blake3_piop_terms-->7,536<!--/fig--> constraints,<!--/guard-->
with <!--fig:blake3_piop_nonzeros-->37,760<!--/fig--> nonzeros where the output is data.

BLAKE2b has the same G function at 64 bits, each addition in two halves since a 64-bit sum can wrap
modulo $q$. Its finalisation differs: it XORs the old chaining word in with the two state words, a
chain of two XORs. So where all eight output words are wanted, as from BLAKE2b-512 or from a
compression within a message, all eight are committed, each bit certified at one term. That gives
BLAKE2b <!--fig:blake2b_bits_kishu-->38,528<!--/fig--> digits
and <!--fig:blake2b_piop_terms-->25,472<!--/fig-->
constraints: <!--fig:blake2b_doodads-->934,144<!--/fig--> doodads,
or <!--fig:blake2b_doodads_zk-->972,672<!--/fig--> with zero knowledge. A compression that ends a
message of BLAKE2b-384 outputs six of the eight words, and
is <!--fig:blake2b_384_bits_kishu-->38,400<!--/fig--> digits. The Ironwood recovery circuit's
BLAKE2b calls are BLAKE2b-512, and this study's own at the 170-bit floor are BLAKE2b-384.

SHA-256 and SHA-512 are one design at two word sizes: 64 rounds on 32-bit words, and 80 rounds on
64-bit words. A round computes two new state words, one a sum of six terms and the other of seven:

- the two sums are committed, since their words are factors in later rounds, each with one tribit
  of carry: a carry is at most six, and is an addend only;
- the functions $\Sigma_0$ and $\Sigma_1$ each XOR three rotations of a state word, so each is a
  committed word, certified at one term a bit;
- the majority function is a committed word too, certified at one term a bit; and
- the choice function, $\mathrm{Ch}(e, f, g) = g + e(f - g)$, is one term a bit, left uncommitted
  inside each of the two sums that take it.

The message schedule computes a word for each round after the sixteenth, a sum of four terms with a
tribit of carry. Two of the terms are XORs of two rotations and a shift of an earlier word, each
committed and certified as $\Sigma_0$ is. The compression ends by adding the eight state words to
the chaining value.

A few words are addends only, and are folded into the sums that take them without being committed:
the last two schedule words, and the last round's two state words.

That gives SHA-256 <!--fig:sha256_bits-->15,160<!--/fig--> digits
and <!--fig:sha256_piop_terms-->13,364<!--/fig-->
constraints: <!--fig:sha256_doodads-->435,448<!--/fig-->
doodads, <!--fig:sha256_over_blake3_doodads-->1.6<!--/fig--> times a BLAKE3 compression's. SHA-512's
additions are in two halves, as BLAKE2b's are. It is <!--fig:sha512_bits-->38,608<!--/fig--> digits
and <!--fig:sha512_piop_terms-->33,928<!--/fig-->
constraints: <!--fig:sha512_doodads-->1,107,696<!--/fig-->
doodads, <!--fig:sha512_over_blake2b_doodads-->1.2<!--/fig--> times a BLAKE2b compression's. So
in <!--guard:sha2_among_the_hashes:770f27-->doodads SHA-256 falls between BLAKE2s and BLAKE2b, and
SHA-512 between BLAKE2b and Keccak.<!--/guard--> None of these counts is taken from a circuit.

With XOR free, in a Boolean circuit, SHA-256 is <!--fig:sha256_ands-->22,696<!--/fig--> AND gates
and SHA-512 <!--fig:sha512_ands-->58,120<!--/fig-->. In a lookup-free R1CS over a large prime field
they are estimated at <!--fig:sha256_gates-->17,640<!--/fig-->
and <!--fig:sha512_gates-->44,136<!--/fig--> gates.

SHA-3's permutation, Keccak-f[1600], has no additions: it is XORs, rotations, and one AND a bit in
each round. Each of its <!--fig:keccak_rounds-->24<!--/fig--> rounds
commits <!--fig:keccak_round_lanes-->60<!--/fig--> lanes of 64 bits: in the step $\theta$, two lanes
for each of the five columns and then the 25 lanes of the state; and the 25 output lanes of the step
$\chi$. A column's parity is over its five lanes. Their sum is the parity bit and twice a carry of
at most two, which is one linear constraint a bit. One of the column's two lanes is the parity's
bits, and the other the carries, which are addends only and so tribits. A lane of the state after
$\theta$ is the XOR of three bits a bit, at one term. A bit of $\chi$'s output is certified against
three inputs at two terms. The steps $\rho$ and $\pi$ are wiring, and $\iota$ is a constant. So a
permutation is <!--fig:keccak_bits-->92,160<!--/fig--> digits
and <!--fig:keccak_piop_terms-->122,880<!--/fig-->
terms: <!--fig:keccak_doodads-->3,264,000<!--/fig--> doodads,
or <!--fig:keccak_doodads_zk-->3,356,160<!--/fig--> with zero knowledge. SHA3-256 absorbs 136 bytes
a permutation, where a BLAKE3 compression takes 64.

## Poseidon

A Poseidon permutation over $\mathbb{F}_q$, at width 12 and rate 8 with the $x^3$ S-box,
is <!--fig:fp64_poseidon_mults-->276<!--/fig--> multiplications, each a constraint of one term whose
output is <!--fig:fp64_digits-->22<!--/fig--> digits. That
is <!--fig:poseidon_fp64_doodads-->117,852<!--/fig--> doodads a permutation,
or <!--fig:poseidon_fp64_doodads_zk-->123,924<!--/fig--> with zero knowledge. [The
merge](kishu-made-of.md#the-merge) compares it with BLAKE3 as the transcript's hash.

## Arithmetic in a larger field

Arithmetic in a prime field other than $\mathbb{F}_q$, such as Pasta's base field, is a relation
with a committed quotient. Each multiplication carries a quotient and carries, which Kishu commits
as tribits. An R1CS emulation of the same arithmetic pays mostly for the boolean constraints on the
bits of those values, which Kishu's digits do not need, so in Kishu's arithmetization it is
expensive but not prohibitively so.

The study prices two ways of checking such a relation, with Pasta's field as its example. Both are
techniques for a circuit's writer. The limbs' width and the primes' size are choices that suit a
255-bit field over Kishu's 64-bit one, and another field or another writer could choose
differently.

### Pasta multiplication by two routes

Akita's claimed evaluations are in one fixed field, so a Pasta multiplication
$a \cdot b = k \cdot p + r$ over committed digits cannot be checked modulo that field alone: the
prover could choose $r$. Kishu therefore has separate configurations for each of two routes.

#### The limb route

The relation is checked coefficient by coefficient over 29-bit limbs, which are linear in the digits
and cost nothing to commit. That is <!--fig:mult_coefficients-->17<!--/fig--> constraints of up to
nine product terms each, bounded below half the modulus so that they hold over the integers, with a
committed carry of <!--fig:mult_carry_bits-->34<!--/fig--> bits each. A multiplication is
then <!--fig:mult_limbs_digits-->374<!--/fig--> digits and <!--fig:mult_limbs_terms-->98<!--/fig-->
product terms, <!--fig:mult_limbs_doodads-->8,474<!--/fig--> doodads.

#### The fingerprint route

The relation is checked as an identity of integers, modulo each
of <!--fig:fingerprint_instances-->4<!--/fig--> random primes
of <!--fig:fingerprint_prime_bits-->45<!--/fig--> bits in a PIOP instance of its own, as BitZ checks
it. Checking an integer relation modulo a random prime that is drawn after the witness is committed
is the fingerprinting of Campanelli and Hall-Andersen [\[CH24\]](#ref-ch24). A step's
multiplications share one quotient. A multiplication commits its result $r_i$ alone. After the
witness is committed, the verifier draws a weight $\rho_i$
of <!--fig:quotient_weight_bits-->128<!--/fig--> bits for each multiplication, and the prover
commits the one integer $K$ with $\sum_i \rho_i (a_i b_i - r_i) = K p$, before the primes are drawn.
A relation that does not hold modulo $p$ survives the weights with probability about $2^{-128}$, and
the one identity is then checked modulo the primes. Aerie [\[CDBT26\]](#ref-cdbt26) replaces the
quotients of its divisibility checks in the same way, by a random projection of the residuals that
is drawn after they are committed. [What the shared quotient needs
proved](#what-the-shared-quotient-needs-proved) is sketched below. A multiplication is
then <!--fig:mult_fingerprint_digits-->85<!--/fig--> digits, <!--fig:mult_fingerprint_doodads-->1,675<!--/fig-->
doodads.

The route has a further price, which belongs to a step and not to a circuit. Each step that has
multiplications pays it, so a step of hashes alone pays nothing and the routes tie on the path
applications. Each instance's evaluation claim becomes integer column sums by BitZ's tensor split. A
sum adds up, down a column of the step's digits, each row's weight times the digit in that row, and
it is checked as one linear claim in the 64-bit field, so it must not wrap around the modulus.
A <!--guard:column_sum_exact:d1d148-->weight is below the prime and a digit is at most 4 in
magnitude, so a sum can have at most <!--fig:column_terms_kishu-->$2^{16}$<!--/fig-->
terms.<!--/guard--> Within that, the number of terms is a trade between the prover, who commits a
sum for each column, and the verifier, who computes a weight for each row.
Where <!--guard:column_sum_terms:439883-->a merge verifies the step, those multiplications are in
its circuit, and the step takes the grid that costs it fewest digits: columns of the square grid's
length or twice it. For one proof with no proof-carrying data a sum has as many terms as exactness
allows, and the sums are few.<!--/guard--> The model charges a
merge <!--fig:fingerprint_row_mults-->2<!--/fig--> multiplications for each row
and <!--fig:fingerprint_column_mults-->2<!--/fig--> for each column, counts that come from how the
claim has to be checked and not from an implementation. For <!--guard:column_merge_cost:93af61-->a
step of $2^{21}$ digits the grid has columns of <!--fig:column_step_terms-->$2^{11}$<!--/fig-->
terms and <!--fig:column_step_sums-->4,096<!--/fig--> sums, which
are <!--fig:column_step_sums_digits-->91,263<!--/fig--> digits, and the merge's multiplications
are <!--fig:column_step_merge_digits-->1,081,344<!--/fig--> digits more: the verifier's side is much
the larger.<!--/guard--> Each sum is committed as a word
of <!--fig:column_sum_bits-->64<!--/fig--> bits, <!--fig:column_sum_digits-->22<!--/fig--> digits.
The shared quotient is one more word, of <!--fig:shared_quotient_bits-->3451<!--/fig--> bits. The
merge above has <!--fig:fingerprint_instances-->4<!--/fig--> more transcripts to absorb. [Filling a
step](#filling-a-step) has the column sums' cost by step length.

That charge assumes that the merge does this work itself. It may not have to. The work is linear:
weights computed from the instance's challenges, and their inner products with committed values. An
accumulation scheme can carry a claim of that kind forward without checking it, folding it with the
next step's, so that only the decider checks it once at the end. If the route's weights can be
deferred so, a merge would pay for folding a claim and not for a multiplication a row and a column,
and the route would cost a step with proof-carrying data little more than its column sums. The study
has not worked out whether they can, so the model charges the merge. The two counts are named
constants in the model, so that the charge can be changed in one place.

#### What the shared quotient needs proved

This is a sketch of the argument, on paper, and not a proof. It says what has to be shown and
where the numbers come from.

**The setting.** The witness $w$ is committed as integers of declared widths. Relation $i$ of $N$
has linear forms $A_i$, $B_i$, and $C_i$ with integer coefficients, and claims that
$A_i(w) \cdot B_i(w) \equiv C_i(w) \pmod p$. Write $E_i = A_i(w) \cdot B_i(w) - C_i(w)$ for its
residual, an integer. A relation that is linear, such as the reduction of a sum, has $B_i = 1$.

**The protocol.**

1. The prover commits $w$.
2. The verifier sends weights $\rho_1, \ldots, \rho_N$, each a uniform integer
   of <!--fig:quotient_weight_bits-->128<!--/fig--> bits.
3. The prover commits an integer $K$ of a declared width.
4. The verifier sends <!--fig:fingerprint_instances-->4<!--/fig--> primes $\ell_j$, independent and
   uniform among the primes of <!--fig:fingerprint_prime_bits-->45<!--/fig--> bits.
5. For each $j$, a PIOP instance over $\mathbb{F}_{\ell_j}$ proves that
   $\sum_i \rho_i E_i - K p \equiv 0 \pmod{\ell_j}$, on the residues of $w$ and $K$.

**What has to be shown.**

- *The weights.* Suppose some $E_i \not\equiv 0 \pmod p$. Fix the other weights. Then
  $\rho_i E_i + c \equiv 0 \pmod p$ has one solution modulo $p$, since $E_i$ is invertible, and the
  values that $\rho_i$ can take are distinct modulo $p$, since $2^{128} < p$. So
  $\sum_i \rho_i E_i \equiv 0 \pmod p$ with probability at most $2^{-128}$.
- *No integer $K$ helps after that.* If $\sum_i \rho_i E_i \not\equiv 0 \pmod p$, then
  $D = \sum_i \rho_i E_i - K p$ is a nonzero integer for every $K$.
- *The size of $D$.* This is where the declared widths are used. With every value of $w$ below $p$
  and the forms' coefficients small, $|E_i|$ is
  below <!--fig:relation_residual_bits-->512<!--/fig--> bits. With
  $N \le$ <!--fig:shared_quotient_log_relations-->$2^{24}$<!--/fig--> and $K$ confined to its width,
  $|D|$ is below <!--fig:fingerprint_integer_bits-->665<!--/fig--> bits. A circuit whose forms have
  constants of the field's size, as Poseidon's linear layer has, needs its own bound here. Without a
  bound on $K$ the argument fails: the prover could choose $K$ so that $D$ is divisible by as many
  primes as it likes.
- *The primes.* The verifier's primes are of
  exactly <!--fig:fingerprint_prime_bits-->45<!--/fig--> bits, so each is at
  least <!--fig:fingerprint_prime_min-->$2^{44}$<!--/fig-->. That lower limit is what the count
  rests on: an integer of this size can have many more small prime factors, which do no harm because
  they are never drawn. A nonzero integer below that bound has at
  most <!--fig:fingerprint_factors-->15<!--/fig--> prime factors of that size, and there are about
  two to the power <!--fig:fingerprint_primes_log-->39.0<!--/fig--> such primes. $D$ is fixed before
  the primes are drawn, so a prime divides it with probability that is small
  by <!--fig:fingerprint_error_bits_one-->35.1<!--/fig--> bits, and all of them
  by <!--fig:fingerprint_error_bits-->140.6<!--/fig--> bits.
- *The order of the messages.* $K$ must be bound before the primes are drawn. A prover who could
  choose $K$ afterwards would solve for it modulo the product of the primes. So the commitment to
  $K$ has to be binding, and under Fiat–Shamir the weights are derived from a transcript that
  holds the commitment to $w$, and the primes from one that also holds the commitment to $K$.
- *The residues.* Each PIOP instance must be about the committed integers' residues
  modulo $\ell_j$, and not about other values. This is the fingerprint route's obligation as it
  was, with one more variable, $K$, and with the weights' residues as public coefficients.
- *Round by round.* Call a transcript doomed after step 1 if some relation fails modulo $p$; after
  step 2 if the weighted sum is nonzero modulo $p$; and after step 4 if some prime does not
  divide $D$. The two bounds above are the probabilities of leaving a doomed state at steps 2 and 4,
  and step 3 cannot leave one. After step 4 some instance proves a false statement, and the PIOP's
  own soundness takes over. Under Fiat–Shamir a prover who makes $Q$ hash queries gains at most
  a factor of $Q$ on each bound.
- *Extraction.* The witness is extracted from the commitment to $w$, as without the shared
  quotient. Nothing is needed of $K$ but that it is bound and bounded.
- *Zero knowledge.* $K$ is a weighted sum of the quotients that the relations would have had. With
  zero knowledge it is committed and masked as any value of the witness is. With none, it can be
  sent in the clear, and the verifier checks its width itself.

**The form that the model prices.** The steps above have a weight for each relation, which is the
simpler form to argue. <!--guard:shared_quotient_error:df9018-->In that form the primes test the
identity to <!--fig:fingerprint_error_bits-->140.6<!--/fig--> bits, about a bit under
the <!--fig:fingerprint_error_bits_own_quotients-->142.4<!--/fig--> bits that they give a relation
with its own quotient, whose integer is narrower.<!--/guard-->

A weight for each relation is a hash's output for every few relations. That is little for a verifier
that runs natively, and far too much inside a merge's circuit, which would have to derive them all.
So the model takes weights that are a tensor of one challenge for each bit of a relation's index,
$\rho_i = \prod_b \tau_b^{i_b}$, which a sum-check batches with no work for each relation. Then the
first bound is by Schwartz–Zippel over that many variables, with challenges
of <!--fig:tensor_weight_bits-->133<!--/fig--> bits, and $D$ is far
wider, <!--fig:tensor_integer_bits-->3,705<!--/fig--> bits
for <!--fig:shared_quotient_log_relations-->$2^{24}$<!--/fig-->
relations. <!--guard:shared_quotient_tensor:491316-->The model
takes <!--fig:fingerprint_instances-->4<!--/fig--> primes
of <!--fig:fingerprint_prime_bits-->45<!--/fig--> bits, the shortest that test the identity
to <!--fig:fingerprint_target_bits-->128<!--/fig--> bits: they
give <!--fig:tensor_error_bits-->130.6<!--/fig--> bits, where primes a bit shorter would
give <!--fig:tensor_error_bits_shorter-->126.6<!--/fig--> and one prime
fewer <!--fig:tensor_error_bits_fewer-->98.0<!--/fig-->.<!--/guard--> Shorter primes are worth a
further instance, because a shorter prime leaves room for more terms in a column sum.

One point is not argued above. A column sum's word is as wide as the field, and the field's
modulus is 59 below $2^{64}$, so a word can hold a few values that are not below the modulus. The
argument needs those excluded.

#### The recovery circuit by each route

The recovery circuit is <!--fig:app_recovery_kishu_limbs-->1.9 million<!--/fig--> digits by the limb
route and <!--fig:app_recovery_kishu_fingerprint-->0.83 million<!--/fig--> by the fingerprint
route: <!--fig:app_recovery_kishu_limbs_doodads-->48.3 million<!--/fig-->
and <!--fig:app_recovery_kishu_fingerprint_doodads-->23.7 million<!--/fig--> doodads,
or <!--fig:app_recovery_kishu_limbs_doodads_zk-->50.2 million<!--/fig-->
and <!--fig:app_recovery_kishu_fingerprint_doodads_zk-->24.5 million<!--/fig--> with zero knowledge.
The mask adds <!--fig:recovery_mask_doodads-->51.1 million<!--/fig--> doodads for a step
of <!--fig:tx_recovery_kishu_zk_rank-->$1.625 \times 2^{20}$<!--/fig--> digits, the length of the
recovery transaction's best configuration, whose multiplications are
by <!--fig:tx_recovery_kishu_zk_route-->limbs<!--/fig-->. Its constraint PIOPs
take <!--fig:piop_recovery_kishu_limbs_s-->0.0103<!--/fig-->
and <!--fig:piop_recovery_kishu_fingerprint_s-->0.00674<!--/fig--> s on one core. The range checks
of its tribits take <!--fig:range_recovery_kishu_limbs_s-->0.00541<!--/fig-->
and <!--fig:range_recovery_kishu_fingerprint_s-->0.00150<!--/fig--> s more, beyond the one product a
digit that every digit pays.

### Selecting a fixed point

Sinsemilla and fixed-base scalar multiplication both select one of a table of fixed curve points by
some bits of the witness. For $w$ bits the table has $2^w$ points.

A coordinate of the selected point is a 255-bit value, which one constraint in $\mathbb{F}_q$
cannot pin. So both coordinates are committed, as tribits, and each is checked limb by limb, in the
nine limbs of the limb route. A limb of the selected coordinate is a fixed linear form in the subset
products of the $w$ bits, with one small coefficient for each subset. It is an exact integer, since
exactly one point is selected, so the limb's constraint holds over the integers.

Only a subset product that is a factor of another has to be committed. The bits are split into two
halves, and the subset products within each half are committed as bits, at one term each. A subset
that spans both halves is the product of one from each half, and is not committed. A limb's
constraint is then a sum of products: for each nonempty subset of the smaller half, that subset's
product times a linear form in the subsets of the other half. So it has
$2^{\lfloor w/2 \rfloor} - 1$ terms, and a nonzero coefficient for every subset of the $w$ bits,
$2^w$ in all.

These linear forms are far larger than the few coefficients that the rule of thumb allows a term. So
a selection's terms and nonzeros are counted precisely, as [A rough cost
model](kishu-made-of.md#a-rough-cost-model) says. Its cost is close to linear in the table's size:
each further point of the table adds <!--fig:selection_doodads_per_point-->18<!--/fig--> doodads,
the nonzeros of the <!--fig:selection_limb_constraints-->18<!--/fig--> limb constraints. The rest is
the two committed coordinates, and the constraints' terms and the committed subset products, which
grow with the square root of the table size.

| Bits | Points in the table | Doodads | With zk,<br>less what is<br>paid once | Doodads<br>per point | With zk,<br>less what is<br>paid once |
|---:|---:|---:|---:|---:|---:|
| 3 | <!--fig:selection_3_points-->8<!--/fig--> | <!--fig:selection_3_doodads-->3,780<!--/fig--> | <!--fig:selection_3_doodads_zk-->3,951<!--/fig--> | <!--fig:selection_3_doodads_per_point-->470<!--/fig--> | <!--fig:selection_3_doodads_per_point_zk-->490<!--/fig--> |
| 6 | <!--fig:selection_6_points-->64<!--/fig--> | <!--fig:selection_6_doodads-->6,172<!--/fig--> | <!--fig:selection_6_doodads_zk-->6,350<!--/fig--> | <!--fig:selection_6_doodads_per_point-->96<!--/fig--> | <!--fig:selection_6_doodads_per_point_zk-->99<!--/fig--> |
| 9 | <!--fig:selection_9_points-->512<!--/fig--> | <!--fig:selection_9_doodads-->16,632<!--/fig--> | <!--fig:selection_9_doodads_zk-->16,839<!--/fig--> | <!--fig:selection_9_doodads_per_point-->32<!--/fig--> | <!--fig:selection_9_doodads_per_point_zk-->33<!--/fig--> |
| 10 | <!--fig:selection_10_points-->1,024<!--/fig--> | <!--fig:selection_10_doodads-->29,436<!--/fig--> | <!--fig:selection_10_doodads_zk-->29,658<!--/fig--> | <!--fig:selection_10_doodads_per_point-->29<!--/fig--> | <!--fig:selection_10_doodads_per_point_zk-->29<!--/fig--> |
| 11 | <!--fig:selection_11_points-->2,048<!--/fig--> | <!--fig:selection_11_doodads-->48,736<!--/fig--> | <!--fig:selection_11_doodads_zk-->48,989<!--/fig--> | <!--fig:selection_11_doodads_per_point-->24<!--/fig--> | <!--fig:selection_11_doodads_per_point_zk-->24<!--/fig--> |
| 12 | <!--fig:selection_12_points-->4,096<!--/fig--> | <!--fig:selection_12_doodads-->92,804<!--/fig--> | <!--fig:selection_12_doodads_zk-->93,088<!--/fig--> | <!--fig:selection_12_doodads_per_point-->23<!--/fig--> | <!--fig:selection_12_doodads_per_point_zk-->23<!--/fig--> |

**Compared with a lookup in Halo 2.** The Orchard circuit selects a Sinsemilla generator with Halo
2's [lookup argument](https://zcash.github.io/halo2/design/proving-system/lookup.html)
[\[Halo2\]](#ref-halo2). There a lookup costs about as much as a few of the circuit's other
constraints, whatever the table's size, so long as the table fits in the circuit's rows: the prover
commits the cells that are looked up, and the argument adds a fixed number of committed columns. The
looked-up coordinates are native to Halo 2's field, and need no limbs. So in Halo 2 a selection from
a large table is cheap relative to arithmetic, and a table's size is limited only by the circuit's.

Kishu has no lookup argument, and a selection is built from the same constraints as everything else.
Its cost grows in proportion to the table, so a table's size is a trade: a wider window of a scalar
multiplication saves additions and pays for a larger selection. A selection is still cheap beside
curve arithmetic here, for a different reason than in Halo 2. Arithmetic in Pasta's field is not
cheaper in Kishu to the same extent as bit operations are, and a selection is made of bit operations
and linear forms.

### Curve operations

The elliptic-curve operations of the Orchard and Ironwood circuits, as this page's techniques would
write them. These costs are provisional: the counts of field multiplications are from
straightforward affine formulas, not optimized for this arithmetization, and not checked against an
implementation. Each operation's name links to its description in the Halo 2 book
[\[Halo2\]](#ref-halo2), which says how the Orchard circuit implements it. A field multiplication is
costed as a Pasta multiplication by either route above. The fingerprint route's further price for
each step that has multiplications, its column sums, is not in these figures. For a step
of <!--fig:tx_recovery_kishu_zk_rank-->$1.625 \times 2^{20}$<!--/fig--> digits, the length that is
best for the Ironwood recovery transaction with zero knowledge, the column sums
are <!--fig:fingerprint_step_recovery_digits-->147,583<!--/fig--> digits, which
is <!--fig:fingerprint_step_recovery_doodads-->2,757,235<!--/fig--> doodads,
or <!--fig:fingerprint_step_recovery_doodads_zk-->2,904,818<!--/fig--> with zero knowledge.

| Addition | Field muls | Doodads,<br>fingerprint route | With zk,<br>less what is<br>paid once | Doodads,<br>limb route | With zk,<br>less what is<br>paid once |
|---|---:|---:|---:|---:|---:|
| [incomplete](https://zcash.github.io/halo2/design/gadgets/ecc/addition.html#incomplete-addition) | <!--fig:curve_incomplete_addition_mults_fingerprint-->3<!--/fig--> | <!--fig:curve_incomplete_addition_doodads_fingerprint-->5,025<!--/fig--> | <!--fig:curve_incomplete_addition_doodads_fingerprint_zk-->5,280<!--/fig--> | <!--fig:curve_incomplete_addition_doodads_limbs-->25,422<!--/fig--> | <!--fig:curve_incomplete_addition_doodads_limbs_zk-->26,544<!--/fig--> |
| [complete](https://zcash.github.io/halo2/design/gadgets/ecc/addition.html#complete-addition) | <!--fig:curve_complete_addition_mults_fingerprint-->15<!--/fig--> | <!--fig:curve_complete_addition_doodads_fingerprint-->25,125<!--/fig--> | <!--fig:curve_complete_addition_doodads_fingerprint_zk-->26,400<!--/fig--> | <!--fig:curve_complete_addition_doodads_limbs-->127,110<!--/fig--> | <!--fig:curve_complete_addition_doodads_limbs_zk-->132,720<!--/fig--> |

The modelling assumptions:

- An incomplete addition takes one multiplication each for the slope, which is a witness, and for
  the sum's two coordinates.
- A complete addition takes both slopes, with their inverses as multiplication checks; the selection
  between them; the sum's coordinates; and the identity cases.

| Scalar multiplication | Field muls | Doodads,<br>fingerprint route | With zk,<br>less what is<br>paid once | Doodads,<br>limb route | With zk,<br>less what is<br>paid once |
|---|---:|---:|---:|---:|---:|
| [fixed-base, short](https://zcash.github.io/halo2/design/gadgets/ecc/fixed-base-scalar-mul.html#short-signed-scalar) | <!--fig:curve_fixed_base_short_mults_fingerprint-->39<!--/fig--> or <!--fig:curve_fixed_base_short_mults_limbs-->36<!--/fig--> | <!--fig:curve_fixed_base_short_doodads_fingerprint-->137,921<!--/fig--> | <!--fig:curve_fixed_base_short_doodads_fingerprint_zk-->142,972<!--/fig--> | <!--fig:curve_fixed_base_short_doodads_limbs-->398,728<!--/fig--> | <!--fig:curve_fixed_base_short_doodads_limbs_zk-->413,792<!--/fig--> |
| [fixed-base, full-width](https://zcash.github.io/halo2/design/gadgets/ecc/fixed-base-scalar-mul.html#full-width-scalar) | <!--fig:curve_fixed_base_full_mults_fingerprint-->123<!--/fig--> or <!--fig:curve_fixed_base_full_mults_limbs-->108<!--/fig--> | <!--fig:curve_fixed_base_full_doodads_fingerprint-->482,188<!--/fig--> | <!--fig:curve_fixed_base_full_doodads_fingerprint_zk-->499,715<!--/fig--> | <!--fig:curve_fixed_base_full_doodads_limbs-->1,285,751<!--/fig--> | <!--fig:curve_fixed_base_full_doodads_limbs_zk-->1,332,535<!--/fig--> |
| [variable-base, full-width](https://zcash.github.io/halo2/design/gadgets/ecc/var-base-scalar-mul.html) | <!--fig:curve_variable_base_full_mults_fingerprint-->1,590<!--/fig--> | <!--fig:curve_variable_base_full_doodads_fingerprint-->2,666,565<!--/fig--> | <!--fig:curve_variable_base_full_doodads_fingerprint_zk-->2,801,970<!--/fig--> | <!--fig:curve_variable_base_full_doodads_limbs-->13,476,975<!--/fig--> | <!--fig:curve_variable_base_full_doodads_limbs_zk-->14,071,890<!--/fig--> |

The modelling assumptions:

- Inside a scalar multiplication the additions are incomplete, except the last ones. The scalar's
  range rules out an incomplete addition's exceptional cases there, with no assumption about
  discrete logarithms, which the Ironwood formalization proves for the Orchard circuit's scalar
  multiplications. The last additions of a multiplication, which that argument does not cover, are
  complete. [\[ZIP-2005\]](#ref-zip2005) asks for complete additions in every operation of the
  recovery circuit, which is more than soundness needs inside a scalar multiplication.
- A fixed-base multiplication has a window for each few bits of the scalar. A window selects one of
  a table of fixed points by its bits and adds it. The selection is as [Selecting a fixed
  point](#selecting-a-fixed-point) describes. Every window's point is added by an incomplete
  addition but the last window's, which is added by a complete one. The Orchard circuit uses windows
  of three bits, but for Kishu it pays to use wider windows. The scalar's bits are divided among the
  windows as evenly as they go, so that the widths differ by at most a bit. That costs less than
  equal windows with a short last one, since a selection's cost about doubles with each bit. The
  figures here take the number of windows of least cost with zero knowledge, by the rule of thumb
  for a circuit's own digits; what a transaction pays once does not enter, since the step's length
  fixes it. That is the best for a circuit alone. A transaction can do better with wider windows
  where fewer digits let it fit a shorter step or one step fewer, so on the frontier page [a
  configuration's windows are chosen with its step length](pareto-template.html#transaction-prover).
  For a full-width scalar that is <!--fig:curve_fixed_base_full_windows_fingerprint-->37<!--/fig-->
  windows by the fingerprint
  route, <!--fig:curve_fixed_base_full_widths_fingerprint-->33 of 7 bits and 4 of 6 bits<!--/fig-->,
  and <!--fig:curve_fixed_base_full_windows_limbs-->32<!--/fig--> windows by the limb
  route, <!--fig:curve_fixed_base_full_widths_limbs-->31 of 8 bits and 1 of 7 bits<!--/fig-->. A
  short scalar is of 64 bits, and its windows are divided the same
  way: <!--fig:curve_fixed_base_short_windows_fingerprint-->9<!--/fig--> by the fingerprint route
  and <!--fig:curve_fixed_base_short_windows_limbs-->8<!--/fig--> by the limb route. Its sign is not
  counted.
- A variable-base multiplication takes <!--fig:curve_variable_base_mults_per_bit-->21<!--/fig-->
  field multiplications for each of its
  last <!--fig:curve_variable_base_complete_bits-->4<!--/fig--> bits: a doubling, a complete
  addition, and the selection between them. Every other bit
  takes <!--fig:curve_variable_base_incomplete_mults_per_bit-->6<!--/fig-->: a doubling and an
  addition by incomplete additions that share a slope, which is the optimization of
  [\[ELM03\]](#ref-elm03) for computing $2P + Q$ as $(P + Q) + P$ without the middle point's
  y-coordinate, and the bit's choice of sign, as in the Orchard circuit. Its overflow check is not
  counted.
- The scalar's bits are committed.

The recovery circuit's arithmetic over Pallas's base field is counted from its statement's
operations: five full-width fixed-base multiplications, one variable-base multiplication, the
additions of its 160 Sinsemilla chunks, which are exception-excluding, the nullifier's Poseidon over
that field, and <!--fig:recovery_single_additions-->2<!--/fig--> single complete additions, of
$[\alpha]\,\mathcal{G}$ to $\mathsf{ak}$ and of $\mathsf{cm}$ in the nullifier. The Poseidon is
charged <!--fig:nullifier_poseidon_mults-->288<!--/fig--> multiplications, the gates of a measured
gadget for it; its S-boxes alone are 240. <!--guard:recovery_other_mults:f85659-->With the two
additions it is <!--fig:recovery_other_mults-->318<!--/fig-->
multiplications, <!--fig:recovery_other_mults_pct-->7<!--/fig-->% of the circuit's over a prime
field.<!--/guard-->

Each window of a fixed-base multiplication costs the circuit an incomplete addition, and each
multiplication one complete
addition. <!--guard:recovery_mults_by_arithmetization:d12c3f-->So its count of field multiplications
falls with the number of windows, which differs by arithmetization.<!--/guard-->

| Arithmetization | Windows for a full-width scalar | Field muls in the recovery circuit |
|---|---|---:|
| Boolean circuits, the Flock configurations | <!--fig:recovery_boolean_windows-->19<!--/fig-->: <!--fig:recovery_boolean_widths-->8 of 14 bits and 11 of 13 bits<!--/fig--> | <!--fig:recovery_boolean_mults-->3,373<!--/fig--> |
| Kishu, limb route | <!--fig:curve_fixed_base_full_windows_limbs-->32<!--/fig-->: <!--fig:curve_fixed_base_full_widths_limbs-->31 of 8 bits and 1 of 7 bits<!--/fig--> | <!--fig:recovery_kishu_mults_limbs-->3,568<!--/fig--> |
| BitZ | <!--fig:recovery_bitz_windows-->32<!--/fig-->: <!--fig:recovery_bitz_widths-->31 of 8 bits and 1 of 7 bits<!--/fig--> | <!--fig:recovery_bitz_mults-->3,568<!--/fig--> |
| Kishu, fingerprint route | <!--fig:curve_fixed_base_full_windows_fingerprint-->37<!--/fig-->: <!--fig:curve_fixed_base_full_widths_fingerprint-->33 of 7 bits and 4 of 6 bits<!--/fig--> | <!--fig:recovery_kishu_mults_fingerprint-->3,643<!--/fig--> |
| over a prime field | <!--fig:recovery_estimate_windows-->85<!--/fig--> of <!--fig:estimate_window_bits-->3<!--/fig--> bits | <!--fig:recovery_estimate_mults-->4,363<!--/fig--> |

In a Boolean circuit and in BitZ a selection costs only the subset products of a window's bits, as
AND gates. Their windows are capped at <!--fig:max_window_bits-->14<!--/fig--> bits, the widest that
Kishu tries, because a count of AND gates does not see the cost of the XORs that assemble a
coordinate from a large table. BitZ's windows are narrower than a Boolean circuit's because its
multiplication is cheaper, so a selection's cost matters sooner.

The families whose witness values are field elements have not had their scalar
multiplications optimized to the same extent as Kishu; they keep the Orchard circuit's windows of
three bits, and their costs for selection have not been fully modelled.

## Sinsemilla

A Sinsemilla chunk selects one of 1,024 generators by ten bits, as [Selecting a fixed
point](#selecting-a-fixed-point) describes. The committed products are
the <!--fig:sinsemilla_committed_products-->52<!--/fig--> subsets within the two halves of five
bits, and each of the <!--fig:sinsemilla_limb_constraints-->18<!--/fig--> limb constraints
has <!--fig:sinsemilla_limb_terms-->31<!--/fig--> terms. A chunk is
then <!--fig:sinsemilla_chunk_digits-->222<!--/fig--> digits with its
coordinates, <!--fig:sinsemilla_chunk_terms-->610<!--/fig--> terms,
and <!--fig:sinsemilla_chunk_nonzeros-->18,612<!--/fig--> nonzeros, which
is <!--fig:sinsemilla_chunk_doodads-->29,436<!--/fig--> doodads.

The chunk's point is then added to the running sum, and the running sum added to the result, by two
incomplete additions that share a slope [\[ELM03\]](#ref-elm03). Each carries a check that its
operands' x-coordinates differ, since nothing else excludes an exceptional case when discrete
logarithms may be found. That is <!--fig:sinsemilla_chunk_mults-->7<!--/fig--> field multiplications
a chunk: five for the two additions and two for the checks.

Every chunk selects from the same table, and each pays for it again. The table's part of a chunk,
the nonzeros of its limb constraints, is <!--fig:sinsemilla_chunk_table_doodads-->18,432<!--/fig-->
doodads, so the recovery circuit's 160 chunks
pay <!--fig:recovery_sinsemilla_table_doodads-->2,949,120<!--/fig--> doodads for one table, which a
lookup argument would pay for once. <!--guard:sinsemilla_table_share_small:a15e80-->That
is <!--fig:recovery_sinsemilla_table_pct-->12<!--/fig--> percent of the recovery circuit by the
fingerprint route, or <!--fig:recovery_sinsemilla_table_zk_pct-->12<!--/fig--> percent with zero
knowledge.<!--/guard--> It is the only table in these circuits that is used many times. A window of
a fixed-base multiplication uses its table once, or twice where two multiplications share a base,
and the Zoodles circuits themselves have no curve arithmetic. So a lookup argument would gain little
here, and the study does not model one.

## The recovery circuit

The Ironwood recovery circuit itself is hash-heavy: its expensive parts are seven BLAKE2b-512
compressions (the cost section of [\[ZIP-2005\]](#ref-zip2005); beside two Sinsemilla commitments,
two full-width Pallas scalar multiplications, a Merkle path, and a BLAKE3 compression in the
quantum-key signature). In Kishu a bit-oriented hash is one bit per wire against many Pasta gates
per round in the others, and the integer arithmetic simulates $\mathbb{F}_p$ without a bit
decomposition per operation, with range checks free. Costed component by component in this
arithmetization, with a committed bit at <!--fig:bit_doodads-->13<!--/fig--> doodads and a
multiplication at <!--fig:mult_limbs_doodads-->8,474<!--/fig--> doodads by the limb route
or <!--fig:mult_fingerprint_doodads-->1,675<!--/fig--> by the fingerprint route, the recovery
circuit is <!--fig:app_recovery_kishu_limbs_doodads-->48.3 million<!--/fig-->
or <!--fig:app_recovery_kishu_fingerprint_doodads-->23.7 million<!--/fig--> doodads,
in <!--fig:app_recovery_kishu_limbs-->1.9 million<!--/fig-->
or <!--fig:app_recovery_kishu_fingerprint-->0.83 million<!--/fig--> digits. In Pasta arithmetic it
is <!--fig:app_recovery_pasta_poseidon-->550,000<!--/fig--> gates. The frontier page's transaction
measure uses those counts together with the constraint PIOP's work.

## References

- <a id="ref-cdbt26"></a>[CDBT26] Alberto Centelles, Quang Dao, Mohammadtaghi Badakhshan, Justin
  Thaler. Aerie: Efficient Aggregation of Falcon Signatures. Cryptology ePrint Archive, Paper
  2026/2501. <https://eprint.iacr.org/2026/2501>
- <a id="ref-ch24"></a>[CH24] Matteo Campanelli, Mathias Hall-Andersen. Fully Succinct Arguments
  over the Integers from First Principles. Cryptology ePrint Archive, Paper
  2024/1548. <https://eprint.iacr.org/2024/1548>
- <a id="ref-elm03"></a>[ELM03] Kirsten Eisenträger, Kristin Lauter, Peter L. Montgomery. Fast
  Elliptic Curve Arithmetic and Improved Weil Pairing Evaluation. CT-RSA
  2003. <https://eprint.iacr.org/2002/112>
- <a id="ref-halo2"></a>[Halo2] Zcash developers. The halo2 Book. <https://zcash.github.io/halo2/>
- <a id="ref-zip2005"></a>[ZIP-2005] Daira-Emma Hopwood, Jack Grigg. ZIP 2005: Ironwood Quantum
  Recoverability. <https://zips.z.cash/zip-2005>
