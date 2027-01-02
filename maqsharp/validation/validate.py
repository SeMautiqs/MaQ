"""Validation of the Q#-in-Maude semantics against the official Q# simulator.

For each operation:
  - it is run N times in the Q# simulator (qdk package);
  - its EXACT distribution is computed in Maude with the dist command;
  - for each result, the observed frequency k/N is compared with the
    probability p by means of z = (k - N p) / sqrt(N p (1 - p)).
A case fails if some |z| > 4, if a result with p = 0 shows up, or if one with
p = 1 is missing. The simulator runs with fixed seeds (see seeded_run).

Usage:  python3 validation/validate.py [shots] [lazy | closures | tuples | relabel | while]
Requires the maude binary in the PATH and MAUDE_LIB pointing to its prelude.
"""
import math, os, re, subprocess, sys, warnings
from fractions import Fraction

warnings.filterwarnings("ignore")
os.environ.setdefault("QSHARP_PYTHON_TELEMETRY", "none")
from qdk import qsharp

# Fixed seed, so that runs are reproducible (MAQ_SEED overrides it). The QDK
# simulator restarts its generator from the seed in every call, so a seeded
# run of N shots would repeat one outcome N times: each shot is run on its own,
# with the seed SEED * 10^6 + i. The classical generator (DrawRandomInt...) gets
# a different seed, since with the same seed its draws would be correlated
# with the measurement outcomes.
SEED = int(os.environ.get("MAQ_SEED", "2027"))


def seeded_run(expr, shots):
    """Runs expr in the QDK simulator `shots` times with reproducible seeds."""
    res = []
    for i in range(shots):
        qsharp.set_quantum_seed(SEED * 10**6 + i)
        qsharp.set_classical_seed((SEED * 10**6 + i) * 7919 + 104729)
        res.extend(qsharp.run(expr, shots=1))
    return res

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 4000

# (file, namespace prefix for Q#, operations, optionally with a depth bound for dist)
CASES = [
    ("examples/bell.qs", "Demo.", ["Main"]),
    ("examples/ghz.qs", "", ["Main"]),
    ("examples/random.qs", "", ["CountOnes"]),
    ("examples/rus.qs", "", ["UntilOne", "Count"]),
    ("examples/functors.qs", "Functors.",
     ["AdjointUndo", "AdjointLoop", "CtlX", "Toffoli", "CtlUser", "WithinApply",
      "TPhase", "TAdjoint"]),
    ("validation/validation.qs", "Validation.",
     ["Biased", "Biased3", "TwoQubitPhase", "ControlledPhase", "TeleportCheck",
      "FirstAttempt"]),
    ("validation/algorithms.qs", "Algorithms.",
     ["DJConstant", "DJBalanced", "BernsteinVazirani", "Grover2", "Grover3",
      "SuperdenseAll", "EntanglementSwapping"]),
    ("validation/extensions.qs", "Extensions.",
     ["BellTuple", "TuplePatterns", "Arrays", "EachQubit", "OperationArgument",
      "PauliParities", "ControlledOnInt", "FailNotReached", "Shadowing",
      "TupleParameters", "Lambdas", "BitsAndRanges", "HigherOrder",
      "PartialFunctors", "CheckZeroDiagnostics"]),
    ("validation/rotations.qs", "Rotations.",
     ["RzInterference", "RxRyEntangled", "ControlledRz", "ControlledR1",
      "ControlledRxRy", "AdjointAndR", "AngleLoop", "QFT3", "QFT3Inverse"]),
    ("validation/specializations.qs", "Specializations.",
     ["SelfAdjoint", "ExplicitAdjoint", "ExplicitControlled", "InvertControlled",
      "DistributeAdjoint", "ExplicitControlledAdjoint", "ControlledAdjointSelf",
      "ControlledAdjointDistribute", "TwoControls", "GenerationDirectives",
      "ControlledWithFunctions", "AdjointWithFunctions",
      "ControlledAdjointLoops", "AdjointFinalCall", "ControlledFinalCall",
      "ControlledLoops", "ControlledBoundCalls", "AdjointShadowing",
      "ControlledAdjointShadowing"]),
    ("validation/namespaces.qs", "Namespaces.", ["SameNames", "QualifiedValues"]),
    ("validation/blocks.qs", "Blocks.", ["FinalExpressions"]),
    ("examples/shor.qs", "Kata.", ["ShorAllErrors depth 100000"]),
]

# Second operand of and/or, and branches of conditional expressions, with calls:
# python3 validation/validate.py [shots] lazy
if "lazy" in sys.argv:
    CASES = [("validation/lazy.qs", "",
              ["AndNotNeeded", "AndNeeded", "OrNotNeeded", "OrNeeded", "AndInCondition",
               "Chain", "ConditionalExpression", "AndInUntil", "FunctionNotNeeded",
               "AdjointAnd", "ControlledAnd"])]

# ApplyToEach, ApplyControlledOnInt, and their variants with partial applications
# and lambdas:
# python3 validation/validate.py [shots] closures
if "closures" in sys.argv:
    CASES = [("validation/closures.qs", "Closures.",
              ["EachPartial", "EachLambda", "EachFunctorInside", "EachAdjoint",
               "EachAdjointOrder", "EachControlled", "EachControlledAdjoint",
               "EachControlledAdjointPhase", "EncodeDecode", "OnInt", "OnBits",
               "OnIntAdjoint", "OnIntControlled", "OnIntControlledAdjoint"])]

# Calls with a tuple as the whole list of arguments:
# python3 validation/validate.py [shots] tuples
if "tuples" in sys.argv:
    CASES = [("validation/tuples.qs", "Tuples.",
              ["Intrinsics", "Operations", "ControlledTuples", "Closures", "EachPair",
               "FunctionsOfPairs"])]

# Relabel, and while with calls in the condition:
# python3 validation/validate.py [shots] relabel
# python3 validation/validate.py [shots] while
if "relabel" in sys.argv:
    CASES = [("validation/relabel.qs", "Relabeling.",
              ["TwoQubits", "Cycle", "AdjointCycle", "AnyOrder", "Phases", "InWithin",
               "Corner", "WithAllocation"])]
if "while" in sys.argv:
    CASES = [("validation/while.qs", "WhileCalls.",
              ["Flip", "Attempts", "Lazy", "SeveralCalls", "Nested", "Returns",
               "Functions"])]


def norm(v):
    """Normalizes a Maude or Python value into a common string."""
    s = str(v).strip()
    s = s.replace("(true ).QBool", "True").replace("(false ).QBool", "False")
    s = s.replace("Result.", "").replace("tup", "").replace("arr", "")
    s = s.replace("[", "(").replace("]", ")").replace(" ", "").replace("noE", "")
    s = re.sub(r"\btrue\b", "True", re.sub(r"\bfalse\b", "False", s))
    # strings: str("x") in Maude, 'x' in Python
    s = re.sub(r'str\("([^"]*)"\)', r"\1", s).replace("'", "")
    # Double values: dbl(r,0) in Maude, a float in Python
    s = re.sub(r"dbl\((-?\d+)(?:/(\d+))?,0\)",
               lambda m: repr(int(m.group(1)) / int(m.group(2) or 1)), s)
    return {"unit": "()", "None": "()"}.get(s, s)


def num(expr):
    """Numerically evaluates a probability printed by Maude."""
    e = expr.replace(".+", "+").replace(".*", "*").replace("./", "/")
    e = e.replace("*Sqrt2", "*math.sqrt(2)").replace("Sqrt", "math.sqrt")
    e = re.sub(r"(\d+)/(\d+)", r"(\1/\2)", e)
    return float(eval(e, {"math": math}))


def maude_dists():
    cmds = []
    for f, _, ops in CASES:
        cmds.append(f"open {f}")
        cmds += [f"dist {op}" for op in ops]
    cmds.append("q")
    out = subprocess.run(
        ["maude", "-no-banner", "-no-advise", "-allow-files", "qsharp-io.maude"],
        input="\n".join(cmds) + "\n", capture_output=True, text=True, cwd=ROOT,
        env={**os.environ, "PWD": ROOT}, timeout=1800).stdout
    # each answer follows a prompt; lines split by Maude are joined
    blocks = out.split("Q#> ")[1:]
    res = []
    for b in blocks:
        b = re.sub(r"\n\s{4,}", " ", b)
        if "result:" not in b:
            continue
        d, rest = {}, Fraction(0)
        for line in b.splitlines():
            m = re.match(r"\s*result: (.*?)\s+prob: (.*)$", line)
            if m:
                d[norm(m.group(1))] = num(m.group(2))
            m = re.match(r"\s*unexplored.*: (.*)$", line)
            if m:
                rest = num(m.group(1))
            if "stuck" in line:
                d["<stuck>"] = num(line.split(":")[-1])
        res.append((d, float(rest)))
    return res


def main():
    dists = maude_dists()
    nops = sum(len(ops) for _, _, ops in CASES)
    if len(dists) != nops:  # an answer is missing: results would be misaligned
        print(f"Maude returned {len(dists)} distributions for {nops} operations")
        return 1
    rows, i, all_ok = [], 0, True
    for f, ns, ops in CASES:
        qsharp.init()
        qsharp.eval(open(os.path.join(ROOT, f)).read())
        for op in ops:
            exact, rest = dists[i]
            i += 1
            shots = seeded_run(f"{ns}{op.split()[0]}()", SHOTS)
            counts = {}
            for r in shots:
                counts[norm(r)] = counts.get(norm(r), 0) + 1
            worst, ok = 0.0, "<stuck>" not in exact
            for v in set(exact) | set(counts):
                p, k = exact.get(v, 0.0), counts.get(v, 0)
                if p <= 1e-12 or p >= 1 - 1e-12:
                    if (p <= 1e-12 and k > 0) or (p >= 1 - 1e-12 and k < SHOTS):
                        ok = False
                    continue
                z = (k - SHOTS * p) / math.sqrt(SHOTS * p * (1 - p))
                worst = max(worst, abs(z))
            ok = ok and worst <= 4
            all_ok &= ok
            tv = 0.5 * sum(abs(exact.get(v, 0) - counts.get(v, 0) / SHOTS)
                           for v in set(exact) | set(counts))
            show = ", ".join(f"{v}: {exact[v]:.4f}" for v in sorted(exact))
            obs = ", ".join(f"{v}: {counts[v] / SHOTS:.4f}" for v in sorted(counts))
            rows.append((f"{os.path.basename(f)}:{op.split()[0]}", show, obs, worst, tv, rest, ok))
    w = max(len(r[0]) for r in rows)
    print(f"{'case':<{w}}  {'max|z|':>6}  {'TV':>6}  ok   Maude (exact)  |  Q# ({SHOTS} shots)")
    for name, show, obs, z, tv, rest, ok in rows:
        extra = f" (+{rest:.1e} unexplored)" if rest else ""
        print(f"{name:<{w}}  {z:6.2f}  {tv:6.4f}  {'yes' if ok else 'NO':<3}  {show}{extra}  |  {obs}")
    print("\nALL CASES PASS" if all_ok else "\nTHERE ARE DISCREPANCIES")
    return 0 if all_ok else 1


if __name__ == "__main__":
    sys.exit(main())
