import NpmleLean.Measure
import NpmleLean.Nondeg
import NpmleLean.Contra

/-!
# Closing `prop:lindsay`, `prop:dual`, `prop:brecha` and `teo:local` (A, Hessian)

* A: smoothness of `D_μ`, gradient and Hessian conditions on the support of an NPMLE.
* B: existence of a primal optimum, unconditional `prop:dual`, `prop:brecha` (iff).
* C: Hessian of `ℓ` in weights and positions at the NPMLE (`d = 1`, eq. `hess`), negative definite.
-/

open Finset Filter Topology MeasureTheory
open scoped ContDiff

noncomputable section

set_option linter.unusedSectionVars false

namespace Npmle

/-- Second-order necessary condition: if `g` has a local maximum at `0`, `g' = g1` near `0`
and `g1` has derivative `c` at `0`, then `c ≤ 0`. -/
theorem second_deriv_nonpos_of_isLocalMax {g g1 : ℝ → ℝ} {c : ℝ} (hmax : IsLocalMax g 0)
    (hg : ∀ᶠ t in 𝓝 0, HasDerivAt g (g1 t) t) (hg1 : HasDerivAt g1 c 0) : c ≤ 0 := by
  have h0 : g1 0 = 0 := hmax.hasDerivAt_eq_zero hg.self_of_nhds
  by_contra hc
  push Not at hc
  -- `g1 > 0` just to the right of `0`
  have hpos : ∀ᶠ t in 𝓝[>] 0, 0 < g1 t := by
    have hs := (hasDerivAt_iff_tendsto_slope.mp hg1).eventually (eventually_gt_nhds hc)
    filter_upwards [nhdsGT_le_nhdsNE _ hs, self_mem_nhdsWithin] with t ht (ht0 : 0 < t)
    exact pos_of_slope_pos ht0 ht h0
  obtain ⟨ε, hε, hball⟩ := Metric.eventually_nhds_iff.1 (hg.and hmax)
  obtain ⟨δ, hδ, hIoo⟩ := (mem_nhdsGT_iff_exists_Ioo_subset).1 hpos
  set b := min ε δ / 2 with hb
  have hb0 : 0 < b := half_pos (lt_min hε hδ)
  have hbε : b < ε := by have := min_le_left ε δ; linarith
  have hbδ : b < δ := by have := min_le_right ε δ; linarith
  have hin : ∀ t ∈ Set.Icc 0 b, dist t 0 < ε := fun t ht => by
    rw [Real.dist_eq, sub_zero, abs_of_nonneg ht.1]; linarith [ht.2]
  obtain ⟨ξ, hξ, hξeq⟩ := exists_hasDerivAt_eq_slope g g1 hb0
    (fun t ht => ((hball (hin t ht)).1.continuousAt).continuousWithinAt)
    (fun t ht => (hball (hin t (Set.Ioo_subset_Icc_self ht))).1)
  have hg1ξ : 0 < g1 ξ := hIoo ⟨hξ.1, hξ.2.trans hbδ⟩
  have hgb : g b ≤ g 0 := (hball (hin b ⟨hb0.le, le_rfl⟩)).2
  rw [hξeq, lt_div_iff₀ (by linarith)] at hg1ξ
  linarith

namespace Meas

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E]

variable {n : ℕ}

/-! ### A1: smoothness of `D_μ` and the gradient condition -/

/-- `φ` is `C^∞`. -/
theorem contDiff_φ : ContDiff ℝ ∞ (φ : E → ℝ) := by
  unfold φ
  exact contDiff_const.mul (((contDiff_norm_sq ℝ).neg.div_const 2).exp)

/-- A1: `D_μ` is `C^∞` (for any measure `μ`; `P_μ(x_i)` only enters as a constant). -/
theorem contDiff_Dm (x : Fin n → E) (μ : Measure E) : ContDiff ℝ ∞ (Dm x μ) := by
  unfold Dm
  refine contDiff_const.mul (ContDiff.sum fun i _ => ContDiff.div_const ?_ _)
  exact contDiff_φ.comp (contDiff_const.sub contDiff_id)

/-- A1: `D_μ` is differentiable. -/
theorem differentiable_Dm (x : Fin n → E) (μ : Measure E) : Differentiable ℝ (Dm x μ) :=
  (contDiff_Dm x μ).differentiable (by simp)

/-- A1 (`prop:lindsay`, gradient clause, non-vacuous form): at an NPMLE, `D_μ` has derivative `0`
at every `y ∈ supp μ`. -/
theorem hasFDerivAt_Dm_zero_support (hn : 0 < n) (x : Fin n → E) (μ : Measure E)
    [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ) :
    ∀ y ∈ μ.support, HasFDerivAt (Dm x μ) (0 : E →L[ℝ] ℝ) y := fun y hy => by
  rw [← fderiv_Dm_eq_zero_support hn x μ hmax y hy]
  exact (differentiable_Dm x μ y).hasFDerivAt

/-! ### A2: the Hessian condition -/

/-- Derivative of `t ↦ φ(z - (y + t v))`. -/
lemma hasDerivAt_φ_line (z y v : E) (t : ℝ) :
    HasDerivAt (fun t : ℝ => φ (z - (y + t • v)))
      (inner ℝ (z - (y + t • v)) v * φ (z - (y + t • v))) t := by
  have hf : HasDerivAt (fun t : ℝ => z - (y + t • v)) (-v) t := by
    simpa using (((hasDerivAt_id t).smul_const v).const_add y).const_sub z
  unfold φ
  refine ((hf.norm_sq.neg.div_const 2).exp.const_mul (kc E)).congr_deriv ?_
  simp only [Pi.neg_apply, inner_neg_right]; ring

/-- Derivative of `t ↦ ⟨z - (y + t v), v⟩ φ(z - (y + t v))`. -/
lemma hasDerivAt_φ_line1 (z y v : E) (t : ℝ) :
    HasDerivAt (fun t : ℝ => inner ℝ (z - (y + t • v)) v * φ (z - (y + t • v)))
      ((inner ℝ (z - (y + t • v)) v ^ 2 - ‖v‖ ^ 2) * φ (z - (y + t • v))) t := by
  have hf : HasDerivAt (fun t : ℝ => z - (y + t • v)) (-v) t := by
    simpa using (((hasDerivAt_id t).smul_const v).const_add y).const_sub z
  have hi := hf.inner ℝ (hasDerivAt_const t v)
  refine (hi.mul (hasDerivAt_φ_line z y v t)).congr_deriv ?_
  rw [inner_zero_right, zero_add, inner_neg_left, real_inner_self_eq_norm_sq]; ring

/-- First derivative of `t ↦ D_μ(y + t v)`:
`(1/n) ∑_i ⟨x_i - (y + t v), v⟩ φ(x_i - (y + t v)) / P_μ(x_i)`. -/
def Dm1 (x : Fin n → E) (μ : Measure E) (y v : E) (t : ℝ) : ℝ :=
  (1 / n) * ∑ i, inner ℝ (x i - (y + t • v)) v * φ (x i - (y + t • v)) / Pm μ (x i)

/-- A2 (derivatives of `D_μ` along a line). For every `y, v` and `t`,
`d/dt D_μ(y + t v) = Dm1 t`, and `d/dt Dm1 t` at `t = 0` is
`(1/n) ∑_i (⟨x_i - y, v⟩² - ‖v‖²) φ(x_i - y) / P_μ(x_i)`. -/
theorem hasDerivAt_Dm_line (x : Fin n → E) (μ : Measure E) (y v : E) :
    (∀ t, HasDerivAt (fun t : ℝ => Dm x μ (y + t • v)) (Dm1 x μ y v t) t) ∧
    HasDerivAt (Dm1 x μ y v)
      ((1 / n) * ∑ i, (inner ℝ (x i - y) v ^ 2 - ‖v‖ ^ 2) * φ (x i - y) / Pm μ (x i)) 0 := by
  refine ⟨fun t => ?_, ?_⟩
  · unfold Dm Dm1
    exact (HasDerivAt.fun_sum fun i _ =>
      (hasDerivAt_φ_line (x i) y v t).div_const (Pm μ (x i))).const_mul _
  · unfold Dm1
    have := (HasDerivAt.fun_sum fun i (_ : i ∈ univ) =>
      (hasDerivAt_φ_line1 (x i) y v 0).div_const (Pm μ (x i))).const_mul (1 / (n : ℝ))
    simpa using this

/-- A2 (`prop:lindsay`, Hessian clause, along every direction): at an NPMLE `μ`, for every
`y ∈ supp μ` and every direction `v`, `t ↦ D_μ(y + t v)` has derivative `Dm1 t` at every `t`,
`Dm1` is differentiable at `0`, and the second directional derivative
`(1/n) ∑_i (⟨x_i - y, v⟩² - ‖v‖²) φ(x_i - y) / P_μ(x_i)` is `≤ 0`. -/
theorem hessian_Dm_nonpos_support (hn : 0 < n) (x : Fin n → E) (μ : Measure E)
    [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ) :
    ∀ y ∈ μ.support, ∀ v : E,
      (∀ t, HasDerivAt (fun t : ℝ => Dm x μ (y + t • v)) (Dm1 x μ y v t) t) ∧
      HasDerivAt (Dm1 x μ y v)
        ((1 / n) * ∑ i, (inner ℝ (x i - y) v ^ 2 - ‖v‖ ^ 2) * φ (x i - y) / Pm μ (x i)) 0 ∧
      (1 / n) * ∑ i, (inner ℝ (x i - y) v ^ 2 - ‖v‖ ^ 2) * φ (x i - y) / Pm μ (x i) ≤ 0 := by
  intro y hy v
  obtain ⟨h1, h2⟩ := hasDerivAt_Dm_line x μ y v
  refine ⟨h1, h2, second_deriv_nonpos_of_isLocalMax ?_ (Eventually.of_forall h1) h2⟩
  refine Eventually.of_forall fun t => ?_
  simp only [zero_smul, add_zero, Dm_eq_one_support hn x μ hmax y hy]
  exact necessity hn x μ hmax _

end Meas

/-! ### B: discrete closures (`prop:dual`, `prop:brecha`) -/

variable {n m : ℕ}

/-- B1: the simplex is compact. -/
lemma isCompact_simplex : IsCompact {w : Fin m → ℝ | Simplex w} := by
  have hc : {w : Fin m → ℝ | Simplex w} = (⋂ j, {w | 0 ≤ w j}) ∩ {w | ∑ j, w j = 1} := by
    ext w; simp [Simplex]
  refine (isCompact_univ_pi fun _ => isCompact_Icc (a := (0 : ℝ)) (b := 1)).of_isClosed_subset
    ?_ fun w hw j _ => ⟨hw.1 j, ?_⟩
  · rw [hc]
    exact (isClosed_iInter fun j => isClosed_le continuous_const (continuous_apply j)).inter
      (isClosed_eq (continuous_finsetSum _ fun j _ => continuous_apply j) continuous_const)
  · rw [← hw.2]
    exact single_le_sum (fun k _ => hw.1 k) (mem_univ j)

/-- B1 (existence of a primal optimum, `prop:dual` "the optimum is attained"): for `A > 0` and
`m > 0` there is `ŵ` in the simplex maximizing `ℓ` (i.e. minimizing `f(Aw) = -ℓ(w)`). -/
theorem exists_max (hm : 0 < m) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j) :
    ∃ w, Simplex w ∧ ∀ w', Simplex w' → ell A w' ≤ ell A w := by
  set e : Fin m → ℝ := Pi.single ⟨0, hm⟩ 1
  have he : Simplex e := ⟨fun k => by
    simp only [e, Pi.single_apply]; split_ifs <;> norm_num, by simp [e]⟩
  have hcont : ContinuousOn (ell A) {w | Simplex w} := by
    change ContinuousOn (fun w => 1 / (n : ℝ) * ∑ i, Real.log (P A w i)) _
    have hP : ∀ i, Continuous fun w => P A w i := fun i => by unfold P; fun_prop
    have hS : ContinuousOn (fun w => ∑ i, Real.log (P A w i)) {w | Simplex w} :=
      continuousOn_finsetSum univ fun i _ =>
        (hP i).continuousOn.log fun w hw => (P_pos hA hw i).ne'
    exact continuousOn_const.mul hS
  obtain ⟨w, hw, hmax⟩ := isCompact_simplex.exists_isMaxOn ⟨e, he⟩ hcont
  exact ⟨w, hw, fun w' hw' => hmax hw'⟩

/-- Value of the dual objective `(1/n) ∑ log(n ν_i)` of `prop:dual`. -/
def dualVal (ν : Fin n → ℝ) : ℝ := 1 / n * ∑ i, Real.log (n * ν i)

/-- Dual feasibility in `prop:dual`: `ν ∈ ℝⁿ_{>0}` and `Aᵀν ≤ 1`. -/
def DualFeas (A : Fin n → Fin m → ℝ) (ν : Fin n → ℝ) : Prop :=
  (∀ i, 0 < ν i) ∧ ∀ j, ∑ i, A i j * ν i ≤ 1

/-- Dual optimality: feasible, and its value is `≥` that of every feasible point. -/
def DualOpt (A : Fin n → Fin m → ℝ) (ν : Fin n → ℝ) : Prop :=
  DualFeas A ν ∧ ∀ ν', DualFeas A ν' → dualVal ν' ≤ dualVal ν

/-- B2 (`prop:dual`, second part): if `ŵ` is optimal in (P), then `ν̂_i = 1/(n (Aŵ)_i)` is dual
optimal, its value equals the primal optimal value `f(Aŵ) = -ℓ(ŵ)`, and `(Aᵀν̂)_j = D(ŵ)_j`. -/
theorem dual_of_optimal (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) (hmax : ∀ w', Simplex w' → ell A w' ≤ ell A w) :
    DualOpt A (fun i => 1 / (n * P A w i)) ∧
    dualVal (fun i => 1 / (n * P A w i)) = -ell A w ∧
    ∀ j, ∑ i, A i j * (1 / (n * P A w i)) = D A w j := by
  have hval : dualVal (fun i => 1 / (n * P A w i)) = -ell A w := dual_of_primal_value hn A w
  refine ⟨⟨⟨dual_of_primal_pos hn hA hw, strong_duality hn hA hw hmax⟩, fun ν hν => ?_⟩, hval,
    dual_of_primal_sum A w⟩
  rw [hval]
  exact weak_duality hn hA hw ν hν.1 hν.2

/-- B2 (`prop:dual`, unconditional): for `A > 0`, `n, m > 0`, both optima are attained and equal:
there is a primal optimum `ŵ`, the point `ν̂_i = 1/(n (Aŵ)_i)` is dual optimal, and
`max (D) = dualVal ν̂ = -ℓ(ŵ) = min (P)`. -/
theorem dual_attained (hn : 0 < n) (hm : 0 < m) {A : Fin n → Fin m → ℝ}
    (hA : ∀ i j, 0 < A i j) :
    ∃ w, Simplex w ∧ (∀ w', Simplex w' → ell A w' ≤ ell A w) ∧
      DualOpt A (fun i => 1 / (n * P A w i)) ∧
      dualVal (fun i => 1 / (n * P A w i)) = -ell A w ∧
      ∀ j, ∑ i, A i j * (1 / (n * P A w i)) = D A w j := by
  obtain ⟨w, hw, hmax⟩ := exists_max hm hA
  exact ⟨w, hw, hmax, dual_of_optimal hn hA hw hmax⟩

/-- Duality gap of `prop:brecha`: `gap(w, ν) = f(Aw) - (1/n) ∑ log(n ν_i / s)`, `f(Aw) = -ℓ(w)`;
`s` is passed explicitly (it is `max_j (Aᵀν)_j` in the theorems). -/
def gap (A : Fin n → Fin m → ℝ) (w : Fin m → ℝ) (ν : Fin n → ℝ) (s : ℝ) : ℝ :=
  -ell A w - 1 / n * ∑ i, Real.log (n * ν i / s)

/-- B3 (`prop:brecha`): for `w` in the simplex, `ν > 0` and `s = max_j (Aᵀν)_j`:
`gap(w, ν) ≥ f(Aw) - min f∘A ≥ 0` (with the minimum attained at some `ŵ`), and
`gap(w, ν) = 0` iff `w` is optimal in (P) and `ν/s` is optimal in (D) (`DualOpt`). -/
theorem brecha (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) {ν : Fin n → ℝ} (hν : ∀ i, 0 < ν i) {s : ℝ}
    (hs : IsGreatest (Set.range fun j => ∑ i, A i j * ν i) s) :
    (∃ ŵ, Simplex ŵ ∧ (∀ w', Simplex w' → ell A w' ≤ ell A ŵ) ∧
      -ell A w - (-ell A ŵ) ≤ gap A w ν s ∧ 0 ≤ -ell A w - (-ell A ŵ)) ∧
    (gap A w ν s = 0 ↔
      (∀ w', Simplex w' → ell A w' ≤ ell A w) ∧ DualOpt A (fun i => ν i / s)) := by
  obtain ⟨⟨j₀, -⟩, hub⟩ := hs
  have hub' : ∀ j, ∑ i, A i j * ν i ≤ s := fun j => hub ⟨j, rfl⟩
  have hs0 : 0 < s := dual_scale_pos hn hA hw ν hν hub'
  -- the gap dominates every primal suboptimality
  have hge : ∀ w', Simplex w' → ell A w' - ell A w ≤ gap A w ν s := fun w' hw' => by
    have := dual_gap_bound hn hA hw' ν hν hub'
    unfold gap; linarith
  have hfeas : DualFeas A (fun i => ν i / s) := ⟨fun i => div_pos (hν i) hs0, fun j => by
    have : ∑ i, A i j * (ν i / s) = (∑ i, A i j * ν i) / s := by
      rw [sum_div]; exact sum_congr rfl fun i _ => by ring
    rw [this, div_le_one hs0]; exact hub' j⟩
  have hvs : dualVal (fun i => ν i / s) = -ell A w - gap A w ν s := by
    simp only [dualVal, gap, mul_div_assoc]; ring
  obtain ⟨ŵ, hŵ, hmax⟩ := exists_max j₀.pos hA
  refine ⟨⟨ŵ, hŵ, hmax, by linarith [hge ŵ hŵ], by linarith [hmax w hw]⟩, ⟨fun h0 => ?_, ?_⟩⟩
  · refine ⟨fun w' hw' => by linarith [hge w' hw'], hfeas, fun ν' hν' => ?_⟩
    rw [hvs, h0, sub_zero]
    exact weak_duality hn hA hw ν' hν'.1 hν'.2
  · rintro ⟨hwopt, -, hdopt⟩
    obtain ⟨hopt, hval, -⟩ := dual_of_optimal hn hA hw hwopt
    have h1 := hdopt _ hopt.1
    have h2 := weak_duality hn hA hw _ hfeas.1 hfeas.2
    rw [hval] at h1
    change dualVal (fun i => ν i / s) ≤ -ell A w at h2
    linarith

/-- B3 (`prop:brecha`, last sentence): with `ν_i = 1/(n (Aw)_i)` and `s = max_j (Aᵀν)_j`,
`s = max_j D(w)_j` and `gap(w, ν) = log s`. -/
theorem brecha_exact (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) {s : ℝ}
    (hs : IsGreatest (Set.range fun j => ∑ i, A i j * (1 / (n * P A w i))) s) :
    IsGreatest (Set.range (D A w)) s ∧ gap A w (fun i => 1 / (n * P A w i)) s = Real.log s := by
  have hr : (Set.range fun j => ∑ i, A i j * (1 / (n * P A w i))) = Set.range (D A w) := by
    simp only [dual_of_primal_sum]
  have hs0 : 0 < s := dual_scale_pos hn hA hw _ (dual_of_primal_pos hn hA hw)
    fun j => hs.2 ⟨j, rfl⟩
  refine ⟨hr ▸ hs, ?_⟩
  unfold gap
  rw [dual_gap_exact hn hA hw hs0]
  ring

/-! ### C: Hessian at the NPMLE in weights and positions (`teo:local`, eq. `hess`, `d = 1`) -/

section Local

variable {k : ℕ}

/-- `φ₁' (u) = -u φ₁(u)`. -/
lemma hasDerivAt_phi (u : ℝ) : HasDerivAt phi (-u * phi u) u := by
  refine ((((hasDerivAt_id' (x := u)).fun_pow 2).fun_neg.div_const 2).exp
    |>.div_const (Real.sqrt (2 * Real.pi))).congr_deriv ?_
  unfold phi
  field_simp
  ring

/-- `φ₁'' (u) = (u² - 1) φ₁(u)`. -/
lemma hasDerivAt_phi1 (u : ℝ) :
    HasDerivAt (fun u => -u * phi u) ((u ^ 2 - 1) * phi u) u :=
  ((hasDerivAt_id' (x := u)).fun_neg.fun_mul (hasDerivAt_phi u)).congr_deriv (by ring)

/-- `D_{π,X}(z) = (1/n) ∑_l φ₁(x_l - z) / P_π(x_l)` for `π = ∑_j p_j δ_{y_j}`. -/
def Dk (x : Fin n → ℝ) (p y : Fin k → ℝ) (z : ℝ) : ℝ :=
  1 / n * ∑ l, phi (x l - z) / ∑ j, p j * phi (x l - y j)

/-- `D'_{π,X}(z) = (1/n) ∑_l (x_l - z) φ₁(x_l - z) / P_π(x_l)`. -/
def Dk1 (x : Fin n → ℝ) (p y : Fin k → ℝ) (z : ℝ) : ℝ :=
  1 / n * ∑ l, (x l - z) * phi (x l - z) / ∑ j, p j * phi (x l - y j)

/-- `D''_{π,X}(z) = (1/n) ∑_l ((x_l - z)² - 1) φ₁(x_l - z) / P_π(x_l)`. -/
def Dk2 (x : Fin n → ℝ) (p y : Fin k → ℝ) (z : ℝ) : ℝ :=
  1 / n * ∑ l, ((x l - z) ^ 2 - 1) * phi (x l - z) / ∑ j, p j * phi (x l - y j)

/-- `Dk1` and `Dk2` are the first and second derivatives of `Dk`. -/
theorem hasDerivAt_Dk (x : Fin n → ℝ) (p y : Fin k → ℝ) (z : ℝ) :
    HasDerivAt (Dk x p y) (Dk1 x p y z) z ∧ HasDerivAt (Dk1 x p y) (Dk2 x p y z) z := by
  refine ⟨(HasDerivAt.fun_sum fun l (_ : l ∈ univ) =>
    (hasDerivAt_phi_sub (x l) z).div_const _).const_mul _, ?_⟩
  refine ((HasDerivAt.fun_sum fun l (_ : l ∈ univ) =>
    ((((hasDerivAt_id' (x := z)).const_sub (x l)).fun_mul
      (hasDerivAt_phi_sub (x l) z)).div_const _)).const_mul _).congr_deriv ?_
  unfold Dk2
  congr 1
  exact sum_congr rfl fun l _ => by ring

/-- C (`teo:local`, Hessian, eq. `hess`, `d = 1`). Let `π = ∑_j p_j δ_{y_j}` with `k ≥ 1` distinct
atoms, `p_j > 0`, data `x` with at least `k` distinct values (`x ∘ e` injective), and
`D'(y_j) = 0`, `D''(y_j) < 0` for all `j`. Along `t ↦ (p + t a, y + t b)` consider
`L(t) = (1/n) ∑_l log ∑_j (p_j + t a_j) φ₁(x_l - y_j - t b_j)`, i.e. `ℓ_X` of the (unnormalized)
measure `∑_j (p_j + t a_j) δ_{y_j + t b_j}`. Then `L' = Hess.L1` near `0`, and
`L''(0) = ∑_j p_j b_j² D''(y_j) - (1/n) ∑_l (P'_l / P_π(x_l))²` with
`P'_l = ∑_j (a_j + p_j b_j (x_l - y_j)) φ₁(x_l - y_j)`; this is `< 0` for every `(a, b) ≠ 0`
(no constraint on `∑ a_j`). The tex differentiates `Φ = ℓ_X - ∑ p_j`; the linear term does not
change the second derivative. -/
theorem hess_gauss (x : Fin n → ℝ) (p y : Fin k → ℝ) (hk : 0 < k) (hp : ∀ j, 0 < p j)
    (hy : Function.Injective y) (e : Fin k → Fin n) (hxe : Function.Injective (x ∘ e))
    (hD1 : ∀ j, Dk1 x p y (y j) = 0) (hD2 : ∀ j, Dk2 x p y (y j) < 0) (a b : Fin k → ℝ) :
    (∀ᶠ t in 𝓝 0, HasDerivAt
      (fun t => 1 / n * ∑ l, Real.log (∑ j, (p j + t * a j) * phi (x l - (y j + t * b j))))
      (Hess.L1 phi (fun u => -u * phi u) x p a y b t) t) ∧
    HasDerivAt (Hess.L1 phi (fun u => -u * phi u) x p a y b)
      (∑ j, p j * b j ^ 2 * Dk2 x p y (y j) - 1 / n * ∑ l,
        ((∑ j, (a j + p j * b j * (x l - y j)) * phi (x l - y j)) /
          ∑ j, p j * phi (x l - y j)) ^ 2) 0 ∧
    ((a ≠ 0 ∨ b ≠ 0) →
      ∑ j, p j * b j ^ 2 * Dk2 x p y (y j) - 1 / n * ∑ l,
        ((∑ j, (a j + p j * b j * (x l - y j)) * phi (x l - y j)) /
          ∑ j, p j * phi (x l - y j)) ^ 2 < 0) := by
  have hn : 0 < n := Fin.pos (e ⟨0, hk⟩)
  have hn' : (0 : ℝ) < 1 / n := one_div_pos.2 (by exact_mod_cast hn)
  have hP : ∀ l, 0 < ∑ j, p j * phi (x l - y j) := fun l =>
    sum_pos (fun j _ => mul_pos (hp j) (phi_pos _)) ⟨⟨0, hk⟩, mem_univ _⟩
  have hH := Hess.hess_identity x p a y b hasDerivAt_phi hasDerivAt_phi1
  have hcrit : ∀ i, ∑ l, -(x l - y i) * phi (x l - y i) / ∑ j, p j * phi (x l - y j) = 0 :=
    fun i => by
      have h := hD1 i
      unfold Dk1 at h
      have h' := (mul_eq_zero.1 h).resolve_left hn'.ne'
      simp only [neg_mul, neg_div, sum_neg_distrib, h', neg_zero]
  refine ⟨?_, ?_, ?_⟩
  · -- `Q l t ≠ 0` for `t` near `0`
    have hev : ∀ l, ∀ᶠ t in 𝓝 (0 : ℝ), Hess.Q phi x p a y b l t ≠ 0 := fun l => by
      have hQ0 : Hess.Q phi x p a y b l 0 ≠ 0 := by
        simp only [Hess.Q, zero_mul, add_zero]; exact (hP l).ne'
      exact (Hess.hasDerivAt_Q x p a y b hasDerivAt_phi l 0).continuousAt.eventually_ne hQ0
    filter_upwards [Filter.eventually_all.2 hev] with t ht
    exact hH.1 t ht
  · refine (hH.2 (fun l => (hP l).ne') hcrit).congr_deriv ?_
    congr 1
    refine congrArg _ (sum_congr rfl fun l _ => ?_)
    congr 2
    exact sum_congr rfl fun j _ => by ring
  · intro hab
    set S2 := ∑ l, ((∑ j, (a j + p j * b j * (x l - y j)) * phi (x l - y j)) /
          ∑ j, p j * phi (x l - y j)) ^ 2 with hS2
    have hS2nn : 0 ≤ S2 := sum_nonneg fun l _ => sq_nonneg _
    by_cases hb : b = 0
    · subst hb
      have ha : a ≠ 0 := by simpa using hab
      obtain ⟨l, hl⟩ : ∃ l,
          ∑ j, (a j + p j * (0 : Fin k → ℝ) j * (x l - y j)) * phi (x l - y j) ≠ 0 := by
        by_contra hcon
        push Not at hcon
        refine ha (gauss_cols_indep x y hy e hxe a fun l => ?_)
        have := hcon l
        simp only [Pi.zero_apply, mul_zero, zero_mul, add_zero] at this
        rw [← this]
        exact sum_congr rfl fun j _ => by unfold phi; ring
      have hS2pos : 0 < S2 := sum_pos' (fun l _ => sq_nonneg _)
        ⟨l, mem_univ _, sq_pos_of_ne_zero (div_ne_zero hl (hP l).ne')⟩
      have h0 : ∑ j, p j * (0 : Fin k → ℝ) j ^ 2 * Dk2 x p y (y j) = 0 := by simp
      rw [h0]
      linarith [mul_pos hn' hS2pos]
    · obtain ⟨j₀, hj₀⟩ := Function.ne_iff.1 hb
      have hS1 : ∑ j, p j * b j ^ 2 * Dk2 x p y (y j) < ∑ j : Fin k, (0 : ℝ) := by
        refine sum_lt_sum (fun j _ => ?_) ⟨j₀, mem_univ _, ?_⟩
        · exact mul_nonpos_of_nonneg_of_nonpos (by have := (hp j).le; positivity) (hD2 j).le
        · exact mul_neg_of_pos_of_neg (mul_pos (hp j₀) (sq_pos_of_ne_zero hj₀)) (hD2 j₀)
      rw [sum_const_zero] at hS1
      nlinarith [mul_nonneg hn'.le hS2nn]

end Local

end Npmle

end
