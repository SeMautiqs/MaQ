import Mathlib.Algebra.GroupWithZero.Associated
import MaQSharp.Gcd

/-!
# Uniqueness of the canonical form of a numeric block

A block of entangled qubits is the list of its amplitudes, in the lexicographic order of the
kets (an amplitude 0 is a term that Maude does not write). `canon` is `phase (zscale V)` of
`maqsharp/qsharp-state.maude`: it divides by the gcd, multiplies by the power of `1 + √2` that
minimizes the sum of the squares of the integers of the first amplitude, and by the power of `ω`
that makes this amplitude lexicographically largest.

Main results:
* `canon_proportional`: the canonical form is the same state, up to a global factor;
* `canon_unique`: two blocks have the same canonical form iff they are equal up to a global
  factor.
-/

namespace MaQSharp
open Zw

/-! ## The functions, as in Maude -/

/-- `_>t_`: lexicographic order. -/
def gt (x y : Zw) : Prop :=
  x.a > y.a ∨ (x.a = y.a ∧ (x.b > y.b ∨ (x.b = y.b ∧ (x.c > y.c ∨ (x.c = y.c ∧ x.d > y.d)))))

instance (x y : Zw) : Decidable (gt x y) := by unfold gt; infer_instance

/-- `rotW`: multiplication by `ω`. -/
def rotW (x : Zw) : Zw := ⟨-x.d, x.a, x.b, x.c⟩

/-- `bestRot(x, y, m, n, s)`: `x` is the current rotation, the `n`-th one, `y` is the best one,
the `m`-th one, and there are `s` steps left. -/
def bestRot (x y : Zw) (m n : ℕ) : ℕ → ℕ
  | 0 => m
  | s + 1 => if gt (rotW x) y then bestRot (rotW x) (rotW x) (n + 1) (n + 1) s
             else bestRot (rotW x) y m (n + 1) s

/-- The factor of `phase`, for a first amplitude `x`. -/
def rotF (x : Zw) : Zw := om ^ bestRot x x 0 0 7

/-- `pick`: breaks the tie between `x` and `x y`. -/
def pick (x y : Zw) : Zw := if gt (x * y * rotF (x * y)) (x * rotF x) then y else 1

/-- `unitDown`. -/
def unitDown (x y u : Zw) : Zw :=
  if sqC (x * y) < sqC x then unitDown (x * y) y (u * y)
  else if sqC (x * y) = sqC x then u * pick x y else u
termination_by (sqC x).toNat
decreasing_by
  have := sqC_nonneg (x * y)
  omega

/-- `unitPow`: the power of `1 + √2`. -/
def unitPow (x : Zw) : Zw :=
  if sqC (x * fu) < sqC x then unitDown (x * fu) fu fu
  else if sqC (x * fu) = sqC x then pick x fu
  else unitDown x fi 1

/-- `lead(coef(V, minKet(V)))`: the first amplitude that is not 0. -/
def lead : List Zw → Zw
  | [] => 0
  | x :: v => if x = 0 then lead v else x

/-- Product of all the amplitudes by a number. -/
def smul (e : Zw) (v : List Zw) : List Zw := v.map (e * ·)

/-- `divZC`: division by `g`, exact if `g` divides `x`. -/
def divZ (g x : Zw) : Zw :=
  let z := x * cofac g
  ⟨z.a.tdiv (nrm g), z.b.tdiv (nrm g), z.c.tdiv (nrm g), z.d.tdiv (nrm g)⟩

/-- `divsC`: whether the division is exact. -/
def divsC (g x : Zw) : Prop :=
  let z := x * cofac g
  z.a.tmod (nrm g) = 0 ∧ z.b.tmod (nrm g) = 0 ∧ z.c.tmod (nrm g) = 0 ∧ z.d.tmod (nrm g) = 0

instance (g x : Zw) : Decidable (divsC g x) := by unfold divsC; infer_instance

def unitN (v : List Zw) : List Zw := smul (unitPow (lead v)) v

/-- `zscale2(V, gcdT(V, 0))`. -/
def zscale (v : List Zw) : List Zw :=
  let g := gcdT v 0
  if nrm g > 1 then (if ∀ x ∈ v, divsC g x then unitN (v.map (divZ g)) else unitN v)
  else unitN v

def phase (v : List Zw) : List Zw := smul (rotF (lead v)) v

/-- Canonical form of a block.

Intuition: Like reducing a fraction: 2/4 and 1/2 are the same, and the same way of writing it is
always chosen. -/
def canon (v : List Zw) : List Zw := phase (zscale v)

/-- Two vectors are equal up to a global factor. -/
def Proportional (v w : List Zw) : Prop := ∃ f g : Zw, f ≠ 0 ∧ g ≠ 0 ∧ smul f v = smul g w

/-- The vector has an amplitude that is not 0. -/
def NonZero (v : List Zw) : Prop := ∃ x ∈ v, x ≠ 0

/-! ## Products by a number -/

lemma smul_smul (e f : Zw) (v : List Zw) : smul e (smul f v) = smul (e * f) v := by
  simp [smul, mul_assoc, Function.comp_def]

@[simp] lemma one_smul' (v : List Zw) : smul 1 v = v := by simp [smul]

lemma smul_inj {e : Zw} (he : e ≠ 0) {v w : List Zw} (h : smul e v = smul e w) : v = w :=
  List.map_injective_iff.mpr (mul_right_injective₀ he) h

lemma lead_smul {e : Zw} (he : e ≠ 0) (v : List Zw) : lead (smul e v) = lead v * e := by
  induction v with
  | nil => simp [smul, lead]
  | cons x v ih =>
    simp only [smul, List.map_cons, lead] at ih ⊢
    by_cases hx : x = 0
    · simp [hx, ih]
    · simp [hx, he, mul_comm]

lemma lead_ne_zero {v : List Zw} (h : NonZero v) : lead v ≠ 0 := by
  induction v with
  | nil => obtain ⟨x, hx, _⟩ := h; simp at hx
  | cons x v ih =>
    by_cases hx : x = 0
    · obtain ⟨y, hy, hy0⟩ := h
      rcases List.mem_cons.mp hy with rfl | hy
      · exact absurd hx hy0
      · simpa [lead, hx] using ih ⟨y, hy, hy0⟩
    · simp [lead, hx]

lemma NonZero.smul {v : List Zw} (h : NonZero v) {e : Zw} (he : e ≠ 0) : NonZero (smul e v) := by
  obtain ⟨x, hx, hx0⟩ := h
  exact ⟨e * x, List.mem_map_of_mem hx, mul_ne_zero he hx0⟩

/-! ## Order and rotations -/

lemma gt_irrefl (x : Zw) : ¬ gt x x := by unfold gt; omega
lemma not_gt_trans {x y z : Zw} (h1 : ¬ gt x y) (h2 : ¬ gt y z) : ¬ gt x z := by
  unfold gt at *; omega
lemma not_gt_of_gt {x y : Zw} (h : gt x y) : ¬ gt y x := by unfold gt at *; omega
lemma eq_of_not_gt {x y : Zw} (h1 : ¬ gt x y) (h2 : ¬ gt y x) : x = y := by
  unfold gt at *
  ext <;> omega

lemma rotW_eq (x : Zw) : rotW x = x * om := by ext <;> simp [rotW, om]

lemma bestRot_spec (z : Zw) (s : ℕ) : ∀ n m : ℕ, (∀ j ≤ n, ¬ gt (z * om ^ j) (z * om ^ m)) →
    ∀ j ≤ n + s, ¬ gt (z * om ^ j) (z * om ^ bestRot (z * om ^ n) (z * om ^ m) m n s) := by
  induction s with
  | zero => intro n m h j hj; exact h j hj
  | succ s ih =>
    intro n m h j hj
    have e : rotW (z * om ^ n) = z * om ^ (n + 1) := by rw [rotW_eq, pow_succ, mul_assoc]
    simp only [bestRot, e]
    split_ifs with hg
    · refine ih (n + 1) (n + 1) (fun i hi => ?_) j (by omega)
      rcases Nat.lt_or_ge n i with h1 | h1
      · rw [show i = n + 1 by omega]; exact gt_irrefl _
      · exact not_gt_trans (h i h1) (not_gt_of_gt hg)
    · refine ih (n + 1) m (fun i hi => ?_) j (by omega)
      rcases Nat.lt_or_ge n i with h1 | h1
      · rw [show i = n + 1 by omega]; exact hg
      · exact h i h1

/-- `phase` finds the largest of the eight rotations. -/
lemma rotF_max (x : Zw) (j : ℕ) : ¬ gt (x * om ^ j) (x * rotF x) := by
  have h := bestRot_spec x 7 0 0 (fun j hj => by
    rw [show j = 0 by omega]; exact gt_irrefl _) (j % 8) (by omega)
  simp only [pow_zero, mul_one] at h
  have e : om ^ j = om ^ (j % 8) := by
    conv_lhs => rw [← Nat.div_add_mod j 8, pow_add, pow_mul, om_pow_eight, one_pow, one_mul]
  rw [e]; exact h

/-! ## The power of `1 + √2` -/

/-- The sum of squares satisfies a linear recurrence in the exponent, so it is strictly convex.

Intuition: When the exponent changes, the sizes draw a valley: they go down, reach the bottom, and
go up again. -/
lemma sqC_rec (x : Zw) : sqC (x * fu) + sqC (x * fi) = 6 * sqC x := by
  rw [sqC_mul_fu, sqC_mul_fi]; ring

/-- `x` is better than or as good as its product by `y`. -/
def Le1 (x y : Zw) : Prop :=
  sqC x < sqC (x * y) ∨ (sqC x = sqC (x * y) ∧ ¬ gt (x * y * rotF (x * y)) (x * rotF x))

lemma rot_om (x : Zw) (j : ℕ) : x * om ^ j * rotF (x * om ^ j) = x * rotF x := by
  apply eq_of_not_gt
  · unfold rotF
    rw [mul_assoc, ← pow_add]
    exact rotF_max x _
  · have h := rotF_max (x * om ^ j) (bestRot x x 0 0 7 + 7 * j)
    rw [mul_assoc, ← pow_add, show j + (bestRot x x 0 0 7 + 7 * j)
      = bestRot x x 0 0 7 + 8 * j by ring, pow_add, pow_mul, om_pow_eight, one_pow, mul_one] at h
    exact h

/-- `pick` returns a factor that is as good as the other one. -/
lemma pick_spec {x y y' : Zw} (hy : y * y' = 1) (hx : x ≠ 0)
    (hr : ∀ z, sqC (z * y) + sqC (z * y') = 6 * sqC z) (ht : sqC (x * y) = sqC x) :
    Le1 (x * pick x y) y ∧ Le1 (x * pick x y) y' := by
  have hp := sqC_pos hx
  unfold pick
  split_ifs with h
  · have h1 := hr (x * y)
    rw [mul_assoc x y y', hy, mul_one] at h1
    refine ⟨Or.inl (by linarith), Or.inr ?_⟩
    rw [mul_assoc x y y', hy, mul_one]
    exact ⟨ht, not_gt_of_gt h⟩
  · have h1 := hr x
    rw [mul_one]
    exact ⟨Or.inr ⟨ht.symm, h⟩, Or.inl (by linarith)⟩

lemma unitDown_spec {y y' : Zw} (hy : y * y' = 1) (hy0 : IsUnit y)
    (hr : ∀ z, sqC (z * y) + sqC (z * y') = 6 * sqC z) (x u x0 : Zw) :
    x ≠ 0 → x = x0 * u → IsUnit u → sqC x < sqC (x * y') →
    IsUnit (unitDown x y u) ∧
      Le1 (x0 * unitDown x y u) y ∧ Le1 (x0 * unitDown x y u) y' := by
  induction x, u using unitDown.induct (y := y) with
  | case1 x u h ih =>
    intro hx hu hu0 _
    rw [unitDown, if_pos h]
    refine ih (mul_ne_zero hx hy0.ne_zero) (by rw [hu, mul_assoc]) (hu0.mul hy0) ?_
    rw [mul_assoc x y y', hy, mul_one]; exact h
  | case2 x u h h1 =>
    intro hx hu hu0 _
    rw [unitDown, if_neg h, if_pos h1]
    refine ⟨hu0.mul ?_, ?_⟩
    · unfold pick; split_ifs
      · exact hy0
      · exact isUnit_one
    · rw [← mul_assoc, ← hu]
      exact pick_spec hy hx hr h1
  | case3 x u h h1 =>
    intro hx hu hu0 h2
    rw [unitDown, if_neg h, if_neg h1, ← hu]
    exact ⟨hu0, Or.inl (by omega), Or.inl h2⟩

lemma isUnit_fu : IsUnit fu := isUnit_iff_nrm.mpr (by decide)
lemma isUnit_fi : IsUnit fi := isUnit_iff_nrm.mpr (by decide)
lemma isUnit_om : IsUnit om := isUnit_iff_nrm.mpr (by decide)
lemma isUnit_rotF (x : Zw) : IsUnit (rotF x) := isUnit_om.pow _

/-- `unitPow` finds a local optimum among the powers of `1 + √2`.

Intuition: It walks downhill until no step is better. -/
lemma unitPow_spec {x : Zw} (hx : x ≠ 0) :
    IsUnit (unitPow x) ∧ Le1 (x * unitPow x) fu ∧ Le1 (x * unitPow x) fi := by
  have r1 := sqC_rec
  have r2 : ∀ z, sqC (z * fi) + sqC (z * fu) = 6 * sqC z := fun z => by rw [← sqC_rec]; ring
  unfold unitPow
  split_ifs with h h1
  · exact unitDown_spec fu_mul_fi isUnit_fu r1 _ _ x
      (mul_ne_zero hx isUnit_fu.ne_zero) rfl isUnit_fu
      (by rw [mul_assoc, fu_mul_fi, mul_one]; exact h)
  · refine ⟨?_, pick_spec fu_mul_fi hx r1 h1⟩
    unfold pick; split_ifs
    · exact isUnit_fu
    · exact isUnit_one
  · obtain ⟨a, b, c⟩ := unitDown_spec fi_mul_fu isUnit_fi r2 x 1 x hx (by simp) isUnit_one
      (by omega)
    exact ⟨a, c, b⟩

/-! ## The first amplitude of a canonical form is the best of its orbit -/

/-- `c` is better than or as good as all its products by units. -/
def Best (c : Zw) : Prop :=
  ∀ e, IsUnit e → sqC c < sqC (c * e) ∨ (sqC c = sqC (c * e) ∧ ¬ gt (c * e) c)

/-- By convexity, a local optimum is the only one.

Intuition: In a valley with a single bottom, if both sides go up, you are at the bottom. -/
lemma pow_grow {y y' : Zw} (hy : y * y' = 1)
    (hr : ∀ z, sqC (z * y) + sqC (z * y') = 6 * sqC z) {c : Zw} (hc : c ≠ 0)
    (h : sqC c ≤ sqC (c * y)) (k : ℕ) :
    sqC (c * y ^ (k + 1)) < sqC (c * y ^ (k + 2)) ∧ sqC c ≤ sqC (c * y ^ (k + 1)) := by
  have hp := sqC_pos hc
  induction k with
  | zero =>
    have h1 := hr (c * y)
    rw [mul_assoc c y y', hy, mul_one] at h1
    simp only [zero_add, pow_one]
    rw [pow_two, ← mul_assoc]
    exact ⟨by linarith, h⟩
  | succ k ih =>
    have h1 := hr (c * y ^ (k + 2))
    rw [show c * y ^ (k + 2) * y' = c * y ^ (k + 1) * (y * y') by ring, hy, mul_one,
      show c * y ^ (k + 2) * y = c * y ^ (k + 1 + 2) by ring] at h1
    exact ⟨by linarith [ih.1, ih.2], by linarith [ih.1, ih.2]⟩

lemma Le1.le {x y : Zw} (h : Le1 x y) : sqC x ≤ sqC (x * y) := by
  rcases h with h | h
  · exact h.le
  · exact h.1.le

lemma best_side {y y' : Zw} (hy : y * y' = 1)
    (hr : ∀ z, sqC (z * y) + sqC (z * y') = 6 * sqC z) {c : Zw} (hc : c ≠ 0)
    (h : Le1 c y) (i k : ℕ) :
    sqC c < sqC (c * (om ^ i * y ^ k)) ∨
      (sqC c = sqC (c * (om ^ i * y ^ k)) ∧ ¬ gt (c * (om ^ i * y ^ k)) (c * rotF c)) := by
  have e : c * (om ^ i * y ^ k) = c * y ^ k * om ^ i := by ring
  rw [e, sqC_mul_om_pow]
  match k with
  | 0 => right; simpa using rotF_max c i
  | 1 =>
    rw [pow_one]
    rcases h with h | ⟨h1, h2⟩
    · exact Or.inl h
    · exact Or.inr ⟨h1, not_gt_trans (rotF_max (c * y) i) h2⟩
  | k + 2 =>
    left
    obtain ⟨h1, h2⟩ := pow_grow hy hr hc h.le k
    linarith

theorem best_canon {x : Zw} (hx : x ≠ 0) :
    Best (x * unitPow x * rotF (x * unitPow x)) := by
  obtain ⟨hu, h1, h2⟩ := unitPow_spec hx
  set c := x * unitPow x with hcdef
  have hc : c ≠ 0 := mul_ne_zero hx hu.ne_zero
  intro e he
  obtain ⟨j, -, k, hk⟩ := unit_form he
  have hs : sqC (c * rotF c) = sqC c := sqC_mul_om_pow c _
  rw [hs]
  rcases hk with hk | hk
  · have h := best_side fu_mul_fi sqC_rec hc h1 (bestRot c c 0 0 7 + j) k
    rw [show c * rotF c * e = c * (om ^ (bestRot c c 0 0 7 + j) * fu ^ k) by
      rw [hk, rotF, pow_add]; ring]
    exact h
  · have h := best_side fi_mul_fu (fun z => by rw [← sqC_rec]; ring) hc h2
      (bestRot c c 0 0 7 + j) k
    rw [show c * rotF c * e = c * (om ^ (bestRot c c 0 0 7 + j) * fi ^ k) by
      rw [hk, rotF, pow_add]; ring]
    exact h

/-- Intuition: If two candidates win the same contest and there are no ties, they are the same
one. -/
lemma best_unique {c e : Zw} (he : IsUnit e) (h1 : Best c) (h2 : Best (c * e)) : c * e = c := by
  obtain ⟨u, rfl⟩ := he
  have a := h1 u u.isUnit
  have b := h2 (↑u⁻¹ : Zw) (u⁻¹).isUnit
  rw [mul_assoc, Units.mul_inv, mul_one] at b
  rcases a with a | ⟨a1, a⟩ <;> rcases b with b | ⟨b1, b⟩
  · omega
  · omega
  · omega
  · exact eq_of_not_gt a b

/-! ## The gcd -/

lemma divZ_spec {g x : Zw} (hg : g ≠ 0) (h : g ∣ x) : divsC g x ∧ g * divZ g x = x := by
  obtain ⟨y, rfl⟩ := h
  have hn := (nrm_pos hg).ne'
  have e : g * y * cofac g = ⟨nrm g, 0, 0, 0⟩ * y := by rw [← mul_cofac]; ring
  unfold divsC divZ
  simp only [e]
  constructor
  · simp
  · congr 1
    ext <;> simp [hn]

/-- The vector without its gcd: only the units divide it. -/
def Prim (v : List Zw) : Prop := ∀ a f : Zw, (∀ x ∈ v, f ∣ a * x) → f ∣ a

/-- `zscale` removes the gcd and multiplies by the best power of `1 + √2`.

Intuition: This is the step that reduces the fraction: everything in common is removed. -/
lemma zscale_spec {v : List Zw} (hv : NonZero v) :
    ∃ g v1, g ≠ 0 ∧ v = smul g v1 ∧ Prim v1 ∧ NonZero v1 ∧ zscale v = unitN v1 := by
  obtain ⟨-, d2, d3⟩ := gcdT_spec v 0
  set g := gcdT v 0 with hgdef
  have hg : g ≠ 0 := by
    rintro h0
    obtain ⟨x, hx, hx0⟩ := hv
    have := d2 x hx
    rw [h0] at this
    exact hx0 (zero_dvd_iff.mp this)
  have hz : zscale v = if nrm g > 1 then
      (if ∀ x ∈ v, divsC g x then unitN (v.map (divZ g)) else unitN v) else unitN v := rfl
  by_cases h1 : nrm g > 1
  · rw [if_pos h1, if_pos fun x hx => (divZ_spec hg (d2 x hx)).1] at hz
    have e : v = smul g (v.map (divZ g)) := by
      simp only [smul, List.map_map]
      conv_lhs => rw [← List.map_id v]
      exact List.map_congr_left fun x hx => (divZ_spec hg (d2 x hx)).2.symm
    refine ⟨g, _, hg, e, fun a f h => ?_, ?_, hz⟩
    · have h2 : f * g ∣ a * g := by
        refine d3 a (f * g) (fun x hx => ?_) (by simp)
        have h3 := h (divZ g x) (List.mem_map_of_mem hx)
        rw [← (divZ_spec hg (d2 x hx)).2, show a * (g * divZ g x) = a * divZ g x * g by ring]
        exact mul_dvd_mul_right h3 g
      exact (mul_dvd_mul_iff_right hg).mp h2
    · obtain ⟨x, hx, hx0⟩ := hv
      refine ⟨divZ g x, List.mem_map_of_mem hx, fun h0 => hx0 ?_⟩
      rw [← (divZ_spec hg (d2 x hx)).2, h0, mul_zero]
  · rw [if_neg h1] at hz
    have hu : IsUnit g := isUnit_iff_nrm.mpr (by have := nrm_pos hg; omega)
    refine ⟨1, v, one_ne_zero, by simp, fun a f h => ?_, hv, hz⟩
    obtain ⟨u, hu⟩ := hu
    have h2 := d3 a f h (by simp)
    rw [← hu] at h2
    exact Units.dvd_mul_right.mp h2

/-- Shape of the canonical form: a primitive vector whose first amplitude is the best one. -/
lemma canon_spec {v : List Zw} (hv : NonZero v) :
    ∃ g, g ≠ 0 ∧ v = smul g (canon v) ∧ Prim (canon v) ∧ NonZero (canon v) ∧
      Best (lead (canon v)) := by
  obtain ⟨g, v1, hg, e, hp, hn, hz⟩ := zscale_spec hv
  have hl := lead_ne_zero hn
  obtain ⟨hu, -, -⟩ := unitPow_spec hl
  set p := unitPow (lead v1) with hpdef
  have e1 : lead (smul p v1) = lead v1 * p := lead_smul hu.ne_zero v1
  set r := rotF (lead v1 * p) with hr
  have hru : IsUnit r := isUnit_rotF _
  have hc : canon v = smul (r * p) v1 := by
    unfold canon phase
    rw [hz, unitN, ← hpdef, e1, smul_smul]
  obtain ⟨s, hs⟩ := hru.mul hu
  rw [hc, ← hs]
  refine ⟨g * (↑s⁻¹ : Zw), mul_ne_zero hg (s⁻¹).ne_zero, ?_, ?_, hn.smul s.ne_zero, ?_⟩
  · rw [smul_smul, mul_assoc, Units.inv_mul, mul_one]; exact e
  · intro a f h
    refine hp a f fun x hx => ?_
    have h1 := h (s * x) (List.mem_map_of_mem hx)
    rw [show a * (↑s * x) = ↑s * (a * x) by ring] at h1
    exact Units.dvd_mul_left.mp h1
  · rw [lead_smul s.ne_zero, hs, show lead v1 * (r * p) = lead v1 * p * r by ring]
    exact best_canon hl

/-! ## Main results -/

private theorem canon_proportional_ne {v : List Zw} (hv : NonZero v) : Proportional v (canon v) := by
  obtain ⟨g, hg, e, -⟩ := canon_spec hv
  exact ⟨1, g, one_ne_zero, hg, by simpa using e⟩

/-- Intuition: Without common factors, two ways of writing the same state can only differ in a
unit. The choice of the best first amplitude also fixes this unit. -/
private theorem canon_unique_ne {v w : List Zw} (hv : NonZero v) (hw : NonZero w) :
    canon v = canon w ↔ Proportional v w := by
  obtain ⟨g, hg, ev, pv, nv, bv⟩ := canon_spec hv
  obtain ⟨g', hg', ew, pw, nw, bw⟩ := canon_spec hw
  constructor
  · intro h
    refine ⟨g', g, hg', hg, ?_⟩
    rw [ev, ew, ← h, smul_smul, smul_smul, mul_comm]
    -- the two sides are the same product of the common canonical form
  · rintro ⟨f, h, hf, hh, e⟩
    rw [ev, ew, smul_smul, smul_smul] at e
    set a := f * g with ha
    set b := h * g' with hb
    have ha0 : a ≠ 0 := mul_ne_zero hf hg
    have hb0 : b ≠ 0 := mul_ne_zero hh hg'
    have d1 : a ∣ b := pw b a fun x hx => by
      have : b * x ∈ smul a (canon v) := by rw [e]; exact List.mem_map_of_mem hx
      obtain ⟨y, -, hy⟩ := List.mem_map.mp this
      exact ⟨y, hy.symm⟩
    have d2 : b ∣ a := pv a b fun x hx => by
      have : a * x ∈ smul b (canon w) := by rw [← e]; exact List.mem_map_of_mem hx
      obtain ⟨y, -, hy⟩ := List.mem_map.mp this
      exact ⟨y, hy.symm⟩
    obtain ⟨u, hu⟩ := associated_of_dvd_dvd d1 d2
    have e2 : canon v = smul u (canon w) := by
      apply smul_inj ha0
      rw [smul_smul, hu]; exact e
    have e3 : lead (canon v) = lead (canon w) * u := by rw [e2, lead_smul u.ne_zero]
    have e4 : lead (canon w) * u = lead (canon w) :=
      best_unique u.isUnit bw (e3 ▸ bv)
    have e5 : (u : Zw) = 1 := by
      apply mul_left_cancel₀ (lead_ne_zero nw)
      rw [e4, mul_one]
    rw [e2, e5, one_smul']

/-- The block 0 is its own canonical form. -/
lemma smul_zero_block {v : List Zw} (hv : ¬ NonZero v) (e : Zw) : smul e v = v := by
  unfold NonZero at hv
  push Not at hv
  conv_rhs => rw [← List.map_id v]
  exact List.map_congr_left fun x hx => by simp [hv x hx]

lemma gcdT_zero {v : List Zw} (hv : ¬ NonZero v) : gcdT v 0 = 0 := by
  induction v with
  | nil => rfl
  | cons x v ih =>
    unfold NonZero at hv ih
    push Not at hv ih
    have hx : x = 0 := hv x (by simp)
    have h0 : zgcd 0 0 = 0 := by rw [zgcd, if_pos rfl]
    rw [gcdT, hx, h0, nrm_zero, if_neg (by decide)]
    exact ih fun y hy => hv y (by simp [hy])

lemma canon_zero {v : List Zw} (hv : ¬ NonZero v) : canon v = v := by
  have h : zscale v = v := by
    have h1 : ¬ nrm (gcdT v 0) > 1 := by rw [gcdT_zero hv, nrm_zero]; decide
    unfold zscale
    simp only [if_neg h1]
    exact smul_zero_block hv _
  rw [canon, h]
  exact smul_zero_block hv _

lemma nonZero_canon {v : List Zw} : NonZero (canon v) ↔ NonZero v := by
  constructor
  · intro h
    by_contra hv
    rw [canon_zero hv] at h
    exact hv h
  · intro h
    obtain ⟨g, hg, e, -, hn, -⟩ := canon_spec h
    exact hn

lemma Proportional.nonZero {v w : List Zw} (h : Proportional v w) (hv : NonZero v) :
    NonZero w := by
  obtain ⟨f, g, hf, -, e⟩ := h
  obtain ⟨y, hy, hy0⟩ := hv.smul hf
  rw [e] at hy
  obtain ⟨x, hx, rfl⟩ := List.mem_map.mp hy
  exact ⟨x, hx, fun h0 => hy0 (by simp [h0])⟩

lemma Proportional.symm {v w : List Zw} (h : Proportional v w) : Proportional w v := by
  obtain ⟨f, g, hf, hg, e⟩ := h
  exact ⟨g, f, hg, hf, e.symm⟩

/-- The canonical form is equal to the original block, up to a global factor. -/
theorem canon_proportional (v : List Zw) : Proportional v (canon v) := by
  by_cases hv : NonZero v
  · exact canon_proportional_ne hv
  · rw [canon_zero hv]
    exact ⟨1, 1, one_ne_zero, one_ne_zero, rfl⟩

/-- **Uniqueness of the canonical form (Proposition 2 of the paper).** Two numeric blocks have the
same canonical form if and only if they are equal up to a global factor. -/
theorem canon_unique (v w : List Zw) : canon v = canon w ↔ Proportional v w := by
  by_cases hv : NonZero v
  · by_cases hw : NonZero w
    · exact canon_unique_ne hv hw
    · exact ⟨fun h => absurd (nonZero_canon.mp (h ▸ nonZero_canon.mpr hv)) hw,
        fun h => absurd (h.nonZero hv) hw⟩
  · by_cases hw : NonZero w
    · exact ⟨fun h => absurd (nonZero_canon.mp (h.symm ▸ nonZero_canon.mpr hw)) hv,
        fun h => absurd (h.symm.nonZero hw) hv⟩
    · rw [canon_zero hv, canon_zero hw]
      constructor
      · rintro rfl
        exact ⟨1, 1, one_ne_zero, one_ne_zero, rfl⟩
      · rintro ⟨f, g, -, -, e⟩
        rwa [smul_zero_block hv, smul_zero_block hw] at e

/-- A previous division by any common factor does not change the canonical form: Maude first
divides by the integers and the powers of `√2`, which is faster. -/
theorem canon_smul (v : List Zw) {f : Zw} (hf : f ≠ 0) : canon (smul f v) = canon v :=
  (canon_unique _ _).mpr ⟨1, f, one_ne_zero, hf, by simp⟩

/-- The canonical form is idempotent. -/
theorem canon_canon (v : List Zw) : canon (canon v) = canon v :=
  (canon_unique _ _).mpr (canon_proportional v).symm

/-- If the gcd of the norms is 1, the gcd is a unit: Maude then skips Euclid's algorithm. -/
theorem gcd_skipped {v : List Zw} (h : ∀ n : ℤ, (∀ x ∈ v, n ∣ nrm x) → n ∣ 1) :
    ¬ nrm (gcdT v 0) > 1 := by
  obtain ⟨-, d2, -⟩ := gcdT_spec v 0
  have h1 := h (nrm (gcdT v 0)) fun x hx => by
    obtain ⟨y, hy⟩ := d2 x hx
    exact ⟨nrm y, by rw [← nrm_mul, ← hy]⟩
  have := Int.le_of_dvd one_pos h1
  omega

end MaQSharp
