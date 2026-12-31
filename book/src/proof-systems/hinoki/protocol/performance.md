# Application Circuits and Reported Performance

The standard Orchard Action's variable-base multiplication uses the Halo 2 affine double-and-add
gadget. Its incomplete rounds use the Eisenträger–Lauter–Montgomery two-slope formula for $2A + P$,
eliding the intermediate $y$ coordinate of $A + P$. The final rounds use complete addition.
Ironwood's $[\mathsf{ivk}] \, g_d$ uses incomplete ELM steps in the main loop and complete
operations at the boundaries. Its fixed-base multiplications, including Sinsemilla blinding, use
four-bit windows and complete addition in the last offset-correcting window.

A Bonsai payment checks the signature in the JoinSplit proof. A key switch uses one authorization
proof per transaction, one validity proof per Ironwood JoinSplit, and one proof per group of closed
Orchard inputs. At least one Ironwood JoinSplit is required. All proofs bind the same key commitment
and transaction digest.

## Bonsai payments

The [benchmark](https://github.com/zakura-core/common/blob/main/crates/hinoki/docs/Hinoki.pdf) ran
on an M3 Pro with 12 Rayon workers. For each payment size, it reused the key and authorization and
measured 30 proofs after one warm-up. Proving includes serialization. Proof sizes vary with the
number of Merkle siblings. One kB is 1,000 bytes.

| Payment | Median proving | Median decoding and verification | Mean proof size |
| --- | ---: | ---: | ---: |
| 2×2 | 303.4 ms | 38.6 ms | 68.1 kB |
| 5×5 | 414.3 ms | 59.4 ms | 72.6 kB |

The study's own measurements are in [Hinoki's Measurements and
Estimates](../measurements.md#in-the-zakura-repository). They time the application statements on one
worker, at the revision that the model records.
