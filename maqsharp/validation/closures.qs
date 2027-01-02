// ApplyToEach and its variants when the operation is a closure: a partial
// application or a lambda (validation against the simulator).
namespace Closures {
    import Std.Math.*;

    operation EachPartial() : Result[] {
        use d = Qubit[3];
        H(d[0]);
        ApplyToEach(CNOT(d[0], _), d[1..2]);
        return MResetEachZ(d);
    }

    operation EachLambda() : Result[] {
        use d = Qubit[3];
        H(d[0]);
        ApplyToEach(q => CNOT(d[0], q), d[1..2]);
        return MResetEachZ(d);
    }

    // functors in the closure, and a classical argument
    operation EachFunctorInside() : Result[] {
        use d = Qubit[3];
        ApplyToEach(H, d);
        ApplyToEachA(Adjoint R1(PI() / 2.0, _), d);
        ApplyToEachCA(Controlled S([d[0]], _), d[1..2]);
        ApplyToEach(H, d);
        return MResetEachZ(d);
    }

    operation EachAdjoint() : Result[] {
        use d = Qubit[3];
        ApplyToEach(H, d);
        ApplyToEachA(R1(PI() / 2.0, _), d);
        Adjoint ApplyToEachA(Controlled S([d[0]], _), d[1..2]);
        ApplyToEach(H, d);
        return MResetEachZ(d);
    }

    operation Link(r : Qubit[], i : Int) : Unit is Adj + Ctl {
        CNOT(r[i], r[i + 1]);
    }

    // the links of a chain do not commute: the adjoint starts by the last one
    operation EachAdjointOrder() : Result[] {
        use (d, e) = (Qubit[3], Qubit[3]);
        X(d[0]);
        X(e[0]);
        ApplyToEachA(Link(d, _), [0, 1]);
        Adjoint ApplyToEachA(Link(e, _), [0, 1]);
        return MResetEachZ(d + e);
    }

    operation EachControlled() : Result[] {
        use (c, d) = (Qubit(), Qubit[3]);
        H(c);
        X(d[0]);
        Controlled ApplyToEachC([c], (CNOT(d[0], _), d[1..2]));
        return MResetEachZ([c] + d);
    }

    operation EachControlledAdjoint() : Result[] {
        use (c, d) = (Qubit(), Qubit[3]);
        H(c);
        X(d[0]);
        Controlled Adjoint ApplyToEachCA([c], (Link(d, _), [0, 1]));
        return MResetEachZ([c] + d);
    }

    // the phases only cancel out if the closure is inverted
    operation EachControlledAdjointPhase() : Result[] {
        use (c, d) = (Qubit(), Qubit[2]);
        ApplyToEach(H, [c] + d);
        Controlled ApplyToEachCA([c], (R1(PI() / 2.0, _), d));
        Controlled Adjoint ApplyToEachCA([c], (R1(PI() / 2.0, _), d));
        ApplyToEach(H, [c] + d);
        return MResetEachZ([c] + d);
    }

    // as in the sample BitFlipCode.qs of the QDK
    operation Encode(q : Qubit, aux : Qubit[]) : Unit is Adj {
        ApplyToEachA(CNOT(q, _), aux);
    }

    operation EncodeDecode() : Result[] {
        use (q, aux) = (Qubit(), Qubit[2]);
        Ry(PI() / 2.0, q);
        Encode(q, aux);
        Z(q);
        Adjoint Encode(q, aux);
        H(q);
        return MResetEachZ([q] + aux);
    }

    // ApplyControlledOnInt and ApplyControlledOnBitString

    operation OnInt() : Result[] {
        use (c, d) = (Qubit[2], Qubit[2]);
        ApplyToEach(H, c);
        X(d[0]);
        ApplyControlledOnInt(2, CNOT(d[0], _), c, d[1]);
        return MResetEachZ(c + d);
    }

    operation OnBits() : Result[] {
        use (c, d) = (Qubit[2], Qubit[2]);
        ApplyToEach(H, c);
        X(d[0]);
        ApplyControlledOnBitString([false, true], q => CNOT(d[0], q), c, d[1]);
        return MResetEachZ(c + d);
    }

    // only the values of the controls that are not inverted give other results than 0
    operation OnIntAdjoint() : Result[] {
        use (c, d) = (Qubit[2], Qubit());
        ApplyToEach(H, c + [d]);
        ApplyControlledOnInt(1, R1(PI() / 2.0, _), c, d);
        Adjoint ApplyControlledOnInt(1, R1(PI() / 2.0, _), c, d);
        ApplyControlledOnBitString([true, true], R1(PI() / 2.0, _), c, d);
        ApplyControlledOnBitString([true, true], R1(PI() / 2.0, _), c, d);
        Adjoint ApplyControlledOnBitString([true, true], R1(PI() / 2.0, _), c, d);
        ApplyToEach(H, c + [d]);
        return MResetEachZ(c + [d]);
    }

    operation OnIntControlled() : Result[] {
        use (e, c, d) = (Qubit(), Qubit[2], Qubit[2]);
        ApplyToEach(H, [e] + c);
        X(d[0]);
        Controlled ApplyControlledOnInt([e], (2, CNOT(d[0], _), c, d[1]));
        Controlled ApplyControlledOnBitString([e], ([true, false], CNOT(d[0], _), c, d[1]));
        return MResetEachZ([e] + c + d);
    }

    operation OnIntControlledAdjoint() : Result[] {
        use (e, c, d) = (Qubit(), Qubit[2], Qubit());
        ApplyToEach(H, [e] + c + [d]);
        Controlled ApplyControlledOnInt([e], (1, R1(PI() / 2.0, _), c, d));
        Controlled Adjoint ApplyControlledOnInt([e], (1, R1(PI() / 2.0, _), c, d));
        Controlled ApplyControlledOnBitString([e], ([true, true], R1(PI() / 2.0, _), c, d));
        Controlled Adjoint ApplyControlledOnBitString([e], ([true, true], R1(PI() / 2.0, _), c, d));
        ApplyToEach(H, [e] + c + [d]);
        return MResetEachZ([e] + c + [d]);
    }
}
