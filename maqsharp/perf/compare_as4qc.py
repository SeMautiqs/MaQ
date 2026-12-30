"""Comparison of MaQ# with AS4QC (common/as4qc), on which its amplitudes are built.

Both run in Maude. The protocols are those of the examples of AS4QC, written there as
circuits and here in Q# (perf/as4qc/protocols.qs); chain-h teleports a symbolic
state h times (relay.maude is chain-2). grover-n uses the program of grover.maude,
and in MaQ# the one of run_perf.py without its final measurements, which AS4QC does not
do either.

Usage:  python3 perf/compare_as4qc.py [time_limit]
Writes perf/as4qc-results.md.
"""
import os, re, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "perf"))
ARGS, sys.argv = sys.argv, sys.argv[:1]   # run_perf reads its own arguments
from run_perf import grover, unlimited_stack
sys.argv = ARGS
LIMIT = float(sys.argv[1]) if len(sys.argv) > 1 else 300.0
AS4QC = os.path.join(os.path.dirname(ROOT), "common", "as4qc")


def timed(cmd, inp):
    t0 = time.monotonic()
    try:
        r = subprocess.run(cmd, input=inp, capture_output=True, text=True, cwd=ROOT,
                           timeout=LIMIT, preexec_fn=unlimited_stack, env={**os.environ, "PWD": ROOT})
    except subprocess.TimeoutExpired:
        return None, ""
    return time.monotonic() - t0, r.stdout + r.stderr


def as4qc(module, command, expected):
    with tempfile.TemporaryDirectory() as d:
        path = os.path.join(d, "p.maude")
        open(path, "w").write(f"load {AS4QC}/qc.maude\n{module}\n{command}\n")
        t, out = timed(["maude", "-no-banner", "-no-advise", path], "q\n")
    if t is None:
        return "timeout"
    if "stack overflow" in out:     # macOS limits the stack to 64 MB
        return "stack overflow"
    assert re.search(expected, out), out
    return f"{t:.2f}"


def maq(source, command, expected):
    with tempfile.TemporaryDirectory() as d:
        path = os.path.join(d, "p.qs")
        open(path, "w").write(source)
        t, out = timed(["maude", "-no-banner", "-no-advise", "-allow-files",
                        "examples/symbolic.maude", "qsharp-io.maude"],
                       f"open {path}\nmodule SYMBOLIC\n{command}\nq\n")
    if t is None:
        return "timeout"
    if "stack overflow" in out:     # macOS limits the stack to 64 MB
        return "stack overflow"
    assert re.search(expected, out), out
    return f"{t:.2f}"


SYM = """fmod T is
  pr QC .
  ops a b : -> NzCpx .
  op psi : -> Vect .
  eq psi = (a . |0> + b . |1>) .
  eq a * a ^* + b * b ^* = (1,0,0,0) .
endfm"""


def grover_state(n):
    """Grover's program without measurements, on qubits given as arguments."""
    src = grover(n).replace(f"operation Main() : Int {{\n    use qs = Qubit[{n}];",
                            "operation Main(qs : Qubit[]) : Unit {")
    qubits = ", ".join(f"qb({i})" for i in range(n))
    state = " ".join(f"(q[{i}]: |0>)" for i in range(n))
    return src[:src.index("    mutable v")] + "}\n", f"states Main (arr(({qubits}))) in {state}"


def chain(h):
    gates, state = "", "psi"
    for i in range(0, 2 * h, 2):
        gates += (f" H({i+1}) CX({i+1},{i+2}) CX({i},{i+1}) H({i}) (P0({i+1}) U (P1({i+1}) X({i+2})))"
                  f" (P0({i}) U (P1({i}) Z({i+2})))")
        state += " (x) |0> (x) |0>"
    return as4qc(SYM, f"red check([{gates}, {state}], P({2*h}, psi)) .", "result CompSet: empty")


def example(name, command):
    src = open(os.path.join(AS4QC, "examples", name + ".maude")).read()
    src = src.replace("load ../qc.maude", "")
    k = [m.start() for m in re.finditer(r"^red ", src, re.M)]
    return src[:k[0]], src[k[command]:(k + [len(src)])[command + 1]]


def main():
    p = open(os.path.join(ROOT, "perf", "as4qc", "protocols.qs")).read()
    rows = []

    def add(*r):
        rows.append(r)
        print(*r, sep=" | ", flush=True)

    ab = "a . |0> + b . |1>"
    for h in (1, 2, 4, 5, 6, 7, 8, 16):
        add(f"chain-{h}", 2 * h + 1, chain(h),
            maq(p, f"check Chain (qb(0), qb(1), {h}) in (q[0]: {ab}) (q[1]: |0>) "
                   f"ensures eqUpToPhase(qubitAt(QS:Qubit, 1), {ab})", "holds in all final"))
    mod, cmd = example("entangleswap", 1)
    add("entangleswap", 4, as4qc(mod, cmd, "result CompSet: empty"),
        maq(p, "check Swapping (qb(0), qb(1)) in (q[0]: |0>) (q[1]: |0>) "
               "ensures sameState(QS:Qubit, (q[0 1]: |0> |0> + |1> |1>))", "holds in all final"))
    mod, cmd = example("networkcoding", 0)
    add("networkcoding", 14, as4qc(mod, cmd, "result CompSet: empty"),
        maq(p, "check Network (qb(0), qb(1), qb(2), qb(3)) in (q[0]: |0>) (q[1]: |0>) (q[2]: |0>) (q[3]: |0>) "
               "ensures sameState(QS:Qubit, (q[0 1]: |0> |0> + |1> |1>) (q[2 3]: |0> |0> + |1> |1>))",
            "holds in all final"))
    mod, _ = example("grover", 0)
    for n in (5, 6, 7, 8, 9, 10):
        sol = " (x) ".join(["|1>"] * n)
        add(f"grover-{n}", n, as4qc(mod, f"red getProb([groverProg({sol}), init({sol})], {sol}) .", "result FiniteFloat: 9"),
            maq(*grover_state(n), "reachable states"))
    with open(os.path.join(ROOT, "perf", "as4qc-results.md"), "w") as f:
        f.write(f"Seconds, with a limit of {LIMIT:.0f} s per run. MaQ# takes the time of loading the tool too.\n\n"
                "| Program | Qubits | AS4QC | MaQ# |\n| --- | --- | --- | --- |\n")
        for r in rows:
            f.write("| " + " | ".join(map(str, r)) + " |\n")


if __name__ == "__main__":
    main()
