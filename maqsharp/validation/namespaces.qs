// Regression tests for namespaces: callables with the same name in different
// namespaces, qualified names (also as values), aliases, imports of items,
// internal and export. Each operation is compared with the Q# simulator by
// validate.py.
namespace Namespaces.Inner {
    // same names as in Namespaces, with a different behaviour
    operation Prepare(q : Qubit) : Unit is Adj + Ctl {
        X(q);
    }

    internal operation Helper(q : Qubit) : Unit is Adj + Ctl {
        H(q);
    }

    operation Both(q : Qubit) : Unit is Adj + Ctl {
        Helper(q);
        Prepare(q);
    }

    function Count(n : Int) : Int {
        n + 1
    }

    export Prepare, Both, Count;
}

namespace Namespaces {
    import Std.Arrays.*;
    import Namespaces.Inner.Count as InnerCount;
    open Namespaces.Inner as In;

    operation Prepare(q : Qubit) : Unit is Adj + Ctl {
        H(q);
    }

    function Count(n : Int) : Int {
        2 * n
    }

    // the unqualified name is the one of the current namespace
    operation SameNames() : (Result, Result, Int, Int) {
        use (a, b) = (Qubit(), Qubit());
        Prepare(a);
        Namespaces.Inner.Prepare(b);
        (MResetZ(a), MResetZ(b), Count(3), InnerCount(3))
    }

    // qualified names as values, with an alias, in Adjoint, Controlled and ApplyToEach
    operation QualifiedValues() : Result[] {
        use qs = Qubit[3];
        let inner = Namespaces.Inner.Prepare;
        inner(qs[0]);
        ApplyToEach(In.Prepare, qs);
        Controlled In.Both([qs[1]], qs[2]);
        Adjoint In.Both(qs[1]);
        MResetEachZ(qs)
    }
}
