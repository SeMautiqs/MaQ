// Relabel(current, updated): current[i] now refers to the qubit that was updated[i].
// Each operation is compared with the QDK simulator.
//   python3 validation/validate.py 4000 relabel
namespace Relabeling {
    open Microsoft.Quantum.Canon;
    open Microsoft.Quantum.Measurement;

    // each of the first three qubits has a different probability of One: 1, 1/2 - sqrt(2)/4, 0
    operation Prepare(qs : Qubit[]) : Unit {
        X(qs[0]);
        H(qs[1]);
        T(qs[1]);
        H(qs[1]);
    }

    // with two qubits it is a SWAP, also of entangled qubits
    operation TwoQubits() : Result[] {
        use qs = Qubit[3];
        H(qs[0]);
        CNOT(qs[0], qs[2]);
        X(qs[1]);
        Relabel([qs[0], qs[1]], [qs[1], qs[0]]);
        CNOT(qs[1], qs[2]);
        MResetEachZ(qs)
    }

    // a cycle and its inverse are different
    operation Cycle() : Result[] {
        use qs = Qubit[4];
        Prepare(qs);
        Relabel(qs[0..2], [qs[1], qs[2], qs[0]]);
        MResetEachZ(qs)
    }

    operation AdjointCycle() : Result[] {
        use qs = Qubit[4];
        Prepare(qs);
        Adjoint Relabel(qs[0..2], [qs[1], qs[2], qs[0]]);
        MResetEachZ(qs)
    }

    // the order of both arrays is free
    operation AnyOrder() : Result[] {
        use qs = Qubit[4];
        Prepare(qs);
        CNOT(qs[1], qs[3]);
        Relabel([qs[3], qs[0], qs[1]], [qs[1], qs[3], qs[0]]);
        H(qs[2]);
        MResetEachZ(qs)
    }

    // the phases follow the qubits: the circuit is undone on the new labels
    operation Phases() : Result[] {
        use qs = Qubit[3];
        H(qs[0]);
        CNOT(qs[0], qs[1]);
        T(qs[1]);
        CNOT(qs[1], qs[2]);
        H(qs[1]);
        S(qs[1]);
        Relabel(qs, [qs[2], qs[0], qs[1]]);
        Adjoint S(qs[2]);
        H(qs[2]);
        CNOT(qs[2], qs[0]);
        Adjoint T(qs[2]);
        CNOT(qs[1], qs[2]);
        H(qs[1]);
        T(qs[0]);
        MResetEachZ(qs)
    }

    // in within/apply the relabeling is undone; the two arrays are given as a tuple
    operation InWithin() : Result[] {
        use qs = Qubit[3];
        Prepare(qs);
        within {
            let p = (qs, [qs[1], qs[2], qs[0]]);
            Relabel(p);
        } apply {
            CNOT(qs[0], qs[1]);
            X(qs[2]);
        }
        MResetEachZ(qs)
    }

    // as the arguments of an operation, with no qubits, and with the identity
    operation Corner() : Result[] {
        use qs = Qubit[3];
        Prepare(qs);
        let op = Relabel;
        op(qs, qs[1..2] + [qs[0]]);
        let none : Qubit[] = [];
        Relabel(none, none);
        Relabel(qs, qs);
        ApplyToEach(Relabel(_, [qs[1], qs[0]]), [[qs[0], qs[1]]]);
        MResetEachZ(qs)
    }

    // qubits allocated and released after the relabeling
    operation WithAllocation() : Result[] {
        use qs = Qubit[2];
        X(qs[1]);
        if Length(qs) == 2 {
            use a = Qubit();
            H(a);
            CNOT(a, qs[0]);
            Relabel([qs[0], a, qs[1]], [a, qs[1], qs[0]]);
            X(a);
        }
        MResetEachZ(qs)
    }
}
