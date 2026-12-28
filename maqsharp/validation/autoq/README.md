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
with the corrected ones (`post_corrected.hsl`). The basis states, which are not
instances of the symbolic input (`a` and `b` are nonzero), are checked separately.
The expected output is `holds` in all the checks but the 4th and the 7th.

    maude -allow-files examples/symbolic.maude qsharp-io.maude < validation/autoq/checks.txt

The whole state graph of each program is explored: the canonical form divides
out the gcd in Z[w] of the amplitudes (e.g., the factor 1+2i that each failed
iteration multiplies the state by) and fixes the remaining unit, so every
failed iteration returns to the same states. The graphs have 20 to 79 states
from a basis state, e.g.:

    states Figure10c (qb(0), qb(1)) in (q[0]: |0>) (q[1]: |0>)

`ltl.txt` model checks, for each program with input I and expected output O (the
corrected one for Figure10a and Figure10c),

    (<> [] qubitPh(1, O)) \/ ([] <> qubitPh(1, I))

i.e., every run ends in the output or restores the input infinitely often. It
also covers the runs that never leave the loop, which `check` does not see. Then,
`terminates` proves that each program ends with probability 1. The
last three commands use `rus-fault.qs`, Figure8 with a loop that, after a failed
attempt, only resets the data qubit: `check` holds, `mc` gives a counterexample, and `terminates` fails.

    maude -allow-files examples/symbolic.maude qsharp-io.maude < validation/autoq/ltl.txt

AutoQ is run as `autoq ver pre.hsl circuit.qasm post.hsl` in each directory.
