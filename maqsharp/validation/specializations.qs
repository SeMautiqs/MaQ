namespace Specializations {
  import Std.Arrays.*;
  import Std.Math.*;
  // explicit specializations whose bodies differ from the generated ones,
  // so that the result tells which one is used
  operation A(q : Qubit) : Unit is Adj + Ctl {
    body (...) { H(q); }
    adjoint (...) { X(q); }
  }
  operation C(q : Qubit) : Unit is Adj + Ctl {
    body (...) { X(q); }
    controlled (cs, ...) { Controlled Z(cs, q); }
  }
  operation CA(q : Qubit) : Unit is Adj + Ctl {
    body (...) { X(q); }
    adjoint (...) { X(q); }
    controlled (cs, ...) { Controlled Z(cs, q); }
    controlled adjoint (cs, ...) { Controlled X(cs, q); }
  }
  operation CS(q : Qubit) : Unit is Adj + Ctl {
    body (...) { X(q); }
    adjoint (...) { H(q); }
    controlled (cs, ...) { Controlled Z(cs, q); }
    controlled adjoint self;
  }
  operation CD(q : Qubit) : Unit is Adj + Ctl {
    body (...) { Y(q); }
    adjoint (...) { X(q); }
    controlled (cs, ...) { Controlled Z(cs, q); }
    controlled adjoint distribute;
  }
  operation AutoAll(q : Qubit) : Unit is Adj + Ctl {
    body (...) { X(q); }
    adjoint auto;
    controlled auto;
    controlled adjoint auto;
  }
  operation SelfAdj(q : Qubit) : Unit is Adj {
    body (...) { H(q); T(q); }
    adjoint self;
  }
  // H T H T on |0>: Adjoint SelfAdj applies the body again, not its inverse
  operation SelfAdjoint() : Result { use q = Qubit(); SelfAdj(q); Adjoint SelfAdj(q); H(q); return MResetZ(q); }
  // Adjoint A uses X -> One
  operation ExplicitAdjoint() : Result { use q = Qubit(); Adjoint A(q); return MResetZ(q); }
  // Controlled C uses CZ -> Zero
  operation ExplicitControlled() : Result { use (c, q) = (Qubit(), Qubit()); X(c); Controlled C([c], q); Reset(c); return MResetZ(q); }
  // Controlled Adjoint C inverts the controlled body (CZ) -> Zero
  operation InvertControlled() : Result { use (c, q) = (Qubit(), Qubit()); X(c); Controlled Adjoint C([c], q); Reset(c); return MResetZ(q); }
  // Controlled Adjoint A distributes the explicit adjoint (X) -> One
  operation DistributeAdjoint() : Result { use (c, q) = (Qubit(), Qubit()); X(c); Controlled Adjoint A([c], q); Reset(c); return MResetZ(q); }
  // explicit controlled adjoint (CX) -> One
  operation ExplicitControlledAdjoint() : Result { use (c, q) = (Qubit(), Qubit()); X(c); Controlled Adjoint CA([c], q); Reset(c); return MResetZ(q); }
  // controlled adjoint self = controlled (CZ) -> Zero
  operation ControlledAdjointSelf() : Result { use (c, q) = (Qubit(), Qubit()); X(c); Controlled Adjoint CS([c], q); Reset(c); return MResetZ(q); }
  // controlled adjoint distribute = controlled of the adjoint (X) -> One
  operation ControlledAdjointDistribute() : Result { use (c, q) = (Qubit(), Qubit()); X(c); Controlled Adjoint CD([c], q); Reset(c); return MResetZ(q); }
  // two controls, one off: nothing happens -> Zero
  operation TwoControls() : Result { use cs = Qubit[2]; use q = Qubit(); X(cs[0]); Controlled CA(cs, q); Controlled Adjoint CA(cs, q); ResetAll(cs); return MResetZ(q); }
  // generation directives only -> One
  operation GenerationDirectives() : Result { use (c, q) = (Qubit(), Qubit()); X(c); Controlled Adjoint AutoAll([c], q); Reset(c); return MResetZ(q); }
  // generated controlled specialization of a body that calls functions
  // (Rest, Length): only the operation calls are controlled
  operation GhzRest(qs : Qubit[]) : Unit is Adj + Ctl {
    let n = Length(qs);
    H(qs[0]);
    for q in Rest(qs) { CNOT(qs[0], q); }
  }
  // control in |+>: 0 with probability 1/2, 4 and 7 with probability 1/4 each
  operation ControlledWithFunctions() : Int {
    use c = Qubit();
    use qs = Qubit[2];
    H(c);
    Controlled GhzRest([c], qs);
    let r = (M(c) == One ? 4 | 0) + (M(qs[0]) == One ? 2 | 0) + (M(qs[1]) == One ? 1 | 0);
    ResetAll([c] + qs);
    return r;
  }

  // the generated adjoint keeps the binding of Rest(qs) in front: GhzRest then its
  // adjoint gives back |000>, and H on the first qubit then gives 0 or 4
  operation AdjointWithFunctions() : Int {
    use qs = Qubit[3];
    GhzRest(qs);
    Adjoint GhzRest(qs);
    H(qs[0]);
    let r = (M(qs[0]) == One ? 4 | 0) + (M(qs[1]) == One ? 2 | 0) + (M(qs[2]) == One ? 1 | 0);
    ResetAll(qs);
    return r;
  }

  operation LoopsAdjCtl(qs : Qubit[]) : Unit is Adj + Ctl {
    for q in qs {
      H(q);
    }
    for i in 0..Length(qs) - 2 {
      CNOT(qs[i], qs[i + 1]);
    }
    S(qs[0]);
  }

  // Controlled Adjoint is generated as the controlled version of the adjoint, whose
  // loops run downwards: the control in |+> must come back to |+>, so the result is 0
  operation ControlledAdjointLoops() : Int {
    use c = Qubit();
    use qs = Qubit[3];
    H(c);
    Controlled LoopsAdjCtl([c], qs);
    Controlled Adjoint LoopsAdjCtl([c], qs);
    H(c);
    let r = (M(c) == One ? 8 | 0) + (M(qs[0]) == One ? 4 | 0) + (M(qs[1]) == One ? 2 | 0) + (M(qs[2]) == One ? 1 | 0);
    ResetAll([c] + qs);
    return r;
  }

  // calls without ; at the end of a block are statements, also for the functors
  operation FinalCall(qs : Qubit[]) : Unit is Adj + Ctl {
    for q in qs { H(q); T(q) }
    if Length(qs) > 1 { CNOT(qs[0], qs[1]) } else { X(qs[0]) }
    within { S(qs[0]) } apply { H(qs[0]) }
    T(qs[1])
  }

  operation AdjointFinalCall() : Int {
    use qs = Qubit[2];
    H(qs[0]);
    FinalCall(qs);
    Adjoint FinalCall(qs);
    H(qs[0]);
    let r = (M(qs[0]) == One ? 2 | 0) + (M(qs[1]) == One ? 1 | 0);
    ResetAll(qs);
    return r;
  }

  operation ControlledFinalCall() : Int {
    use c = Qubit();
    use qs = Qubit[2];
    H(c);
    Controlled FinalCall([c], qs);
    H(c);
    let r = (M(c) == One ? 4 | 0) + (M(qs[0]) == One ? 2 | 0) + (M(qs[1]) == One ? 1 | 0);
    ResetAll([c] + qs);
    return r;
  }

  operation LoopsCtl(q : Qubit) : Unit is Ctl {
    mutable i = 0;
    while i < 3 { X(q); set i += 1; }
    repeat { H(q); set i += 1; } until i >= 5 fixup { T(q); }
    return S(q);
  }

  // while, repeat and return in a generated controlled specialization
  operation ControlledLoops() : Int {
    use c = Qubit();
    use q = Qubit();
    H(c);
    Controlled LoopsCtl([c], q);
    H(c);
    let r = (M(c) == One ? 2 | 0) + (M(q) == One ? 1 | 0);
    ResetAll([c, q]);
    return r;
  }

  // calls in a generated controlled specialization: those to operations are
  // controlled, also when their value is bound; those to functions are not
  function SumTo(n : Int) : Int {
    mutable s = 0;
    for i in 1..n { set s += i; }
    return s;
  }

  function CheckPositive(n : Int) : Unit {
    if n <= 0 { fail "not positive"; }
  }

  operation BoundCalls(op : (Qubit => Unit is Adj + Ctl), q : Qubit) : Unit is Ctl {
    let u = H(q);
    mutable v = T(q);
    set v = op(q);
    let n = SumTo(2);
    CheckPositive(n);
    if n == 3 { let w = S(q); }
    let z = if n > 5 { X(q) } else { H(q) };
  }

  operation ControlledBoundCalls() : Int {
    use c = Qubit();
    use q = Qubit();
    H(c);
    Controlled BoundCalls([c], (H, q));
    H(c);
    let r = (M(c) == One ? 2 | 0) + (M(q) == One ? 1 | 0);
    ResetAll([c, q]);
    return r;
  }

  // bindings that shadow others: the adjoint of each statement must see the
  // binding that was in scope in the original order
  operation Shadowed(qs : Qubit[]) : Unit is Adj + Ctl {
    let i = 0;
    H(qs[i]);
    let i = i + 1;
    CNOT(qs[0], qs[i]);
    T(qs[i]);
  }

  operation AdjointShadowing() : (Result, Result) {
    use qs = Qubit[2];
    Shadowed(qs);
    Adjoint Shadowed(qs);
    return (MResetZ(qs[0]), MResetZ(qs[1]));
  }

  operation ShadowedLoop(qs : Qubit[]) : Unit is Adj + Ctl {
    for k in 0..1 {
      let i = k;
      Ry(PI() / 2.0, qs[i]);
      let i = 1 - i;
      CNOT(qs[k], qs[i]);
    }
  }

  operation ControlledAdjointShadowing() : (Result, Result) {
    use (c, qs) = (Qubit(), Qubit[2]);
    H(qs[0]);
    H(c);
    Controlled Adjoint ShadowedLoop([c], qs);
    Reset(c);
    return (MResetZ(qs[0]), MResetZ(qs[1]));
  }
}
