# MaQ#: Q# in Maude — design notes

Executable operational semantics of a fragment of Q#, built on exact quantum
states whose amplitudes use the complex numbers of AS4QC (Canh Minh Do, JAIST).

## Quick start

```
maude -allow-files qsharp-io.maude
Q#> open examples/bell.qs
Q#> run Main
Q#> check Main ensures RES:Value == (true).QBool
```

With symbolic amplitudes:

```
maude -allow-files examples/symbolic.maude qsharp-io.maude
Q#> open examples/teleport.qs
Q#> module SYMBOLIC
Q#> check Teleport (qb(0), qb(1)) in (q[0]: a . |0> + b . |1>) (q[1]: |0>) ensures eqUpToPhase(qubitAt(QS:Qubit, 1), a . |0> + b . |1>)
```

Commands (in all of them, `Op` also admits the form `Op (args) in state`):

| Command | Effect |
|---|---|
| `open f.qs` / `show` | load a program / show the translation of its operations |
| `run Op` | distinct final states, with the probability of **one** path; and a warning if some execution gets stuck, with the statement |
| `runnp Op` | the same without probabilities: finite graph even with RUS loops |
| `dist Op` | **exact distribution** of the result: adds up all paths, up to 200 steps, and reports the unexplored and the stuck mass |
| `dist Op depth N` | the same, exploring paths of up to N steps |
| `check Op ensures cond` | `cond` in all final states; `QS:Qubit` is the state and `RES:Value` the result. A final state in which `cond` does not reduce to `true` is a counterexample; with symbolic amplitudes, only if `cond` also fails for some values (see below) |
| `mc Op satisfies F` | LTL model checking of `F` |
| `states Op` | number of reachable states (mode without probabilities) |
| `terminates Op` | almost-sure termination: whether every reachable state (mode without probabilities) can reach a final state |
| `check ... depth N` / `states ... depth N` / `mc ... depth N` | the same, on the states reachable in at most N steps; they report whether more states are reachable (infinite state graphs, e.g. a RUS loop with a counter); `mc` model checks a copy of the working module whose rules act on `< C, F >`, with `F` the steps left and the configuration frozen |
| `module M` | working module (must extend `QSHARP-PROPS`) |
| `load f.txt` | run the commands of a file, one per line; blank lines and lines starting with `---` or `#` are skipped. The commands are echoed after the prompt and run before the pending ones, so scripts can be nested |
| `q` / `quit` | exit |

LTL propositions: `ended`, `returns(V)`, `qubit(N, V)`, `qubitPh(N, V)` (up to phase),
`entangled(N)` and `liveLE(K)` (at most K live qubits).

## Files

| File | Contents |
|---|---|
| `qsharp-syntax.maude` | `QSHARP-SYNTAX`: syntax only; does not depend on the quantum states |
| `qsharp-semantics.maude` | `QSHARP-SEMANTICS`: configuration, equations and rules |
| `qsharp-state.maude` | `MAQ-STATE`: exact projective states, gates, measurement, `qubitAt`, `eqUpToPhase` |
| `qsharp-props.maude` | `QSHARP-PROPS`: entry point for properties |
| `qsharp-mc.maude` | `QSHARP-MC`: atomic propositions for the model checker |
| `../common/as4qc/` | AS4QC, as a git submodule, unmodified (only its module `CPX` is used) |
| `qsharp-io.maude` | interactive tool: I/O command loop |
| `frontend/qsharp-lexer.maude` | lexer on `String`, run before `tokenize` |
| `frontend/qsharp-surface.maude` | signature of the Q# surface syntax and of the commands, and grammars with bubbles built at the metalevel |
| `frontend/qsharp-translate.maude` | metalevel translation from the surface syntax into `QSHARP-SYNTAX` |
| `examples/` | `bell.qs`, `teleport.qs`, `ghz.qs`, `rus.qs`, `functors.qs`, `random.qs`, `errors.qs` and `symbolic.maude` |
| `tests/` | object-level tests (`run-all.sh`) and a session of the tool (`run-tool.sh`) |
| `validation/` | `validate.py` with `validation.qs`, `algorithms.qs` and `extensions.qs`: comparison with the official Q# simulator; `samples.py` and `katas.py`: coverage on the official samples and Quantum Katas |
| `perf/` | `run_perf.py`: scalability on GHZ(n) and Grover(n) |

## Supported subset

- Declarations `operation 'F (p : T, ...) : T { ... }`. Types are annotations only.
- Statements: `use 'q = Qubit() ;`, `let`, `mutable`, `set`, `set +=`, `if`/`else`,
  `for 'i in a .. b { }`, `for 'q in 'qs { }`, `while`, `repeat { } until c ;`,
  `repeat { } until c fixup { }` and `return`.
- Arrays: `[e1, e2]`, `'qs[i]`, `Length('qs)` and `use 'qs = Qubit[n] ;`.
- Pure expressions: `Int`, `true`/`false`, `Zero`/`One`, `+ - *` and the comparisons
  `eq neq lt le gt ge`, which correspond to `== != < <= > >=`; also `and`, `or` and `not`.
- Intrinsics: `I X Y Z H S T CNOT CY CZ SWAP CCNOT M Reset ResetAll`.
- Calls to user-defined operations with parameter passing and return values.
- Functors: `Adjoint` and `Controlled` on intrinsics and on user-defined operations,
  nested and combined (`Controlled Adjoint S`), and `within { } apply { }`.

The front end accepts a larger surface syntax and reduces it to this core (see below): tuples,
slices, assignments without `set`, implicit returns, and operations as arguments; library operations such as
`Measure` are defined in the semantics.

**Key restriction:** a call (`Call`) is not an expression. It can only appear at the
root of a statement: `'H('q) ;`, `let 'r = 'M('q) ;`, `set 'x = 'F(...) ;`
or `return 'F(...) ;`. Hence conditions are pure, and the grammar guarantees it.

## Front end: from Q# source to Maude

1. **Reading**: the file is read with `FILE` (`openFile`, `getLine`, `closeFile`).
2. **Lexer**: splits operators written together (`0..n-1`, `a==b`), removes `//` comments and keeps strings.
3. **Parsing**: `metaParse` in `QSHARP-GRAMMAR`. This grammar is the `QSHARP-SURFACE-SIGN` signature
   plus a `Bubble (1 1)` token for identifiers, with keywords excluded.
   The surface syntax is plain Q#: `==`, `<`, `elif`, `namespace`, `import`, `@EntryPoint()`, `is Adj + Ctl`.
4. **Translation** into `QSHARP-SYNTAX`. Besides renaming, it desugars:
   - Calls inside expressions: they are extracted into temporaries `$t0, $t1, ...`, from left to right.
     In `repeat-until`, the prologue of the condition is placed at the end of the body.
     In a `while`, it is placed at the start of the body, under a flag, so that it is executed again in
     each iteration: `while c { B }` becomes `mutable $t = true; while $t { P; if c' { B } else { set $t = false; } }`,
     where `P` are the calls of `c`.
   - `elif` becomes `else { if }` and `set x -= e` becomes `set x = x - e`.
   - Names are resolved first (`resolve`): qualified names, with namespace aliases, then the
     current namespace, the items imported in it and the namespaces opened or imported in it.
     A callable keeps its name X unless another namespace declares a callable X too or X is a
     library callable (`libName`); then it is called `N::X`. Other names (library callables, variables) do not change, and the
     semantics never sees a namespace.
   - `function F` becomes `operation F` plus the declaration `isFunction(F)`; `@EntryPoint()`, `internal`, `export` and characteristics (`is Adj + Ctl`) are ignored.
   - `Fact(c, msg)` becomes `assert c ;`, which ends the execution with `assertionFailed` if c
     is false. Calls to `Message`, `DumpMachine` and `DumpRegister` are dropped; qualified names
     (`Std.Diagnostics.DumpMachine`) keep only their last component.
   - Assignments without `set` (`x = e;`, `x += e;`) become `set` statements, and the
     expression at the end of the body of an operation or a function with a result (or of the
     branches of a final `if`) is returned. At the end of any other block it is a statement.
   - `ApplyToEach(Op, qs)` becomes a `for` loop; tuple patterns in `let` and `for` become a
     temporary and projections; `use (a, b) = (Qubit(), Qubit());` becomes two `use`s.
   - Slices `a[i..j]`, `a[i...]` and `a[...j]` become `slice`, `sliceFrom` and `sliceTo`, and those
     with a step, also with open ends, `sliceStep`; `/` and
     `%` become `quo` and `rem`, and `c ? a | b` becomes `cond`.
   - Q#'s `+` becomes `plus`, which adds integers and concatenates arrays (Maude's `+` on `INT`
     is commutative and cannot be used for arrays).
6. **Lexer details.** Grouping parentheses with a comma at the top level are tuples: the lexer
   writes the keyword `tuple` in front of them, which avoids ambiguities with Maude's own
   parentheses. It also removes attributes (`@Test()`) and rewrites interpolated strings `$"a{e}b"` as
   `("a" + $str(e) + "b")`; `$str` becomes `tostr`, and `+` on strings concatenates.
7. **Library operations.** `Measure` (joint measurement in a product of Pauli bases) is given by
   two rules, `Measure-Zero` and `Measure-One`, in `QSHARP-SEMANTICS`: `_.MP` in `MAQ-STATE`
   rotates the measured qubits to the Z basis (H for X; Sdg and H for Y), joins their blocks,
   keeps the terms whose parity is the result, and rotates back; the rotated state is memoized,
   so the two rules compute it once. `ApplyControlledOnInt` and `ApplyControlledOnBitString`
   (with their adjoint and controlled versions) and `Head`, `Tail`, `Rest`, `Most` are equations
   of `QSHARP-SEMANTICS`; `MResetX`, `MResetZ`, `MResetEachZ` and `MeasureEachZ` are equations
   in `QSHARP-SYNTAX`. `Relabel` is a rule that uses `_.Relabel` of `MAQ-STATE`: it renames the indices
   of the blocks, which are neither joined nor split, without applying gates.
5. **Execution**: `metaSearch` on `upModule(M)`, with `M = QSHARP-PROPS` or the module chosen with `module`.
   The arguments, the state and the condition of a command are bubbles parsed in `M`.

`QSHARP-SYNTAX` cannot share a module with `META-LEVEL`: since `Qid < Exp`, `_,_` and `_[_]`
clash with those of `META-TERM`. This is why the front end works only at the metalevel.

## Validation against the Q# simulator

`python3 validation/validate.py [shots]` (requires `pip install qdk` and `maude` in the PATH)
runs each operation in the official Q# simulator and compares it with the exact distribution
given by `dist`. For each result it computes z = (k − Np)/√(Np(1−p)). A case fails if some
|z| > 4, if a result with probability 0 shows up, or if one with probability 1 is missing.

With 4000 shots, **all 35 operations agree**. They include cases with
irrational probabilities, such as H T H, which yields One with (2−√2)/4, joint distributions,
Controlled S/T, teleportation of a prepared state, RUS, Deutsch–Jozsa, Bernstein–Vazirani,
Grover (2 and 3 qubits), superdense coding and entanglement swapping.

## Design of the semantics

- Configuration: `{(qstate: Q) (code: S) (env: Env) (decls: D) (next: N) (prob: P) (result: V) (isEnd: B)}`.
  `code:` is the rest of the program to be executed: statements and auxiliary items.
- **Rules**: gates, `M` and `Reset`; each quantum step is a state. `M` branches
  into `M-Zero` and `M-One`, prunes the branches with probability 0 and multiplies `prob:`.
- **Equations**: the whole classical part (environments, blocks, calls, `return`).
- Q# allows shadowing, so environments are stacks of bindings: a declaration pushes a binding,
  and lookups and `set` use the innermost one. Scopes use `restore(Env)`, which pops the
  bindings pushed since the block was opened. Calls use `frame(Env)`.
- `use` inserts `release(N)` at the end of the block. If the qubit is separated and in |0⟩,
  it is removed from the state; otherwise the execution ends with the result `releaseFailed`
  (a runtime error in Q#), which `check` always reports and `failed` observes. With symbolic
  amplitudes, if the equations do not decide whether the qubit is in |0⟩, the execution gets
  stuck at the release, and the same holds for `CheckZero` and `CheckAllZero`. `check` and `mc`
  answer `NOT proved` when some execution gets stuck, so the runs of every value of the
  amplitudes are among those they explore (`validation/soundness.txt`).
- An expression whose evaluation is an error in Q# (`1 / 0`, an index out of range) has no value: it is
  not a term of sort `Value`, and neither is an array or a tuple that contains it (`arr` and `tup`
  give a `Value` only on a `ValList`). The configuration that needs it is not well sorted or matches
  no equation, so the execution gets stuck. The patterns of the analyses use variables of the kinds
  to see these configurations (`validation/errors.txt`).
- A block is divided by the symbolic constants common to all the monomials of its amplitudes, and its
  indices are sorted (`symf`, `sortB`). Common sums, such as `a + b`, are not divided out, so `==` can
  fail on equal symbolic states. When `check` or `mc` fail with symbolic amplitudes, they repeat the
  analysis with some values of them that satisfy the ground equations of the module, those of the form
  `e = 1` up to a common factor, and with the equalities of states up to a global factor
  (`sameState`, `eqUpToPhase`). They answer `does NOT hold` with the values if it also fails, and
  `NOT proved` otherwise (`validation/two-qubits.txt`).
- `repeat` and `while` run one iteration at a time and place the loop again after the
  `restore`, so `code:` does not grow.
- When a qubit is released, `next:` becomes the first free index according to the live qubits.
  States are canonical, and a `use` inside a loop does not make the graph infinite.
- Two modes: `run`/`runWith` accumulate the path probability in `prob:`;
  `runNP`/`runWithNP` fix it to `untracked`. With repeat-until-success, the former yields an
  infinite state space (1/2, 1/4, ...) and the latter a finite one, suitable for model checking.
- **Functors**:
  - `Adjoint Op` runs `adj(body)`: reverse order, each call with `Adjoint`, and `for` loops
    traversed backwards. Classical bindings and initial `use`s are kept in front; the
    adjoint of what follows a statement is a `block`, so those bindings do not shadow the
    variables of the statement.
  - `Controlled Op(ctrls, args)` runs `ctl(body, ctrls)`: each call to an operation in the body
    (also inside loops, in `return C ;`, and when its value is bound) receives the controls. Calls to
    functions do not: `ctl` marks each call with `CtlCall`, which is resolved with `isFun` once the
    callable is known. Nested `Controlled`s join their control lists.
  - Explicit specializations are translated into extra declarations (`adjBody`, `adjSelf`,
    `ctlBody`, `ctlAdjBody`, `ctlAdjSelf`, `ctlAdjInvert`, `ctlAdjDistribute`); `adjOf`,
    `ctlOf` and `ctlAdjOf` use them when present and otherwise generate the specialization,
    with the Q# defaults: `controlled adjoint` distributes an explicit adjoint and otherwise
    inverts an explicit controlled body. The control register of a controlled body is bound
    with `let`. `validation/specializations.qs` checks each case against the QDK.
  - Normalization: `Adjoint Adjoint C = C` and `Adjoint Controlled C = Controlled Adjoint C`.
  - `within {A} apply {B}` runs as `A; B; adj(A)`, each part in its own scope.
- **Exact projective states** (`qsharp-state.maude`): amplitudes are elements of Z[ω], ω = e^{iπ/4},
  written as the 4-tuples `(a,b,c,d)` of AS4QC, possibly multiplied by symbolic constants of sort
  `NzCpx` (e.g. `a`, `b` with `a * a ^* + b * b ^* = (1,0,0,0)`). A block `(q[NL]: V)` stands for
  V/‖V‖, so states are never normalized: H is applied as [[1,1],[1,−1]] and the state after a
  measurement is just PV. Normalizing would take amplitudes out of the ring: after measuring a
  result with probability (2−√2)/4 one would have to divide by sin(π/8).
- **Canonical form** of each block, which keeps state graphs finite: the gcd in Z[ω] of the
  amplitudes is divided out (Euclid's algorithm with the norm; 2 and √2 first, as a fast path),
  the unit that remains is fixed (the power of 1+√2 that minimizes the sum of the squares of all
  the integers, and the power of ω that makes the coefficient of the smallest ket
  lexicographically largest), and every qubit that is not entangled with the rest of its block
  is split into its own block.
- **Exact probabilities** in Q(√2): p = ⟨PV,PV⟩/⟨V,V⟩, printed as `r + s *Sqrt2` with r, s rational.
- **Rotations**: `Double` values are kept exact as `dbl(r, s)` = r + s pi with r, s rational, so
  `PI()`, literals, `IntAsDouble` and the arithmetic need no floats (comparisons use a rational
  approximation of pi). A rotation by k pi/4 is a gate over Z[w]: R1 = diag(1, w^k) for any k;
  Rx, Ry, Rz need k even (entries Sqrt(2) cos, Sqrt(2) sin with scale s = 1, and w^(-+k/2)); an odd
  Rz without controls is applied as diag(1, w^k), up to its global phase, and is stuck under
  `Controlled`. `Adjoint` negates the angle; `R(PauliI, t)` is a global phase, which under
  `Controlled` is R1(-t/2) on the last control.
- **Generic applier of controlled gates** `applyU(Q, ctrls, t, U)`: k controls in arbitrary
  positions. A gate is `g(m00, m01, m10, m11, s)`, the matrix M/√2^s; terms whose controls are
  not all 1 are multiplied by √2^s, so that both branches have the same scale. It first joins
  the qubits involved into one block. All the gates (X, Y, Z, H, S, T, S†, T†, CNOT, CY, CZ,
  CCNOT, SWAP and `Controlled`) use it.
- **Exact distribution** (`dist`): the execution **tree** is traversed with `metaApply`, rule by
  rule, using the labels given by `getRls` on the flattened module. `search` is not enough because
  it merges identical configurations: in Bell, paths 00 and 11 end up equal and it would give 1/2
  instead of 1. Each leaf adds its `prob:` to its result (`.+` in the working module, so it
  works with symbolic amplitudes). Exploration stops after 200 steps (or N with `depth N`)
  and the rest is reported.
- **Model checking**: `QSHARP-MC` adds the propositions (final and stuck states are deadlocks, which
  the model checker treats as self-loops; counterexamples show them as `end` and `stuck`). The tool joins it at the metalevel with the working module and runs
  `modelCheck` in the mode without probabilities.
- **Almost-sure termination** (`terminates`): in the mode without probabilities, the only
  branching is that of measurements, and branches with probability 0 are pruned, so the
  reachable states form a finite Markov chain (when the graph is finite). In a finite Markov
  chain, a set of states is reached with probability 1 iff it is reachable from every reachable
  state (Baier and Katoen, Principles of Model Checking, Sect. 10.1). `terminates` collects the
  reachable states with `metaSearch`, computes the successors of each one once, and grows the set
  of states that can reach a final state backwards from the final ones until it no longer
  changes, so it costs about twice as much as `states`; it reports the first statement of a
  state that is not in the set. Unlike `mc ... <> ended`, it is not
  refuted by paths of probability 0, such as the one in which a RUS loop always fails. With
  symbolic amplitudes, it assumes that the branch probabilities that do not reduce to 0 are
  nonzero. It needs a finite state graph (it does not accept `depth N`).
- Entry points: `run(Decls, 'Main)`, or `runWith(Decls, 'Op, args, initialState, nextIndex)`
  to start from symbolic states.

Programs are written in modules that import **only** `QSHARP-SYNTAX`. The
`NatList` juxtaposition `__` falls into the same kind as `Exp` and
would cause parsing ambiguities.

## Test results

- **Bell**: the result is always `true` (correlated measurements) and the qubits are released.
- **Teleportation** with symbolic `a|0⟩+b|1⟩`: the target receives the state in all
  branches. The branch m1=m2=One computes `-(a|0⟩+b|1⟩)`, which the canonical form turns into
  `a|0⟩+b|1⟩`, so teleportation has no counterexamples both with `==` and with `eqUpToPhase`.
- **Calls**: `CountOnes(3)` with random bits gives 0, 1, 2 or 3.
- **GHZ** with `Qubit[3]`: the state before measuring is (|000⟩+|111⟩)/√2 and the number of ones is always 0 or 3.
- **Functors** (`functors.qs`):
  - `Adjoint` undoes user-defined operations, also with loops.
  - `Controlled X` is CNOT and, with two controls, Toffoli.
  - `Controlled` works on user-defined operations.
  - `within {H} apply {Z}` gives X.
  - T⁴ = Z, and `Adjoint T`/`Adjoint S` undo T and S.
- **Exact distribution**:
  - Bell: `true` with probability 1.
  - Three random bits (`random.qs`): 0, 1, 2 and 3 ones with 1/8, 3/8, 3/8 and 1/8, whereas
    `run` shows each path with 1/8.
  - RUS: `One` with 1 − 2⁻⁶⁶ and 2⁻⁶⁶ unexplored.
  - Symbolic teleportation: 1, thanks to |a|²+|b|²=1.
- **LTL**:
  - Bell satisfies `<> returns(true)` and `[] liveLE(2)`, and does not satisfy `[] ~ entangled(0)`.
  - Teleportation satisfies `<> [] qubitPh(1, a|0⟩+b|1⟩)`.
  - In RUS, `<> ended` **fails** with the cycle `H M-Zero Reset-Zero`. It is a path with
    probability 0 that LTL without fairness does not discard, whereas `dist` gives 1. It is a good
    example of why both views are needed.
- **Loops**: `while` gives 3. RUS in `runNP` mode has 5 states and the result is always `One`.
  The `fixup` sees the body variables and the qubit is released.

## Known limitations and next steps

1. With symbolic amplitudes, the canonical form relies on the equations of the working module,
   and input states are written unnormalized (`|0> + |1>` for |+>).
2. `run` still shows the probability of a single path; `dist` gives the distribution.
   LTL without fairness: termination properties of RUS loops fail because of paths with
   probability 0. Fairness or a probabilistic logic is still missing.
3. Missing from the subset: rotations by angles other than multiples of pi/4 (pi/2 for Rx, Ry,
   and controlled Rz), `BigInt`, user-defined types, generics, `break`/`continue`, copy-and-update
   expressions (`w/=`) and blocks `{ ... }` used as statements. Lambdas and partial application
   are closures (`lam`, `clo`, `cv`); the front end turns `F(_, e)` into a lambda. Inside a `Controlled`
   it is not checked that the body does not measure, which Q# forbids. Calls inside
   expressions are only supported through the front end, which extracts them into temporaries.
4. More informative LTL counterexamples: currently only the applied rules are shown.
5. More precise front-end error messages: currently the token is reported, not the rule.
