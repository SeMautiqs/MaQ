namespace AutoQRUSFault {
    // Figure8 of rus.qs with a seeded fault: after a failed attempt, the loop only
    // resets the data qubit t, so it never ends. No final state is wrong.

    operation Figure8Fault(anc : Qubit, t : Qubit) : Unit {
        H(anc);
        T(anc);
        CNOT(anc, t);
        H(anc);
        CNOT(anc, t);
        T(anc);
        H(anc);
        X(anc);
        mutable r = M(anc);
        while r == Zero {
            Reset(t);            // the fault: the data is lost and
            set r = M(anc);      //   the attempt is not repeated
        }
        Reset(anc);
    }
}
