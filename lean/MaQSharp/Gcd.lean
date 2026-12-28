import MaQSharp.Zomega

/-!
# Euclid's algorithm in `Z[ω]`

The functions are those of the section "gcd in Z[w]" of `maqsharp/qsharp-state.maude`, with the
same names. The main results are that the remainder always has a smaller norm
(`nrm_zrem_lt`), so `Z[ω]` is Euclidean and the case `(1,0,0,0)` of `$zgcd` is never used, and
that `zgcd` is a greatest common divisor (`zgcd_spec`).
-/

namespace MaQSharp
open Zw

/-- Floor of `i / j`, for `j > 0`; `Int.tdiv` is `quo`. -/
def flq (i j : ℤ) : ℤ := if i ≥ 0 then i.tdiv j else -((j - 1 - i).tdiv j)
/-- Nearest integer to `i / j`, for `j > 0`. -/
def rnd (i j : ℤ) : ℤ := flq (2 * i + j) (2 * j)

lemma flq_spec {i j : ℤ} (hj : 0 < j) : j * flq i j ≤ i ∧ i < j * flq i j + j := by
  unfold flq
  split_ifs with h
  · rw [Int.tdiv_eq_ediv_of_nonneg h]
    have h1 := Int.emod_add_mul_ediv i j
    have h2 := Int.emod_nonneg i hj.ne'
    have h3 := Int.emod_lt_of_pos i hj
    constructor <;> linarith
  · rw [Int.tdiv_eq_ediv_of_nonneg (by omega)]
    have h1 := Int.emod_add_mul_ediv (j - 1 - i) j
    have h2 := Int.emod_nonneg (j - 1 - i) hj.ne'
    have h3 := Int.emod_lt_of_pos (j - 1 - i) hj
    constructor <;> nlinarith

/-- The rounding error is at most one half. -/
lemma rnd_spec {i j : ℤ} (hj : 0 < j) :
    -j ≤ 2 * (i - rnd i j * j) ∧ 2 * (i - rnd i j * j) ≤ j := by
  have h := flq_spec (i := 2 * i + j) (j := 2 * j) (by omega)
  unfold rnd
  constructor <;> nlinarith [h.1, h.2]

/-- Quotient of `x` by `y`, rounded coordinate by coordinate. -/
def rquo (x y : Zw) : Zw :=
  let z := x * cofac y
  ⟨rnd z.a (nrm y), rnd z.b (nrm y), rnd z.c (nrm y), rnd z.d (nrm y)⟩

def delta (n : ℕ) : Zw :=
  ⟨(n % 3 : ℕ) - 1, (n / 3 % 3 : ℕ) - 1, (n / 9 % 3 : ℕ) - 1, (n / 27 % 3 : ℕ) - 1⟩

/-- `bestRem(x, y, q, 0, x - q y)`: the remainder of smallest norm among 81 quotients near `q`. -/
def bestRem (x y q : Zw) : List ℕ → Zw → Zw
  | [], best => best
  | n :: ns, best =>
    let r := x - (q - delta n) * y
    bestRem x y q ns (if nrm r < nrm best then r else best)

def zrem (x y : Zw) : Zw :=
  bestRem x y (rquo x y) (List.range 81) (x - rquo x y * y)

lemma bestRem_spec (x y q : Zw) (ns : List ℕ) (best : Zw) (hb : ∃ q', best = x - q' * y) :
    nrm (bestRem x y q ns best) ≤ nrm best ∧ ∃ q', bestRem x y q ns best = x - q' * y := by
  induction ns generalizing best with
  | nil => exact ⟨le_refl _, hb⟩
  | cons n ns ih =>
    simp only [bestRem]
    split_ifs with h
    · obtain ⟨h1, h2⟩ := ih (x - (q - delta n) * y) ⟨_, rfl⟩
      exact ⟨by linarith, h2⟩
    · exact ih best hb

lemma nrm_cofac (y : Zw) : nrm (cofac y) = nrm y ^ 3 := by
  by_cases hy : y = 0
  · subst hy; decide
  have h : nrm y * nrm (cofac y) = nrm y * nrm y ^ 3 := by
    rw [← nrm_mul, mul_cofac, nrm_eq (⟨nrm y, 0, 0, 0⟩ : Zw)]
    simp [sqC, mix]; ring
  exact mul_left_cancel₀ (nrm_pos hy).ne' h

/-- If the coordinates of `e` are at most `n / 2`, then the norm of `e` is less than `n⁴`: it
would be `n⁴` only if they were all `± n / 2`, but then `mix e` is not 0. -/
lemma nrm_lt_of_half {e : Zw} {n : ℤ} (hn : 0 < n)
    (ha : -n ≤ 2 * e.a ∧ 2 * e.a ≤ n) (hb : -n ≤ 2 * e.b ∧ 2 * e.b ≤ n)
    (hc : -n ≤ 2 * e.c ∧ 2 * e.c ≤ n) (hd : -n ≤ 2 * e.d ∧ 2 * e.d ≤ n) :
    nrm e < n ^ 4 := by
  rw [nrm_eq]
  have sq : ∀ t : ℤ, -n ≤ 2 * t ∧ 2 * t ≤ n → 4 * (t * t) ≤ n * n := fun t ht => by
    nlinarith [ht.1, ht.2]
  have qa := sq _ ha
  have qb := sq _ hb
  have qc := sq _ hc
  have qd := sq _ hd
  have hs : sqC e ≤ n * n := by unfold sqC; linarith
  have hs0 := sqC_nonneg e
  have hnn : 0 < n * n := by positivity
  by_contra hcon
  push Not at hcon
  have hle : sqC e ^ 2 ≤ (n * n) ^ 2 := by nlinarith
  have hm : mix e ^ 2 = 0 := by nlinarith [sq_nonneg (mix e)]
  have hm0 : mix e = 0 := by simpa using hm
  have hseq : sqC e = n * n := by
    have : (n * n) ^ 2 ≤ sqC e ^ 2 := by rw [hm] at hcon; nlinarith
    nlinarith
  unfold sqC at hseq
  have ea : (2 * e.a - n) * (2 * e.a + n) = 0 := by linarith
  have eb : (2 * e.b - n) * (2 * e.b + n) = 0 := by linarith
  have ec : (2 * e.c - n) * (2 * e.c + n) = 0 := by linarith
  have ed : (2 * e.d - n) * (2 * e.d + n) = 0 := by linarith
  unfold mix at hm0
  have h4 : (2 * e.a) * (2 * e.b) + (2 * e.b) * (2 * e.c) + (2 * e.c) * (2 * e.d)
      - (2 * e.d) * (2 * e.a) = 0 := by linarith
  rcases mul_eq_zero.mp ea with ea | ea <;> rcases mul_eq_zero.mp eb with eb | eb <;>
  rcases mul_eq_zero.mp ec with ec | ec <;> rcases mul_eq_zero.mp ed with ed | ed <;>
  · first
    | rw [show 2 * e.a = n by linarith] at h4
    | rw [show 2 * e.a = -n by linarith] at h4
    first
    | rw [show 2 * e.b = n by linarith] at h4
    | rw [show 2 * e.b = -n by linarith] at h4
    first
    | rw [show 2 * e.c = n by linarith] at h4
    | rw [show 2 * e.c = -n by linarith] at h4
    first
    | rw [show 2 * e.d = n by linarith] at h4
    | rw [show 2 * e.d = -n by linarith] at h4
    linarith

/-- `Z[ω]` is Euclidean for the norm: the remainder is smaller than the divisor. -/
theorem nrm_zrem_lt (x : Zw) {y : Zw} (hy : y ≠ 0) : nrm (zrem x y) < nrm y := by
  have hn := nrm_pos hy
  refine lt_of_le_of_lt (bestRem_spec x y _ _ _ ⟨_, rfl⟩).1 ?_
  set q := rquo x y with hq
  have he : (x - q * y) * cofac y = x * cofac y - q * ⟨nrm y, 0, 0, 0⟩ := by
    rw [← mul_cofac]; ring
  have hlt : nrm ((x - q * y) * cofac y) < nrm y ^ 4 := by
    rw [he]
    apply nrm_lt_of_half hn <;>
    · simp only [hq, rquo, sub_a, sub_b, sub_c, sub_d, mul_a (⟨_, _, _, _⟩ : Zw),
        mul_b (⟨_, _, _, _⟩ : Zw), mul_c (⟨_, _, _, _⟩ : Zw), mul_d (⟨_, _, _, _⟩ : Zw),
        mul_zero, sub_zero, add_zero, zero_add]
      exact rnd_spec hn
  rw [nrm_mul, nrm_cofac] at hlt
  have h3 : 0 < nrm y ^ 3 := by positivity
  by_contra hcon
  push Not at hcon
  nlinarith

/-- `zgcd` and `$zgcd` in Maude. -/
def zgcd (x y : Zw) : Zw :=
  if y = 0 then x
  else if nrm y = 1 then y
  else if nrm (zrem x y) < nrm y then zgcd y (zrem x y) else 1
termination_by (nrm y).toNat
decreasing_by
  have := nrm_nonneg (zrem x y)
  omega

/-- `zgcd x y` divides `x` and `y`, and every `f` that divides `a x` and `a y` divides
`a (zgcd x y)` (with `a = 1`, it is a greatest common divisor). -/
theorem zgcd_spec (x y : Zw) :
    zgcd x y ∣ x ∧ zgcd x y ∣ y ∧ ∀ a f : Zw, f ∣ a * x → f ∣ a * y → f ∣ a * zgcd x y := by
  induction x, y using zgcd.induct with
  | case1 x => rw [zgcd]; simp
  | case2 x y hy h1 =>
    rw [zgcd, if_neg hy, if_pos h1]
    exact ⟨(isUnit_iff_nrm.mpr h1).dvd, dvd_refl _, fun _ _ _ h => h⟩
  | case3 x y hy h1 hlt ih =>
    rw [zgcd, if_neg hy, if_neg h1, if_pos hlt]
    obtain ⟨d1, d2, d3⟩ := ih
    obtain ⟨q, hq⟩ := (bestRem_spec x y (rquo x y) (List.range 81) _ ⟨_, rfl⟩).2
    change zrem x y = _ at hq
    refine ⟨?_, d1, fun a f hx hy => d3 a f hy ?_⟩
    · have : x = zrem x y + q * y := by rw [hq]; ring
      have h := dvd_add d2 (d1.mul_left q)
      rwa [← this] at h
    · rw [hq, show a * (x - q * y) = a * x - q * (a * y) by ring]
      exact dvd_sub hx (hy.mul_left q)
  | case4 x y hy h1 hge => exact absurd (nrm_zrem_lt x hy) hge

/-- `gcdT`: gcd of all the coefficients; it stops at a unit. -/
def gcdT : List Zw → Zw → Zw
  | [], g => g
  | x :: v, g => if nrm (zgcd x g) = 1 then 1 else gcdT v (zgcd x g)

theorem gcdT_spec (v : List Zw) (g : Zw) :
    gcdT v g ∣ g ∧ (∀ x ∈ v, gcdT v g ∣ x) ∧
      ∀ a f : Zw, (∀ x ∈ v, f ∣ a * x) → f ∣ a * g → f ∣ a * gcdT v g := by
  induction v generalizing g with
  | nil => simp [gcdT]
  | cons x v ih =>
    obtain ⟨d1, d2, d3⟩ := zgcd_spec x g
    rw [gcdT]
    split_ifs with h
    · refine ⟨one_dvd _, fun _ _ => one_dvd _, fun a f hv hg => ?_⟩
      have h1 := d3 a f (hv x (by simp)) hg
      obtain ⟨u, hu⟩ := isUnit_iff_nrm.mpr h
      rw [← hu] at h1
      rw [mul_one]
      exact (Units.dvd_mul_right).mp h1
    · obtain ⟨e1, e2, e3⟩ := ih (zgcd x g)
      refine ⟨e1.trans d2, ?_, fun a f hv hg => ?_⟩
      · intro z hz
        rcases List.mem_cons.mp hz with rfl | hz
        · exact e1.trans d1
        · exact e2 z hz
      · exact e3 a f (fun z hz => hv z (by simp [hz])) (d3 a f (hv x (by simp)) hg)

end MaQSharp
