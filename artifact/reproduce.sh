#!/bin/sh
# Full reproduction of the results in the paper (about 3 hours).
#   agreement with the simulator: about 25 minutes (each shot is a seeded run)
#   random programs: about 15 minutes
#   coverage on the Q# samples: about 5 minutes
#   canonical form, verification, seeded faults, AutoQ programs, and Shor's code: about 2 minutes
#   Quantum Katas: about 1.5 hours
#   performance: about 40 minutes with the default limit of 600 s per run
# Usage: artifact/reproduce.sh [shots] [time_limit_in_seconds] [max_n]
set -e
SHOTS=${1:-4000}
LIMIT=${2:-600}
NMAX=${3:-11}
cd "$(cd "$(dirname "$0")" && pwd)/../maqsharp"

echo "== Agreement with the simulator ($SHOTS shots per operation)"
python3 validation/validate.py "$SHOTS" | tee /tmp/maq-validation.txt
echo "== The same for and, or, and conditional expressions with calls"
python3 validation/validate.py "$SHOTS" lazy | tee /tmp/maq-lazy.txt
echo "== The same for closures, tuples as arguments, Relabel, and while with calls in the condition"
for g in closures tuples relabel while; do
  python3 validation/validate.py "$SHOTS" $g | tee /tmp/maq-$g.txt
done

echo
echo "== Random programs: final state vectors"
python3 validation/random_programs.py 1 1000 | tee /tmp/maq-random.txt

echo
echo "== Coverage of the official Q# samples"
python3 validation/samples.py "${QSHARP_REPO:-/opt/qsharp}" | tee /tmp/maq-samples.txt

echo
echo "== Canonical form on 1800 random pairs"
python3 validation/canon_random.py 1 900 | tee /tmp/maq-canon.txt

echo
echo "== Verification of the programs of the validation (all the checks must hold)"
maude -no-banner -no-advise -allow-files qsharp-io.maude < validation/verification.txt | tee /tmp/maq-verification.txt

echo
echo "== Seeded faults (all the checks must fail)"
maude -no-banner -no-advise -allow-files examples/symbolic.maude qsharp-io.maude < validation/faults.txt | tee /tmp/maq-faults.txt
echo "== Seeded faults on the QDK simulator"
python3 validation/faults_qdk.py | tee /tmp/maq-faults-qdk.txt

echo
echo "== RUS programs of AutoQ 2.0"
maude -no-banner -no-advise -allow-files examples/symbolic.maude qsharp-io.maude < validation/autoq/checks.txt | tee /tmp/maq-autoq.txt
echo "== RUS programs of AutoQ 2.0: loops (LTL and termination), and the seeded fault"
maude -no-banner -no-advise -allow-files examples/symbolic.maude qsharp-io.maude < validation/autoq/ltl.txt | tee /tmp/maq-autoq-ltl.txt

echo
echo "== Soundness: undecided and stuck executions, and negated equalities (NOT proved eight times, holds five times)"
maude -no-banner -no-advise -allow-files examples/symbolic.maude qsharp-io.maude < validation/soundness.txt | tee /tmp/maq-soundness.txt

echo
echo "== Values of the counterexamples (NOT proved three times, does NOT hold four times, terminates, does NOT terminate)"
maude -no-banner -no-advise -allow-files examples/symbolic.maude qsharp-io.maude < validation/homogeneity.txt | tee /tmp/maq-homogeneity.txt

echo
echo "== Two symbolic qubits (holds four times, does NOT hold for the fault)"
maude -no-banner -no-advise -allow-files examples/symbolic.maude qsharp-io.maude < validation/two-qubits.txt | tee /tmp/maq-two-qubits.txt
echo "== Sessions of the tutorial (App. E)"
python3 tests/tutorial.py | tee /tmp/maq-tutorial.txt
echo "== Arithmetic of the amplitudes"
python3 validation/ring_random.py | tee /tmp/maq-ring.txt

echo
echo "== Runtime errors of Q# (NOT proved eight times, does NOT terminate, holds three times)"
maude -no-banner -no-advise -allow-files qsharp-io.maude < validation/errors.txt | tee /tmp/maq-errors.txt

echo
echo "== Case study: Shor's code"
maude -no-banner -no-advise -allow-files examples/symbolic.maude qsharp-io.maude < examples/shor-checks.txt | tee /tmp/maq-shor.txt

echo
echo "== Differential testing on the Quantum Katas (1000 shots per test)"
python3 validation/katas.py "${QSHARP_REPO:-/opt/qsharp}/katas/content" 1000 | tee /tmp/maq-katas.txt

echo
echo "== Performance on GHZ(n) and Grover(n) (limit $LIMIT s, n <= $NMAX, and GHZ with 32, 64, and 128 qubits)"
python3 perf/run_perf.py "$LIMIT" "$NMAX"
echo
cat perf/results.md

echo
echo "== Comparison with AS4QC on its examples (limit 300 s)"
python3 perf/compare_as4qc.py 300
