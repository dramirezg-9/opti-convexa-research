import NpmleLean.Tanda3

/-!
# Tanda 4

* K1 (`prop:crecimiento`): `dual_growth`, global quadratic growth of the dual objective.
* K2 (`prop:kant`, Lipschitz bound of the Hessian): `Zsp`, `ellZ`, `H3_diag_le`, `banach_trilinear`,
  `norm_H3_le`, `kant_hessian_lipschitz`, `kant_hessian_lipschitz_apply`, `kant_gradient_lipschitz`,
  `kant_hessian_upper`, `strict_local_max`. Constant `kantM`, as in the tex (Banach's theorem
  for symmetric trilinear forms, `banach_trilinear`).
* K3 (`prop:kant`, conditional): `KantorovichThm` (a `Prop`, used only as a hypothesis),
  `kant_criterion`, `kantSeq_bounds`, `kant_criterion_rate`.
* K4 (`obs:transicion`, `n = 2`): `Gk_two_one_nonempty` (data `(-1/2, 1/2)`),
  `Gk_two_two_nonempty` (data `(-2, 2)`), `not_cover_two`.
* K5 (`lema:ceros`, general degree, distinct zeros only): `pexp_card_le`.
-/

open Finset Filter Topology MeasureTheory
open scoped ContDiff

noncomputable section

set_option linter.unusedSectionVars false
-- needed to synthesize norms on spaces of trilinear maps `Zsp →L Zsp →L Zsp →L ℝ`
set_option maxSynthPendingDepth 3

namespace Npmle

namespace Tanda4

/-! ### K1: `prop:crecimiento` -/

section Growth

variable {n m : ℕ}

/-- The constant `c = max_{i ≤ n} 1 / max_{j ≤ m} A_ij` of `prop:crecimiento`. -/
def cGrowth (hn : 0 < n) (hm : 0 < m) (A : Fin n → Fin m → ℝ) : ℝ :=
  univ.sup' ⟨⟨0, hn⟩, mem_univ _⟩ fun i => 1 / univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)

/-- One coordinate of the growth bound: for `0 < x, a ≤ c`,
`-(1/n) log(n x) ≥ -(1/n) log(n a) - (x - a)/(n a) + (x - a)²/(2 n c²)`. -/
lemma coord_growth (hn : 0 < n) {c x a : ℝ} (hc : 0 < c) (hx : 0 < x) (hxc : x ≤ c)
    (ha : 0 < a) (hac : a ≤ c) :
    -(1 / n * Real.log (n * a)) - (x - a) / (n * a) + (x - a) ^ 2 / (2 * n * c ^ 2)
      ≤ -(1 / n * Real.log (n * x)) := by
  have hn0 : (0 : ℝ) < n := by exact_mod_cast hn
  set γ : ℝ := 1 / (n * c ^ 2)
  have hconv := convexOn_coord hn (M := 1 / c) (γ := γ) (by positivity)
    (by simp only [γ]; field_simp; rfl)
  rw [one_div_one_div] at hconv
  set g : ℝ → ℝ := fun t => -(1 / n * Real.log (n * t)) - γ / 2 * t ^ 2
  have hd : HasDerivAt g (-(1 / n / a) - γ * a) a := by
    have h1 : HasDerivAt (fun t : ℝ => (n : ℝ) * t) n a := by
      simpa using (hasDerivAt_id a).const_mul (n : ℝ)
    have := ((h1.log (by positivity)).const_mul (1 / n : ℝ)).neg.sub
      (((hasDerivAt_id a).pow 2).const_mul (γ / 2))
    convert this using 1
    · funext t; simp only [g, Pi.sub_apply, Pi.neg_apply, id, Pi.pow_apply]
    · simp; field_simp
  have hS : ∀ t, 0 < t → t ≤ c → t ∈ Set.Ioc 0 c := fun t h1 h2 => ⟨h1, h2⟩
  -- tangent line inequality `g x ≥ g a + g'(a) (x - a)`
  have tang : g a + (-(1 / n / a) - γ * a) * (x - a) ≤ g x := by
    rcases lt_trichotomy a x with hax | hax | hax
    · have := hconv.le_slope_of_hasDerivAt (hS a ha hac) (hS x hx hxc) hax hd
      rw [slope_def_field, le_div_iff₀ (by linarith)] at this
      linarith
    · subst hax; simp
    · have := hconv.slope_le_of_hasDerivAt (hS x hx hxc) (hS a ha hac) hax hd
      rw [slope_def_field, div_le_iff₀ (by linarith)] at this
      linarith
  simp only [g, γ] at tang
  have e : (x - a) / (n * a) = 1 / n / a * (x - a) := by field_simp
  have e2 : (x - a) ^ 2 / (2 * n * c ^ 2) = 1 / (n * c ^ 2) / 2 * (x - a) ^ 2 := by
    field_simp
  rw [e, e2]
  nlinarith [tang]

/-- K1 (`prop:crecimiento`, global dual quadratic growth). Let `n, m > 0`, `A > 0`, `ν̂` optimal
in the dual (D) of `prop:dual` (`DualOpt`: `ν̂ > 0`, `Aᵀν̂ ≤ 1`, and `ν̂` maximizes
`dualVal ν = (1/n) ∑ log(n ν_i)` over the feasible set), and `c = max_i 1/max_j A_ij`.
Then for every dual-feasible `ν`:
`(1/n) ∑ log(n ν̂_i) - (1/n) ∑ log(n ν_i) ≥ ‖ν - ν̂‖₂² / (2 n c²)`. -/
theorem dual_growth (hn : 0 < n) (hm : 0 < m) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {νh : Fin n → ℝ} (hopt : DualOpt A νh) {ν : Fin n → ℝ} (hν : DualFeas A ν) :
    (∑ i, (ν i - νh i) ^ 2) / (2 * n * cGrowth hn hm A ^ 2) ≤ dualVal νh - dualVal ν := by
  have hn0 : (0 : ℝ) < n := by exact_mod_cast hn
  set c := cGrowth hn hm A
  have hbox : ∀ ν', DualFeas A ν' → ∀ i, 0 < ν' i ∧ ν' i ≤ c := fun ν' h i => by
    refine ⟨h.1 i, ((dualFeas_box hm hA h).2.1 i).2.trans ?_⟩
    exact le_sup' (fun i => 1 / univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)) (mem_univ i)
  have hc : 0 < c := (hν.1 ⟨0, hn⟩).trans_le (hbox ν hν ⟨0, hn⟩).2
  -- the growth inequality at the point `ν* = 1/(n P(ŵ))` built from a primal optimum
  obtain ⟨w, hw, hmax, hstar, -, -⟩ := dual_attained hn hm hA
  set νs : Fin n → ℝ := fun i => 1 / (n * P A w i)
  have grow : ∀ ν', DualFeas A ν' →
      (∑ i, (ν' i - νs i) ^ 2) / (2 * n * c ^ 2) ≤ dualVal νs - dualVal ν' := by
    intro ν' hν'
    have hP : ∀ i, 0 < P A w i := P_pos hA hw
    have key : ∀ i, -(1 / n * Real.log (n * νs i)) - (ν' i - νs i) * P A w i
        + (ν' i - νs i) ^ 2 / (2 * n * c ^ 2) ≤ -(1 / n * Real.log (n * ν' i)) := fun i => by
      have h := coord_growth hn hc (hbox ν' hν' i).1 (hbox ν' hν' i).2 (hbox νs hstar.1 i).1
        (hbox νs hstar.1 i).2
      have e : (ν' i - νs i) / (n * νs i) = (ν' i - νs i) * P A w i := by
        simp only [νs]; have := hP i; field_simp
      rwa [e] at h
    have hsum := sum_le_sum fun i (_ : i ∈ univ) => key i
    -- first-order term: `∑ (ν'_i - ν*_i) P_i = ∑_j w_j (Aᵀν')_j - 1 ≤ 0`
    have hlin : ∑ i, (ν' i - νs i) * P A w i ≤ 0 := by
      have h1 : ∑ i, ν' i * P A w i ≤ 1 :=
        calc ∑ i, ν' i * P A w i = ∑ j, w j * ∑ i, A i j * ν' i := by
              simp only [P, mul_sum]
              rw [sum_comm]
              exact sum_congr rfl fun j _ => sum_congr rfl fun i _ => by ring
          _ ≤ ∑ j, w j * 1 := sum_le_sum fun j _ =>
              mul_le_mul_of_nonneg_left (hν'.2 j) (hw.1 j)
          _ = 1 := by simp [hw.2]
      have h2 : ∑ i, νs i * P A w i = 1 := by
        simp only [νs]
        rw [show ∑ i, 1 / (n * P A w i) * P A w i = ∑ _i : Fin n, 1 / (n : ℝ) from
          sum_congr rfl fun i _ => by have := hP i; field_simp]
        simp; field_simp
      simp only [sub_mul, sum_sub_distrib]
      linarith
    simp only [sum_add_distrib, sum_sub_distrib, sum_neg_distrib] at hsum
    rw [← sum_div] at hsum
    simp only [dualVal]
    have e1 : 1 / (n : ℝ) * ∑ i, Real.log (n * νs i) = ∑ i, 1 / n * Real.log (n * νs i) := by
      rw [mul_sum]
    have e2 : 1 / (n : ℝ) * ∑ i, Real.log (n * ν' i) = ∑ i, 1 / n * Real.log (n * ν' i) := by
      rw [mul_sum]
    rw [e1, e2]
    linarith
  -- every dual optimum equals `ν*`
  have heq : νh = νs := by
    have h1 := grow νh hopt.1
    have h2 := hstar.2 νh hopt.1
    have h3 := hopt.2 νs hstar.1
    have hpos : 0 < 2 * n * c ^ 2 := by positivity
    have hz : ∑ i, (νh i - νs i) ^ 2 = 0 := by
      have := (div_le_iff₀ hpos).1 (h1.trans (by linarith : dualVal νs - dualVal νh ≤ 0))
      exact le_antisymm (by linarith) (sum_nonneg fun i _ => sq_nonneg _)
    funext i
    have := (sum_eq_zero_iff_of_nonneg fun i _ => sq_nonneg (νh i - νs i)).1 hz i (mem_univ i)
    exact sub_eq_zero.1 (pow_eq_zero_iff two_ne_zero |>.1 this)
  rw [heq]
  exact grow ν hν

end Growth

/-! ### K2: Lipschitz bound for the Hessian of `ℓ̃` (`prop:kant`) -/

section Hessian

open Meas

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E] {n k : ℕ}

/-- The space of `z = (s, y) ∈ ℝᵏ × Eᵏ` with the Euclidean norm `‖z‖² = ∑_j (s_j² + ‖y_j‖²)`. -/
abbrev Zsp (k : ℕ) (E : Type*) [NormedAddCommGroup E] [InnerProductSpace ℝ E] :=
  WithLp 2 (EuclideanSpace ℝ (Fin k) × PiLp 2 (fun _ : Fin k => E))

/-- `ℓ̃(s, y)` (`ellTilde`, `sec:kant`) as a function of `z = (s, y) ∈ Zsp`. -/
def ellZ (x : Fin n → E) (z : Zsp k E) : ℝ := ellTilde x (fun j => z.fst j) (fun j => z.snd j)

example (z v : Zsp k E) (t : ℝ) (j : Fin k) : (z + t • v).fst j = z.fst j + t * v.fst j := rfl
example (z v : Zsp k E) (t : ℝ) (j : Fin k) : (z + t • v).snd j = z.snd j + t • v.snd j := rfl

lemma norm_sq_Z (z : Zsp k E) : ‖z‖ ^ 2 = ∑ j, (z.fst j ^ 2 + ‖z.snd j‖ ^ 2) := by
  rw [WithLp.prod_norm_sq_eq_of_L2, EuclideanSpace.norm_sq_eq, PiLp.norm_sq_eq_of_L2,
    ← sum_add_distrib]
  simp [Real.norm_eq_abs, sq_abs]

def sL (j : Fin k) : Zsp k E →L[ℝ] ℝ :=
  LinearMap.toContinuousLinearMap
    { toFun := fun z => z.fst j, map_add' := fun _ _ => rfl, map_smul' := fun _ _ => rfl }
def yL (j : Fin k) : Zsp k E →L[ℝ] E :=
  LinearMap.toContinuousLinearMap
    { toFun := fun z => z.snd j, map_add' := fun _ _ => rfl, map_smul' := fun _ _ => rfl }

lemma ellZ_eq (x : Fin n → E) : ellZ (k := k) x = fun z =>
    (1 / n) * ∑ i, Real.log (∑ j, Real.exp (sL j z) * φ (x i - yL j z)) - ∑ j, Real.exp (sL j z) := rfl

theorem contDiff_ellZ (hk : 0 < k) (x : Fin n → E) : ContDiff ℝ ∞ (ellZ (k := k) x) := by
  rw [ellZ_eq]
  have hs : ∀ j : Fin k, ContDiff ℝ ∞ fun z : Zsp k E => Real.exp (sL j z) := fun j =>
    Real.contDiff_exp.comp (sL (E := E) j).contDiff
  have hφ : ∀ (i : Fin n) (j : Fin k), ContDiff ℝ ∞ fun z : Zsp k E => φ (x i - yL j z) :=
    fun i j => (contDiff_φ (E := E)).comp (contDiff_const.sub (yL (E := E) j).contDiff)
  have hin : ∀ i, ContDiff ℝ ∞ fun z : Zsp k E => ∑ j, Real.exp (sL j z) * φ (x i - yL j z) :=
    fun i => ContDiff.sum fun j _ => (hs j).mul (hφ i j)
  refine (contDiff_const.mul (ContDiff.sum fun i _ => (hin i).log fun z => ?_)).sub
    (ContDiff.sum fun j _ => hs j)
  exact (sum_pos (fun j _ => mul_pos (Real.exp_pos _) (φ_pos _)) ⟨⟨0, hk⟩, mem_univ _⟩).ne'

/-- `z₀ = (s₀, y₀)` as a point of `Zsp`. -/
def mkZ (s : Fin k → ℝ) (y : Fin k → E) : Zsp k E := WithLp.toLp 2 (WithLp.toLp 2 s, WithLp.toLp 2 y)

lemma mem_closedBall_iff (z : Zsp k E) (s₀ : Fin k → ℝ) (y₀ : Fin k → E) {r : ℝ} (hr : 0 ≤ r) :
    z ∈ Metric.closedBall (mkZ s₀ y₀) r ↔
      ∑ j, ((z.fst j - s₀ j) ^ 2 + ‖z.snd j - y₀ j‖ ^ 2) ≤ r ^ 2 := by
  rw [Metric.mem_closedBall, dist_eq_norm, ← sq_le_sq₀ (norm_nonneg _) hr, norm_sq_Z]
  rfl

/-- First, second and third Fréchet derivatives of `ℓ̃` on `Zsp`. -/
def H1 (x : Fin n → E) : Zsp k E → Zsp k E →L[ℝ] ℝ := fderiv ℝ (ellZ x)
def H2 (x : Fin n → E) : Zsp k E → Zsp k E →L[ℝ] Zsp k E →L[ℝ] ℝ := fderiv ℝ (H1 x)
def H3 (x : Fin n → E) : Zsp k E → Zsp k E →L[ℝ] Zsp k E →L[ℝ] Zsp k E →L[ℝ] ℝ :=
  fderiv ℝ (H2 x)

lemma top_add_one : (∞ : WithTop ℕ∞) + 1 ≤ ∞ := by simp

lemma contDiff_H1 (hk : 0 < k) (x : Fin n → E) : ContDiff ℝ ∞ (H1 (k := k) x) :=
  (contDiff_ellZ hk x).fderiv_right top_add_one
lemma contDiff_H2 (hk : 0 < k) (x : Fin n → E) : ContDiff ℝ ∞ (H2 (k := k) x) :=
  (contDiff_H1 hk x).fderiv_right top_add_one

lemma hasFDerivAt_ellZ (hk : 0 < k) (x : Fin n → E) (z : Zsp k E) :
    HasFDerivAt (ellZ x) (H1 x z) z :=
  ((contDiff_ellZ hk x).differentiable (by simp) z).hasFDerivAt
lemma hasFDerivAt_H1 (hk : 0 < k) (x : Fin n → E) (z : Zsp k E) :
    HasFDerivAt (H1 x) (H2 x z) z :=
  ((contDiff_H1 hk x).differentiable (by simp) z).hasFDerivAt
lemma hasFDerivAt_H2 (hk : 0 < k) (x : Fin n → E) (z : Zsp k E) :
    HasFDerivAt (H2 x) (H3 x z) z :=
  ((contDiff_H2 hk x).differentiable (by simp) z).hasFDerivAt

/-- Derivative along a line. -/
lemma hasDerivAt_line {G : Type*} [NormedAddCommGroup G] [NormedSpace ℝ G] {g : Zsp k E → G}
    {g' : Zsp k E → Zsp k E →L[ℝ] G} (h : ∀ z, HasFDerivAt g (g' z) z) (z v : Zsp k E) (t : ℝ) :
    HasDerivAt (fun t => g (z + t • v)) (g' (z + t • v) v) t := by
  have hl : HasDerivAt (fun t : ℝ => z + t • v) v t := by
    simpa using ((hasDerivAt_id t).smul_const v).const_add z
  exact (h (z + t • v)).comp_hasDerivAt t hl

/-- Evaluation at a fixed vector. -/
lemma hasFDerivAt_eval {G : Type*} [NormedAddCommGroup G] [NormedSpace ℝ G]
    {g : Zsp k E → Zsp k E →L[ℝ] G} {g' : Zsp k E →L[ℝ] Zsp k E →L[ℝ] G} {z : Zsp k E}
    (h : HasFDerivAt g g' z) (v : Zsp k E) :
    HasFDerivAt (fun z => g z v) ((ContinuousLinearMap.apply ℝ G v).comp g') z :=
  (ContinuousLinearMap.apply ℝ G v).hasFDerivAt.comp z h

lemma line_eq (x : Fin n → E) (z v : Zsp k E) :
    (fun t : ℝ => ellZ x (z + t • v)) = fun t : ℝ => ellTilde x ((fun j => z.fst j) + t • fun j => v.fst j)
      ((fun j => z.snd j) + t • fun j => v.snd j) := rfl

/-- Diagonal bound: on `B̄(z₀, 2η)`, `|D³ℓ̃(z)[v,v,v]| ≤ kantM ‖v‖³`. -/
theorem H3_diag_le (hk : 0 < k) (x : Fin n → E) (s₀ : Fin k → ℝ) (y₀ : Fin k → E)
    {η L₀ pmax₀ : ℝ} (hη : 0 ≤ η) (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀)
    (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀) {z : Zsp k E}
    (hz : z ∈ Metric.closedBall (mkZ s₀ y₀) (2 * η)) (v : Zsp k E) :
    |H3 x z v v v| ≤ Kant.kantM L₀ η pmax₀ * ‖v‖ ^ 3 := by
  rcases eq_or_ne v 0 with hv0 | hv0
  · subst hv0; simp
  set u : Zsp k E := ‖v‖⁻¹ • v
  have hvn : 0 < ‖v‖ := norm_pos_iff.2 hv0
  have hu : ∑ j, ((fun j => u.fst j) j ^ 2 + ‖(fun j => u.snd j) j‖ ^ 2) = 1 := by
    rw [← norm_sq_Z, norm_smul, norm_inv, norm_norm, inv_mul_cancel₀ hvn.ne', one_pow]
  have hz' := (mem_closedBall_iff z s₀ y₀ (by positivity)).1 hz
  obtain ⟨-, -, f1, f2, c, h1, h2, h3, hc⟩ := Kant.kant_third_bound x s₀ y₀ hη hL₀ hp₀
    (fun j => z.fst j) (fun j => u.fst j) (fun j => z.snd j) (fun j => u.snd j) hz' hu
  rw [← line_eq] at h1
  have g1 : ∀ t, HasDerivAt (fun t => ellZ x (z + t • u)) (H1 x (z + t • u) u) t :=
    hasDerivAt_line (hasFDerivAt_ellZ hk x) z u
  have g2 : ∀ t, HasDerivAt (fun t => H1 x (z + t • u) u) (H2 x (z + t • u) u u) t :=
    hasDerivAt_line (fun z => hasFDerivAt_eval (hasFDerivAt_H1 hk x z) u) z u
  have g3 : HasDerivAt (fun t : ℝ => H2 x (z + t • u) u u) (H3 x z u u u) 0 := by
    have := hasDerivAt_line (fun z => hasFDerivAt_eval
      (hasFDerivAt_eval (hasFDerivAt_H2 hk x z) u) u) z u 0
    simpa using this
  have e1 : f1 = fun t => H1 x (z + t • u) u := funext fun t => (h1 t).unique (g1 t)
  subst e1
  have e2 : f2 = fun t => H2 x (z + t • u) u u := funext fun t => (h2 t).unique (g2 t)
  subst e2
  have e3 : c = H3 x z u u u := h3.unique g3
  subst e3
  have hvu : v = ‖v‖ • u := by simp [u, smul_smul, mul_inv_cancel₀ hvn.ne']
  have key : H3 x z v v v = ‖v‖ ^ 3 * H3 x z u u u := by
    conv_lhs => rw [hvu]
    simp only [map_smul, FunLike.coe_smul, Pi.smul_apply, smul_eq_mul]
    ring
  rw [key, abs_mul, abs_of_pos (by positivity), mul_comm]
  exact mul_le_mul_of_nonneg_right hc (by positivity)

/-- Symmetry of the second derivative. -/
lemma H2_symm (hk : 0 < k) (x : Fin n → E) (z u v : Zsp k E) : H2 x z u v = H2 x z v u :=
  second_derivative_symmetric (fun y => hasFDerivAt_ellZ hk x y) (hasFDerivAt_H1 hk x z) u v

/-- `D³ℓ̃(z)` is symmetric in its last two arguments. -/
lemma H3_symm23 (hk : 0 < k) (x : Fin n → E) (z w u v : Zsp k E) :
    H3 x z w u v = H3 x z w v u := by
  have h1 := hasFDerivAt_eval (hasFDerivAt_eval (hasFDerivAt_H2 hk x z) u) v
  have h2 := hasFDerivAt_eval (hasFDerivAt_eval (hasFDerivAt_H2 hk x z) v) u
  have e : (fun y => H2 x y u v) = fun y => H2 x y v u := funext fun y => H2_symm hk x y u v
  rw [e] at h1
  have := congrArg (fun L => L w) (h1.unique h2)
  simpa using this

/-- `D³ℓ̃(z)` is symmetric in its first two arguments. -/
lemma H3_symm12 (hk : 0 < k) (x : Fin n → E) (z w u v : Zsp k E) :
    H3 x z w u v = H3 x z u w v := by
  have hf : ∀ y, HasFDerivAt (fun y => H1 x y v)
      ((ContinuousLinearMap.apply ℝ ℝ v).comp (H2 x y)) y :=
    fun y => hasFDerivAt_eval (hasFDerivAt_H1 hk x y) v
  have hf' : HasFDerivAt (fun y => (ContinuousLinearMap.apply ℝ ℝ v).comp (H2 x y))
      ((ContinuousLinearMap.compL ℝ (Zsp k E) (Zsp k E →L[ℝ] ℝ) ℝ
        (ContinuousLinearMap.apply ℝ ℝ v)).comp (H3 x z)) z :=
    (ContinuousLinearMap.compL ℝ (Zsp k E) (Zsp k E →L[ℝ] ℝ) ℝ
      (ContinuousLinearMap.apply ℝ ℝ v)).hasFDerivAt.comp z (hasFDerivAt_H2 hk x z)
  have := second_derivative_symmetric hf hf' w u
  simpa using this

/-- Cube roots on the unit circle: if `c² + s² = 1` and `K ∈ ℝ`, there is `(a, b)` with
`a² + b² = 1`, `(a + ib)³ = c + is` and `K b ≥ 0`. -/
lemma exists_cube_root (c s K : ℝ) (hcs : c ^ 2 + s ^ 2 = 1) :
    ∃ a b : ℝ, a ^ 2 + b ^ 2 = 1 ∧ a ^ 3 - 3 * a * b ^ 2 = c ∧ 3 * a ^ 2 * b - b ^ 3 = s ∧
      0 ≤ K * b := by
  obtain ⟨z, hz⟩ := IsAlgClosed.exists_pow_nat_eq (⟨c, s⟩ : ℂ) (by norm_num : 0 < 3)
  set om : ℂ := ⟨-1 / 2, Real.sqrt 3 / 2⟩
  have h3 : Real.sqrt 3 ^ 2 = 3 := Real.sq_sqrt (by norm_num)
  have hom3 : om ^ 3 = 1 := by
    apply Complex.ext
    · simp [om, pow_succ, Complex.mul_re]; linear_combination (3 / 8) * h3
    · simp [om, pow_succ, Complex.mul_im]
      linear_combination (-(Real.sqrt 3) / 8) * h3
  have hsum : 1 + om + om ^ 2 = 0 := by
    apply Complex.ext
    · simp [om, pow_succ, Complex.mul_re]; linear_combination (-1 / 4) * h3
    · simp [om, pow_succ, Complex.mul_im]; ring
  -- the three roots `z, zom, zom²`
  have hroot : ∀ ζ : ℂ, ζ ^ 3 = ⟨c, s⟩ → ζ.re ^ 2 + ζ.im ^ 2 = 1 ∧
      ζ.re ^ 3 - 3 * ζ.re * ζ.im ^ 2 = c ∧ 3 * ζ.re ^ 2 * ζ.im - ζ.im ^ 3 = s := by
    intro ζ hζ
    have hre : (ζ ^ 3).re = ζ.re ^ 3 - 3 * ζ.re * ζ.im ^ 2 := by
      simp [pow_succ, Complex.mul_re, Complex.mul_im]; ring
    have him : (ζ ^ 3).im = 3 * ζ.re ^ 2 * ζ.im - ζ.im ^ 3 := by
      simp [pow_succ, Complex.mul_re, Complex.mul_im]; ring
    rw [hζ] at hre him
    refine ⟨?_, hre.symm, him.symm⟩
    -- `|ζ|⁶ = c² + s² = 1`
    set r := ζ.re ^ 2 + ζ.im ^ 2
    have hr0 : 0 ≤ r := by positivity
    have : r ^ 3 = 1 := by
      have e : r ^ 3 = (ζ.re ^ 3 - 3 * ζ.re * ζ.im ^ 2) ^ 2 + (3 * ζ.re ^ 2 * ζ.im - ζ.im ^ 3) ^ 2 := by
        simp only [r]; ring
      rw [e, ← hre, ← him]; exact hcs
    exact (pow_eq_one_iff_of_nonneg hr0 (by norm_num)).1 this
  have hz1 : (z * om) ^ 3 = ⟨c, s⟩ := by rw [mul_pow, hom3, mul_one, hz]
  have hz2 : (z * om ^ 2) ^ 3 = ⟨c, s⟩ := by
    rw [mul_pow, ← pow_mul, show 2 * 3 = 3 * 2 by rfl, pow_mul, hom3, one_pow, mul_one, hz]
  have him_sum : z.im + (z * om).im + (z * om ^ 2).im = 0 := by
    have := congrArg Complex.im (congrArg (fun t => z * t) hsum)
    simp only [mul_add, mul_one, Complex.add_im, mul_zero, Complex.zero_im] at this
    linarith
  by_cases h0 : 0 ≤ K * z.im
  · obtain ⟨h1, h2, h3⟩ := hroot z hz; exact ⟨_, _, h1, h2, h3, h0⟩
  by_cases h1 : 0 ≤ K * (z * om).im
  · obtain ⟨a1, a2, a3⟩ := hroot _ hz1; exact ⟨_, _, a1, a2, a3, h1⟩
  · refine ⟨_, _, (hroot _ hz2).1, (hroot _ hz2).2.1, (hroot _ hz2).2.2, ?_⟩
    have : K * z.im + K * (z * om).im + K * (z * om ^ 2).im = 0 := by
      rw [← mul_add, ← mul_add, him_sum, mul_zero]
    push Not at h0 h1
    linarith

/-- If `∀ t, t a ≤ C t²` with `C ≥ 0`, then `a = 0`. -/
lemma eq_zero_of_lin_le_quad {a C : ℝ} (hC : 0 ≤ C) (h : ∀ t : ℝ, t * a ≤ C * t ^ 2) : a = 0 := by
  have h1 := h (a / (2 * (C + 1)))
  have hC1 : 0 < C + 1 := by linarith
  rw [div_mul_eq_mul_div, div_pow, mul_div_assoc', div_le_div_iff₀ (by positivity) (by positivity)]
    at h1
  have : (C + 2) * a ^ 2 * (2 * (C + 1)) ≤ 0 := by nlinarith
  have : a ^ 2 ≤ 0 := by
    by_contra hc; push Not at hc
    have : 0 < (C + 2) * a ^ 2 * (2 * (C + 1)) := by positivity
    linarith
  exact pow_eq_zero_iff (n := 2) (by norm_num) |>.1 (le_antisymm this (sq_nonneg a))

/-- Unit-vector criterion for the operator norm of a trilinear form. -/
lemma opNorm3_le_of_unit {V : Type*} [NormedAddCommGroup V] [InnerProductSpace ℝ V]
    (T : V →L[ℝ] V →L[ℝ] V →L[ℝ] ℝ) {K : ℝ} (hK : 0 ≤ K)
    (unit : ∀ u v w : V, ‖u‖ = 1 → ‖v‖ = 1 → ‖w‖ = 1 → |T u v w| ≤ K) : ‖T‖ ≤ K := by
  have gen : ∀ u v w : V, |T u v w| ≤ K * ‖u‖ * ‖v‖ * ‖w‖ := by
    intro u v w
    rcases eq_or_ne u 0 with hu | hu
    · subst hu; simp
    rcases eq_or_ne v 0 with hv | hv
    · subst hv; simp
    rcases eq_or_ne w 0 with hw | hw
    · subst hw; simp
    have hu' := norm_pos_iff.2 hu; have hv' := norm_pos_iff.2 hv; have hw' := norm_pos_iff.2 hw
    have nrm : ∀ a : V, 0 < ‖a‖ → ‖‖a‖⁻¹ • a‖ = 1 := fun a ha => by
      rw [norm_smul, norm_inv, norm_norm, inv_mul_cancel₀ ha.ne']
    have h := unit _ _ _ (nrm u hu') (nrm v hv') (nrm w hw')
    have e : T (‖u‖⁻¹ • u) (‖v‖⁻¹ • v) (‖w‖⁻¹ • w) = (‖u‖ * ‖v‖ * ‖w‖)⁻¹ * T u v w := by
      simp only [map_smul, FunLike.coe_smul, Pi.smul_apply, smul_eq_mul]
      rw [mul_inv, mul_inv]; ring
    rw [e, abs_mul, abs_of_pos (by positivity), inv_mul_le_iff₀ (by positivity)] at h
    linarith
  refine ContinuousLinearMap.opNorm_le_bound _ hK fun u => ?_
  refine ContinuousLinearMap.opNorm_le_bound₂ _ (by positivity) fun v w => ?_
  rw [Real.norm_eq_abs]
  exact gen u v w

/-- Banach's theorem for symmetric trilinear forms on a finite-dimensional real inner product
space: if `|T(x,x,x)| ≤ M ‖x‖³` for all `x`, then `‖T‖ ≤ M`. -/
theorem banach_trilinear {V : Type*} [NormedAddCommGroup V] [InnerProductSpace ℝ V]
    [FiniteDimensional ℝ V] (T : V →L[ℝ] V →L[ℝ] V →L[ℝ] ℝ)
    (h12 : ∀ a b c, T a b c = T b a c) (h23 : ∀ a b c, T a b c = T a c b) {M : ℝ}
    (hM0 : 0 ≤ M) (hM : ∀ x, |T x x x| ≤ M * ‖x‖ ^ 3) : ‖T‖ ≤ M := by
  rcases subsingleton_or_nontrivial V with hV | hV
  · have : T = 0 := by ext u; simp [Subsingleton.elim u 0]
    rw [this, norm_zero]; exact hM0
  -- maximize `T(u, x, x)` over pairs of unit vectors
  set S : Set (V × V) := Metric.sphere 0 1 ×ˢ Metric.sphere 0 1
  have hS : IsCompact S := (isCompact_sphere 0 1).prod (isCompact_sphere 0 1)
  obtain ⟨e, he⟩ := exists_norm_eq V zero_le_one
  have hSne : S.Nonempty := ⟨(e, e), by simp [S, he]⟩
  have hcont : ContinuousOn (fun p : V × V => T p.1 p.2 p.2) S := by fun_prop
  obtain ⟨⟨u, x⟩, ⟨hu, hx⟩, hmax⟩ := hS.exists_isMaxOn hSne hcont
  simp only [mem_sphere_iff_norm, sub_zero] at hu hx
  set N := T u x x
  have hmax' : ∀ u' x' : V, ‖u'‖ = 1 → ‖x'‖ = 1 → T u' x' x' ≤ N := fun u' x' h1 h2 =>
    hmax (show (u', x') ∈ S by simp [S, h1, h2])
  have hN0 : 0 ≤ N := by
    have := hmax' (-u) x (by rw [norm_neg, hu]) hx
    simp only [map_neg, neg_apply] at this
    linarith
  -- homogeneous form of maximality
  have hom : ∀ y z : V, T y z z ≤ N * ‖y‖ * ‖z‖ ^ 2 := by
    intro y z
    rcases eq_or_ne y 0 with hy | hy
    · subst hy; simp
    rcases eq_or_ne z 0 with hz | hz
    · subst hz; simp
    have hy' := norm_pos_iff.2 hy; have hz' := norm_pos_iff.2 hz
    have nrm : ∀ a : V, 0 < ‖a‖ → ‖‖a‖⁻¹ • a‖ = 1 := fun a ha => by
      rw [norm_smul, norm_inv, norm_norm, inv_mul_cancel₀ ha.ne']
    have h := hmax' _ _ (nrm y hy') (nrm z hz')
    simp only [map_smul, FunLike.coe_smul, Pi.smul_apply, smul_eq_mul] at h
    have e : ‖z‖⁻¹ * (‖z‖⁻¹ * (‖y‖⁻¹ * T y z z)) = (‖y‖ * ‖z‖ ^ 2)⁻¹ * T y z z := by
      rw [mul_inv, sq, mul_inv]; ring
    rw [e, inv_mul_le_iff₀ (by positivity)] at h
    linarith
  -- (1) `T(y, x, x) = N ⟪u, y⟫`
  have first : ∀ y, T y x x = N * inner ℝ u y := by
    intro y
    refine sub_eq_zero.1 (eq_zero_of_lin_le_quad (C := N * ‖y‖ ^ 2 / 2) (by positivity)
      fun t => ?_)
    have h1 := hom (u + t • y) x
    rw [hx, one_pow, mul_one] at h1
    have h2 : ‖u + t • y‖ ≤ (1 + ‖u + t • y‖ ^ 2) / 2 := by nlinarith [sq_nonneg (‖u + t • y‖ - 1)]
    have h3 : ‖u + t • y‖ ^ 2 = 1 + 2 * t * inner ℝ u y + t ^ 2 * ‖y‖ ^ 2 := by
      rw [norm_add_sq_real, hu, inner_smul_right, norm_smul, mul_pow, Real.norm_eq_abs, sq_abs]
      ring
    simp only [map_add, map_smul, add_apply, FunLike.coe_smul,
      Pi.smul_apply, smul_eq_mul] at h1
    have := mul_le_mul_of_nonneg_left h2 hN0
    rw [h3] at this
    nlinarith
  -- (2) `T(u, x, y) = N ⟪x, y⟫`
  have second : ∀ y, T u x y = N * inner ℝ x y := by
    intro y
    refine sub_eq_zero.1 (eq_zero_of_lin_le_quad (C := (N * ‖y‖ ^ 2 - T u y y) / 2) ?_
      fun t => ?_)
    · have := hom u y; rw [hu] at this; linarith
    have h1 := hom u (x + t • y)
    rw [hu, mul_one] at h1
    have h3 : ‖x + t • y‖ ^ 2 = 1 + 2 * t * inner ℝ x y + t ^ 2 * ‖y‖ ^ 2 := by
      rw [norm_add_sq_real, hx, inner_smul_right, norm_smul, mul_pow, Real.norm_eq_abs, sq_abs]
      ring
    rw [h3] at h1
    simp only [map_add, map_smul, add_apply, FunLike.coe_smul,
      Pi.smul_apply, smul_eq_mul] at h1
    have hs : T u y x = T u x y := h23 u y x
    have hN : N = T u x x := rfl
    rw [hs, ← hN] at h1
    nlinarith
  -- the plane spanned by `x` and `u`
  set c := inner ℝ u x
  set r := u - c • x
  have hrx : inner ℝ r x = 0 := by
    simp only [r, inner_sub_left, inner_smul_left, real_inner_self_eq_norm_sq, hx]; simp [c]
  have hr2 : ‖r‖ ^ 2 = 1 - c ^ 2 := by
    have : ‖u‖ ^ 2 = ‖r‖ ^ 2 + c ^ 2 := by
      have e : u = r + c • x := by simp [r]
      rw [e, norm_add_sq_real, inner_smul_right, hrx, norm_smul, hx, Real.norm_eq_abs]
      simp [sq_abs]
    rw [hu] at this; linarith
  have hxxx : T x x x = N * c := by rw [first x]
  have hrxx : T r x x = N * ‖r‖ ^ 2 := by
    rw [first r]
    congr 1
    have e : u = r + c • x := by simp [r]
    conv_lhs => rw [e]
    rw [inner_add_left, inner_smul_left, conj_trivial, real_inner_comm r x, hrx,
      real_inner_self_eq_norm_sq]
    ring
  have hxrr : T x r r = -(c * (N * ‖r‖ ^ 2)) := by
    have h := second r
    rw [real_inner_comm, hrx, mul_zero] at h
    have e : u = c • x + r := by simp [r]
    rw [e] at h
    simp only [map_add, map_smul, add_apply, FunLike.coe_smul,
      Pi.smul_apply, smul_eq_mul] at h
    have s1 : T x x r = T r x x := by rw [h23, h12, h23]
    have s2 : T r x r = T x r r := by rw [h12]
    rw [s1, hrxx, s2] at h
    linarith
  -- `‖T‖ ≤ N`: polarization of the symmetric bilinear forms `T a` (constant 1)
  have hTN : ‖T‖ ≤ N := by
    refine opNorm3_le_of_unit T hN0 fun a b w ha hb hw => ?_
    have hq : ∀ z, |T a z z| ≤ N * ‖z‖ ^ 2 := fun z => by
      have h1 := hom a z; have h2 := hom (-a) z
      rw [ha, mul_one] at h1; rw [norm_neg, ha, mul_one] at h2
      simp only [map_neg, neg_apply] at h2
      exact abs_le.2 ⟨by linarith, h1⟩
    have hid : 4 * T a b w = T a (b + w) (b + w) - T a (b - w) (b - w) := by
      simp only [map_add, map_sub, add_apply, sub_apply]
      rw [h23 a w b]; ring
    have hpar : ‖b + w‖ ^ 2 + ‖b - w‖ ^ 2 = 4 := by
      rw [norm_add_sq_real, norm_sub_sq_real, hb, hw]; ring
    have h1 := abs_le.1 (hq (b + w)); have h2 := abs_le.1 (hq (b - w))
    rw [abs_le]; constructor <;> nlinarith
  have hNM : N ≤ M := by
    rcases eq_or_lt_of_le (norm_nonneg r) with hr0 | hrpos
    · -- `u = ±x`
      have hc2 : c ^ 2 = 1 := by rw [← hr0] at hr2; linarith
      have := hM x
      rw [hx, one_pow, mul_one, hxxx, abs_mul, abs_of_nonneg hN0] at this
      have hc1 : |c| = 1 := by
        have h' : |c| ^ 2 = 1 := by rw [sq_abs]; exact hc2
        exact (pow_eq_one_iff_of_nonneg (abs_nonneg c) two_ne_zero).1 h'
      rwa [hc1, mul_one] at this
    · set sr := ‖r‖
      set w : V := sr⁻¹ • r
      have hw1 : ‖w‖ = 1 := by
        rw [norm_smul, norm_inv, norm_norm, inv_mul_cancel₀ hrpos.ne']
      have hxw : inner ℝ x w = 0 := by
        rw [inner_smul_right, real_inner_comm, hrx, mul_zero]
      have hxxw : T x x w = N * sr := by
        have s1 : T x x r = T r x x := by rw [h23, h12, h23]
        simp only [w, map_smul, smul_eq_mul]
        rw [s1, hrxx]; field_simp
      have hxww : T x w w = -(c * N) := by
        simp only [w, map_smul, FunLike.coe_smul, Pi.smul_apply, smul_eq_mul]
        rw [hxrr]; field_simp
      have hcs : c ^ 2 + sr ^ 2 = 1 := by linarith
      obtain ⟨a, b, hab, h1, h2, hK⟩ := exists_cube_root c sr (N * sr + T w w w) hcs
      set e : V := a • x + b • w
      have he1 : ‖e‖ = 1 := by
        have : ‖e‖ ^ 2 = 1 := by
          rw [norm_add_sq_real, inner_smul_left, inner_smul_right, hxw, norm_smul, norm_smul,
            hx, hw1, Real.norm_eq_abs, Real.norm_eq_abs]
          simp only [conj_trivial, mul_zero, mul_one, add_zero, sq_abs]
          linarith
        exact (pow_eq_one_iff_of_nonneg (norm_nonneg e) two_ne_zero).1 this
      have e1 : T x w x = T x x w := h23 x w x
      have e2 : T w x x = T x x w := by rw [h12, h23]
      have e3 : T w x w = T x w w := h12 w x w
      have e4 : T w w x = T x w w := by rw [h23, h12]
      have hexp : T e e e = N + (N * sr + T w w w) * b ^ 3 := by
        simp only [e, map_add, map_smul, add_apply, FunLike.coe_smul, Pi.smul_apply, smul_eq_mul]
        rw [e1, e2, e3, e4, hxxx, hxxw, hxww]
        have : N = N * (c * (a ^ 3 - 3 * a * b ^ 2) + sr * (3 * a ^ 2 * b - b ^ 3)) := by
          rw [h1, h2]; linear_combination (-N) * hcs
        linear_combination (-1 : ℝ) * this
      have hb3 : 0 ≤ (N * sr + T w w w) * b ^ 3 := by
        have : (N * sr + T w w w) * b ^ 3 = ((N * sr + T w w w) * b) * b ^ 2 := by ring
        rw [this]; exact mul_nonneg hK (sq_nonneg b)
      have := hM e
      rw [he1, one_pow, mul_one, hexp] at this
      linarith [le_abs_self (N + (N * sr + T w w w) * b ^ 3)]
  exact hTN.trans hNM

lemma kantM_nonneg (hk : 0 < k) {s₀ : Fin k → ℝ} {η L₀ pmax₀ : ℝ}
    (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀) : 0 ≤ Kant.kantM L₀ η pmax₀ := by
  have : 0 ≤ pmax₀ := (Real.exp_pos _).le.trans (hp₀ ⟨0, hk⟩)
  unfold Kant.kantM; positivity

/-- `‖D³ℓ̃(z)‖ ≤ kantM` on `B̄(z₀, 2η)` (operator norm of the trilinear form). -/
theorem norm_H3_le (hk : 0 < k) (x : Fin n → E) (s₀ : Fin k → ℝ) (y₀ : Fin k → E)
    {η L₀ pmax₀ : ℝ} (hη : 0 ≤ η) (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀)
    (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀) {z : Zsp k E}
    (hz : z ∈ Metric.closedBall (mkZ s₀ y₀) (2 * η)) :
    ‖H3 x z‖ ≤ Kant.kantM L₀ η pmax₀ :=
  banach_trilinear (H3 x z) (fun a b c => H3_symm12 hk x z a b c)
    (fun a b c => H3_symm23 hk x z a b c) (kantM_nonneg hk hp₀)
    (fun v => H3_diag_le hk x s₀ y₀ hη hL₀ hp₀ hz v)

/-- K2 (`prop:kant`, Lipschitz bound for the Hessian, operator norm, constant `kantM`):
on the closed Euclidean ball `B̄(z₀, 2η)` of `Zsp` (`‖z‖² = ∑_j (s_j² + ‖y_j‖²)`), the Fréchet
Hessian `z ↦ D²ℓ̃(z)` (a bilinear form, `fderiv ℝ (fderiv ℝ ℓ̃)`) is Lipschitz with constant
`kantM L₀ η p_max` (the `M` of `prop:kant`). -/
theorem kant_hessian_lipschitz (hk : 0 < k) (x : Fin n → E) (s₀ : Fin k → ℝ) (y₀ : Fin k → E)
    {η L₀ pmax₀ : ℝ} (hη : 0 ≤ η) (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀)
    (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀) {z z' : Zsp k E}
    (hz : z ∈ Metric.closedBall (mkZ s₀ y₀) (2 * η))
    (hz' : z' ∈ Metric.closedBall (mkZ s₀ y₀) (2 * η)) :
    ‖fderiv ℝ (fderiv ℝ (ellZ x)) z - fderiv ℝ (fderiv ℝ (ellZ x)) z'‖
      ≤ Kant.kantM L₀ η pmax₀ * ‖z - z'‖ :=
  (convex_closedBall _ _).norm_image_sub_le_of_norm_fderiv_le
    (fun y _ => (hasFDerivAt_H2 hk x y).differentiableAt)
    (fun _ hy => norm_H3_le hk x s₀ y₀ hη hL₀ hp₀ hy) hz' hz

/-- K2, bilinear-form version: `|D²ℓ̃(z)[u,v] - D²ℓ̃(z')[u,v]| ≤ kantM ‖z - z'‖ ‖u‖ ‖v‖`
for `z, z' ∈ B̄(z₀, 2η)` and all directions `u, v`. -/
theorem kant_hessian_lipschitz_apply (hk : 0 < k) (x : Fin n → E) (s₀ : Fin k → ℝ)
    (y₀ : Fin k → E) {η L₀ pmax₀ : ℝ} (hη : 0 ≤ η) (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀)
    (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀) {z z' : Zsp k E}
    (hz : z ∈ Metric.closedBall (mkZ s₀ y₀) (2 * η))
    (hz' : z' ∈ Metric.closedBall (mkZ s₀ y₀) (2 * η)) (u v : Zsp k E) :
    |fderiv ℝ (fderiv ℝ (ellZ x)) z u v - fderiv ℝ (fderiv ℝ (ellZ x)) z' u v|
      ≤ Kant.kantM L₀ η pmax₀ * ‖z - z'‖ * ‖u‖ * ‖v‖ := by
  have h := kant_hessian_lipschitz hk x s₀ y₀ hη hL₀ hp₀ hz hz'
  have := (fderiv ℝ (fderiv ℝ (ellZ x)) z - fderiv ℝ (fderiv ℝ (ellZ x)) z').le_opNorm₂ u v
  rw [← Real.norm_eq_abs]
  simp only [sub_apply] at this
  calc _ ≤ _ := this
    _ ≤ Kant.kantM L₀ η pmax₀ * ‖z - z'‖ * ‖u‖ * ‖v‖ := by gcongr

/-- Segments between points of `B̄(z₀, r)` stay in the ball (the hypothesis `hseg` of
`kant_second_lipschitz` is automatic for such segments). -/
lemma segment_mem_closedBall (c : Zsp k E) (r : ℝ) {z z' : Zsp k E}
    (hz : z ∈ Metric.closedBall c r) (hz' : z' ∈ Metric.closedBall c r) {t : ℝ}
    (ht : t ∈ Set.Icc (0 : ℝ) 1) : z + t • (z' - z) ∈ Metric.closedBall c r :=
  (convex_closedBall c r).add_smul_sub_mem hz hz' ht

/-! ### Gradient and Hessian operator (Riesz identification) -/

/-- The Riesz map `(Zsp →L ℝ) → Zsp` as a real continuous linear map. -/
def riesz : (Zsp k E →L[ℝ] ℝ) →L[ℝ] Zsp k E :=
  LinearMap.toContinuousLinearMap
    { toFun := fun L => (InnerProductSpace.toDual ℝ (Zsp k E)).symm L
      map_add' := fun a b => map_add _ a b
      map_smul' := fun c L => by simp }

lemma riesz_apply (L : Zsp k E →L[ℝ] ℝ) :
    riesz L = (InnerProductSpace.toDual ℝ (Zsp k E)).symm L := rfl

lemma inner_riesz (L : Zsp k E →L[ℝ] ℝ) (v : Zsp k E) : inner ℝ (riesz L) v = L v :=
  InnerProductSpace.toDual_symm_apply

lemma norm_riesz_comp (A : Zsp k E →L[ℝ] Zsp k E →L[ℝ] ℝ) : ‖riesz.comp A‖ ≤ ‖A‖ :=
  ContinuousLinearMap.opNorm_le_bound _ (norm_nonneg _) fun u => by
    rw [ContinuousLinearMap.comp_apply, riesz_apply, LinearIsometryEquiv.norm_map]
    exact A.le_opNorm u

lemma gradient_ellZ_eq (x : Fin n → E) :
    gradient (ellZ (k := k) x) = fun z => riesz (k := k) (E := E) (H1 x z) :=
  rfl

/-- The derivative of `∇ℓ̃` is the Hessian operator `riesz ∘ D²ℓ̃`. -/
lemma hasFDerivAt_gradient (hk : 0 < k) (x : Fin n → E) (z : Zsp k E) :
    HasFDerivAt (gradient (ellZ x)) (riesz.comp (H2 x z)) z := by
  rw [gradient_ellZ_eq]
  exact (riesz (k := k) (E := E)).hasFDerivAt.comp z (hasFDerivAt_H1 hk x z)

lemma fderiv_gradient (hk : 0 < k) (x : Fin n → E) (z : Zsp k E) :
    fderiv ℝ (gradient (ellZ x)) z = riesz.comp (H2 x z) :=
  (hasFDerivAt_gradient hk x z).fderiv

/-- `⟪∇²ℓ̃(z) u, v⟫ = D²ℓ̃(z)[u, v]`. -/
lemma inner_fderiv_gradient (hk : 0 < k) (x : Fin n → E) (z u v : Zsp k E) :
    inner ℝ (fderiv ℝ (gradient (ellZ x)) z u) v = fderiv ℝ (fderiv ℝ (ellZ x)) z u v := by
  rw [fderiv_gradient hk x z, ContinuousLinearMap.comp_apply, inner_riesz]; rfl

lemma gradient_eq_zero_iff (x : Fin n → E) (z : Zsp k E) :
    gradient (ellZ (k := k) x) z = 0 ↔ fderiv ℝ (ellZ x) z = 0 := by
  rw [gradient_ellZ_eq]
  exact (InnerProductSpace.toDual ℝ (Zsp k E)).symm.map_eq_zero_iff

/-- K2 for the Hessian operator `∇(∇ℓ̃)` (the map whose inverse enters Newton's method). -/
theorem kant_gradient_lipschitz (hk : 0 < k) (x : Fin n → E) (s₀ : Fin k → ℝ) (y₀ : Fin k → E)
    {η L₀ pmax₀ : ℝ} (hη : 0 ≤ η) (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀)
    (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀) {z z' : Zsp k E}
    (hz : z ∈ Metric.closedBall (mkZ s₀ y₀) (2 * η))
    (hz' : z' ∈ Metric.closedBall (mkZ s₀ y₀) (2 * η)) :
    ‖fderiv ℝ (gradient (ellZ x)) z - fderiv ℝ (gradient (ellZ x)) z'‖
      ≤ Kant.kantM L₀ η pmax₀ * ‖z - z'‖ := by
  rw [fderiv_gradient hk, fderiv_gradient hk, ← ContinuousLinearMap.comp_sub]
  exact (norm_riesz_comp _).trans (kant_hessian_lipschitz hk x s₀ y₀ hη hL₀ hp₀ hz hz')

/-- Weyl-type bound (`prop:kant`, last step of the proof): if `D²ℓ̃(z₀)[v,v] ≤ λ ‖v‖²` for all
`v` (`λ` plays `λ_max(H)`), then `D²ℓ̃(z)[v,v] ≤ (λ + kantM ‖z - z₀‖) ‖v‖²` on
`B̄(z₀, 2η)`, in every direction `v`. -/
theorem kant_hessian_upper (hk : 0 < k) (x : Fin n → E) (s₀ : Fin k → ℝ) (y₀ : Fin k → E)
    {η L₀ pmax₀ lam : ℝ} (hη : 0 ≤ η) (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀)
    (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀)
    (hlam : ∀ v, fderiv ℝ (fderiv ℝ (ellZ x)) (mkZ s₀ y₀) v v ≤ lam * ‖v‖ ^ 2)
    {z : Zsp k E} (hz : z ∈ Metric.closedBall (mkZ s₀ y₀) (2 * η)) (v : Zsp k E) :
    fderiv ℝ (fderiv ℝ (ellZ x)) z v v
      ≤ (lam + Kant.kantM L₀ η pmax₀ * ‖z - mkZ s₀ y₀‖) * ‖v‖ ^ 2 := by
  have h0 : mkZ s₀ y₀ ∈ Metric.closedBall (mkZ s₀ y₀) (2 * η) :=
    Metric.mem_closedBall_self (by positivity)
  have h1 := (abs_le.1 (kant_hessian_lipschitz_apply hk x s₀ y₀ hη hL₀ hp₀ hz h0 v v)).2
  have h2 := hlam v
  have e : (lam + Kant.kantM L₀ η pmax₀ * ‖z - mkZ s₀ y₀‖) * ‖v‖ ^ 2
      = lam * ‖v‖ ^ 2 + Kant.kantM L₀ η pmax₀ * ‖z - mkZ s₀ y₀‖ * ‖v‖ * ‖v‖ := by ring
  rw [e]
  linarith

/-- Second-order sufficient condition: a critical point of `ℓ̃` where `D²ℓ̃ ≤ -c` (`c > 0`) is a
strict local maximum. -/
theorem strict_local_max (hk : 0 < k) (x : Fin n → E) {zs : Zsp k E}
    (hcrit : fderiv ℝ (ellZ x) zs = 0) {c : ℝ} (hc : 0 < c)
    (hneg : ∀ v, fderiv ℝ (fderiv ℝ (ellZ x)) zs v v ≤ -c * ‖v‖ ^ 2) :
    ∃ δ > 0, ∀ z ∈ Metric.ball zs δ, z ≠ zs → ellZ x z < ellZ x zs := by
  obtain ⟨δ, hδ, hball⟩ := Metric.continuousAt_iff.1
    ((contDiff_H2 hk x).continuous.continuousAt (x := zs)) (c / 2) (by positivity)
  refine ⟨δ, hδ, fun z hz hne => ?_⟩
  set d := z - zs
  have hd : 0 < ‖d‖ := norm_pos_iff.2 (sub_ne_zero.2 hne)
  have hdδ : ‖d‖ < δ := by rw [← dist_eq_norm]; exact hz
  have hmem : ∀ t ∈ Set.Icc (0 : ℝ) 1, dist (zs + t • d) zs < δ := fun t ht => by
    rw [dist_eq_norm, add_sub_cancel_left, norm_smul, Real.norm_eq_abs, abs_of_nonneg ht.1]
    nlinarith [ht.2]
  have g1 : ∀ t, HasDerivAt (fun t => ellZ x (zs + t • d)) (H1 x (zs + t • d) d) t :=
    hasDerivAt_line (hasFDerivAt_ellZ hk x) zs d
  have g2 : ∀ t, HasDerivAt (fun t => H1 x (zs + t • d) d) (H2 x (zs + t • d) d d) t :=
    hasDerivAt_line (fun z => hasFDerivAt_eval (hasFDerivAt_H1 hk x z) d) zs d
  have hneg2 : ∀ t ∈ Set.Icc (0 : ℝ) 1, H2 x (zs + t • d) d d < 0 := fun t ht => by
    have h1 := hball (hmem t ht)
    rw [dist_eq_norm] at h1
    have h2 := (H2 x (zs + t • d) - H2 x zs).le_opNorm₂ d d
    simp only [sub_apply, Real.norm_eq_abs] at h2
    have h3 := hneg d
    have h4 : ‖H2 x (zs + t • d) - H2 x zs‖ * ‖d‖ * ‖d‖ ≤ c / 2 * ‖d‖ * ‖d‖ := by gcongr
    have := (abs_le.1 (h2.trans h4)).2
    change H2 x zs d d ≤ -c * ‖d‖ ^ 2 at h3
    have e : c / 2 * ‖d‖ * ‖d‖ = c / 2 * ‖d‖ ^ 2 := by ring
    have : 0 < c * ‖d‖ ^ 2 := by positivity
    linarith
  -- the first derivative is strictly decreasing on `[0, 1]` and vanishes at `0`
  have anti1 : StrictAntiOn (fun t : ℝ => H1 x (zs + t • d) d) (Set.Icc 0 1) :=
    strictAntiOn_of_deriv_neg (convex_Icc 0 1) (fun t _ => (g2 t).continuousAt.continuousWithinAt)
      fun t ht => by
        rw [(g2 t).deriv]
        exact hneg2 t (interior_subset ht)
  have h10 : H1 x (zs + (0 : ℝ) • d) d = 0 := by simp [hcrit, H1]
  have anti0 : StrictAntiOn (fun t : ℝ => ellZ x (zs + t • d)) (Set.Icc 0 1) :=
    strictAntiOn_of_deriv_neg (convex_Icc 0 1) (fun t _ => (g1 t).continuousAt.continuousWithinAt)
      fun t ht => by
        rw [interior_Icc] at ht
        rw [(g1 t).deriv, ← h10]
        exact anti1 ⟨le_rfl, zero_le_one⟩ ⟨ht.1.le, ht.2.le⟩ ht.1
  have := anti0 ⟨le_rfl, zero_le_one⟩ ⟨zero_le_one, le_rfl⟩ zero_lt_one
  simpa [d] using this

end Hessian

end Tanda4

/-! ### K3: `prop:kant` conditional on the Newton–Kantorovich theorem -/

namespace Tanda4

universe u

/-- Scalar majorant sequence: Newton's method for `p(t) = (βL/2) t² - t + η` started at `t₀ = 0`,
`t_{k+1} = t_k - p(t_k)/p'(t_k)`, `p'(t) = βL t - 1`. -/
def kantSeq (β L η : ℝ) : ℕ → ℝ
  | 0 => 0
  | k + 1 => kantSeq β L η k
      - (β * L / 2 * kantSeq β L η k ^ 2 - kantSeq β L η k + η) / (β * L * kantSeq β L η k - 1)

/-- Kantorovich radius `t* = (1 - √(1 - 2h))/(βL)`, `h = βLη` (smallest root of `p`). -/
def kantT (β L η : ℝ) : ℝ := (1 - Real.sqrt (1 - 2 * (β * L * η))) / (β * L)

/-- Newton iterates `x_{k+1} = x_k - F'(x_k)⁻¹ F(x_k)` (`inverse` is `0` on non-invertible maps,
but the Kantorovich theorem asserts invertibility along the iteration). -/
def newtonSeq {X : Type*} [NormedAddCommGroup X] [NormedSpace ℝ X] (F : X → X)
    (F' : X → X →L[ℝ] X) (x₀ : X) : ℕ → X
  | 0 => x₀
  | k + 1 => newtonSeq F F' x₀ k
      - (F' (newtonSeq F F' x₀ k)).inverse (F (newtonSeq F F' x₀ k))

/-- The classical Newton–Kantorovich theorem (Kantorovich 1948; Ortega–Rheinboldt 12.6.2),
for maps `F : X → X` of a finite-dimensional real normed space, with the Lipschitz condition only
on the closed ball `B̄(x₀, t*)`: if `F` is Fréchet differentiable on `B̄(x₀, t*)` with derivative
`F'`, `‖F'(x) - F'(y)‖ ≤ L ‖x - y‖` there, `F'(x₀)` is invertible, `‖F'(x₀)⁻¹‖ ≤ β`,
`‖F'(x₀)⁻¹ F(x₀)‖ ≤ η` and `h = βLη ≤ 1/2`, then the Newton iterates are well defined
(each `F'(x_k)` is invertible), stay in `B̄(x₀, t*)`, converge to a zero `x*` of `F` which is the
unique zero of `F` in `B̄(x₀, t*)`, and `‖x* - x_k‖ ≤ t* - t_k` with `t_k` the scalar majorant
sequence `kantSeq`.
This is used ONLY as a hypothesis (it is not proved here). -/
def KantorovichThm : Prop :=
  ∀ (X : Type u) [NormedAddCommGroup X] [NormedSpace ℝ X] [FiniteDimensional ℝ X]
    (F : X → X) (F' : X → X →L[ℝ] X) (x₀ : X) (β L η : ℝ),
    0 < β → 0 < L → 0 ≤ η → β * L * η ≤ 1 / 2 →
    (∀ x ∈ Metric.closedBall x₀ (kantT β L η), HasFDerivAt F (F' x) x) →
    (∀ x ∈ Metric.closedBall x₀ (kantT β L η), ∀ y ∈ Metric.closedBall x₀ (kantT β L η),
      ‖F' x - F' y‖ ≤ L * ‖x - y‖) →
    (F' x₀).IsInvertible → ‖(F' x₀).inverse‖ ≤ β → ‖(F' x₀).inverse (F x₀)‖ ≤ η →
    ∃ xs : X, F xs = 0 ∧ xs ∈ Metric.closedBall x₀ (kantT β L η) ∧
      (∀ y ∈ Metric.closedBall x₀ (kantT β L η), F y = 0 → y = xs) ∧
      Tendsto (newtonSeq F F' x₀) atTop (𝓝 xs) ∧
      ∀ k, (F' (newtonSeq F F' x₀ k)).IsInvertible ∧
        newtonSeq F F' x₀ k ∈ Metric.closedBall x₀ (kantT β L η) ∧
        ‖xs - newtonSeq F F' x₀ k‖ ≤ kantT β L η - kantSeq β L η k

lemma kantT_nonneg {β L η : ℝ} (hβ : 0 < β) (hL : 0 < L) (hη : 0 ≤ η) (_h : β * L * η ≤ 1 / 2) :
    0 ≤ kantT β L η := by
  unfold kantT
  have : Real.sqrt (1 - 2 * (β * L * η)) ≤ 1 := by
    rw [Real.sqrt_le_one]; nlinarith [mul_nonneg (mul_pos hβ hL).le hη]
  exact div_nonneg (by linarith) (mul_pos hβ hL).le

lemma kantM_pos {L₀ η pmax₀ : ℝ} (hp : 0 ≤ pmax₀) : 0 < Kant.kantM L₀ η pmax₀ := by
  unfold Kant.kantM
  have : 0 < Real.sqrt (1 + (L₀ + 2 * η) ^ 2) := Real.sqrt_pos.2 (by positivity)
  positivity

/-- One step of the scalar majorant: with `e = t* - t ≥ 0`, the Newton step `t'` for `p` satisfies
`0 ≤ t* - t' ≤ e/2`, and `t* - t' ≤ βL/(2√(1-2h)) e²` if `h < 1/2`. -/
lemma kant_scalar_step {β L η t : ℝ} (hβ : 0 < β) (hL : 0 < L) (_hη : 0 ≤ η)
    (h : β * L * η ≤ 1 / 2) (he : 0 ≤ kantT β L η - t) :
    0 ≤ kantT β L η - (t - (β * L / 2 * t ^ 2 - t + η) / (β * L * t - 1)) ∧
    kantT β L η - (t - (β * L / 2 * t ^ 2 - t + η) / (β * L * t - 1))
      ≤ (kantT β L η - t) / 2 ∧
    (β * L * η < 1 / 2 → kantT β L η - (t - (β * L / 2 * t ^ 2 - t + η) / (β * L * t - 1))
      ≤ β * L / (2 * Real.sqrt (1 - 2 * (β * L * η))) * (kantT β L η - t) ^ 2) := by
  set r := β * L with hr
  have hr0 : 0 < r := mul_pos hβ hL
  set sq := Real.sqrt (1 - 2 * (r * η)) with hsq
  have hsq0 : 0 ≤ sq := Real.sqrt_nonneg _
  have hsq2 : sq ^ 2 = 1 - 2 * (r * η) := Real.sq_sqrt (by linarith)
  set ts := kantT β L η with hts
  have hrts : r * ts = 1 - sq := by
    simp only [ts, kantT, ← hr]; field_simp; simp only [hsq]; ring_nf
  set e := ts - t
  -- `p(t) = (t - t*) ((r/2)(t + t*) - 1)` because `p(t*) = 0`
  have hp : r / 2 * t ^ 2 - t + η = (t - ts) * (r / 2 * (t + ts) - 1) := by
    have : r / 2 * ts ^ 2 - ts + η = 0 := by
      have e1 : r / 2 * ts ^ 2 = (r * ts) ^ 2 / (2 * r) := by field_simp
      have e2 : ts = (r * ts) / r := by field_simp
      rw [e1, e2, hrts]; field_simp; nlinarith [hsq2]
    linear_combination this
  have hden : 1 - r * t = sq + r * e := by simp only [e]; linarith [hrts]
  rcases eq_or_lt_of_le (add_nonneg hsq0 (mul_nonneg hr0.le he)) with h0 | hpos
  · -- degenerate case `sq + r e = 0`: then `e = 0` and the step does not move
    have he0 : e = 0 := by nlinarith [mul_nonneg hr0.le he]
    have hs0 : sq = 0 := by nlinarith [mul_nonneg hr0.le he]
    have hd : r * t - 1 = 0 := by linarith
    rw [hd, div_zero, sub_zero]
    refine ⟨he, by linarith, fun hlt => ?_⟩
    exfalso
    have : 0 < sq := Real.sqrt_pos.2 (by linarith)
    linarith
  · have key : ts - (t - (r / 2 * t ^ 2 - t + η) / (r * t - 1)) = r / 2 * e ^ 2 / (sq + r * e) := by
      have hsq' : sq = 1 - r * ts := by linarith
      have hD : r * t - 1 = -(sq + r * e) := by linarith
      have hD0 : sq + r * e ≠ 0 := hpos.ne'
      rw [hp, hD]
      field_simp
      simp only [e] at hD0 ⊢
      rw [hsq']
      ring
    rw [key]
    refine ⟨by positivity, ?_, fun hlt => ?_⟩
    · rw [div_le_div_iff₀ hpos (by norm_num)]
      nlinarith [mul_nonneg hr0.le (sq_nonneg e), mul_nonneg hsq0 (sq_nonneg e)]
    · have hs : 0 < sq := Real.sqrt_pos.2 (by linarith)
      rw [div_le_iff₀ hpos]
      have : r / (2 * sq) * e ^ 2 * (sq + r * e) = r / 2 * e ^ 2 + r / (2 * sq) * e ^ 2 * (r * e) := by
        field_simp
      rw [this]
      have : 0 ≤ r / (2 * sq) * e ^ 2 * (r * e) := by positivity
      linarith

/-- Scalar majorant (consequences used for the rate): `e_m = t* - t_m` satisfies `0 ≤ e_m`,
`e_{m+1} ≤ e_m/2`, `e_m ≤ t*/2^m`, and if `h < 1/2`, `e_{m+1} ≤ βL/(2√(1-2h)) e_m²` (quadratic). -/
theorem kantSeq_bounds {β L η : ℝ} (hβ : 0 < β) (hL : 0 < L) (hη : 0 ≤ η)
    (h : β * L * η ≤ 1 / 2) (m : ℕ) :
    0 ≤ kantT β L η - kantSeq β L η m ∧
    kantT β L η - kantSeq β L η (m + 1) ≤ (kantT β L η - kantSeq β L η m) / 2 ∧
    kantT β L η - kantSeq β L η m ≤ kantT β L η / 2 ^ m ∧
    (β * L * η < 1 / 2 → kantT β L η - kantSeq β L η (m + 1)
      ≤ β * L / (2 * Real.sqrt (1 - 2 * (β * L * η))) * (kantT β L η - kantSeq β L η m) ^ 2) := by
  have nonneg : ∀ m, 0 ≤ kantT β L η - kantSeq β L η m := by
    intro m
    induction m with
    | zero => simp only [kantSeq, sub_zero]; exact kantT_nonneg hβ hL hη h
    | succ m ih => exact (kant_scalar_step hβ hL hη h ih).1
  have half : ∀ m, kantT β L η - kantSeq β L η m ≤ kantT β L η / 2 ^ m := by
    intro m
    induction m with
    | zero => simp [kantSeq]
    | succ m ih =>
      have := (kant_scalar_step hβ hL hη h (nonneg m)).2.1
      rw [pow_succ, ← div_div]
      exact this.trans (by linarith)
  exact ⟨nonneg m, (kant_scalar_step hβ hL hη h (nonneg m)).2.1, half m,
    (kant_scalar_step hβ hL hη h (nonneg m)).2.2⟩

variable {E : Type u} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E] {n k : ℕ}

/-- K3 (`prop:kant`, conditional on `KantorovichThm`). Let `z₀ = (s₀, y₀)`, `g = ∇ℓ̃(z₀)`,
`H = ∇²ℓ̃(z₀)` (the derivative of the gradient, w.r.t. the Euclidean structure of `Zsp`),
invertible, `‖H⁻¹‖ ≤ β`, `‖H⁻¹ g‖ ≤ η`, `L₀ ≥ ‖x_i - y_{0,j}‖`, `p_max ≥ e^{s_{0,j}}`, and
`M' = kantM L₀ η p_max` (the `M` of the tex; the Lipschitz constant of `K2`).
If `h = β M' η ≤ 1/2` then, with `t* = (1 - √(1 - 2h))/(β M')`:
* `t* ≤ 2η`;
* the Newton iterates for `∇ℓ̃ = 0` from `z₀` are well defined, stay in `B̄(z₀, t*)` and converge
  to a critical point `z*` (`∇ℓ̃(z*) = 0`) with `‖z* - z₀‖ ≤ t*`, `‖z* - z_k‖ ≤ t* - t_k`;
* `z*` is the unique critical point in `B̄(z₀, t*)`;
* if `D²ℓ̃(z₀)[v,v] ≤ λ ‖v‖²` for all `v` and `λ + M' t* < 0`, then `z*` is a strict local
  maximum of `ℓ̃`. -/
theorem kant_criterion (hK : KantorovichThm.{u}) (hk : 0 < k) (x : Fin n → E)
    (s₀ : Fin k → ℝ) (y₀ : Fin k → E) {η β L₀ pmax₀ : ℝ} (hη : 0 ≤ η) (hβ : 0 < β)
    (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀) (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀)
    (hinv : (fderiv ℝ (gradient (ellZ x)) (mkZ s₀ y₀)).IsInvertible)
    (hβH : ‖(fderiv ℝ (gradient (ellZ x)) (mkZ s₀ y₀)).inverse‖ ≤ β)
    (hηH : ‖(fderiv ℝ (gradient (ellZ x)) (mkZ s₀ y₀)).inverse
      (gradient (ellZ x) (mkZ s₀ y₀))‖ ≤ η)
    (hh : β * (Kant.kantM L₀ η pmax₀) * η ≤ 1 / 2) :
    kantT β (Kant.kantM L₀ η pmax₀) η ≤ 2 * η ∧
    ∃ zs : Zsp k E, gradient (ellZ x) zs = 0 ∧
      zs ∈ Metric.closedBall (mkZ s₀ y₀) (kantT β (Kant.kantM L₀ η pmax₀) η) ∧
      (∀ z ∈ Metric.closedBall (mkZ s₀ y₀) (kantT β (Kant.kantM L₀ η pmax₀) η),
        gradient (ellZ x) z = 0 → z = zs) ∧
      Tendsto (newtonSeq (gradient (ellZ x)) (fderiv ℝ (gradient (ellZ x))) (mkZ s₀ y₀)) atTop
        (𝓝 zs) ∧
      (∀ m, (fderiv ℝ (gradient (ellZ x))
          (newtonSeq (gradient (ellZ x)) (fderiv ℝ (gradient (ellZ x))) (mkZ s₀ y₀) m)).IsInvertible ∧
        newtonSeq (gradient (ellZ x)) (fderiv ℝ (gradient (ellZ x))) (mkZ s₀ y₀) m ∈
          Metric.closedBall (mkZ s₀ y₀) (kantT β (Kant.kantM L₀ η pmax₀) η) ∧
        ‖zs - newtonSeq (gradient (ellZ x)) (fderiv ℝ (gradient (ellZ x))) (mkZ s₀ y₀) m‖
          ≤ kantT β (Kant.kantM L₀ η pmax₀) η
            - kantSeq β (Kant.kantM L₀ η pmax₀) η m) ∧
      ∀ lam : ℝ, (∀ v, fderiv ℝ (fderiv ℝ (ellZ x)) (mkZ s₀ y₀) v v ≤ lam * ‖v‖ ^ 2) →
        lam + Kant.kantM L₀ η pmax₀ * kantT β (Kant.kantM L₀ η pmax₀) η < 0 →
        ∃ δ > 0, ∀ z ∈ Metric.ball zs δ, z ≠ zs → ellZ x z < ellZ x zs := by
  set M' := Kant.kantM L₀ η pmax₀ with hM'
  have hM'pos : 0 < M' := by
    have := kantM_pos (L₀ := L₀) (η := η) ((Real.exp_pos _).le.trans (hp₀ ⟨0, hk⟩))
    positivity
  have hrad : kantT β M' η ≤ 2 * η := kant_radius hβ hM'pos hη hh
  have hsub : Metric.closedBall (mkZ s₀ y₀) (kantT β M' η) ⊆
      Metric.closedBall (mkZ s₀ y₀) (2 * η) := Metric.closedBall_subset_closedBall hrad
  obtain ⟨zs, hzero, hzs, huniq, hconv, hiter⟩ := hK (Zsp k E) (gradient (ellZ x))
    (fderiv ℝ (gradient (ellZ x))) (mkZ s₀ y₀) β M' η hβ hM'pos hη hh
    (fun z _ => (hasFDerivAt_gradient hk x z).differentiableAt.hasFDerivAt)
    (fun z hz z' hz' => kant_gradient_lipschitz hk x s₀ y₀ hη hL₀ hp₀ (hsub hz) (hsub hz'))
    hinv hβH hηH
  refine ⟨hrad, zs, hzero, hzs, huniq, hconv, hiter, fun lam hlam hneg => ?_⟩
  have hcrit : fderiv ℝ (ellZ x) zs = 0 := (gradient_eq_zero_iff x zs).1 hzero
  have hd : ‖zs - mkZ s₀ y₀‖ ≤ kantT β M' η := by
    rw [← dist_eq_norm]; exact hzs
  refine strict_local_max hk x hcrit (c := -(lam + M' * kantT β M' η)) (by linarith) fun v => ?_
  have h1 := kant_hessian_upper hk x s₀ y₀ hη hL₀ hp₀ hlam (hsub hzs) v
  rw [← hM'] at h1
  rw [neg_neg]
  have h2 : (lam + M' * ‖zs - mkZ s₀ y₀‖) * ‖v‖ ^ 2 ≤ (lam + M' * kantT β M' η) * ‖v‖ ^ 2 := by
    gcongr
  linarith


/-- K3, rate: under the hypotheses of `kant_criterion`, `‖z* - z_m‖ ≤ e_m := t* - t_m`,
`e_m ≤ t*/2^m`, and if `h < 1/2`, `e_{m+1} ≤ β M'/(2√(1-2h)) e_m²` (R-quadratic convergence). -/
theorem kant_criterion_rate (hK : KantorovichThm.{u}) (hk : 0 < k) (x : Fin n → E)
    (s₀ : Fin k → ℝ) (y₀ : Fin k → E) {η β L₀ pmax₀ : ℝ} (hη : 0 ≤ η) (hβ : 0 < β)
    (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀) (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀)
    (hinv : (fderiv ℝ (gradient (ellZ x)) (mkZ s₀ y₀)).IsInvertible)
    (hβH : ‖(fderiv ℝ (gradient (ellZ x)) (mkZ s₀ y₀)).inverse‖ ≤ β)
    (hηH : ‖(fderiv ℝ (gradient (ellZ x)) (mkZ s₀ y₀)).inverse
      (gradient (ellZ x) (mkZ s₀ y₀))‖ ≤ η)
    (hh : β * (Kant.kantM L₀ η pmax₀) * η ≤ 1 / 2) :
    ∃ zs : Zsp k E, gradient (ellZ x) zs = 0 ∧ ∀ m,
      ‖zs - newtonSeq (gradient (ellZ x)) (fderiv ℝ (gradient (ellZ x))) (mkZ s₀ y₀) m‖
        ≤ kantT β (Kant.kantM L₀ η pmax₀) η
          - kantSeq β (Kant.kantM L₀ η pmax₀) η m ∧
      kantT β (Kant.kantM L₀ η pmax₀) η - kantSeq β (Kant.kantM L₀ η pmax₀) η m
        ≤ kantT β (Kant.kantM L₀ η pmax₀) η / 2 ^ m ∧
      (β * (Kant.kantM L₀ η pmax₀) * η < 1 / 2 →
        kantT β (Kant.kantM L₀ η pmax₀) η
            - kantSeq β (Kant.kantM L₀ η pmax₀) η (m + 1)
          ≤ β * (Kant.kantM L₀ η pmax₀)
              / (2 * Real.sqrt (1 - 2 * (β * (Kant.kantM L₀ η pmax₀) * η)))
            * (kantT β (Kant.kantM L₀ η pmax₀) η
              - kantSeq β (Kant.kantM L₀ η pmax₀) η m) ^ 2) := by
  have hM'pos : 0 < Kant.kantM L₀ η pmax₀ := by
    have := kantM_pos (L₀ := L₀) (η := η) ((Real.exp_pos _).le.trans (hp₀ ⟨0, hk⟩))
    positivity
  obtain ⟨-, zs, hzero, -, -, -, hiter, -⟩ :=
    kant_criterion hK hk x s₀ y₀ hη hβ hL₀ hp₀ hinv hβH hηH hh
  refine ⟨zs, hzero, fun m => ⟨(hiter m).2.2, ?_, ?_⟩⟩
  · exact (kantSeq_bounds hβ hM'pos hη hh m).2.2.1
  · exact (kantSeq_bounds hβ hM'pos hη hh m).2.2.2

end Tanda4

/-! ### K4: two different `G_k` are nonempty (`obs:transicion`, `n = 2`) -/

namespace Tanda4

section Transition

lemma phi_div (a b : ℝ) : phi a / phi b = Real.exp (b ^ 2 / 2 - a ^ 2 / 2) := by
  unfold phi
  rw [div_div_div_cancel_right₀ (by positivity), ← Real.exp_sub]
  congr 1; ring

/-- Data `x = (-1/2, 1/2)`. -/
def xs1 : Fin 2 → ℝ := ![-1 / 2, 1 / 2]

lemma Dk_xs1 (z : ℝ) : Dk xs1 ![1] ![0] z = Real.exp (-z ^ 2 / 2) * Real.cosh (z / 2) := by
  simp only [Dk, Fin.sum_univ_two, Fin.sum_univ_one, xs1, Matrix.cons_val_zero,
    Matrix.cons_val_one, one_mul, sub_zero, phi_div, Real.cosh_eq]
  have e1 : (-1 / 2 : ℝ) ^ 2 / 2 - (-1 / 2 - z) ^ 2 / 2 = -z ^ 2 / 2 + -(z / 2) := by ring
  have e2 : (1 / 2 : ℝ) ^ 2 / 2 - (1 / 2 - z) ^ 2 / 2 = -z ^ 2 / 2 + z / 2 := by ring
  rw [e1, e2, Real.exp_add, Real.exp_add]
  push_cast
  ring

lemma Dk2_xs1 : Dk2 xs1 ![1] ![0] 0 = -3 / 4 := by
  simp only [Dk2, Fin.sum_univ_two, Fin.sum_univ_one, xs1, Matrix.cons_val_zero,
    Matrix.cons_val_one, one_mul, sub_zero, mul_div_assoc, div_self (phi_pos _).ne']
  norm_num

lemma Dk_xs1_lt {z : ℝ} (hz : z ≠ 0) : Dk xs1 ![1] ![0] z < 1 := by
  rw [Dk_xs1]
  calc Real.exp (-z ^ 2 / 2) * Real.cosh (z / 2) ≤ Real.exp (-z ^ 2 / 2) * Real.exp ((z / 2) ^ 2 / 2) :=
        mul_le_mul_of_nonneg_left (Real.cosh_le_exp_half_sq _) (Real.exp_pos _).le
    _ = Real.exp (-(3 / 8) * z ^ 2) := by rw [← Real.exp_add]; congr 1; ring
    _ < 1 := by
        rw [← Real.exp_zero, Real.exp_lt_exp]
        have := pow_pos (abs_pos.2 hz) 2
        rw [sq_abs] at this
        linarith

/-- K4 (`k = 1`): for `n = 2` and data `x = (-1/2, 1/2)`, the NPMLE is `δ₀`, with (II) and (III):
`x ∈ G_1`. -/
theorem Gk_two_one_nonempty : (Loc.Gk 2 1).Nonempty := by
  have hp : ∀ j, (0 : ℝ) ≤ (![1] : Fin 1 → ℝ) j := fun j => by fin_cases j; norm_num
  have hDm : Meas.Dm xs1 (Meas.mixMeas ![1] ![0]) = Dk xs1 ![1] ![0] :=
    (Loc.Dk_eq_Dm xs1 ![0] hp).symm
  have hD1 : Meas.Dm1R xs1 (Meas.mixMeas ![1] ![0]) = Dk1 xs1 ![1] ![0] :=
    (Loc.Dk1_eq_Dm1R xs1 ![0] hp).symm
  have hprob : IsProbabilityMeasure (Meas.mixMeas (![1] : Fin 1 → ℝ) (![0] : Fin 1 → ℝ)) :=
    Meas.isProbabilityMeasure_mixMeas _ ⟨hp, by simp⟩
  refine ⟨xs1, Meas.mixMeas ![1] ![0], hprob, fun ν hν => ?_, ![0], ?_, ?_, ?_, ?_⟩
  · refine Meas.sufficiency (by norm_num) xs1 _ (fun z => ?_) ν
    rw [hDm]
    rcases eq_or_ne z 0 with h | h
    · subst h; rw [Dk_xs1]; simp
    · exact (Dk_xs1_lt h).le
  · intro a b _; exact Subsingleton.elim a b
  · exact Loc.support_mixMeas ![0] fun j => by fin_cases j; norm_num
  · intro z hz
    rw [hDm]
    refine Dk_xs1_lt fun h => hz ⟨0, ?_⟩
    simp [h]
  · intro j
    fin_cases j
    refine ⟨-3 / 4, by norm_num, ?_⟩
    rw [hD1]
    have := (hasDerivAt_Dk xs1 ![1] ![0] 0).2
    rw [Dk2_xs1] at this
    simpa using this

/-! ### K4, `k = 2`: data `x = (-2, 2)` -/

lemma phi_neg (u : ℝ) : phi (-u) = phi u := by unfold phi; rw [neg_sq]

/-- A differentiable function whose continuous derivative has no zero in `(a, c)` is strictly
monotone or strictly antitone on `[a, c]`. -/
lemma strictMono_or_anti {f f' : ℝ → ℝ} (hf : ∀ x, HasDerivAt f (f' x) x) (hc : Continuous f')
    {a c : ℝ} (hne : ∀ x ∈ Set.Ioo a c, f' x ≠ 0) :
    StrictMonoOn f (Set.Icc a c) ∨ StrictAntiOn f (Set.Icc a c) := by
  have hcont : ContinuousOn f (Set.Icc a c) :=
    fun x _ => (hf x).continuousAt.continuousWithinAt
  have hsign : (∀ x ∈ Set.Ioo a c, 0 < f' x) ∨ (∀ x ∈ Set.Ioo a c, f' x < 0) := by
    by_contra hcon
    push Not at hcon
    obtain ⟨⟨x1, hx1, h1⟩, ⟨x2, hx2, h2⟩⟩ := hcon
    have h1' : f' x1 < 0 := lt_of_le_of_ne h1 (hne x1 hx1)
    have h2' : 0 < f' x2 := lt_of_le_of_ne h2 (hne x2 hx2).symm
    rcases lt_or_gt_of_ne (show x1 ≠ x2 by rintro rfl; linarith) with hlt | hlt
    · obtain ⟨w, hw, hw0⟩ := intermediate_value_Ioo hlt.le hc.continuousOn
        (show (0 : ℝ) ∈ Set.Ioo (f' x1) (f' x2) from ⟨h1', h2'⟩)
      exact hne w ⟨hx1.1.trans hw.1, hw.2.trans hx2.2⟩ hw0
    · obtain ⟨w, hw, hw0⟩ := intermediate_value_Ioo' hlt.le hc.continuousOn
        (show (0 : ℝ) ∈ Set.Ioo (f' x1) (f' x2) from ⟨h1', h2'⟩)
      exact hne w ⟨hx2.1.trans hw.1, hw.2.trans hx1.2⟩ hw0
  rcases hsign with h | h
  · refine Or.inl (strictMonoOn_of_deriv_pos (convex_Icc a c) hcont fun x hx => ?_)
    rw [interior_Icc] at hx; rw [(hf x).deriv]; exact h x hx
  · refine Or.inr (strictAntiOn_of_deriv_neg (convex_Icc a c) hcont fun x hx => ?_)
    rw [interior_Icc] at hx; rw [(hf x).deriv]; exact h x hx

/-- The two-atom NPMLE position: `b ∈ (7/4, 2)` with `2 - b = (2 + b) e^{-4b}`, i.e.
`b = 2 tanh(2b)`. -/
lemma exists_b : ∃ b : ℝ, 7 / 4 < b ∧ b < 2 ∧ 2 - b = (2 + b) * Real.exp (-4 * b) := by
  set q : ℝ → ℝ := fun t => (2 - t) - (2 + t) * Real.exp (-4 * t)
  have hq : Continuous q := by fun_prop
  have h7 : 15 < Real.exp 7 := by
    have := Real.add_one_le_exp (7 / 2)
    have e : Real.exp 7 = Real.exp (7 / 2) * Real.exp (7 / 2) := by rw [← Real.exp_add]; norm_num
    rw [e]; nlinarith
  have hq1 : 0 < q (7 / 4) := by
    simp only [q]
    have e : Real.exp (-4 * (7 / 4)) = (Real.exp 7)⁻¹ := by rw [← Real.exp_neg]; norm_num
    rw [e]
    have := Real.exp_pos 7
    rw [show (2 : ℝ) - 7 / 4 - (2 + 7 / 4) * (Real.exp 7)⁻¹ = (Real.exp 7 - 15) / (4 * Real.exp 7)
      by field_simp; ring]
    exact div_pos (by linarith) (by positivity)
  have hq2 : q 2 < 0 := by
    simp only [q]; have := Real.exp_pos (-4 * 2); nlinarith
  obtain ⟨b, hb, hb0⟩ := intermediate_value_Ioo' (by norm_num : (7 / 4 : ℝ) ≤ 2) hq.continuousOn
    (show (0 : ℝ) ∈ Set.Ioo (q 2) (q (7 / 4)) from ⟨hq2, hq1⟩)
  exact ⟨b, hb.1, hb.2, by simp only [q] at hb0; linarith⟩

def xs2 : Fin 2 → ℝ := ![-2, 2]
def ps2 : Fin 2 → ℝ := ![1 / 2, 1 / 2]
def ys2 (b : ℝ) : Fin 2 → ℝ := ![-b, b]

/-- `G(z) = φ(2 + z) + φ(2 - z)`. -/
def G2 (z : ℝ) : ℝ := phi (2 + z) + phi (2 - z)

lemma G2_pos (z : ℝ) : 0 < G2 z := add_pos (phi_pos _) (phi_pos _)
lemma G2_neg (z : ℝ) : G2 (-z) = G2 z := by unfold G2; rw [add_comm]; ring_nf

lemma Dk_xs2 (b z : ℝ) : Dk xs2 ps2 (ys2 b) z = G2 z / G2 b := by
  simp only [Dk, Fin.sum_univ_two, xs2, ps2, ys2, Matrix.cons_val_zero, Matrix.cons_val_one, G2]
  rw [show (-2 : ℝ) - z = -(2 + z) by ring, show (-2 : ℝ) - -b = -(2 - b) by ring,
    show (-2 : ℝ) - b = -(2 + b) by ring, show (2 : ℝ) - -b = 2 + b by ring, phi_neg, phi_neg,
    phi_neg]
  have := phi_pos (2 + b); have := phi_pos (2 - b)
  field_simp
  push_cast
  ring

lemma Dk1_xs2 (b z : ℝ) : Dk1 xs2 ps2 (ys2 b) z
    = ((-2 - z) * phi (2 + z) + (2 - z) * phi (2 - z)) / G2 b := by
  simp only [Dk1, Fin.sum_univ_two, xs2, ps2, ys2, Matrix.cons_val_zero, Matrix.cons_val_one, G2]
  rw [show (-2 : ℝ) - z = -(2 + z) by ring, show (-2 : ℝ) - -b = -(2 - b) by ring,
    show (-2 : ℝ) - b = -(2 + b) by ring, show (2 : ℝ) - -b = 2 + b by ring, phi_neg, phi_neg,
    phi_neg]
  have := phi_pos (2 + b); have := phi_pos (2 - b)
  field_simp
  push_cast
  ring

lemma Dk2_xs2 (b z : ℝ) : Dk2 xs2 ps2 (ys2 b) z
    = (((2 + z) ^ 2 - 1) * phi (2 + z) + ((2 - z) ^ 2 - 1) * phi (2 - z)) / G2 b := by
  simp only [Dk2, Fin.sum_univ_two, xs2, ps2, ys2, Matrix.cons_val_zero, Matrix.cons_val_one, G2]
  rw [show (-2 : ℝ) - z = -(2 + z) by ring, show (-2 : ℝ) - -b = -(2 - b) by ring,
    show (-2 : ℝ) - b = -(2 + b) by ring, show (2 : ℝ) - -b = 2 + b by ring, phi_neg, phi_neg,
    phi_neg]
  have := phi_pos (2 + b); have := phi_pos (2 - b)
  field_simp
  push_cast
  ring

/-- K4 (`k = 2`): for `n = 2` and data `x = (-2, 2)`, the NPMLE is `½δ_{-b} + ½δ_b` with
`b ∈ (7/4, 2)`, `b = 2 tanh(2b)`, and it satisfies (II) and (III): `x ∈ G_2`. -/
theorem Gk_two_two_nonempty : (Loc.Gk 2 2).Nonempty := by
  obtain ⟨b, hb1, hb2, hroot⟩ := exists_b
  have hb0 : 0 < b := by linarith
  -- `φ(2 + b) (2 + b) = (2 - b) φ(2 - b)` (the critical-point equation)
  have F1 : (2 + b) * phi (2 + b) = (2 - b) * phi (2 - b) := by
    have h := phi_div (2 + b) (2 - b)
    rw [div_eq_iff (phi_pos _).ne'] at h
    rw [h, show (2 - b) ^ 2 / 2 - (2 + b) ^ 2 / 2 = -4 * b by ring, hroot]
    ring
  have hGb := G2_pos b
  -- values of `D`, `D'`, `D''`
  have D_b : Dk xs2 ps2 (ys2 b) b = 1 := by rw [Dk_xs2, div_self hGb.ne']
  have D_nb : Dk xs2 ps2 (ys2 b) (-b) = 1 := by rw [Dk_xs2, G2_neg, div_self hGb.ne']
  have D1_zero : ∀ z, Dk1 xs2 ps2 (ys2 b) z = 0 → z = -b ∨ z = 0 ∨ z = b := by
    intro z hz
    by_contra hne
    push Not at hne
    obtain ⟨h1, h2, h3⟩ := hne
    have hp : ∀ j, (0 : ℝ) ≤ ps2 j := fun j => by fin_cases j <;> norm_num [ps2]
    have : IsProbabilityMeasure (Meas.mixMeas ps2 (ys2 b)) :=
      Meas.isProbabilityMeasure_mixMeas _ ⟨hp, by simp [ps2]; norm_num⟩
    have hz0 : ∀ y, Dk1 xs2 ps2 (ys2 b) y = 0 → Meas.Dm1R xs2 (Meas.mixMeas ps2 (ys2 b)) y = 0 :=
      fun y hy => by rw [← Loc.Dk1_eq_Dm1R xs2 (ys2 b) hp]; exact hy
    have hzb : Dk1 xs2 ps2 (ys2 b) b = 0 := by
      rw [Dk1_xs2]; rw [show (-2 - b) * phi (2 + b) = -((2 + b) * phi (2 + b)) by ring, F1]; simp
    have hznb : Dk1 xs2 ps2 (ys2 b) (-b) = 0 := by
      rw [Dk1_xs2, show (2 : ℝ) + -b = 2 - b by ring, show (2 : ℝ) - -b = 2 + b by ring]
      rw [show (-2 - -b) * phi (2 - b) = -((2 - b) * phi (2 - b)) by ring, ← F1]; simp
    have hz00 : Dk1 xs2 ps2 (ys2 b) 0 = 0 := by rw [Dk1_xs2]; simp
    have hcard := Meas.card_zeros_Dm1R (by norm_num) xs2 (Meas.mixMeas ps2 (ys2 b))
      {z, -b, 0, b} (by
        intro y hy
        simp only [Finset.mem_insert, Finset.mem_singleton] at hy
        rcases hy with rfl | rfl | rfl | rfl
        · exact hz0 _ hz
        · exact hz0 _ hznb
        · exact hz0 _ hz00
        · exact hz0 _ hzb)
    have him : (univ.image xs2).card ≤ 2 := (card_image_le).trans (by simp)
    have h4 : ({z, -b, 0, b} : Finset ℝ).card = 4 := by
      rw [card_insert_of_notMem (by simp [h1, h2, h3]), card_insert_of_notMem
        (by simp; constructor <;> intro h <;> linarith), card_pair (by linarith)]
    omega
  -- `D(0) < 1` and `D(4) < 1`
  have h2b : 2 * phi 2 < phi (2 - b) := by
    have h := phi_div (2 - b) 2
    rw [div_eq_iff (phi_pos _).ne'] at h
    rw [h]
    have : 2 < Real.exp (2 ^ 2 / 2 - (2 - b) ^ 2 / 2) := by
      have h1 : (1 : ℝ) ≤ 2 ^ 2 / 2 - (2 - b) ^ 2 / 2 := by nlinarith
      have := Real.exp_one_gt_d9
      have := Real.exp_le_exp.2 h1
      linarith
    have := phi_pos 2
    nlinarith
  have D_0 : Dk xs2 ps2 (ys2 b) 0 < 1 := by
    rw [Dk_xs2, div_lt_one hGb]
    unfold G2; simp only [add_zero, sub_zero]
    have := phi_pos (2 + b)
    linarith
  have D_4 : Dk xs2 ps2 (ys2 b) 4 < 1 := by
    rw [Dk_xs2, div_lt_one hGb]
    unfold G2
    have h6 : phi 6 < phi 2 := by
      have h := phi_div 6 2
      rw [div_eq_iff (phi_pos _).ne'] at h
      rw [h]
      have : Real.exp (2 ^ 2 / 2 - 6 ^ 2 / 2) < 1 := by
        rw [← Real.exp_zero, Real.exp_lt_exp]; norm_num
      have := phi_pos 2
      nlinarith
    rw [show (2 : ℝ) - 4 = -2 by norm_num, phi_neg, show (2 : ℝ) + 4 = 6 by norm_num]
    have := phi_pos (2 + b)
    linarith
  -- monotonicity on `[0, b]` and `[b, ∞)`
  have hder : ∀ z, HasDerivAt (Dk xs2 ps2 (ys2 b)) (Dk1 xs2 ps2 (ys2 b) z) z :=
    fun z => (hasDerivAt_Dk xs2 ps2 (ys2 b) z).1
  have hcont : Continuous (Dk1 xs2 ps2 (ys2 b)) :=
    continuous_iff_continuousAt.2 fun z => (hasDerivAt_Dk xs2 ps2 (ys2 b) z).2.continuousAt
  have pos_lt : ∀ z, 0 < z → z ≠ b → Dk xs2 ps2 (ys2 b) z < 1 := by
    intro z hz hzb
    rcases lt_or_gt_of_ne hzb with hlt | hgt
    · rcases strictMono_or_anti hder hcont (a := 0) (c := b) (fun y hy h0 => by
          rcases D1_zero y h0 with h | h | h <;> [linarith [hy.1]; linarith [hy.1]; linarith [hy.2]])
        with hm | ha
      · rw [← D_b]; exact hm ⟨hz.le, hlt.le⟩ ⟨hb0.le, le_rfl⟩ hlt
      · exfalso
        have := ha ⟨le_rfl, hb0.le⟩ ⟨hb0.le, le_rfl⟩ hb0
        linarith
    · rcases strictMono_or_anti hder hcont (a := b) (c := z + 4) (fun y hy h0 => by
          rcases D1_zero y h0 with h | h | h <;> [linarith [hy.1]; linarith [hy.1]; linarith [hy.1]])
        with hm | ha
      · exfalso
        have := hm ⟨le_rfl, by linarith⟩ ⟨by linarith, by linarith⟩ (by linarith : b < 4)
        linarith
      · rw [← D_b]; exact ha ⟨le_rfl, by linarith⟩ ⟨hgt.le, by linarith⟩ hgt
  have D_lt : ∀ z, z ≠ -b → z ≠ b → Dk xs2 ps2 (ys2 b) z < 1 := by
    intro z h1 h2
    rcases lt_trichotomy z 0 with hz | hz | hz
    · have e : Dk xs2 ps2 (ys2 b) z = Dk xs2 ps2 (ys2 b) (-z) := by
        rw [Dk_xs2, Dk_xs2, G2_neg]
      rw [e]
      exact pos_lt (-z) (by linarith) (fun h => h1 (by linarith))
    · subst hz; exact D_0
    · exact pos_lt z hz h2
  have D_le : ∀ z, Dk xs2 ps2 (ys2 b) z ≤ 1 := by
    intro z
    by_cases h1 : z = -b
    · rw [h1, D_nb]
    by_cases h2 : z = b
    · rw [h2, D_b]
    exact (D_lt z h1 h2).le
  -- `D''(±b) < 0`
  have D2_b : Dk2 xs2 ps2 (ys2 b) b < 0 := by
    rw [Dk2_xs2, div_neg_iff]
    refine Or.inr ⟨?_, hGb⟩
    have h2b' : 0 < 2 + b := by linarith
    have key : (2 + b) * (((2 + b) ^ 2 - 1) * phi (2 + b) + ((2 - b) ^ 2 - 1) * phi (2 - b))
        = 4 * (3 - b ^ 2) * phi (2 - b) := by
      linear_combination ((2 + b) ^ 2 - 1) * F1
    have hneg : 4 * (3 - b ^ 2) * phi (2 - b) < 0 := by
      have := phi_pos (2 - b)
      have : 3 < b ^ 2 := by nlinarith
      nlinarith
    rw [← key] at hneg
    by_contra hc
    push Not at hc
    have := mul_nonneg h2b'.le hc
    linarith
  have D2_nb : Dk2 xs2 ps2 (ys2 b) (-b) < 0 := by
    have e : Dk2 xs2 ps2 (ys2 b) (-b) = Dk2 xs2 ps2 (ys2 b) b := by
      rw [Dk2_xs2, Dk2_xs2, show (2 : ℝ) + -b = 2 - b by ring, show (2 : ℝ) - -b = 2 + b by ring]
      ring
    rw [e]; exact D2_b
  -- assemble
  have hp : ∀ j, (0 : ℝ) ≤ ps2 j := fun j => by fin_cases j <;> norm_num [ps2]
  have hDm : Meas.Dm xs2 (Meas.mixMeas ps2 (ys2 b)) = Dk xs2 ps2 (ys2 b) :=
    (Loc.Dk_eq_Dm xs2 (ys2 b) hp).symm
  have hD1 : Meas.Dm1R xs2 (Meas.mixMeas ps2 (ys2 b)) = Dk1 xs2 ps2 (ys2 b) :=
    (Loc.Dk1_eq_Dm1R xs2 (ys2 b) hp).symm
  have hprob : IsProbabilityMeasure (Meas.mixMeas ps2 (ys2 b)) :=
    Meas.isProbabilityMeasure_mixMeas _ ⟨hp, by simp [ps2]; norm_num⟩
  refine ⟨xs2, Meas.mixMeas ps2 (ys2 b), hprob, fun ν hν => ?_, ys2 b, ?_, ?_, ?_, ?_⟩
  · refine Meas.sufficiency (by norm_num) xs2 _ (fun z => ?_) ν
    rw [hDm]; exact D_le z
  · intro i j hij
    fin_cases i <;> fin_cases j <;> simp [ys2] at hij ⊢ <;> linarith
  · exact Loc.support_mixMeas (ys2 b) fun j => by fin_cases j <;> norm_num [ps2]
  · intro z hz
    rw [hDm]
    refine D_lt z (fun h => hz ⟨0, by simp [ys2, h]⟩) (fun h => hz ⟨1, by simp [ys2, h]⟩)
  · intro j
    rw [hD1]
    fin_cases j
    · exact ⟨_, D2_nb, by simpa [ys2] using (hasDerivAt_Dk xs2 ps2 (ys2 b) (-b)).2⟩
    · exact ⟨_, D2_b, by simpa [ys2] using (hasDerivAt_Dk xs2 ps2 (ys2 b) b).2⟩

/-- K4 (unconditional `obs:transicion`, `n = 2`): the sets `G_k` do not cover `ℝ²`; some data
set `X ∈ ℝ²` has an NPMLE violating (II) or (III). -/
theorem not_cover_two : ⋃ k, Loc.Gk 2 k ≠ Set.univ :=
  Loc.obs_transicion' (by norm_num) (by norm_num : (1 : ℕ) ≠ 2) Gk_two_one_nonempty
    Gk_two_two_nonempty

end Transition

/-! ### K5: `lema:ceros`, general degree (distinct zeros) -/

section ZerosGeneral

open Polynomial

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- `F(y) = ∑_l q_l(y) e^{ξ_l y}` with polynomial coefficients. -/
def pexp (ξ : ι → ℝ) (q : ι → ℝ[X]) (y : ℝ) : ℝ := ∑ l, (q l).eval y * Real.exp (ξ l * y)

/-- `deg q + 1`, and `0` for `q = 0` (the minimal admissible `d` of `lema:ceros`). -/
def pwt (q : ℝ[X]) : ℕ := if q = 0 then 0 else q.natDegree + 1

/-- Degree budget `∑_l pwt(q_l)`. -/
def pbudget (q : ι → ℝ[X]) : ℕ := ∑ l, pwt (q l)

lemma pwt_pos {q : ℝ[X]} (hq : q ≠ 0) : 1 ≤ pwt q := by simp [pwt, hq]

lemma pwt_le_pbudget (q : ι → ℝ[X]) (l : ι) : pwt (q l) ≤ pbudget q :=
  single_le_sum (f := fun l => pwt (q l)) (fun _ _ => Nat.zero_le _) (mem_univ l)

lemma hasDerivAt_pexp (ξ : ι → ℝ) (q : ι → ℝ[X]) (y : ℝ) :
    HasDerivAt (pexp ξ q) (pexp ξ (fun l => derivative (q l) + C (ξ l) * q l) y) y := by
  unfold pexp
  refine (HasDerivAt.fun_sum fun l (_ : l ∈ univ) =>
    ((q l).hasDerivAt y).fun_mul (((hasDerivAt_id' (x := y)).const_mul (ξ l)).exp))
    |>.congr_deriv ?_
  refine sum_congr rfl fun l _ => ?_
  simp only [eval_add, eval_mul, eval_C]
  ring

lemma pexp_shift (ξ : ι → ℝ) (q : ι → ℝ[X]) (s y : ℝ) :
    pexp (fun l => ξ l - s) q y = Real.exp (-(s * y)) * pexp ξ q y := by
  unfold pexp
  rw [mul_sum]
  refine sum_congr rfl fun l _ => ?_
  rw [mul_left_comm, ← Real.exp_add]
  congr 2; ring

/-- For `c ≠ 0`, `q ↦ q' + c q` preserves `q ≠ 0` and the degree. -/
lemma natDegree_deriv_add {q : ℝ[X]} (hq : q ≠ 0) {c : ℝ} (hc : c ≠ 0) :
    derivative q + C c * q ≠ 0 ∧ (derivative q + C c * q).natDegree = q.natDegree := by
  have hcoeff : (derivative q + C c * q).coeff q.natDegree = c * q.leadingCoeff := by
    rw [coeff_add, coeff_derivative, coeff_C_mul,
      coeff_eq_zero_of_natDegree_lt (Nat.lt_succ_self _), zero_mul, zero_add]
    rfl
  have hne : (derivative q + C c * q).coeff q.natDegree ≠ 0 := by
    rw [hcoeff]; exact mul_ne_zero hc (leadingCoeff_ne_zero.2 hq)
  have hle : (derivative q + C c * q).natDegree ≤ q.natDegree :=
    natDegree_add_le_of_degree_le (natDegree_derivative_le q |>.trans (Nat.sub_le _ _))
      (natDegree_C_mul_le c q)
  refine ⟨fun h => hne (by rw [h, coeff_zero]), natDegree_eq_of_le_of_coeff_ne_zero hle hne⟩

lemma pwt_deriv_add {q : ℝ[X]} {c : ℝ} (hc : c ≠ 0) : pwt (derivative q + C c * q) = pwt q := by
  by_cases hq : q = 0
  · subst hq; simp [pwt]
  obtain ⟨h1, h2⟩ := natDegree_deriv_add hq hc
  simp [pwt, hq, h1, h2]

lemma pwt_deriv_lt {q : ℝ[X]} (hq : q ≠ 0) : pwt (derivative q) + 1 ≤ pwt q := by
  unfold pwt
  simp only [hq, ↓reduceIte]
  split_ifs with h
  · omega
  · have : q.natDegree ≠ 0 := fun h0 => h (derivative_of_natDegree_zero h0)
    have := natDegree_derivative_lt this
    omega

/-- Rolle induction on the budget (`lema:ceros`, general degree, distinct zeros). -/
lemma pexp_aux (b : ℕ) : ∀ (ξ : ι → ℝ) (q : ι → ℝ[X]), Function.Injective ξ → pbudget q ≤ b →
    (∃ l, q l ≠ 0) → ∀ (M : ℕ) (z : Fin M → ℝ), StrictMono z →
    (∀ j, pexp ξ q (z j) = 0) → M < pbudget q := by
  induction b with
  | zero =>
    intro ξ q _ hb ⟨l, hl⟩
    have := (pwt_pos hl).trans (pwt_le_pbudget q l)
    omega
  | succ b ih =>
    intro ξ q hξ hb ⟨l₀, hl₀⟩ M z hz h0
    have hpos : 1 ≤ pbudget q := (pwt_pos hl₀).trans (pwt_le_pbudget q l₀)
    have hne : ∀ l, l ≠ l₀ → ξ l - ξ l₀ ≠ 0 := fun l hl => sub_ne_zero.2 fun h => hl (hξ h)
    have hξ' : Function.Injective (fun l => ξ l - ξ l₀) := fun a a' h => hξ (sub_left_inj.1 h)
    set q' : ι → ℝ[X] := fun l => derivative (q l) + C (ξ l - ξ l₀) * q l
    have hb' : pbudget q' + 1 ≤ pbudget q := by
      unfold pbudget
      rw [← add_sum_erase _ _ (mem_univ l₀), ← add_sum_erase _ _ (mem_univ l₀)]
      have h1 : pwt (q' l₀) + 1 ≤ pwt (q l₀) := by
        simp only [q', sub_self, map_zero, zero_mul, add_zero]
        exact pwt_deriv_lt hl₀
      have h2 : ∑ l ∈ univ.erase l₀, pwt (q' l) = ∑ l ∈ univ.erase l₀, pwt (q l) :=
        sum_congr rfl fun l hl => pwt_deriv_add (hne l (ne_of_mem_erase hl))
      omega
    have hG : ∀ j, pexp (fun l => ξ l - ξ l₀) q (z j) = 0 := fun j => by
      rw [pexp_shift, h0, mul_zero]
    by_cases hall : ∃ l, q' l ≠ 0
    · cases M with
      | zero => omega
      | succ k =>
        obtain ⟨w, hw, -, hw0⟩ := rolle_fin (hasDerivAt_pexp _ q) z hz hG
        have := ih _ _ hξ' (by omega) hall k w hw hw0
        omega
    · push Not at hall
      have hother : ∀ l, l ≠ l₀ → q l = 0 := fun l hl => by
        by_contra hq
        exact (natDegree_deriv_add hq (hne l hl)).1 (hall l)
      have hd : derivative (q l₀) = 0 := by simpa [q'] using hall l₀
      have hconst : q l₀ = C ((q l₀).coeff 0) :=
        eq_C_of_natDegree_eq_zero (derivative_eq_zero.1 hd)
      cases M with
      | zero => omega
      | succ k =>
        exfalso
        have h := h0 0
        unfold pexp at h
        rw [sum_eq_single l₀ (fun l _ hl => by rw [hother l hl, eval_zero, zero_mul])
          (by simp), hconst, eval_C] at h
        have hc0 : (q l₀).coeff 0 ≠ 0 := fun h' => hl₀ (by rw [hconst, h', map_zero])
        exact hc0 ((mul_eq_zero.1 h).resolve_right (Real.exp_pos _).ne')

/-- K5 (`lema:ceros`, general degree, DISTINCT zeros only): let `ξ_1, …, ξ_k` be distinct,
`d_l ≥ 1`, and `q_l` real polynomials, not all zero, with `deg q_l < d_l` (`natDegree q_l < d_l`
for `q_l ≠ 0`). Then `F(y) = ∑_l q_l(y) e^{ξ_l y}` has at most `∑_l d_l - 1` distinct real
zeros: every finite set of zeros has at most that many elements. (Multiplicities are not
counted.) -/
theorem pexp_card_le (ξ : ι → ℝ) (q : ι → ℝ[X]) (hξ : Function.Injective ξ)
    (hne : ∃ l, q l ≠ 0) (d : ι → ℕ)
    (hdeg : ∀ l, q l ≠ 0 → (q l).natDegree < d l) (S : Finset ℝ)
    (hS : ∀ y ∈ S, pexp ξ q y = 0) : S.card ≤ ∑ l, d l - 1 := by
  have h := pexp_aux _ ξ q hξ le_rfl hne S.card _ (S.orderEmbOfFin rfl).strictMono
    fun j => hS _ (S.orderEmbOfFin_mem rfl j)
  have : pbudget q ≤ ∑ l, d l := sum_le_sum fun l _ => by
    unfold pwt; split_ifs with hq
    · exact Nat.zero_le _
    · have := hdeg l hq; omega
  omega

end ZerosGeneral

end Tanda4

end Npmle

end
