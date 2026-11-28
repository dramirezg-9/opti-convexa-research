import NpmleLean.Measure
import NpmleLean.Close
import NpmleLean.Unique

/-!
# Tanda 1: finite mixtures, EM, PDHG steps, reductions

* T0: gradient of `y ↦ φ(x - y)`.
* T1 (`obs:lectura`), T2 (`prop:criticos`), T3 (EM in `sec:kfijo`): finite mixtures.
* T4 (after `prop:gap`): `sup D` is attained in `K = conv{x_i}`.
* T5 (Observación in `sec:kfijo`): certificate for `k`-atomic stationary points.
* T6 (`eq:pdhg-nu`, `eq:pdhg-w`): the two PDHG steps as exact maximizers.
* T7 ("Geometría entrópica"): entropic step vs EM step, Gibbs form of the KL-prox step.
* T8 (Observación after `eq:ell`): known covariance by a linear change of variables.
* T9 ("Aceleración"): strong convexity of `F*` on the box `ν_i ≤ 1/max_j A_ij`.
-/

open Finset Filter Topology MeasureTheory InnerProductSpace

noncomputable section

set_option linter.unusedSectionVars false

namespace Npmle.Meas

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E]

/-- A gradient from a Fréchet derivative given by its values on vectors. -/
lemma hasGradientAt_of_hasFDerivAt {f : E → ℝ} {L : E →L[ℝ] ℝ} {g y : E}
    (hf : HasFDerivAt f L y) (h : ∀ v, L v = inner ℝ g v) : HasGradientAt f g y := by
  rw [hasGradientAt_iff_hasFDerivAt]
  convert hf using 1
  ext v
  rw [toDual_apply_apply, h]

/-! ### T0 -/

/-- T0: `y ↦ φ(a - y)` has Fréchet derivative `v ↦ φ(a - y) ⟨a - y, v⟩` at `y`. -/
theorem hasFDerivAt_φ_sub (a y : E) :
    HasFDerivAt (fun z : E => φ (a - z)) (φ (a - y) • innerSL ℝ (a - y)) y := by
  have hf : HasFDerivAt (fun z : E => a - z) (-ContinuousLinearMap.id ℝ E) y := by
    simpa using (hasFDerivAt_id y).const_sub a
  have h := (((hf.norm_sq.neg).mul_const (1 / 2 : ℝ)).exp).const_mul (kc E)
  unfold φ
  convert h using 1
  · funext z; simp only [Pi.neg_apply]; ring_nf
  · ext v
    simp
    ring_nf

/-- T0 (gradient form): `∇_y φ(a - y) = (a - y) φ(a - y)`. -/
theorem hasGradientAt_φ_sub (a y : E) :
    HasGradientAt (fun z : E => φ (a - z)) (φ (a - y) • (a - y)) y :=
  hasGradientAt_of_hasFDerivAt (hasFDerivAt_φ_sub a y) fun v => by
    simp [real_inner_smul_left, inner_sub_left]

/-! ### T1 (`obs:lectura`) -/

variable {n k : ℕ}

/-- Gradient of `z ↦ (1/n) ∑ φ(x_i - z) / c_i` for arbitrary constants `c_i`. -/
theorem hasGradientAt_sum_φ_div (x : Fin n → E) (c : Fin n → ℝ) (z : E) :
    HasGradientAt (fun z => (1 / n : ℝ) * ∑ i, φ (x i - z) / c i)
      ((1 / n : ℝ) • ∑ i, (φ (x i - z) / c i) • (x i - z)) z := by
  have h := (HasFDerivAt.fun_sum (u := univ) fun i _ =>
    (hasFDerivAt_φ_sub (x i) z).mul_const (c i)⁻¹).const_mul (1 / n : ℝ)
  simp only [div_eq_mul_inv] at h ⊢
  refine hasGradientAt_of_hasFDerivAt h fun v => ?_
  simp only [smul_apply, sum_apply, inner_smul_left,
    sum_inner, smul_eq_mul, innerSL_apply_apply, RCLike.conj_to_real, mul_sum]
  exact sum_congr rfl fun i _ => by
    ring

/-- Weights `w_i(z) = φ(x_i - z) / P_μ(x_i)`. -/
def wm (x : Fin n → E) (μ : Measure E) (i : Fin n) (z : E) : ℝ := φ (x i - z) / Pm μ (x i)

/-- `∇D_μ(z) = (1/n) ∑_i (x_i - z) w_i(z)`. -/
def gradDm (x : Fin n → E) (μ : Measure E) (z : E) : E :=
  (1 / n : ℝ) • ∑ i, wm x μ i z • (x i - z)

/-- T1 (second display of `obs:lectura`): `D_μ` has gradient `(1/n) ∑_i (x_i - z) w_i(z)` at every
`z`, for any measure `μ`. -/
theorem hasGradientAt_Dm (x : Fin n → E) (μ : Measure E) (z : E) :
    HasGradientAt (Dm x μ) (gradDm x μ z) z :=
  hasGradientAt_sum_φ_div x (fun i => Pm μ (x i)) z

/-- Algebra of the mean-shift fixed point. -/
lemma smul_sum_sub_eq_zero_iff (hn : 0 < n) (x : Fin n → E) (w : Fin n → ℝ) (z : E)
    (hw : 0 < ∑ i, w i) :
    (1 / n : ℝ) • ∑ i, w i • (x i - z) = 0 ↔ z = (∑ i, w i)⁻¹ • ∑ i, w i • x i := by
  have hn' : (1 / n : ℝ) ≠ 0 := by simp; exact_mod_cast hn.ne'
  have e : ∑ i, w i • (x i - z) = ∑ i, w i • x i - (∑ i, w i) • z := by
    simp only [smul_sub, sum_sub_distrib, sum_smul]
  rw [smul_eq_zero, or_iff_right hn', e, sub_eq_zero]
  constructor
  · intro h; rw [h, smul_smul, inv_mul_cancel₀ hw.ne', one_smul]
  · intro h; rw [h, smul_smul, mul_inv_cancel₀ hw.ne', one_smul]

/-- T1 (`obs:lectura`, fixed point): for a probability measure `μ` and `n > 0`,
`∑_i w_i(z) > 0` and `∇D_μ(z) = 0 ↔ z = ∑_i w_i(z) x_i / ∑_i w_i(z)`. -/
theorem gradDm_eq_zero_iff (hn : 0 < n) (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ]
    (z : E) :
    0 < ∑ i, wm x μ i z ∧
      (gradDm x μ z = 0 ↔ z = (∑ i, wm x μ i z)⁻¹ • ∑ i, wm x μ i z • x i) := by
  have hw : 0 < ∑ i, wm x μ i z :=
    sum_pos (fun i _ => div_pos (φ_pos _) (Pm_pos μ _)) ⟨⟨0, hn⟩, mem_univ _⟩
  exact ⟨hw, smul_sum_sub_eq_zero_iff hn x _ z hw⟩

/-! #### Finite mixtures `π = ∑_j p_j δ_{y_j}` -/

/-- Kernel matrix `A_ij = φ(x_i - y_j)`; `Npmle.P (Akern x y) p i = ∑_j φ(x_i - y_j) p_j` is
`P_π(x_i)` and `Npmle.ell (Akern x y) p` is `ℓ_X(π)`. -/
def Akern (x : Fin n → E) (y : Fin k → E) : Fin n → Fin k → ℝ := fun i j => φ (x i - y j)

/-- `D_{π,X}(z) = (1/n) ∑_i φ(x_i - z) / P_π(x_i)` for `π = ∑_j p_j δ_{y_j}`. -/
def Df (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E) (z : E) : ℝ :=
  (1 / n) * ∑ i, φ (x i - z) / P (Akern x y) p i

/-- Weights `w_i(z) = φ(x_i - z) / P_π(x_i)`. -/
def wf (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E) (i : Fin n) (z : E) : ℝ :=
  φ (x i - z) / P (Akern x y) p i

/-- `∇D_{π,X}(z) = (1/n) ∑_i (x_i - z) w_i(z)`. -/
def gradDf (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E) (z : E) : E :=
  (1 / n : ℝ) • ∑ i, wf x p y i z • (x i - z)

/-- The grid form `D(p)_j` of `Basic.lean` with `A = Akern x y` is `D_{π,X}(y_j)`. -/
lemma D_Akern (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E) (j : Fin k) :
    D (Akern x y) p j = Df x p y (y j) := rfl

/-- `D_{π,X}` has gradient `∇D_{π,X}(z)` everywhere. -/
theorem hasGradientAt_Df (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E) (z : E) :
    HasGradientAt (Df x p y) (gradDf x p y z) z :=
  hasGradientAt_sum_φ_div x (fun i => P (Akern x y) p i) z

/-- `P_π(x_i)` after moving atom `j` to `z`. -/
lemma P_update [DecidableEq (Fin k)] (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E) (j : Fin k)
    (z : E) (i : Fin n) :
    P (Akern x (Function.update y j z)) p i
      = (∑ l ∈ univ.erase j, φ (x i - y l) * p l) + φ (x i - z) * p j := by
  rw [P, ← add_sum_erase _ _ (mem_univ j), add_comm]
  simp only [Akern, Function.update_self]
  congr 1
  exact sum_congr rfl fun l hl => by rw [Function.update_of_ne (ne_of_mem_erase hl)]

/-- T1 (`obs:lectura`, first display): if `P_π(x_i) > 0` for all `i`, the gradient of
`ℓ_X(∑_l p_l δ_{y_l})` with respect to the position `y_j` is `p_j ∇D_{π,X}(y_j)`. -/
theorem hasGradientAt_ell_pos [DecidableEq (Fin k)] (x : Fin n → E) (p : Fin k → ℝ)
    (y : Fin k → E) (hP : ∀ i, 0 < P (Akern x y) p i) (j : Fin k) :
    HasGradientAt (fun z => ell (Akern x (Function.update y j z)) p) (p j • gradDf x p y (y j))
      (y j) := by
  have hval : ∀ i, (∑ l ∈ univ.erase j, φ (x i - y l) * p l) + φ (x i - y j) * p j
      = P (Akern x y) p i := fun i => by
    rw [← P_update, Function.update_eq_self]
  have h := (HasFDerivAt.fun_sum (u := univ) fun i _ =>
    (((hasFDerivAt_φ_sub (x i) (y j)).mul_const (p j)).const_add
      (∑ l ∈ univ.erase j, φ (x i - y l) * p l)).log
      (by rw [hval]; exact (hP i).ne')).const_mul (1 / n : ℝ)
  simp only [ell, P_update]
  refine hasGradientAt_of_hasFDerivAt h fun v => ?_
  simp only [gradDf, wf, smul_apply, sum_apply,
    inner_smul_left, sum_inner, smul_eq_mul, RCLike.conj_to_real, mul_sum, hval]
  exact sum_congr rfl fun i _ => by
    simp only [innerSL_apply_apply]
    ring

/-- `P_π(x_i) > 0` when `p ≥ 0` has a positive entry. -/
lemma P_Akern_pos (x : Fin n → E) {p : Fin k → ℝ} (y : Fin k → E) (hp : ∀ j, 0 ≤ p j)
    (hp' : ∃ j, 0 < p j) (i : Fin n) : 0 < P (Akern x y) p i := by
  obtain ⟨j, hj⟩ := hp'
  exact sum_pos' (fun l _ => mul_nonneg (φ_pos _).le (hp l)) ⟨j, mem_univ _, mul_pos (φ_pos _) hj⟩

/-- The measure `π = ∑_j p_j δ_{y_j}`. -/
def mixMeas (p : Fin k → ℝ) (y : Fin k → E) : Measure E :=
  ∑ j, ENNReal.ofReal (p j) • Measure.dirac (y j)

/-- Bridge: for `p ≥ 0`, `P_π(a) = ∑_j p_j φ(a - y_j)` with `π = mixMeas p y`. -/
lemma Pm_mixMeas {p : Fin k → ℝ} (y : Fin k → E) (hp : ∀ j, 0 ≤ p j) (a : E) :
    Pm (mixMeas p y) a = ∑ j, p j * φ (a - y j) := by
  unfold Pm mixMeas
  rw [integral_finsetSum_measure fun j _ =>
    (integrable_φ (Measure.dirac (y j)) a).smul_measure ENNReal.ofReal_ne_top]
  refine sum_congr rfl fun j _ => ?_
  rw [integral_smul_measure, integral_dirac, ENNReal.toReal_ofReal (hp j), smul_eq_mul]

/-- Bridge: for `p ≥ 0`, the grid quantities with `A = Akern x y` are those of the measure
`mixMeas p y`: `P`, `ℓ` and `D` agree with `Pm`, `ellm` and `Dm`. -/
lemma mixMeas_bridge (x : Fin n → E) {p : Fin k → ℝ} (y : Fin k → E) (hp : ∀ j, 0 ≤ p j) :
    (∀ i, P (Akern x y) p i = Pm (mixMeas p y) (x i)) ∧
    ell (Akern x y) p = ellm x (mixMeas p y) ∧ Df x p y = Dm x (mixMeas p y) := by
  have h : ∀ i, P (Akern x y) p i = Pm (mixMeas p y) (x i) := fun i => by
    rw [Pm_mixMeas y hp, P]; exact sum_congr rfl fun j _ => mul_comm _ _
  refine ⟨h, by simp only [ell, ellm, h], funext fun z => by simp only [Df, Dm, h]⟩

/-- `mixMeas p y` is a probability measure for `p` in the simplex. -/
lemma isProbabilityMeasure_mixMeas {p : Fin k → ℝ} (y : Fin k → E) (hp : Simplex p) :
    IsProbabilityMeasure (mixMeas p y) := by
  constructor
  simp only [mixMeas, FunLike.coe_sum, Finset.sum_apply, FunLike.coe_smul, Pi.smul_apply,
    measure_univ, smul_eq_mul, mul_one]
  rw [← ENNReal.ofReal_sum_of_nonneg fun j _ => hp.1 j, hp.2, ENNReal.ofReal_one]

/-- Bridge: for `p ≥ 0`, `w_i` and `∇D_{π,X}` of the finite mixture are those of `mixMeas p y`
(so `gradDm_eq_zero_iff` applies to `gradDf` when `p ∈ Δ_k`). -/
lemma gradDf_eq (x : Fin n → E) {p : Fin k → ℝ} (y : Fin k → E) (hp : ∀ j, 0 ≤ p j) :
    wf x p y = wm x (mixMeas p y) ∧ gradDf x p y = gradDm x (mixMeas p y) := by
  have hw : wf x p y = wm x (mixMeas p y) := by
    funext i z; simp only [wf, wm, (mixMeas_bridge x y hp).1 i]
  exact ⟨hw, funext fun z => by simp only [gradDf, gradDm, hw]⟩

/-! ### T2 (`prop:criticos`) -/

/-- `ℓ̃(s, y) = (1/n) ∑_i log(∑_j e^{s_j} φ(x_i - y_j)) - ∑_j e^{s_j}` (`sec:kant`). -/
def ellTilde (x : Fin n → E) (s : Fin k → ℝ) (y : Fin k → E) : ℝ :=
  (1 / n) * ∑ i, Real.log (∑ j, Real.exp (s j) * φ (x i - y j)) - ∑ j, Real.exp (s j)

lemma ellTilde_eq (x : Fin n → E) (s : Fin k → ℝ) (y : Fin k → E) :
    ellTilde x s y = ell (Akern x y) (fun j => Real.exp (s j)) - ∑ j, Real.exp (s j) := by
  simp only [ellTilde, ell, P, Akern, mul_comm (Real.exp _)]

/-- T2 (`prop:criticos`, first formula): `∂_{s_j} ℓ̃ = p_j (D_{π,X}(y_j) - 1)`, `p = e^s`. -/
theorem hasDerivAt_ellTilde_s [DecidableEq (Fin k)] (x : Fin n → E) (s : Fin k → ℝ)
    (y : Fin k → E) (j : Fin k) :
    HasDerivAt (fun t => ellTilde x (Function.update s j t) y)
      (Real.exp (s j) * (Df x (fun l => Real.exp (s l)) y (y j) - 1)) (s j) := by
  have hk : 0 < k := Fin.pos j
  set p : Fin k → ℝ := fun l => Real.exp (s l)
  have hP : ∀ i, 0 < P (Akern x y) p i :=
    P_Akern_pos x y (fun l => (Real.exp_pos _).le) ⟨j, Real.exp_pos _⟩
  have e1 : ∀ (t : ℝ) (i : Fin n), ∑ l, Real.exp (Function.update s j t l) * φ (x i - y l)
      = (∑ l ∈ univ.erase j, Real.exp (s l) * φ (x i - y l)) + Real.exp t * φ (x i - y j) :=
    fun t i => by
      rw [← add_sum_erase _ _ (mem_univ j), add_comm, Function.update_self]
      congr 1
      exact sum_congr rfl fun l hl => by rw [Function.update_of_ne (ne_of_mem_erase hl)]
  have e2 : ∀ t : ℝ, ∑ l, Real.exp (Function.update s j t l)
      = (∑ l ∈ univ.erase j, Real.exp (s l)) + Real.exp t := fun t => by
    rw [← add_sum_erase _ _ (mem_univ j), add_comm, Function.update_self]
    congr 1
    exact sum_congr rfl fun l hl => by rw [Function.update_of_ne (ne_of_mem_erase hl)]
  have hval : ∀ i, (∑ l ∈ univ.erase j, Real.exp (s l) * φ (x i - y l))
      + Real.exp (s j) * φ (x i - y j) = P (Akern x y) p i := fun i => by
    rw [← e1, Function.update_eq_self]; simp only [P, Akern, p, mul_comm (Real.exp _)]
  have h := ((HasDerivAt.fun_sum (u := univ) fun i _ =>
    ((((Real.hasDerivAt_exp (s j)).mul_const (φ (x i - y j))).const_add
      (∑ l ∈ univ.erase j, Real.exp (s l) * φ (x i - y l))).log
      (by rw [hval]; exact (hP i).ne'))).const_mul (1 / n : ℝ)).sub
    ((Real.hasDerivAt_exp (s j)).const_add (∑ l ∈ univ.erase j, Real.exp (s l)))
  simp only [ellTilde, e1, e2]
  convert h using 1
  simp only [hval, Df, mul_sub, mul_one, mul_sum]
  congr 1
  exact sum_congr rfl fun i _ => by field_simp

/-- T2 (`prop:criticos`, second formula): `∇_{y_j} ℓ̃ = p_j ∇D_{π,X}(y_j)`, `p = e^s`. -/
theorem hasGradientAt_ellTilde_y [DecidableEq (Fin k)] (x : Fin n → E) (s : Fin k → ℝ)
    (y : Fin k → E) (j : Fin k) :
    HasGradientAt (fun z => ellTilde x s (Function.update y j z))
      (Real.exp (s j) • gradDf x (fun l => Real.exp (s l)) y (y j)) (y j) := by
  have h := (hasGradientAt_ell_pos x (fun l => Real.exp (s l)) y
    (P_Akern_pos x y (fun l => (Real.exp_pos _).le) ⟨j, Real.exp_pos _⟩) j).hasFDerivAt.sub_const
    (∑ l, Real.exp (s l))
  simp only [ellTilde_eq]
  exact h

/-- T2 (`prop:criticos`, critical points): if all partial derivatives of `ℓ̃` vanish at `(s, y)`
(`n, k > 0`), then with `p = e^s`: `∑_j p_j = 1`, `D_{π,X}(y_j) = 1` and `∇D_{π,X}(y_j) = 0`. -/
theorem ellTilde_critical [DecidableEq (Fin k)] (hn : 0 < n) (hk : 0 < k) (x : Fin n → E)
    (s : Fin k → ℝ) (y : Fin k → E)
    (hs : ∀ j, HasDerivAt (fun t => ellTilde x (Function.update s j t) y) 0 (s j))
    (hy : ∀ j, HasGradientAt (fun z => ellTilde x s (Function.update y j z)) 0 (y j)) :
    ∑ j, Real.exp (s j) = 1 ∧ ∀ j, Df x (fun l => Real.exp (s l)) y (y j) = 1 ∧
      gradDf x (fun l => Real.exp (s l)) y (y j) = 0 := by
  set p : Fin k → ℝ := fun l => Real.exp (s l)
  have h1 : ∀ j, p j * (Df x p y (y j) - 1) = 0 := fun j =>
    (hasDerivAt_ellTilde_s x s y j).unique (hs j)
  have h2 : ∀ j, p j • gradDf x p y (y j) = 0 := fun j =>
    (hasGradientAt_ellTilde_y x s y j).unique (hy j)
  have hP : ∀ i, 0 < P (Akern x y) p i :=
    P_Akern_pos x y (fun l => (Real.exp_pos _).le) ⟨⟨0, hk⟩, Real.exp_pos _⟩
  refine ⟨crit_sum_one hn hP h1, fun j => ⟨?_, ?_⟩⟩
  · have := (mul_eq_zero.1 (h1 j)).resolve_left (Real.exp_pos _).ne'
    linarith
  · exact (smul_eq_zero.1 (h2 j)).resolve_left (Real.exp_pos _).ne'

/-- T2 (`prop:criticos`, critical points, Fréchet form): if `(s, y) ↦ ℓ̃(s, y)` has zero
Fréchet derivative at `(s, y)` (`n, k > 0`), the same conclusions hold. -/
theorem ellTilde_critical_fderiv (hn : 0 < n) (hk : 0 < k)
    (x : Fin n → E) (s : Fin k → ℝ) (y : Fin k → E)
    (h : HasFDerivAt (fun q : (Fin k → ℝ) × (Fin k → E) => ellTilde x q.1 q.2)
      (0 : ((Fin k → ℝ) × (Fin k → E)) →L[ℝ] ℝ) (s, y)) :
    ∑ j, Real.exp (s j) = 1 ∧ ∀ j, Df x (fun l => Real.exp (s l)) y (y j) = 1 ∧
      gradDf x (fun l => Real.exp (s l)) y (y j) = 0 := by
  classical
  refine ellTilde_critical hn hk x s y (fun j => ?_) (fun j => ?_)
  · have hc : HasDerivAt (fun t : ℝ => (Function.update s j t, y))
        ((Pi.single j (1 : ℝ) : Fin k → ℝ), (0 : Fin k → E)) (s j) :=
      (hasDerivAt_update s j (s j)).prodMk (hasDerivAt_const (s j) y)
    have h1 : HasFDerivAt (fun q : (Fin k → ℝ) × (Fin k → E) => ellTilde x q.1 q.2)
        (0 : ((Fin k → ℝ) × (Fin k → E)) →L[ℝ] ℝ) (Function.update s j (s j), y) := by
      rwa [Function.update_eq_self]
    have h' := h1.comp_hasDerivAt (s j) hc
    rw [zero_apply] at h'
    exact h'
  · have hc : HasFDerivAt (fun z : E => (s, Function.update y j z))
        ((0 : E →L[ℝ] (Fin k → ℝ)).prod (.pi (Pi.single j (.id ℝ E)))) (y j) :=
      (hasFDerivAt_const s (y j)).prodMk (hasFDerivAt_update y (y j))
    have h1 : HasFDerivAt (fun q : (Fin k → ℝ) × (Fin k → E) => ellTilde x q.1 q.2)
        (0 : ((Fin k → ℝ) × (Fin k → E)) →L[ℝ] ℝ) (s, Function.update y j (y j)) := by
      rwa [Function.update_eq_self]
    have h' := h1.comp (y j) hc
    rw [ContinuousLinearMap.zero_comp] at h'
    exact hasGradientAt_of_hasFDerivAt h' fun v => by simp

/-! ### T3 (EM in `sec:kfijo`) -/

/-- Posterior `r_ij = p_j φ(x_i - y_j) / P_π(x_i)`. -/
def resp (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E) (i : Fin n) (j : Fin k) : ℝ :=
  p j * φ (x i - y j) / P (Akern x y) p i

/-- T3: the EM weight update `(1/n) ∑_i r_ij` equals `p_j D_{π,X}(y_j)`. -/
theorem em_weight_eq (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E) (j : Fin k) :
    (1 / n : ℝ) * ∑ i, resp x p y i j = p j * Df x p y (y j) := by
  simp only [resp, Df, mul_sum]
  exact sum_congr rfl fun i _ => by ring

/-- `r_ij = p_j w_i(y_j)`. -/
lemma resp_eq (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E) (i : Fin n) (j : Fin k) :
    resp x p y i j = p j * wf x p y i (y j) := by
  simp only [resp, wf]; ring

/-- T3: for `p_j ≠ 0`, the EM position update `∑_i r_ij x_i / ∑_i r_ij` equals
`∑_i w_i(y_j) x_i / ∑_i w_i(y_j)`. -/
theorem em_position_eq (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E) (j : Fin k)
    (hpj : p j ≠ 0) :
    (∑ i, resp x p y i j)⁻¹ • ∑ i, resp x p y i j • x i
      = (∑ i, wf x p y i (y j))⁻¹ • ∑ i, wf x p y i (y j) • x i := by
  have hV : ∑ i, resp x p y i j • x i = p j • ∑ i, wf x p y i (y j) • x i := by
    simp only [resp_eq, mul_smul, smul_sum]
  have hS : ∑ i, resp x p y i j = p j * ∑ i, wf x p y i (y j) := by
    simp only [resp_eq, mul_sum]
  rw [hV, hS, mul_inv, mul_comm, mul_smul, inv_smul_smul₀ hpj]

/-- T3 (fixed points): for `n > 0` and all `p_j > 0`, `(p, y)` is a fixed point of both EM
updates iff `D_{π,X}(y_j) = 1` and `∇D_{π,X}(y_j) = 0` for all `j`. -/
theorem em_fixed_iff (hn : 0 < n) (x : Fin n → E) (p : Fin k → ℝ) (y : Fin k → E)
    (hp : ∀ j, 0 < p j) :
    (∀ j, (1 / n : ℝ) * ∑ i, resp x p y i j = p j ∧
        (∑ i, resp x p y i j)⁻¹ • ∑ i, resp x p y i j • x i = y j) ↔
      ∀ j, Df x p y (y j) = 1 ∧ gradDf x p y (y j) = 0 := by
  refine forall_congr' fun j => ?_
  have hP := P_Akern_pos x y (fun l => (hp l).le) ⟨j, hp j⟩
  have hw : 0 < ∑ i, wf x p y i (y j) :=
    sum_pos (fun i _ => div_pos (φ_pos _) (hP i)) ⟨⟨0, hn⟩, mem_univ _⟩
  rw [em_weight_eq, em_position_eq x p y j (hp j).ne', gradDf,
    smul_sum_sub_eq_zero_iff hn x _ _ hw, eq_comm (b := y j)]
  constructor
  · rintro ⟨h1, h2⟩
    refine ⟨?_, h2⟩
    have := hp j
    have : p j * (Df x p y (y j) - 1) = 0 := by linarith
    have := (mul_eq_zero.1 this).resolve_left (hp j).ne'
    linarith
  · rintro ⟨h1, h2⟩
    exact ⟨by rw [h1, mul_one], h2⟩

/-! ### T4 (after `prop:gap`: the supremum of `D` is a maximum over `K`) -/

/-- T4: if `q` is the nearest point to `y` of `K = conv{x_i}` (i.e. `q = Proj_K y`), then
`D_μ(y) ≤ D_μ(q)`, for every measure `μ` with `P_μ(x_i) ≥ 0` (e.g. any finite measure). -/
theorem Dm_le_Dm_proj (x : Fin n → E) (μ : Measure E) [IsFiniteMeasure μ] {y q : E}
    (hq : q ∈ convexHull ℝ (Set.range x))
    (hmin : ‖y - q‖ = ⨅ z : convexHull ℝ (Set.range x), ‖y - z‖) :
    Dm x μ y ≤ Dm x μ q := by
  have hvar := (norm_eq_iInf_iff_real_inner_le_zero (convex_convexHull ℝ _) hq).1 hmin
  have hP : ∀ i, 0 ≤ Pm μ (x i) := fun i =>
    integral_nonneg fun z => (φ_pos _).le
  unfold Dm
  refine mul_le_mul_of_nonneg_left (sum_le_sum fun i _ => ?_) (by positivity)
  refine div_le_div_of_nonneg_right ?_ (hP i)
  have := Npmle.exp_proj_le (K := convexHull ℝ (Set.range x)) hvar
    (subset_convexHull ℝ _ (Set.mem_range_self i))
  exact mul_le_mul_of_nonneg_left this kc_pos.le

/-- T4: for `n > 0` and a probability measure `μ`, `D_μ` attains its supremum over `E` at a point
`y⋆ ∈ K = conv{x_i}`: `D_μ(y) ≤ D_μ(y⋆)` for all `y ∈ E`, and `⨆_y D_μ(y) = D_μ(y⋆)`. -/
theorem Dm_max_attained_in_hull (hn : 0 < n) (x : Fin n → E) (μ : Measure E)
    [IsProbabilityMeasure μ] :
    ∃ ys ∈ convexHull ℝ (Set.range x), (∀ y, Dm x μ y ≤ Dm x μ ys) ∧
      (⨆ y, Dm x μ y) = Dm x μ ys := by
  set K := convexHull ℝ (Set.range x)
  have hKc : IsCompact K := (Set.finite_range x).isCompact_convexHull (𝕜 := ℝ)
  have hne : K.Nonempty := ⟨x ⟨0, hn⟩, subset_convexHull ℝ _ (Set.mem_range_self _)⟩
  obtain ⟨ys, hys, hmax⟩ := hKc.exists_isMaxOn hne (continuous_Dm x μ).continuousOn
  obtain ⟨q, -, hqK, -, hvar⟩ := exists_proj hne hKc.isComplete (convex_convexHull ℝ _)
  have hall : ∀ y, Dm x μ y ≤ Dm x μ ys := fun y => by
    have hle : Dm x μ y ≤ Dm x μ (q y) := by
      unfold Dm
      refine mul_le_mul_of_nonneg_left (sum_le_sum fun i _ => ?_) (by positivity)
      exact div_le_div_of_nonneg_right (φ_proj_le (fun y i => hvar y _
        (subset_convexHull ℝ _ (Set.mem_range_self i))) y i) (Pm_pos μ _).le
    exact hle.trans (hmax (hqK y))
  exact ⟨ys, hys, hall, ciSup_eq_of_forall_le_of_forall_lt_exists_gt hall
    fun w hw => ⟨ys, hw⟩⟩

/-! ### T5 (Observación on `k`-atomic stationary points in `sec:kfijo`) -/

/-- `ν` is carried by at most `k` points (a mixture with at most `k` components). -/
def AtMostAtoms (ν : Measure E) (k : ℕ) : Prop := ∃ Z : Finset E, Z.card ≤ k ∧ ν (↑Z)ᶜ = 0

/-- `mixMeas p y` has at most `k` atoms. -/
lemma atMostAtoms_mixMeas (p : Fin k → ℝ) (y : Fin k → E) :
    AtMostAtoms (mixMeas p y) k := by
  classical
  refine ⟨univ.image y, card_image_le.trans (by simp), ?_⟩
  simp only [mixMeas, FunLike.coe_sum, Finset.sum_apply, FunLike.coe_smul, Pi.smul_apply,
    smul_eq_mul]
  refine sum_eq_zero fun j _ => ?_
  rw [Measure.dirac_apply' _ (univ.image y).finite_toSet.measurableSet.compl]
  simp

/-- T5(a): if a probability measure `π` satisfies `D_π ≤ 1` everywhere, it is an NPMLE; hence for
every `k` it is optimal among probability measures with at most `k` atoms, and in particular
`ℓ_X(∑_j p_j δ_{y_j}) ≤ ℓ_X(π)` for every `p ∈ Δ_k`, `y ∈ E^k`. -/
theorem cert_optimal (hn : 0 < n) (x : Fin n → E) (π : Measure E) [IsProbabilityMeasure π]
    (hD : ∀ y, Dm x π y ≤ 1) :
    (∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x π) ∧
    (∀ k, ∀ ν : Measure E, IsProbabilityMeasure ν → AtMostAtoms ν k → ellm x ν ≤ ellm x π) ∧
    (∀ k (p : Fin k → ℝ) (y : Fin k → E), Simplex p → ell (Akern x y) p ≤ ellm x π) := by
  have h : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x π :=
    fun ν _ => sufficiency hn x π hD ν
  refine ⟨h, fun k ν hν _ => h ν hν, fun k p y hp => ?_⟩
  rw [(mixMeas_bridge x y hp.1).2.1]
  exact h _ (isProbabilityMeasure_mixMeas y hp)

/-- `D_π` is bounded above (so `⨆_y D_π(y)` is the true supremum). -/
lemma bddAbove_Dm (x : Fin n → E) (π : Measure E) [IsProbabilityMeasure π] :
    BddAbove (Set.range (Dm x π)) := by
  refine ⟨1 / n * ∑ i, kc E / Pm π (x i), ?_⟩
  rintro _ ⟨y, rfl⟩
  exact mul_le_mul_of_nonneg_left (sum_le_sum fun i _ =>
    div_le_div_of_nonneg_right (φ_le _) (Pm_pos π _).le) (by positivity)

/-- T5(b): if `sup_y D_π(y) > 1` then `π` is not an NPMLE. -/
theorem not_npmle_of_sup (hn : 0 < n) (x : Fin n → E) (π : Measure E) [IsProbabilityMeasure π]
    (h : 1 < ⨆ y, Dm x π y) :
    ¬ ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x π := by
  intro hmax
  obtain ⟨y, hy⟩ := exists_lt_of_lt_ciSup h
  linarith [necessity hn x π hmax y]

/-- If `sup_y D_π(y) > 1` and `π̂` is an NPMLE, then `ℓ_X(π) < ℓ_X(π̂)`. -/
theorem ellm_lt_npmle (hn : 0 < n) (x : Fin n → E) (π : Measure E) [IsProbabilityMeasure π]
    (h : 1 < ⨆ y, Dm x π y) (μhat : Measure E) [IsProbabilityMeasure μhat]
    (hμ : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μhat) :
    ellm x π < ellm x μhat := by
  refine lt_of_le_of_ne (hμ π inferInstance) fun heq => ?_
  exact not_npmle_of_sup hn x π h fun ν hν => heq ▸ hμ ν hν

/-- T5(c), any dimension: if `sup_y D_π(y) > 1` and some NPMLE `π̂` has at most `k` atoms, then
`π̂` is a mixture with at most `k` atoms and `ℓ_X(π) < ℓ_X(π̂)`, so `π` is not optimal among
mixtures with at most `k` components. -/
theorem not_k_optimal (hn : 0 < n) (x : Fin n → E) (π : Measure E) [IsProbabilityMeasure π]
    (h : 1 < ⨆ y, Dm x π y) (μhat : Measure E) [IsProbabilityMeasure μhat]
    (hμ : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μhat) {k : ℕ}
    (hk : AtMostAtoms μhat k) :
    ∃ ν : Measure E, IsProbabilityMeasure ν ∧ AtMostAtoms ν k ∧ ellm x π < ellm x ν :=
  ⟨μhat, inferInstance, hk, ellm_lt_npmle hn x π h μhat hμ⟩

/-- T5(c), `d = 1`: if `sup_y D_π(y) > 1`, the (unique) NPMLE `π̂` on `ℝ` has finite support, and
for every `k ≥ |supp π̂|` it is a mixture with at most `k` atoms with `ℓ_X(π) < ℓ_X(π̂)`. -/
theorem not_k_optimal_real (hn : 0 < n) (x : Fin n → ℝ) (π : Measure ℝ) [IsProbabilityMeasure π]
    (h : 1 < ⨆ y, Dm x π y) :
    ∃ μhat : Measure ℝ, IsProbabilityMeasure μhat ∧
      (∀ ν : Measure ℝ, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μhat) ∧
      (∀ ν : Measure ℝ, IsProbabilityMeasure ν →
        (∀ ρ : Measure ℝ, IsProbabilityMeasure ρ → ellm x ρ ≤ ellm x ν) → ν = μhat) ∧
      μhat.support.Finite ∧
      ∀ k, μhat.support.ncard ≤ k → AtMostAtoms μhat k ∧ ellm x π < ellm x μhat := by
  obtain ⟨μhat, hprob, hmax⟩ := npmle_exists hn x
  obtain ⟨Z, hZ, -, -⟩ := npmle_eq_sum_dirac hn x μhat hmax
  have hfin : μhat.support.Finite := hZ ▸ Z.finite_toSet
  refine ⟨μhat, hprob, hmax, fun ν _ hν => npmle_unique hn x ν μhat hν hmax, hfin,
    fun k hk => ?_⟩
  have hat : AtMostAtoms μhat k := by
    refine ⟨Z, ?_, ?_⟩
    · rwa [← Set.ncard_coe_finset, hZ]
    · rw [hZ]; exact Measure.measure_compl_support
  exact ⟨hat, ellm_lt_npmle hn x π h μhat hmax⟩

/-- T5 (last sentence, "where to add an atom"): the right derivative at `t = 0` of
`t ↦ ℓ_X((1 - t)π + t δ_y)` is `D_π(y) - 1`; it is positive exactly where `D_π(y) > 1`. -/
theorem hasDerivWithinAt_add_atom (hn : 0 < n) (x : Fin n → E) (π : Measure E)
    [IsProbabilityMeasure π] (y : E) :
    HasDerivWithinAt
      (fun t : ℝ => ellm x (ENNReal.ofReal (1 - t) • π + ENNReal.ofReal t • Measure.dirac y))
      (Dm x π y - 1) (Set.Icc 0 1) 0 := by
  have h := hasDerivWithinAt_ellm_mix hn x π (Measure.dirac y)
  rwa [integral_dirac, normalization hn x π] at h

/-! ### T8 (Observación after `eq:ell`: known covariance) -/

/-- Mixture density with kernel `y ↦ φ(T(a - y))`: `P^T_μ(a) = ∫ φ(T(a - y)) dμ(y)`. -/
def PmT (T : E →L[ℝ] E) (μ : Measure E) (a : E) : ℝ := ∫ y, φ (T (a - y)) ∂μ

/-- Log-likelihood with kernel `c φ(T(x - y))`: `(1/n) ∑_i log(c P^T_μ(x_i))`. For noise
`N(0, Σ)` take `T = Σ^{-1/2}` and `c = |det T|`, so that `c φ(T z)` is the `N(0, Σ)` density. -/
def ellmT (c : ℝ) (T : E →L[ℝ] E) (x : Fin n → E) (μ : Measure E) : ℝ :=
  (1 / n) * ∑ i, Real.log (c * PmT T μ (x i))

/-- T8: `P^T_μ(a) = P_{T_#μ}(T a)`. -/
lemma PmT_eq (T : E ≃L[ℝ] E) (μ : Measure E) (a : E) :
    PmT (T : E →L[ℝ] E) μ a = Pm (μ.map T) (T a) := by
  rw [Pm_map μ T.continuous.measurable, PmT]
  simp [map_sub]

/-- T8: for `n > 0`, `c > 0`, an invertible linear `T` and a probability measure `μ`, the
likelihood with kernel `c φ(T(x - y))` at `(x, μ)` equals `log c` plus the standard one at
`(T x, T_# μ)`. -/
theorem ellmT_eq (hn : 0 < n) {c : ℝ} (hc : 0 < c) (T : E ≃L[ℝ] E) (x : Fin n → E)
    (μ : Measure E) [IsProbabilityMeasure μ] :
    ellmT c (T : E →L[ℝ] E) x μ = Real.log c + ellm (fun i => T (x i)) (μ.map T) := by
  have : IsProbabilityMeasure (μ.map T) := inferInstance
  have hn' : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  simp only [ellmT, ellm, PmT_eq, fun i => Real.log_mul hc.ne' (Pm_pos (μ.map T) (T (x i))).ne',
    sum_add_distrib, sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul]
  field_simp

/-- `π ↦ T_# π` is a bijection of probability measures, with inverse `π ↦ (T⁻¹)_# π`. -/
lemma map_symm_map (T : E ≃L[ℝ] E) (μ : Measure E) :
    (μ.map T).map T.symm = μ ∧ (μ.map T.symm).map T = μ := by
  constructor
  · rw [Measure.map_map T.symm.continuous.measurable T.continuous.measurable]
    simp
  · rw [Measure.map_map T.continuous.measurable T.symm.continuous.measurable]
    simp

/-- T8 (maximizers correspond): for `n > 0`, `c > 0`, `μ` maximizes the likelihood with kernel
`c φ(T(x - y))` among probability measures iff `T_# μ` maximizes the standard likelihood with
data `T x`. -/
theorem ellmT_max_iff (hn : 0 < n) {c : ℝ} (hc : 0 < c) (T : E ≃L[ℝ] E) (x : Fin n → E)
    (μ : Measure E) [IsProbabilityMeasure μ] :
    (∀ ν : Measure E, IsProbabilityMeasure ν → ellmT c (T : E →L[ℝ] E) x ν
        ≤ ellmT c (T : E →L[ℝ] E) x μ) ↔
      ∀ ν : Measure E, IsProbabilityMeasure ν →
        ellm (fun i => T (x i)) ν ≤ ellm (fun i => T (x i)) (μ.map T) := by
  constructor
  · intro h ν hν
    have : IsProbabilityMeasure (ν.map T.symm) := inferInstance
    have := h _ this
    rw [ellmT_eq hn hc, ellmT_eq hn hc, (map_symm_map T ν).2] at this
    linarith
  · intro h ν hν
    have : IsProbabilityMeasure (ν.map T) := inferInstance
    rw [ellmT_eq hn hc, ellmT_eq hn hc]
    linarith [h _ this]

end Npmle.Meas

namespace Npmle

variable {n m : ℕ}

/-! ### T6 (PDHG steps `eq:pdhg-w`, `eq:pdhg-nu`) -/

/-- Objective of the `ν_i`-step: `(1/n) log(nν) - ν c - (ν - ν₀)²/(2σ)`, `c = (A w̄)_i`. -/
def nuObj (n : ℕ) (c σ ν₀ ν : ℝ) : ℝ := 1 / n * Real.log (n * ν) - ν * c - (ν - ν₀) ^ 2 / (2 * σ)

/-- T6(a) (`eq:pdhg-nu`): for `n > 0`, `σ > 0` and any reals `c, ν₀`, with `a = ν₀ - σ c` and
`ν⋆ = (a + √(a² + 4σ/n))/2`: `ν⋆ > 0`, `nuObj ν ≤ nuObj ν⋆ - (ν - ν⋆)²/(2σ)` for all `ν > 0`,
so `ν⋆` is the unique maximizer of `nuObj` on `(0, ∞)`. -/
theorem pdhg_nu_step (hn : 0 < n) {σ : ℝ} (hσ : 0 < σ) (c ν₀ : ℝ) {a νs : ℝ}
    (ha : a = ν₀ - σ * c) (hνs : νs = (a + √(a ^ 2 + 4 * (σ / n))) / 2) :
    0 < νs ∧
    (∀ ν, 0 < ν → nuObj n c σ ν₀ ν ≤ nuObj n c σ ν₀ νs - (ν - νs) ^ 2 / (2 * σ)) ∧
    (∀ ν, 0 < ν → ν ≠ νs → nuObj n c σ ν₀ ν < nuObj n c σ ν₀ νs) ∧
    (∀ ν, 0 < ν → (∀ μ, 0 < μ → nuObj n c σ ν₀ μ ≤ nuObj n c σ ν₀ ν) → ν = νs) := by
  have hn0 : (0 : ℝ) < n := by exact_mod_cast hn
  obtain ⟨hpos, hroot, -⟩ := pdhg_root a (σ / n) (by positivity)
  rw [← hνs] at hpos hroot
  have hfoc : 1 / n / νs - c - (νs - ν₀) / σ = 0 :=
    (pdhg_foc hpos hσ hn).2.2 (by rw [← ha]; exact hroot)
  have hq : ∀ ν, 0 < ν → nuObj n c σ ν₀ ν ≤ nuObj n c σ ν₀ νs - (ν - νs) ^ 2 / (2 * σ) := by
    intro ν hν
    have hlog : Real.log (n * ν) - Real.log (n * νs) ≤ ν / νs - 1 := by
      rw [← Real.log_div (by positivity) (by positivity),
        mul_div_mul_left _ _ hn0.ne']
      exact Real.log_le_sub_one_of_pos (by positivity)
    have h1 := mul_le_mul_of_nonneg_left hlog (show (0 : ℝ) ≤ 1 / n by positivity)
    have key : 1 / n * (ν / νs - 1) = (ν - νs) * (c + (νs - ν₀) / σ) := by
      rw [show c + (νs - ν₀) / σ = 1 / n / νs by linarith]
      field_simp
    have alg : (ν - νs) * (c + (νs - ν₀) / σ) - ν * c + νs * c - (ν - ν₀) ^ 2 / (2 * σ)
        + (νs - ν₀) ^ 2 / (2 * σ) = -((ν - νs) ^ 2 / (2 * σ)) := by
      field_simp; ring
    unfold nuObj
    linarith
  refine ⟨hpos, hq, fun ν hν hne => ?_, fun ν hν hmax => ?_⟩
  · have : 0 < (ν - νs) ^ 2 / (2 * σ) := by
      have := sub_ne_zero.2 hne
      positivity
    linarith [hq ν hν]
  · by_contra hne
    have : 0 < (ν - νs) ^ 2 / (2 * σ) := by
      have := sub_ne_zero.2 hne
      positivity
    linarith [hq ν hν, hmax νs hpos]

/-- `w` is the Euclidean projection of `z` onto the simplex: `w ∈ Δ` minimizes
`∑_j (v_j - z_j)²` over `v ∈ Δ`. -/
def IsProjSimplex (z w : Fin m → ℝ) : Prop :=
  Simplex w ∧ ∀ v, Simplex v → ∑ j, (w j - z j) ^ 2 ≤ ∑ j, (v j - z j) ^ 2

lemma sum_sq_expand (z w v : Fin m → ℝ) :
    ∑ j, (v j - z j) ^ 2 = ∑ j, (w j - z j) ^ 2 - 2 * ∑ j, (z j - w j) * (v j - w j)
      + ∑ j, (v j - w j) ^ 2 := by
  rw [mul_sum, ← sum_sub_distrib, ← sum_add_distrib]
  exact sum_congr rfl fun j _ => by ring

/-- T6(b): the projection onto the simplex is characterized by the variational inequality
`∑_j (z_j - w_j)(v_j - w_j) ≤ 0` for all `v ∈ Δ`. -/
theorem isProjSimplex_iff {z w : Fin m → ℝ} (hw : Simplex w) :
    IsProjSimplex z w ↔ ∀ v, Simplex v → ∑ j, (z j - w j) * (v j - w j) ≤ 0 := by
  constructor
  · rintro ⟨-, hmin⟩ v hv
    set B := ∑ j, (z j - w j) * (v j - w j)
    set S := ∑ j, (v j - w j) ^ 2
    have hS : 0 ≤ S := sum_nonneg fun j _ => sq_nonneg _
    have ht : ∀ t, 0 < t → t ≤ 1 → 2 * B ≤ t * S := fun t ht0 ht1 => by
      have hu := hmin _ (hw.combo hv ht0.le ht1)
      rw [sum_sq_expand z w ((1 - t) • w + t • v)] at hu
      have e1 : ∑ j, (z j - w j) * (((1 - t) • w + t • v) j - w j) = t * B := by
        rw [mul_sum]; exact sum_congr rfl fun j _ => by simp; ring
      have e2 : ∑ j, (((1 - t) • w + t • v) j - w j) ^ 2 = t ^ 2 * S := by
        rw [mul_sum]; exact sum_congr rfl fun j _ => by simp; ring
      rw [e1, e2] at hu
      nlinarith
    by_contra hB
    push Not at hB
    set t := min 1 (B / (S + 1))
    have ht0 : 0 < t := lt_min one_pos (by positivity)
    have h1 := ht t ht0 (min_le_left _ _)
    have h2 : t * S < B := by
      calc t * S ≤ B / (S + 1) * S := mul_le_mul_of_nonneg_right (min_le_right _ _) hS
        _ < B := by rw [div_mul_eq_mul_div, div_lt_iff₀ (by positivity)]; nlinarith
    linarith
  · intro h
    refine ⟨hw, fun v hv => ?_⟩
    rw [sum_sq_expand z w v]
    linarith [h v hv, sum_nonneg fun j (_ : j ∈ univ) => sq_nonneg (v j - w j)]

/-- T6(b): for `m > 0` the projection onto the simplex exists and is unique. -/
theorem existsUnique_projSimplex (hm : 0 < m) (z : Fin m → ℝ) : ∃! w, IsProjSimplex z w := by
  set e : Fin m → ℝ := Pi.single ⟨0, hm⟩ 1
  have he : Simplex e := ⟨fun k => by
    simp only [e, Pi.single_apply]; split_ifs <;> norm_num, by simp [e]⟩
  obtain ⟨w, hw, hmin⟩ := isCompact_simplex.exists_isMinOn ⟨e, he⟩
    (f := fun v : Fin m → ℝ => ∑ j, (v j - z j) ^ 2) (by fun_prop)
  refine ⟨w, ⟨hw, fun v hv => hmin hv⟩, fun w' hw' => ?_⟩
  have h1 := (isProjSimplex_iff hw).1 ⟨hw, fun v hv => hmin hv⟩ w' hw'.1
  have h2 := (isProjSimplex_iff hw'.1).1 hw' w hw
  have h3 : ∑ j, (w' j - w j) ^ 2 ≤ 0 := by
    have : ∑ j, (w' j - w j) ^ 2
        = ∑ j, (z j - w j) * (w' j - w j) + ∑ j, (z j - w' j) * (w j - w' j) := by
      rw [← sum_add_distrib]; exact sum_congr rfl fun j _ => by ring
    linarith
  funext j
  have := (sum_eq_zero_iff_of_nonneg fun j (_ : j ∈ univ) => sq_nonneg (w' j - w j)).1
    (le_antisymm h3 (sum_nonneg fun j _ => sq_nonneg _)) j (mem_univ j)
  exact (sub_eq_zero.1 (pow_eq_zero_iff two_ne_zero |>.1 this))

/-- Objective of the `w`-step: `⟨g, v⟩ - (1/(2τ)) ‖v - w₀‖²`. -/
def proxObj (g w₀ : Fin m → ℝ) (τ : ℝ) (v : Fin m → ℝ) : ℝ :=
  ∑ j, g j * v j - 1 / (2 * τ) * ∑ j, (v j - w₀ j) ^ 2

lemma proxObj_eq {τ : ℝ} (hτ : τ ≠ 0) (g w₀ v : Fin m → ℝ) :
    proxObj g w₀ τ v = -(1 / (2 * τ)) * ∑ j, (v j - (w₀ j + τ * g j)) ^ 2
      + ∑ j, (g j * w₀ j + τ * g j ^ 2 / 2) := by
  simp only [proxObj, mul_sum, ← sum_sub_distrib, ← sum_add_distrib]
  exact sum_congr rfl fun j _ => by field_simp; ring

/-- T6(b): for `τ > 0`, `w` maximizes `⟨g, v⟩ - (1/(2τ)) ‖v - w₀‖²` over the simplex iff `w` is
the Euclidean projection of `w₀ + τ g` onto the simplex. -/
theorem prox_max_iff_proj {τ : ℝ} (hτ : 0 < τ) (g w₀ w : Fin m → ℝ) :
    (Simplex w ∧ ∀ v, Simplex v → proxObj g w₀ τ v ≤ proxObj g w₀ τ w) ↔
      IsProjSimplex (fun j => w₀ j + τ * g j) w := by
  have hc : 0 < 1 / (2 * τ) := by positivity
  simp only [proxObj_eq hτ.ne', IsProjSimplex]
  refine and_congr_right fun _ => forall_congr' fun v => imp_congr_right fun _ => ?_
  constructor
  · intro h; nlinarith
  · intro h; nlinarith

/-- T6(b) (`eq:pdhg-w`): for `m > 0`, `τ > 0`, the PDHG `w`-step
`argmax_{v ∈ Δ} ⟨Aᵀν, v⟩ - (1/(2τ)) ‖v - w^t‖²` exists, is unique, and equals
`w⁺ = Proj_Δ(w^t + τ Aᵀν)`. -/
theorem pdhg_w_step (hm : 0 < m) {τ : ℝ} (hτ : 0 < τ) (A : Fin n → Fin m → ℝ) (ν : Fin n → ℝ)
    (wt : Fin m → ℝ) :
    ∃ wp, IsProjSimplex (fun j => wt j + τ * ∑ i, A i j * ν i) wp ∧
      ∀ w, (Simplex w ∧ ∀ v, Simplex v →
        proxObj (fun j => ∑ i, A i j * ν i) wt τ v ≤ proxObj (fun j => ∑ i, A i j * ν i) wt τ w)
        ↔ w = wp := by
  obtain ⟨wp, hwp, huniq⟩ := existsUnique_projSimplex hm (fun j => wt j + τ * ∑ i, A i j * ν i)
  refine ⟨wp, hwp, fun w => ?_⟩
  rw [prox_max_iff_proj hτ]
  exact ⟨huniq w, fun h => h ▸ hwp⟩

/-! ### T7 (`sec:pdhg`, "Geometría entrópica") -/

/-- T7: if `w ∈ Δ`, `∑_j w_j D_j = 1` and `|D_j - 1| ≤ δ ≤ 1` for all `j`, then with
`Z = ∑_j w_j e^{D_j}`: `|w_j e^{D_j}/Z - w_j D_j| ≤ 2 δ² w_j` (so `C = 2`). -/
theorem kl_step_close {w Dv : Fin m → ℝ} (hw : Simplex w) (hsum : ∑ j, w j * Dv j = 1)
    {δ : ℝ} (hδ1 : δ ≤ 1) (hδ : ∀ j, |Dv j - 1| ≤ δ) (j : Fin m) :
    |w j * Real.exp (Dv j) / ∑ l, w l * Real.exp (Dv l) - w j * Dv j| ≤ 2 * δ ^ 2 * w j := by
  set u : Fin m → ℝ := fun l => Dv l - 1
  set r : Fin m → ℝ := fun l => Real.exp (u l) - 1 - u l
  have hδ0 : 0 ≤ δ := (abs_nonneg _).trans (hδ j)
  have hr0 : ∀ l, 0 ≤ r l := fun l => by
    have := Real.add_one_le_exp (u l); simp only [r]; linarith
  have hr1 : ∀ l, r l ≤ δ ^ 2 := fun l => by
    have h1 := Real.abs_exp_sub_one_sub_id_le ((hδ l).trans hδ1)
    have h2 : u l ^ 2 ≤ δ ^ 2 := by
      rw [← sq_abs]; exact pow_le_pow_left₀ (abs_nonneg _) (hδ l) 2
    exact (le_abs_self _).trans (h1.trans h2)
  set R := ∑ l, w l * r l
  have hR0 : 0 ≤ R := sum_nonneg fun l _ => mul_nonneg (hw.1 l) (hr0 l)
  have hR1 : R ≤ δ ^ 2 := by
    calc R ≤ ∑ l, w l * δ ^ 2 := sum_le_sum fun l _ => mul_le_mul_of_nonneg_left (hr1 l) (hw.1 l)
      _ = δ ^ 2 := by rw [← sum_mul, hw.2, one_mul]
  have hexp : ∀ l, Real.exp (Dv l) = Real.exp 1 * (1 + u l + r l) := fun l => by
    simp only [r, u]
    rw [show 1 + (Dv l - 1) + (Real.exp (Dv l - 1) - 1 - (Dv l - 1)) = Real.exp (Dv l - 1) by ring,
      ← Real.exp_add]
    ring_nf
  have hZ : ∑ l, w l * Real.exp (Dv l) = Real.exp 1 * (1 + R) := by
    have hu0 : ∑ l, w l * u l = 0 := by
      simp only [u, mul_sub, mul_one, sum_sub_distrib, hsum, hw.2, sub_self]
    have : ∑ l, w l * (1 + u l + r l) = 1 + R := by
      simp only [mul_add, mul_one, sum_add_distrib, hw.2, hu0, add_zero, R]
    rw [← this, mul_sum]
    exact sum_congr rfl fun l _ => by rw [hexp]; ring
  have hwj := hw.1 j
  have hpos : 0 < 1 + R := by linarith
  have e : w j * Real.exp (Dv j) / ∑ l, w l * Real.exp (Dv l) - w j * Dv j
      = w j * ((r j - (1 + u j) * R) / (1 + R)) := by
    rw [hZ, hexp]
    have : Dv j = 1 + u j := by simp [u]
    rw [this]
    field_simp
    ring
  have hu1 : 0 ≤ 1 + u j := by have := abs_le.1 ((hδ j).trans hδ1); simp only [u]; linarith
  have hu2 : 1 + u j ≤ 2 := by have := abs_le.1 ((hδ j).trans hδ1); simp only [u]; linarith
  have hN : |r j - (1 + u j) * R| ≤ 2 * δ ^ 2 := by
    have : (1 + u j) * R ≤ 2 * δ ^ 2 := by nlinarith
    rw [abs_le]; constructor <;> nlinarith [hr0 j, hr1 j, mul_nonneg hu1 hR0]
  rw [e, abs_mul, abs_of_nonneg hwj, abs_div, abs_of_pos hpos, mul_comm (2 * δ ^ 2)]
  refine mul_le_mul_of_nonneg_left ?_ hwj
  rw [div_le_iff₀ hpos]
  nlinarith [abs_nonneg (r j - (1 + u j) * R)]

/-- T7 for the NPMLE: with `A > 0`, `n > 0`, `w ∈ Δ` and `|D(w)_j - 1| ≤ δ ≤ 1` for all `j`,
the entropic step `w_j e^{D(w)_j} / Z` and the EM step `w_j D(w)_j` differ by at most
`2 δ² w_j`. (With `ν_i = 1/(n (Aw)_i)`, `(Aᵀν)_j = D(w)_j` by `dual_of_primal_sum`.) -/
theorem kl_step_close_D (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) {δ : ℝ} (hδ1 : δ ≤ 1) (hδ : ∀ j, |D A w j - 1| ≤ δ)
    (j : Fin m) :
    |w j * Real.exp (D A w j) / ∑ l, w l * Real.exp (D A w l) - w j * D A w j|
      ≤ 2 * δ ^ 2 * w j :=
  kl_step_close hw (normalization hn hA hw) hδ1 hδ j

/-- T7 (optional, Gibbs form of the KL-prox step): for `w₀ > 0` (`m > 0`) and any `τ, g`, the
point `q_j = w₀_j e^{τ g_j} / Z`, `Z = ∑_j w₀_j e^{τ g_j}`, lies in the simplex and maximizes
`τ ⟨g, v⟩ - KL(v ‖ w₀)` over `v ∈ Δ`, with `KL(v ‖ w₀) = ∑_j v_j log(v_j / w₀_j)`
(`0 log 0 = 0`, which is Lean's convention). -/
theorem kl_prox_gibbs (hm : 0 < m) {w₀ : Fin m → ℝ} (hw₀ : ∀ j, 0 < w₀ j) (g : Fin m → ℝ)
    (τ : ℝ) :
    Simplex (fun j => w₀ j * Real.exp (τ * g j) / ∑ l, w₀ l * Real.exp (τ * g l)) ∧
    ∀ v, Simplex v →
      τ * ∑ j, g j * v j - ∑ j, v j * Real.log (v j / w₀ j)
        ≤ τ * ∑ j, g j * (w₀ j * Real.exp (τ * g j) / ∑ l, w₀ l * Real.exp (τ * g l))
          - ∑ j, (w₀ j * Real.exp (τ * g j) / ∑ l, w₀ l * Real.exp (τ * g l))
            * Real.log ((w₀ j * Real.exp (τ * g j) / ∑ l, w₀ l * Real.exp (τ * g l)) / w₀ j) := by
  set Z := ∑ l, w₀ l * Real.exp (τ * g l)
  have hZ : 0 < Z := sum_pos (fun l _ => mul_pos (hw₀ l) (Real.exp_pos _)) ⟨⟨0, hm⟩, mem_univ _⟩
  set q : Fin m → ℝ := fun j => w₀ j * Real.exp (τ * g j) / Z
  have hq0 : ∀ j, 0 < q j := fun j => div_pos (mul_pos (hw₀ j) (Real.exp_pos _)) hZ
  have hq1 : ∑ j, q j = 1 := by simp only [q, ← sum_div]; exact div_self hZ.ne'
  have hlogq : ∀ j, Real.log (q j / w₀ j) = τ * g j - Real.log Z := fun j => by
    rw [show q j / w₀ j = Real.exp (τ * g j) / Z by
      simp only [q]; field_simp [(hw₀ j).ne']]
    rw [Real.log_div (Real.exp_pos _).ne' hZ.ne', Real.log_exp]
  have hval : τ * ∑ j, g j * q j - ∑ j, q j * Real.log (q j / w₀ j) = Real.log Z := by
    simp only [hlogq, mul_sub, sum_sub_distrib, ← sum_mul, hq1, mul_sum]
    rw [show ∑ j, q j * (τ * g j) = ∑ j, τ * (g j * q j) from
      sum_congr rfl fun j _ => by ring]
    ring
  refine ⟨⟨fun j => (hq0 j).le, hq1⟩, fun v hv => ?_⟩
  change _ ≤ τ * ∑ j, g j * q j - ∑ j, q j * Real.log (q j / w₀ j)
  rw [hval]
  have key : ∀ j, τ * (g j * v j) - v j * Real.log (v j / w₀ j) - v j * Real.log Z
      ≤ q j - v j := fun j => by
    rcases (hv.1 j).lt_or_eq with hvj | hvj
    · have e : τ * (g j * v j) - v j * Real.log (v j / w₀ j) - v j * Real.log Z
          = v j * Real.log (q j / v j) := by
        rw [Real.log_div (hq0 j).ne' hvj.ne', Real.log_div hvj.ne' (hw₀ j).ne']
        have : Real.log (q j) = Real.log (w₀ j) + τ * g j - Real.log Z := by
          have h := hlogq j
          rw [Real.log_div (hq0 j).ne' (hw₀ j).ne'] at h
          linarith
        rw [this]; ring
      rw [e]
      have := Real.log_le_sub_one_of_pos (div_pos (hq0 j) hvj)
      have h2 := mul_le_mul_of_nonneg_left this hvj.le
      rw [mul_sub, mul_div_cancel₀ _ hvj.ne', mul_one] at h2
      exact h2
    · rw [← hvj]; simp [(hq0 j).le]
  have := sum_le_sum fun j (_ : j ∈ univ) => key j
  simp only [sum_sub_distrib, ← sum_mul, hv.2, hq1] at this
  simp only [mul_sum]
  linarith

/-! ### T9 (`sec:pdhg`, "Aceleración") -/

/-- `F*(ν) = -1 - (1/n) ∑_i log(n ν_i)` on `ℝⁿ` with the Euclidean norm. -/
def Fstar (n : ℕ) (ν : EuclideanSpace ℝ (Fin n)) : ℝ := -1 - 1 / n * ∑ i, Real.log (n * ν i)

/-- The box `{ν : 0 < ν_i ≤ 1/M_i}`. -/
def nuBox (M : Fin n → ℝ) : Set (EuclideanSpace ℝ (Fin n)) := {ν | ∀ i, 0 < ν i ∧ ν i ≤ 1 / M i}

lemma convex_nuBox (M : Fin n → ℝ) : Convex ℝ (nuBox M) := by
  intro x hx y hy a b ha hb hab i
  simp only [PiLp.add_apply, PiLp.smul_apply, smul_eq_mul]
  obtain ⟨hx0, hx1⟩ := hx i
  obtain ⟨hy0, hy1⟩ := hy i
  constructor
  · rcases ha.lt_or_eq with ha' | ha'
    · nlinarith [mul_nonneg hb hy0.le]
    · subst ha'; simp only [zero_add] at hab; subst hab; simpa using hy0
  · nlinarith

/-- One coordinate: `t ↦ -(1/n) log(n t) - (γ/2) t²` is convex on `(0, 1/M]` if
`γ ≤ M²/n`, `M > 0`. -/
lemma convexOn_coord (hn : 0 < n) {M γ : ℝ} (hM : 0 < M) (hγ : γ ≤ M ^ 2 / n) :
    ConvexOn ℝ (Set.Ioc 0 (1 / M))
      (fun t => -(1 / n * Real.log (n * t)) - γ / 2 * t ^ 2) := by
  have hn0 : (0 : ℝ) < n := by exact_mod_cast hn
  refine convexOn_of_hasDerivWithinAt2_nonneg (convex_Ioc _ _)
    (f' := fun t => -(1 / n / t) - γ * t) (f'' := fun t => 1 / n / t ^ 2 - γ) ?_ ?_ ?_ ?_
  · refine ContinuousOn.sub (ContinuousOn.neg (continuousOn_const.mul ?_))
      ((continuous_const.mul (continuous_pow 2)).continuousOn)
    exact (continuousOn_const.mul continuousOn_id).log fun t ht =>
      mul_ne_zero hn0.ne' ht.1.ne'
  · intro t ht
    rw [interior_Ioc] at ht
    have ht0 := ht.1
    refine HasDerivAt.hasDerivWithinAt ?_
    have h1 : HasDerivAt (fun t : ℝ => (n : ℝ) * t) n t := by
      simpa using (hasDerivAt_id t).const_mul (n : ℝ)
    have := ((h1.log (by positivity)).const_mul (1 / n : ℝ)).neg.sub
      (((hasDerivAt_id t).pow 2).const_mul (γ / 2))
    convert this using 1
    · funext s; simp
    · simp; field_simp
  · intro t ht
    rw [interior_Ioc] at ht
    have ht0 := ht.1
    refine HasDerivAt.hasDerivWithinAt ?_
    have := (((hasDerivAt_id t).inv ht0.ne').const_mul (1 / n : ℝ)).neg.sub
      ((hasDerivAt_id t).const_mul γ)
    convert this using 1
    · funext s; simp [div_eq_mul_inv]
    · simp; field_simp
  · intro t ht
    rw [interior_Ioc] at ht
    obtain ⟨ht0, ht1⟩ := ht
    have htM : t * M < 1 := by rwa [lt_div_iff₀ hM] at ht1
    have h2 : M ^ 2 / n ≤ 1 / n / t ^ 2 := by
      rw [div_div, le_div_iff₀ (by positivity)]
      have h0 : 0 ≤ t * M := by positivity
      have : (t * M) ^ 2 ≤ 1 := by nlinarith
      calc M ^ 2 / n * (n * t ^ 2) = (t * M) ^ 2 := by field_simp
        _ ≤ 1 := this
    linarith

/-- T9 (general box): for `n > 0`, `M_i > 0` and `γ ≤ min_i M_i²/n`, `F*` is `γ`-strongly convex
(Mathlib's `StrongConvexOn`, Euclidean norm) on `{0 < ν_i ≤ 1/M_i}`. -/
theorem strongConvexOn_Fstar_box (hn : 0 < n) {M : Fin n → ℝ} (hM : ∀ i, 0 < M i) {γ : ℝ}
    (hγ : ∀ i, γ ≤ M i ^ 2 / n) : StrongConvexOn (nuBox M) γ (Fstar n) := by
  rw [strongConvexOn_iff_convex]
  have hfun : (fun ν : EuclideanSpace ℝ (Fin n) => Fstar n ν - γ / 2 * ‖ν‖ ^ 2)
      = fun ν => -1 + ∑ i, (-(1 / n * Real.log (n * ν i)) - γ / 2 * ν i ^ 2) := by
    funext ν
    simp only [Fstar, EuclideanSpace.norm_sq_eq, Real.norm_eq_abs, sq_abs, sum_sub_distrib,
      sum_neg_distrib, mul_sum]
    ring
  rw [hfun]
  refine ⟨convex_nuBox M, fun x hx y hy a b ha hb hab => ?_⟩
  simp only [smul_eq_mul, PiLp.add_apply, PiLp.smul_apply]
  have key : ∀ i, -(1 / n * Real.log (n * (a * x i + b * y i))) - γ / 2 * (a * x i + b * y i) ^ 2
      ≤ a * (-(1 / n * Real.log (n * x i)) - γ / 2 * x i ^ 2)
        + b * (-(1 / n * Real.log (n * y i)) - γ / 2 * y i ^ 2) := fun i => by
    have := (convexOn_coord hn (hM i) (hγ i)).2 (hx i) (hy i) ha hb hab
    simpa only [smul_eq_mul] using this
  calc -1 + ∑ i, (-(1 / n * Real.log (n * (a * x i + b * y i)))
        - γ / 2 * (a * x i + b * y i) ^ 2)
      ≤ -1 + ∑ i, (a * (-(1 / n * Real.log (n * x i)) - γ / 2 * x i ^ 2)
        + b * (-(1 / n * Real.log (n * y i)) - γ / 2 * y i ^ 2)) := by
        gcongr with i; exact key i
    _ = a * (-1 + ∑ i, (-(1 / n * Real.log (n * x i)) - γ / 2 * x i ^ 2))
        + b * (-1 + ∑ i, (-(1 / n * Real.log (n * y i)) - γ / 2 * y i ^ 2)) := by
        rw [sum_add_distrib, ← mul_sum, ← mul_sum]
        have : b = 1 - a := by linarith
        subst this; ring

/-- T9 (`sec:pdhg`, "Aceleración"): for `n, m > 0` and `A > 0`, `F*` is `γ`-strongly convex on
the box `0 < ν_i ≤ 1/max_j A_ij`, with `γ = min_i (max_j A_ij)²/n`. -/
theorem strongConvexOn_Fstar (hn : 0 < n) (hm : 0 < m) {A : Fin n → Fin m → ℝ}
    (hA : ∀ i j, 0 < A i j) :
    StrongConvexOn (nuBox fun i => univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i))
      (univ.inf' ⟨⟨0, hn⟩, mem_univ _⟩
        fun i => (univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)) ^ 2 / n) (Fstar n) := by
  refine strongConvexOn_Fstar_box hn (fun i => ?_) fun i => inf'_le _ (mem_univ i)
  exact (hA i ⟨0, hm⟩).trans_le (le_sup' (A i) (mem_univ _))

end Npmle

end
