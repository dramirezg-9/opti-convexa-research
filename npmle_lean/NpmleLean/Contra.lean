import NpmleLean.Extra

/-!
# Counterexample to self-concordance in the positions (Prop. `prop:contra`), with real derivatives

One data point `x`, the atom at `y` with weight `p > 0`, and `c > 0` the constant contribution of
the other atoms to the mixture density at `x`.
-/

open Finset Real Filter Topology

noncomputable section

namespace Npmle

/-- Standard Gaussian density `φ(u) = e^{-u²/2} / √(2π)`. -/
def phi (u : ℝ) : ℝ := Real.exp (-u ^ 2 / 2) / Real.sqrt (2 * π)

lemma phi_pos (u : ℝ) : 0 < phi u := by unfold phi; positivity

lemma phi_le_one (u : ℝ) : phi u ≤ 1 := by
  unfold phi
  have h1 : Real.exp (-u ^ 2 / 2) ≤ 1 := Real.exp_le_one_iff.2 (by nlinarith [sq_nonneg u])
  have h2 : 1 ≤ Real.sqrt (2 * π) := by
    rw [Real.one_le_sqrt]; nlinarith [Real.pi_gt_three]
  rw [div_le_one (by linarith)]; linarith

/-- `d/dy φ(x - y) = (x - y) φ(x - y)`. -/
lemma hasDerivAt_phi_sub (x y : ℝ) :
    HasDerivAt (fun y => phi (x - y)) ((x - y) * phi (x - y)) y := by
  refine ((((hasDerivAt_id' (x := y)).const_sub x).fun_pow 2).fun_neg.div_const 2 |>.exp
    |>.div_const (Real.sqrt (2 * π))).congr_deriv ?_
  unfold phi
  field_simp
  ring

namespace Contra

variable (x p c : ℝ)

/-- Mixture density at the data point as a function of the atom position `y`. -/
def Pmix (y : ℝ) : ℝ := p * phi (x - y) + c

/-- `f(y) = -log P(y)`. -/
def f (y : ℝ) : ℝ := -Real.log (Pmix x p c y)

/-- Posterior weight of the moving atom. -/
def wgt (y : ℝ) : ℝ := p * phi (x - y) / Pmix x p c y

/-- Claimed second derivative of `f`. -/
def f2 (y : ℝ) : ℝ := wgt x p c y - wgt x p c y * (1 - wgt x p c y) * (x - y) ^ 2

/-- Claimed third derivative of `f`. -/
def f3 (y : ℝ) : ℝ := 3 * wgt x p c y * (1 - wgt x p c y) * (x - y)
  - wgt x p c y * (1 - wgt x p c y) * (1 - 2 * wgt x p c y) * (x - y) ^ 3

variable {x p c}

lemma Pmix_pos (hp : 0 < p) (hc : 0 < c) (y : ℝ) : 0 < Pmix x p c y := by
  have := phi_pos (x - y); unfold Pmix; positivity

lemma one_sub_wgt (hp : 0 < p) (hc : 0 < c) (y : ℝ) : 1 - wgt x p c y = c / Pmix x p c y := by
  have := Pmix_pos hp hc (x := x) y
  unfold wgt; field_simp; unfold Pmix; ring

/-- C2: `0 < w(y) < 1`. -/
theorem wgt_mem (hp : 0 < p) (hc : 0 < c) (y : ℝ) : 0 < wgt x p c y ∧ wgt x p c y < 1 := by
  have := Pmix_pos hp hc (x := x) y
  have := phi_pos (x - y)
  have h := one_sub_wgt hp hc (x := x) y
  have : 0 < c / Pmix x p c y := by positivity
  exact ⟨by unfold wgt; positivity, by linarith⟩

lemma hasDerivAt_Pmix (y : ℝ) :
    HasDerivAt (Pmix x p c) (p * ((x - y) * phi (x - y))) y :=
  ((hasDerivAt_phi_sub x y).const_mul p).add_const c

lemma hasDerivAt_wgt (hp : 0 < p) (hc : 0 < c) (y : ℝ) :
    HasDerivAt (wgt x p c) (wgt x p c y * (1 - wgt x p c y) * (x - y)) y := by
  have hP := Pmix_pos hp hc (x := x) y
  refine (((hasDerivAt_phi_sub x y).const_mul p).fun_div (hasDerivAt_Pmix y)
    hP.ne').congr_deriv ?_
  rw [one_sub_wgt hp hc]
  unfold wgt
  field_simp
  unfold Pmix
  ring

/-- C1(a): `f' = -w (x - y)`. -/
theorem hasDerivAt_f (hp : 0 < p) (hc : 0 < c) (y : ℝ) :
    HasDerivAt (f x p c) (-(wgt x p c y) * (x - y)) y := by
  have hP := Pmix_pos hp hc (x := x) y
  refine ((hasDerivAt_Pmix y).log hP.ne').fun_neg.congr_deriv ?_
  unfold wgt; field_simp

/-- C1(b): `f'' = w - w(1-w)(x-y)²`. -/
theorem hasDerivAt_f1 (hp : 0 < p) (hc : 0 < c) (y : ℝ) :
    HasDerivAt (fun y => -(wgt x p c y) * (x - y)) (f2 x p c y) y := by
  refine ((hasDerivAt_wgt hp hc y).fun_neg.fun_mul
    ((hasDerivAt_id' (x := y)).const_sub x)).congr_deriv ?_
  simp only [f2]; ring

/-- C1(c): `f''' = 3w(1-w)(x-y) - w(1-w)(1-2w)(x-y)³`. -/
theorem hasDerivAt_f2 (hp : 0 < p) (hc : 0 < c) (y : ℝ) :
    HasDerivAt (f2 x p c) (f3 x p c y) y := by
  have hw := hasDerivAt_wgt hp hc (x := x) y
  have hu := (hasDerivAt_id' (x := y)).const_sub x
  refine (hw.fun_sub ((hw.fun_mul (hw.const_sub 1)).fun_mul (hu.fun_pow 2))).congr_deriv ?_
  simp only [f3]; ring

/-- C1: `deriv (deriv f) = f2` and `deriv (deriv (deriv f)) = f3`. -/
theorem deriv_f (hp : 0 < p) (hc : 0 < c) :
    deriv (deriv (f x p c)) = f2 x p c ∧ deriv (deriv (deriv (f x p c))) = f3 x p c := by
  have h1 : deriv (f x p c) = fun y => -(wgt x p c y) * (x - y) :=
    funext fun y => (hasDerivAt_f hp hc y).deriv
  have h2 : deriv (deriv (f x p c)) = f2 x p c := by
    rw [h1]; exact funext fun y => (hasDerivAt_f1 hp hc y).deriv
  exact ⟨h2, by rw [h2]; exact funext fun y => (hasDerivAt_f2 hp hc y).deriv⟩

lemma continuous_wgt (hp : 0 < p) (hc : 0 < c) : Continuous (wgt x p c) :=
  continuous_iff_continuousAt.2 fun y => (hasDerivAt_wgt hp hc y).continuousAt

/-- A point `y₀ < x` with `(x - y₀)²(1 - w(y₀)) > 1`. -/
lemma exists_far (hp : 0 < p) (hc : 0 < c) :
    ∃ y₀, y₀ < x ∧ 1 < (x - y₀) ^ 2 * (1 - wgt x p c y₀) := by
  set u := 2 + (p + c) / c with hu_def
  have hq : 0 < (p + c) / c := by positivity
  refine ⟨x - u, by linarith, ?_⟩
  have hP := Pmix_pos hp hc (x := x) (x - u)
  rw [one_sub_wgt hp hc, show x - (x - u) = u by ring]
  have hPle : Pmix x p c (x - u) ≤ p + c := by
    unfold Pmix; nlinarith [phi_le_one (x - (x - u))]
  have hu : (p + c) / c < u ^ 2 := by nlinarith
  rw [div_lt_iff₀ hc] at hu
  rw [← mul_div_assoc, lt_div_iff₀ hP]
  linarith

/-- C3: `f'' < 0` somewhere. -/
theorem exists_f2_neg (hp : 0 < p) (hc : 0 < c) : ∃ y, f2 x p c y < 0 := by
  obtain ⟨y₀, -, h⟩ := exists_far hp hc (x := x)
  obtain ⟨hw0, hw1⟩ := wgt_mem hp hc (x := x) y₀
  refine ⟨y₀, contra_neg _ _ hw0 hw1 ?_⟩
  rw [div_lt_iff₀ (by linarith)]; linarith

/-- C3: `f` is not convex on `ℝ`. -/
theorem not_convexOn_f (hp : 0 < p) (hc : 0 < c) : ¬ ConvexOn ℝ Set.univ (f x p c) := by
  intro hconv
  obtain ⟨y, hy⟩ := exists_f2_neg hp hc (x := x)
  have hmono : Monotone (deriv (f x p c)) := fun a b hab =>
    hconv.monotoneOn_deriv (fun z _ => (hasDerivAt_f hp hc z).differentiableAt) trivial trivial hab
  have hd : deriv (f x p c) = fun y => -(wgt x p c y) * (x - y) :=
    funext fun y => (hasDerivAt_f hp hc y).deriv
  rw [hd] at hmono
  linarith [(hasDerivAt_f1 hp hc y).nonneg_of_monotone hmono]

/-- C4: some `y` has `f''(y) = 0` and `f'''(y) ≠ 0`. -/
theorem exists_f2_zero (hp : 0 < p) (hc : 0 < c) :
    ∃ y, f2 x p c y = 0 ∧ f3 x p c y ≠ 0 := by
  obtain ⟨y₀, hy₀, h⟩ := exists_far hp hc (x := x)
  have hcont : ContinuousOn (fun y => (x - y) ^ 2 * (1 - wgt x p c y)) (Set.Icc y₀ x) :=
    (by fun_prop : Continuous fun y => (x - y) ^ 2).continuousOn.mul
      ((continuous_const.sub (continuous_wgt hp hc)).continuousOn)
  obtain ⟨y, -, hy⟩ := intermediate_value_Icc' hy₀.le hcont
    (show (1 : ℝ) ∈ Set.Icc _ _ from ⟨by simp, h.le⟩)
  obtain ⟨hw0, hw1⟩ := wgt_mem hp hc (x := x) y
  have hu : x - y ≠ 0 := by rintro h0; simp [h0] at hy
  refine ⟨y, ?_, ?_⟩
  · simp only [f2]; linear_combination (-wgt x p c y) * hy
  · simp only [f3]
    rw [contra_identity _ _ hy]
    have : 0 < 2 - wgt x p c y := by linarith
    exact mul_ne_zero (mul_ne_zero hw0.ne' hu) this.ne'

/-- C5: no generalized self-concordance bound `|f'''| ≤ M (f'')^{ν/2}` holds, for any `M` and
`ν > 0`. -/
theorem not_gen_selfconcordant (hp : 0 < p) (hc : 0 < c) :
    ∀ M ν : ℝ, 0 < ν → ∃ y, 0 ≤ f2 x p c y ∧ M * (f2 x p c y) ^ (ν / 2) < |f3 x p c y| := by
  intro M ν hν
  obtain ⟨y, h2, h3⟩ := exists_f2_zero hp hc (x := x)
  refine ⟨y, h2.ge, ?_⟩
  rw [h2, Real.zero_rpow (by positivity), mul_zero]
  exact abs_pos.2 h3

/-- C6: numeric instance of the report (`x = 0`, `p = 1/2`, second atom at `0` with weight `1/2`,
`y = 2`): `w = 1/(1+e²)` and `f''(2) < 0`. -/
theorem numeric :
    wgt 0 (1 / 2) ((1 / 2) * phi 0) 2 = 1 / (1 + Real.exp 2) ∧
    f2 0 (1 / 2) ((1 / 2) * phi 0) 2 < 0 := by
  have hw : wgt 0 (1 / 2) ((1 / 2) * phi 0) 2 = 1 / (1 + Real.exp 2) := by
    have hs : 0 < Real.sqrt (2 * π) := by positivity
    have he : Real.exp (-2) * Real.exp 2 = 1 := by rw [← Real.exp_add]; simp
    simp only [wgt, Pmix, phi]
    norm_num
    field_simp
    linear_combination he
  refine ⟨hw, ?_⟩
  simp only [f2, hw]
  convert contra_numeric using 2
  norm_num

end Contra

end Npmle

end
