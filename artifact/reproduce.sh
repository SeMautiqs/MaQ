#!/bin/sh
# Full reproduction of the results in the paper (about 1.5 hours).
#   agreement with the simulator: about 15 minutes (each shot is a seeded run)
#   coverage on the Q# samples: about 5 minutes
#   seeded faults, AutoQ programs, and Shor's code: about 1 minute
#   Quantum Katas: about 50 minutes
#   performance: about 10 minutes with the default limit of 120 s per run
# Usage: artifact/reproduce.sh [shots] [time_limit_in_seconds] [max_n]
set -e
SHOTS=${1:-4000}
LIMIT=${2:-120}
NMAX=${3:-16}
cd "$(cd "$(dirname "$0")" && pwd)/../maqsharp"

echo "== Agreement with the simulator ($SHOTS shots per operation)"
python3 validation/validate.py "$SHOTS" | tee /tmp/maq-validation.txt

echo
echo "== Coverage of the official Q# samples"
python3 validation/samples.py "${QSHARP_REPO:-/opt/qsharp}" | tee /tmp/maq-samples.txt

echo
echo "== Seeded faults (all the checks must fail, except the third one)"
maude -no-banner -no-advise -allow-files examples/symbolic.maude qsharp-io.maude < validation/faults.txt | tee /tmp/maq-faults.txt
echo "== Seeded faults on the QDK simulator"
python3 validation/faults_qdk.py | tee /tmp/maq-faults-qdk.txt

echo
echo "== RUS programs of AutoQ 2.0"
maude -no-banner -no-advise -allow-files examples/symbolic.maude qsharp-io.maude < validation/autoq/checks.txt | tee /tmp/maq-autoq.txt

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
