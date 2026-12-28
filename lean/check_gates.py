"""Checks that the matrices of the gates in MaQSharp/Gates.lean, which are proved unitary, are
those of the Maude code: the constant gates and the rotations by the multiples of pi/4.

Usage: python3 check_gates.py   (in the folder lean, after lake build)
"""
import os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
MAQ = os.environ.get("MAQ", os.path.join(os.path.dirname(HERE), "maqsharp"))

terms = "gI gX gY gZ gH gS gT gSdg gTdg".split() + ["rg('R1, %d, true)" % n for n in range(16)]
terms += ["rg('%s, %d, true)" % (g, 2 * k) for k in range(8) for g in ("Rz", "Rx", "Ry")]
out = subprocess.run(["maude", "-no-banner", "-no-wrap", os.path.join(MAQ, "qsharp-semantics.maude")],
                     input="".join("red in QSHARP-SEMANTICS : %s .\n" % t for t in terms) + "q\n",
                     capture_output=True, text=True).stdout
maude = [list(map(int, re.findall(r"-?\d+", r))) for r in re.findall(r"^result Gate: (.*)$", out, re.M)]
lean = [list(map(int, l.split())) for l in subprocess.run(
    ["lake", "env", "lean", "--run", "GatesRun.lean"], cwd=HERE, capture_output=True, text=True).stdout.splitlines()]
assert len(maude) == len(lean) == len(terms), (len(maude), len(lean))
bad = [t for t, a, b in zip(terms, maude, lean) if a != b]
print("%d of %d gates are equal in Lean and Maude" % (len(terms) - len(bad), len(terms)), *bad)
sys.exit(bool(bad))
