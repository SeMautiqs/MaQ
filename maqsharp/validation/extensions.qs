// Regression tests for the constructs of the extended subset. Each operation
// is compared with the Q# simulator by validate.py.
namespace Extensions {
    import Std.Diagnostics.*;
    import Std.Arrays.*;
    import Std.Convert.*;
    import Std.Math.*;

    // tuples as values and types, use of a tuple of qubits, implicit return
    operation BellTuple() : (Result, Result) {
        use (a, b) = (Qubit(), Qubit());
        H(a);
        CNOT(a, b);
        Std.Diagnostics.DumpMachine();
        (MResetZ(a), MResetZ(b))
    }

    // let and for with tuple patterns, assignments without set, ternary
    operation TuplePatterns() : Int {
        let (x, y) = (3, 4);
        mutable s = 0;
        for (p, q) in [(1, 2), (x, y)] {
            s += p * q;
        }
        s = s > 10 ? s | 0;
        s
    }

    // empty arrays, concatenation, slices, integer division and remainder
    operation Arrays() : Int {
        mutable a = [];
        for i in 1..5 {
            a += [i];
        }
        let b = a[1...];
        let c = a[...1];
        let d = a[1..2];
        Length(b) * 1000 + c[1] * 100 + d[1] * 10 + (17 / 5) % 2
    }

    // MResetEachZ and ApplyToEach, Message and Fact ignored
    operation EachQubit() : Result[] {
        use qs = Qubit[3];
        ApplyToEach(H, qs);
        Fact(Length(qs) == 3, "three qubits");
        Message($"Prepared {Length(qs)} qubits");
        MResetEachZ(qs)
    }

    // an operation passed as an argument, applied with Controlled
    operation ApplyTwice(op : Qubit => Unit is Adj + Ctl, q : Qubit) : Unit is Adj + Ctl {
        op(q);
        op(q);
    }

    operation OperationArgument() : (Result, Result, Result) {
        use (c, a, b) = (Qubit(), Qubit(), Qubit());
        H(c);
        Controlled ApplyTwice([c], (X, a));
        X(a);
        Controlled SWAP([c], (a, b));
        (MResetZ(c), MResetZ(a), MResetZ(b))
    }

    // Pauli measurements with Measure: parities of a Bell pair
    operation PauliParities() : (Result, Result, Result) {
        use (a, b) = (Qubit(), Qubit());
        H(a);
        CNOT(a, b);
        let zz = Measure([PauliZ, PauliZ], [a, b]);
        let xx = Measure([PauliX, PauliX], [a, b]);
        let x = Measure([PauliX], [a]);
        ResetAll([a, b]);
        (zz, xx, x)
    }

    // ApplyControlledOnInt and the array functions of the library
    operation ControlledOnInt() : Result[] {
        use qs = Qubit[3];
        H(Head(qs));
        ApplyControlledOnInt(1, X, Most(qs), Tail(qs));
        MResetEachZ(qs)
    }

    // fail is reported as a stuck execution; here it is never reached
    operation FailNotReached() : Int {
        use q = Qubit();
        if M(q) == One {
            fail "unreachable";
        }
        7
    }

    // shadowing: redeclaration in the same scope and in inner blocks; set
    // updates the innermost binding, and closing a block recovers the outer one
    operation Shadowing() : (Int, Int, Result) {
        let x = 1;
        let x = x + 1;
        mutable y = 10;
        for i in 0..1 {
            let x = i;
            mutable y = x;
            set y += 100;
        }
        if x == 2 {
            set y += 1;
            let y = 0;
        }
        use q = Qubit();
        H(q);
        let r = M(q);
        if r == One {
            let r = Zero;
            X(q);
        }
        (x, y, r)
    }

    // tuple patterns in the parameters, also nested: teleportation with the
    // classical message passed as a pair, and a sum of nested components
    operation SendBits(a : Qubit, m : Qubit) : (Bool, Bool) {
        CNOT(m, a);
        H(m);
        (M(m) == One, M(a) == One)
    }

    operation FixBits(q : Qubit, (b1 : Bool, b2 : Bool)) : Unit {
        if b1 { Z(q); }
        if b2 { X(q); }
    }

    function Digits(((x : Int, y : Int), z : Int), w : Int) : Int {
        x + 10 * y + 100 * z + 1000 * w
    }

    operation TupleParameters() : (Result, Int) {
        use (a, b, m) = (Qubit(), Qubit(), Qubit());
        H(m);
        S(m);
        H(m);
        H(a);
        CNOT(a, b);
        FixBits(b, SendBits(a, m));
        H(b);
        S(b);
        H(b);
        let r = MResetZ(b);
        ResetAll([a, m]);
        (r, Digits(((1, 2), 3), 4))
    }

    // lambdas and partial application, of functions and of operations
    function AddPair(x : Int, y : Int) : Int { x + y }

    operation Lambdas() : (Int, Int, Result, Result) {
        let inc = x -> x + 1;
        let add10 = AddPair(_, 10);
        let flip = q => X(q);
        let rot = R1(PI() / 2.0, _);
        use (a, b) = (Qubit(), Qubit());
        H(a);
        rot(a);
        rot(a);
        H(a);
        flip(a);
        H(b);
        (inc(1), add10(5), MResetZ(a), MResetZ(b))
    }

    // bitwise operators, powers, hexadecimal and binary literals, typed
    // declarations, division assignment, and ranges with a negative step
    operation BitsAndRanges() : (Int, Int, Int, Result) {
        let a : Int = 0x0F &&& 0b1010;
        let b = (a ||| (1 <<< 4)) ^^^ (~~~(-4));
        mutable s = 0;
        for i in 10..-3..0 {
            s += i;
        }
        mutable d = 100;
        d /= 7;
        use q = Qubit();
        if (b >>> 1) % 2 == 1 {
            H(q);
        }
        (b, 2 ^ 10 + s, d, MResetZ(q))
    }

    // if as an expression, interpolated strings, and higher-order functions
    // and conversions of the library
    operation HigherOrder() : (String, Int, Int, Int) {
        use qs = Qubit[3];
        ApplyToEach(H, qs);
        let rs = MResetEachZ(qs);
        let n = ResultArrayAsInt(rs);
        let parity = if n % 2 == 0 { "even" } else { "odd" };
        let bits = Mapped(r -> r == One, rs);
        let ones = Fold((acc, x) -> acc + (x ? 1 | 0), 0, bits);
        let rev = BoolArrayAsInt(Reversed(bits));
        mutable w = 0;
        for (i, x) in Enumerated(bits) {
            if x {
                w += i;
            }
        }
        ($"{parity}-{ones}", rev, w, MaxI(n, 3))
    }

    // partial applications passed as operations, with Adjoint and Controlled
    // on the resulting closures (as in Grover's search of the Katas)
    operation ReflectAbout(prep : Qubit[] => Unit is Adj + Ctl, qs : Qubit[]) : Unit is Adj + Ctl {
        within {
            Adjoint prep(qs);
            ApplyToEachA(X, qs);
        } apply {
            Controlled Z(qs[1...], qs[0]);
        }
    }

    operation PartialFunctors() : Bool[] {
        use (c, qs) = (Qubit(), Qubit[2]);
        let prep = ApplyToEachCA(H, _);
        prep(qs);
        ReflectAbout(prep, qs);
        H(c);
        Controlled prep([c], qs);
        let rs = MResetEachZ(qs);
        Reset(c);
        ResultArrayAsBoolArray(rs)
    }

    // CheckZero and CheckAllZero do not measure: after the check on |+>, the
    // second H brings the qubit back to |0> -> [true, false, true, false, false]
    operation CheckZeroDiagnostics() : Bool[] {
        use (q, qs) = (Qubit(), Qubit[2]);
        let z0 = CheckZero(q);
        H(q);
        let zPlus = CheckZero(q);
        H(q);
        let zBack = CheckZero(q);
        X(qs[1]);
        let allZ = CheckAllZero(qs);
        H(qs[0]);
        let allZ2 = CheckAllZero([q, qs[0]]);
        ResetAll([q] + qs);
        [z0, zPlus, zBack, allZ, allZ2]
    }
}
