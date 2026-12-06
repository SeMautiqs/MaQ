# Comparison with AutoQ 2.0

The six repeat-until-success programs of the AutoQ 2.0 benchmarks (TACAS 2025;
`benchmarks/TACAS25/RUS` of https://github.com/fmlab-iis/AutoQ, commit 7eed39a,
MIT license),
translated gate by gate into Q# by `qasm2qs.py` (`rus.qs`; `qb[0]` is `anc` and
`qb[1]` is `t`).

`checks.txt` checks, from the symbolic input `a|0> + b|1>` of the module
`SYMBOLIC`, that the target ends in the image of the input given by the
postconditions of AutoQ, up to a global factor. Figure10a and Figure10c are
checked twice: with the original postconditions, which AutoQ also rejects, and
with the corrected ones (`post_corrected.hsl`).

    maude -allow-files examples/symbolic.maude qsharp-io.maude < validation/autoq/checks.txt

The whole state graph of each program is explored: the canonical form divides
out the gcd in Z[w] of the amplitudes (e.g., the factor 1+2i that each failed
iteration multiplies the state by) and fixes the remaining unit, so every
failed iteration returns to the same states. The graphs have 20 to 79 states
from a basis state, e.g.:

    states Figure10c (qb(0), qb(1)) in (q[0]: |0>) (q[1]: |0>)

AutoQ is run as `autoq ver pre.hsl circuit.qasm post.hsl` in each directory.
