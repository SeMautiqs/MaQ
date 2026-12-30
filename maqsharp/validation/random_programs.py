"""Random Q# programs: final state vector of MaQ# vs. the QDK simulator.

Each program has three operations on a register of three qubits, declared with
is Adj + Ctl, and an operation P that prepares a state of four qubits and calls
the last one, its adjoint, or its controlled versions. The bodies combine
gates, rotations, classical bindings that may shadow others, for loops,
conditionals, within/apply, auxiliary qubits, calls to functions, final
expressions without semicolon, and calls to the previous operations with
functors. P has no measurements, so its final state is unique: it is compared
with the state vector of the simulator, up to a global phase.

Usage:  python3 validation/random_programs.py [first seed] [number of programs]
Requires the maude binary in the PATH and MAUDE_LIB pointing to its prelude.
"""
import cmath, os, random, re, subprocess, sys, tempfile, warnings

warnings.filterwarnings("ignore")
os.environ.setdefault("QSHARP_PYTHON_TELEMETRY", "none")
from qdk import qsharp

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FIRST = int(sys.argv[1]) if len(sys.argv) > 1 else 1
COUNT = int(sys.argv[2]) if len(sys.argv) > 2 else 500
BATCH = 10


class Gen:
    def __init__(self, k):
        self.r, self.k = random.Random(k), k

    def idx(self, vs):
        """An index in 0..2 that depends on the variables in scope."""
        r = self.r
        if vs and r.random() < 0.75:
            v = r.choice(vs)
            return r.choice([v, v, f"({v} + 1) % 3", f"({v} + 2) % 3"])
        return str(r.randrange(3))

    def gate(self, vs, reg="q"):
        r, i = self.r, self.idx(vs)
        a, b, c = f"{reg}[{i}]", f"{reg}[({i} + 1) % 3]", f"{reg}[({i} + 2) % 3]"
        x = r.random()
        if x < 0.45:
            return f"{r.choice(['H', 'H', 'X', 'Y', 'Z', 'S', 'T'])}({a})"
        if x < 0.55:
            return f"{r.choice(['Rx', 'Ry', 'Rz'])}({r.randrange(-4, 5)}.0 * PI() / 2.0, {a})"
        if x < 0.62:
            return f"R1({r.randrange(-8, 9)}.0 * PI() / 4.0, {a})"
        if x < 0.92:
            return f"{r.choice(['CNOT', 'CNOT', 'CZ', 'CY', 'SWAP'])}({a}, {r.choice([b, c])})"
        return f"CCNOT({a}, {b}, {c})"

    def body(self, op, vs, depth, last=True):
        """Statements of a body; vs are the integer variables in scope."""
        r, out, vs = self.r, [], list(vs)
        n = r.randrange(2, 6) if depth else r.randrange(1, 4)
        for _ in range(n):
            x = r.random()
            if x < 0.28:            # binding, possibly shadowing another one
                v = r.choice(["i", "j"])
                e = r.choice([str(r.randrange(3)), f"Next({self.idx(vs)})", self.idx(vs)])
                out.append(f"let {v} = {e};")
                if v not in vs:
                    vs.append(v)
            elif x < 0.38 and depth:
                v = r.choice(["i", "j", "k"])
                rg = r.choice(["0..2", "0..1", "1..2"])
                out.append(f"for {v} in {rg} {{ {self.body(op, set(vs) | {v}, depth - 1)} }}")
            elif x < 0.46 and depth:
                c = f"{self.idx(vs)} {r.choice(['==', '<', '!='])} {r.randrange(3)}"
                out.append(f"if {c} {{ {self.body(op, vs, depth - 1)} }} else {{ {self.body(op, vs, depth - 1)} }}")
            elif x < 0.54 and depth:
                out.append(f"within {{ {self.body(op, vs, depth - 1)} }} apply {{ {self.body(op, vs, depth - 1)} }}")
            elif x < 0.60:          # auxiliary qubit, computed and uncomputed
                i = self.idx(vs)
                out.append(f"use a = Qubit(); within {{ CNOT(q[{i}], a); }} apply {{ {r.choice(['CZ', 'CNOT', 'CY'])}(a, q[({i} + 1) % 3]); }}")
            elif x < 0.72 and op > 0:
                f = r.choice(["", "Adjoint ", "Adjoint "])
                out.append(f"{f}U{self.k}_{r.randrange(op)}(q);")
            else:
                out.append(self.gate(vs) + ";")
        out.append(self.gate(vs) + r.choice(["", ";"]))
        return " ".join(out)

    def program(self):
        r, k = self.r, self.k
        ops = [f"  operation U{k}_{o}(q : Qubit[]) : Unit is Adj + Ctl {{ {self.body(o, [], 2)} }}"
               for o in range(3)]
        prep = " ".join(f"{g}(q[{i}]);" for i in range(4) for g in r.choice([["H"], ["H", "T"], ["H", "S"], ["X"], []]))
        ent = " ".join(f"CNOT(q[{i}], q[{i + 1}]);" for i in range(3) if r.random() < 0.5)
        calls = " ".join(r.choice([
            f"U{k}_2(r);", f"Adjoint U{k}_2(r);", f"Controlled U{k}_2([q[3]], r);",
            f"Controlled Adjoint U{k}_2([q[3]], r);", f"Adjoint Controlled U{k}_2([q[3]], r);"])
            for _ in range(r.randrange(1, 3)))
        ops.append(f"  operation P{k}(q : Qubit[]) : Unit {{ {prep} {ent} let r = [q[0], q[1], q[2]]; {calls} }}")
        return "\n".join(ops)


HEAD = "import Std.Math.*;\nfunction Next(i : Int) : Int { return (i + 1) % 3; }\n"
W = cmath.exp(1j * cmath.pi / 4)


def vec(text):
    """State vector (16 amplitudes, qubit 0 first) of the blocks printed by MaQ#."""
    text = text.replace(" ", "").replace("|0>", " 0").replace("|1>", " 1")
    full = {(): 1}
    order = []
    for nl, body in re.findall(r"q\[(.*?)\]:(.*?)(?=\(?q\[|$)", text):
        qs = [int(x) for x in nl]           # indices of one digit
        terms = {}
        for t in body.split("+"):
            ket = tuple(int(b) for b in re.findall(r" ([01])", t))
            if len(ket) != len(qs):
                raise ValueError(text)
            m = re.search(r"\((-?\d+),(-?\d+),(-?\d+),(-?\d+)\)", t)
            c = sum(int(x) * W**i for i, x in enumerate(m.groups())) if m else 1
            terms[ket] = terms.get(ket, 0) + c
        full = {k1 + k2: a * b for k1, a in full.items() for k2, b in terms.items()}
        order += qs
    if sorted(order) != [0, 1, 2, 3]:
        raise ValueError(text)
    v = [0] * 16
    for ket, a in full.items():
        v[sum(b << (3 - q) for q, b in zip(order, ket))] += a
    n = sum(abs(a) ** 2 for a in v) ** 0.5
    return [a / n for a in v]


def maude(progs):
    with tempfile.NamedTemporaryFile("w", suffix=".qs", delete=False) as f:
        f.write(HEAD + "\n".join(p for _, p in progs))
    cmds = [f"open {f.name}"] + [
        f"runnp P{k} (arr((qb(0), qb(1), qb(2), qb(3)))) in (q[0]: |0>) (q[1]: |0>) (q[2]: |0>) (q[3]: |0>)"
        for k, _ in progs] + ["q"]
    out = subprocess.run(["maude", "-no-banner", "-no-advise", "-allow-files", "qsharp-io.maude"],
                         input="\n".join(cmds) + "\n", capture_output=True, text=True, cwd=ROOT,
                         env={**os.environ, "PWD": ROOT}).stdout
    os.unlink(f.name)
    return [" ".join(b.split()) for b in out.split("Q#> ")[2:2 + len(progs)]]


def simulator(k, p):
    qsharp.init()
    qsharp.eval(HEAD + p)
    qsharp.eval(f"use qs = Qubit[4]; P{k}(qs);")
    return qsharp.dump_machine().as_dense_state()


def main():
    agree, bad = 0, []
    for s in range(FIRST, FIRST + COUNT, BATCH):
        progs = [(k, Gen(k).program()) for k in range(s, min(s + BATCH, FIRST + COUNT))]
        for (k, p), t in zip(progs, maude(progs)):
            try:
                v, w = vec(t.split("qubits:")[1].split("Bye")[0]), simulator(k, p)
                ok = abs(abs(sum(a.conjugate() * b for a, b in zip(w, v))) - 1) < 1e-9 and t.count("result:") == 1
                why = "states differ"
            except Exception as e:
                ok, why = False, f"{type(e).__name__}: {str(e)[:200]} / {t[:200]}"
            if ok:
                agree += 1
            else:
                bad.append(k)
                print(f"seed {k}: {why}\n{p}\n", flush=True)
    print(f"{agree} of {COUNT} random programs agree" + (f"; disagree: {bad}" if bad else ""))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
