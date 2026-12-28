"""Checks that the function `canon` of Lean, whose uniqueness is proved, gives the same result as
phase(scale(V)) of qsharp-state.maude on random blocks.

Usage: python3 check_canon.py [number_of_blocks] [seed]   (in the folder lean, after lake build)
"""
import os, random, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
MAQ = os.environ.get("MAQ", os.path.join(os.path.dirname(HERE), "maqsharp"))
N = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
rnd = random.Random(int(sys.argv[2]) if len(sys.argv) > 2 else 1)


def mul(x, y):
    r = [0] * 8
    for i, p in enumerate(x):
        for j, q in enumerate(y):
            r[i + j] += p * q
    return tuple(r[k] - r[k + 4] for k in range(4))


def amp(m):
    return tuple(rnd.randint(-m, m) for _ in range(4))


def block():
    """Random amplitudes, some of them 0, times a random common factor (often a unit)."""
    size, m = rnd.choice([2, 4, 8]), rnd.choice([1, 1, 2, 5, 20])
    v = [amp(m) if rnd.random() < 0.7 else (0, 0, 0, 0) for _ in range(size)]
    if not any(any(x) for x in v):
        v[rnd.randrange(size)] = (1, 0, 0, 0)
    f = (1, 0, 0, 0)
    for _ in range(rnd.randint(0, 4)):
        f = mul(f, rnd.choice([(0, 1, 0, 0), (1, 1, 0, -1), (-1, 1, 0, -1), (0, 1, 0, -1), (2, 0, 0, 0),
                               (1, 0, 2, 0), (3, 0, 0, 0), amp(2)]))
    return [mul(f, x) for x in v] if any(f) else v


def ket(k, bits):
    return " ".join("|%s>" % b for b in format(k, "0%db" % bits))


blocks = [block() for _ in range(N)]
lean = subprocess.run(["lake", "env", "lean", "--run", "CanonRun.lean"], cwd=HERE, capture_output=True, text=True,
                      input="\n".join(" ".join(str(n) for x in v for n in x) for v in blocks) + "\n")
A = [[tuple(map(int, l.split()[i:i + 4])) for i in range(0, len(l.split()), 4)] for l in lean.stdout.splitlines()]
assert len(A) == N, lean.stderr[:2000]

cmds = "".join("red in MAQ-STATE : phase(scale(%s)) .\n" % " + ".join(
    "(%d,%d,%d,%d) . (%s)" % (*x, ket(k, len(v).bit_length() - 1)) for k, x in enumerate(v) if any(x)) for v in blocks)
out = subprocess.run(["maude", "-no-banner", "-no-wrap", os.path.join(MAQ, "qsharp-state.maude")], capture_output=True,
                     text=True, input="set show command off .\n" + cmds + "q\n").stdout
R = re.findall(r"^result \w+: (.*)$", out, re.M)
assert len(R) == N, (len(R), out[:2000])
bad = 0
for v, a, r in zip(blocks, A, R):
    m = [(0, 0, 0, 0)] * len(v)
    for t in r.split(" + "):
        k = int("".join(re.findall(r"\|([01])>", t)), 2)
        c = re.search(r"\((-?\d+), (-?\d+), (-?\d+), (-?\d+)\)", t)
        m[k] = tuple(map(int, c.groups())) if c else (1, 0, 0, 0)
    if m != a:
        bad += 1
        if bad <= 3:
            print("DIFFERENT", v, "\n  Lean ", a, "\n  Maude", r)
print("%d of %d blocks have the same canonical form in Lean and Maude" % (N - bad, N))
sys.exit(bad > 0)
