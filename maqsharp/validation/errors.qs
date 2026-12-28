import Std.Convert.*;

// Runtime errors of Q#: no execution that reaches one may give a result

operation UnusedDivision() : Int {
    let n = 0;
    let x = 1 / n;
    return 7;
}

operation IndexInCondition() : Int {
    let a = [1, 2];
    let i = 5;
    return a[i] == 1 ? 1 | 0;
}

operation DivisionInArray() : Bool {
    let n = 0;
    return [1 / n] == [1];
}

operation SliceOutOfRange() : Int[] {
    let a = [1, 2, 3];
    let n = 5;
    return a[1..n];
}

operation RepeatedQubits() : Unit {
    use q = Qubit();
    CNOT(q, q);
}

operation NumberTooLarge() : Bool[] {
    return IntAsBoolArray(5, 2);
}

// One of the two branches divides by zero
operation ErrorInBranch() : Int {
    use q = Qubit();
    H(q);
    let r = MResetZ(q);
    let n = 0;
    if r == One { let x = 1 / n; }
    return 1;
}

// Not errors: the second operand is not needed, a variable shadows its own
// argument, and a function has the name of a library one
operation ShortCircuit() : Bool {
    let n = 0;
    return n != 0 and 1 / n == 0;
}

operation ShadowedArgument() : Result {
    use q = Qubit();
    X(q);
    let q = MResetZ(q);
    return q;
}

function Head(a : Int[]) : Int {
    return a[1];
}

operation UserHead() : Int {
    return Head([1, 2]);
}
