# MaQ

Executable semantics and verification of quantum programming languages in [Maude](https://maude.cs.illinois.edu).

The first member of the family is **MaQ#**, for Microsoft's [Q#](https://learn.microsoft.com/azure/quantum/qsharp-overview).
MaQ# reads Q# source files and supports symbolic execution, exact outcome distributions and LTL model checking.

The version described in the paper *MaQ#: Exact Execution and Model Checking of Q# Programs in Maude* is the release
[`spin27-artifact-v3`](https://github.com/SeMautiqs/MaQ/releases/tag/spin27-artifact-v3), archived on Zenodo as a Docker image
with the scripts of the evaluation ([10.5281/zenodo.25788887](https://doi.org/10.5281/zenodo.25788887)). The `main` branch
may contain later changes.

## Repository layout

| Path | Contents |
|---|---|
| `common/` | Quantum core shared by all languages: the exact complex numbers of [AS4QC](https://github.com/canhminhdo/as4qc) (git submodule) |
| `maqsharp/` | MaQ#: Q# syntax and semantics, front end, interactive tool, examples, tests and validation |
| `lean/` | Lean proofs of the soundness with symbolic amplitudes and of the uniqueness of the canonical form |

## Requirements

- Maude 3.5 or later
- For the validation against the Q# simulator only: Python 3 and `pip install qdk`

## Getting started

```
git clone --recurse-submodules https://github.com/SeMautiqs/MaQ.git
cd MaQ/maqsharp
maude -allow-files qsharp-io.maude
```

A first session, with a pair of entangled qubits and a loop that repeats until a measurement gives `One`:

```
Q#> open examples/tutorial.qs
Program loaded. Operations: AskZero Bell Dirty HTH HalfBell MayNotEnd NoPhaseFix Phase PhaseTwice Superdense Teleport UntilOne
Q#> dist Bell
  result: tup(One,One)   prob: 1/2
  result: tup(Zero,Zero)   prob: 1/2
Q#> check Bell ensures RES:Value == tup((Zero, Zero)) or RES:Value == tup((One, One))
  holds in all final states
Q#> mc UntilOne satisfies <> ended
  does NOT hold. Counterexample (applied rules):
    path:
    cycle: H M-Zero Reset-Zero
Q#> terminates UntilOne
  terminates with probability 1 (all reachable states can reach a final one)
```

The initial state can be symbolic. Here, one command proves that teleportation is correct for every input state, and
another one finds a fault, with values of the amplitudes for which it shows up:

```
maude -allow-files examples/symbolic.maude qsharp-io.maude
Q#> open examples/tutorial.qs
Q#> module SYMBOLIC
Q#> check Teleport (qb(0), qb(1)) in (q[0]: a . |0> + b . |1>) (q[1]: |0>) ensures qubitAt(QS:Qubit, 1) == a . |0> + b . |1>
  holds in all final states
Q#> check NoPhaseFix (qb(0), qb(1)) in (q[0]: a . |0> + b . |1>) (q[1]: |0>) ensures qubitAt(QS:Qubit, 1) == a . |0> + b . |1>
  does NOT hold. Counterexample:
    result: unit
    qubits: (q[0]: |1>) q[1]: a . |0> + (b * (-1,0,0,0)) . |1>
    it fails, e.g., for a = 1, b = (2,0,1,0)
```

**The [tutorial](maqsharp/TUTORIAL.md) explains all the commands step by step, in about 15 minutes.**

## Commands

| Command | Effect |
|---|---|
| `open f.qs` / `show` | load a Q# file / show the translation of its operations |
| `run Op` / `runnp Op` | final states, with or without path probabilities; and a warning if some execution gets stuck, with the statement |
| `dist Op` / `dist Op depth N` | exact distribution of the result, summing over all execution paths (up to 200 or N steps) |
| `check Op ensures cond` / `... depth N` | check `cond` on every final state (`QS:Qubit` = state, `RES:Value` = result); with `depth N`, on those reached in at most N steps. With symbolic amplitudes, a failure is confirmed with values of them, which are shown (see below); otherwise, the answer is `NOT proved` |
| `mc Op satisfies F` / `... depth N` | LTL model checking (with `depth N`, on the paths cut after N steps); propositions `ended`, `failed`, `returns(V)`, `qubit(N, V)`, `qubitPh(N, V)`, `entangled(N)`, `liveLE(K)` |
| `states Op` / `states Op depth N` | number of reachable states (in at most N steps) |
| `terminates Op` | whether `Op` terminates with probability 1: every reachable state of the graph without probabilities can reach a final state (needs a finite graph, so the classical loops must end). With symbolic amplitudes, for the values that give no branch probability 0 |
| `module M` | module used to parse arguments, states and conditions |
| `load f.txt` | run the commands of a file, one per line (blank lines and lines starting with `---` or `#` are skipped); a script can load other scripts |
| `quit` | exit |

An operation with parameters needs its arguments and an initial state: `Op (args) in state`. This works in `run`, `runnp`, `dist`,
`check`, `mc`, `states`, and `terminates`, and `depth N` always goes at the end. Each part can contain:

| Part | What can be written |
|---|---|
| Values | `true`, `false`; `3`, `-2`; `Zero`, `One`; `unit`; `str("a")`; `opv('PauliX)`; `dbl(r, s)`, the `Double` r + s π with rational `r` and `s`; `tup((One, 3))`; `arr((1, 2))` and `arr(7)` |
| `args` | values, and `qb(N)` for the qubit `N` of the initial state, separated by commas; an array of qubits is `arr((qb(0), qb(1)))` |
| `state` | `emp` (no qubits), or blocks such as <code>(q[0]: &#124;0>) (q[1]: &#124;0> + &#124;1>)</code>; entangled qubits share a block: <code>(q[0 1]: a . &#124;0> &#124;0> + b . &#124;1> &#124;1>)</code>; states do not need to be normalized |
| Amplitudes | `(n0,n1,n2,n3)`, i.e., n0 + n1 ω + n2 ω² + n3 ω³; `i`, `w` (ω), `r2` (√2); the symbolic constants of the working module; and, between parentheses, `- a`, `a * b`, `a + b`, `a ^*` (conjugate) |
| `cond` | `RES:Value` and `QS:Qubit` with `==`, `=/=`, `<`, `<=`, `>`, `>=` (the last four on integers); `qubitAt(QS:Qubit, N)`; `eqUpToPhase(W, W')` on vectors; `sameState(QS:Qubit, state)`; `and`, `or`, `not`, `implies` |
| `F` | the propositions `ended` (finished), `failed` (with a false assertion or a failed release), `returns(V)` (with result `V`), `qubit(N, W)` (qubit `N` is separated and in state `W`), `qubitPh(N, W)` (the same, up to a global factor), `entangled(N)`, `liveLE(K)` (at most `K` live qubits), with `~`, `/\`, `\/`, `->`, `<->`, `[]`, `<>`, `O` (next), `U`, `R`, `W` |

Every command also accepts `Op (args) in state` to start from given arguments and a given quantum state.

`runnp`, `check`, `states`, `terminates` and `mc` explore the state graph without probabilities, which is finite
for most programs, also with RUS loops. A classical value that grows without bound, such as a
counter of the attempts of a RUS loop (`Attempts` in `examples/rus.qs`), makes it infinite: use
`depth N` with `check`, `states` and `mc`, which then say whether the exploration was cut, and `dist`,
which has a default depth. With `depth N`, `mc` wraps each state with the number of steps left, so
that a path ends after N steps in a state that loops with the rule `cut`; the proposition `cut`
holds in such a state unless it is final.

## Supported Q# subset

- Operations and functions with parameters and return values, including implicit returns;
  operations passed as arguments (`op : Qubit => Unit`).
- `use` with `Qubit()`, `Qubit[n]` and tuples of qubits; `let`, `mutable`, `set` and assignments
  without `set` (`x += e;`); tuple patterns in `let`, `for` and parameters;
  tuples as the whole list of arguments (`f(p)` with `p = (a, b)`); `if`/`elif`/`else`; `for` over ranges
  and arrays; `while`, also with calls in the condition; `repeat`/`until`/`fixup`; `within`/`apply`; `fail`.
- Expressions on `Int`, `Bool`, `Result` and `Pauli`, including `/`, `%` and `c ? a | b`; `Double`
  expressions, kept exact as r + s pi (`PI()`, `IntAsDouble`, arithmetic); tuples; arrays with
  `Length`, concatenation, repetition (`[v, size = n]`) and slices (`a[i..j]`, `a[i..s..j]`,
  `a[i...]`, `a[...j]`, and with a step, also negative, `a[i..s...]`, `a[...s..j]`, `a[...s...]`).
- The `Adjoint` and `Controlled` functors on intrinsics and user-defined operations, including
  explicit specializations (`body`, `adjoint`, `controlled` and `controlled adjoint`, given as a
  block or as `self`, `auto`, `invert` or `distribute`).
- Intrinsics `I X Y Z H S T CNOT CY CZ SWAP CCNOT M Reset ResetAll MResetZ MResetEachZ MeasureEachZ
  ApplyToEach`; rotations `Rx Ry Rz R1 R` by multiples of pi/4 (pi/2 for `Rx` and `Ry`, and
  for `Rz` under `Controlled`), which are exact in the ring of AS4QC; and the library operations `Measure` (Pauli measurements, also joint),
  `ApplyControlledOnInt`, `ApplyControlledOnBitString`, `MResetX`, `Head`, `Tail`, `Rest`, `Most` and `Relabel`, defined in Maude.
- Assertions with `Fact(c, msg)`: a false one ends the execution with the result `assertionFailed`,
  which `run`, `dist` and `check` report (any `check` fails on it) and which the LTL proposition
  `failed` observes (`examples/assertions.qs`).
- Releasing a qubit that is not in |0⟩, a runtime error in Q#, ends the execution with the result
  `releaseFailed`, which is reported in the same way.
- Executions that get stuck, at an unsupported construct, at a test on symbolic amplitudes that the
  equations do not decide (a release or a `CheckZero`), or at another runtime error of Q# (a division
  by zero, an index out of range, a gate on repeated qubits), are always reported; `check` and `mc` then
  answer `NOT proved`. With symbolic amplitudes, this is also the answer if a property with negated equalities of states
  (`not`, `=/=`, `~`, or the left of an implication) or with `entangled` does not fail, since an equality that the equations do not prove may hold for some values.
- The values shown in a counterexample with symbolic amplitudes are not normalized: `a = 1, b = (2,0,1,0)` stands for these
  values divided by √6. This is only correct if every vector of the initial state and of the condition is homogeneous in the
  amplitudes and their conjugates, as `a . |0> + b . |1>`. For others, such as `a . |0> + |1>`, a failure is reported as `NOT proved`
  (`validation/homogeneity.txt`).
- `Int` values are unbounded and `Double` values are exact, so programs that depend on overflow or on
  rounding behave differently from the QDK.
- The diagnostics `CheckZero` and `CheckAllZero`, which say whether qubits are in |0⟩ with certainty
  without measuring them (the Quantum Katas use them to compare operations).
- Namespaces: names are resolved as in Q#, with qualified names (also as values), `open` and
  `import` (of namespaces and of items, also with `as`) and the current namespace. A callable
  keeps its name unless another namespace, or the library, declares one with the same name; then it is called
  `N::X` (`run N.X` also finds it). `internal` and `export` are accepted and ignored.
- Other diagnostics (`Message`, `DumpMachine`) and attributes are ignored.

- Strings and interpolated strings (`$"a{e}b"`), lambdas (`x -> e`, `q => H(q)`), partial application
  (`F(_, 1)`), bitwise operators (`&&& ||| ^^^ ~~~ <<< >>>`), `^`, hexadecimal, octal and binary
  literals, typed declarations (`let x : Int = …`), `if` as an expression and `for` over ranges with a
  step, plus the library functions `AbsI MaxI MinI BitSizeI IndexRange IsEmpty Repeated Reversed Enumerated Mapped Fold
  BoolArrayAsInt ResultArrayAsInt IntAsBoolArray ResultArrayAsBoolArray
  BoolArrayAsResultArray ApplyXorInPlace` and the operation `DrawRandomInt`; `ApplyToEach` and its variants as values (e.g.,
  `ApplyToEachCA(H, _)`), and `Adjoint` and `Controlled` on closures.

Not supported: rotations by other angles, `BigInt`, user-defined types, generics, `break`/`continue`,
copy-and-update expressions (`w/=`) and blocks `{ ... }` used as statements.

## Tests and validation

```
cd maqsharp
./tests/run-all.sh                  # object-level tests
./tests/run-tool.sh                 # a session of the interactive tool
python3 tests/tutorial.py           # the sessions of the tutorial
python3 validation/validate.py      # comparison with the Microsoft QDK simulator
python3 perf/run_perf.py            # scalability on GHZ(n) and Grover(n)
python3 validation/random_programs.py 1 1000               # state vectors of random programs
python3 validation/samples.py QSHARP_REPO                  # coverage of the official Q# samples
python3 validation/katas.py QSHARP_REPO/katas/content      # differential testing on the Quantum Katas
```

The validation runs each operation on the QDK simulator and compares the observed frequencies with the exact
distribution computed by MaQ#. All 73 operations currently agree, including Deutsch–Jozsa,
Bernstein–Vazirani, Grover (2 and 3 qubits), superdense coding, entanglement swapping, the
rotations of `validation/rotations.qs` (with a three-qubit QFT), the explicit specializations of
`validation/specializations.qs`, Shor's nine-qubit code on all
single-qubit errors (`examples/shor.qs`) and the constructs of `validation/extensions.qs`. On the official Q# repository
([microsoft/qsharp](https://github.com/microsoft/qsharp), commit `0e58afc`), 53 of the 72 samples
run (49 of them can be compared with the simulator, and agree), and the reference solutions of 110 of the 128 automatically testable exercises of the 27 Quantum Katas
agree with the simulator on all their inputs and none disagrees; of the other 18, 17 use rotations or library operations outside the subset (10 of them in the QFT kata) and one exceeds the time limit.

`examples/shor-checks.txt` proves with `check`, for a symbolic input state and for the basis states
(the symbolic constants are nonzero), that Shor's code corrects
each of the 27 single-qubit Pauli errors and releases its eight auxiliary qubits clean: start the
tool with `maude -allow-files examples/symbolic.maude qsharp-io.maude` and run
`load examples/shor-checks.txt`.

Design notes are in `maqsharp/DESIGN.md`.

## License

MaQ is released under the [MIT License](LICENSE). The `common/as4qc` submodule is a separate
project by Canh Minh Do, also released under the MIT License (see `common/as4qc/LICENSE`).
