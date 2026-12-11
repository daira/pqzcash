#!/usr/bin/env bash
# Hinoki's benchmark of the IronwoodJoinSplit at several opening profiles, on one thread: the
# table of estimates/hinoki-variants.tsv.
#
#   hinoki-variants.sh run DIRECTORY BINARY [NAME...]
#   hinoki-variants.sh table DIRECTORY [NAME...] > hinoki-variants.tsv
#
# BINARY is the benchmark `recovery` of a clone of the prototype's branch (zcash/orchard#605)
# at the model's revision, with the patches for that revision under patches/orchard and
# patches/halo2 applied, built with `-C target-cpu=native`. `run` proves each profile twice,
# a warm-up and ten measured proofs each time: untraced, for the times, the proof's size, and
# the prover's peak of allocated bytes; and traced, with each line stamped as it arrives, for
# the stages. Its logs go into DIRECTORY, which must exist; with names it runs those profiles
# alone. `table` reads them, all of them or those of the profiles named. Run on an idle machine, on mains power.
#
# A profile is a name and the settings that differ from the benchmark's own, which are the
# masked compact ladder at rates 1/64 and 1/256, later folds of three variables, 18 bits of
# grinding on the queries, and 2^16 rows. The `layer-` profiles mask one more layer of the
# proof each, up to the full masking; only the last two ladders of masking, `masked` and
# `masked-compact`, are zero-knowledge. The `hybrid` profiles are the prover that keeps Pallas
# for the gates and runs the bit sum-check over the 64-bit field, with the binary relation's
# witness in columns of its own or not. The `rate` profiles are the hybrid and the prover with
# no masking at other rates of the first code, 1/16 to 1/128, with the rest of the profile as
# the benchmark's own. The `slack` profiles are the hybrid with an explicit slack below the
# Johnson bound for each code, which a later revision of the prototype takes after the rates,
# as `~14-10` for 2^-14 and 2^-10. The `tanuki` profiles are the Tanuki experiment's
# prover, which only the benchmark of its own branch has: with the hashes kept in the binary
# relation; with them as words over the 64-bit field, each XOR committed; with the XORs
# inlined into the word additions; and with the gates' advice substituted as well. Every
# other profile is the prover without either, which the benchmark's switch
# HINOKI_MASKED_AKITA=0 selects.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
LADDER=beep-mask-pallas-compact:6-8
FOLD=3
GRINDING=18
ROWS=16
PROFILES="masked-compact
masked HINOKI_LADDER=beep-mask-pallas:6-8
plain HINOKI_LADDER=beep:6-8
masked-compact-5-8 HINOKI_LADDER=beep-mask-pallas-compact:5-8 HINOKI_FOLD=4
plain-5-8 HINOKI_LADDER=beep:5-8 HINOKI_FOLD=4 HINOKI_GRINDING=16 HINOKI_ROW_LOG=17
masked-compact-rows15 HINOKI_ROW_LOG=15
masked-compact-rows17 HINOKI_ROW_LOG=17
layer-opening HINOKI_LADDER=beep-mask:6-8
layer-binary HINOKI_LADDER=beep-mask-binary:6-8
layer-gkr HINOKI_LADDER=beep-mask-gkr:6-8
layer-folds HINOKI_LADDER=beep-mask-folds:6-8
layer-pallas-bits HINOKI_LADDER=beep-mask-pallas-bits:6-8
hybrid HINOKI_MASKED_AKITA=1
hybrid-joined HINOKI_MASKED_AKITA=1 HINOKI_SEPARATE_BINARY=0
hybrid-rate16 HINOKI_MASKED_AKITA=1 HINOKI_LADDER=beep-mask-pallas-compact:4-8
hybrid-rate32 HINOKI_MASKED_AKITA=1 HINOKI_LADDER=beep-mask-pallas-compact:5-8
hybrid-rate128 HINOKI_MASKED_AKITA=1 HINOKI_LADDER=beep-mask-pallas-compact:7-8
hybrid-joined-rate16 HINOKI_MASKED_AKITA=1 HINOKI_SEPARATE_BINARY=0 HINOKI_LADDER=beep-mask-pallas-compact:4-8
hybrid-joined-rate32 HINOKI_MASKED_AKITA=1 HINOKI_SEPARATE_BINARY=0 HINOKI_LADDER=beep-mask-pallas-compact:5-8
hybrid-joined-rate128 HINOKI_MASKED_AKITA=1 HINOKI_SEPARATE_BINARY=0 HINOKI_LADDER=beep-mask-pallas-compact:7-8
hybrid-slack HINOKI_MASKED_AKITA=1 HINOKI_LADDER=beep-mask-pallas-compact:6-8~14-10
hybrid-slack-rate16 HINOKI_MASKED_AKITA=1 HINOKI_LADDER=beep-mask-pallas-compact:4-8~14-10
hybrid-slack-rate32 HINOKI_MASKED_AKITA=1 HINOKI_LADDER=beep-mask-pallas-compact:5-8~14-10
plain-rate16 HINOKI_LADDER=beep:4-8
plain-rate32 HINOKI_LADDER=beep:5-8
plain-rate128 HINOKI_LADDER=beep:7-8
tanuki-binary HINOKI_MASKED_AKITA=1 HINOKI_TANUKI=binary
tanuki-words HINOKI_MASKED_AKITA=1 HINOKI_TANUKI=full
tanuki-inlined HINOKI_MASKED_AKITA=1 HINOKI_TANUKI=full-inlined
tanuki-compact HINOKI_MASKED_AKITA=1 HINOKI_TANUKI=full-compact"

mode=$1
directory=$(cd "$2" && pwd)
case "$mode" in
run)
    binary=$3
    shift 3
    wanted=" $* "
    if command -v pmset > /dev/null && ! pmset -g batt | head -1 | grep -q 'AC Power'; then
        echo "not on mains power" >&2
        exit 3
    fi
    while read -r name settings; do
        if [ "$wanted" != "  " ] && [ "${wanted#* "$name" }" = "$wanted" ]; then
            continue
        fi
        # shellcheck disable=SC2086
        header=$(env HINOKI_LADDER=$LADDER HINOKI_FOLD=$FOLD HINOKI_GRINDING=$GRINDING \
            HINOKI_ROW_LOG=$ROWS $settings sh -c \
            'echo "ladder=$HINOKI_LADDER fold=$HINOKI_FOLD grinding=$HINOKI_GRINDING rows_log=$HINOKI_ROW_LOG"')
        for traced in "" traced; do
            log="$directory/variant-$name${traced:+-traced}.log"
            echo "== variant $name $header" > "$log"
            # shellcheck disable=SC2086
            env RAYON_NUM_THREADS=1 HALO2_BITZ_PROVE_TIMINGS=1 HALO2_BITZ_VERIFY_TIMINGS=1 \
                ${traced:+HALO2_FULL_BITZ_TRACE=1 HALO2_BITZ_OPENING_TIMINGS=1} \
                HINOKI_MASKED_AKITA=0 $settings \
                caffeinate -i -s "$binary" --bench 2>&1 |
                python -u -c 'import sys, time
for line in sys.stdin:
    sys.stdout.write(f"{time.perf_counter() * 1000:.3f} {line}")
    sys.stdout.flush()' >> "$log"
            echo "$name ${traced:-untraced} status ${PIPESTATUS[0]}" >&2
        done
    done <<< "$PROFILES"
    ;;
table)
    shift 2
    python "$here/hinoki-variants.py" "$directory" "$@"
    ;;
*)
    echo "usage: $0 run DIRECTORY BINARY [NAME...] | table DIRECTORY [NAME...]" >&2
    exit 2
    ;;
esac
