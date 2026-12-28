import Mathlib.Algebra.Star.Basic
import Mathlib.Tactic.Ring
import Mathlib.Tactic.LinearCombination
import MaQSharp.Zomega

/-!
# The equations on amplitudes are identities

The equations on expressions with symbolic amplitudes of `common/as4qc/cpx.maude` and of the
module `MAQ-AMP` of `maqsharp/qsharp-state.maude`, in the same order. `R` is any commutative ring
with conjugation, and `t` sends the tuples of `Z[ω]` to `R`. Hence, reducing an expression gives an
expression that is equal in `R`, and one that is not 0 never reduces to 0. This is the hypothesis
`Tool.sound` of Proposition 1, which does not need confluence.

The equations on tuples (sum, product, and conjugate of `cpx.maude`) are the definitions of
`Zomega.lean`.
-/

set_option linter.unusedSectionVars false

namespace MaQSharp.Amplitudes

variable {R : Type*} [CommRing R] [StarRing R] (t : Zw →+* R)

/-! ## `CPX` -/
theorem mul_zero' (c : R) : c * t 0 = t 0 := by simp
theorem add_zero' (c : R) : c + t 0 = c := by simp
theorem mul_one' (c : R) : c * t 1 = c := by simp
theorem star_add' (x y : R) : star (x + y) = star x + star y := star_add x y
theorem star_mul'' (x y : R) : star (x * y) = star x * star y := by rw [star_mul, mul_comm]
/-- The conditional equation that uses the normalization of the amplitudes. -/
theorem normalized (c1 c2 c3 : R) (h : c2 * star c2 + c3 * star c3 = t 1) :
    c1 * c2 * star c2 + c1 * c3 * star c3 = c1 := by
  rw [map_one] at h; linear_combination c1 * h

/-! ## `MAQ-AMP` -/
theorem distrib (x y z : R) : x * (y + z) = x * y + x * z := by ring
theorem collect (i j : Zw) (c : R) : t i * c + t j * c = t (i + j) * c := by rw [map_add]; ring
theorem collect_one (i : Zw) (c : R) : t i * c + c = t (i + 1) * c := by
  rw [map_add, map_one]; ring
theorem collect_two (c : R) : c + c = t ⟨2, 0, 0, 0⟩ * c := by
  rw [show (⟨2, 0, 0, 0⟩ : Zw) = 1 + 1 by decide, map_add, map_one]; ring
theorem star_star' (x : R) : star (star x) = x := star_star x
theorem neg (x : R) : -x = t ⟨-1, 0, 0, 0⟩ * x := by
  rw [show (⟨-1, 0, 0, 0⟩ : Zw) = -1 by decide, map_neg, map_one]; ring

/-- The equations are not confluent: with `|a|² + |b|² = 1`, the expression
`|a|² + |a|² + |b|²` has two normal forms, `|a|² + 1` and `2 |a|² + |b|²`, that are equal in `R`. -/
theorem two_normal_forms (a b : R) (h : a * star a + b * star b = t 1) :
    a * star a + t 1 = t ⟨2, 0, 0, 0⟩ * (a * star a) + b * star b := by
  rw [← h, ← collect_two t (a * star a)]; ring

end MaQSharp.Amplitudes
