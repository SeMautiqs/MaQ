// Blocks that end in an expression without ;
namespace Blocks {
    function Sign(n : Int) : Int {
        if n < 0 { -1 } elif n == 0 { let z = 0; z } else { 1 }
    }

    // expressions at the end of a block: the value of an operation or a function,
    // or a statement of an inner block, which does not end the operation
    operation FinalExpressions() : (Int, Int, Result, Result) {
        use qs = Qubit[2];
        for q in qs { X(q) }
        if true { CNOT(qs[0], qs[1]) }
        let x = if Sign(-3) == -1 { let a = 2; let b = 3; a + b } else { 0 };
        let r = (Sign(4) + Sign(0), x, M(qs[0]), M(qs[1]));
        ResetAll(qs);
        r
    }
}
