import Std.Diagnostics.*;
import Std.Math.*;

// The value of CheckZero depends on the amplitudes: it is true for a = b
operation TestZero(q : Qubit) : Int {
    H(q);
    let z = CheckZero(q);
    Reset(q);
    return z ? 1 | 0;
}

// The release of anc is correct only for a = b
operation SwapOut(q : Qubit) : Unit {
    use anc = Qubit();
    SWAP(q, anc);
    H(anc);
}

operation ReleaseThenX(q : Qubit) : Unit {
    SwapOut(q);
    X(q);
}

// One of the two branches calls a rotation outside the subset
operation StuckBranch() : Result {
    use q = Qubit();
    H(q);
    if M(q) == One { Rx(0.3, q); Reset(q); return One; }
    return Zero;
}

// for the initial states of homogeneity.txt
operation Id(q : Qubit) : Unit { }

// for the properties with negated equalities: the result is |0> only if a = b
operation ApplyH(q : Qubit) : Unit {
    H(q);
}
