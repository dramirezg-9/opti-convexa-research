import NpmleLean.Tanda2

/-!
# Tanda 3: `teo:local` (A), (B), (C), `obs:transicion`, `prop:kant` (pieces)

Dimension `d = 1` (kernel `phi` of `Contra.lean`), except H5 and H6 (any finite dimension).

* H1 (`teo:local`(A)): `hasDerivAt_Phi_line`, `local_strong_concavity`, `teo_local_A`.
* H2 (`teo:local`(C)): `local_contraction`, `local_linear_conv`, `opNorm_conj_lt_one`,
  `hasFDerivAt_emF`, `emF_eq_resp`, `emF_norm_lt_one`, `teo_local_C`.
* H3 (`teo:local`(B)): `critical_curve` (implicit function theorem), `teo_local_B`.
* H4 (`obs:transicion`): `Gk`, `Gk_disjoint`, `obs_transicion`, `isOpen_Gk`, `obs_transicion'`.
* H5 (`prop:kant`, pieces): `kant_third_bound`, `kant_second_lipschitz`, `kant_neg_on_ray`.
* H6 (Fréchet remark): `Psig_add`, `Psig_smul`, `abs_Psig_le`, `tv_dirac_sub`.
-/

open Finset Filter Topology MeasureTheory
open scoped ContDiff

noncomputable section

set_option linter.unusedSectionVars false

namespace Npmle

namespace Loc

variable {n k : ℕ}

/-! ### H1 (i): `Φ` and its first two derivatives along lines -/

/-- `P_π(x_l) = ∑_j p_j φ₁(x_l - y_j)` for `π = ∑_j p_j δ_{y_j}` (no normalization). -/
def PP (x : Fin n → ℝ) (p y : Fin k → ℝ) (l : Fin n) : ℝ := ∑ j, p j * phi (x l - y j)

/-- `Φ(p, y) = (1/n) ∑_l log P_π(x_l) - ∑_j p_j` (proof of `teo:local`). -/
def Phi (x : Fin n → ℝ) (p y : Fin k → ℝ) : ℝ := 1 / n * ∑ l, Real.log (PP x p y l) - ∑ j, p j

/-- `P'_l`, the derivative of `P_π(x_l)` in the direction `(a, b)`. -/
def PP1 (x : Fin n → ℝ) (p y a b : Fin k → ℝ) (l : Fin n) : ℝ :=
  ∑ j, (a j + p j * b j * (x l - y j)) * phi (x l - y j)

/-- `P''_l`, the second derivative of `P_π(x_l)` in the direction `(a, b)`. -/
def PP2 (x : Fin n → ℝ) (p y a b : Fin k → ℝ) (l : Fin n) : ℝ :=
  ∑ j, (2 * a j * b j * (x l - y j) + p j * b j ^ 2 * ((x l - y j) ^ 2 - 1)) * phi (x l - y j)

/-- First derivative of `Φ` at `(p, y)` in the direction `(a, b)`. -/
def Phi1 (x : Fin n → ℝ) (p y a b : Fin k → ℝ) : ℝ :=
  1 / n * ∑ l, PP1 x p y a b l / PP x p y l - ∑ j, a j

/-- Second derivative of `Φ` at `(p, y)` in the direction `(a, b)` (the general formula of the
proof of `teo:local`, before using `D' = 0`):
`∑_j (2 a_j b_j D'(y_j) + p_j b_j² D''(y_j)) - (1/n) ∑_l (P'_l / P_π(x_l))²`. -/
def Hq (x : Fin n → ℝ) (p y a b : Fin k → ℝ) : ℝ :=
  ∑ j, (2 * a j * b j * Dk1 x p y (y j) + p j * b j ^ 2 * Dk2 x p y (y j))
    - 1 / n * ∑ l, (PP1 x p y a b l / PP x p y l) ^ 2

lemma continuous_phi : Continuous phi := by unfold phi; fun_prop

lemma PP_pos (x : Fin n → ℝ) {p : Fin k → ℝ} (y : Fin k → ℝ) (hk : 0 < k) (hp : ∀ j, 0 < p j)
    (l : Fin n) : 0 < PP x p y l :=
  sum_pos (fun j _ => mul_pos (hp j) (phi_pos _)) ⟨⟨0, hk⟩, mem_univ _⟩

lemma line_apply (p a : Fin k → ℝ) (t : ℝ) (j : Fin k) : (p + t • a) j = p j + t * a j := by
  simp

theorem hasDerivAt_PP_line (x : Fin n → ℝ) (p y a b : Fin k → ℝ) (l : Fin n) (t : ℝ) :
    HasDerivAt (fun t => PP x (p + t • a) (y + t • b) l) (PP1 x (p + t • a) (y + t • b) a b l) t := by
  simp only [PP, PP1, line_apply]
  refine HasDerivAt.fun_sum fun j _ => ?_
  have hz : HasDerivAt (fun t : ℝ => y j + t * b j) (b j) t := by
    simpa using (hasDerivAt_mul_const (x := t) (b j)).const_add (y j)
  have hph := (hasDerivAt_phi_sub (x l) (y j + t * b j)).comp t hz
  have hp := (hasDerivAt_mul_const (x := t) (a j)).const_add (p j)
  refine (hp.mul hph).congr_deriv ?_
  simp only [Function.comp_apply]; ring

theorem hasDerivAt_PP1_line (x : Fin n → ℝ) (p y a b : Fin k → ℝ) (l : Fin n) (t : ℝ) :
    HasDerivAt (fun t => PP1 x (p + t • a) (y + t • b) a b l)
      (PP2 x (p + t • a) (y + t • b) a b l) t := by
  simp only [PP1, PP2, line_apply]
  refine HasDerivAt.fun_sum fun j _ => ?_
  have hz : HasDerivAt (fun t : ℝ => y j + t * b j) (b j) t := by
    simpa using (hasDerivAt_mul_const (x := t) (b j)).const_add (y j)
  have hph := (hasDerivAt_phi_sub (x l) (y j + t * b j)).comp t hz
  have hp := (hasDerivAt_mul_const (x := t) (a j)).const_add (p j)
  have hu : HasDerivAt (fun t : ℝ => x l - (y j + t * b j)) (-b j) t := hz.const_sub (x l)
  have hc := ((hp.mul_const (b j)).fun_mul hu).const_add (a j)
  refine (hc.fun_mul hph).congr_deriv ?_
  simp only [Function.comp_apply]; ring

/-- `(1/n) ∑_l P''_l / P_l = ∑_j (2 a_j b_j D'(y_j) + p_j b_j² D''(y_j))`. -/
lemma sum_PP2_div (x : Fin n → ℝ) (p y a b : Fin k → ℝ) :
    1 / n * ∑ l, PP2 x p y a b l / PP x p y l
      = ∑ j, (2 * a j * b j * Dk1 x p y (y j) + p j * b j ^ 2 * Dk2 x p y (y j)) := by
  simp only [PP2, PP, Dk1, Dk2, mul_sum, sum_div, ← sum_add_distrib]
  rw [sum_comm]
  refine sum_congr rfl fun j _ => sum_congr rfl fun l _ => ?_
  ring

/-- H1 (i): along every line `t ↦ (p + t a, y + t b)`, at every `t` where all `P_l > 0`,
`Φ` has derivative `Phi1` and `Phi1` has derivative `Hq` (both at the moving point). -/
theorem hasDerivAt_Phi_line (x : Fin n → ℝ) (p y a b : Fin k → ℝ) (t : ℝ)
    (hP : ∀ l, 0 < PP x (p + t • a) (y + t • b) l) :
    HasDerivAt (fun t => Phi x (p + t • a) (y + t • b)) (Phi1 x (p + t • a) (y + t • b) a b) t ∧
    HasDerivAt (fun t => Phi1 x (p + t • a) (y + t • b) a b) (Hq x (p + t • a) (y + t • b) a b) t := by
  constructor
  · have h1 := (HasDerivAt.fun_sum fun l (_ : l ∈ univ) =>
      (hasDerivAt_PP_line x p y a b l t).log (hP l).ne').const_mul (1 / (n : ℝ))
    have h2 : HasDerivAt (fun t => ∑ j, (p + t • a) j) (∑ j, a j) t := by
      simp only [line_apply]
      exact HasDerivAt.fun_sum fun j _ => by
        simpa using (hasDerivAt_mul_const (x := t) (a j)).const_add (p j)
    exact h1.sub h2
  · have h1 := (HasDerivAt.fun_sum fun l (_ : l ∈ univ) =>
      (hasDerivAt_PP1_line x p y a b l t).fun_div (hasDerivAt_PP_line x p y a b l t)
        (hP l).ne').const_mul (1 / (n : ℝ))
    have h2 := h1.sub_const (∑ j, a j)
    refine h2.congr_deriv ?_
    rw [Hq, ← sum_PP2_div, mul_sum, mul_sum, mul_sum, ← sum_sub_distrib]
    refine sum_congr rfl fun l _ => ?_
    have := (hP l).ne'
    field_simp


/-! ### H1 (ii): the quadratic form at the critical point, continuity and homogeneity -/

/-- At a critical point (`D'(y_j) = 0`), `Hq` is the quadratic form of `hess_gauss` (eq. `hess`). -/
lemma Hq_eq_hess (x : Fin n → ℝ) (p y a b : Fin k → ℝ) (hD1 : ∀ j, Dk1 x p y (y j) = 0) :
    Hq x p y a b = ∑ j, p j * b j ^ 2 * Dk2 x p y (y j) - 1 / n * ∑ l,
        ((∑ j, (a j + p j * b j * (x l - y j)) * phi (x l - y j)) /
          ∑ j, p j * phi (x l - y j)) ^ 2 := by
  simp only [Hq, hD1, mul_zero, zero_add, PP1, PP]

lemma Hq_smul (x : Fin n → ℝ) (p y a b : Fin k → ℝ) (s : ℝ) :
    Hq x p y (s • a) (s • b) = s ^ 2 * Hq x p y a b := by
  have h1 : ∀ l, PP1 x p y (s • a) (s • b) l = s * PP1 x p y a b l := fun l => by
    simp only [PP1, Pi.smul_apply, smul_eq_mul, mul_sum]
    exact sum_congr rfl fun j _ => by ring
  simp only [Hq, h1, Pi.smul_apply, smul_eq_mul, mul_sum, mul_sub]
  congr 1
  · exact sum_congr rfl fun j _ => by ring
  · exact sum_congr rfl fun l _ => by ring

lemma Hq_zero (x : Fin n → ℝ) (p y : Fin k → ℝ) : Hq x p y 0 0 = 0 := by
  simp [Hq, PP1]

/-- The parameter space `ℝ^k × ℝ^k` of `(p, y)` (with the sup norm). -/
abbrev E2 (k : ℕ) := (Fin k → ℝ) × (Fin k → ℝ)

/-- Euclidean squared norm `∑_j (a_j² + b_j²)` of `(a, b)`. -/
def sq2 (w : E2 k) : ℝ := ∑ j, (w.1 j ^ 2 + w.2 j ^ 2)

lemma sq2_nonneg (w : E2 k) : 0 ≤ sq2 w := sum_nonneg fun j _ => by positivity

lemma norm_sq_le_sq2 (w : E2 k) : ‖w‖ ^ 2 ≤ sq2 w := by
  have hr := Real.sqrt_nonneg (sq2 w)
  have hj : ∀ j, |w.1 j| ≤ Real.sqrt (sq2 w) ∧ |w.2 j| ≤ Real.sqrt (sq2 w) := fun j => by
    have h : w.1 j ^ 2 + w.2 j ^ 2 ≤ sq2 w :=
      single_le_sum (f := fun j => w.1 j ^ 2 + w.2 j ^ 2) (fun j _ => by positivity) (mem_univ j)
    constructor <;> refine Real.abs_le_sqrt ?_ <;> nlinarith [sq_nonneg (w.1 j), sq_nonneg (w.2 j)]
  have hw : ‖w‖ ≤ Real.sqrt (sq2 w) := by
    refine norm_prod_le_iff.2 ⟨(pi_norm_le_iff_of_nonneg hr).2 fun j => ?_,
      (pi_norm_le_iff_of_nonneg hr).2 fun j => ?_⟩
    · simpa [Real.norm_eq_abs] using (hj j).1
    · simpa [Real.norm_eq_abs] using (hj j).2
  calc ‖w‖ ^ 2 ≤ Real.sqrt (sq2 w) ^ 2 := pow_le_pow_left₀ (norm_nonneg _) hw 2
    _ = sq2 w := Real.sq_sqrt (sq2_nonneg w)

lemma sq2_eq_zero {w : E2 k} (h : sq2 w = 0) : w.1 = 0 ∧ w.2 = 0 := by
  have h' := (sum_eq_zero_iff_of_nonneg fun j (_ : j ∈ univ) => by positivity).1 h
  constructor <;> funext j <;> have := h' j (mem_univ j) <;> simp only [Pi.zero_apply] <;>
    nlinarith [sq_nonneg (w.1 j), sq_nonneg (w.2 j)]

lemma continuous_Hq_dir (x : Fin n → ℝ) (p y : Fin k → ℝ) :
    Continuous (fun w : E2 k => Hq x p y w.1 w.2) := by
  unfold Hq PP1 PP
  fun_prop

lemma Hq_eq_inv (x : Fin n → ℝ) (p y a b : Fin k → ℝ) :
    Hq x p y a b = ∑ j, (2 * a j * b j * (1 / n * ∑ l, (x l - y j) * phi (x l - y j) *
        (PP x p y l)⁻¹) + p j * b j ^ 2 * (1 / n * ∑ l, ((x l - y j) ^ 2 - 1) * phi (x l - y j) *
        (PP x p y l)⁻¹)) - 1 / n * ∑ l, (PP1 x p y a b l * (PP x p y l)⁻¹) ^ 2 := by
  simp only [Hq, Dk1, Dk2, div_eq_mul_inv, PP]

lemma continuousAt_sum {X ι : Type*} [TopologicalSpace X] (s : Finset ι) {f : ι → X → ℝ} {x : X}
    (h : ∀ i ∈ s, ContinuousAt (f i) x) : ContinuousAt (fun z => ∑ i ∈ s, f i z) x :=
  tendsto_finsetSum s h

lemma continuousAt_Hq (x : Fin n → ℝ) {p y : Fin k → ℝ} (hP : ∀ l, PP x p y l ≠ 0) (w : E2 k) :
    ContinuousAt (fun z : E2 k × E2 k => Hq x z.1.1 z.1.2 z.2.1 z.2.2) ((p, y), w) := by
  have hc := continuous_phi
  have hPP : ∀ l, Continuous (fun z : E2 k × E2 k => PP x z.1.1 z.1.2 l) := fun l => by
    unfold PP; fun_prop
  have hinv : ∀ l, ContinuousAt (fun z : E2 k × E2 k => (PP x z.1.1 z.1.2 l)⁻¹) ((p, y), w) :=
    fun l => (hPP l).continuousAt.inv₀ (hP l)
  set G : (E2 k × E2 k) × (Fin n → ℝ) → ℝ := fun q => ∑ j, (2 * q.1.2.1 j * q.1.2.2 j *
      (1 / n * ∑ l, (x l - q.1.1.2 j) * phi (x l - q.1.1.2 j) * q.2 l) + q.1.1.1 j * q.1.2.2 j ^ 2 *
      (1 / n * ∑ l, ((x l - q.1.1.2 j) ^ 2 - 1) * phi (x l - q.1.1.2 j) * q.2 l))
      - 1 / n * ∑ l, (PP1 x q.1.1.1 q.1.1.2 q.1.2.1 q.1.2.2 l * q.2 l) ^ 2 with hG
  have hGc : Continuous G := by simp only [hG, PP1]; fun_prop
  have he : (fun z : E2 k × E2 k => Hq x z.1.1 z.1.2 z.2.1 z.2.2)
      = G ∘ fun z => (z, fun l => (PP x z.1.1 z.1.2 l)⁻¹) :=
    funext fun z => Hq_eq_inv x _ _ _ _
  rw [he]
  exact hGc.continuousAt.comp (continuousAt_id.prodMk (continuousAt_pi.2 hinv))
/-! ### H1 (iii): uniform bound in a ball and strong concavity -/

/-- One-variable strong concavity: if `g' = g1`, `g1' = g2 ≤ -m` on `[0, 1]`, then
`(1 - t) g(0) + t g(1) + (m/2) t (1 - t) ≤ g(t)` for `t ∈ [0, 1]`. -/
lemma strong_concave_1d {g g1 g2 : ℝ → ℝ} {m : ℝ}
    (hg : ∀ t ∈ Set.Icc (0 : ℝ) 1, HasDerivAt g (g1 t) t)
    (hg1 : ∀ t ∈ Set.Icc (0 : ℝ) 1, HasDerivAt g1 (g2 t) t)
    (hm : ∀ t ∈ Set.Icc (0 : ℝ) 1, g2 t ≤ -m) {t : ℝ} (ht : t ∈ Set.Icc (0 : ℝ) 1) :
    (1 - t) * g 0 + t * g 1 + m / 2 * (t * (1 - t)) ≤ g t := by
  have hI : interior (Set.Icc (0 : ℝ) 1) = Set.Ioo 0 1 := interior_Icc
  have hsub : Set.Ioo (0 : ℝ) 1 ⊆ Set.Icc 0 1 := Set.Ioo_subset_Icc_self
  have hc : ConcaveOn ℝ (Set.Icc (0 : ℝ) 1) (fun s => g s + m / 2 * s ^ 2) := by
    refine concaveOn_of_hasDerivWithinAt2_nonpos (convex_Icc 0 1)
      (f' := fun s => g1 s + m * s) (f'' := fun s => g2 s + m) ?_ ?_ ?_ ?_
    · exact fun s hs => ((hg s hs).continuousAt.add (by fun_prop)).continuousWithinAt
    · intro s hs; rw [hI] at hs ⊢
      exact ((hg s (hsub hs)).add ((hasDerivAt_pow 2 s).const_mul (m / 2))
        |>.congr_deriv (by ring)).hasDerivWithinAt
    · intro s hs; rw [hI] at hs ⊢
      exact ((hg1 s (hsub hs)).add ((hasDerivAt_id s).const_mul m)
        |>.congr_deriv (by simp)).hasDerivWithinAt
    · intro s hs; rw [hI] at hs
      linarith [hm s (hsub hs)]
  have h := hc.2 (show (0 : ℝ) ∈ Set.Icc 0 1 from ⟨le_rfl, zero_le_one⟩)
    (show (1 : ℝ) ∈ Set.Icc 0 1 from ⟨zero_le_one, le_rfl⟩)
    (show (0 : ℝ) ≤ 1 - t by linarith [ht.2]) ht.1 (by ring)
  simp only [smul_eq_mul, mul_zero, mul_one, zero_add] at h
  nlinarith

/-- The set `{w : ∑_j (a_j² + b_j²) = 1}` is compact. -/
lemma isCompact_sphere2 : IsCompact {w : E2 k | sq2 w = 1} := by
  refine Metric.isCompact_of_isClosed_isBounded
    (isClosed_eq (by unfold sq2; fun_prop) continuous_const)
    (Metric.isBounded_closedBall (x := (0 : E2 k)) (r := 1) |>.subset fun w hw => ?_)
  rw [Metric.mem_closedBall, dist_zero_right]
  have h := norm_sq_le_sq2 w
  rw [show sq2 w = 1 from hw] at h
  nlinarith [norm_nonneg w]

/-- H1 (ii)+(iii) (`teo:local`(A), analytic core, `d = 1`). Let `p_j > 0`, `y` injective, data with
at least `k` distinct values, `D'(y_j) = 0` and `D''(y_j) < 0` (`k ≥ 1`). Then there are `r, c > 0`
such that on the ball `B = B((p, y), r)` of `ℝ^k × ℝ^k`:
* all weights are positive and the atoms are distinct;
* the second derivative of `Φ` along every direction is `≤ -c ∑_j (a_j² + b_j²)` at every point;
* `Φ` is `c`-strongly concave on `B` for the Euclidean norm (explicit inequality) and
  `StrongConcaveOn B c Φ` (Mathlib's notion, with the sup norm of the product). -/
theorem local_strong_concavity (x : Fin n → ℝ) (p y : Fin k → ℝ) (hk : 0 < k)
    (hp : ∀ j, 0 < p j) (hy : Function.Injective y) (e : Fin k → Fin n)
    (hxe : Function.Injective (x ∘ e)) (hD1 : ∀ j, Dk1 x p y (y j) = 0)
    (hD2 : ∀ j, Dk2 x p y (y j) < 0) :
    ∃ r > 0, ∃ c > 0,
      (∀ θ ∈ Metric.ball ((p, y) : E2 k) r, (∀ j, 0 < θ.1 j) ∧ Function.Injective θ.2) ∧
      (∀ θ ∈ Metric.ball ((p, y) : E2 k) r, ∀ a b : Fin k → ℝ,
        Hq x θ.1 θ.2 a b ≤ -c * sq2 ((a, b) : E2 k)) ∧
      (∀ u ∈ Metric.ball ((p, y) : E2 k) r, ∀ v ∈ Metric.ball ((p, y) : E2 k) r,
        ∀ t ∈ Set.Icc (0 : ℝ) 1,
        (1 - t) * Phi x u.1 u.2 + t * Phi x v.1 v.2 + c / 2 * (t * (1 - t)) * sq2 (u - v)
          ≤ Phi x ((1 - t) • u + t • v).1 ((1 - t) • u + t • v).2) ∧
      StrongConcaveOn (Metric.ball ((p, y) : E2 k) r) c (fun θ : E2 k => Phi x θ.1 θ.2) := by
  set K := {w : E2 k | sq2 w = 1}
  have hKc : IsCompact K := isCompact_sphere2
  set j0 : Fin k := ⟨0, hk⟩
  have hKne : K.Nonempty := ⟨(Pi.single j0 1, 0), by
    simp only [K, Set.mem_ofPred_eq, sq2, Pi.zero_apply]
    simp [Pi.single_apply]⟩
  obtain ⟨w0, hw0K, hw0max⟩ :=
    hKc.exists_isMaxOn hKne (continuous_Hq_dir x p y).continuousOn
  have hneg : ∀ w ∈ K, Hq x p y w.1 w.2 < 0 := fun w hw => by
    rw [Hq_eq_hess x p y _ _ hD1]
    refine (hess_gauss x p y hk hp hy e hxe hD1 hD2 w.1 w.2).2.2 ?_
    by_contra h
    push Not at h
    have : sq2 w = 0 := by simp [sq2, h.1, h.2]
    rw [show sq2 w = 1 from hw] at this
    exact one_ne_zero this
  set c := -Hq x p y w0.1 w0.2 / 2 with hc_def
  have hc : 0 < c := by have := hneg w0 hw0K; rw [hc_def]; linarith
  have hle : ∀ w ∈ K, Hq x p y w.1 w.2 < -c := fun w hw => by
    have := hw0max hw
    simp only [Set.mem_ofPred_eq] at this
    linarith
  have hPne : ∀ l, PP x p y l ≠ 0 := fun l => (PP_pos x y hk hp l).ne'
  -- eventually statements at `(p, y)`
  have ev1 : ∀ᶠ θ in 𝓝 ((p, y) : E2 k), ∀ w ∈ K, Hq x θ.1 θ.2 w.1 w.2 < -c := by
    refine hKc.eventually_forall_of_forall_eventually fun w hw => ?_
    exact (continuousAt_Hq x hPne w).eventually (Iio_mem_nhds (hle w hw))
  have ev2 : ∀ᶠ θ in 𝓝 ((p, y) : E2 k), ∀ j, 0 < θ.1 j := eventually_all.2 fun j =>
    ((continuous_apply j).comp continuous_fst).continuousAt.eventually (lt_mem_nhds (hp j))
  have ev3 : ∀ᶠ θ in 𝓝 ((p, y) : E2 k), ∀ i j, i ≠ j → θ.2 i ≠ θ.2 j :=
    eventually_all.2 fun i => eventually_all.2 fun j => by
      by_cases hij : i = j
      · exact Eventually.of_forall fun _ h => absurd hij h
      · have hc1 : Continuous fun θ : E2 k => θ.2 i := (continuous_apply i).comp continuous_snd
        have hc2 : Continuous fun θ : E2 k => θ.2 j := (continuous_apply j).comp continuous_snd
        filter_upwards [(isOpen_ne_fun hc1 hc2).mem_nhds (hy.ne hij)] with θ h _
        exact h
  obtain ⟨r, hr, hball⟩ := Metric.eventually_nhds_iff_ball.1 (ev1.and (ev2.and ev3))
  -- the uniform bound on the ball, all directions
  have hbound : ∀ θ ∈ Metric.ball ((p, y) : E2 k) r, ∀ a b : Fin k → ℝ,
      Hq x θ.1 θ.2 a b ≤ -c * sq2 ((a, b) : E2 k) := fun θ hθ a b => by
    rcases (sq2_nonneg ((a, b) : E2 k)).lt_or_eq with hS | hS
    · set σ := Real.sqrt (sq2 ((a, b) : E2 k))
      have hσ : 0 < σ := Real.sqrt_pos.2 hS
      have hσ2 : σ ^ 2 = sq2 ((a, b) : E2 k) := Real.sq_sqrt hS.le
      have hwK : ((σ⁻¹ • a, σ⁻¹ • b) : E2 k) ∈ K := by
        simp only [K, Set.mem_ofPred_eq, sq2, Pi.smul_apply, smul_eq_mul, mul_pow, ← mul_add,
          ← mul_sum]
        rw [show ∑ j, (a j ^ 2 + b j ^ 2) = sq2 ((a, b) : E2 k) from rfl, ← hσ2, inv_pow,
          inv_mul_cancel₀ (by positivity)]
      have h1 := (hball θ hθ).1 _ hwK
      have h2 : Hq x θ.1 θ.2 a b = σ ^ 2 * Hq x θ.1 θ.2 (σ⁻¹ • a) (σ⁻¹ • b) := by
        rw [← Hq_smul, smul_smul, smul_smul, mul_inv_cancel₀ hσ.ne', one_smul, one_smul]
      rw [h2, ← hσ2]
      simp only at h1
      nlinarith
    · obtain ⟨ha, hb⟩ := sq2_eq_zero hS.symm
      simp only at ha hb
      subst ha hb
      simp [Hq_zero, sq2]
  -- strong concavity along segments
  have hconv : ∀ u ∈ Metric.ball ((p, y) : E2 k) r, ∀ v ∈ Metric.ball ((p, y) : E2 k) r,
      ∀ t ∈ Set.Icc (0 : ℝ) 1,
      (1 - t) * Phi x u.1 u.2 + t * Phi x v.1 v.2 + c / 2 * (t * (1 - t)) * sq2 (u - v)
        ≤ Phi x ((1 - t) • u + t • v).1 ((1 - t) • u + t • v).2 := fun u hu v hv t ht => by
    set a := v.1 - u.1
    set b := v.2 - u.2
    have hmem : ∀ s ∈ Set.Icc (0 : ℝ) 1, u + s • (v - u) ∈ Metric.ball ((p, y) : E2 k) r :=
      fun s hs => (convex_ball _ _).add_smul_sub_mem hu hv hs
    have hPs : ∀ s ∈ Set.Icc (0 : ℝ) 1, ∀ l, 0 < PP x (u.1 + s • a) (u.2 + s • b) l :=
      fun s hs l => PP_pos x _ hk (hball _ (hmem s hs)).2.1 l
    have hsq : sq2 (u - v) = sq2 ((a, b) : E2 k) := by
      simp only [sq2, a, b, Prod.fst_sub, Prod.snd_sub, Pi.sub_apply]
      exact sum_congr rfl fun j _ => by ring
    have h := strong_concave_1d (g := fun s => Phi x (u.1 + s • a) (u.2 + s • b))
      (g1 := fun s => Phi1 x (u.1 + s • a) (u.2 + s • b) a b)
      (g2 := fun s => Hq x (u.1 + s • a) (u.2 + s • b) a b) (m := c * sq2 ((a, b) : E2 k))
      (fun s hs => (hasDerivAt_Phi_line x u.1 u.2 a b s (hPs s hs)).1)
      (fun s hs => (hasDerivAt_Phi_line x u.1 u.2 a b s (hPs s hs)).2)
      (fun s hs => by
        have := hbound _ (hmem s hs) a b
        simp only [Prod.fst_add, Prod.snd_add, Prod.smul_fst, Prod.smul_snd, Prod.fst_sub,
          Prod.snd_sub] at this
        linarith) ht
    have e0 : u.1 + (0 : ℝ) • a = u.1 ∧ u.2 + (0 : ℝ) • b = u.2 := by simp
    have e1 : u.1 + (1 : ℝ) • a = v.1 ∧ u.2 + (1 : ℝ) • b = v.2 := by simp [a, b]
    have et : ((1 - t) • u + t • v).1 = u.1 + t • a ∧ ((1 - t) • u + t • v).2 = u.2 + t • b := by
      constructor <;> funext j <;> simp [a, b] <;> ring
    simp only [e0, e1] at h
    rw [et.1, et.2, hsq]
    linarith
  refine ⟨r, hr, c, hc, fun θ hθ => ⟨(hball θ hθ).2.1, fun i j h => ?_⟩, hbound, hconv, ?_⟩
  · by_contra hij
    exact (hball θ hθ).2.2 i j hij h
  · refine ⟨convex_ball _ _, fun u hu v hv a b ha hb hab => ?_⟩
    have ha' : a = 1 - b := by linarith
    subst ha'
    have h := hconv u hu v hv b ⟨hb, by linarith⟩
    have hn : ‖u - v‖ ^ 2 ≤ sq2 (u - v) := norm_sq_le_sq2 _
    have hab' : 0 ≤ (1 - b) * b := mul_nonneg ha hb
    simp only [smul_eq_mul]
    nlinarith [mul_le_mul_of_nonneg_left hn (mul_nonneg hab' hc.le)]

/-! ### H1: connection with the NPMLE -/

/-- The kernel `φ` of `Measure.lean` on `ℝ` is `phi`. -/
lemma φ_eq_phi (u : ℝ) : Meas.φ u = phi u := by
  have hk : Meas.kc ℝ = 1 / Real.sqrt (2 * Real.pi) := by
    unfold Meas.kc
    rw [Module.finrank_self, Nat.cast_one, neg_div, Real.rpow_neg (by positivity),
      Real.sqrt_eq_rpow, one_div, one_div]
  rw [Meas.φ_real, hk]
  unfold phi
  ring

/-- `PP` is `P_π` of the measure `mixMeas p y` (for `p ≥ 0`). -/
lemma PP_eq_Pm (x : Fin n → ℝ) {p : Fin k → ℝ} (y : Fin k → ℝ) (hp : ∀ j, 0 ≤ p j) (l : Fin n) :
    PP x p y l = Meas.Pm (Meas.mixMeas p y) (x l) := by
  rw [Meas.Pm_mixMeas y hp, PP]
  simp only [φ_eq_phi]

/-- `Dk` is `D` of the measure `mixMeas p y` (for `p ≥ 0`). -/
lemma Dk_eq_Dm (x : Fin n → ℝ) {p : Fin k → ℝ} (y : Fin k → ℝ) (hp : ∀ j, 0 ≤ p j) :
    Dk x p y = Meas.Dm x (Meas.mixMeas p y) := by
  funext z
  simp only [Dk, Meas.Dm, ← PP_eq_Pm x y hp, φ_eq_phi, PP]

/-- `Dk1` is the derivative `Dm1R` of `D` of the measure `mixMeas p y` (for `p ≥ 0`). -/
lemma Dk1_eq_Dm1R (x : Fin n → ℝ) {p : Fin k → ℝ} (y : Fin k → ℝ) (hp : ∀ j, 0 ≤ p j) :
    Dk1 x p y = Meas.Dm1R x (Meas.mixMeas p y) := by
  funext z
  simp only [Dk1, Meas.Dm1R, ← PP_eq_Pm x y hp, φ_eq_phi, PP]

/-- `Φ = ℓ_X - 1` on mixtures with `p ≥ 0`, `∑_j p_j = 1`. -/
lemma Phi_eq_ellm (x : Fin n → ℝ) {p : Fin k → ℝ} (y : Fin k → ℝ) (hp : ∀ j, 0 ≤ p j)
    (h1 : ∑ j, p j = 1) : Phi x p y = Meas.ellm x (Meas.mixMeas p y) - 1 := by
  simp only [Phi, Meas.ellm, ← PP_eq_Pm x y hp, h1]

/-- If at least `k` distinct values occur among the data, there is `e : Fin k → Fin n` with
`x ∘ e` injective. -/
lemma exists_distinct_data (x : Fin n → ℝ) (hk : k ≤ (univ.image x).card) :
    ∃ e : Fin k → Fin n, Function.Injective (x ∘ e) := by
  set T := univ.image x
  set f := T.orderEmbOfFin rfl
  have hmem : ∀ j : Fin k, ∃ i, x i = f (Fin.castLE hk j) := fun j => by
    obtain ⟨i, -, hi⟩ := mem_image.1 (T.orderEmbOfFin_mem rfl (Fin.castLE hk j))
    exact ⟨i, hi⟩
  choose e he using hmem
  refine ⟨e, fun a b hab => ?_⟩
  simp only [Function.comp_apply, he] at hab
  exact Fin.castLE_injective hk (f.injective hab)

/-- The NPMLE on `ℝ` with support `{y_1, …, y_k}` (`y` injective) is `mixMeas p y` with
`p_j = μ{y_j} > 0`, `∑ p_j = 1`, `k ≥ 1`, and at least `k` distinct data. -/
theorem npmle_as_mix (hn : 0 < n) (x : Fin n → ℝ) (μ : Measure ℝ) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure ℝ, IsProbabilityMeasure ν → Meas.ellm x ν ≤ Meas.ellm x μ)
    (y : Fin k → ℝ) (hy : Function.Injective y) (hsupp : μ.support = Set.range y) :
    0 < k ∧ (∀ j, 0 < μ.real {y j}) ∧ ∑ j, μ.real {y j} = 1 ∧
      Meas.mixMeas (fun j => μ.real {y j}) y = μ ∧ k ≤ (univ.image x).card := by
  classical
  obtain ⟨Z, hZ, hcard, hμ⟩ := Meas.npmle_eq_sum_dirac hn x μ hmax
  have hZy : Z = univ.image y := Finset.coe_injective (by rw [hZ, hsupp]; simp)
  have hsum : μ = ∑ j, μ {y j} • Measure.dirac (y j) := by
    conv_lhs => rw [hμ]
    rw [hZy, sum_image fun a _ b _ h => hy h]
  have hcardk : Z.card = k := by rw [hZy, card_image_of_injective _ hy, card_univ, Fintype.card_fin]
  have hk : 0 < k := by
    rcases Nat.eq_zero_or_pos k with h | h
    · subst h
      have : μ = 0 := by rw [hsum]; simp
      exact absurd this (IsProbabilityMeasure.ne_zero μ)
    · exact h
  have hpos : ∀ j, 0 < μ.real {y j} := fun j => by
    refine ENNReal.toReal_pos (fun h0 => ?_) (measure_ne_top _ _)
    -- otherwise the support would lie in the closed set `Z \ {y j}`
    set Z' := Z.erase (y j)
    have hnull : μ (↑Z')ᶜ = 0 := by
      have hsub : ((↑Z' : Set ℝ))ᶜ ⊆ (↑Z)ᶜ ∪ {y j} := fun z hz => by
        by_cases h : z = y j
        · exact Or.inr h
        · left; intro hzZ; exact hz (by simp [Z', h, hzZ])
      refine measure_mono_null hsub (measure_union_null ?_ h0)
      rw [hZ]; exact Measure.measure_compl_support
    have hS := Measure.support_subset_of_isClosed Z'.finite_toSet.isClosed (mem_ae_iff.2 hnull)
    have hyj : y j ∈ μ.support := by rw [hsupp]; exact ⟨j, rfl⟩
    simpa [Z'] using hS hyj
  have hmix : Meas.mixMeas (fun j => μ.real {y j}) y = μ := by
    rw [Meas.mixMeas]
    conv_rhs => rw [hsum]
    refine sum_congr rfl fun j _ => ?_
    rw [measureReal_def, ENNReal.ofReal_toReal (measure_ne_top _ _)]
  have h1 : ∑ j, μ.real {y j} = 1 := by
    have hu : μ Set.univ = ∑ j, μ {y j} := by
      conv_lhs => rw [hsum]
      simp
    simp only [measureReal_def]
    rw [← ENNReal.toReal_sum fun j _ => measure_ne_top _ _, ← hu, measure_univ, ENNReal.toReal_one]
  exact ⟨hk, hpos, h1, hmix, hcardk ▸ hcard⟩

/-- The hypotheses of `local_strong_concavity` at an NPMLE: `D'(y_j) = 0` (from the audited
`necessity` and `Dm_eq_one_support`), `D''(y_j) < 0` (from (III), stated for `Dm1R`, the derivative
of `D_μ`), `p_j > 0` and at least `k` distinct data (from `npmle_eq_sum_dirac`). -/
theorem npmle_local_hyps (hn : 0 < n) (x : Fin n → ℝ) (μ : Measure ℝ) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure ℝ, IsProbabilityMeasure ν → Meas.ellm x ν ≤ Meas.ellm x μ)
    (y : Fin k → ℝ) (hy : Function.Injective y) (hsupp : μ.support = Set.range y)
    (hIII : ∀ j, ∃ c < 0, HasDerivAt (Meas.Dm1R x μ) c (y j))
    (p : Fin k → ℝ) (hpdef : ∀ j, p j = μ.real {y j}) :
    0 < k ∧ (∀ j, 0 < p j) ∧ ∑ j, p j = 1 ∧ Meas.mixMeas p y = μ ∧
      (∃ e : Fin k → Fin n, Function.Injective (x ∘ e)) ∧
      (∀ j, Dk x p y (y j) = 1) ∧ (∀ j, Dk1 x p y (y j) = 0) ∧ (∀ j, Dk2 x p y (y j) < 0) := by
  have hp' : p = fun j => μ.real {y j} := funext hpdef
  subst hp'
  obtain ⟨hk, hpos, h1, hmix, hcard⟩ := npmle_as_mix hn x μ hmax y hy hsupp
  have hp0 : ∀ j, 0 ≤ μ.real {y j} := fun j => (hpos j).le
  have hDk : Dk x (fun j => μ.real {y j}) y = Meas.Dm x μ := by rw [Dk_eq_Dm x y hp0, hmix]
  have hDk1 : Dk1 x (fun j => μ.real {y j}) y = Meas.Dm1R x μ := by
    rw [Dk1_eq_Dm1R x y hp0, hmix]
  have hone : ∀ j, Dk x (fun j => μ.real {y j}) y (y j) = 1 := fun j => by
    rw [hDk]; exact Meas.Dm_eq_one_support hn x μ hmax _ (by rw [hsupp]; exact ⟨j, rfl⟩)
  refine ⟨hk, hpos, h1, hmix, exists_distinct_data x hcard, hone, fun j => ?_, fun j => ?_⟩
  · refine IsLocalMax.hasDerivAt_eq_zero (Eventually.of_forall fun z => ?_)
      (hasDerivAt_Dk x (fun j => μ.real {y j}) y (y j)).1
    rw [hone j, hDk]; exact Meas.necessity hn x μ hmax z
  · obtain ⟨c, hc, hder⟩ := hIII j
    have h2 := (hasDerivAt_Dk x (fun j => μ.real {y j}) y (y j)).2
    rw [hDk1] at h2
    rw [h2.unique hder]; exact hc

/-- H1 (`teo:local`(A), `d = 1`). Let `μ` be the NPMLE of `x`, with support exactly the `k` distinct
points `y_1, …, y_k`, satisfying (III): `D''_μ(y_j) < 0` (as the derivative of `Dm1R = D'_μ`).
With `p_j = μ{y_j}` (so `μ = ∑_j p_j δ_{y_j}`, `p_j > 0`, `∑ p_j = 1`), there are `r, c > 0` with:
on the ball `B` of radius `r` around `(p, y)` in `ℝ^k × ℝ^k`, weights stay positive and atoms
distinct; the second derivative of `Φ` along every direction `(a, b)` at every point of `B` is
`≤ -c ∑_j (a_j² + b_j²)` (it is `Hq`, by `hasDerivAt_Phi_line`); `Φ` is `c`-strongly concave on `B`;
and `ℓ_X` is `c`-strongly concave (Euclidean norm) on the convex set `B ∩ {∑_j p_j = 1}`, i.e. in
a neighbourhood of `π̂` in `Π_k`. (Hypothesis (II) is not needed for (A).) -/
theorem teo_local_A (hn : 0 < n) (x : Fin n → ℝ) (μ : Measure ℝ) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure ℝ, IsProbabilityMeasure ν → Meas.ellm x ν ≤ Meas.ellm x μ)
    (y : Fin k → ℝ) (hy : Function.Injective y) (hsupp : μ.support = Set.range y)
    (hIII : ∀ j, ∃ c < 0, HasDerivAt (Meas.Dm1R x μ) c (y j))
    (p : Fin k → ℝ) (hpdef : ∀ j, p j = μ.real {y j}) :
    (∀ j, 0 < p j) ∧ ∑ j, p j = 1 ∧ Meas.mixMeas p y = μ ∧
    ∃ r > 0, ∃ c > 0,
      (∀ θ ∈ Metric.ball ((p, y) : E2 k) r, (∀ j, 0 < θ.1 j) ∧ Function.Injective θ.2) ∧
      (∀ θ ∈ Metric.ball ((p, y) : E2 k) r, ∀ a b : Fin k → ℝ,
        Hq x θ.1 θ.2 a b ≤ -c * sq2 ((a, b) : E2 k)) ∧
      StrongConcaveOn (Metric.ball ((p, y) : E2 k) r) c (fun θ : E2 k => Phi x θ.1 θ.2) ∧
      (∀ u ∈ Metric.ball ((p, y) : E2 k) r, ∀ v ∈ Metric.ball ((p, y) : E2 k) r,
        ∑ j, u.1 j = 1 → ∑ j, v.1 j = 1 → ∀ t ∈ Set.Icc (0 : ℝ) 1,
        (1 - t) * Meas.ellm x (Meas.mixMeas u.1 u.2) + t * Meas.ellm x (Meas.mixMeas v.1 v.2)
          + c / 2 * (t * (1 - t)) * sq2 (u - v)
          ≤ Meas.ellm x (Meas.mixMeas ((1 - t) • u + t • v).1 ((1 - t) • u + t • v).2)) := by
  obtain ⟨hk, hpos, h1, hmix, ⟨e, hxe⟩, -, hD1, hD2⟩ :=
    npmle_local_hyps hn x μ hmax y hy hsupp hIII p hpdef
  obtain ⟨r, hr, c, hc, hball, hbound, hconv, hstrong⟩ :=
    local_strong_concavity x p y hk hpos hy e hxe hD1 hD2
  refine ⟨hpos, h1, hmix, r, hr, c, hc, hball, hbound, hstrong, fun u hu v hv hu1 hv1 t ht => ?_⟩
  have hw := (convex_ball ((p, y) : E2 k) r) hu hv (by linarith [ht.2] : (0 : ℝ) ≤ 1 - t) ht.1
    (by ring)
  have hw1 : ∑ j, ((1 - t) • u + t • v).1 j = 1 := by
    simp only [Prod.fst_add, Prod.smul_fst, Pi.add_apply, Pi.smul_apply, smul_eq_mul,
      sum_add_distrib, ← mul_sum, hu1, hv1]
    ring
  have e1 := Phi_eq_ellm x u.2 (fun j => ((hball u hu).1 j).le) hu1
  have e2 := Phi_eq_ellm x v.2 (fun j => ((hball v hv).1 j).le) hv1
  have e3 := Phi_eq_ellm x ((1 - t) • u + t • v).2 (fun j => ((hball _ hw).1 j).le) hw1
  have := hconv u hu v hv t ht
  rw [e1, e2, e3] at this
  linarith

/-! ### H2: local linear convergence at a fixed point (general lemmas, no Ostrowski) -/

section Contraction

variable {V W : Type*} [NormedAddCommGroup V] [NormedSpace ℝ V] [NormedAddCommGroup W]
  [NormedSpace ℝ W]

/-- H2 (general contraction lemma): if `F(θ) = θ`, `F` is differentiable at `θ` with
`‖DF(θ)‖ ≤ q` and `q < q' < 1`, there is a ball `B(θ, r)` with `‖F z - θ‖ ≤ q' ‖z - θ‖` on it;
the iterates of any `z ∈ B` stay in `B` and `‖F^t z - θ‖ ≤ q'^t ‖z - θ‖`. -/
theorem local_contraction {F : V → V} {θ : V} {J : V →L[ℝ] V} {q q' : ℝ} (hfix : F θ = θ)
    (hF : HasFDerivAt F J θ) (hJ : ‖J‖ ≤ q) (hqq : q < q') (hq1 : q' < 1) :
    ∃ r > 0, (∀ z ∈ Metric.ball θ r, ‖F z - θ‖ ≤ q' * ‖z - θ‖) ∧
      ∀ z ∈ Metric.ball θ r, ∀ t : ℕ, F^[t] z ∈ Metric.ball θ r ∧
        ‖F^[t] z - θ‖ ≤ q' ^ t * ‖z - θ‖ := by
  have hq0 : 0 ≤ q := (norm_nonneg J).trans hJ
  have hq'0 : 0 ≤ q' := hq0.trans hqq.le
  have ho := hF.isLittleO.def (show 0 < q' - q by linarith)
  obtain ⟨r, hr, hball⟩ := Metric.eventually_nhds_iff_ball.1 ho
  have hstep : ∀ z ∈ Metric.ball θ r, ‖F z - θ‖ ≤ q' * ‖z - θ‖ := fun z hz => by
    have h1 := hball z hz
    rw [hfix] at h1
    have h2 : ‖J (z - θ)‖ ≤ q * ‖z - θ‖ :=
      (J.le_opNorm _).trans (mul_le_mul_of_nonneg_right hJ (norm_nonneg _))
    calc ‖F z - θ‖ = ‖(F z - θ - J (z - θ)) + J (z - θ)‖ := by rw [sub_add_cancel]
      _ ≤ ‖F z - θ - J (z - θ)‖ + ‖J (z - θ)‖ := norm_add_le _ _
      _ ≤ (q' - q) * ‖z - θ‖ + q * ‖z - θ‖ := add_le_add h1 h2
      _ = q' * ‖z - θ‖ := by ring
  refine ⟨r, hr, hstep, fun z hz t => ?_⟩
  induction t with
  | zero => simpa using hz
  | succ t ih =>
    rw [Function.iterate_succ_apply']
    have h := hstep _ ih.1
    have hd : ‖F^[t] z - θ‖ < r := by rw [← dist_eq_norm]; exact ih.1
    refine ⟨?_, ?_⟩
    · rw [Metric.mem_ball, dist_eq_norm]
      calc ‖F (F^[t] z) - θ‖ ≤ q' * ‖F^[t] z - θ‖ := h
        _ ≤ 1 * ‖F^[t] z - θ‖ := mul_le_mul_of_nonneg_right hq1.le (norm_nonneg _)
        _ < r := by linarith
    · calc ‖F (F^[t] z) - θ‖ ≤ q' * ‖F^[t] z - θ‖ := h
        _ ≤ q' * (q' ^ t * ‖z - θ‖) := mul_le_mul_of_nonneg_left ih.2 hq'0
        _ = q' ^ (t + 1) * ‖z - θ‖ := by ring

/-- H2 (contraction in another norm): if `F(θ) = θ`, `F` has derivative `J` at `θ`, and for some
linear isomorphism `T : V ≃ W` the conjugate `T J T⁻¹` has operator norm `< 1` (i.e. `‖J‖ < 1` in
the norm `‖T ·‖`), then `F` converges linearly near `θ`: there are `q < 1`, `C` and `r > 0` with
`‖F^t z - θ‖ ≤ C q^t ‖z - θ‖` for all `z ∈ B(θ, r)` and all `t`. -/
theorem local_linear_conv {F : V → V} {θ : V} {J : V →L[ℝ] V} (T : V ≃L[ℝ] W) (hfix : F θ = θ)
    (hF : HasFDerivAt F J θ)
    (hJ : ‖(T : V →L[ℝ] W).comp (J.comp (T.symm : W →L[ℝ] V))‖ < 1) :
    ∃ q, 0 ≤ q ∧ q < 1 ∧ ∃ C, 0 ≤ C ∧ ∃ r > 0, ∀ z ∈ Metric.ball θ r, ∀ t : ℕ,
      ‖F^[t] z - θ‖ ≤ C * q ^ t * ‖z - θ‖ := by
  set M := (T : V →L[ℝ] W).comp (J.comp (T.symm : W →L[ℝ] V))
  set G : W → W := fun w => T (F (T.symm w))
  have hGfix : G (T θ) = T θ := by simp [G, hfix]
  have hG : HasFDerivAt G M (T θ) := by
    have h1 : HasFDerivAt F J (T.symm (T θ)) := by simpa using hF
    exact (T : V →L[ℝ] W).hasFDerivAt.comp _ (h1.comp _ (T.symm : W →L[ℝ] V).hasFDerivAt)
  set q' := (‖M‖ + 1) / 2
  obtain ⟨r', hr', -, hit⟩ := local_contraction hGfix hG le_rfl (show ‖M‖ < q' by
    simp only [q']; linarith) (show q' < 1 by simp only [q']; linarith)
  have hiter : ∀ (t : ℕ) (z : V), F^[t] z = T.symm (G^[t] (T z)) := fun t => by
    induction t with
    | zero => intro z; simp
    | succ t ih =>
      intro z
      rw [Function.iterate_succ_apply', Function.iterate_succ_apply', ih]
      simp [G]
  refine ⟨q', by positivity, by simp only [q']; linarith, ‖(T.symm : W →L[ℝ] V)‖ * ‖(T : V →L[ℝ] W)‖,
    by positivity, r' / (‖(T : V →L[ℝ] W)‖ + 1), by positivity, fun z hz t => ?_⟩
  have hTz : ‖T z - T θ‖ ≤ ‖(T : V →L[ℝ] W)‖ * ‖z - θ‖ := by
    rw [← map_sub]; exact (T : V →L[ℝ] W).le_opNorm _
  have hzb : T z ∈ Metric.ball (T θ) r' := by
    rw [Metric.mem_ball, dist_eq_norm]
    rw [Metric.mem_ball, dist_eq_norm, lt_div_iff₀ (by positivity)] at hz
    have h0 : 0 ≤ ‖(T : V →L[ℝ] W)‖ := norm_nonneg _
    nlinarith [norm_nonneg (z - θ)]
  have h := (hit (T z) hzb t).2
  rw [hiter]
  calc ‖T.symm (G^[t] (T z)) - θ‖ = ‖(T.symm : W →L[ℝ] V) (G^[t] (T z) - T θ)‖ := by simp
    _ ≤ ‖(T.symm : W →L[ℝ] V)‖ * ‖G^[t] (T z) - T θ‖ := ContinuousLinearMap.le_opNorm _ _
    _ ≤ ‖(T.symm : W →L[ℝ] V)‖ * (q' ^ t * (‖(T : V →L[ℝ] W)‖ * ‖z - θ‖)) := by
        gcongr
        exact h.trans (mul_le_mul_of_nonneg_left hTz (by positivity))
    _ = _ := by ring

/-- H2 (finite-dimensional spectral step): let `T : V ≃ W` with `W` a finite-dimensional inner
product space. If `J` is symmetric for `⟪T ·, T ·⟫` and `|⟪T (J u), T u⟫| < ‖T u‖²` for `u ≠ 0`,
then `‖T J T⁻¹‖ < 1` (compactness of the unit sphere + `norm_eq_iSup_rayleighQuotient`). -/
theorem opNorm_conj_lt_one {V W : Type*} [NormedAddCommGroup V] [NormedSpace ℝ V]
    [NormedAddCommGroup W] [InnerProductSpace ℝ W] [FiniteDimensional ℝ W] [Nontrivial W]
    (T : V ≃L[ℝ] W) (J : V →L[ℝ] V)
    (hsym : ∀ u u', inner ℝ (T (J u)) (T u') = inner ℝ (T u) (T (J u')))
    (hlt : ∀ u, u ≠ 0 → |inner ℝ (T (J u)) (T u)| < ‖T u‖ ^ 2) :
    ‖(T : V →L[ℝ] W).comp (J.comp (T.symm : W →L[ℝ] V))‖ < 1 := by
  set M := (T : V →L[ℝ] W).comp (J.comp (T.symm : W →L[ℝ] V))
  have hM : ∀ w, M w = T (J (T.symm w)) := fun w => rfl
  have hsymM : (M : W →ₗ[ℝ] W).IsSymmetric := fun w w' => by
    simp only [ContinuousLinearMap.coe_coe, hM]
    simpa using hsym (T.symm w) (T.symm w')
  have hK : IsCompact (Metric.sphere (0 : W) 1) := isCompact_sphere 0 1
  have hne : (Metric.sphere (0 : W) 1).Nonempty := NormedSpace.sphere_nonempty.2 zero_le_one
  have hfc : Continuous fun w : W => |inner ℝ (M w) w| := by fun_prop
  obtain ⟨w0, hw0, hmax⟩ := hK.exists_isMaxOn hne hfc.continuousOn
  set q0 := |inner ℝ (M w0) w0|
  have hw0n : ‖w0‖ = 1 := by simpa using hw0
  have hq0 : q0 < 1 := by
    have hu : T.symm w0 ≠ 0 := fun h => by
      have : w0 = 0 := by simpa using congrArg T h
      rw [this, norm_zero] at hw0n; exact zero_ne_one hw0n
    have := hlt _ hu
    show |inner ℝ (M w0) w0| < 1
    rw [hM]
    simpa [hw0n] using this
  have hbound : ∀ w, |inner ℝ (M w) w| ≤ q0 * ‖w‖ ^ 2 := fun w => by
    rcases eq_or_ne w 0 with rfl | hw
    · simp
    have hn : 0 < ‖w‖ := norm_pos_iff.2 hw
    have hs : ‖w‖⁻¹ • w ∈ Metric.sphere (0 : W) 1 := by
      simp [norm_smul, inv_mul_cancel₀ hn.ne']
    have h := hmax hs
    simp only [Set.mem_ofPred_eq, map_smul, inner_smul_left, inner_smul_right,
      RCLike.conj_to_real] at h
    rw [show ‖w‖⁻¹ * (‖w‖⁻¹ * inner ℝ (M w) w) = (‖w‖ ^ 2)⁻¹ * inner ℝ (M w) w by ring,
      abs_mul, abs_of_pos (by positivity), inv_mul_le_iff₀ (by positivity)] at h
    linarith
  have hnorm := ContinuousLinearMap.norm_eq_iSup_rayleighQuotient M hsymM
  rw [hnorm]
  refine lt_of_le_of_lt (ciSup_le fun w => ?_) hq0
  rcases eq_or_ne w 0 with rfl | hw
  · simp [q0]
  have hn : 0 < ‖w‖ := norm_pos_iff.2 hw
  have hn2 : 0 < ‖w‖ ^ 2 := by positivity
  rw [ContinuousLinearMap.rayleighQuotient, ContinuousLinearMap.reApplyInnerSelf_apply,
    RCLike.re_to_real, abs_div, abs_of_pos hn2, div_le_iff₀ hn2]
  exact hbound w

end Contraction

/-! ### H4: `obs:transicion`, topological part -/

/-- In a preconnected space, pairwise disjoint open sets `G k`, two of which (with different
indices) are nonempty, do not cover the space. -/
theorem not_cover_of_disjoint_open {X : Type*} [TopologicalSpace X] [PreconnectedSpace X]
    (G : ℕ → Set X) (hopen : ∀ k, IsOpen (G k))
    (hdisj : Pairwise fun k₁ k₂ => Disjoint (G k₁) (G k₂)) {k₁ k₂ : ℕ} (hne : k₁ ≠ k₂)
    (h₁ : (G k₁).Nonempty) (h₂ : (G k₂).Nonempty) : ⋃ k, G k ≠ Set.univ := by
  intro hcov
  have hcompl : (G k₁)ᶜ = ⋃ k ∈ {k | k ≠ k₁}, G k := by
    ext z
    simp only [Set.mem_compl_iff, Set.mem_iUnion, Set.mem_ofPred_eq, exists_prop]
    constructor
    · intro hz
      obtain ⟨k, hk⟩ := Set.mem_iUnion.1 (hcov ▸ Set.mem_univ z)
      exact ⟨k, fun h => hz (h ▸ hk), hk⟩
    · rintro ⟨k, hk, hzk⟩ hz
      exact Set.disjoint_left.1 (hdisj hk) hzk hz
  have hclopen : IsClopen (G k₁) := ⟨by
    rw [← isOpen_compl_iff, hcompl]
    exact isOpen_biUnion fun k _ => hopen k, hopen k₁⟩
  have huniv := hclopen.eq_univ h₁
  obtain ⟨z, hz⟩ := h₂
  exact Set.disjoint_left.1 (hdisj hne) (huniv ▸ Set.mem_univ z) hz

/-- `G_k` of `obs:transicion` (`d = 1`): data `X ∈ ℝⁿ` whose NPMLE `μ` has exactly `k` atoms
`y_1, …, y_k` and satisfies (II) `D_μ < 1` off the support and (III) `D''_μ(y_j) < 0`. -/
def Gk (n k : ℕ) : Set (Fin n → ℝ) :=
  {X | ∃ μ : Measure ℝ, IsProbabilityMeasure μ ∧
    (∀ ν : Measure ℝ, IsProbabilityMeasure ν → Meas.ellm X ν ≤ Meas.ellm X μ) ∧
    ∃ y : Fin k → ℝ, Function.Injective y ∧ μ.support = Set.range y ∧
      (∀ z, z ∉ Set.range y → Meas.Dm X μ z < 1) ∧
      ∀ j, ∃ c < 0, HasDerivAt (Meas.Dm1R X μ) c (y j)}

/-- The sets `G_k` are pairwise disjoint (`n > 0`; by uniqueness of the NPMLE). -/
theorem Gk_disjoint (hn : 0 < n) : Pairwise fun k₁ k₂ => Disjoint (Gk n k₁) (Gk n k₂) := by
  intro k₁ k₂ hne
  refine Set.disjoint_left.2 fun X h₁ h₂ => hne ?_
  obtain ⟨μ, hμ, hμmax, y₁, hy₁, hs₁, -⟩ := h₁
  obtain ⟨ν, hν, hνmax, y₂, hy₂, hs₂, -⟩ := h₂
  have := Meas.npmle_unique hn X μ ν hμmax hνmax
  subst this
  have e₁ := Set.ncard_range_of_injective hy₁
  have e₂ := Set.ncard_range_of_injective hy₂
  rw [← hs₁] at e₁
  rw [← hs₂, e₁] at e₂
  simpa using e₂

/-- H4 (`obs:transicion`, topological part, `d = 1`, `n > 0`): if every `G_k` is open (this is
what the proof of `teo:local`(B) gives; here it is a hypothesis), and two different values of `k`
occur, then the `G_k` do not cover `ℝⁿ`: some data set has an NPMLE violating (II) or (III). -/
theorem obs_transicion (hn : 0 < n) (hopen : ∀ k, IsOpen (Gk n k)) {k₁ k₂ : ℕ} (hne : k₁ ≠ k₂)
    (h₁ : (Gk n k₁).Nonempty) (h₂ : (Gk n k₂).Nonempty) : ⋃ k, Gk n k ≠ Set.univ :=
  not_cover_of_disjoint_open (Gk n) hopen (Gk_disjoint hn) hne h₁ h₂

end Loc

/-! ### H5: pieces of `prop:kant` (any dimension, variables `(s, y)`) -/

namespace Kant

open Meas

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E] {n k : ℕ}

/-- The constant `M` of `prop:kant` with `L_r = L₀ + 2η`:
`M = 2 (1 + L_r²)^{3/2} + (3/2)(1 + L_r²)^{1/2} + e^{2η} p_max`. -/
def kantM (L₀ η pmax₀ : ℝ) : ℝ :=
  2 * Real.sqrt (1 + (L₀ + 2 * η) ^ 2) ^ 3 + 3 / 2 * Real.sqrt (1 + (L₀ + 2 * η) ^ 2)
    + Real.exp (2 * η) * pmax₀

/-- H5(a) (`prop:kant`, first step of the proof): let `L₀ ≥ ‖x_i - y_{0,j}‖`, `p_max ≥ e^{s_{0,j}}`
and `η ≥ 0`. For every `z = (s, y)` in the closed Euclidean ball `B̄(z₀, 2η)` and every unit
direction `v = (ds, dy)`, `‖x_i - y_j‖ ≤ L₀ + 2η`, `e^{s_j} ≤ e^{2η} p_max`, and the third
derivative of `ℓ̃` at `z` along `v` is bounded by `kantM L₀ η p_max`. -/
theorem kant_third_bound (x : Fin n → E) (s₀ : Fin k → ℝ) (y₀ : Fin k → E) {η L₀ pmax₀ : ℝ}
    (hη : 0 ≤ η) (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀) (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀)
    (s ds : Fin k → ℝ) (y dy : Fin k → E)
    (hz : ∑ j, ((s j - s₀ j) ^ 2 + ‖y j - y₀ j‖ ^ 2) ≤ (2 * η) ^ 2)
    (hv : ∑ j, (ds j ^ 2 + ‖dy j‖ ^ 2) = 1) :
    (∀ i j, ‖x i - y j‖ ≤ L₀ + 2 * η) ∧ (∀ j, Real.exp (s j) ≤ Real.exp (2 * η) * pmax₀) ∧
    ∃ (f1 f2 : ℝ → ℝ) (c : ℝ),
      (∀ t, HasDerivAt (fun t => ellTilde x (s + t • ds) (y + t • dy)) (f1 t) t) ∧
      (∀ t, HasDerivAt f1 (f2 t) t) ∧ HasDerivAt f2 c 0 ∧ |c| ≤ kantM L₀ η pmax₀ := by
  have hj : ∀ j, (s j - s₀ j) ^ 2 + ‖y j - y₀ j‖ ^ 2 ≤ (2 * η) ^ 2 := fun j =>
    (single_le_sum (f := fun j => (s j - s₀ j) ^ 2 + ‖y j - y₀ j‖ ^ 2)
      (fun j _ => by positivity) (mem_univ j)).trans hz
  have hs : ∀ j, s j - s₀ j ≤ 2 * η := fun j => by
    nlinarith [hj j, sq_nonneg (s j - s₀ j), sq_nonneg ‖y j - y₀ j‖]
  have hy : ∀ j, ‖y j - y₀ j‖ ≤ 2 * η := fun j => by
    nlinarith [hj j, sq_nonneg (s j - s₀ j), norm_nonneg (y j - y₀ j)]
  have hL : ∀ i j, ‖x i - y j‖ ≤ L₀ + 2 * η := fun i j => by
    calc ‖x i - y j‖ ≤ ‖x i - y₀ j‖ + ‖y₀ j - y j‖ := norm_sub_le_norm_sub_add_norm_sub _ _ _
      _ ≤ L₀ + 2 * η := add_le_add (hL₀ i j) (by rw [norm_sub_rev]; exact hy j)
  have hp : ∀ j, Real.exp (s j) ≤ Real.exp (2 * η) * pmax₀ := fun j => by
    have e : Real.exp (s j) = Real.exp (s₀ j) * Real.exp (s j - s₀ j) := by
      rw [← Real.exp_add]; ring_nf
    rw [e, mul_comm]
    exact mul_le_mul (Real.exp_le_exp.2 (hs j)) (hp₀ j) (Real.exp_pos _).le (Real.exp_pos _).le
  obtain ⟨f1, f2, c, h1, h2, h3, hc⟩ := ellTilde_third_deriv x s ds y dy hL hp hv
  exact ⟨hL, hp, f1, f2, c, h1, h2, h3, hc⟩

/-- Third derivatives along a line are translation invariant (uniqueness of derivatives). -/
lemma deriv3_shift {g f1 f2 f1' f2' : ℝ → ℝ} {c t : ℝ} (h1 : ∀ τ, HasDerivAt g (f1 τ) τ)
    (h2 : ∀ τ, HasDerivAt f1 (f2 τ) τ) (h1' : ∀ τ, HasDerivAt (fun τ => g (t + τ)) (f1' τ) τ)
    (h2' : ∀ τ, HasDerivAt f1' (f2' τ) τ) (h3 : HasDerivAt f2' c 0) : HasDerivAt f2 c t := by
  have e1 : f1' = fun τ => f1 (t + τ) :=
    funext fun τ => (h1' τ).unique ((h1 (t + τ)).comp_const_add t τ)
  subst e1
  have e2 : f2' = fun τ => f2 (t + τ) :=
    funext fun τ => (h2' τ).unique ((h2 (t + τ)).comp_const_add t τ)
  subst e2
  have h := HasDerivAt.comp_sub_const (f := fun τ => f2 (t + τ)) t t (by rwa [sub_self])
  simpa using h

/-- H5(b) (`prop:kant`, Lipschitz step, along a line): if the segment
`{(s + t ds, y + t dy) : t ∈ [a, b]}` (unit direction) lies in `B̄(z₀, 2η)`, then the second
derivative of `t ↦ ℓ̃(s + t ds, y + t dy)` exists and is `kantM`-Lipschitz on `[a, b]`.
(Only the diagonal `D²ℓ̃[v, v]` along `v` itself: the mixed third derivative `D³ℓ̃[w, v, v]`
needed for the full Lipschitz bound on `∇²ℓ̃` is not formalized.) -/
theorem kant_second_lipschitz (x : Fin n → E) (s₀ : Fin k → ℝ) (y₀ : Fin k → E) {η L₀ pmax₀ : ℝ}
    (hη : 0 ≤ η) (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀) (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀)
    (s ds : Fin k → ℝ) (y dy : Fin k → E) (hv : ∑ j, (ds j ^ 2 + ‖dy j‖ ^ 2) = 1) {a b : ℝ}
    (hseg : ∀ t ∈ Set.Icc a b,
      ∑ j, (((s + t • ds) j - s₀ j) ^ 2 + ‖(y + t • dy) j - y₀ j‖ ^ 2) ≤ (2 * η) ^ 2) :
    (∃ f1 f2 : ℝ → ℝ, (∀ t, HasDerivAt (fun t => ellTilde x (s + t • ds) (y + t • dy)) (f1 t) t) ∧
      (∀ t, HasDerivAt f1 (f2 t) t)) ∧
    ∀ f1 f2 : ℝ → ℝ, (∀ t, HasDerivAt (fun t => ellTilde x (s + t • ds) (y + t • dy)) (f1 t) t) →
      (∀ t, HasDerivAt f1 (f2 t) t) →
      ∀ t ∈ Set.Icc a b, ∀ t' ∈ Set.Icc a b, |f2 t' - f2 t| ≤ kantM L₀ η pmax₀ * |t' - t| := by
  refine ⟨?_, fun f1 f2 h1 h2 => ?_⟩
  · obtain ⟨f1, f2, -, h1, h2, -⟩ := ellTilde_third_deriv x s ds y dy
      (L := ∑ i, ∑ j, ‖x i - y j‖) (pmax := ∑ j, Real.exp (s j))
      (fun i j => (single_le_sum (f := fun j => ‖x i - y j‖) (fun j _ => norm_nonneg _)
        (mem_univ j)).trans (single_le_sum (f := fun i => ∑ j, ‖x i - y j‖)
          (fun i _ => sum_nonneg fun j _ => norm_nonneg _) (mem_univ i)))
      (fun j => single_le_sum (f := fun j => Real.exp (s j)) (fun j _ => (Real.exp_pos _).le)
        (mem_univ j)) hv
    exact ⟨f1, f2, h1, h2⟩
  have hd : ∀ t ∈ Set.Icc a b, ∃ c, HasDerivAt f2 c t ∧ |c| ≤ kantM L₀ η pmax₀ := fun t ht => by
    obtain ⟨-, -, f1', f2', c, h1', h2', h3', hc⟩ := kant_third_bound x s₀ y₀ hη hL₀ hp₀
      (s + t • ds) ds (y + t • dy) dy (hseg t ht) hv
    have h1'' : ∀ τ, HasDerivAt (fun τ => ellTilde x (s + (t + τ) • ds) (y + (t + τ) • dy))
        (f1' τ) τ := fun τ => by
      simpa only [add_smul, add_assoc] using h1' τ
    exact ⟨c, deriv3_shift h1 h2 h1'' h2' h3', hc⟩
  intro t ht t' ht'
  have hder : ∀ u ∈ Set.Icc a b, HasDerivWithinAt f2 (deriv f2 u) (Set.Icc a b) u := fun u hu => by
    obtain ⟨c, hc, -⟩ := hd u hu
    rw [hc.deriv]; exact hc.hasDerivWithinAt
  have hbd : ∀ u ∈ Set.Icc a b, ‖deriv f2 u‖ ≤ kantM L₀ η pmax₀ := fun u hu => by
    obtain ⟨c, hc, hcb⟩ := hd u hu
    rw [hc.deriv, Real.norm_eq_abs]; exact hcb
  have := (convex_Icc a b).norm_image_sub_le_of_norm_hasDerivWithin_le hder hbd ht ht'
  simpa only [Real.norm_eq_abs] using this

/-- H5(c) (`prop:kant`, last claim, along rays from `z₀` only): let `λ` bound the second
derivative of `ℓ̃` at `z₀` along every unit direction (so `λ ≥ λ_max(H)` is the role of
`λ_max(H)`), `0 ≤ t* ≤ 2η` and `λ + kantM · t* < 0`. Then for every unit direction `v` and every
`t ∈ [0, t*]`, the second derivative of `ℓ̃` along `v` at `z₀ + t v` is `≤ λ + kantM · t < 0`.
(The tex claims negativity of `∇²ℓ̃(z)` in all directions at every `z ∈ B̄(z₀, t*)`; that needs the
mixed third derivative, not formalized.) -/
theorem kant_neg_on_ray (x : Fin n → E) (s₀ : Fin k → ℝ) (y₀ : Fin k → E) {η L₀ pmax₀ lam t₀ : ℝ}
    (hη : 0 ≤ η) (hL₀ : ∀ i j, ‖x i - y₀ j‖ ≤ L₀) (hp₀ : ∀ j, Real.exp (s₀ j) ≤ pmax₀)
    (hlam : ∀ (ds : Fin k → ℝ) (dy : Fin k → E), ∑ j, (ds j ^ 2 + ‖dy j‖ ^ 2) = 1 →
      ∀ f1 f2 : ℝ → ℝ,
      (∀ t, HasDerivAt (fun t => ellTilde x (s₀ + t • ds) (y₀ + t • dy)) (f1 t) t) →
      (∀ t, HasDerivAt f1 (f2 t) t) → f2 0 ≤ lam)
    (ht₀ : 0 ≤ t₀) (ht₀η : t₀ ≤ 2 * η) (hneg : lam + kantM L₀ η pmax₀ * t₀ < 0)
    (ds : Fin k → ℝ) (dy : Fin k → E) (hv : ∑ j, (ds j ^ 2 + ‖dy j‖ ^ 2) = 1)
    (f1 f2 : ℝ → ℝ) (h1 : ∀ t, HasDerivAt (fun t => ellTilde x (s₀ + t • ds) (y₀ + t • dy)) (f1 t) t)
    (h2 : ∀ t, HasDerivAt f1 (f2 t) t) :
    ∀ t ∈ Set.Icc 0 t₀, f2 t ≤ lam + kantM L₀ η pmax₀ * t ∧ f2 t < 0 := by
  have hseg : ∀ t ∈ Set.Icc 0 t₀,
      ∑ j, (((s₀ + t • ds) j - s₀ j) ^ 2 + ‖(y₀ + t • dy) j - y₀ j‖ ^ 2) ≤ (2 * η) ^ 2 :=
    fun t ht => by
      have e : ∑ j, (((s₀ + t • ds) j - s₀ j) ^ 2 + ‖(y₀ + t • dy) j - y₀ j‖ ^ 2)
          = t ^ 2 * ∑ j, (ds j ^ 2 + ‖dy j‖ ^ 2) := by
        rw [mul_sum]
        refine sum_congr rfl fun j _ => ?_
        simp only [Pi.add_apply, Pi.smul_apply, smul_eq_mul, add_sub_cancel_left, norm_smul,
          Real.norm_eq_abs]
        rw [mul_pow, mul_pow, sq_abs]; ring
      rw [e, hv, mul_one]
      exact pow_le_pow_left₀ ht.1 (ht.2.trans ht₀η) 2
  have hlip := (kant_second_lipschitz x s₀ y₀ hη hL₀ hp₀ s₀ ds y₀ dy hv hseg).2 f1 f2 h1 h2
  have h0 := hlam ds dy hv f1 f2 h1 h2
  have hM : 0 ≤ kantM L₀ η pmax₀ := by
    have : 0 < pmax₀ := (Real.exp_pos _).trans_le (hp₀ ⟨0, by
      rcases Nat.eq_zero_or_pos k with hk | hk
      · subst hk; simp at hv
      · exact hk⟩)
    unfold kantM; positivity
  intro t ht
  have := hlip 0 ⟨le_rfl, ht₀⟩ t ht
  rw [sub_zero, abs_of_nonneg ht.1] at this
  have h' : f2 t ≤ lam + kantM L₀ η pmax₀ * t := by
    have := (abs_le.1 this).2; linarith
  exact ⟨h', by nlinarith [mul_le_mul_of_nonneg_left ht.2 hM]⟩

end Kant

namespace Loc

variable {n k : ℕ}

/-! ### H2: the EM map in `(p, y)` and its derivative at the NPMLE -/

/-- The EM map of `teo:local`(C): `p̃_j = p_j D(y_j)`, `ỹ_j = y_j + D'(y_j) / D(y_j)`. -/
def emF (x : Fin n → ℝ) (θ : E2 k) : E2 k :=
  (fun j => θ.1 j * Dk x θ.1 θ.2 (θ.2 j),
    fun j => θ.2 j + Dk1 x θ.1 θ.2 (θ.2 j) / Dk x θ.1 θ.2 (θ.2 j))

lemma Dk_eq (x : Fin n → ℝ) (p y : Fin k → ℝ) (z : ℝ) :
    Dk x p y z = 1 / n * ∑ l, phi (x l - z) / PP x p y l := rfl

lemma Dk1_eq (x : Fin n → ℝ) (p y : Fin k → ℝ) (z : ℝ) :
    Dk1 x p y z = 1 / n * ∑ l, (x l - z) * phi (x l - z) / PP x p y l := rfl

lemma Dk_pos (hn : 0 < n) (x : Fin n → ℝ) {p y : Fin k → ℝ} (hP : ∀ l, 0 < PP x p y l) (z : ℝ) :
    0 < Dk x p y z := by
  rw [Dk_eq]
  exact mul_pos (by positivity) (sum_pos (fun l _ => div_pos (phi_pos _) (hP l))
    ⟨⟨0, hn⟩, mem_univ _⟩)

lemma differentiable_phi : Differentiable ℝ phi := by unfold phi; fun_prop

lemma differentiableAt_Dk_comp (x : Fin n → ℝ) (j : Fin k) {θ : E2 k}
    (hP : ∀ l, PP x θ.1 θ.2 l ≠ 0) :
    DifferentiableAt ℝ (fun θ : E2 k => Dk x θ.1 θ.2 (θ.2 j)) θ ∧
      DifferentiableAt ℝ (fun θ : E2 k => Dk1 x θ.1 θ.2 (θ.2 j)) θ := by
  have hφ := differentiable_phi
  have hPP : ∀ l, Differentiable ℝ (fun θ : E2 k => PP x θ.1 θ.2 l) := fun l => by
    unfold PP; fun_prop
  have hv : DifferentiableAt ℝ (fun θ : E2 k => fun l => (PP x θ.1 θ.2 l)⁻¹) θ :=
    differentiableAt_pi.2 fun l => (hPP l θ).inv (hP l)
  have hG0 : Differentiable ℝ (fun q : E2 k × (Fin n → ℝ) =>
      1 / (n : ℝ) * ∑ l, phi (x l - q.1.2 j) * q.2 l) := by fun_prop
  have hG1 : Differentiable ℝ (fun q : E2 k × (Fin n → ℝ) =>
      1 / (n : ℝ) * ∑ l, (x l - q.1.2 j) * phi (x l - q.1.2 j) * q.2 l) := by fun_prop
  constructor
  · have e : (fun θ : E2 k => Dk x θ.1 θ.2 (θ.2 j))
        = (fun q : E2 k × (Fin n → ℝ) => 1 / (n : ℝ) * ∑ l, phi (x l - q.1.2 j) * q.2 l) ∘
          fun θ => (θ, fun l => (PP x θ.1 θ.2 l)⁻¹) := by
      funext θ; simp only [Function.comp_apply, Dk_eq, div_eq_mul_inv]
    rw [e]; exact (hG0 _).comp θ (differentiableAt_id.prodMk hv)
  · have e : (fun θ : E2 k => Dk1 x θ.1 θ.2 (θ.2 j))
        = (fun q : E2 k × (Fin n → ℝ) =>
            1 / (n : ℝ) * ∑ l, (x l - q.1.2 j) * phi (x l - q.1.2 j) * q.2 l) ∘
          fun θ => (θ, fun l => (PP x θ.1 θ.2 l)⁻¹) := by
      funext θ; simp only [Function.comp_apply, Dk1_eq, div_eq_mul_inv]
    rw [e]; exact (hG1 _).comp θ (differentiableAt_id.prodMk hv)

/-- `emF` is differentiable at every point with `p > 0` (`n, k > 0`). -/
lemma differentiableAt_emF (hn : 0 < n) (hk : 0 < k) (x : Fin n → ℝ) {θ : E2 k}
    (hp : ∀ j, 0 < θ.1 j) : DifferentiableAt ℝ (emF x) θ := by
  have hP : ∀ l, 0 < PP x θ.1 θ.2 l := PP_pos x θ.2 hk hp
  have hd := fun j => differentiableAt_Dk_comp x j (θ := θ) fun l => (hP l).ne'
  refine DifferentiableAt.prodMk (differentiableAt_pi.2 fun j => ?_)
    (differentiableAt_pi.2 fun j => ?_)
  · have h1 : DifferentiableAt ℝ (fun θ : E2 k => θ.1 j) θ := by fun_prop
    exact h1.mul (hd j).1
  · have h1 : DifferentiableAt ℝ (fun θ : E2 k => θ.2 j) θ := by fun_prop
    have h2 := (hd j).2.mul ((hd j).1.inv (Dk_pos hn x hP (θ.2 j)).ne')
    simp only [div_eq_mul_inv]
    exact h1.add h2

/-- Derivative at `t = 0` of `t ↦ D_{π_t}(y_i + t b_i)` along `(p + t a, y + t b)`. -/
def dDk (x : Fin n → ℝ) (p y a b : Fin k → ℝ) (i : Fin k) : ℝ :=
  b i * Dk1 x p y (y i) - 1 / n * ∑ l, phi (x l - y i) * PP1 x p y a b l / PP x p y l ^ 2

/-- Derivative at `t = 0` of `t ↦ D'_{π_t}(y_i + t b_i)` along `(p + t a, y + t b)`. -/
def dDk1 (x : Fin n → ℝ) (p y a b : Fin k → ℝ) (i : Fin k) : ℝ :=
  b i * Dk2 x p y (y i) - 1 / n * ∑ l, (x l - y i) * phi (x l - y i) * PP1 x p y a b l /
    PP x p y l ^ 2

lemma hasDerivAt_Dk_line (x : Fin n → ℝ) (p y a b : Fin k → ℝ) (hP : ∀ l, PP x p y l ≠ 0)
    (i : Fin k) :
    HasDerivAt (fun t : ℝ => Dk x (p + t • a) (y + t • b) ((y + t • b) i)) (dDk x p y a b i) 0 ∧
    HasDerivAt (fun t : ℝ => Dk1 x (p + t • a) (y + t • b) ((y + t • b) i))
      (dDk1 x p y a b i) 0 := by
  have hz : HasDerivAt (fun t : ℝ => y i + t * b i) (b i) 0 := by
    simpa using (hasDerivAt_mul_const (x := (0 : ℝ)) (b i)).const_add (y i)
  have hD : ∀ l, HasDerivAt (fun t : ℝ => PP x (p + t • a) (y + t • b) l) (PP1 x p y a b l) 0 :=
    fun l => by
      have h := hasDerivAt_PP_line x p y a b l 0
      rwa [zero_smul, add_zero, zero_smul, add_zero] at h
  have hD0 : ∀ l, PP x (p + (0 : ℝ) • a) (y + (0 : ℝ) • b) l = PP x p y l := fun l => by
    rw [zero_smul, add_zero, zero_smul, add_zero]
  have hN : ∀ l, HasDerivAt (fun t : ℝ => phi (x l - (y i + t * b i)))
      ((x l - y i) * phi (x l - y i) * b i) 0 := fun l => by
    have h := HasDerivAt.comp (h₂ := fun u => phi (x l - u)) (0 : ℝ)
      (hasDerivAt_phi_sub (x l) _) hz
    convert h using 1
    · rfl
    · rw [zero_mul, add_zero]
  have hN1 : ∀ l, HasDerivAt (fun t : ℝ => (x l - (y i + t * b i)) * phi (x l - (y i + t * b i)))
      (((x l - y i) ^ 2 - 1) * phi (x l - y i) * b i) 0 := fun l => by
    have h1 : HasDerivAt (fun t : ℝ => x l - (y i + t * b i)) (-b i) 0 := hz.const_sub (x l)
    refine (h1.fun_mul (hN l)).congr_deriv ?_
    rw [zero_mul, add_zero]; ring
  constructor
  · simp only [Dk_eq, line_apply]
    have h := (HasDerivAt.fun_sum fun l (_ : l ∈ univ) =>
      (hN l).fun_div (hD l) (by rw [hD0]; exact hP l)).const_mul (1 / (n : ℝ))
    refine h.congr_deriv ?_
    simp only [hD0, zero_mul, add_zero, dDk, Dk1_eq, mul_sum, ← sum_sub_distrib]
    refine sum_congr rfl fun l _ => ?_
    field_simp
  · simp only [Dk1_eq, line_apply]
    have h := (HasDerivAt.fun_sum fun l (_ : l ∈ univ) =>
      (hN1 l).fun_div (hD l) (by rw [hD0]; exact hP l)).const_mul (1 / (n : ℝ))
    refine h.congr_deriv ?_
    simp only [hD0, zero_mul, add_zero, dDk1, Dk2, mul_sum, ← sum_sub_distrib]
    refine sum_congr rfl fun l _ => ?_
    simp only [PP] at *
    field_simp

/-- The derivative of `emF` at `θ` in the direction `u` (computed along the line `θ + t u`). -/
def Jem (x : Fin n → ℝ) (θ u : E2 k) : E2 k :=
  (fun j => u.1 j * Dk x θ.1 θ.2 (θ.2 j) + θ.1 j * dDk x θ.1 θ.2 u.1 u.2 j,
    fun j => u.2 j + (dDk1 x θ.1 θ.2 u.1 u.2 j * Dk x θ.1 θ.2 (θ.2 j)
      - Dk1 x θ.1 θ.2 (θ.2 j) * dDk x θ.1 θ.2 u.1 u.2 j) / Dk x θ.1 θ.2 (θ.2 j) ^ 2)

lemma hasDerivAt_emF_line (hn : 0 < n) (hk : 0 < k) (x : Fin n → ℝ) {θ : E2 k}
    (hp : ∀ j, 0 < θ.1 j) (u : E2 k) :
    HasDerivAt (fun t : ℝ => emF x (θ + t • u)) (Jem x θ u) 0 := by
  have hP : ∀ l, 0 < PP x θ.1 θ.2 l := PP_pos x θ.2 hk hp
  have hl := hasDerivAt_Dk_line x θ.1 θ.2 u.1 u.2 fun l => (hP l).ne'
  have hlin : ∀ (v w : Fin k → ℝ) (j : Fin k), HasDerivAt (fun t : ℝ => (v + t • w) j) (w j) 0 :=
    fun v w j => by
      simp only [line_apply]
      simpa using (hasDerivAt_mul_const (x := (0 : ℝ)) (w j)).const_add (v j)
  have e0 : ∀ v w : Fin k → ℝ, v + (0 : ℝ) • w = v := fun v w => by rw [zero_smul, add_zero]
  have c1 : ∀ j, HasDerivAt (fun t : ℝ => (θ.1 + t • u.1) j *
      Dk x (θ.1 + t • u.1) (θ.2 + t • u.2) ((θ.2 + t • u.2) j)) ((Jem x θ u).1 j) 0 := fun j => by
    refine ((hlin θ.1 u.1 j).mul (hl j).1).congr_deriv ?_
    simp only [e0, Jem]
  have c2 : ∀ j, HasDerivAt (fun t : ℝ => (θ.2 + t • u.2) j +
      Dk1 x (θ.1 + t • u.1) (θ.2 + t • u.2) ((θ.2 + t • u.2) j) /
        Dk x (θ.1 + t • u.1) (θ.2 + t • u.2) ((θ.2 + t • u.2) j)) ((Jem x θ u).2 j) 0 := fun j => by
    refine ((hlin θ.2 u.2 j).add ((hl j).2.div (hl j).1 ?_)).congr_deriv ?_
    · simp only [e0]; exact (Dk_pos hn x hP _).ne'
    · simp only [e0, Jem]
  exact (hasDerivAt_pi.2 c1).prodMk (hasDerivAt_pi.2 c2)

/-- H2: `emF` has a Fréchet derivative at every `θ` with `p > 0`, and its value on `u` is
`Jem x θ u` (`n, k > 0`). -/
theorem hasFDerivAt_emF (hn : 0 < n) (hk : 0 < k) (x : Fin n → ℝ) {θ : E2 k}
    (hp : ∀ j, 0 < θ.1 j) :
    HasFDerivAt (emF x) (fderiv ℝ (emF x) θ) θ ∧ ∀ u, fderiv ℝ (emF x) θ u = Jem x θ u := by
  have hd := (differentiableAt_emF hn hk x hp).hasFDerivAt
  refine ⟨hd, fun u => ?_⟩
  have hline : HasDerivAt (fun t : ℝ => θ + t • u) u 0 := by
    simpa using ((hasDerivAt_id (0 : ℝ)).smul_const u).const_add θ
  have hd' : HasFDerivAt (emF x) (fderiv ℝ (emF x) θ) (θ + (0 : ℝ) • u) := by
    rwa [zero_smul, add_zero]
  have h2 : HasDerivAt (fun t : ℝ => emF x (θ + t • u)) (fderiv ℝ (emF x) θ u) 0 :=
    HasFDerivAt.comp_hasDerivAt (l := emF x) (f := fun t : ℝ => θ + t • u) (0 : ℝ) hd' hline
  exact h2.unique (hasDerivAt_emF_line hn hk x hp u)

/-- At a point with `D(y_j) = 1`, `D'(y_j) = 0`: `emF` fixes it and `Jem` simplifies. -/
lemma emF_fixed (x : Fin n → ℝ) (p y : Fin k → ℝ) (hD : ∀ j, Dk x p y (y j) = 1)
    (hD1 : ∀ j, Dk1 x p y (y j) = 0) : emF x (p, y) = (p, y) := by
  simp [emF, hD, hD1]

lemma Jem_crit (x : Fin n → ℝ) (p y : Fin k → ℝ) (hD : ∀ j, Dk x p y (y j) = 1)
    (hD1 : ∀ j, Dk1 x p y (y j) = 0) (u : E2 k) :
    Jem x (p, y) u = (fun j => u.1 j + p j * dDk x p y u.1 u.2 j,
      fun j => u.2 j + dDk1 x p y u.1 u.2 j) := by
  simp [Jem, hD, hD1]

/-- The symmetric bilinear form of the Hessian `H` at a critical point:
`B(u, u') = ∑_j p_j D''(y_j) b_j b'_j - (1/n) ∑_l P'_l(u) P'_l(u') / P_l²`. -/
def Bf (x : Fin n → ℝ) (p y : Fin k → ℝ) (u u' : E2 k) : ℝ :=
  ∑ j, p j * Dk2 x p y (y j) * u.2 j * u'.2 j
    - 1 / n * ∑ l, PP1 x p y u.1 u.2 l * PP1 x p y u'.1 u'.2 l / PP x p y l ^ 2

lemma Bf_symm (x : Fin n → ℝ) (p y : Fin k → ℝ) (u u' : E2 k) : Bf x p y u u' = Bf x p y u' u := by
  simp only [Bf]
  congr 1
  · exact sum_congr rfl fun j _ => by ring
  · congr 1; exact sum_congr rfl fun l _ => by ring

lemma Bf_self (x : Fin n → ℝ) (p y : Fin k → ℝ) (hD1 : ∀ j, Dk1 x p y (y j) = 0) (u : E2 k) :
    Bf x p y u u = Hq x p y u.1 u.2 := by
  simp only [Bf, Hq, hD1, mul_zero, zero_add]
  congr 1
  · exact sum_congr rfl fun j _ => by ring
  · congr 1; exact sum_congr rfl fun l _ => by ring

/-- `∑_j (dD_j(u) a'_j + p_j dD'_j(u) b'_j) = B(u, u')` at a point with `D'(y_j) = 0`. -/
lemma sum_dDk (x : Fin n → ℝ) (p y : Fin k → ℝ) (hD1 : ∀ j, Dk1 x p y (y j) = 0) (u u' : E2 k) :
    ∑ j, (dDk x p y u.1 u.2 j * u'.1 j + p j * dDk1 x p y u.1 u.2 j * u'.2 j) = Bf x p y u u' := by
  set c : Fin n → ℝ := fun l => PP1 x p y u.1 u.2 l / PP x p y l ^ 2
  have key : ∀ j, dDk x p y u.1 u.2 j * u'.1 j + p j * dDk1 x p y u.1 u.2 j * u'.2 j
      = p j * Dk2 x p y (y j) * u.2 j * u'.2 j
        - 1 / n * ∑ l, (u'.1 j + p j * u'.2 j * (x l - y j)) * phi (x l - y j) * c l := fun j => by
    have e : ∑ l, (u'.1 j + p j * u'.2 j * (x l - y j)) * phi (x l - y j) * c l
        = u'.1 j * ∑ l, phi (x l - y j) * PP1 x p y u.1 u.2 l / PP x p y l ^ 2
          + p j * u'.2 j * ∑ l, (x l - y j) * phi (x l - y j) * PP1 x p y u.1 u.2 l /
            PP x p y l ^ 2 := by
      rw [mul_sum, mul_sum, ← sum_add_distrib]
      exact sum_congr rfl fun l _ => by simp only [c]; ring
    rw [e, dDk, dDk1, hD1 j]
    ring
  have hsum : ∑ j, ∑ l, (u'.1 j + p j * u'.2 j * (x l - y j)) * phi (x l - y j) * c l
      = ∑ l, PP1 x p y u.1 u.2 l * PP1 x p y u'.1 u'.2 l / PP x p y l ^ 2 := by
    rw [sum_comm]
    refine sum_congr rfl fun l _ => ?_
    rw [← sum_mul, show (∑ j, (u'.1 j + p j * u'.2 j * (x l - y j)) * phi (x l - y j))
      = PP1 x p y u'.1 u'.2 l from rfl]
    simp only [c]; ring
  simp only [key, sum_sub_distrib, ← mul_sum, hsum, Bf]

/-- `⟨J u, u'⟩_{S⁻¹} = ⟨u, u'⟩_{S⁻¹} + B(u, u')` with `⟨u, u'⟩_{S⁻¹} = ∑_j (a_j a'_j / p_j + p_j b_j b'_j)`:
so `S H` is self-adjoint for `⟨·,·⟩_{S⁻¹}` and `J = I + S H`. -/
lemma Jem_inner (x : Fin n → ℝ) (p y : Fin k → ℝ) (hp : ∀ j, 0 < p j)
    (hD : ∀ j, Dk x p y (y j) = 1) (hD1 : ∀ j, Dk1 x p y (y j) = 0) (u u' : E2 k) :
    ∑ j, ((Jem x (p, y) u).1 j * u'.1 j / p j + p j * (Jem x (p, y) u).2 j * u'.2 j)
      = ∑ j, (u.1 j * u'.1 j / p j + p j * u.2 j * u'.2 j) + Bf x p y u u' := by
  rw [Jem_crit x p y hD hD1]
  have e2 : ∀ j, (u.1 j + p j * dDk x p y u.1 u.2 j) * u'.1 j / p j
      + p j * (u.2 j + dDk1 x p y u.1 u.2 j) * u'.2 j
      = (u.1 j * u'.1 j / p j + p j * u.2 j * u'.2 j)
        + (dDk x p y u.1 u.2 j * u'.1 j + p j * dDk1 x p y u.1 u.2 j * u'.2 j) := fun j => by
    field_simp [(hp j).ne']
    ring
  simp only [e2, sum_add_distrib, sum_dDk x p y hD1]

/-- `T = S^{-1/2}` with `S = diag(p, 1/p)`, as a map into the Euclidean space `ℝ^{k ⊕ k}`:
`T(a, b) = (a_j / √p_j, √p_j b_j)`, so `‖T u‖² = ∑_j (a_j²/p_j + p_j b_j²)` is the S-norm. -/
def Tlin (p : Fin k → ℝ) (hp : ∀ j, 0 < p j) : E2 k ≃ₗ[ℝ] EuclideanSpace ℝ (Fin k ⊕ Fin k) where
  toFun θ := WithLp.toLp 2 (Sum.elim (fun j => θ.1 j / Real.sqrt (p j))
    (fun j => Real.sqrt (p j) * θ.2 j))
  invFun w := (fun j => Real.sqrt (p j) * w (Sum.inl j), fun j => w (Sum.inr j) / Real.sqrt (p j))
  map_add' θ θ' := by
    ext i; cases i <;> simp [add_div, mul_add]
  map_smul' c θ := by
    ext i; cases i <;> simp [mul_div_assoc, mul_left_comm]
  left_inv θ := by
    have h := fun j => (Real.sqrt_pos.2 (hp j)).ne'
    ext j <;> simp [h, mul_div_cancel_left₀, mul_div_cancel₀]
  right_inv w := by
    have h := fun j => (Real.sqrt_pos.2 (hp j)).ne'
    ext i; cases i <;> simp [h, mul_div_cancel_left₀, mul_div_cancel₀]

/-- The continuous linear equivalence `T` of `Tlin`. -/
def Teq (p : Fin k → ℝ) (hp : ∀ j, 0 < p j) : E2 k ≃L[ℝ] EuclideanSpace ℝ (Fin k ⊕ Fin k) :=
  (Tlin p hp).toContinuousLinearEquiv

lemma inner_Teq (p : Fin k → ℝ) (hp : ∀ j, 0 < p j) (u u' : E2 k) :
    inner ℝ (Teq p hp u) (Teq p hp u') = ∑ j, (u.1 j * u'.1 j / p j + p j * u.2 j * u'.2 j) := by
  simp only [Teq, LinearEquiv.coe_toContinuousLinearEquiv', Tlin, LinearEquiv.coe_mk,
    LinearMap.coe_mk, AddHom.coe_mk, PiLp.inner_apply, Fintype.sum_sum_type,
    Sum.elim_inl, Sum.elim_inr, RCLike.inner_apply, conj_trivial, ← sum_add_distrib]
  refine sum_congr rfl fun j _ => ?_
  have h1 := Real.sq_sqrt (hp j).le
  have h2 := (Real.sqrt_pos.2 (hp j)).ne'
  have h4 : Real.sqrt (p j) ^ 4 = p j ^ 2 := by
    rw [show Real.sqrt (p j) ^ 4 = (Real.sqrt (p j) ^ 2) ^ 2 by ring, h1]
  have h3 := (hp j).ne'
  field_simp
  rw [h4]
  field_simp
  rw [h1]
  ring

/-- H2 (spectral inequality, `teo:local`(C)): at the NPMLE point, for `u ≠ 0`,
`-2 ‖u‖_S² < B(u, u) < 0` (from `em_jacobian_bound` and `hess_gauss`). -/
lemma Bf_bounds (x : Fin n → ℝ) (p y : Fin k → ℝ) (hk : 0 < k) (hp : ∀ j, 0 < p j)
    (hy : Function.Injective y) (e : Fin k → Fin n) (hxe : Function.Injective (x ∘ e))
    (hD : ∀ j, Dk x p y (y j) = 1) (hD1 : ∀ j, Dk1 x p y (y j) = 0)
    (hD2 : ∀ j, Dk2 x p y (y j) < 0) (u : E2 k) (hu : u ≠ 0) :
    -2 * ∑ j, (u.1 j ^ 2 / p j + p j * u.2 j ^ 2) < Bf x p y u u ∧ Bf x p y u u < 0 := by
  have hab : u.1 ≠ 0 ∨ u.2 ≠ 0 := by
    by_contra h; push Not at h; exact hu (Prod.ext h.1 h.2)
  rw [Bf_self x p y hD1, Hq_eq_hess x p y _ _ hD1]
  exact ⟨by linarith [(em_jacobian_bound x p y hp hD hD1 u.1 u.2).2 hab],
    (hess_gauss x p y hk hp hy e hxe hD1 hD2 u.1 u.2).2.2 hab⟩

/-- H2 (`‖J‖_S < 1`): at the NPMLE point, the derivative `J` of the EM map satisfies
`‖T J T⁻¹‖ < 1`, i.e. `J` is a strict contraction for the S-norm `‖T ·‖`. -/
theorem emF_norm_lt_one (hn : 0 < n) (x : Fin n → ℝ) (p y : Fin k → ℝ) (hk : 0 < k)
    (hp : ∀ j, 0 < p j) (hy : Function.Injective y) (e : Fin k → Fin n)
    (hxe : Function.Injective (x ∘ e)) (hD : ∀ j, Dk x p y (y j) = 1)
    (hD1 : ∀ j, Dk1 x p y (y j) = 0) (hD2 : ∀ j, Dk2 x p y (y j) < 0) :
    ‖((Teq p hp : E2 k →L[ℝ] EuclideanSpace ℝ (Fin k ⊕ Fin k)).comp
      ((fderiv ℝ (emF x) ((p, y) : E2 k)).comp
        ((Teq p hp).symm : EuclideanSpace ℝ (Fin k ⊕ Fin k) →L[ℝ] E2 k)))‖ < 1 := by
  have : Nonempty (Fin k ⊕ Fin k) := ⟨Sum.inl ⟨0, hk⟩⟩
  have hJ := (hasFDerivAt_emF hn hk x (θ := ((p, y) : E2 k)) hp).2
  have hin : ∀ u u', inner ℝ (Teq p hp (fderiv ℝ (emF x) ((p, y) : E2 k) u)) (Teq p hp u')
      = ∑ j, (u.1 j * u'.1 j / p j + p j * u.2 j * u'.2 j) + Bf x p y u u' := fun u u' => by
    rw [inner_Teq, hJ, ← Jem_inner x p y hp hD hD1]
  refine opNorm_conj_lt_one (Teq p hp) _ (fun u u' => ?_) (fun u hu => ?_)
  · rw [hin, real_inner_comm, hin, Bf_symm]
    congr 1
    exact sum_congr rfl fun j _ => by ring
  · rw [hin, ← real_inner_self_eq_norm_sq, inner_Teq]
    have hS : ∑ j, (u.1 j * u.1 j / p j + p j * u.2 j * u.2 j)
        = ∑ j, (u.1 j ^ 2 / p j + p j * u.2 j ^ 2) := sum_congr rfl fun j _ => by ring
    rw [hS]
    obtain ⟨h1, h2⟩ := Bf_bounds x p y hk hp hy e hxe hD hD1 hD2 u hu
    rw [abs_lt]
    constructor <;> linarith

/-- H2 (`teo:local`(C), `d = 1`): let `μ` be the NPMLE with support the `k` distinct points
`y_j`, satisfying (III), and `p_j = μ{y_j}`. Then `θ̂ = (p, y)` is a fixed point of the EM map
`emF`, `emF` is differentiable at `θ̂` with derivative `J = I + S H` (`Jem`, `Jem_inner`),
`‖J‖_S < 1`, and EM converges linearly near `θ̂`: there are `q ∈ [0, 1)`, `C ≥ 0`, `r > 0` such
that for every start `θ` in the ball `B(θ̂, r)` (sup norm on `ℝ^k × ℝ^k`) all iterates keep
positive weights and `‖emF^t θ - θ̂‖ ≤ C q^t ‖θ - θ̂‖`. -/
theorem teo_local_C (hn : 0 < n) (x : Fin n → ℝ) (μ : Measure ℝ) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure ℝ, IsProbabilityMeasure ν → Meas.ellm x ν ≤ Meas.ellm x μ)
    (y : Fin k → ℝ) (hy : Function.Injective y) (hsupp : μ.support = Set.range y)
    (hIII : ∀ j, ∃ c < 0, HasDerivAt (Meas.Dm1R x μ) c (y j))
    (p : Fin k → ℝ) (hpdef : ∀ j, p j = μ.real {y j}) :
    ∃ hp : ∀ j, 0 < p j,
      emF x ((p, y) : E2 k) = (p, y) ∧
      HasFDerivAt (emF x) (fderiv ℝ (emF x) ((p, y) : E2 k)) ((p, y) : E2 k) ∧
      (∀ u, fderiv ℝ (emF x) ((p, y) : E2 k) u = Jem x (p, y) u) ∧
      ‖((Teq p hp : E2 k →L[ℝ] EuclideanSpace ℝ (Fin k ⊕ Fin k)).comp
        ((fderiv ℝ (emF x) ((p, y) : E2 k)).comp
          ((Teq p hp).symm : EuclideanSpace ℝ (Fin k ⊕ Fin k) →L[ℝ] E2 k)))‖ < 1 ∧
      ∃ q, 0 ≤ q ∧ q < 1 ∧ ∃ C, 0 ≤ C ∧ ∃ r > 0, ∀ θ ∈ Metric.ball ((p, y) : E2 k) r,
        ∀ t : ℕ, (∀ j, 0 < ((emF x)^[t] θ).1 j) ∧
          ‖(emF x)^[t] θ - (p, y)‖ ≤ C * q ^ t * ‖θ - (p, y)‖ := by
  obtain ⟨hk, hpos, -, -, ⟨e, hxe⟩, hD, hD1, hD2⟩ :=
    npmle_local_hyps hn x μ hmax y hy hsupp hIII p hpdef
  have hfix := emF_fixed x p y hD hD1
  obtain ⟨hF, hJ⟩ := hasFDerivAt_emF hn hk x (θ := ((p, y) : E2 k)) hpos
  have hnorm := emF_norm_lt_one hn x p y hk hpos hy e hxe hD hD1 hD2
  obtain ⟨q, hq0, hq1, C, hC, r, hr, hconv⟩ := local_linear_conv (Teq p hpos) hfix hF hnorm
  -- shrink the ball so that the iterates keep positive weights
  set m := univ.inf' ⟨⟨0, hk⟩, mem_univ _⟩ p
  have hm : 0 < m := (Finset.lt_inf'_iff _).2 fun j _ => hpos j
  have hmle : ∀ j, m ≤ p j := fun j => Finset.inf'_le _ (mem_univ j)
  set r' := min r (m / (C + 1))
  have hr' : 0 < r' := lt_min hr (by positivity)
  refine ⟨hpos, hfix, hF, hJ, hnorm, q, hq0, hq1, C, hC, r', hr', fun θ hθ t => ?_⟩
  have hθr : θ ∈ Metric.ball ((p, y) : E2 k) r := Metric.ball_subset_ball (min_le_left _ _) hθ
  have hb := hconv θ hθr t
  refine ⟨fun j => ?_, hb⟩
  have hd : ‖θ - (p, y)‖ < m / (C + 1) := by
    rw [← dist_eq_norm]; exact lt_of_lt_of_le hθ (min_le_right _ _)
  have hqt : q ^ t ≤ 1 := pow_le_one₀ hq0 hq1.le
  have hlt : ‖(emF x)^[t] θ - (p, y)‖ < m := by
    calc ‖(emF x)^[t] θ - (p, y)‖ ≤ C * q ^ t * ‖θ - (p, y)‖ := hb
      _ ≤ C * 1 * ‖θ - (p, y)‖ := by gcongr
      _ ≤ (C + 1) * ‖θ - (p, y)‖ := by nlinarith [norm_nonneg (θ - ((p, y) : E2 k))]
      _ < (C + 1) * (m / (C + 1)) := by gcongr
      _ = m := by field_simp
  have hcoord : |((emF x)^[t] θ).1 j - p j| < m := by
    have h1 : ‖((emF x)^[t] θ - (p, y)).1‖ ≤ ‖(emF x)^[t] θ - (p, y)‖ := norm_fst_le _
    have h2 : ‖((emF x)^[t] θ - (p, y)).1 j‖ ≤ ‖((emF x)^[t] θ - (p, y)).1‖ := norm_le_pi_norm _ j
    simp only [Prod.fst_sub, Pi.sub_apply, Real.norm_eq_abs] at h1 h2
    linarith
  have := (abs_lt.1 hcoord).1
  linarith [hmle j]

/-- `emF` is the EM step of `sec:kfijo` in responsibility form (`Tanda1`'s `resp`, `n > 0`,
`p > 0`): `p̃_j = (1/n) ∑_i r_ij` and `ỹ_j = ∑_i r_ij x_i / ∑_i r_ij`. -/
theorem emF_eq_resp (hn : 0 < n) (x : Fin n → ℝ) (p y : Fin k → ℝ) (hp : ∀ j, 0 < p j) :
    emF x (p, y) = (fun j => (1 / n : ℝ) * ∑ i, Meas.resp x p y i j,
      fun j => (∑ i, Meas.resp x p y i j)⁻¹ • ∑ i, Meas.resp x p y i j • x i) := by
  have hP : ∀ i, P (Meas.Akern x y) p i = PP x p y i := fun i => by
    simp only [P, Meas.Akern, PP, φ_eq_phi, mul_comm]
  have hDf : ∀ z, Meas.Df x p y z = Dk x p y z := fun z => by
    simp only [Meas.Df, hP, φ_eq_phi, Dk_eq]
  ext j
  · simp only [emF, Meas.em_weight_eq, hDf]
  · simp only [emF]
    rw [Meas.em_position_eq x p y j (hp j).ne']
    have hPP := PP_pos x y (Fin.pos j) hp
    set w : Fin n → ℝ := fun i => Meas.wf x p y i (y j) with hw
    have hwi : ∀ i, w i = phi (x i - y j) / PP x p y i := fun i => by
      simp only [w, Meas.wf, hP, φ_eq_phi]
    have hW : 0 < ∑ i, w i :=
      sum_pos (fun i _ => by rw [hwi]; exact div_pos (phi_pos _) (hPP i)) ⟨⟨0, hn⟩, mem_univ _⟩
    have e1 : Dk x p y (y j) = 1 / n * ∑ i, w i := by simp only [Dk_eq, hwi]
    have e2 : Dk1 x p y (y j) = 1 / n * (∑ i, w i * x i - y j * ∑ i, w i) := by
      rw [Dk1_eq, show y j * ∑ i, w i = ∑ i, y j * w i from mul_sum _ _ _, ← sum_sub_distrib]
      congr 1
      exact sum_congr rfl fun i _ => by rw [hwi]; ring
    simp only [smul_eq_mul]
    rw [e1, e2]
    have hn' : (0 : ℝ) < n := by exact_mod_cast hn
    field_simp
    ring

/-! ### H3: `teo:local`(B), the curve of critical points (implicit function theorem) -/

/-- `∇_θ Φ(θ; x) = (D(y_j) - 1, p_j D'(y_j))_j`, as a function of the data `x` and `θ = (p, y)`. -/
def gradF (x : Fin n → ℝ) (θ : E2 k) : E2 k :=
  (fun j => Dk x θ.1 θ.2 (θ.2 j) - 1, fun j => θ.1 j * Dk1 x θ.1 θ.2 (θ.2 j))

lemma contDiff_phi : ContDiff ℝ ω phi := by unfold phi; fun_prop

/-- `(x, θ) ↦ ∇_θ Φ(θ; x)` is analytic (`C^ω`) at every point where all `P_l ≠ 0`. -/
lemma contDiffAt_gradF (X : Fin n → ℝ) {θ : E2 k} (hP : ∀ l, PP X θ.1 θ.2 l ≠ 0) :
    ContDiffAt ℝ ω (fun q : (Fin n → ℝ) × E2 k => gradF q.1 q.2) (X, θ) := by
  have hφ := contDiff_phi
  have hPP : ∀ l, ContDiff ℝ ω (fun q : (Fin n → ℝ) × E2 k => PP q.1 q.2.1 q.2.2 l) := fun l => by
    unfold PP; fun_prop
  have hv : ContDiffAt ℝ ω (fun q : (Fin n → ℝ) × E2 k => fun l => (PP q.1 q.2.1 q.2.2 l)⁻¹)
      (X, θ) := contDiffAt_pi.2 fun l => (hPP l).contDiffAt.inv (hP l)
  set G : ((Fin n → ℝ) × E2 k) × (Fin n → ℝ) → E2 k := fun r =>
    (fun j => 1 / (n : ℝ) * ∑ l, phi (r.1.1 l - r.1.2.2 j) * r.2 l - 1,
      fun j => r.1.2.1 j * (1 / (n : ℝ) * ∑ l, (r.1.1 l - r.1.2.2 j) * phi (r.1.1 l - r.1.2.2 j) *
        r.2 l)) with hG
  have hGc : ContDiff ℝ ω G := by
    rw [hG]
    refine ContDiff.prodMk (contDiff_pi.2 fun j => ?_) (contDiff_pi.2 fun j => ?_) <;> fun_prop
  have e : (fun q : (Fin n → ℝ) × E2 k => gradF q.1 q.2)
      = G ∘ fun q => (q, fun l => (PP q.1 q.2.1 q.2.2 l)⁻¹) := by
    funext q
    simp only [Function.comp_apply, hG, gradF, Dk_eq, Dk1_eq, div_eq_mul_inv]
  rw [e]
  exact hGc.contDiffAt.comp (X, θ) (contDiffAt_id.prodMk hv)

lemma hasDerivAt_gradF_line (x : Fin n → ℝ) (p y : Fin k → ℝ) (hP : ∀ l, PP x p y l ≠ 0)
    (u : E2 k) :
    HasDerivAt (fun t : ℝ => gradF x (((p, y) : E2 k) + t • u))
      ((fun j => dDk x p y u.1 u.2 j,
        fun j => u.1 j * Dk1 x p y (y j) + p j * dDk1 x p y u.1 u.2 j) : E2 k) 0 := by
  have hl := hasDerivAt_Dk_line x p y u.1 u.2 hP
  have hlin : ∀ (v w : Fin k → ℝ) (j : Fin k), HasDerivAt (fun t : ℝ => (v + t • w) j) (w j) 0 :=
    fun v w j => by
      simp only [line_apply]
      simpa using (hasDerivAt_mul_const (x := (0 : ℝ)) (w j)).const_add (v j)
  have e0 : ∀ v w : Fin k → ℝ, v + (0 : ℝ) • w = v := fun v w => by rw [zero_smul, add_zero]
  have c1 : ∀ j, HasDerivAt (fun t : ℝ => Dk x (p + t • u.1) (y + t • u.2) ((y + t • u.2) j) - 1)
      (dDk x p y u.1 u.2 j) 0 := fun j => (hl j).1.sub_const 1
  have c2 : ∀ j, HasDerivAt (fun t : ℝ => (p + t • u.1) j *
      Dk1 x (p + t • u.1) (y + t • u.2) ((y + t • u.2) j))
      (u.1 j * Dk1 x p y (y j) + p j * dDk1 x p y u.1 u.2 j) 0 := fun j => by
    refine ((hlin p u.1 j).mul (hl j).2).congr_deriv ?_
    simp only [e0]
  exact (hasDerivAt_pi.2 c1).prodMk (hasDerivAt_pi.2 c2)

/-- The `θ`-partial derivative of `∇Φ` at a critical point `(p, y)` (the Hessian `H`) is an
invertible linear map, because `u ↦ ⟨u, H u⟩ = B(u, u)` is negative definite. -/
lemma isInvertible_hess (x : Fin n → ℝ) (p y : Fin k → ℝ) (hk : 0 < k) (hp : ∀ j, 0 < p j)
    (hy : Function.Injective y) (e : Fin k → Fin n) (hxe : Function.Injective (x ∘ e))
    (hD : ∀ j, Dk x p y (y j) = 1) (hD1 : ∀ j, Dk1 x p y (y j) = 0)
    (hD2 : ∀ j, Dk2 x p y (y j) < 0) :
    ((fderiv ℝ (fun q : (Fin n → ℝ) × E2 k => gradF q.1 q.2) (x, ((p, y) : E2 k))).comp
      (ContinuousLinearMap.inr ℝ (Fin n → ℝ) (E2 k))).IsInvertible := by
  have hP : ∀ l, PP x p y l ≠ 0 := fun l => (PP_pos x y hk hp l).ne'
  set A := (fderiv ℝ (fun q : (Fin n → ℝ) × E2 k => gradF q.1 q.2) (x, ((p, y) : E2 k))).comp
      (ContinuousLinearMap.inr ℝ (Fin n → ℝ) (E2 k))
  have hd := ((contDiffAt_gradF x (θ := ((p, y) : E2 k)) hP).differentiableAt (by simp)).hasFDerivAt
  have hA : ∀ u, A u = ((fun j => dDk x p y u.1 u.2 j,
      fun j => u.1 j * Dk1 x p y (y j) + p j * dDk1 x p y u.1 u.2 j) : E2 k) := fun u => by
    have hline : HasDerivAt (fun t : ℝ => ((x, ((p, y) : E2 k) + t • u) : (Fin n → ℝ) × E2 k))
        ((0, u) : (Fin n → ℝ) × E2 k) 0 := by
      refine (hasDerivAt_const (0 : ℝ) x).prodMk ?_
      simpa using ((hasDerivAt_id (0 : ℝ)).smul_const u).const_add ((p, y) : E2 k)
    have hd' : HasFDerivAt (fun q : (Fin n → ℝ) × E2 k => gradF q.1 q.2)
        (fderiv ℝ (fun q : (Fin n → ℝ) × E2 k => gradF q.1 q.2) (x, ((p, y) : E2 k)))
        ((x, ((p, y) : E2 k) + (0 : ℝ) • u) : (Fin n → ℝ) × E2 k) := by
      rwa [zero_smul, add_zero]
    have h2 : HasDerivAt (fun t : ℝ => gradF x (((p, y) : E2 k) + t • u))
        (fderiv ℝ (fun q : (Fin n → ℝ) × E2 k => gradF q.1 q.2) (x, ((p, y) : E2 k)) (0, u)) 0 :=
      HasFDerivAt.comp_hasDerivAt (l := fun q : (Fin n → ℝ) × E2 k => gradF q.1 q.2)
        (f := fun t : ℝ => ((x, ((p, y) : E2 k) + t • u) : (Fin n → ℝ) × E2 k)) (0 : ℝ) hd' hline
    exact h2.unique (hasDerivAt_gradF_line x p y hP u)
  have hinj : Function.Injective A := by
    intro u v huv
    by_contra hne
    set w := u - v
    have hw : w ≠ 0 := sub_ne_zero.2 hne
    have hAw : A w = 0 := by simp only [w, map_sub, huv, sub_self]
    have hpair : ∑ j, (w.1 j * (A w).1 j + w.2 j * (A w).2 j) = Bf x p y w w := by
      rw [hA, ← sum_dDk x p y hD1]
      exact sum_congr rfl fun j _ => by simp only [hD1, mul_zero, zero_add]; ring
    rw [hAw] at hpair
    simp only [Prod.fst_zero, Prod.snd_zero, Pi.zero_apply, mul_zero, add_zero, sum_const_zero]
      at hpair
    have := (Bf_bounds x p y hk hp hy e hxe hD hD1 hD2 w hw).2
    linarith
  have hsurj : Function.Surjective A :=
    LinearMap.injective_iff_surjective (f := (A : E2 k →ₗ[ℝ] E2 k)).1 hinj
  exact ⟨(LinearEquiv.ofBijective (A : E2 k →ₗ[ℝ] E2 k) ⟨hinj, hsurj⟩).toContinuousLinearEquiv,
    ContinuousLinearMap.ext fun u => rfl⟩

/-- `∑_j p_j D(y_j) = 1` (`n > 0`, all `P_l ≠ 0`): the normalization `eq:norm`. -/
lemma sum_mul_Dk (hn : 0 < n) (x : Fin n → ℝ) (p y : Fin k → ℝ) (hP : ∀ l, PP x p y l ≠ 0) :
    ∑ j, p j * Dk x p y (y j) = 1 := by
  simp only [Dk_eq, mul_sum]
  rw [sum_comm]
  have : ∀ l, ∑ j, p j * (1 / (n : ℝ) * (phi (x l - y j) / PP x p y l)) = 1 / n := fun l => by
    rw [show ∑ j, p j * (1 / (n : ℝ) * (phi (x l - y j) / PP x p y l))
      = 1 / n * ((∑ j, p j * phi (x l - y j)) / PP x p y l) by
        rw [sum_div, mul_sum]; exact sum_congr rfl fun j _ => by ring]
    rw [show ∑ j, p j * phi (x l - y j) = PP x p y l from rfl, div_self (hP l), mul_one]
  rw [sum_congr rfl fun l _ => this l, sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul]
  have : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  field_simp

/-- H3(a) (`teo:local`(B), first step, `d = 1`): at a point `(p, y)` with `p > 0`, `y` injective,
`k` distinct data, `D(y_j) = 1`, `D'(y_j) = 0`, `D''(y_j) < 0`, the implicit function theorem gives
`ψ : ℝⁿ → ℝ^k × ℝ^k`, analytic on a neighbourhood of `x`, with `ψ(x) = (p, y)` and, for `x̃` near
`x`: `ψ(x̃)` is a critical point of `Φ(·; x̃)` with positive weights, distinct atoms,
`∑_j p_j(x̃) = 1`, `D_{x̃}(y_j(x̃)) = 1` and `D'_{x̃}(y_j(x̃)) = 0`. -/
theorem critical_curve (hn : 0 < n) (x : Fin n → ℝ) (p y : Fin k → ℝ) (hk : 0 < k)
    (hp : ∀ j, 0 < p j) (hy : Function.Injective y) (e : Fin k → Fin n)
    (hxe : Function.Injective (x ∘ e)) (hD : ∀ j, Dk x p y (y j) = 1)
    (hD1 : ∀ j, Dk1 x p y (y j) = 0) (hD2 : ∀ j, Dk2 x p y (y j) < 0) :
    ∃ ψ : (Fin n → ℝ) → E2 k, ψ x = (p, y) ∧ (∀ᶠ x' in 𝓝 x, ContDiffAt ℝ ω ψ x') ∧
      ∀ᶠ x' in 𝓝 x, gradF x' (ψ x') = 0 ∧ (∀ j, 0 < (ψ x').1 j) ∧ Function.Injective (ψ x').2 ∧
        ∑ j, (ψ x').1 j = 1 ∧ (∀ j, Dk x' (ψ x').1 (ψ x').2 ((ψ x').2 j) = 1) ∧
        (∀ j, Dk1 x' (ψ x').1 (ψ x').2 ((ψ x').2 j) = 0) := by
  have hP : ∀ l, PP x p y l ≠ 0 := fun l => (PP_pos x y hk hp l).ne'
  have cdf := contDiffAt_gradF x (θ := ((p, y) : E2 k)) hP
  have if₂ := isInvertible_hess x p y hk hp hy e hxe hD hD1 hD2
  set ψ := cdf.implicitFunction (by simp) if₂
  have hψ0 : ψ x = (p, y) := cdf.implicitFunction_apply_self (by simp) if₂
  have hψc : ContDiffAt ℝ ω ψ x := cdf.contDiffAt_implicitFunction (by simp) if₂
  have hzero : gradF x ((p, y) : E2 k) = 0 := by
    ext j <;> simp [gradF, hD, hD1]
  have hev := cdf.eventually_apply_implicitFunction (by simp) if₂
  -- positivity and injectivity near `(p, y)`
  have ev2 : ∀ᶠ θ in 𝓝 ((p, y) : E2 k), ∀ j, 0 < θ.1 j := eventually_all.2 fun j =>
    ((continuous_apply j).comp continuous_fst).continuousAt.eventually (lt_mem_nhds (hp j))
  have ev3 : ∀ᶠ θ in 𝓝 ((p, y) : E2 k), ∀ i j, i ≠ j → θ.2 i ≠ θ.2 j :=
    eventually_all.2 fun i => eventually_all.2 fun j => by
      by_cases hij : i = j
      · exact Eventually.of_forall fun _ h => absurd hij h
      · have hc1 : Continuous fun θ : E2 k => θ.2 i := (continuous_apply i).comp continuous_snd
        have hc2 : Continuous fun θ : E2 k => θ.2 j := (continuous_apply j).comp continuous_snd
        filter_upwards [(isOpen_ne_fun hc1 hc2).mem_nhds (hy.ne hij)] with θ h _
        exact h
  have hψt : Tendsto ψ (𝓝 x) (𝓝 ((p, y) : E2 k)) := hψ0 ▸ hψc.continuousAt
  refine ⟨ψ, hψ0, hψc.eventually (by simp), ?_⟩
  filter_upwards [hev, hψt.eventually ev2, hψt.eventually ev3] with x' h1 h2 h3
  rw [hzero] at h1
  change gradF x' (ψ x') = 0 at h1
  have hD' : ∀ j, Dk x' (ψ x').1 (ψ x').2 ((ψ x').2 j) = 1 := fun j => by
    have := congrFun (congrArg Prod.fst h1) j
    simp only [gradF, Prod.fst_zero, Pi.zero_apply] at this
    linarith
  have hD1' : ∀ j, Dk1 x' (ψ x').1 (ψ x').2 ((ψ x').2 j) = 0 := fun j => by
    have := congrFun (congrArg Prod.snd h1) j
    simp only [gradF, Prod.snd_zero, Pi.zero_apply] at this
    exact (mul_eq_zero.1 this).resolve_left (h2 j).ne'
  have hP' : ∀ l, PP x' (ψ x').1 (ψ x').2 l ≠ 0 := fun l => (PP_pos x' _ hk h2 l).ne'
  have hsum := sum_mul_Dk hn x' (ψ x').1 (ψ x').2 hP'
  simp only [hD', mul_one] at hsum
  exact ⟨h1, h2, fun i j hij => by by_contra h; exact h3 i j h hij, hsum, hD', hD1'⟩

/-! ### H3: `teo:local`(B), the critical point is the NPMLE of nearby data -/

/-- A strictly concave function on `[a, b]` with a critical point `c ∈ [a, b]` has a strict
maximum at `c` on `[a, b]`. -/
lemma lt_of_deriv2_neg {g g1 g2 : ℝ → ℝ} {a b c : ℝ} (hg : ∀ z, HasDerivAt g (g1 z) z)
    (hg1 : ∀ z, HasDerivAt g1 (g2 z) z) (hneg : ∀ z ∈ Set.Icc a b, g2 z < 0)
    (hc : c ∈ Set.Icc a b) (hc1 : g1 c = 0) : ∀ z ∈ Set.Icc a b, z ≠ c → g z < g c := by
  have hA : StrictAntiOn g1 (Set.Icc a b) := strictAntiOn_of_hasDerivWithinAt_neg (convex_Icc a b)
    (fun z _ => (hg1 z).continuousAt.continuousWithinAt) (fun z _ => (hg1 z).hasDerivWithinAt)
    (fun z hz => hneg z (interior_subset hz))
  intro z hz hzc
  rcases lt_or_gt_of_ne hzc with h | h
  · have hM : StrictMonoOn g (Set.Icc z c) := strictMonoOn_of_hasDerivWithinAt_pos (convex_Icc z c)
      (fun w _ => (hg w).continuousAt.continuousWithinAt) (fun w _ => (hg w).hasDerivWithinAt)
      (fun w hw => by
        rw [interior_Icc] at hw
        have hw' : w ∈ Set.Icc a b := ⟨hz.1.trans hw.1.le, hw.2.le.trans hc.2⟩
        have := hA hw' hc hw.2
        rwa [hc1] at this)
    exact hM ⟨le_rfl, h.le⟩ ⟨h.le, le_rfl⟩ h
  · have hM : StrictAntiOn g (Set.Icc c z) := strictAntiOn_of_hasDerivWithinAt_neg (convex_Icc c z)
      (fun w _ => (hg w).continuousAt.continuousWithinAt) (fun w _ => (hg w).hasDerivWithinAt)
      (fun w hw => by
        rw [interior_Icc] at hw
        have hw' : w ∈ Set.Icc a b := ⟨hc.1.trans hw.1.le, hw.2.le.trans hz.2⟩
        have := hA hc hw' hw.1
        rwa [hc1] at this)
    exact hM ⟨le_rfl, h.le⟩ ⟨h.le, le_rfl⟩ h

/-- The support of `∑_j p_j δ_{y_j}` with all `p_j > 0` is `{y_1, …, y_k}`. -/
lemma support_mixMeas {p : Fin k → ℝ} (y : Fin k → ℝ) (hp : ∀ j, 0 < p j) :
    (Meas.mixMeas p y).support = Set.range y := by
  have happ : ∀ U : Set ℝ, Meas.mixMeas p y U = ∑ j, ENNReal.ofReal (p j) * Measure.dirac (y j) U :=
    fun U => by simp [Meas.mixMeas]
  ext z
  constructor
  · intro hz
    by_contra hzy
    have hU : IsOpen (Set.range y)ᶜ := (Set.finite_range y).isClosed.isOpen_compl
    have h0 : Meas.mixMeas p y (Set.range y)ᶜ = 0 := by
      rw [happ]
      refine sum_eq_zero fun j _ => ?_
      rw [Measure.dirac_apply' _ hU.measurableSet]
      simp
    exact Measure.subset_compl_support_of_isOpen hU h0 hzy hz
  · rintro ⟨j, rfl⟩
    refine (Measure.mem_support_iff_forall _).2 fun U hU => ?_
    rw [happ]
    refine lt_of_lt_of_le ?_ (single_le_sum (f := fun j => ENNReal.ofReal (p j) *
      Measure.dirac (y j) U) (fun _ _ => zero_le) (mem_univ j))
    rw [Measure.dirac_apply_of_mem (mem_of_mem_nhds hU), mul_one]
    exact ENNReal.ofReal_pos.2 (hp j)

/-- Joint continuity of `(x, θ, z) ↦ D(z)` and `(x, θ, z) ↦ D''(z)` where all `P_l ≠ 0`. -/
lemma continuousAt_Dk_joint (X : Fin n → ℝ) {θ : E2 k} (hP : ∀ l, PP X θ.1 θ.2 l ≠ 0) (z₀ : ℝ) :
    ContinuousAt (fun q : (Fin n → ℝ) × E2 k × ℝ => Dk q.1 q.2.1.1 q.2.1.2 q.2.2) (X, θ, z₀) ∧
    ContinuousAt (fun q : (Fin n → ℝ) × E2 k × ℝ => Dk2 q.1 q.2.1.1 q.2.1.2 q.2.2) (X, θ, z₀) := by
  have hc := continuous_phi
  have hPP : ∀ l, Continuous (fun q : (Fin n → ℝ) × E2 k × ℝ => PP q.1 q.2.1.1 q.2.1.2 l) :=
    fun l => by unfold PP; fun_prop
  have hv : ContinuousAt (fun q : (Fin n → ℝ) × E2 k × ℝ => fun l => (PP q.1 q.2.1.1 q.2.1.2 l)⁻¹)
      (X, θ, z₀) := continuousAt_pi.2 fun l => (hPP l).continuousAt.inv₀ (hP l)
  set G0 : ((Fin n → ℝ) × E2 k × ℝ) × (Fin n → ℝ) → ℝ := fun r =>
    1 / (n : ℝ) * ∑ l, phi (r.1.1 l - r.1.2.2) * r.2 l
  set G2 : ((Fin n → ℝ) × E2 k × ℝ) × (Fin n → ℝ) → ℝ := fun r =>
    1 / (n : ℝ) * ∑ l, ((r.1.1 l - r.1.2.2) ^ 2 - 1) * phi (r.1.1 l - r.1.2.2) * r.2 l
  have hG0 : Continuous G0 := by fun_prop
  have hG2 : Continuous G2 := by fun_prop
  constructor
  · have e : (fun q : (Fin n → ℝ) × E2 k × ℝ => Dk q.1 q.2.1.1 q.2.1.2 q.2.2)
        = G0 ∘ fun q => (q, fun l => (PP q.1 q.2.1.1 q.2.1.2 l)⁻¹) := by
      funext q; simp only [Function.comp_apply, G0, Dk_eq, div_eq_mul_inv]
    rw [e]; exact hG0.continuousAt.comp (continuousAt_id.prodMk hv)
  · have e : (fun q : (Fin n → ℝ) × E2 k × ℝ => Dk2 q.1 q.2.1.1 q.2.1.2 q.2.2)
        = G2 ∘ fun q => (q, fun l => (PP q.1 q.2.1.1 q.2.1.2 l)⁻¹) := by
      funext q; simp only [Function.comp_apply, G2, Dk2, PP, div_eq_mul_inv]
    rw [e]; exact hG2.continuousAt.comp (continuousAt_id.prodMk hv)

/-- Gaussian tail: if `u² > 2 / c` (`c > 0`) then `φ₁(u) < c`. -/
lemma phi_lt_of_sq {u c : ℝ} (hc : 0 < c) (hu : 2 / c < u ^ 2) : phi u < c := by
  have hs : 1 ≤ Real.sqrt (2 * Real.pi) := by
    rw [show (1 : ℝ) = Real.sqrt 1 by simp]
    exact Real.sqrt_le_sqrt (by linarith [Real.pi_gt_three])
  have hE : 0 < Real.exp (-u ^ 2 / 2) := Real.exp_pos _
  have h1 : phi u ≤ Real.exp (-u ^ 2 / 2) := by
    unfold phi; exact div_le_self hE.le hs
  have h2 : Real.exp (-u ^ 2 / 2) * (1 + u ^ 2 / 2) ≤ 1 := by
    have := Real.add_one_le_exp (u ^ 2 / 2)
    have e : Real.exp (-u ^ 2 / 2) * Real.exp (u ^ 2 / 2) = 1 := by
      rw [← Real.exp_add]; ring_nf; exact Real.exp_zero
    nlinarith
  have h3 : 1 / c < u ^ 2 / 2 := by rw [div_lt_iff₀ hc] at hu; rw [div_lt_iff₀ hc]; linarith
  have h4 : Real.exp (-u ^ 2 / 2) * (1 / c) < 1 := by nlinarith
  rw [mul_one_div, div_lt_one hc] at h4
  linarith

/-- H3 (`teo:local`(B), `d = 1`). Let `μ` be the NPMLE of `x` with support the `k` distinct points
`y_j`, satisfying (II) `D_μ < 1` off the support and (III) `D''_μ(y_j) < 0`, and `p_j = μ{y_j}`.
Then there are `ψ : ℝⁿ → ℝ^k × ℝ^k` with `ψ(x) = (p, y)` and an open `U ∋ x` such that for every
`x̃ ∈ U`: `ψ` is analytic (`C^ω`) at `x̃`; `ψ(x̃) = (p̃, ỹ)` has `p̃ > 0`, `ỹ` injective,
`∑ p̃_j = 1`; `π(x̃) = ∑_j p̃_j δ_{ỹ_j}` is an NPMLE of `x̃`, every NPMLE of `x̃` equals it, its
support is `{ỹ_j}` (so it lies in `Π_k`), and (II), (III) hold at `x̃`. -/
theorem teo_local_B (hn : 0 < n) (x : Fin n → ℝ) (μ : Measure ℝ) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure ℝ, IsProbabilityMeasure ν → Meas.ellm x ν ≤ Meas.ellm x μ)
    (y : Fin k → ℝ) (hy : Function.Injective y) (hsupp : μ.support = Set.range y)
    (hII : ∀ z, z ∉ Set.range y → Meas.Dm x μ z < 1)
    (hIII : ∀ j, ∃ c < 0, HasDerivAt (Meas.Dm1R x μ) c (y j))
    (p : Fin k → ℝ) (hpdef : ∀ j, p j = μ.real {y j}) :
    ∃ ψ : (Fin n → ℝ) → E2 k, ψ x = (p, y) ∧ ∃ U : Set (Fin n → ℝ), IsOpen U ∧ x ∈ U ∧
      ∀ x' ∈ U, ContDiffAt ℝ ω ψ x' ∧ (∀ j, 0 < (ψ x').1 j) ∧ Function.Injective (ψ x').2 ∧
        ∑ j, (ψ x').1 j = 1 ∧ IsProbabilityMeasure (Meas.mixMeas (ψ x').1 (ψ x').2) ∧
        (∀ ν : Measure ℝ, IsProbabilityMeasure ν →
          Meas.ellm x' ν ≤ Meas.ellm x' (Meas.mixMeas (ψ x').1 (ψ x').2)) ∧
        (∀ ν : Measure ℝ, IsProbabilityMeasure ν →
          (∀ ρ : Measure ℝ, IsProbabilityMeasure ρ → Meas.ellm x' ρ ≤ Meas.ellm x' ν) →
          ν = Meas.mixMeas (ψ x').1 (ψ x').2) ∧
        (Meas.mixMeas (ψ x').1 (ψ x').2).support = Set.range (ψ x').2 ∧
        (∀ z, z ∉ Set.range (ψ x').2 → Meas.Dm x' (Meas.mixMeas (ψ x').1 (ψ x').2) z < 1) ∧
        ∀ j, ∃ c < 0, HasDerivAt (Meas.Dm1R x' (Meas.mixMeas (ψ x').1 (ψ x').2)) c ((ψ x').2 j) := by
  obtain ⟨hk, hpos, -, hmix, ⟨e, hxe⟩, hD, hD1, hD2⟩ :=
    npmle_local_hyps hn x μ hmax y hy hsupp hIII p hpdef
  obtain ⟨ψ, hψ0, hcd, hcur⟩ := critical_curve hn x p y hk hpos hy e hxe hD hD1 hD2
  have hψc : ContinuousAt ψ x := hcd.self_of_nhds.continuousAt
  have hP : ∀ l, PP x p y l ≠ 0 := fun l => (PP_pos x y hk hpos l).ne'
  have hPψ : ∀ l, PP x (ψ x).1 (ψ x).2 l ≠ 0 := by rw [hψ0]; exact hP
  have hDkμ : ∀ z, Dk x (ψ x).1 (ψ x).2 z = Meas.Dm x μ z := fun z => by
    rw [hψ0, Dk_eq_Dm x y fun j => (hpos j).le, hmix]
  have hjoint : ∀ z₀, ContinuousAt (fun q : (Fin n → ℝ) × ℝ => Dk q.1 (ψ q.1).1 (ψ q.1).2 q.2)
      (x, z₀) ∧ ContinuousAt (fun q : (Fin n → ℝ) × ℝ => Dk2 q.1 (ψ q.1).1 (ψ q.1).2 q.2)
      (x, z₀) := fun z₀ => by
    have hm : ContinuousAt (fun q : (Fin n → ℝ) × ℝ => ((q.1, ψ q.1, q.2) : (Fin n → ℝ) × E2 k × ℝ))
        (x, z₀) :=
      continuousAt_fst.prodMk ((hψc.comp continuousAt_fst).prodMk continuousAt_snd)
    obtain ⟨h0, h2⟩ := continuousAt_Dk_joint x (θ := ψ x) hPψ z₀
    exact ⟨ContinuousAt.comp (f := fun q : (Fin n → ℝ) × ℝ =>
        ((q.1, ψ q.1, q.2) : (Fin n → ℝ) × E2 k × ℝ)) (x := (x, z₀)) h0 hm,
      ContinuousAt.comp (f := fun q : (Fin n → ℝ) × ℝ =>
        ((q.1, ψ q.1, q.2) : (Fin n → ℝ) × E2 k × ℝ)) (x := (x, z₀)) h2 hm⟩
  -- (1) neighbourhoods of the atoms where `D'' < 0`
  have hε : ∀ j, ∃ ε > 0, ∀ q : (Fin n → ℝ) × ℝ, dist q (x, y j) < ε →
      Dk2 q.1 (ψ q.1).1 (ψ q.1).2 q.2 < 0 := fun j => by
    have hv : Dk2 x (ψ x).1 (ψ x).2 (y j) < 0 := by rw [hψ0]; exact hD2 j
    exact Metric.eventually_nhds_iff.1 ((hjoint (y j)).2.eventually (Iio_mem_nhds hv))
  choose ε hεpos hεP using hε
  set ε₀ := univ.inf' ⟨⟨0, hk⟩, mem_univ _⟩ ε
  have hε₀ : 0 < ε₀ := (Finset.lt_inf'_iff _).2 fun j _ => hεpos j
  have hε₀le : ∀ j, ε₀ ≤ ε j := fun j => Finset.inf'_le _ (mem_univ j)
  set δ := ε₀ / 2
  have hδ : 0 < δ := half_pos hε₀
  have hInt : ∀ x', dist x' x < ε₀ → ∀ j z, |z - y j| ≤ δ → Dk2 x' (ψ x').1 (ψ x').2 z < 0 :=
    fun x' hx' j z hz => by
      refine hεP j (x', z) ?_
      simp only [Prod.dist_eq, Real.dist_eq, max_lt_iff]
      simp only [δ] at hz
      exact ⟨hx'.trans_le (hε₀le j), by linarith [hε₀le j]⟩
  have evd : ∀ᶠ x' in 𝓝 x, dist x' x < ε₀ := Metric.ball_mem_nhds x hε₀
  have evy : ∀ᶠ x' in 𝓝 x, ∀ j, |(ψ x').2 j - y j| < δ := eventually_all.2 fun j => by
    have hcj : ContinuousAt (fun x' => (ψ x').2 j) x :=
      ((continuous_apply j).comp continuous_snd).continuousAt.comp hψc
    have := hcj.eventually (Metric.ball_mem_nhds ((fun x' => (ψ x').2 j) x) hδ)
    filter_upwards [this] with x' hx'
    simp only [Real.dist_eq, hψ0] at hx'
    exact hx'
  -- (2) far from the data, `D < 1`
  set c₀ := univ.inf' ⟨⟨0, hn⟩, mem_univ _⟩ (fun l => PP x p y l) / 2
  have hc₀ : 0 < c₀ := half_pos ((Finset.lt_inf'_iff _).2 fun l _ => PP_pos x y hk hpos l)
  have evPP : ∀ᶠ x' in 𝓝 x, ∀ l, c₀ < PP x' (ψ x').1 (ψ x').2 l := eventually_all.2 fun l => by
    have hcont : ContinuousAt (fun x' => PP x' (ψ x').1 (ψ x').2 l) x := by
      have h1 : Continuous (fun q : (Fin n → ℝ) × E2 k => PP q.1 q.2.1 q.2.2 l) := by
        have := continuous_phi; unfold PP; fun_prop
      exact ContinuousAt.comp (f := fun x' : Fin n → ℝ => ((x', ψ x') : (Fin n → ℝ) × E2 k))
        (x := x) h1.continuousAt (continuousAt_id.prodMk hψc)
    have hv : c₀ < PP x (ψ x).1 (ψ x).2 l := by
      rw [hψ0]
      have := Finset.inf'_le (fun l => PP x p y l) (mem_univ l)
      have := PP_pos x y hk hpos l
      simp only [c₀]; linarith
    exact hcont.eventually (lt_mem_nhds hv)
  have evx : ∀ᶠ x' in 𝓝 x, ∀ l, |x' l - x l| < 1 := eventually_all.2 fun l => by
    have := ((continuous_apply l).continuousAt (x := x)).eventually (Metric.ball_mem_nhds (x l) one_pos)
    filter_upwards [this] with x' hx'
    simpa [Metric.mem_ball, Real.dist_eq] using hx'
  set B := ∑ l, |x l| + 1
  set R := B + Real.sqrt (2 / c₀) + 1
  have hfar : ∀ x', (∀ l, c₀ < PP x' (ψ x').1 (ψ x').2 l) → (∀ l, |x' l - x l| < 1) →
      ∀ z, R ≤ |z| → Dk x' (ψ x').1 (ψ x').2 z < 1 := fun x' hPP hx z hz => by
    have hterm : ∀ l, phi (x' l - z) / PP x' (ψ x').1 (ψ x').2 l < 1 := fun l => by
      have hxl : |x l| ≤ ∑ l, |x l| := single_le_sum (f := fun l => |x l|) (fun _ _ => abs_nonneg _)
        (mem_univ l)
      have hx'l : |x' l| ≤ B := by
        have := abs_sub_abs_le_abs_sub (x' l) (x l); simp only [B]; linarith [hx l]
      have hu : Real.sqrt (2 / c₀) + 1 ≤ |x' l - z| := by
        have := abs_sub_abs_le_abs_sub z (x' l)
        rw [abs_sub_comm] at this; simp only [R] at hz; linarith
      have hsq : 2 / c₀ < (x' l - z) ^ 2 := by
        have h0 := Real.sqrt_nonneg (2 / c₀)
        have h1 := Real.sq_sqrt (show 0 ≤ 2 / c₀ by positivity)
        rw [← sq_abs]; nlinarith
      rw [div_lt_one (hc₀.trans (hPP l))]
      exact (phi_lt_of_sq hc₀ hsq).trans (hPP l)
    rw [Dk_eq]
    have hn' : (0 : ℝ) < n := by exact_mod_cast hn
    calc 1 / (n : ℝ) * ∑ l, phi (x' l - z) / PP x' (ψ x').1 (ψ x').2 l
        < 1 / n * ∑ _l : Fin n, (1 : ℝ) :=
          mul_lt_mul_of_pos_left (sum_lt_sum_of_nonempty ⟨⟨0, hn⟩, mem_univ _⟩ fun l _ => hterm l)
            (by positivity)
      _ = 1 := by simp [card_univ]; field_simp
  -- (3) the compact middle region, by (II) and continuity
  set C : Set ℝ := Set.Icc (-R) R ∩ ⋂ j, {z | δ ≤ |z - y j|}
  have hC : IsCompact C := isCompact_Icc.inter_right
    (isClosed_iInter fun j => isClosed_le continuous_const (by fun_prop))
  have evmid : ∀ᶠ x' in 𝓝 x, ∀ z ∈ C, Dk x' (ψ x').1 (ψ x').2 z < 1 := by
    refine hC.eventually_forall_of_forall_eventually fun z hz => ?_
    have hzy : z ∉ Set.range y := by
      rintro ⟨j, rfl⟩
      have := (Set.mem_iInter.1 hz.2) j
      simp only [Set.mem_ofPred_eq, sub_self, abs_zero] at this
      linarith
    have hv : Dk x (ψ x).1 (ψ x).2 z < 1 := by rw [hDkμ]; exact hII z hzy
    exact (hjoint z).1.eventually (Iio_mem_nhds hv)
  -- assemble
  obtain ⟨U, hUP, hUo, hxU⟩ := eventually_nhds_iff.1
    (hcd.and (hcur.and (evd.and (evy.and (evPP.and (evx.and evmid))))))
  refine ⟨ψ, hψ0, U, hUo, hxU, fun x' hx' => ?_⟩
  obtain ⟨hcd', ⟨-, hp', hy', hs', hD', hD1'⟩, hd', hy'δ, hPP', hx'x, hmid'⟩ := hUP x' hx'
  set p' := (ψ x').1
  set y' := (ψ x').2
  have hstrict : ∀ z, z ∉ Set.range y' → Dk x' p' y' z < 1 := fun z hz => by
    by_cases hzR : R ≤ |z|
    · exact hfar x' hPP' hx'x z hzR
    by_cases hzC : ∀ j, δ ≤ |z - y j|
    · refine hmid' z ⟨?_, Set.mem_iInter.2 fun j => hzC j⟩
      push Not at hzR; exact ⟨by linarith [neg_abs_le z], by linarith [le_abs_self z]⟩
    push Not at hzC
    obtain ⟨j, hj⟩ := hzC
    have hcj : y' j ∈ Set.Icc (y j - δ) (y j + δ) := by
      have := abs_lt.1 (hy'δ j); constructor <;> linarith
    have hzj : z ∈ Set.Icc (y j - δ) (y j + δ) := by
      have := abs_lt.1 hj; constructor <;> linarith
    have := lt_of_deriv2_neg (fun w => (hasDerivAt_Dk x' p' y' w).1)
      (fun w => (hasDerivAt_Dk x' p' y' w).2)
      (fun w hw => hInt x' hd' j w (abs_le.2 ⟨by linarith [hw.1], by linarith [hw.2]⟩))
      hcj (hD1' j) z hzj (fun h => hz ⟨j, h.symm⟩)
    rwa [hD' j] at this
  have hle : ∀ z, Dk x' p' y' z ≤ 1 := fun z => by
    by_cases hz : z ∈ Set.range y'
    · obtain ⟨j, rfl⟩ := hz; exact (hD' j).le
    · exact (hstrict z hz).le
  have hp0 : ∀ j, 0 ≤ p' j := fun j => (hp' j).le
  have hprob : IsProbabilityMeasure (Meas.mixMeas p' y') :=
    Meas.isProbabilityMeasure_mixMeas y' ⟨hp0, hs'⟩
  have hDm : Dk x' p' y' = Meas.Dm x' (Meas.mixMeas p' y') := Dk_eq_Dm x' y' hp0
  have hopt : ∀ ν : Measure ℝ, IsProbabilityMeasure ν →
      Meas.ellm x' ν ≤ Meas.ellm x' (Meas.mixMeas p' y') := fun ν _ =>
    Meas.sufficiency hn x' _ (fun z => by rw [← hDm]; exact hle z) ν
  refine ⟨hcd', hp', hy', hs', hprob, hopt, fun ν hν hνmax => ?_, support_mixMeas y' hp',
    fun z hz => by rw [← hDm]; exact hstrict z hz, fun j => ?_⟩
  · exact Meas.npmle_unique hn x' ν _ hνmax hopt
  · refine ⟨Dk2 x' p' y' (y' j), hInt x' hd' j _ (abs_lt.1 (hy'δ j) |> fun h => abs_le.2
      ⟨h.1.le, h.2.le⟩), ?_⟩
    rw [← Dk1_eq_Dm1R x' y' hp0]
    exact (hasDerivAt_Dk x' p' y' (y' j)).2

/-- H3 ⇒ H4 hypothesis: for `n > 0`, every `G_k` is open (the remark in `obs:transicion` that the
proof of `teo:local`(B) shows (II) and (III) persist). -/
theorem isOpen_Gk (hn : 0 < n) (k : ℕ) : IsOpen (Gk n k) := by
  refine isOpen_iff_mem_nhds.2 fun X hX => ?_
  obtain ⟨μ, hμ, hmax, y, hy, hsupp, hII, hIII⟩ := hX
  obtain ⟨ψ, -, U, hUo, hXU, hU⟩ := teo_local_B hn X μ hmax y hy hsupp hII hIII
    (fun j => μ.real {y j}) fun j => rfl
  refine Filter.mem_of_superset (hUo.mem_nhds hXU) fun x' hx' => ?_
  obtain ⟨-, -, hy', -, hprob, hopt, -, hsupp', hII', hIII'⟩ := hU x' hx'
  exact ⟨_, hprob, hopt, (ψ x').2, hy', hsupp', hII', hIII'⟩

/-- H4 (`obs:transicion`, topological part, unconditional, `d = 1`, `n > 0`): the sets `G_k` are
open and pairwise disjoint, so if two different values of `k` occur they do not cover `ℝⁿ`. -/
theorem obs_transicion' (hn : 0 < n) {k₁ k₂ : ℕ} (hne : k₁ ≠ k₂) (h₁ : (Gk n k₁).Nonempty)
    (h₂ : (Gk n k₂).Nonempty) : ⋃ k, Gk n k ≠ Set.univ :=
  obs_transicion hn (isOpen_Gk hn) hne h₁ h₂

end Loc

/-! ### H6: the Fréchet Observación (cheap parts), with Mathlib's vector-measure integral -/

namespace Frechet

open Meas ContinuousLinearMap

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E]

/-- `P_ν(a) = ∫ φ(a - y) dν(y)` for a finite signed measure `ν`. -/
def Psig (ν : SignedMeasure E) (a : E) : ℝ := ∫ᵛ y, φ (a - y) ∂<•ν

instance (ν : SignedMeasure E) : IsFiniteMeasure ν.variation := by
  rw [← SignedMeasure.totalVariation_eq_variation]; infer_instance

lemma integrable_sig (ν : SignedMeasure E) (a : E) :
    VectorMeasure.Integrable ν (fun y => φ (a - y)) := integrable_φ _ a

/-- H6: on probability (finite) measures `Psig` is `P_μ`. -/
theorem Psig_toSignedMeasure (μ : Measure E) [IsFiniteMeasure μ] (a : E) :
    Psig μ.toSignedMeasure a = Pm μ a := by
  simp [Psig, Pm]

/-- H6: `ν ↦ P_ν(a)` is additive and homogeneous (linear) on finite signed measures. -/
theorem Psig_add (ν ν' : SignedMeasure E) (a : E) : Psig (ν + ν') a = Psig ν a + Psig ν' a :=
  VectorMeasure.integral_add_vectorMeasure (integrable_sig ν a) (integrable_sig ν' a)

theorem Psig_smul (c : ℝ) (ν : SignedMeasure E) (a : E) : Psig (c • ν) a = c * Psig ν a := by
  simp [Psig, VectorMeasure.integral_smul_vectorMeasure]

/-- H6: `|P_ν(a)| ≤ (2π)^{-d/2} ‖ν‖_TV` with `‖ν‖_TV = |ν|(E)` (`SignedMeasure.totalVariation`). -/
theorem abs_Psig_le (ν : SignedMeasure E) (a : E) :
    |Psig ν a| ≤ kc E * ν.totalVariation.real Set.univ := by
  have h := VectorMeasure.norm_integral_le_of_norm_le_const (μ := ν) (f := fun y => φ (a - y))
    (B := (lsmul ℝ ℝ).flip) (C := kc E) (ae_of_all _ fun y => by
      rw [Real.norm_eq_abs, abs_of_pos (φ_pos _)]; exact φ_le _)
  have hB : ‖((lsmul ℝ ℝ).flip : ℝ →L[ℝ] ℝ →L[ℝ] ℝ)‖ ≤ 1 := by
    refine opNorm_le_bound _ zero_le_one fun u => ?_
    refine opNorm_le_bound _ (by positivity) fun v => ?_
    simp [mul_comm]
  rw [SignedMeasure.totalVariation_eq_variation]
  rw [Real.norm_eq_abs] at h
  refine h.trans ?_
  have := kc_pos (E := E)
  have h0 : 0 ≤ ν.variation.real Set.univ := measureReal_nonneg
  calc kc E * ‖((lsmul ℝ ℝ).flip : ℝ →L[ℝ] ℝ →L[ℝ] ℝ)‖ * ν.variation.real Set.univ
      ≤ kc E * 1 * ν.variation.real Set.univ := by gcongr
    _ = _ := by ring

/-- H6: `‖δ_y - δ_{y+h}‖_TV = 2` for `h ≠ 0`. -/
theorem tv_dirac_sub (y h : E) (hh : h ≠ 0) :
    ((Measure.dirac y).toSignedMeasure - (Measure.dirac (y + h)).toSignedMeasure).totalVariation
      Set.univ = 2 := by
  have hne : y + h ≠ y := fun e => hh (by simpa using e)
  have hms : Measure.dirac y ⟂ₘ Measure.dirac (y + h) := by
    refine ⟨{y}ᶜ, (measurableSet_singleton y).compl, ?_, ?_⟩
    · rw [Measure.dirac_apply' _ (measurableSet_singleton y).compl]; simp
    · rw [compl_compl, Measure.dirac_apply' _ (measurableSet_singleton y)]; simp [hne]
  set j : JordanDecomposition E := ⟨Measure.dirac y, Measure.dirac (y + h), hms⟩
  have hj : (Measure.dirac y).toSignedMeasure - (Measure.dirac (y + h)).toSignedMeasure
      = j.toSignedMeasure := rfl
  rw [SignedMeasure.totalVariation, hj, JordanDecomposition.toJordanDecomposition_toSignedMeasure]
  simp [j]
  norm_num

end Frechet

end Npmle

end
