# Security

The parameter analysis uses BEEP Theorem 4.6 and list-decoding cutoffs inside the Johnson radius.
The agreement thresholds are the square root of the effective code rate, which counts each lane's
occupied prefix, plus a slack for each stage.

Key switch authorization uses $2^{14}$ rows, code rates 1/16 and 1/128, slacks of 1/4,096 and
1/1,024, and 13 bits of query grinding. The other keys in [Sizes and Parameter Choices](sizes.md)
use $2^{16}$ rows, code rates 1/64 and 1/256, slacks of 1/16,384 and 1/1,024, and 18 bits of query
grinding.

The 128-bit target applies to each round. It gives no end-to-end security bound for the protocol.
