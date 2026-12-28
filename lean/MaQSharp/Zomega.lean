import Mathlib.Tactic.Ring
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.IntervalCases
import Mathlib.Tactic.Positivity
import Mathlib.Algebra.Star.Basic

/-!
# The ring `Z[ω]` of the amplitudes, with `ω = exp(iπ/4)`

An element `a + b ω + c ω² + d ω³` is a tuple of integers, as in the sort `Cpx` of AS4QC.
The product and the conjugate are the equations of `common/as4qc/cpx.maude`; `cofac`, `nrm`
and `sqC` are those of `maqsharp/qsharp-state.maude`.

Main results: `Z[ω]` is a commutative ring with conjugation and without zero divisors, and
its units are the products of a power of `ω` and a power of `1 + √2` (`isUnit_iff`).
-/

namespace MaQSharp

/-- `(a, b, c, d)` in Maude. -/
@[ext] structure Zw where
  a : ℤ
  b : ℤ
  c : ℤ
  d : ℤ
deriving DecidableEq, Repr

namespace Zw

instance : Zero Zw := ⟨⟨0, 0, 0, 0⟩⟩
instance : One Zw := ⟨⟨1, 0, 0, 0⟩⟩
instance : Add Zw := ⟨fun x y => ⟨x.a + y.a, x.b + y.b, x.c + y.c, x.d + y.d⟩⟩
instance : Neg Zw := ⟨fun x => ⟨-x.a, -x.b, -x.c, -x.d⟩⟩
instance : Sub Zw := ⟨fun x y => ⟨x.a - y.a, x.b - y.b, x.c - y.c, x.d - y.d⟩⟩
/-- `tmul` and `_*_` in Maude. -/
instance : Mul Zw := ⟨fun x y =>
  ⟨x.a * y.a - x.b * y.d - x.c * y.c - x.d * y.b,
   x.a * y.b + x.b * y.a - x.c * y.d - x.d * y.c,
   x.a * y.c + x.b * y.b + x.c * y.a - x.d * y.d,
   x.a * y.d + x.b * y.c + x.c * y.b + x.d * y.a⟩⟩
/-- `_^*` in Maude. -/
instance : Star Zw := ⟨fun x => ⟨x.a, -x.d, -x.c, -x.b⟩⟩

@[simp] lemma zero_a : (0 : Zw).a = 0 := rfl
@[simp] lemma zero_b : (0 : Zw).b = 0 := rfl
@[simp] lemma zero_c : (0 : Zw).c = 0 := rfl
@[simp] lemma zero_d : (0 : Zw).d = 0 := rfl
@[simp] lemma one_a : (1 : Zw).a = 1 := rfl
@[simp] lemma one_b : (1 : Zw).b = 0 := rfl
@[simp] lemma one_c : (1 : Zw).c = 0 := rfl
@[simp] lemma one_d : (1 : Zw).d = 0 := rfl
@[simp] lemma add_a (x y : Zw) : (x + y).a = x.a + y.a := rfl
@[simp] lemma add_b (x y : Zw) : (x + y).b = x.b + y.b := rfl
@[simp] lemma add_c (x y : Zw) : (x + y).c = x.c + y.c := rfl
@[simp] lemma add_d (x y : Zw) : (x + y).d = x.d + y.d := rfl
@[simp] lemma neg_a (x : Zw) : (-x).a = -x.a := rfl
@[simp] lemma neg_b (x : Zw) : (-x).b = -x.b := rfl
@[simp] lemma neg_c (x : Zw) : (-x).c = -x.c := rfl
@[simp] lemma neg_d (x : Zw) : (-x).d = -x.d := rfl
@[simp] lemma sub_a (x y : Zw) : (x - y).a = x.a - y.a := rfl
@[simp] lemma sub_b (x y : Zw) : (x - y).b = x.b - y.b := rfl
@[simp] lemma sub_c (x y : Zw) : (x - y).c = x.c - y.c := rfl
@[simp] lemma sub_d (x y : Zw) : (x - y).d = x.d - y.d := rfl
@[simp] lemma mul_a (x y : Zw) :
    (x * y).a = x.a * y.a - x.b * y.d - x.c * y.c - x.d * y.b := rfl
@[simp] lemma mul_b (x y : Zw) :
    (x * y).b = x.a * y.b + x.b * y.a - x.c * y.d - x.d * y.c := rfl
@[simp] lemma mul_c (x y : Zw) :
    (x * y).c = x.a * y.c + x.b * y.b + x.c * y.a - x.d * y.d := rfl
@[simp] lemma mul_d (x y : Zw) :
    (x * y).d = x.a * y.d + x.b * y.c + x.c * y.b + x.d * y.a := rfl
@[simp] lemma star_a (x : Zw) : (star x).a = x.a := rfl
@[simp] lemma star_b (x : Zw) : (star x).b = -x.d := rfl
@[simp] lemma star_c (x : Zw) : (star x).c = -x.c := rfl
@[simp] lemma star_d (x : Zw) : (star x).d = -x.b := rfl

instance : CommRing Zw where
  add_assoc x y z := by ext <;> simp <;> ring
  zero_add x := by ext <;> simp
  add_zero x := by ext <;> simp
  add_comm x y := by ext <;> simp <;> ring
  neg_add_cancel x := by ext <;> simp
  sub_eq_add_neg x y := by ext <;> simp <;> ring
  mul_assoc x y z := by ext <;> simp <;> ring
  one_mul x := by ext <;> simp
  mul_one x := by ext <;> simp
  mul_comm x y := by ext <;> simp <;> ring
  left_distrib x y z := by ext <;> simp <;> ring
  right_distrib x y z := by ext <;> simp <;> ring
  zero_mul x := by ext <;> simp
  mul_zero x := by ext <;> simp
  nsmul := nsmulRec
  zsmul := zsmulRec

instance : StarRing Zw where
  star_involutive x := by ext <;> simp
  star_mul x y := by ext <;> simp <;> ring
  star_add x y := by ext <;> simp <;> ring

/-! ## The norm -/

/-- Sum of the squares of the integers (`sqC` in Maude). -/
def sqC (x : Zw) : ℤ := x.a * x.a + x.b * x.b + x.c * x.c + x.d * x.d

/-- `|x|² = sqC x + mix x √2`. -/
def mix (x : Zw) : ℤ := x.a * x.b + x.b * x.c + x.c * x.d - x.d * x.a

/-- Product of the conjugates of `x` other than `x` (`cofac` in Maude). -/
def cofac (x : Zw) : Zw :=
  (⟨x.a, x.d, -x.c, x.b⟩ * ⟨x.a, -x.b, x.c, -x.d⟩) * ⟨x.a, -x.d, -x.c, -x.b⟩

/-- The norm, i.e., the first integer of `x * cofac x` (`nrm` in Maude). -/
def nrm (x : Zw) : ℤ := (x * cofac x).a

lemma nrm_eq (x : Zw) : nrm x = sqC x ^ 2 - 2 * mix x ^ 2 := by
  simp [nrm, cofac, sqC, mix]; ring

/-- The product of `x` and `cofac x` is the integer `nrm x`. -/
lemma mul_cofac (x : Zw) : x * cofac x = ⟨nrm x, 0, 0, 0⟩ := by
  ext
  · rfl
  all_goals simp [cofac]; ring

lemma nrm_mul (x y : Zw) : nrm (x * y) = nrm x * nrm y := by
  simp only [nrm_eq, sqC, mix, mul_a, mul_b, mul_c, mul_d]; ring

@[simp] lemma nrm_one : nrm 1 = 1 := by decide
@[simp] lemma nrm_zero : nrm 0 = 0 := by decide

lemma sqC_nonneg (x : Zw) : 0 ≤ sqC x := by
  unfold sqC; nlinarith [mul_self_nonneg x.a, mul_self_nonneg x.b, mul_self_nonneg x.c,
    mul_self_nonneg x.d]

lemma eq_zero_of_sqC {x : Zw} (h : sqC x = 0) : x = 0 := by
  unfold sqC at h
  have ha := mul_self_nonneg x.a
  have hb := mul_self_nonneg x.b
  have hc := mul_self_nonneg x.c
  have hd := mul_self_nonneg x.d
  ext
  · exact mul_self_eq_zero.mp (by linarith)
  · exact mul_self_eq_zero.mp (by linarith)
  · exact mul_self_eq_zero.mp (by linarith)
  · exact mul_self_eq_zero.mp (by linarith)

lemma sqC_pos {x : Zw} (h : x ≠ 0) : 0 < sqC x :=
  lt_of_le_of_ne (sqC_nonneg x) fun h0 => h (eq_zero_of_sqC h0.symm)

/-- `|mix x| ≤ sqC x / √2`: `2 (mix x)² ≤ (sqC x)²`. -/
lemma mix_sq_le (x : Zw) : 2 * mix x ^ 2 ≤ sqC x ^ 2 := by
  have h : sqC x ^ 2 - 2 * mix x ^ 2
      = (x.a ^ 2 - x.c ^ 2 + 2 * x.b * x.d) ^ 2 + (x.b ^ 2 - x.d ^ 2 - 2 * x.a * x.c) ^ 2 := by
    unfold sqC mix; ring
  nlinarith [sq_nonneg (x.a ^ 2 - x.c ^ 2 + 2 * x.b * x.d),
    sq_nonneg (x.b ^ 2 - x.d ^ 2 - 2 * x.a * x.c)]

lemma nrm_nonneg (x : Zw) : 0 ≤ nrm x := by
  rw [nrm_eq]; linarith [mix_sq_le x]

/-- `√2` is irrational. -/
lemma two_sq : ∀ n : ℕ, ∀ m : ℤ, ∀ k : ℤ, k.natAbs = n → m ^ 2 = 2 * k ^ 2 → k = 0 := by
  intro n
  induction n using Nat.strong_induction_on with
  | _ n ih =>
    intro m k hk h
    by_contra hne
    have hm : m % 2 = 0 := by
      rcases Int.emod_two_eq_zero_or_one m with h1 | h1
      · exact h1
      · exfalso
        obtain ⟨q, hq⟩ : ∃ q, m = 2 * q + 1 := ⟨m / 2, by omega⟩
        subst hq
        have : 2 * (2 * q ^ 2 + 2 * q) + 1 = 2 * k ^ 2 := by linarith [h, (by ring :
          (2 * q + 1) ^ 2 = 2 * (2 * q ^ 2 + 2 * q) + 1)]
        omega
    obtain ⟨q, hq⟩ : ∃ q, m = 2 * q := ⟨m / 2, by omega⟩
    subst hq
    have h2 : k ^ 2 = 2 * q ^ 2 := by linarith [(by ring : (2 * q) ^ 2 = 4 * q ^ 2)]
    have hlt : q.natAbs < n := by
      have h3 : 0 < k ^ 2 := by positivity
      have h4 : |q| < |k| := sq_lt_sq.mp (by linarith)
      rw [← hk]; zify; exact h4
    have := ih _ hlt k q rfl h2
    subst this
    exact hne (by simpa using h2)

lemma eq_zero_of_nrm {x : Zw} (h : nrm x = 0) : x = 0 := by
  rw [nrm_eq] at h
  have hm : mix x = 0 := two_sq _ (sqC x) (mix x) rfl (by linarith)
  apply eq_zero_of_sqC
  rw [hm] at h
  exact pow_eq_zero_iff (two_ne_zero) |>.mp (by linarith)

@[simp] lemma nrm_eq_zero {x : Zw} : nrm x = 0 ↔ x = 0 :=
  ⟨eq_zero_of_nrm, by rintro rfl; exact nrm_zero⟩

lemma nrm_pos {x : Zw} (h : x ≠ 0) : 0 < nrm x :=
  lt_of_le_of_ne (nrm_nonneg x) fun h0 => h (eq_zero_of_nrm h0.symm)

instance : Nontrivial Zw := ⟨0, 1, by decide⟩

instance : NoZeroDivisors Zw where
  eq_zero_or_eq_zero_of_mul_eq_zero {x y} h := by
    have : nrm x * nrm y = 0 := by rw [← nrm_mul, h, nrm_zero]
    simpa using this

/-- `Z[ω]` is an integral domain. -/
instance : IsDomain Zw := NoZeroDivisors.to_isDomain _

/-! ## Units -/

/-- `w` in Maude. -/
def om : Zw := ⟨0, 1, 0, 0⟩
/-- `1 + √2`, the fundamental unit. -/
def fu : Zw := ⟨1, 1, 0, -1⟩
/-- `√2 - 1`, its inverse. -/
def fi : Zw := ⟨-1, 1, 0, -1⟩

@[simp] lemma fu_mul_fi : fu * fi = 1 := by decide
@[simp] lemma fi_mul_fu : fi * fu = 1 := by decide
lemma om_pow_eight : om ^ 8 = 1 := by decide

lemma isUnit_iff_nrm {x : Zw} : IsUnit x ↔ nrm x = 1 := by
  constructor
  · rintro ⟨u, rfl⟩
    have h : nrm (u : Zw) * nrm (↑u⁻¹ : Zw) = 1 := by rw [← nrm_mul]; simp
    exact Int.eq_one_or_neg_one_of_mul_eq_one h |>.resolve_right fun h1 => by
      have := nrm_nonneg (u : Zw); omega
  · intro h
    refine IsUnit.of_mul_eq_one (cofac x) ?_
    rw [mul_cofac, h]; rfl

/-- `q(x u) = 3 q(x) + 4 m(x)`. -/
lemma sqC_mul_fu (x : Zw) : sqC (x * fu) = 3 * sqC x + 4 * mix x := by
  simp [sqC, mix, fu]; ring
lemma sqC_mul_fi (x : Zw) : sqC (x * fi) = 3 * sqC x - 4 * mix x := by
  simp [sqC, mix, fi]; ring
@[simp] lemma sqC_mul_om (x : Zw) : sqC (x * om) = sqC x := by
  simp [sqC, om]; ring

lemma sqC_mul_om_pow (x : Zw) (j : ℕ) : sqC (x * om ^ j) = sqC x := by
  induction j with
  | zero => simp
  | succ j ih => rw [pow_succ, ← mul_assoc, sqC_mul_om, ih]

/-- The elements with sum of squares 1 are the powers of `ω`. -/
lemma om_pow_of_sqC_one {x : Zw} (h : sqC x = 1) : ∃ j < 8, x = om ^ j := by
  obtain ⟨a, b, c, d⟩ := x
  simp only [sqC] at h
  have qa := mul_self_nonneg a
  have qb := mul_self_nonneg b
  have qc := mul_self_nonneg c
  have qd := mul_self_nonneg d
  have ha : -1 ≤ a ∧ a ≤ 1 := by constructor <;> nlinarith
  have hb : -1 ≤ b ∧ b ≤ 1 := by constructor <;> nlinarith
  have hc : -1 ≤ c ∧ c ≤ 1 := by constructor <;> nlinarith
  have hd : -1 ≤ d ∧ d ≤ 1 := by constructor <;> nlinarith
  clear qa qb qc qd
  obtain ⟨ha1, ha2⟩ := ha
  obtain ⟨hb1, hb2⟩ := hb
  obtain ⟨hc1, hc2⟩ := hc
  obtain ⟨hd1, hd2⟩ := hd
  interval_cases a <;> interval_cases b <;> interval_cases c <;> interval_cases d <;>
    first
    | (exfalso; revert h; decide)
    | decide

/-- A unit whose sum of squares does not decrease with `1 + √2` nor with its inverse is a
power of `ω`. -/
lemma om_pow_of_min {x : Zw} (hx : nrm x = 1) (h1 : sqC x ≤ sqC (x * fu))
    (h2 : sqC x ≤ sqC (x * fi)) : ∃ j < 8, x = om ^ j := by
  rw [sqC_mul_fu] at h1
  rw [sqC_mul_fi] at h2
  rw [nrm_eq] at hx
  apply om_pow_of_sqC_one
  have h3 : (2 * mix x) ^ 2 ≤ sqC x ^ 2 := by
    apply sq_le_sq'
    · linarith
    · linarith
  have h0 := sqC_nonneg x
  have h4 : sqC x ^ 2 ≤ 2 := by nlinarith
  have h5 : sqC x ≤ 1 := by nlinarith
  have h6 : sqC x ≠ 0 := by
    intro h
    rw [h] at hx
    nlinarith [sq_nonneg (mix x)]
  omega

/-- The units of `Z[ω]` are the products of powers of `ω` and `1 + √2` (or its inverse). -/
theorem unit_form {x : Zw} (hx : IsUnit x) :
    ∃ j < 8, ∃ k : ℕ, x = om ^ j * fu ^ k ∨ x = om ^ j * fi ^ k := by
  rw [isUnit_iff_nrm] at hx
  have nfu : nrm fu = 1 := by decide
  have nfi : nrm fi = 1 := by decide
  have e1 : ∀ k : ℕ, fu ^ k * fi ^ k = 1 := fun k => by rw [← mul_pow, fu_mul_fi, one_pow]
  -- descent on the sum of squares: some product of x with a power has a minimal one
  have key : ∀ n : ℕ, ∀ y : Zw, nrm y = 1 → (sqC y).toNat = n →
      ∃ j < 8, ∃ k : ℕ, y * fu ^ k = om ^ j ∨ y * fi ^ k = om ^ j := by
    intro n
    induction n using Nat.strong_induction_on with
    | _ n ih =>
      intro y hy hn
      by_cases h1 : sqC y ≤ sqC (y * fu)
      · by_cases h2 : sqC y ≤ sqC (y * fi)
        · obtain ⟨j, hj, h⟩ := om_pow_of_min hy h1 h2
          exact ⟨j, hj, 0, Or.inl (by simpa using h)⟩
        · push Not at h2
          obtain ⟨j, hj, k, h | h⟩ := ih _ (by have := sqC_nonneg (y * fi); omega) (y * fi)
            (by rw [nrm_mul, hy, nfi, one_mul]) rfl
          · cases k with
            | zero => exact ⟨j, hj, 1, Or.inr (by simpa using h)⟩
            | succ k => exact ⟨j, hj, k, Or.inl (by
                rw [← h, pow_succ, show y * fi * (fu ^ k * fu) = y * fu ^ k * (fu * fi) by ring,
                  fu_mul_fi, mul_one])⟩
          · exact ⟨j, hj, k + 1, Or.inr (by rw [← h, pow_succ]; ring)⟩
      · push Not at h1
        obtain ⟨j, hj, k, h | h⟩ := ih _ (by have := sqC_nonneg (y * fu); omega) (y * fu)
          (by rw [nrm_mul, hy, nfu, one_mul]) rfl
        · exact ⟨j, hj, k + 1, Or.inl (by rw [← h, pow_succ]; ring)⟩
        · cases k with
          | zero => exact ⟨j, hj, 1, Or.inl (by simpa using h)⟩
          | succ k => exact ⟨j, hj, k, Or.inr (by
              rw [← h, pow_succ, show y * fu * (fi ^ k * fi) = y * fi ^ k * (fu * fi) by ring,
                fu_mul_fi, mul_one])⟩
  obtain ⟨j, hj, k, h | h⟩ := key _ x hx rfl
  · exact ⟨j, hj, k, Or.inr (by rw [← h, mul_assoc, e1, mul_one])⟩
  · exact ⟨j, hj, k, Or.inl (by rw [← h, mul_assoc, mul_comm (fi ^ k), e1, mul_one])⟩

end Zw
end MaQSharp
