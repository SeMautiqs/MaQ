// Programs of the tutorial (TUTORIAL.md).
namespace Tutorial {
    open Microsoft.Quantum.Diagnostics;

    // 1. Two entangled qubits: both measurements give the same result.
    operation Bell() : (Result, Result) {
        use (p, q) = (Qubit(), Qubit());
        H(p);
        CNOT(p, q);
        return (MResetZ(p), MResetZ(q));
    }

    // 2. Teleportation of the state of msg to target.
    operation Teleport(msg : Qubit, target : Qubit) : Unit {
        use register = Qubit();
        H(register);
        CNOT(register, target);
        CNOT(msg, register);
        H(msg);
        if M(msg) == One { Z(target); }
        if M(register) == One { X(target); }
        Reset(register);
    }

    // 3. The same program with a fault: the phase is not corrected.
    operation NoPhaseFix(msg : Qubit, target : Qubit) : Unit {
        use register = Qubit();
        H(register);
        CNOT(register, target);
        CNOT(msg, register);
        H(msg);
        let r = M(msg);
        if M(register) == One { X(target); }
        Reset(register);
    }

    // 4. Repeat until success: it applies H until the measurement gives One.
    operation UntilOne() : Result {
        use q = Qubit();
        repeat { H(q); } until M(q) == One fixup { Reset(q); }
        Reset(q);
        return One;
    }

    // 5. A loop that repeats the measurement but not the gate: if the first result is
    //    Zero, so are the others, and the loop never ends.
    operation MayNotEnd() : Result {
        use q = Qubit();
        H(q);
        mutable r = M(q);
        while r == Zero { set r = M(q); }
        Reset(q);
        return One;
    }

    // 6. The qubit is released without a reset.
    operation Dirty() : Result {
        use q = Qubit();
        H(q);
        return M(q);
    }

    // 7. A controlled phase, computed with a functor, and undone with its adjoint.
    operation Phase(c : Qubit, t : Qubit) : Unit is Adj + Ctl {
        H(t);
        Controlled T([c], t);
        H(t);
    }
    operation PhaseTwice(c : Qubit, t : Qubit) : Unit {
        Phase(c, t);
        Adjoint Phase(c, t);
    }

    // 8. An outcome with an irrational probability.
    operation HTH() : Result {
        use q = Qubit();
        H(q);
        T(q);
        H(q);
        return MResetZ(q);
    }

    // 9. Two bits in one qubit.
    operation Superdense(b1 : Bool, b2 : Bool) : (Result, Result) {
        use (alice, bob) = (Qubit(), Qubit());
        H(alice);
        CNOT(alice, bob);
        if b2 { X(alice); }
        if b1 { Z(alice); }
        CNOT(alice, bob);
        H(alice);
        return (MResetZ(alice), MResetZ(bob));
    }

    // 10. A test that depends on the amplitudes: after H, the qubit is in |0> only if
    //     both amplitudes are equal.
    operation AskZero(q : Qubit) : Bool {
        H(q);
        return CheckZero(q);
    }

    // 11. A Bell pair whose first qubit is measured with the second one still alive.
    operation HalfBell(p : Qubit, q : Qubit) : Result {
        H(p);
        CNOT(p, q);
        return M(p);
    }
}
