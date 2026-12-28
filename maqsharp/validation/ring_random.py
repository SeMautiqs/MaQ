"""Random test of the arithmetic of the amplitudes against an independent
implementation in Python, with integers and fractions only.

For random a, b in Z[w] and probabilities p, q in Q(sqrt 2): a + b, a * b, the
conjugate, the norm N(a), the greatest common divisor up to a unit, the
quotient |a|^2 / |b|^2 as a probability, and the sum and product of p and q.

Usage: python3 validation/ring_random.py [seed] [cases]   (default 1 500)
"""
import os, random, re, subprocess, sys
from fractions import Fraction as Fr

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def auto(x, k):
    """The image of x by w -> w^k, k odd."""
    r = [0] * 4
    for i, c in enumerate(x):
        e = i * k % 8
        r[e % 4] += -c if e > 3 else c
    return tuple(r)


def mul(x, y):
    """Product as polynomials modulo w^4 + 1."""
    p = [0] * 7
    for i, c in enumerate(x):
        for j, d in enumerate(y):
            p[i + j] += c * d
    return tuple(p[i] - (p[i + 4] if i < 3 else 0) for i in range(4))


def norm(x):
    n = mul(mul(x, auto(x, 3)), mul(auto(x, 5), auto(x, 7)))
    assert n[1:] == (0, 0, 0)
    return n[0]


def divides(g, x):
    c = mul(mul(auto(g, 3), auto(g, 5)), auto(g, 7))
    return all(v % norm(g) == 0 for v in mul(x, c))


def gcd(x, y):
    """Euclid's algorithm, rounding the quotient coordinate by coordinate."""
    while any(y):
        n = norm(y)
        q = tuple(round(Fr(v, n)) for v in mul(x, mul(mul(auto(y, 3), auto(y, 5)), auto(y, 7))))
        x, y = y, tuple(u - v for u, v in zip(x, mul(q, y)))
        assert norm(y) < abs(n)
    return x


def real(x):
    """r + s sqrt 2, for a real x = (r, s, 0, -s)."""
    assert x[2] == 0 and x[3] == -x[1]
    return Fr(x[0]), Fr(x[1])


def quot(p, q):
    d = q[0] ** 2 - 2 * q[1] ** 2
    return (p[0] * q[0] - 2 * p[1] * q[1]) / d, (p[1] * q[0] - p[0] * q[1]) / d


def show(x):
    return "(" + ",".join(map(str, x)) + ")"


def prob(p):
    return f"({p[0]} + {p[1]} *Sqrt2)" if p[1] else f"({p[0]})"


def ring(s):
    return tuple(int(v) for v in s.strip("() ").split(","))


def number(s):
    m = re.fullmatch(r"(\S+)(?: \+ (\S+) \*Sqrt2)?", s.strip())
    return Fr(m[1]), Fr(m[2] or 0)


def main():
    rnd = random.Random(int(sys.argv[1]) if len(sys.argv) > 1 else 1)
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 500
    out = [f"load {ROOT}/qsharp-state.maude", "select MAQ-STATE ."]
    tests = []

    def elem(m=9):
        while True:
            x = tuple(rnd.randint(-m, m) for _ in range(4))
            if any(x):
                return x

    def test(term, check):
        out.append(f"red {term} .")
        tests.append((term, check))
    for _ in range(n):
        a, b, g = elem(), elem(), elem(3)
        p, q = [(Fr(rnd.randint(-9, 9), rnd.randint(1, 9)), Fr(rnd.randint(-9, 9), rnd.randint(1, 9))) for _ in "pq"]
        sa, sb = show(a), show(b)
        test(f"{sa} + {sb}", lambda r, v=tuple(x + y for x, y in zip(a, b)): ring(r) == v)
        test(f"{sa} * {sb}", lambda r, v=mul(a, b): ring(r) == v)
        test(f"{sa} ^*", lambda r, v=auto(a, 7): ring(r) == v)
        test(f"nrm({sa})", lambda r, v=norm(a): int(r) == v)
        x, y = mul(a, g), mul(b, g)
        test(f"zgcd({show(x)}, {show(y)})", lambda r, x=x, y=y:
             divides(ring(r), gcd(x, y)) and divides(gcd(x, y), ring(r)))
        ra, rb = real(mul(a, auto(a, 7))), real(mul(b, auto(b, 7)))
        test(f"ratio(norm2({sa} . |0>), norm2({sb} . |0>))", lambda r, v=quot(ra, rb): number(r) == v)
        test(f"{prob(p)} .+ {prob(q)}", lambda r, v=(p[0] + q[0], p[1] + q[1]): number(r) == v)
        test(f"{prob(p)} .* {prob(q)}", lambda r, v=(p[0] * q[0] + 2 * p[1] * q[1], p[0] * q[1] + p[1] * q[0]): number(r) == v)
    res = subprocess.run(["maude", "-no-banner", "-no-advise", "-no-wrap"], input="\n".join(out) + "\nq\n",
                         capture_output=True, text=True).stdout
    res = re.findall(r"^result [^:]+: (.*)$", res, re.M)
    assert len(res) == len(tests), (len(res), len(tests))
    ok = 0
    for (t, check), r in zip(tests, res):
        try:
            good = check(r)
        except Exception:
            good = False
        ok += good
        if not good:
            print("FAILS:", t, "->", r)
    print(f"{ok}/{len(tests)} checks hold")
    sys.exit(0 if ok == len(tests) else 1)


if __name__ == "__main__":
    main()
