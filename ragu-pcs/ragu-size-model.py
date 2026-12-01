"""Compressed Ragu proof size model, counted from the structs (pasta-proof-size.md §8).

Instance: circuit_id (4 B), native commitments (native_NUM + 2 for AbA/AbB, + registry_xy + p,
+ the two online polynomial commitments), nested commitments (nested_NUM + 2, + registry_xy
+ p + challenges_partial), 17 scalars. This is the payload of Ragu's wire format in its
Standard profile (`CompressedProof::encoded_len`, tachyon-zcash/ragu at
7914b3b86037e1fb0795a3ffd0cbf9198c2ade92, whose own test pins it: 104 instance points, 17
instance scalars, and for each curve 6 + 2 RANK points and 21 scalars), which adds a 28-byte
versioned envelope: 7,268 + 28 = 7,296 bytes at rank 13. A proof does not carry its headers:
the verifier is given the output header's data beside it. `size` adds two headers of H
elements each when H is given, the study's convention for comparing schemes, which the
frontier page applies to every row alike.
Per curve: fold (2 points, 2 scalars), p, q, 5 openings, p(1/r), q(r); batch f + 11
evaluations; IPA s_commitment + RANK rounds of 2 points + c.
Component counts: native_NUM = Fn + binders + native_steps, nested_NUM = Fm + nested_steps,
steps = max(1, ceil((points - 1)/E)). The native walk's points are
1 + 2*(nested_NUM + 4) + 9 (`nested::pcs::num_batched_points`), and the nested walk's
1 + 2*(native_NUM + 4) + 11 and the step's six online openings
(`nested::num_endoscaling_points`). At the checked-in configuration that is 48 native and 45
nested rx polynomials, 27 and 31 of them endoscaling steps.

Usage: python ragu-size-model.py            # checked-in configuration and knob sensitivity
       python ragu-size-model.py search      # broad grid search, summary near a target
       python ragu-size-model.py search 5900 # other target
       python ragu-size-model.py budget      # circuit budget per rank and the smallest feasible proof
"""
import itertools, math, sys
P = S = 32
# Online polynomial slots per proof (ragu_pcd's NUM_ONLINE_POLYNOMIALS); a step opens its two
# children's and its own, so the instance carries 3 * ONLINE_POLYS openings.
ONLINE_POLYS = 2

def steps(points, E):
    return max(1, math.ceil((points - 1) / E))

# The points each side's walk folds beyond a child's rx commitments: `per_child` more for each
# child (a, b, registry_xy, and p), and the current step's own, `extra`, 9 on the native walk
# and 11 on the nested one, which also folds the step's online openings.
NATIVE_EXTRA, NESTED_EXTRA = 9, 11

def native_points(nes, per_child=4, extra=0):
    return 1 + 2 * (nes + per_child) + NATIVE_EXTRA + extra

def nested_points(nat, per_child=4, extra=0):
    return 1 + 2 * (nat + per_child) + NESTED_EXTRA + extra + 3 * ONLINE_POLYS

INSTANCE_SCALARS = 17

def instance_points(nat, nes):
    """The instance's commitments: each side's rx polynomials with its a and b; the native
    side's registry_xy and p and the online polynomial commitments; the nested side's
    registry_xy, p, and challenges_partial."""
    return (nat + 2 + 2 + ONLINE_POLYS) + (nes + 2 + 3)

def instance_bytes(nat, nes):
    return 4 + instance_points(nat, nes) * P + INSTANCE_SCALARS * S

def per_curve_bytes(rank):
    """One curve's messages: the fold, p, q, five openings, p(1/r), and q(r); the batch's f and
    11 evaluations; and the IPA's s_commitment, two points a round, and c."""
    return (2 * P + 2 * S) + 2 * P + 5 * S + 2 * S + (P + 11 * S) + (P + 2 * rank * P + S)

def counts(Fn, Fm, binders, En, Em, per_child=4, extra=0):
    if En * Em <= 4:
        return None  # each component feeds 2/E components to the other side: divergent
    nat, nes = Fn + binders + 1, Fm + 1
    for _ in range(100):
        nes_new = Fm + steps(nested_points(nat, per_child, extra), Em)
        nat_new = Fn + binders + steps(native_points(nes_new, per_child, extra), En)
        if (nat_new, nes_new) == (nat, nes):
            return nat, nes
        nat, nes = nat_new, nes_new
    return None

def size(Fn, Fm, binders, En, Em, rank, H, per_child=4, extra=0):
    c = counts(Fn, Fm, binders, En, Em, per_child, extra)
    if c is None:
        return None
    nat, nes = c
    return 2 * H * S + instance_bytes(nat, nes) + 2 * per_curve_bytes(rank), nat, nes

# ---- Circuit budget ----------------------------------------------------------------
# A step circuit at rank r has 2^(r-2) gates and four times as many constraints (2,048 and
# 8,192 at rank 13). The figures below are the internal circuits' synthesis counts pinned
# in ragu_pcd's tests at rank 13 (tachyon-zcash/ragu at 7914b3b8,
# crates/ragu_pcd/tests/internal.rs), and the capacity chapter of the book.

def gate_budget(rank):
    return 1 << (rank - 2)

def constraint_budget(rank):
    return 4 * gate_budget(rank)

# The fixed circuits of each side (gates). The remaining components of each side are stage
# polynomials, which the rank does not change.
NATIVE_FIXED = dict(hashes_1=1785, hashes_2=1873, collapse=1599, compute_v=1981,
                    bind_beta=1888, bind_endoscalar=970)
NESTED_FIXED = dict(collapse=1714, compute_v=1588, loading=601)
# The fixed components of each side, binders and endoscaling steps apart: 17 native and 14
# nested (`NUM_FIXED_RX` of each side, the native one less its binders).
NATIVE_COMPONENTS, NESTED_COMPONENTS = 17, 14
NATIVE_OTHER = NATIVE_COMPONENTS - len(NATIVE_FIXED)
NESTED_OTHER = NESTED_COMPONENTS - len(NESTED_FIXED)
# A native endoscaling step: 2,004 gates and 3,502 constraints for four points, and 1,567 and
# 2,628 for the last step's three, so 437 gates and 874 constraints a point over 256 and 6.
# A nested step is 2,023 gates and 3,501 constraints for four points, and 712 and 879 for the
# last step's one: the same a point, over 275 gates.
STEP_GATES_PER_POINT, STEP_GATES_OVERHEAD = 437, 256
STEP_CONSTRAINTS_PER_POINT, STEP_CONSTRAINTS_OVERHEAD = 874, 6
NESTED_STEP_GATES_OVERHEAD = 275
assert 4 * STEP_GATES_PER_POINT + STEP_GATES_OVERHEAD == 2004
assert 3 * STEP_GATES_PER_POINT + STEP_GATES_OVERHEAD == 1567
assert 4 * STEP_GATES_PER_POINT + NESTED_STEP_GATES_OVERHEAD == 2023
assert STEP_GATES_PER_POINT + NESTED_STEP_GATES_OVERHEAD == 712
# The four binders' gates, each binding two of the eight challenges. Per challenge, a 128-bit
# decomposition (128 boolean gates), a fixed-base endoscaling (455, the chained endoscalar
# operation of the capacity chapter) and the running sum come to about 590; the remaining
# 860 is taken as the circuit's overhead. This split is derived, not measured.
BINDER_GATES = (2031, 2036, 2036, 2047)
BINDER_GATES_PER_CHALLENGE, BINDER_GATES_OVERHEAD = 590, 860
CHALLENGES_BOUND = 8

def max_endoscalings(rank, nested=False):
    """The most endoscalings one step circuit holds at this rank."""
    overhead = NESTED_STEP_GATES_OVERHEAD if nested else STEP_GATES_OVERHEAD
    by_gates = (gate_budget(rank) - overhead) // STEP_GATES_PER_POINT
    by_constraints = (constraint_budget(rank) - STEP_CONSTRAINTS_OVERHEAD) // STEP_CONSTRAINTS_PER_POINT
    return min(by_gates, by_constraints)

def challenges_per_binder(rank):
    return (gate_budget(rank) - BINDER_GATES_OVERHEAD) // BINDER_GATES_PER_CHALLENGE

def min_binders(rank):
    """The fewest binder circuits that bind the ten challenges at this rank."""
    return math.ceil(CHALLENGES_BOUND / challenges_per_binder(rank))

def packed(fixed, rank):
    """How many circuits of this rank hold the fixed circuits, by first-fit decreasing
    packing of their gate counts. Merging circuits is a design change, not a parameter."""
    bins = []
    for g in sorted(fixed.values(), reverse=True):
        for i, b in enumerate(bins):
            if b + g <= gate_budget(rank):
                bins[i] = b + g
                break
        else:
            bins.append(g)
    return len(bins)

def fixed_counts(rank, packing):
    """(Fn, Fm): the fixed component counts, as today or with the fixed circuits packed."""
    if not packing:
        return NATIVE_COMPONENTS, NESTED_COMPONENTS
    return NATIVE_OTHER + packed(NATIVE_FIXED, rank), NESTED_OTHER + packed(NESTED_FIXED, rank)

def feasible(rank, En, Em, binders):
    return (En <= max_endoscalings(rank) and Em <= max_endoscalings(rank, nested=True)
            and binders >= min_binders(rank))

def gates_per_merge(binders, En, Em, nat, nes, per_child=4, extra=0):
    """Gates synthesized across every circuit of one merge, both sides."""
    native, nested = native_points(nes, per_child, extra), nested_points(nat, per_child, extra)
    native_steps = steps(native, En)
    nested_steps = steps(nested, Em)
    return (sum(NATIVE_FIXED.values()) + sum(NESTED_FIXED.values())
            + (native - 1) * STEP_GATES_PER_POINT + native_steps * STEP_GATES_OVERHEAD
            + (nested - 1) * STEP_GATES_PER_POINT + nested_steps * NESTED_STEP_GATES_OVERHEAD
            + CHALLENGES_BOUND * BINDER_GATES_PER_CHALLENGE + binders * BINDER_GATES_OVERHEAD)

def budget_report():
    print("rank  gates  endoscalings/step (native, nested)  binders  fixed circuits packed (native, nested)")
    for rank in (13, 14, 15, 16):
        print(f"{rank:4} {gate_budget(rank):6}  {max_endoscalings(rank):2}, {max_endoscalings(rank, True):2}"
              f"{'':24}{min_binders(rank):2}       {packed(NATIVE_FIXED, rank)} of {len(NATIVE_FIXED)}, "
              f"{packed(NESTED_FIXED, rank)} of {len(NESTED_FIXED)}")
    print("\nsmallest feasible proof at each rank (header 2 / header 4), with gates per merge:")
    for rank in (13, 14, 15, 16):
        for packing in (False, True):
            if packing and fixed_counts(rank, True) == fixed_counts(rank, False):
                continue
            Fn, Fm = fixed_counts(rank, packing)
            En, Em, b = max_endoscalings(rank), max_endoscalings(rank, True), min_binders(rank)
            r2, r4 = size(Fn, Fm, b, En, Em, rank, 2), size(Fn, Fm, b, En, Em, rank, 4)
            assert r2 is not None and r4 is not None
            g = gates_per_merge(b, En, Em, r2[1], r2[2])
            print(f"  rank {rank}, E {En}/{Em}, {b} binders, fixed {'packed' if packing else 'as today'}"
                  f" ({Fn}, {Fm}): {r2[0]} / {r4[0]} B; components {r2[1]} + {r2[2]}; {g:,} gates per merge")

CHECKED_IN = dict(Fn=17, Fm=14, binders=4, En=4, Em=4, rank=13, H=0)

def main():
    if len(sys.argv) > 1 and sys.argv[1] == "budget":
        budget_report()
        return
    if len(sys.argv) > 1 and sys.argv[1] == "search":
        target = int(sys.argv[2]) if len(sys.argv) > 2 else 5900
        Es = (1, 2, 3, 4, 5, 6, 8, 10, 12, 16, 20, 24, 32)
        grid = dict(Fn=range(13, 18), Fm=range(11, 15), binders=range(0, 9), En=Es, Em=Es,
                    rank=(13, 14, 15), H=range(0, 9), per_child=(3, 4, 5), extra=(-2, -1, 0, 1, 2))
        keys = list(grid)
        rows = []
        for combo in itertools.product(*grid.values()):
            kw = dict(zip(keys, combo))
            r = size(**kw)
            if r is None:
                continue
            t, nat, nes = r
            rows.append((t, nat, nes, combo))
        print(f"grid size {len(rows)}; total range {min(r[0] for r in rows)} .. {max(r[0] for r in rows)}")
        near = [r for r in rows if abs(r[0] - target) <= 50]
        print(f"within 50 B of {target}: {len(near)} combinations")
        # Which single-knob changes from the checked-in config at rank 14 reach the target region?
        print("\nnearest to target with at most two knobs changed from the checked-in configuration (rank forced to 14):")
        base = dict(CHECKED_IN); base["rank"] = 14; base.update(per_child=4, extra=0)
        found = []
        for r in rows:
            kw = dict(zip(keys, r[3]))
            changed = [k for k in keys if k != "rank" and kw[k] != base[k]]
            if len(changed) <= 2 and kw["rank"] == 14 and abs(r[0] - target) <= 100:
                found.append((abs(r[0] - target), r[0], {k: kw[k] for k in changed}))
        if not found:
            print("  none within 100 B of the target")
        for d, t, ch in sorted(found)[:15]:
            print(f"  {t} B  changes: {ch}")
        # The parts of the proof that no parameter in the grid touches.
        fixed = 19 * S + 2 * ((2 * P + 2 * S) + 2 * P + 5 * S + 2 * S + (P + 11 * S)) + 2 * (P + 2 * 14 * P + S) + 4
        print(f"\nparameter-independent part at rank 14 (19 instance scalars, both curves' reductions and batches, both IPAs, id): {fixed} B")
        print("minimum instance commitments (one step per side, no binders, smallest fixed component counts in the grid):",
              (15 + 0 + 1 + 4 + 11 + 1 + 5) * P, "B")
        print("\nplausible region (E <= 8 on both sides, H >= 2, rank 14, binders >= 1, checked-in batching constants):")
        pl = [r for r in rows if dict(zip(keys, r[3]))["En"] <= 8 and dict(zip(keys, r[3]))["Em"] <= 8
              and dict(zip(keys, r[3]))["H"] >= 2 and dict(zip(keys, r[3]))["rank"] == 14
              and dict(zip(keys, r[3]))["binders"] >= 1 and dict(zip(keys, r[3]))["per_child"] == 4
              and dict(zip(keys, r[3]))["extra"] == 0]
        best = min(pl)
        print("  minimum:", best[0], "B at", dict(zip(keys, best[3])))
        pn = sorted(r for r in pl if abs(r[0] - target) <= 50)
        print(f"  within 50 B of {target}: {len(pn)}")
        for r in pn[:10]:
            print("   ", r[0], dict(zip(keys, r[3])))
        return
    t, nat, nes = size(**CHECKED_IN)
    print("checked-in configuration:", CHECKED_IN, "->", t, "bytes; native/nested components", nat, nes)
    print("knob sensitivity from the checked-in configuration at rank 14:")
    for En in (4, 6, 8, 12, 16, 32):
        kw = dict(CHECKED_IN, rank=14, En=En, Em=En)
        print(f"  E={En:2d} both sides:", size(**kw)[0], counts(17, 14, 5, En, En))
    for b in (5, 3, 1, 0):
        print(f"  binders={b}, E=8 both:", size(**dict(CHECKED_IN, rank=14, En=8, Em=8, binders=b))[0])
    for H in (0, 2, 4, 8):
        print(f"  H={H}, E=8 both:", size(**dict(CHECKED_IN, rank=14, En=8, Em=8, H=H))[0])

if __name__ == "__main__":
    main()
