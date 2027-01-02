# Artifact for "MaQ#: Exact Execution and Model Checking of Q# Programs in Maude" (SPIN 2027)

DOI: [10.5281/zenodo.25788887](https://doi.org/10.5281/zenodo.25788887)

This artifact contains MaQ#, an executable semantics of a subset of Q# in Maude, together
with an interactive tool that reads Q# files and supports execution, exact outcome
distributions, assertion checking on final states and LTL model checking.
It reproduces the results of the evaluation of the paper (Sect. 6): the agreement with the
Microsoft Q# simulator, the coverage of existing Q# code, the verification examples, the seeded
faults, the case study on Shor's code, and the performance measurements.

## Contents

| Path | Contents |
|---|---|
| `maqsharp-image.tar.gz` | Docker image with Maude 3.5.1, the Python package `qdk` and the sources |
| `MaQ/` | Sources (the same as in the image and at https://github.com/SeMautiqs/MaQ) |
| `MaQ/maqsharp/` | MaQ#: syntax, semantics, front end, tool, examples, tests, validation and performance scripts |
| `MaQ/common/` | AS4QC (exact complex numbers by Canh Minh Do) |
| `MaQ/artifact/` | Dockerfile and the scripts below |
| `/opt/qsharp` (in the image) | Samples and Quantum Katas of the Q# repository (commit `0e58afc`), used for the coverage of existing code |
| `License.txt` | Licenses of all components |

## Requirements

- An x86-64 machine with Docker or Podman. No network access is needed.
- 2 GB of free disk space and 4 GB of RAM.
- Tested on x86-64 Linux with Docker (GitHub Codespaces, 2 cores, 8 GB of RAM), where the
  image was also built.

## Loading the image

```
docker load -i maqsharp-image.tar.gz
docker run --rm -it --network none maqsharp:spin27
```

The container starts in `/MaQ/maqsharp`. With Podman, replace `docker` by `podman`.

## Smoke test (a few seconds)

Inside the container:

```
../artifact/smoke-test.sh
```

It runs the object-level tests (`tests/run-all.sh`) and a session of the interactive tool
(`tests/run-tool.sh`, commands in `tests/tool-session.txt`), and compares the output with
`artifact/smoke-expected.txt`. The last line must be

```
SMOKE TEST PASSED
```

## Full reproduction (about 3 hours)

Inside the container:

```
../artifact/reproduce.sh
```

or each part separately:

| Claim in the paper | Command | Time |
|---|---|---|
| Agreement with the simulator: the exact distributions computed by MaQ# agree with the QDK simulator on all 73 operations (Table 4, App. B) | `python3 validation/validate.py 4000` | ~15 min |
| The same for 11 operations with calls in the second operand of `and` and `or`, or in the branches of `c ? a \| b`, which only run if they are needed | `python3 validation/validate.py 4000 lazy` | ~3 min |
| The same for 14 operations that pass a partial application or a lambda to `ApplyToEach`, `ApplyControlledOnInt`, and their variants (not in the paper) | `python3 validation/validate.py 4000 closures` | ~4 min |
| The same for 6 operations whose calls receive a tuple as the whole list of arguments (not in the paper) | `python3 validation/validate.py 4000 tuples` | ~2 min |
| The same for 8 operations with `Relabel` (not in the paper) | `python3 validation/validate.py 4000 relabel` | ~2 min |
| The same for 7 operations with calls in the condition of a `while` (not in the paper) | `python3 validation/validate.py 4000 while` | ~2 min |
| Coverage of existing code: 53 of the 72 official Q# samples run; 49 of them are compared with the simulator and agree | `python3 validation/samples.py /opt/qsharp` | ~5 min |
| Agreement on random programs: the final state vectors of 1000 random programs are equal to those of the simulator up to a global phase (Sect. 6) | `python3 validation/random_programs.py 1 1000` | ~15 min |
| Coverage of existing code: 110 of the 128 testable exercises of the 27 Quantum Katas agree with the simulator, and none disagrees (Table 5, App. C) | `python3 validation/katas.py /opt/qsharp/katas/content 1000` | ~1.5 h |
| Canonical form: equal numeric blocks are syntactically equal (1,800 random pairs, Sect. 4) | `python3 validation/canon_random.py 1 900` | < 1 min |
| The longer session of App. E, and the rest of the tutorial (`TUTORIAL.md`), with all their outputs | `python3 tests/tutorial.py` | < 1 min |
| Arithmetic of the amplitudes: 4,000 random checks against an independent implementation (Sect. 6) | `python3 validation/ring_random.py` | < 1 min |
| Verification: teleportation of two qubits in an arbitrary joint state, a fault in it, and two circuits on two symbolic qubits (`holds` four times, and `does NOT hold` for the fault, with values of the amplitudes) | `maude -no-banner -allow-files examples/symbolic.maude qsharp-io.maude < validation/two-qubits.txt` | < 1 min |
| Verification: superdense coding, entanglement swapping, Deutsch–Jozsa, Bernstein–Vazirani, and the exact success probability of Grover's search | `maude -no-banner -allow-files qsharp-io.maude < validation/verification.txt` | < 1 min |
| Verification: the five seeded faults are detected | `maude -no-banner -allow-files examples/symbolic.maude qsharp-io.maude < validation/faults.txt` | < 1 min |
| Verification: on the QDK simulator, the seeded faults show only for some inputs | `python3 validation/faults_qdk.py` | < 1 min |
| Case study: Shor's code corrects every single-qubit error (84 checks) | `maude -no-banner -allow-files examples/symbolic.maude qsharp-io.maude < examples/shor-checks.txt` | < 1 min |
| Comparison (App. D): the RUS programs of AutoQ 2.0, checked from a symbolic input (see `validation/autoq/README.md`) | `maude -no-banner -allow-files examples/symbolic.maude qsharp-io.maude < validation/autoq/checks.txt` | < 1 min |
| Comparison (App. D): the RUS programs of AutoQ 2.0 terminate with probability 1, their runs that never leave the loop, and the fault that `check` does not detect (`holds` six times, `terminates` six times, then `holds`, `does NOT hold`, and `does NOT terminate`) | `maude -no-banner -allow-files examples/symbolic.maude qsharp-io.maude < validation/autoq/ltl.txt` | < 1 min |
| Soundness with symbolic amplitudes: executions that the equations do not decide, or with unsupported constructs, are reported, and properties with negated equalities of states or `entangled` are not reported as holding (Sect. 5; `NOT proved` eight times, and `holds` five times) | `maude -no-banner -allow-files examples/symbolic.maude qsharp-io.maude < validation/soundness.txt` | < 1 min |
| Values of the counterexamples: they are only given for states and conditions that are homogeneous in the amplitudes, as the values are not normalized (Sect. 5; `NOT proved` three times, `does NOT hold` four times, `terminates`, and `does NOT terminate`) | `maude -no-banner -allow-files examples/symbolic.maude qsharp-io.maude < validation/homogeneity.txt` | < 1 min |
| Comparison with AS4QC on its examples (App. D) | `python3 perf/compare_as4qc.py 300` | ~15 min |
| Runtime errors of Q#, such as a division by zero or an index out of range, are reported (`NOT proved` eight times, `does NOT terminate`, and `holds` three times) | `maude -no-banner -allow-files qsharp-io.maude < validation/errors.txt` | < 1 min |
| Scalability on GHZ(n) and Grover(n) (Table 3) | `python3 perf/run_perf.py 600 11` | ~40 min |
| Examples of the tool (Bell, teleportation with symbolic amplitudes, RUS, functors) | `./tests/run-tool.sh` | < 1 min |

`validate.py` prints, for each operation, the largest |z| statistic, the total variation
distance, whether the case passes, and the two distributions. The simulator runs with
fixed seeds (shot i of every operation uses the seed 2027·10^6 + i), so the numbers are
the same in every run and coincide with Table 4 of the paper; the last line must be
`ALL CASES PASS`. `samples.py`, `katas.py`, and `faults_qdk.py` use the same seeds. Set
the environment variable `MAQ_SEED` to sample with other seeds: the numbers then change,
but every case must still pass (|z| ≤ 4).

### Claims not reproduced inside the container

The Lean proofs of Proposition 1 (App. A) and of the uniqueness of the canonical form (Sect. 4) are in
`MaQ/lean`. The page `MaQ/lean/walkthrough/index.html`, which only needs a browser, shows them step by step. Lean and Mathlib are not in the image, because of their size; `MaQ/lean/README.md` gives
the commands to check the proofs on a machine with network access, and `MaQ/lean/axioms.txt` is the expected
output.

The comparisons with QRAT and AutoQ 2.0 in Sect. 6 (the running times of both tools on
their examples) need those tools, which are not in the image: they must be downloaded
and built, and the container has no network access. AutoQ does not build out of the box
on macOS; `MaQ/artifact/autoq-macos.md` gives the steps we followed. The script
`MaQ/artifact/evaluate-native.sh`, which produced the numbers of the paper, runs the
whole evaluation natively, including these comparisons, on a machine with network
access, Maude 3.5 or later, Python 3 with `qdk` 1.34.0, and the QRAT binary; it downloads and
builds AutoQ (commit `7eed39a`), or uses the binary given in the variable `AUTOQ`. The MaQ# side of
the AutoQ comparison (the checks from a symbolic input) is reproduced
inside the container with `validation/autoq/checks.txt` (see the table above). The
running times in the paper were measured on a MacBook Air (Apple M5, 24 GB, macOS
26.6) with Maude 3.5; the image has Maude 3.5.1. Times inside the container differ, while the numbers of rewrites, states, results, and
probabilities must coincide.

`run_perf.py` writes `perf/results.csv` and `perf/results.md`. The arguments are the time
limit per run in seconds, the largest n, and, optionally, a comma-separated list of larger
sizes of GHZ (by default 32, 64, and 128, the last row of GHZ in Table 3). Absolute times depend on the machine; the number
of rewrites, the number of reachable states, the number of results and the success
probability of Grover are deterministic and must coincide with the paper. To obtain a quick
partial reproduction (about 2 minutes), use `python3 perf/run_perf.py 20 8`.

## Using the tool on other programs

```
maude -allow-files qsharp-io.maude
Q#> open examples/bell.qs
Q#> dist Main
Q#> mc Main satisfies <> returns((true).QBool)
Q#> q
```

The commands are described in `MaQ/README.md` and the design in `MaQ/maqsharp/DESIGN.md`.
New Q# files can be written to a directory mounted in the container, e.g.
`docker run --rm -it --network none -v "$PWD":/work maqsharp:spin27`, and opened with
`open /work/file.qs`. The supported subset of Q# is listed in `MaQ/README.md`.

## Troubleshooting

- `Warning: ... file not found`: Maude must be started from `/MaQ/maqsharp`, and `MAUDE_LIB`
  must point to the directory of its prelude (set to `/opt/maude` in the image).
- `Error: syntax error at token ...` after `open`: the program uses a construct outside the
  supported subset (e.g. user-defined types, generics, or `BigInt`).
- A performance run reported as `timeout` exceeded the time limit; larger sizes of that
  analysis are then skipped. Increase the limit (first argument) to explore further.
- Running without Docker: install Maude 3.5.1 (https://github.com/maude-lang/Maude/releases),
  put it in the `PATH`, set `MAUDE_LIB` to its directory and, for the validation only,
  `pip install qdk==1.34.0`.
