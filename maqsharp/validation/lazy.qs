// The second operand of and/or, and the branches of a conditional expression, are
// only evaluated if they are needed, also when they contain calls. The final H gives
// Zero with probability 1 if q has not been measured, and 1/2 if it has.
function IsPositive(n : Int) : Bool {
    return n > 0;
}

function NotZero(n : Int) : Bool {
    if n == 0 { fail "zero"; }
    return true;
}

operation AndNotNeeded() : Result {
    use q = Qubit();
    H(q);
    let b = false and M(q) == One;
    H(q);
    return MResetZ(q);
}

operation AndNeeded() : (Result, Bool) {
    use q = Qubit();
    H(q);
    let b = true and M(q) == One;
    H(q);
    return (MResetZ(q), b);
}

operation OrNotNeeded() : Result {
    use q = Qubit();
    H(q);
    let b = true or M(q) == One;
    H(q);
    return MResetZ(q);
}

operation OrNeeded() : (Result, Bool) {
    use q = Qubit();
    H(q);
    let b = false or M(q) == One;
    H(q);
    return (MResetZ(q), b);
}

operation AndInCondition() : Result {
    use (p, q) = (Qubit(), Qubit());
    H(p);
    H(q);
    if M(p) == One and M(q) == One { X(q); }
    H(q);
    Reset(p);
    return MResetZ(q);
}

operation Chain() : (Bool, Result) {
    use qs = Qubit[3];
    ApplyToEach(H, qs);
    let b = M(qs[0]) == One and M(qs[1]) == One or not (M(qs[2]) == One);
    H(qs[2]);
    let r = M(qs[2]);
    ResetAll(qs);
    return (b, r);
}

operation ConditionalExpression() : (Result, Result) {
    use (p, q) = (Qubit(), Qubit());
    H(p);
    H(q);
    let r = M(p) == One ? M(q) | Zero;
    H(q);
    Reset(p);
    return (r, MResetZ(q));
}

operation AndInUntil() : Int {
    use (p, q) = (Qubit(), Qubit());
    mutable n = 0;
    repeat { H(p); H(q); set n += 1; }
    until n == 3 or M(p) == One and M(q) == One;
    H(q);
    Reset(p);
    Reset(q);
    return n;
}

operation FunctionNotNeeded() : Int {
    if false and NotZero(0) { return 0; }
    return 1;
}

operation FlipIf(n : Int, q : Qubit) : Unit is Adj + Ctl {
    let b = n < 5 and IsPositive(n);
    if b or IsPositive(-n) { T(q); H(q); }
    S(q);
}

operation AdjointAnd() : Result {
    use q = Qubit();
    H(q);
    FlipIf(1, q);
    Adjoint FlipIf(1, q);
    FlipIf(0, q);
    H(q);
    return MResetZ(q);
}

operation ControlledAnd() : (Result, Result) {
    use (c, q) = (Qubit(), Qubit());
    H(c);
    H(q);
    Controlled FlipIf([c], (2, q));
    Controlled Adjoint FlipIf([c], (-2, q));
    H(q);
    H(c);
    return (MResetZ(c), MResetZ(q));
}
