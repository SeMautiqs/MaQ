// while with calls in the condition, which is evaluated in each iteration.
// Each operation is compared with the QDK simulator.
//   python3 validation/validate.py 4000 while
namespace WhileCalls {
    open Microsoft.Quantum.Measurement;

    operation IsOne(q : Qubit) : Bool { return M(q) == One; }

    function Below(a : Int, b : Int) : Bool { return a < b; }

    // the body is executed as many times as the condition holds
    operation Flip() : (Int, Result) {
        use q = Qubit();
        X(q);
        mutable n = 0;
        while M(q) == One { X(q); set n += 1; }
        return (n, M(q));
    }

    // finitely many branches: the condition measures again in each iteration
    operation Attempts() : (Int, Int) {
        use q = Qubit();
        mutable n = 0;
        mutable left = 4;
        H(q);
        while IsOne(q) {
            set n += 1;
            set left -= 1;
            X(q);
            if left > 0 { H(q); }
        }
        return (n, left);
    }

    // the second operand of and is only evaluated if the first one holds
    operation Lazy() : (Int, Int) {
        use q = Qubit();
        H(q);
        mutable n = 0;
        while n < 3 and IsOne(q) { Reset(q); H(q); set n += 1; }
        let r = MResetZ(q) == One ? 1 | 0;
        return (n, r);
    }

    // a condition that does not hold at the start, and one with several calls
    operation SeveralCalls() : (Int, Int) {
        use (a, b) = (Qubit(), Qubit());
        mutable n = 0;
        while IsOne(a) { set n += 100; X(a); }
        H(a);
        CNOT(a, b);
        X(b);
        while M(a) != M(b) and n < 2 { X(a); X(b); set n += 1; }
        let r = MResetZ(a) == One ? 1 | 0;
        Reset(b);
        return (n, r);
    }

    // nested loops, with variables of the body that shadow others
    operation Nested() : (Int, Int) {
        use (a, b) = (Qubit(), Qubit());
        mutable (n, m) = (0, 0);
        let k = 10;
        X(a);
        while IsOne(a) {
            let k = 1;
            X(b);
            while IsOne(b) {
                let k = 2;
                set m += k;
                if m == 2 { H(b); } else { Reset(b); }
            }
            set n += k;
            if n == 2 { X(a); }
        }
        return (n + k, m);
    }

    // return inside the loop, and elif with calls in the body
    operation Returns() : Int {
        use q = Qubit();
        H(q);
        mutable n = 0;
        while M(q) == One {
            set n += 1;
            if n == 3 { Reset(q); return 30; }
            elif M(q) == Zero { return -1; }
            H(q);
        }
        return n;
    }

    // calls to functions, in functions and in controlled operations
    function Count(k : Int) : Int {
        mutable n = 0;
        while Below(n * n, k) { set n += 1; }
        return n;
    }

    operation Rotate(q : Qubit) : Unit is Ctl {
        mutable n = 0;
        while Below(n, 2) { S(q); set n += 1; }
    }

    operation Functions() : (Int, Int, Result, Result) {
        use (c, q) = (Qubit(), Qubit());
        H(c);
        H(q);
        Controlled Rotate([c], q);
        H(q);
        return (Count(10), Count(0), MResetZ(c), MResetZ(q));
    }
}
