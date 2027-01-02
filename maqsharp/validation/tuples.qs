// Calls with a tuple as the whole list of arguments: in Q#, f(a, b) and f(p), with
// p = (a, b), are the same call (validation against the simulator).
namespace Tuples {
    import Std.Math.*;

    operation Two(a : Qubit, b : Qubit) : Unit is Adj + Ctl { S(a); CNOT(a, b); }
    operation Pair(p : (Qubit, Qubit)) : Unit is Adj + Ctl { let (a, b) = p; S(a); CNOT(a, b); }
    operation Nested(a : Qubit, (b : Qubit, c : Qubit)) : Unit is Adj + Ctl { CNOT(a, b); CNOT(b, c); }
    operation Explicit(a : Qubit, b : Qubit) : Unit is Adj + Ctl {
        body (...) { S(a); CNOT(a, b); }
        adjoint (...) { CNOT(a, b); Adjoint S(a); }
        controlled (cs, ...) { Controlled S(cs, a); Controlled CNOT(cs, (a, b)); }
    }
    function Sub(a : Int, b : Int) : Int { return 10 * a - b; }

    operation Intrinsics() : Result[] {
        use d = Qubit[5];
        let (p, t, r) = ((d[0], d[1]), (d[1], d[2], d[3]), (PI(), d[0]));
        let (u, s) = ((d[0], d[2]), (PI() / 2.0, d[4]));
        Rx(r);
        CNOT(p);
        X(d[2]);
        CCNOT(t);
        Adjoint CNOT(u);
        H(d[4]);
        R1(s);
        Adjoint R1(s);
        H(d[4]);
        return MResetEachZ(d);
    }

    operation Operations() : Result[] {
        use d = Qubit[3];
        let p = (d[0], d[1]);
        H(d[0]);
        Two(p);
        Adjoint Two(p);
        Two(p);
        Pair(p);
        Pair(d[0], d[1]);
        Explicit(p);
        Adjoint Explicit(p);
        Nested(d[0], (d[1], d[2]));
        let n = (d[0], (d[1], d[2]));
        Nested(n);
        Nested(n);
        H(d[0]);
        return MResetEachZ(d);
    }

    operation ControlledTuples() : Result[] {
        use (c, d) = (Qubit(), Qubit[2]);
        let (p, q) = ((d[0], d[1]), ([c], (d[0], d[1])));
        ApplyToEach(H, [c, d[0]]);
        Controlled CNOT([c], p);
        Controlled Two(q);
        Controlled Adjoint Two([c], p);
        Controlled Pair([c], p);
        Controlled Pair(q);
        Controlled Explicit(q);
        Controlled CNOT(q);
        H(d[0]);
        return MResetEachZ([c] + d);
    }

    operation Closures() : Result[] {
        use d = Qubit[3];
        let (p, f, g) = ((d[0], d[1]), (a, b) => CNOT(a, b), CNOT);
        X(d[0]);
        f(p);
        let h = Nested(d[0], _);
        h(d[1], d[2]);
        h((d[1], d[2]));
        g(p);
        Adjoint f(p);
        Controlled f([d[0]], (d[1], d[2]));
        return MResetEachZ(d);
    }

    operation EachPair() : Result[] {
        use d = Qubit[4];
        let chain = [(d[0], d[1]), (d[1], d[2])];
        X(d[0]);
        ApplyToEach(CNOT, chain);
        ApplyToEach((a, b) => CNOT(a, b), [(d[2], d[3])]);
        Adjoint ApplyToEachA((a, b) => CNOT(a, b), chain);
        ApplyToEach(Two, chain);
        Adjoint ApplyToEachA(Pair, chain);
        return MResetEachZ(d);
    }

    operation FunctionsOfPairs() : Int[] {
        let p = (4, 7);
        return [Sub(p), MaxI(p), MinI(4, 7)] + Std.Arrays.Mapped(Sub, [(1, 2), (3, 4)])
            + Std.Arrays.Mapped((a, b) -> a * b, [(1, 2), (3, 4)]);
    }
}
