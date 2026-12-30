import Mathlib.Data.Complex.BigOperators
import Mathlib.Data.Fintype.Pi
import Mathlib.Algebra.Star.BigOperators
import Mathlib.Logic.Relation
import Mathlib.Tactic.Ring
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.LinearCombination

/-!
# Soundness with symbolic amplitudes (Proposition 1 of the paper)

If `check` answers that a condition holds, it holds in every final state of the program for
every value of the symbolic amplitudes (`check_sound`). The same applies to `mc` and the LTL
formulas in which the states of the qubits are not negated (`mc_sound`).

Correspondence with the tool:
* `R` is the ring of the expressions on the amplitudes, modulo the equations of the working
  module. It is an integral domain (see `Normalization.lean`).
* `Value R` gives a complex number to each amplitude and satisfies the equations.
* A program is given by its classical configurations `C` (code, bindings, results) and the next
  action of each one. `C` is arbitrary, so classical computation and control are not modelled:
  we assume that the rules of Maude give the next action. The register is fixed.
* `Tool` has the operations of the tool on symbolic states: `nf` is the canonical form, which
  only multiplies or divides by nonzero expressions, and `isZero x` means that `x` reduces to 0.
  We only assume that this is an equality in `R`, and not the converse. Hence, the equations on
  amplitudes need not be confluent.
-/

set_option linter.unusedSectionVars false

namespace MaQSharp
open scoped ComplexConjugate

/-- A value of the symbolic amplitudes. -/
structure Value (R : Type*) [CommRing R] [StarRing R] where
  hom : R →+* ℂ
  hom_star : ∀ x, hom (star x) = conj (hom x)

section
variable {Q : Type*} [Fintype Q] [DecidableEq Q]
variable {R : Type*} [CommRing R]

/-- Vectors on the qubits `Q`: an amplitude for each ket. They are not normalized. -/
abbrev Vec (Q R : Type*) := (Q → Bool) → R

/-- Terms in which `p` is `r`; `p` is the bit of a qubit, or the parity of several ones. -/
def proj {R : Type*} [Zero R] (p : (Q → Bool) → Bool) (r : Bool) (s : Vec Q R) : Vec Q R :=
  fun b => if p b = r then s b else 0

/-- The bit of qubit `q`. -/
def bit (q : Q) : (Q → Bool) → Bool := fun b => b q

/-- Matrices on the qubits `Q`. -/
abbrev Mat (Q R : Type*) := (Q → Bool) → (Q → Bool) → R

/-- Application of a matrix. -/
def act {R : Type*} [CommRing R] (M : Mat Q R) (s : Vec Q R) : Vec Q R :=
  fun b => ∑ b', M b b' * s b'

/-- Next action of a program in a classical configuration.

Intuition: Think of a program as a decision tree: the steps are quantum, and the classical part
only decides which one is next. -/
inductive Act (Q R C : Type*) where
  /-- The program has ended. -/
  | done
  /-- Gate with matrix `M`. -/
  | gate (M : Mat Q R) (k : C)
  /-- Measurement: `A` rotates the measured qubits to the Z basis, `p` is the bit or the parity
  that is measured, and `B r` is applied after the result `r`, which selects the next
  configuration. In `M`, `A` and `B` are the identity; in `Reset`, `B true` is the gate `X`; in
  `Measure`, for products of Pauli bases, `B` undoes the rotations of `A`. -/
  | meas (A : Mat Q R) (p : (Q → Bool) → Bool) (B : Bool → Mat Q R) (k : Bool → C)
  /-- Whether a qubit is in `|0⟩`: the release of a qubit and `CheckZero`. -/
  | test (q : Q) (k : Bool → C)
  /-- Random classical value. -/
  | draw (S : C → Prop)

/-- A matrix is invertible: `N M = n I`, since the factors `1/√2` of the gates are omitted. It
is proved in `Gates.lean` for all the gates of the tool. -/
def Inv (M : Mat Q R) : Prop :=
  ∃ (N : Mat Q R) (n : ℕ), n ≠ 0 ∧ ∀ s, act N (act M s) = (n : R) • s

/-- A program. The gates, and those applied after a measurement, are invertible. -/
structure Prog (Q R C : Type*) [Fintype Q] [DecidableEq Q] [CommRing R] where
  next : C → Act Q R C
  inv : ∀ c M k, next c = .gate M k → Inv M
  invM : ∀ c A p B k, next c = .meas A p B k → ∀ r, Inv (B r)

/-! ## Execution for a value -/

variable [StarRing R] {C : Type*}

/-- The vector for a value. -/
def ev (v : Value R) (s : Vec Q R) : Vec Q ℂ := fun b => v.hom (s b)

/-- The matrix for a value. -/
def evM (v : Value R) (M : Mat Q R) : Mat Q ℂ := fun b b' => v.hom (M b b')

/-- A step of the program for a value. A result is possible if its probability is not 0, i.e.,
if the projected vector is not 0. -/
inductive Step (P : Prog Q R C) (v : Value R) : C × Vec Q ℂ → C × Vec Q ℂ → Prop where
  | gate {c M k u} : P.next c = .gate M k →
      Step P v (c, u) (k, act (evM v M) u)
  | meas {c A p B k u} (r : Bool) : P.next c = .meas A p B k → proj p r (act (evM v A) u) ≠ 0 →
      Step P v (c, u) (k r, act (evM v (B r)) (proj p r (act (evM v A) u)))
  | test0 {c q k u} : P.next c = .test q k → proj (bit q) true u = 0 → Step P v (c, u) (k true, u)
  | test1 {c q k u} : P.next c = .test q k → proj (bit q) true u ≠ 0 → Step P v (c, u) (k false, u)
  | draw {c S u} (c' : C) : P.next c = .draw S → S c' → Step P v (c, u) (c', u)

/-! ## Execution of the tool -/

/-- `norm2` in Maude. -/
def norm2 (s : Vec Q R) : R := ∑ b, s b * star (s b)

/-- Two vectors are equal up to nonzero factors. -/
def Same (s t : Vec Q R) : Prop := ∃ f g : R, f ≠ 0 ∧ g ≠ 0 ∧ f • s = g • t

/-- The operations of the tool on the amplitudes.

Intuition: The tool works with formulas on a and b, not with numbers. Hence, it is enough to be
cautious: if it does not know something, it stops. -/
structure Tool (Q R : Type*) [Fintype Q] [CommRing R] [StarRing R] where
  /-- Canonical form. -/
  nf : Vec Q R → Vec Q R
  same : ∀ s, Same s (nf s)
  /-- Whether an expression reduces to 0. -/
  isZero : R → Prop
  sound : ∀ x, isZero x → x = 0

/-- `notZero` in Maude: qubit `q` is not in `|0⟩` for any value of the amplitudes, because it is
in `|1⟩` or because the amplitudes of its block `B` are numbers. -/
def NotZero (q : Q) (s : Vec Q R) : Prop :=
  proj (bit q) false s = 0 ∨
  ∃ (B : Q → Bool) (t r : Vec Q R), B q = true ∧ (∀ b, s b = t b * r b) ∧
    (∀ b b', (∀ p, B p = true → b p = b' p) → t b = t b') ∧
    (∀ b b', (∀ p, B p = false → b p = b' p) → r b = r b') ∧
    (∀ b, t b = 0 ∨ ∀ v : Value R, v.hom (t b) ≠ 0) ∧
    ∃ b, b q = true ∧ t b ≠ 0

/-- A step of the tool. A branch of a measurement is pruned if its probability reduces to 0. -/
inductive TStep (P : Prog Q R C) (T : Tool Q R) : C × Vec Q R → C × Vec Q R → Prop where
  | gate {c M k s} : P.next c = .gate M k → TStep P T (c, s) (k, T.nf (act M s))
  | meas {c A p B k s} (r : Bool) : P.next c = .meas A p B k →
      ¬ T.isZero (norm2 (proj p r (act A s))) →
      TStep P T (c, s) (k r, T.nf (act (B r) (proj p r (act A s))))
  | test0 {c q k s} : P.next c = .test q k → T.isZero (norm2 (proj (bit q) true s)) →
      TStep P T (c, s) (k true, s)
  | test1 {c q k s} : P.next c = .test q k → NotZero q s → TStep P T (c, s) (k false, s)
  | draw {c S s} (c' : C) : P.next c = .draw S → S c' → TStep P T (c, s) (c', s)

/-- The execution gets stuck at a test that is not decided for every value. -/
def Stuck (P : Prog Q R C) (T : Tool Q R) (x : C × Vec Q R) : Prop :=
  ∃ q k, P.next x.1 = .test q k ∧ ¬ T.isZero (norm2 (proj (bit q) true x.2)) ∧ ¬ NotZero q x.2

/-! ## Conditions -/

/-- Conditions of `check`: conjunctions and disjunctions of `qubitAt(QS, q) == w` and
`QS == w`, exact or up to a global factor, and of classical conditions, e.g., on the result. -/
inductive Cond (Q R C : Type*) where
  | qubit (q : Q) (w : Bool → R)
  | state (w : Vec Q R)
  | classical (p : C → Prop)
  | and (x y : Cond Q R C)
  | or (x y : Cond Q R C)

/-- The condition holds in the symbolic state, as an identity: the block of `q` is `t`, which is
`w` or proportional to `w`. -/
def Cond.tool : Cond Q R C → C × Vec Q R → Prop
  | qubit q w, x => ∃ (t : Bool → R) (r : Vec Q R),
      (∀ b i, r (Function.update b q i) = r b) ∧ (∀ b, x.2 b = t (b q) * r b) ∧
      ∀ i j, t i * w j = t j * w i
  | state w, x => ∀ b b', x.2 b * w b' = x.2 b' * w b
  | classical p, x => p x.1
  | and a b, x => a.tool x ∧ b.tool x
  | or a b, x => a.tool x ∨ b.tool x

/-- Meaning of the condition for a value: qubit `q` is not entangled and its state is `w`, or
the whole state is `w`, up to a global factor. -/
def Cond.real (v : Value R) : Cond Q R C → C × Vec Q ℂ → Prop
  | qubit q w, x => ∃ r : Vec Q ℂ, (∀ b i, r (Function.update b q i) = r b) ∧
      ∀ b, x.2 b = v.hom (w (b q)) * r b
  | state w, x => ∃ z : ℂ, x.2 = z • ev v w
  | classical p, x => p x.1
  | and a b, x => a.real v x ∧ b.real v x
  | or a b, x => a.real v x ∨ b.real v x

/-- The value does not make 0 any of the vectors of the condition. -/
def Cond.ok (v : Value R) : Cond Q R C → Prop
  | qubit _ w => ∃ i, v.hom (w i) ≠ 0
  | state w => ∃ b, v.hom (w b) ≠ 0
  | classical _ => True
  | and a b => a.ok v ∧ b.ok v
  | or a b => a.ok v ∧ b.ok v

/-! ## The relation between both executions -/

/-- The state for a value comes from a symbolic vector `U`, without simplifications, that is
equal to that of the tool up to nonzero factors.

Intuition: Two people do the same calculation, one with numbers and one with letters, which are
simplified on the way. Replacing the letters must give the same state, up to a factor that does
not matter. -/
def Rel (v : Value R) (u : Vec Q ℂ) (s : Vec Q R) : Prop :=
  u ≠ 0 ∧ ∃ U, u = ev v U ∧ Same U s

lemma Same.trans [IsDomain R] {s t r : Vec Q R} (h1 : Same s t) (h2 : Same t r) : Same s r := by
  obtain ⟨f, g, hf, hg, e⟩ := h1
  obtain ⟨f', g', hf', hg', e'⟩ := h2
  refine ⟨f' * f, g * g', mul_ne_zero hf' hf, mul_ne_zero hg hg', ?_⟩
  rw [mul_smul, e, smul_comm, e', mul_smul]

lemma act_smul (M : Mat Q R) (f : R) (s : Vec Q R) :
    act M (f • s) = f • act M s := by
  funext b
  simp only [act, Pi.smul_apply, smul_eq_mul, Finset.mul_sum]
  exact Finset.sum_congr rfl fun _ _ => by ring

lemma proj_smul (q : (Q → Bool) → Bool) (r : Bool) (f : R) (s : Vec Q R) :
    proj q r (f • s) = f • proj q r s := by
  funext b
  simp only [proj, Pi.smul_apply, smul_eq_mul]
  split_ifs <;> simp

lemma Same.act {s t : Vec Q R} (h : Same s t) (M : Mat Q R) :
    Same (act M s) (act M t) := by
  obtain ⟨f, g, hf, hg, e⟩ := h
  exact ⟨f, g, hf, hg, by rw [← act_smul, e, act_smul]⟩

lemma Same.proj {s t : Vec Q R} (h : Same s t) (q : (Q → Bool) → Bool) (r : Bool) :
    Same (proj q r s) (proj q r t) := by
  obtain ⟨f, g, hf, hg, e⟩ := h
  exact ⟨f, g, hf, hg, by rw [← proj_smul, e, proj_smul]⟩

lemma ev_act (v : Value R) (M : Mat Q R) (s : Vec Q R) :
    act (evM v M) (ev v s) = ev v (act M s) := by
  funext b; simp [act, ev, evM, map_sum]

lemma ev_proj (v : Value R) (q : (Q → Bool) → Bool) (r : Bool) (s : Vec Q R) :
    proj q r (ev v s) = ev v (proj q r s) := by
  funext b; simp only [proj, ev]; split_ifs <;> simp

lemma ev_norm2 (v : Value R) (s : Vec Q R) :
    v.hom (norm2 s) = ((∑ b, Complex.normSq (v.hom (s b)) : ℝ) : ℂ) := by
  simp only [norm2, map_sum, map_mul, v.hom_star, Complex.mul_conj, Complex.ofReal_sum]

/-- If the vector is not 0 for a value, its squared norm is not 0 as an expression.

Intuition: If a formula gives something different from 0 for some value, it is not the formula 0.
-/
lemma norm2_ne_zero (v : Value R) {s : Vec Q R} (h : ev v s ≠ 0) : norm2 s ≠ 0 := by
  intro h0
  apply h
  have h1 := ev_norm2 v s
  rw [h0, map_zero] at h1
  have h2 : ∑ b, Complex.normSq (v.hom (s b)) = 0 := by exact_mod_cast h1.symm
  rw [Finset.sum_eq_zero_iff_of_nonneg fun _ _ => Complex.normSq_nonneg _] at h2
  funext b
  exact Complex.normSq_eq_zero.mp (h2 b (Finset.mem_univ b))

lemma norm2_smul (f : R) (s : Vec Q R) : norm2 (f • s) = f * star f * norm2 s := by
  simp only [norm2, Pi.smul_apply, smul_eq_mul, star_mul, Finset.mul_sum]
  exact Finset.sum_congr rfl fun _ _ => by ring

/-- `f f̄ |U|² = g ḡ |s|²`: if the state is not 0 for a value, the branch is not pruned.

Intuition: To prune a branch is to say "this never happens". If it happens for some value, the
formula of its probability is not 0, so the tool cannot prune it. -/
lemma not_pruned [IsDomain R] (v : Value R) (T : Tool Q R) {U s : Vec Q R} (h : ev v U ≠ 0)
    (hs : Same U s) : ¬ T.isZero (norm2 s) := by
  intro hz
  obtain ⟨f, g, hf, hg, e⟩ := hs
  have h1 : f * star f * norm2 U = g * star g * norm2 s := by rw [← norm2_smul, e, norm2_smul]
  rw [T.sound _ hz, mul_zero] at h1
  exact mul_ne_zero (mul_ne_zero hf (star_ne_zero.mpr hf)) (norm2_ne_zero v h) h1

/-- The same argument in the other direction: a test that reduces to 0 is 0 for every value. -/
lemma zero_of_isZero [IsDomain R] (v : Value R) (T : Tool Q R) {U s : Vec Q R} (hs : Same U s)
    (hz : T.isZero (norm2 s)) : ev v U = 0 := by
  by_contra h
  exact not_pruned v T h hs hz

/-! The simplifications of the canonical form satisfy `Tool.same`; they are composed with
`Same.trans`. For a block of numbers, see also `canon_proportional` in `Canon.lean`. -/

/-- Division by a common factor, numeric or symbolic. -/
lemma same_factor [IsDomain R] {c : R} (hc : c ≠ 0) {s t : Vec Q R} (h : s = c • t) : Same s t :=
  ⟨1, c, one_ne_zero, hc, by rw [one_smul, h]⟩

/-- Splitting of a qubit (`factor` in Maude): `x` and `y` are the amplitudes of a pair of kets that
only differ in qubit `q`, and the test `p_k y = x q_k` holds for every pair. Then, the vector is
`(x |0⟩ + y |1⟩) ⊗ Σ p_k |k⟩`, up to the factor `x`.

Intuition: Like a table with two proportional rows: it is enough to keep one row and the
proportion. -/
lemma same_split [IsDomain R] (q : Q) {x y : R} (hx : x ≠ 0) {s : Vec Q R}
    (h : ∀ b, s (Function.update b q false) * y = x * s (Function.update b q true)) :
    Same s (fun b => (if b q then y else x) * s (Function.update b q false)) := by
  refine ⟨x, 1, hx, one_ne_zero, funext fun b => ?_⟩
  simp only [Pi.smul_apply, smul_eq_mul, one_mul]
  cases hb : b q with
  | false => rw [show Function.update b q false = b by rw [← hb, Function.update_eq_self]]; simp
  | true =>
    have h1 := h b
    rw [show Function.update b q true = b by rw [← hb, Function.update_eq_self]] at h1
    simp only [if_true]
    rw [← h1, mul_comm]

/-- `NotZero` holds for every value. -/
lemma notZero_sound [IsDomain R] (v : Value R) {q : Q} {U s : Vec Q R} (h : ev v U ≠ 0)
    (hs : Same U s) (hn : NotZero q s) : proj (bit q) true (ev v U) ≠ 0 := by
  obtain ⟨f, g, hf, hg, e⟩ := hs
  have e' : ∀ b, f * U b = g * s b := fun b => by simpa using congrFun e b
  obtain ⟨b0, hb0⟩ : ∃ b, v.hom (U b) ≠ 0 := by
    by_contra hc
    push Not at hc
    exact h (funext hc)
  rcases hn with hn | ⟨B, t, r, hq, hst, ht, hr, hnum, b1, hb1, htb1⟩
  · -- the qubit is in |1⟩
    intro hz
    have hb : b0 q = true := by
      by_contra hb
      have hb : b0 q = false := by simpa using hb
      have h1 : s b0 = 0 := by simpa [proj, bit, hb] using congrFun hn b0
      have h2 := e' b0
      rw [h1, mul_zero] at h2
      exact hb0 (by rw [(mul_eq_zero.mp h2).resolve_left hf, map_zero])
    exact hb0 (by simpa [proj, bit, ev, hb] using congrFun hz b0)
  · -- the amplitudes of the block are numbers
    intro hz
    let b2 : Q → Bool := fun p => if B p then b1 p else b0 p
    have t2 : t b2 = t b1 := ht _ _ fun p hp => by simp [b2, hp]
    have r2 : r b2 = r b0 := hr _ _ fun p hp => by simp [b2, hp]
    have key : U b2 * t b0 = U b0 * t b1 := by
      apply mul_left_cancel₀ hf
      rw [← mul_assoc, ← mul_assoc, e', e', hst, hst, t2, r2]; ring
    have hb2 : b2 q = true := by simp [b2, hq, hb1]
    have h2 : v.hom (U b2) = 0 := by simpa [proj, bit, ev, hb2] using congrFun hz b2
    have h3 := congrArg v.hom key
    rw [map_mul, map_mul, h2, zero_mul] at h3
    rcases mul_eq_zero.mp h3.symm with h4 | h4
    · exact hb0 h4
    · rcases hnum b1 with h5 | h5
      · exact htb1 h5
      · exact h5 v h4

/-- The state is not 0 after a gate.

Intuition: A gate can be undone. If it gave 0, undoing it would also give 0, but the state was not
0. -/
lemma act_ne_zero {M : Mat Q R} (hM : Inv M) (v : Value R)
    {U : Vec Q R} (h : ev v U ≠ 0) : ev v (act M U) ≠ 0 := by
  obtain ⟨N, n, hn, hN⟩ := hM
  intro h0
  apply h
  have h1 : ev v ((n : R) • U) = 0 := by
    rw [← hN, ← ev_act, h0]
    funext b; simp [act]
  funext b
  have h2 := congrFun h1 b
  simp only [ev, Pi.smul_apply, smul_eq_mul, map_mul, map_natCast, Pi.zero_apply] at h2
  exact (mul_eq_zero.mp h2).resolve_left (Nat.cast_ne_zero.mpr hn)

/-- Every step for a value is a step of the tool, unless the tool gets stuck.

Intuition: The symbolic execution is the shadow of the real one: each step of one has a step of
the other. The shadow may take extra steps, but it never misses one. -/
theorem simulation [IsDomain R] (P : Prog Q R C) (T : Tool Q R) (v : Value R) {c : C}
    {u : Vec Q ℂ} {s : Vec Q R} (h : Rel v u s) (hn : ¬ Stuck P T (c, s)) {x : C × Vec Q ℂ}
    (hx : Step P v (c, u) x) : ∃ s', TStep P T (c, s) (x.1, s') ∧ Rel v x.2 s' := by
  obtain ⟨h0, U, rfl, hs⟩ := h
  cases hx with
  | gate hc =>
    refine ⟨_, .gate hc, ?_, act _ U, ev_act v _ U, (hs.act _).trans (T.same _)⟩
    rw [ev_act]; exact act_ne_zero (P.inv _ _ _ hc) v h0
  | @meas _ A p B k _ r hc hr =>
    rw [ev_act, ev_proj] at hr
    have hs' := (hs.act A).proj p r
    refine ⟨_, .meas r hc (not_pruned v T hr hs'), ?_, act (B r) (proj p r (act A U)), ?_,
      (hs'.act _).trans (T.same _)⟩
    · rw [ev_act, ev_proj, ev_act]; exact act_ne_zero (P.invM _ _ _ _ _ hc r) v hr
    · rw [ev_act, ev_proj, ev_act]
  | @test0 _ q k _ hc hz =>
    refine ⟨s, .test0 hc ?_, h0, U, rfl, hs⟩
    by_contra h1
    have h2 : NotZero q s := by
      by_contra h2
      exact hn ⟨q, k, hc, h1, h2⟩
    exact notZero_sound v h0 hs h2 hz
  | @test1 _ q k _ hc hz =>
    refine ⟨s, .test1 hc ?_, h0, U, rfl, hs⟩
    by_contra h1
    refine hn ⟨q, k, hc, fun h2 => hz ?_, h1⟩
    rw [ev_proj]; exact zero_of_isZero v T (hs.proj (bit q) true) h2
  | draw c' hc hS => exact ⟨s, .draw c' hc hS, h0, U, rfl, hs⟩

/-- A condition that the tool proves holds for the value.

Intuition: An equality between formulas is still true when the letters are replaced by numbers.
The only delicate part is to undo the simplifications first. -/
theorem cond_sound [IsDomain R] (v : Value R) {c : C} {u : Vec Q ℂ} {s : Vec Q R}
    (h : Rel v u s) (K : Cond Q R C) (hw : K.ok v) (hK : K.tool (c, s)) : K.real v (c, u) := by
  obtain ⟨h0, U, rfl, f, g, hf, hg, e⟩ := h
  have e' : ∀ b, f * U b = g * s b := fun b => by simpa using congrFun e b
  induction K with
  | qubit q w =>
    obtain ⟨t, r, hr, hst, htw⟩ := hK
    replace hst : ∀ b, s b = t (b q) * r b := hst
    obtain ⟨j, hj⟩ := hw
    -- the other qubits do not matter for `r`, evaluated with the bit `j`
    have key : ∀ b, U b * w j = U (Function.update b q j) * w (b q) := by
      intro b
      apply mul_left_cancel₀ hf
      have h1 := e' (Function.update b q j)
      rw [hst, hr, Function.update_self] at h1
      rw [← mul_assoc, ← mul_assoc, e', h1, hst]
      linear_combination g * r b * htw (b q) j
    refine ⟨fun b => v.hom (U (Function.update b q j)) / v.hom (w j), fun b i => ?_, fun b => ?_⟩
    · simp
    · have h1 := congrArg v.hom (key b)
      rw [map_mul, map_mul] at h1
      simp only [ev]
      field_simp
      linear_combination h1
  | state w =>
    obtain ⟨b1, hb1⟩ := hw
    have key : ∀ b, U b * w b1 = U b1 * w b := fun b => by
      apply mul_left_cancel₀ hf
      rw [← mul_assoc, ← mul_assoc, e', e', mul_assoc, mul_assoc, hK b b1]
    refine ⟨v.hom (U b1) / v.hom (w b1), funext fun b => ?_⟩
    have h1 := congrArg v.hom (key b)
    rw [map_mul, map_mul] at h1
    simp only [ev, Pi.smul_apply, smul_eq_mul]
    field_simp
    linear_combination h1
  | classical p => exact hK
  | and a b iha ihb => exact ⟨iha hw.1 hK.1, ihb hw.2 hK.2⟩
  | or a b iha ihb =>
    rcases hK with hK | hK
    · exact Or.inl (iha hw.1 hK)
    · exact Or.inr (ihb hw.2 hK)

/-! ## `check` -/

/-- The tool answers that the condition holds: no execution gets stuck, and the condition holds
in every final configuration. -/
def Check (P : Prog Q R C) (T : Tool Q R) (c : C) (s : Vec Q R) (K : Cond Q R C) : Prop :=
  ∀ x, Relation.ReflTransGen (TStep P T) (c, s) x →
    ¬ Stuck P T x ∧ (P.next x.1 = .done → K.tool x)

lemma simulation_star [IsDomain R] (P : Prog Q R C) (T : Tool Q R) (v : Value R)
    {c : C} {s : Vec Q R} {u : Vec Q ℂ} (h0 : Rel v u s)
    (hn : ∀ x, Relation.ReflTransGen (TStep P T) (c, s) x → ¬ Stuck P T x) {x : C × Vec Q ℂ}
    (hx : Relation.ReflTransGen (Step P v) (c, u) x) :
    ∃ s', Relation.ReflTransGen (TStep P T) (c, s) (x.1, s') ∧ Rel v x.2 s' := by
  induction hx with
  | refl => exact ⟨s, .refl, h0⟩
  | tail _ hstep ih =>
    obtain ⟨s', h1, h2⟩ := ih
    obtain ⟨s'', h3, h4⟩ := simulation P T v h2 (hn _ h1) hstep
    exact ⟨s'', h1.tail h3, h4⟩

/-- **Proposition 1 for `check`.** If the tool answers that the condition holds from the symbolic
state `s`, then it holds in every final state of the program, for every value of the amplitudes
that does not make 0 the initial state nor the vectors of the condition.

Intuition: If the tool has checked all the possible ends, and every real end is one of them, none
is left unchecked. -/
theorem check_sound [IsDomain R] (P : Prog Q R C) (T : Tool Q R) (c : C) (s : Vec Q R)
    (K : Cond Q R C) (h : Check P T c s K) (v : Value R) (hs : ev v s ≠ 0) (hK : K.ok v)
    (x : C × Vec Q ℂ) (hx : Relation.ReflTransGen (Step P v) (c, ev v s) x)
    (hd : P.next x.1 = .done) : K.real v x := by
  have h0 : Rel v (ev v s) s := ⟨hs, s, rfl, 1, 1, one_ne_zero, one_ne_zero, rfl⟩
  obtain ⟨s', h1, h2⟩ := simulation_star P T v h0 (fun y hy => (h y hy).1) hx
  exact cond_sound v h2 K hK ((h _ h1).2 hd)

/-! ## `mc` -/

/-- LTL formulas in which the states of the qubits are not negated; the classical propositions
can be negated, since `p` is arbitrary. -/
inductive Form (Q R C : Type*) where
  | atom (K : Cond Q R C)
  | and (x y : Form Q R C)
  | or (x y : Form Q R C)
  | next (x : Form Q R C)
  | until (x y : Form Q R C)
  | release (x y : Form Q R C)

/-- Satisfaction of a formula from position `i` of a path. -/
def Form.sat {X : Type*} (S : Cond Q R C → X → Prop) (p : ℕ → X) : Form Q R C → ℕ → Prop
  | atom K, i => S K (p i)
  | and x y, i => x.sat S p i ∧ y.sat S p i
  | or x y, i => x.sat S p i ∨ y.sat S p i
  | next x, i => x.sat S p (i + 1)
  | .until x y, i => ∃ j ≥ i, y.sat S p j ∧ ∀ k, i ≤ k → k < j → x.sat S p k
  | release x y, i => ∀ j ≥ i, y.sat S p j ∨ ∃ k, i ≤ k ∧ k < j ∧ x.sat S p k

def Form.ok (v : Value R) : Form Q R C → Prop
  | atom K => K.ok v
  | and x y | or x y | .until x y | release x y => x.ok v ∧ y.ok v
  | next x => x.ok v

/-- Infinite paths; the last configuration of a finite one is repeated. -/
def Path {V : Type*} (P : Prog Q R C) (S : C × V → C × V → Prop) (x : C × V)
    (p : ℕ → C × V) : Prop :=
  p 0 = x ∧ ∀ n, S (p n) (p (n + 1)) ∨ (P.next (p n).1 = .done ∧ p (n + 1) = p n)

/-- The tool answers that the formula holds. -/
def MC (P : Prog Q R C) (T : Tool Q R) (c : C) (s : Vec Q R) (F : Form Q R C) : Prop :=
  (∀ x, Relation.ReflTransGen (TStep P T) (c, s) x → ¬ Stuck P T x) ∧
    ∀ p, Path P (TStep P T) (c, s) p → F.sat Cond.tool p 0

/-- Intuition: Without negations, a formula never stops being true when more things are true. -/
lemma Form.mono (v : Value R) {p : ℕ → C × Vec Q ℂ} {p' : ℕ → C × Vec Q R}
    (h : ∀ n K, Cond.ok v K → Cond.tool K (p' n) → Cond.real v K (p n)) (F : Form Q R C)
    (hF : F.ok v) (i : ℕ) (hs : F.sat Cond.tool p' i) : F.sat (Cond.real v) p i := by
  induction F generalizing i with
  | atom K => exact h i K hF hs
  | and x y ihx ihy => exact ⟨ihx hF.1 i hs.1, ihy hF.2 i hs.2⟩
  | or x y ihx ihy =>
    rcases hs with hs | hs
    · exact Or.inl (ihx hF.1 i hs)
    · exact Or.inr (ihy hF.2 i hs)
  | next x ih => exact ih hF (i + 1) hs
  | «until» x y ihx ihy =>
    obtain ⟨j, hj, h1, h2⟩ := hs
    exact ⟨j, hj, ihy hF.2 j h1, fun k h3 h4 => ihx hF.1 k (h2 k h3 h4)⟩
  | release x y ihx ihy =>
    intro j hj
    rcases hs j hj with h1 | ⟨k, h1, h2, h3⟩
    · exact Or.inl (ihy hF.2 j h1)
    · exact Or.inr ⟨k, h1, h2, ihx hF.1 k h3⟩

/-- **Proposition 1 for `mc`.** If the tool answers that the formula holds, every execution of the
program satisfies it, also the infinite ones, for every value of the amplitudes.

Intuition: The shadow follows the real execution forever, so what was checked on the shadow holds
for the real one. -/
theorem mc_sound [IsDomain R] (P : Prog Q R C) (T : Tool Q R) (c : C) (s : Vec Q R)
    (F : Form Q R C) (h : MC P T c s F) (v : Value R) (hs : ev v s ≠ 0) (hF : F.ok v)
    (p : ℕ → C × Vec Q ℂ) (hp : Path P (Step P v) (c, ev v s) p) :
    F.sat (Cond.real v) p 0 := by
  obtain ⟨hn, hm⟩ := h
  obtain ⟨hp0, hp1⟩ := hp
  let G := fun n (s' : Vec Q R) =>
    Relation.ReflTransGen (TStep P T) (c, s) ((p n).1, s') ∧ Rel v (p n).2 s'
  have hstep : ∀ n s', G n s' → ∃ s'', G (n + 1) s'' ∧
      (TStep P T ((p n).1, s') ((p (n + 1)).1, s'') ∨
        (P.next (p n).1 = .done ∧ ((p (n + 1)).1, s'') = ((p n).1, s'))) := by
    rintro n s' ⟨h1, h2⟩
    rcases hp1 n with h3 | ⟨h3, h4⟩
    · obtain ⟨s'', h5, h6⟩ := simulation P T v h2 (hn _ h1) h3
      exact ⟨s'', ⟨h1.tail h5, h6⟩, Or.inl h5⟩
    · exact ⟨s', ⟨by rw [h4]; exact h1, by rw [h4]; exact h2⟩, Or.inr ⟨h3, by rw [h4]⟩⟩
  have hG0 : G 0 s := by
    refine ⟨by rw [hp0], ?_⟩
    rw [hp0]
    exact ⟨hs, s, rfl, 1, 1, one_ne_zero, one_ne_zero, rfl⟩
  choose! nx hnx using hstep
  let q : ℕ → Vec Q R := fun n => Nat.rec s (fun n s' => nx n s') n
  have hG : ∀ n, G n (q n) := fun n => by
    induction n with
    | zero => exact hG0
    | succ n ih => exact (hnx n (q n) ih).1
  refine Form.mono v (p' := fun n => ((p n).1, q n)) (fun n K hK h1 => ?_) F hF 0 (hm _ ⟨?_, ?_⟩)
  · exact cond_sound v (hG n).2 K hK h1
  · change ((p 0).1, q 0) = (c, s)
    rw [hp0]; rfl
  · exact fun n => (hnx n (q n) (hG n)).2

end
end MaQSharp
