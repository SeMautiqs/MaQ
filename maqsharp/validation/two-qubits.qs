// Programs verified from symbolic states of two qubits, e.g., an arbitrary
// entangled state of msgs, with four symbolic amplitudes

operation TeleportOne(msg : Qubit, target : Qubit) : Unit {
    use register = Qubit();
    H(register);
    CNOT(register, target);
    CNOT(msg, register);
    H(msg);
    if M(msg) == One { Z(target); }
    if M(register) == One { X(target); }
    Reset(register);
    Reset(msg);
}

// Teleportation of two qubits, one by one: their entanglement is preserved
operation TeleportPair(msgs : Qubit[], targets : Qubit[]) : Unit {
    for i in 0..1 {
        TeleportOne(msgs[i], targets[i]);
    }
}

// The same with a fault: the second correction uses Y instead of X
operation TeleportPairFault(msgs : Qubit[], targets : Qubit[]) : Unit {
    TeleportOne(msgs[0], targets[0]);
    use register = Qubit();
    H(register);
    CNOT(register, targets[1]);
    CNOT(msgs[1], register);
    H(msgs[1]);
    if M(msgs[1]) == One { Z(targets[1]); }
    if M(register) == One { Y(targets[1]); }
    Reset(register);
    Reset(msgs[1]);
}

operation Exchange(p : Qubit, q : Qubit) : Unit {
    SWAP(p, q);
}

operation Twice(p : Qubit, q : Qubit) : Unit {
    CNOT(p, q);
    CNOT(p, q);
}
