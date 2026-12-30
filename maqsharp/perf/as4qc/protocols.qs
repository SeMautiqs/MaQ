// The protocols of the examples of AS4QC, in Q#
operation Correct(m1 : Qubit, m2 : Qubit, target : Qubit) : Unit {
    if M(m1) == One { X(target); }
    if M(m2) == One { Z(target); }
    Reset(m1);
    Reset(m2);
}

// Teleportation of source through hops intermediate nodes (relay.maude for hops = 2)
operation Chain(source : Qubit, target : Qubit, hops : Int) : Unit {
    SWAP(source, target);
    for i in 1..hops {
        use (here, there) = (Qubit(), Qubit());
        H(here);
        CNOT(here, there);
        CNOT(target, here);
        H(target);
        Correct(here, target, there);
        SWAP(target, there);
    }
}

operation Swapping(q0 : Qubit, q3 : Qubit) : Unit {
    use (q1, q2) = (Qubit(), Qubit());
    H(q0); CNOT(q0, q1);
    H(q2); CNOT(q2, q3);
    CNOT(q1, q2); H(q1);
    Correct(q2, q1, q3);
}

// Network coding (networkcoding.maude), with the same qubits
operation Con(q : Qubit[], a : Int, b : Int, c : Int) : Unit {
    CNOT(q[a], q[b]);
    if M(q[b]) == One { X(q[c]); }
}

operation Rem(q : Qubit[], a : Int, b : Int) : Unit {
    H(q[a]);
    if M(q[a]) == One { Z(q[b]); }
}

operation NetworkCoding(q : Qubit[]) : Unit {
    for i in 0..2..12 { H(q[i]); CNOT(q[i], q[i + 1]); }
    Con(q, 0, 2, 3);
    Con(q, 4, 6, 7);
    CNOT(q[3], q[8]);
    CNOT(q[7], q[8]);
    if M(q[8]) == One { X(q[9]); }
    Con(q, 9, 10, 11);
    Con(q, 9, 12, 13);
    CNOT(q[13], q[5]);
    CNOT(q[11], q[1]);
    Rem(q, 11, 9);
    Rem(q, 13, 9);
    H(q[9]);
    if M(q[9]) == One { Z(q[3]); Z(q[7]); }
    Rem(q, 3, 0);
    Rem(q, 7, 4);
}

operation Network(q0 : Qubit, q5 : Qubit, q1 : Qubit, q4 : Qubit) : Unit {
    use r = Qubit[10];
    let q = [q0, q1, r[0], r[1], q4, q5] + r[2..9];
    NetworkCoding(q);
    ResetAll(r);
}
