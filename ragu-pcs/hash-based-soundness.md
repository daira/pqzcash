# Hash-based soundness

The frontier page's [hash-based soundness](pareto-template.html#hash-based-soundness) control has
two levels, 128 bits and 147 bits. This page says what the number means, what each level changes,
what grinding buys, and where the risk in the number sits. It is a draft: it gathers what the
study's other pages said on the subject, and has no analysis of its own.

## What the number is

A hash-based configuration is sized for a number of bits of soundness in the classical
random-oracle model, with its queries counted for a proximity parameter within the Johnson bound.
That number is not a lattice floor, and it is not a statement about a quantum adversary.
[Soundness under Recursion](recursion-soundness.md) takes up the quantum random-oracle model for
proofs that verify proofs.

## The 128-bit level

WHIR is measured at this level. ARC's openings are counted at $\lambda = 128$, and the
$\mathbb{F}_2$ family's optimizer runs at it, which shrinks its lists. The configurations derived
from BEEP are at this level alone.

## The 147-bit level

The level moves the hash-based configurations through $\lambda$ alone and independently of any
lattice instance. WHIR's proofs, measured with the reference implementation at $2^{17}$ over both
fields at rates 1/2 to 1/8, are <!--fig:whir_scale_147_pct-->16<!--/fig--> percent larger at
147 bits than at 128, and its verifier's hashes <!--fig:whir_hashes_147_pct-->12<!--/fig--> percent
more; ARC's openings per input, $2(\lambda - g)/\log_2(1/\rho)$, grow
by <!--fig:arc_floor_pct-->15<!--/fig--> percent.

## No level beside the 170-bit floor

The [lattice security floor](security-floors.md) has a third setting, 170 bits. Hash-based soundness
has none beside it, since the hash-based configurations that the study models cannot reach that
level at feasible cost.

## Grinding

The hash-based families can spend proof of work in the query phase: with $g$ bits of grinding the
queries need carry only $\lambda - g$ bits. So ARC's openings per input fall to
$2(\lambda - g)/\log_2(1/\rho)$, and WHIR's own query counts fall in the same way. The frontier
page's [grinding](pareto-template.html#grinding) control sets it.

Each configuration's proof size is measured at its setting with the reference implementation over
both fields, rates 1/2 to 1/64, at $2^{17}$, $2^{18}$ and $2^{20}$, with the growth per doubling
taken over the three doublings. The earlier configurations were measured at 20 bits while ARC's
openings were counted without grinding, which this corrects. At rate 1/8 over the 256-bit field the
proof is <!--fig:whir_meas_1_8_g0_kb-->147 kbytes<!--/fig--> with no
grinding, <!--fig:whir_meas_1_8_g16_kb-->130 kbytes<!--/fig--> at
16 bits, <!--fig:whir_meas_1_8_g20_kb-->126 kbytes<!--/fig--> at 20
and <!--fig:whir_meas_1_8_g24_kb-->121 kbytes<!--/fig--> at 24; at rate 1/32 it
is <!--fig:whir_meas_1_32_g0_kb-->113 kbytes<!--/fig-->, <!--fig:whir_meas_1_32_g16_kb-->100 kbytes<!--/fig-->, <!--fig:whir_meas_1_32_g20_kb-->96 kbytes<!--/fig-->
and <!--fig:whir_meas_1_32_g24_kb-->93 kbytes<!--/fig-->.

The prover pays $2^g$ evaluations of the grinding hash per merge, taken as the family's own Merkle
hash so that the merge circuit's check is one node per input. Each bit of grinding removes about one
opening in a hundred, so about a percent of the slices and of the prover, while the grinding's cost
doubles. The prover is least where the two cross: at 17 to 19 bits for families with Poseidon trees
($2^{17}$ permutations are about <!--fig:grind_17_pct-->0.5<!--/fig--> percent of a merge's prover
at rate 1/8 and step rank 13, $2^{20}$ about <!--fig:grind_20_pct-->4<!--/fig--> percent), and 12 to
18 bits for the $\mathbb{F}_2$ family and BitZ. The minimum is shallow, within a percent from 16 to
20 bits.

With BLAKE3 trees, the default, <!--guard:blake3_whir_grind_24:41c706-->the WHIR-type configurations
take 24 bits, the most measured, since $2^{24}$ compressions are a small part of a merge spread over
tens of thousands of slices.<!--/guard--> The settings and the lower rates follow Ulrich Haböck's
questions. The capacity regime, which would halve the openings again, is not offered: its
conjectures were refuted in their strongest form, and what has been proved beyond the Johnson bound
since does not reach it (see [WHIR and FRI](pareto-template.html#whir)).

## Where the risk sits

The hash-based route's assumption is weaker than a lattice's in the good sense: a random oracle and
collision resistance only. Its soundness risk is concentrated in the proximity-gap conjectures,
which is exactly where the 2025 refutations landed. So every hash-based configuration in the study
takes its query counts from the proven Johnson regime.

The configurations derived from BEEP rest on an analysis of November 2026, which is why the
frontier ranks them with the strongest assumption. One experimental implementation uses BEEP,
Hinoki ([zcash/halo2#1021](https://github.com/zcash/halo2/pull/1021)), whose own documentation says
that it still needs a soundness analysis.
