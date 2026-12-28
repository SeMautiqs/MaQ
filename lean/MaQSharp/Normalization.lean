import Mathlib.RingTheory.MvPolynomial.IrreducibleQuadratic
import Mathlib.RingTheory.Polynomial.UniqueFactorization
import Mathlib.RingTheory.PrincipalIdealDomain
import Mathlib.RingTheory.Ideal.Quotient.Basic
import MaQSharp.Gcd
import MaQSharp.Soundness

/-!
# The ring of the symbolic amplitudes is an integral domain

Proposition 1 assumes that the ring of the expressions on the amplitudes is an integral domain.
We prove it for amplitudes `a_i` without equations (`Poly` is a domain) and with the equation
`Σ |a_i|² = 1`, for any number of them (`Amp.isDomain`): two in the module `SYMBOLIC` and four for
an arbitrary state of two qubits (`k`, `l`, `m`, and `n` in `SYMBOLIC2`). Several equations of this
form on different amplitudes, as for `a`, `b`, `c`, and `d` in `SYMBOLIC2`, are not covered.
-/

set_option linter.unusedSectionVars false

namespace MaQSharp
open Zw MvPolynomial

lemma zrem_eq (x y : Zw) : ∃ q, zrem x y = x - q * y :=
  (bestRem_spec x y (rquo x y) (List.range 81) _ ⟨_, rfl⟩).2

noncomputable def zquo (x y : Zw) : Zw := Classical.choose (zrem_eq x y)
lemma zquo_spec (x y : Zw) : zrem x y = x - zquo x y * y := Classical.choose_spec (zrem_eq x y)

/-- `Z[ω]` is a Euclidean domain. -/
noncomputable instance : EuclideanDomain Zw :=
  { (inferInstance : CommRing Zw), (inferInstance : Nontrivial Zw) with
    quotient := fun x y => if y = 0 then 0 else
      zquo x y
    remainder := fun x y => if y = 0 then x else zrem x y
    quotient_zero := fun x => by simp
    quotient_mul_add_remainder_eq := fun x y => by
      by_cases hy : y = 0
      · simp [hy]
      · simp only [if_neg hy]
        exact (congrArg (y * zquo x y + ·) (zquo_spec x y)).trans (by ring)
    r := fun x y => (nrm x).toNat < (nrm y).toNat
    r_wellFounded := (measure fun x => (nrm x).toNat).wf
    remainder_lt := fun x y hy => by
      have h1 := nrm_zrem_lt x hy
      have h2 := nrm_nonneg (zrem x y)
      simp only [if_neg hy]
      omega
    mul_left_not_lt := fun x y hy => by
      have h1 := nrm_pos hy
      have h2 := nrm_nonneg x
      rw [nrm_mul]
      have : nrm x ≤ nrm x * nrm y := by nlinarith
      omega }

variable (ι : Type) [Fintype ι] [DecidableEq ι]

/-- Polynomials on the amplitudes, `X (i, false)`, and their conjugates, `X (i, true)`. -/
abbrev Poly := MvPolynomial (ι × Bool) Zw

/-- Without equations, the ring is an integral domain. -/
example : IsDomain (Poly ι) := inferInstance

/-- `Σ a_i a_i^* - 1`. -/
noncomputable def normEq : Poly ι := ∑ i, X (i, false) * X (i, true) - 1

variable {ι}

lemma normEq_split (i : ι) : normEq ι =
    X (i, false) * X (i, true) +
      (∑ j ∈ Finset.univ.erase i, X (j, false) * X (j, true) - 1 : Poly ι) := by
  rw [normEq, ← Finset.add_sum_erase _ _ (Finset.mem_univ i)]; ring

theorem normEq_irreducible [Nonempty ι] : Irreducible (normEq ι) := by
  obtain ⟨i⟩ := ‹Nonempty ι›
  rw [normEq_split i]
  apply irreducible_mul_X_add
  · exact X_ne_zero _
  · simp
  · intro h
    rcases Finset.mem_union.mp (vars_sub_subset _ h) with h | h
    · obtain ⟨j, hj, h⟩ := Finset.mem_biUnion.mp (vars_sum_subset _ _ h)
      have hne := (Finset.mem_erase.mp hj).1
      rcases Finset.mem_union.mp (vars_mul _ _ h) with h | h
      · simp [vars_X] at h
      · simp only [vars_X, Finset.mem_singleton, Prod.mk.injEq, and_true] at h
        exact hne h.symm
    · simp [vars_one] at h
  · rw [(X_prime (R := Zw) (i := ((i, false) : ι × Bool))).irreducible.isRelPrime_iff_not_dvd]
    rintro ⟨r, hr⟩
    have h := congrArg (constantCoeff (R := Zw)) hr
    simp at h

theorem normEq_prime [Nonempty ι] : Prime (normEq ι) := normEq_irreducible.prime

variable (ι)
/-- The ring of the amplitudes with `Σ |a_i|² = 1`. -/
abbrev Amp := Poly ι ⧸ Ideal.span {normEq ι}

/-- It is an integral domain. -/
instance Amp.isDomain [Nonempty ι] : IsDomain (Amp ι) := by
  have : (Ideal.span {normEq ι}).IsPrime :=
    (Ideal.span_singleton_prime normEq_prime.ne_zero).mpr normEq_prime
  infer_instance

/-! ## Conjugation -/

variable {ι}

/-- Conjugation of the polynomials: `a_i` and `a_i^*` are exchanged. -/
noncomputable def conjP : Poly ι →+* Poly ι :=
  eval₂Hom (C.comp (starRingEnd Zw)) fun p => X (p.1, !p.2)

@[simp] lemma conjP_X (p : ι × Bool) : conjP (X p : Poly ι) = X (p.1, !p.2) := by simp [conjP]
@[simp] lemma conjP_C (x : Zw) : conjP (C x : Poly ι) = C (star x) := by
  simp [conjP, starRingEnd_apply]

lemma conjP_conjP (x : Poly ι) : conjP (conjP x) = x := by
  have h : (conjP (ι := ι)).comp conjP = RingHom.id _ := by
    apply ringHom_ext <;> intros <;> simp
  exact congrArg (fun f : Poly ι →+* Poly ι => f x) h

lemma conjP_normEq : conjP (normEq ι) = normEq ι := by
  simp only [normEq, map_sub, map_sum, map_mul, conjP_X, map_one, Bool.not_false, Bool.not_true]
  simp only [mul_comm]

/-- Conjugation in `Amp`. -/
noncomputable def conjA : Amp ι →+* Amp ι :=
  Ideal.Quotient.lift _ ((Ideal.Quotient.mk _).comp conjP) fun x hx => by
    obtain ⟨y, rfl⟩ := Ideal.mem_span_singleton'.mp hx
    simp only [RingHom.comp_apply, map_mul, conjP_normEq]
    rw [Ideal.Quotient.eq_zero_iff_mem.mpr (Ideal.mem_span_singleton_self (normEq ι)), mul_zero]

noncomputable instance : StarRing (Amp ι) where
  star := conjA
  star_involutive x := by
    obtain ⟨x, rfl⟩ := Ideal.Quotient.mk_surjective x
    simp [conjA, conjP_conjP]
  star_mul x y := by
    change conjA (x * y) = conjA y * conjA x
    rw [map_mul, mul_comm]
  star_add x y := map_add conjA x y

/-- The amplitude `a_i`. -/
noncomputable def amp (i : ι) : Amp ι := Ideal.Quotient.mk _ (X (i, false))

/-- The equation of the working module. -/
theorem amp_normalized : ∑ i, amp i * star (amp i) = (1 : Amp ι) := by
  have h : (Ideal.Quotient.mk (Ideal.span {normEq ι})) (normEq ι) = 0 :=
    Ideal.Quotient.eq_zero_iff_mem.mpr (Ideal.mem_span_singleton_self _)
  have e : ∀ i : ι, star (amp i) = Ideal.Quotient.mk _ (X (i, true)) := fun i => by
    change conjA _ = _
    simp [conjA, amp]
  have h1 : (Ideal.Quotient.mk (Ideal.span {normEq ι}))
      (∑ i, X (i, false) * X (i, true) - 1) = 0 := h
  rw [map_sub, map_one, map_sum] at h1
  rw [← sub_eq_zero.mp h1]
  exact Finset.sum_congr rfl fun i _ => by rw [e, amp, map_mul]

/-- **Proposition 1 for a state given by its amplitudes.** All the hypotheses on the ring hold for
the amplitudes `a_i` with `Σ |a_i|² = 1`. -/
theorem check_sound_amp [Nonempty ι] {Q C : Type*} [Fintype Q] [DecidableEq Q]
    (P : Prog Q (Amp ι) C) (T : Tool Q (Amp ι)) (c : C) (s : Vec Q (Amp ι))
    (K : Cond Q (Amp ι) C) (h : Check P T c s K) (v : Value (Amp ι)) (hs : ev v s ≠ 0)
    (hK : K.ok v) (x : C × Vec Q ℂ) (hx : Relation.ReflTransGen (Step P v) (c, ev v s) x)
    (hd : P.next x.1 = .done) : K.real v x :=
  check_sound P T c s K h v hs hK x hx hd

end MaQSharp
