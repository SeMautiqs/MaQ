import MaQSharp.Zomega
import MaQSharp.Soundness

/-!
# The gates of the tool are unitary

The matrices of the gates are those of `maqsharp/qsharp-state.maude` (`gX`, `gH`, ...) and
`maqsharp/qsharp-semantics.maude` (`rg`, for the rotations). A gate `g` stands for `M / √2^s`,
where `M` is the matrix of `Z[ω]` of its first four components.

Main results:
* `gates_unitary` and `rotations_unitary`: `M^† M = 2^s I` for all the gates of the tool;
* `ctlM_adjoint` and `ctlM_unitary`: the same for the gate on a qubit of the register, with any
  number of controls, i.e., for `applyU`;
* `gate_inv` and `Inv.comp`: hence, the hypotheses `Prog.inv` and `Prog.invM` of Proposition 1
  hold for the gates and their products, such as `SWAP` and the basis changes of `Measure`.
-/

set_option linter.unusedSectionVars false

namespace MaQSharp
open Zw

/-- `g(m00, m01, m10, m11, s)` in Maude. -/
structure Gate where
  m00 : Zw
  m01 : Zw
  m10 : Zw
  m11 : Zw
  s : ℕ
deriving DecidableEq

namespace Gate

/-- `r2`, i.e., `√2`. -/
def r2 : Zw := ⟨0, 1, 0, -1⟩

/-- `ent`: entry of the matrix. -/
def ent (g : Gate) : Bool → Bool → Zw
  | false, false => g.m00
  | false, true => g.m01
  | true, false => g.m10
  | true, true => g.m11

/-- `scl`: factor of the terms in which some control is `|0⟩`. -/
def scl (g : Gate) : Zw := if g.s = 0 then 1 else r2

/-! ## The gates, as in Maude -/
def gI : Gate := ⟨1, 0, 0, 1, 0⟩
def gX : Gate := ⟨0, 1, 1, 0, 0⟩
def gY : Gate := ⟨0, ⟨0, 0, -1, 0⟩, ⟨0, 0, 1, 0⟩, 0, 0⟩
def gZ : Gate := ⟨1, 0, 0, -1, 0⟩
def gH : Gate := ⟨1, 1, 1, -1, 1⟩
def gS : Gate := ⟨1, 0, 0, ⟨0, 0, 1, 0⟩, 0⟩
def gT : Gate := ⟨1, 0, 0, ⟨0, 1, 0, 0⟩, 0⟩
def gSdg : Gate := ⟨1, 0, 0, ⟨0, 0, -1, 0⟩, 0⟩
def gTdg : Gate := ⟨1, 0, 0, ⟨0, 0, 0, -1⟩, 0⟩

/-- `cs` and `sn`: `√2 cos(mπ/4)` and `√2 sin(mπ/4)`. -/
def cs (m : ℕ) : Zw :=
  if m = 0 then r2 else if m = 1 ∨ m = 7 then 1
  else if m = 2 ∨ m = 6 then 0 else if m = 4 then -r2 else -1
def sn (m : ℕ) : Zw := cs ((m + 6) % 8)

/-- `rg`: rotations by `nπ/4`. `Rz` is `rzEven` for even `n`, and otherwise `r1`, which is equal
to it up to a global phase and is not used with controls. -/
def r1 (n : ℕ) : Gate := ⟨1, 0, 0, om ^ (n % 8), 0⟩
def rzEven (n : ℕ) : Gate := ⟨om ^ ((8 - n / 2 % 8) % 8), 0, 0, om ^ (n / 2 % 8), 0⟩
def rx (n : ℕ) : Gate :=
  ⟨cs (n / 2), ⟨0, 0, -1, 0⟩ * sn (n / 2), ⟨0, 0, -1, 0⟩ * sn (n / 2), cs (n / 2), 1⟩
def ry (n : ℕ) : Gate := ⟨cs (n / 2), -sn (n / 2), sn (n / 2), cs (n / 2), 1⟩

/-! ## Unitarity of the 2 × 2 matrices -/

/-- `M^† M = 2^s I`, and `s` is 0 or 1. -/
def Unitary (g : Gate) : Prop :=
  g.s ≤ 1 ∧
  star g.m00 * g.m00 + star g.m10 * g.m10 = ⟨2 ^ g.s, 0, 0, 0⟩ ∧
  star g.m00 * g.m01 + star g.m10 * g.m11 = 0 ∧
  star g.m01 * g.m00 + star g.m11 * g.m10 = 0 ∧
  star g.m01 * g.m01 + star g.m11 * g.m11 = ⟨2 ^ g.s, 0, 0, 0⟩

instance (g : Gate) : Decidable (Unitary g) := by unfold Unitary; infer_instance

theorem gates_unitary : ∀ g ∈ [gI, gX, gY, gZ, gH, gS, gT, gSdg, gTdg], Unitary g := by decide

/-- The angle `nπ/4` is reduced to `n < 16` by `quarters` in Maude. -/
theorem rotations_unitary : ∀ n < 16, Unitary (r1 n) ∧
    (n % 2 = 0 → Unitary (rzEven n) ∧ Unitary (rx n) ∧ Unitary (ry n)) := by decide

/-- Conjugate transpose. -/
def dag (g : Gate) : Gate := ⟨star g.m00, star g.m10, star g.m01, star g.m11, g.s⟩

end Gate

/-! ## Gates on a register, with controls -/

section
variable {Q : Type*} [Fintype Q] [DecidableEq Q]
variable {R : Type*} [CommRing R] (t : Zw →+* R)
open Gate

/-- `applyU(QS, cs, q, g)`: the matrix `g` on qubit `q` if all the controls `cs` are `|1⟩`, and
the factor `scl g` otherwise. -/
def ctlM (cs : Finset Q) (q : Q) (g : Gate) : Mat Q R := fun b b' =>
  if ∀ c ∈ cs, b c = true then
    if b' = Function.update b q (b' q) then t (g.ent (b q) (b' q)) else 0
  else if b' = b then t g.scl else 0

lemma act_ctlM (cs : Finset Q) (q : Q) (g : Gate) (v : Vec Q R) (b : Q → Bool) :
    act (ctlM t cs q g) v b =
      if ∀ c ∈ cs, b c = true then
        t (g.ent (b q) false) * v (Function.update b q false) +
          t (g.ent (b q) true) * v (Function.update b q true)
      else t g.scl * v b := by
  unfold act ctlM
  by_cases h : ∀ c ∈ cs, b c = true
  · simp only [if_pos h, ite_mul, zero_mul]
    have hne : Function.update b q false ≠ Function.update b q true := fun h1 => by
      have := congrFun h1 q
      simp at this
    rw [← Finset.sum_subset (Finset.subset_univ
      {Function.update b q false, Function.update b q true})]
    · rw [Finset.sum_pair hne]; simp
    · intro b' _ hb'
      rw [if_neg]
      intro h1
      apply hb'
      rw [h1]
      cases b' q <;> simp
  · simp [if_neg h, ite_mul]

/-- The matrix of the conjugate transpose of the gate is the conjugate transpose of its matrix. -/
theorem ctlM_adjoint [StarRing R] (ht : ∀ x, t (star x) = star (t x)) {cs : Finset Q} {q : Q}
    (hq : q ∉ cs) (g : Gate) (b b' : Q → Bool) :
    ctlM t cs q g.dag b b' = star (ctlM t cs q g b' b) := by
  have e : (b' = Function.update b q (b' q)) ↔ (b = Function.update b' q (b q)) := by
    constructor <;> intro h
    · conv_rhs => rw [h]
      simp
    · conv_rhs => rw [h]
      simp
  have hc : b' = Function.update b q (b' q) →
      ((∀ c ∈ cs, b c = true) ↔ (∀ c ∈ cs, b' c = true)) := fun h => by
    refine forall₂_congr fun c hcs => ?_
    have hne : c ≠ q := fun h1 => hq (h1 ▸ hcs)
    rw [h, Function.update_of_ne hne]
  have hs : star g.scl = g.scl := by unfold scl; split_ifs <;> decide
  have hd : g.dag.scl = g.scl := rfl
  have he : ∀ i j, g.dag.ent i j = star (g.ent j i) := by intro i j; cases i <;> cases j <;> rfl
  unfold ctlM
  by_cases h : b' = Function.update b q (b' q)
  · have h2 := e.mp h
    by_cases h1 : ∀ c ∈ cs, b c = true
    · rw [if_pos h1, if_pos h, if_pos ((hc h).mp h1), if_pos h2, he, ht]
    · rw [if_neg h1, if_neg fun h3 => h1 ((hc h).mpr h3), hd]
      by_cases h4 : b' = b
      · rw [if_pos h4, if_pos h4.symm, ← ht, hs]
      · rw [if_neg h4, if_neg fun h5 => h4 h5.symm, star_zero]
  · have h2 := fun h3 => h (e.mpr h3)
    have h4 : ¬ b' = b := fun h5 => h (by rw [h5]; simp)
    have h5 : ¬ b = b' := fun h6 => h4 h6.symm
    simp [if_neg h, if_neg h2, if_neg h4, if_neg h5]

/-- `M^† M = 2^s I` for a gate of the tool on a register, with any number of controls. -/
theorem ctlM_unitary {cs : Finset Q} {q : Q} (hq : q ∉ cs) {g : Gate} (hg : g.Unitary)
    (v : Vec Q R) : act (ctlM t cs q g.dag) (act (ctlM t cs q g) v) = ((2 ^ g.s : ℕ) : R) • v := by
  obtain ⟨hs, h1, h2, h3, h4⟩ := hg
  have hn : t ⟨2 ^ g.s, 0, 0, 0⟩ = ((2 ^ g.s : ℕ) : R) := by
    rw [← map_natCast t]
    congr 1
    interval_cases g.s <;> decide
  funext b
  have hc : ∀ i, (∀ c ∈ cs, Function.update b q i c = true) ↔ ∀ c ∈ cs, b c = true := fun i =>
    forall₂_congr fun c hcs => by
      have hne : c ≠ q := fun h => hq (h ▸ hcs)
      rw [Function.update_of_ne hne]
  rw [act_ctlM]
  simp only [act_ctlM, hc, Function.update_self, Function.update_idem, Pi.smul_apply, smul_eq_mul]
  by_cases h : ∀ c ∈ cs, b c = true
  · simp only [if_pos h]
    have k1 := congrArg t h1
    have k2 := congrArg t h2
    have k3 := congrArg t h3
    have k4 := congrArg t h4
    simp only [map_add, map_mul, map_zero, hn] at k1 k2 k3 k4
    cases hb : b q with
    | false =>
      have e : Function.update b q false = b := by rw [← hb, Function.update_eq_self]
      simp only [e, ent, dag]
      linear_combination v b * k1 + v (Function.update b q true) * k2
    | true =>
      have e : Function.update b q true = b := by rw [← hb, Function.update_eq_self]
      simp only [e, ent, dag]
      linear_combination v (Function.update b q false) * k3 + v b * k4
  · simp only [if_neg h]
    have hd : g.dag.scl = g.scl := rfl
    rw [hd, ← mul_assoc, ← map_mul, ← hn]
    congr 2
    unfold scl
    interval_cases g.s <;> decide

/-- The gates of the tool satisfy the hypotheses on gates of Proposition 1. -/
theorem gate_inv {cs : Finset Q} {q : Q} (hq : q ∉ cs) {g : Gate} (hg : g.Unitary) :
    Inv (ctlM t cs q g) :=
  ⟨_, 2 ^ g.s, by positivity, ctlM_unitary t hq hg⟩

/-- Product of matrices. -/
def mulM (N M : Mat Q R) : Mat Q R := fun b b' => ∑ c, N b c * M c b'

lemma act_mulM (N M : Mat Q R) (v : Vec Q R) : act (mulM N M) v = act N (act M v) := by
  funext b
  simp only [act, mulM, Finset.sum_mul, Finset.mul_sum]
  rw [Finset.sum_comm]
  exact Finset.sum_congr rfl fun _ _ => Finset.sum_congr rfl fun _ _ => by ring

/-- Products of gates also satisfy them. -/
theorem Inv.comp [StarRing R] {N M : Mat Q R} (hN : Inv N) (hM : Inv M) : Inv (mulM N M) := by
  obtain ⟨N', n, hn, h1⟩ := hN
  obtain ⟨M', m, hm, h2⟩ := hM
  refine ⟨mulM M' N', n * m, mul_ne_zero hn hm, fun s => ?_⟩
  rw [act_mulM, act_mulM, h1, act_smul, h2, smul_smul, Nat.cast_mul]

/-- The identity, for a measurement without rotations. -/
theorem inv_id : Inv (fun b b' => if b = b' then 1 else 0 : Mat Q R) := by
  have h : ∀ s : Vec Q R, act (fun b b' => if b = b' then 1 else 0) s = s := fun s => by
    funext b; simp [act]
  exact ⟨_, 1, one_ne_zero, fun s => by rw [h, h, Nat.cast_one, one_smul]⟩

end
end MaQSharp
