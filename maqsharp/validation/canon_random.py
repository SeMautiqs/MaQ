"""Random test of the uniqueness of the canonical form of numeric states.

For random vectors v of 1 to 3 qubits with coefficients in Z[w], checks that
canonQ gives the same block for v and for c v, where c is a random nonzero
element of Z[w] times a random unit w^j (1+sqrt 2)^k, and that a scaled
product of a one-qubit vector and a vector of 1 or 2 qubits is split into the
canonical forms of its factors. Only one-qubit factors are split: a product of
two entangled groups of qubits stays in one block.

Usage: python3 validation/canon_random.py [seed] [pairs]   (default 1 250)
"""
import itertools, os, random, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def mul(x,y):
    r=[0,0,0,0]
    for i in range(4):
        for j in range(4):
            k=i+j; s=1
            if k>=4: k-=4; s=-1
            r[k]+=s*x[i]*y[j]
    return tuple(r)
def rnd(m=4): 
    while True:
        x=tuple(random.randint(-m,m) for _ in range(4))
        if any(x): return x
def unit():
    u=(1,0,0,0)
    for _ in range(random.randint(0,7)): u=mul(u,(0,1,0,0))
    k=random.randint(-3,3); f=(1,1,0,-1) if k>0 else (-1,1,0,-1)
    for _ in range(abs(k)): u=mul(u,f)
    return u
def vec(n,zp=0.25):
    v={}
    for b in itertools.product('01',repeat=n):
        if random.random()>zp: v[b]=rnd()
    if not v: v[('0',)*n]=rnd()
    return v
def show(v):
    return " + ".join(f"({a},{b},{c},{d}) . "+" ".join(f"|{x}>" for x in k) for k,(a,b,c,d) in v.items())
def scal(c,v): return {k:mul(c,x) for k,x in v.items()}
def tens(v,w): return {k1+k2:mul(x,y) for k1,x in v.items() for k2,y in w.items()}
def tens(v,w): return {k1+k2:mul(x,y) for k1,x in v.items() for k2,y in w.items()}


def main():
    random.seed(int(sys.argv[1]) if len(sys.argv) > 1 else 1)
    pairs = int(sys.argv[2]) if len(sys.argv) > 2 else 250
    out = [f"load {os.path.join(ROOT, 'qsharp-state.maude')}", "select MAQ-STATE ."]
    for _ in range(pairs):
        n = random.choice([1, 2, 3])
        v = vec(n)
        c = mul(rnd(1), unit()) if random.random() < 0.7 else unit()
        q = " ".join(map(str, range(n)))
        out.append(f"red canonQ((q[{q}]: {show(v)})) == canonQ((q[{q}]: {show(scal(c, v))})) .")
        v1, v2, c = vec(1, 0.2), vec(random.choice([1, 2]), 0.2), unit()
        q2 = " ".join(map(str, range(1, 1 + len(next(iter(v2))))))
        out.append(f"red canonQ((q[0 {q2}]: {show(scal(c, tens(v1, v2)))})) == "
                   f"canonQ((q[0]: {show(v1)}) (q[{q2}]: {show(v2)})) .")
    out.append("q")
    res = subprocess.run(["maude", "-no-banner", "-no-advise"], input="\n".join(out) + "\n",
                         capture_output=True, text=True).stdout
    ok = res.count("result Bool: true")
    print(f"{ok}/{2 * pairs} checks hold")
    sys.exit(0 if ok == 2 * pairs else 1)


if __name__ == "__main__":
    main()
