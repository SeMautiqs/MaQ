# A tour of MaQ#

This tutorial shows the commands of the tool on the small programs of
[`examples/tutorial.qs`](examples/tutorial.qs). It takes about 15 minutes, and each command answers in
less than a second. No knowledge of Maude is needed. Start the tool in this folder with the module of
symbolic amplitudes, which we use from Step 3:

```
maude -allow-files examples/symbolic.maude qsharp-io.maude
```

All the sessions below can be run at once with `load examples/tutorial.txt`, and `tests/tutorial.py` checks
that their outputs are those shown here, up to some spaces.

| Step | Topic | Commands |
|---|---|---|
| [1](#1-run-a-program) | Run a program and list all its results | `open`, `run`, `dist` |
| [2](#2-check-a-property-of-the-final-states) | Check a property of the final states | `check`, `states` |
| [3](#3-check-it-for-every-input-state) | Check it for every input state | `module`, symbolic amplitudes |
| [4](#4-find-a-fault) | Find a fault | counterexamples |
| [5](#5-loops-that-repeat-until-success) | Loops that repeat until success | `mc`, `terminates`, `depth` |
| [6](#6-properties-of-the-execution) | Properties of the execution | `mc` |
| [7](#7-run-time-errors) | Run-time errors | `check`, `dist` |
| [8](#8-functors) | `Adjoint` and `Controlled` | `check` |
| [9](#9-when-the-tool-cannot-decide) | When the tool cannot decide | `NOT proved` |
| [10](#10-a-larger-example) | A larger example: Shor's code | `load` |

## 1. Run a program

`Bell` creates two entangled qubits and measures them:

```qsharp
operation Bell() : (Result, Result) {
    use (p, q) = (Qubit(), Qubit());
    H(p);
    CNOT(p, q);
    return (MResetZ(p), MResetZ(q));
}
```

`run` explores all the outcomes of the measurements, instead of sampling them, and shows the final states. `emp` means that
no qubit is left. `dist` gives the distribution of the result:

```maqsharp
Q#> open examples/tutorial.qs
Program loaded. Operations: AskZero Bell Dirty HTH HalfBell MayNotEnd NoPhaseFix Phase PhaseTwice Superdense Teleport UntilOne
Q#> run Bell
  result: tup(Zero,Zero)   prob: 1/2   qubits: emp
  result: tup(One,One)   prob: 1/2   qubits: emp
Q#> dist Bell
  result: tup(One,One)   prob: 1/2
  result: tup(Zero,Zero)   prob: 1/2
```

The probabilities are exact, also if they are irrational. `HTH` applies H, T, and H to a qubit and measures it:

```maqsharp
Q#> dist HTH
  result: One   prob: 1/2 + -1/4 *Sqrt2
  result: Zero   prob: 1/2 + 1/4 *Sqrt2
```

`Sqrt2` is √2, so the probability of `One` is (2 − √2)/4, about 0.146.

## 2. Check a property of the final states

`check` proves a condition in every final state. `RES:Value` is the result, and `tup` builds a tuple:

```maqsharp
Q#> check Bell ensures RES:Value == tup((Zero, Zero)) or RES:Value == tup((One, One))
  holds in all final states
Q#> check Bell ensures RES:Value == tup((Zero, Zero))
  does NOT hold. Counterexample:
    result: tup(One,One)
    qubits: emp
Q#> states Bell
  reachable states (without probabilities): 11
```

The second condition is false, and the tool shows a final state that violates it. `states` counts the reachable states that were
explored.

## 3. Check it for every input state

`Teleport` moves the state of `msg` to `target`. An operation with parameters needs its arguments, and the
initial state of the qubits that already exist. Here, `qb(0)` and `qb(1)` are qubits 0 and 1, and qubit 0 is in
the state a|0⟩ + b|1⟩. The amplitudes `a` and `b` are symbolic: the module `SYMBOLIC` only
says that they are not 0 and that |a|² + |b|² = 1.

```maqsharp
Q#> module SYMBOLIC
Working module: SYMBOLIC
Q#> check Teleport (qb(0), qb(1)) in (q[0]: a . |0> + b . |1>) (q[1]: |0>) ensures qubitAt(QS:Qubit, 1) == a . |0> + b . |1>
  holds in all final states
```

`QS:Qubit` is the final state, and `qubitAt(QS, 1)` the state of qubit 1. A single check proves that the
teleportation is correct **for all the values of a and b**, and for the four results of the measurements. As `a` and `b` are not 0,
|0⟩ and |1⟩ are checked apart:

```maqsharp
Q#> check Teleport (qb(0), qb(1)) in (q[0]: |0>) (q[1]: |0>) ensures qubitAt(QS:Qubit, 1) == |0>
  holds in all final states
Q#> check Teleport (qb(0), qb(1)) in (q[0]: |1>) (q[1]: |0>) ensures qubitAt(QS:Qubit, 1) == |1>
  holds in all final states
```

`run` shows the final states. Qubit 0 keeps the result of its measurement, and qubit 1 has the message. Two of
the four executions end in each state, and `run` gives the probability of one of them (`dist` adds them up):

```maqsharp
Q#> run Teleport (qb(0), qb(1)) in (q[0]: a . |0> + b . |1>) (q[1]: |0>)
  result: unit   prob: 1/4   qubits: (q[0]: |0>) q[1]: a . |0> + b . |1>
  result: unit   prob: 1/4   qubits: (q[0]: |1>) q[1]: a . |0> + b . |1>
```

## 4. Find a fault

`NoPhaseFix` is the same program without the correction `Z(target)`. If we only try |0⟩, it seems to be correct:

```maqsharp
Q#> check NoPhaseFix (qb(0), qb(1)) in (q[0]: |0>) (q[1]: |0>) ensures qubitAt(QS:Qubit, 1) == |0>
  holds in all final states
Q#> check NoPhaseFix (qb(0), qb(1)) in (q[0]: a . |0> + b . |1>) (q[1]: |0>) ensures qubitAt(QS:Qubit, 1) == a . |0> + b . |1>
  does NOT hold. Counterexample:
    result: unit
    qubits: (q[0]: |1>) q[1]: a . |0> + (b * (-1,0,0,0)) . |1>
    it fails, e.g., for a = 1, b = (2,0,1,0)
```

The symbolic input exposes the fault. In the counterexample, the target ends in a|0⟩ − b|1⟩. An amplitude `(x, y, z, t)` is
x + yω + zω² + tω³ with ω = e^{iπ/4}, so `(-1, 0, 0, 0)` is −1 and `(2, 0, 1, 0)` is 2 + i. The last line gives values of `a` and `b`, not
normalized, for which the property fails (dividing them by √6 normalizes them).

## 5. Loops that repeat until success

`UntilOne` applies `H` until the measurement gives `One`:

```qsharp
repeat { H(q); } until M(q) == One fixup { Reset(q); }
```

It has infinitely many executions, but only five different states:

```maqsharp
Q#> states UntilOne
  reachable states (without probabilities): 5
Q#> mc UntilOne satisfies [] (ended -> returns(One))
  holds
Q#> mc UntilOne satisfies <> ended
  does NOT hold. Counterexample (applied rules):
    path:
    cycle: H M-Zero Reset-Zero
```

`mc` checks LTL formulas: `[]` is *always* and `<>` is *eventually*. If the program ends, it returns `One`. However,
it may not end: the counterexample is the execution in which all the measurements give `Zero`. Its probability is 0, and
`terminates` takes that into account:

```maqsharp
Q#> terminates UntilOne
  terminates with probability 1 (all reachable states can reach a final one)
Q#> dist UntilOne depth 12
  result: One   prob: 15/16
  unexplored (more than 12 steps): 1/16
```

`dist` explores the executions up to a depth (200 steps by default) and says how much probability is left.

`MayNotEnd` measures the qubit again without applying `H`. If the first result is `Zero`, so are all the others:

```maqsharp
Q#> terminates MayNotEnd
  does NOT terminate with probability 1: no final state is reachable
  from the state at: invoke ('M (qb(0)))
Q#> dist MayNotEnd
  result: One   prob: 1/2
  unexplored (more than 200 steps): 1/2
Q#> check MayNotEnd ensures RES:Value == One
  holds in all final states
```

Note that `check` holds: it only speaks about the final states. Use it with `terminates`.

Some programs have infinitely many states, such as `Attempts`, which counts its attempts. Then, `check`,
`states`, and `mc` need a depth:

```maqsharp
Q#> open examples/rus.qs
Program loaded. Operations: Attempts Count NeverOne UntilOne
Q#> states Attempts depth 30
  reachable states in at most 30 steps (without probabilities): 51
  (exploration cut at 30 steps: more states are reachable)
Q#> check Attempts ensures RES:Value =/= 3 depth 30
  does NOT hold. Counterexample:
    result: 3
    qubits: emp
Q#> dist Attempts depth 20
  result: 1   prob: 1/2
  result: 2   prob: 1/4
  result: 3   prob: 1/8
  result: 4   prob: 1/16
  result: 5   prob: 1/32
  result: 6   prob: 1/64
  unexplored (more than 20 steps): 1/64
```

## 6. Properties of the execution

`Superdense` sends two bits in one qubit. A Boolean argument is written `true`, and `emp` is the state without qubits:

```maqsharp
Q#> open examples/tutorial.qs
Program loaded. Operations: AskZero Bell Dirty HTH HalfBell MayNotEnd NoPhaseFix Phase PhaseTwice Superdense Teleport UntilOne
Q#> check Superdense (true, false) in emp ensures RES:Value == tup((One, Zero))
  holds in all final states
Q#> mc Superdense (true, false) in emp satisfies [] liveLE(2)
  holds
Q#> mc Superdense (true, false) in emp satisfies [] liveLE(1)
  does NOT hold. Counterexample (applied rules):
    path:  H CNOT Z CNOT H M-One Reset-One M-Zero Reset-Zero
    cycle: end
```

`liveLE(K)` says that at most `K` qubits are allocated. The counterexample is given as the
gates and the results of the measurements: `M-One` is a measurement that gives `One`. Other propositions are `entangled(N)`
and `qubit(N, W)`:

```maqsharp
Q#> mc HalfBell (qb(0), qb(1)) in (q[0]: |0>) (q[1]: |0>) satisfies <> entangled(0)
  holds
Q#> mc HalfBell (qb(0), qb(1)) in (q[0]: |0>) (q[1]: |0>) satisfies <> [] ~ entangled(0)
  holds
Q#> mc Teleport (qb(0), qb(1)) in (q[0]: a . |0> + b . |1>) (q[1]: |0>) satisfies <> [] qubit(1, a . |0> + b . |1>)
  holds
```

The qubits of `HalfBell` are entangled at some point, but not after the measurement.

## 7. Run-time errors

In Q#, a qubit must be in |0⟩ when it is released. `Dirty` forgets to reset it, which only fails if the
measurement gives `One`:

```maqsharp
Q#> dist Dirty
  result: Zero   prob: 1/2
  result: releaseFailed   prob: 1/2
Q#> check Dirty ensures true
  does NOT hold. Counterexample:
    result: releaseFailed
    qubits: q[0]: |1>
```

`check` reports the error although the condition is trivial. The same applies to the assertions (`Fact`) of the program.

## 8. Functors

`Phase` is a user-defined operation, and `PhaseTwice` applies it and then its adjoint, which the tool
generates from its body. The state does not change:

```maqsharp
Q#> check PhaseTwice (qb(0), qb(1)) in (q[0]: a . |0> + b . |1>) (q[1]: |0>) ensures sameState(QS:Qubit, (q[0]: a . |0> + b . |1>) (q[1]: |0>))
  holds in all final states
```

`sameState` compares whole states up to a global factor.

## 9. When the tool cannot decide

`AskZero` applies `H` to a qubit and asks whether it is in |0⟩. It depends on whether `a` is equal to `b`, so there is no answer
for all the values:

```maqsharp
Q#> check AskZero (qb(0)) in (q[0]: a . |0> + b . |1>) ensures true
  NOT proved: some execution gets stuck at: invoke ('CheckAllZero (arr (qb(0))))
Q#> check AskZero (qb(0)) in (q[0]: |0> + |1>) ensures RES:Value == true
  holds in all final states
```

`NOT proved` does not mean that the property is false. The tool never answers `holds` in these cases, nor
when the program uses a construct that is not supported. The answer is also `NOT proved` if a property fails, but its vectors are
not homogeneous in the amplitudes, as `a . |0> + |1>`, since the values of the counterexample are not normalized.

## 10. A larger example

`examples/shor.qs` has the reference solutions of the Quantum Katas for Shor's nine-qubit code, and an operation that
encodes a qubit, applies an error, corrects it, and decodes. The second argument is the qubit with the error, and the third one
its kind (1, 2, and 3 are X, Y, and Z):

```maqsharp
Q#> open examples/shor.qs
Program loaded. Operations: ApplyError BitflipDetectError BitflipEncode Correct ShorAllErrors ShorDetectError ShorEncode ShorRoundTrip ShorTwoErrors
Q#> check ShorRoundTrip (qb(0), 4, 2) in (q[0]: a . |0> + b . |1>) ensures QS:Qubit == (q[0]: a . |0> + b . |1>)
  holds in all final states
Q#> check ShorTwoErrors (qb(0)) in (q[0]: a . |0> + b . |1>) ensures QS:Qubit == (q[0]: a . |0> + b . |1>)
  does NOT hold. Counterexample:
    result: unit
    qubits: q[0]: a . |0> + (b * (-1,0,0,0)) . |1>
    it fails, e.g., for a = 1, b = (2,0,1,0)
```

The code corrects any error on one qubit, and `load examples/shor-checks.txt` checks all of them. Two errors in the same block
of three qubits are too many.

## What to try next

- Write your own operation in a `.qs` file and `open` it. If something is not supported, the tool says what.
- The complete list of commands and the subset of Q# are in the [README](../README.md).
- To use other symbolic amplitudes, write a module as those of [`examples/symbolic.maude`](examples/symbolic.maude) and give its file
  to Maude before `qsharp-io.maude`.
