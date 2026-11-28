import NpmleLean.Basic
import NpmleLean.Extra

/-!
# Optimality theory of the NPMLE for probability measures on a finite-dimensional space

`E` is a finite-dimensional real inner product space with its Borel σ-algebra, `φ` is the
standard Gaussian density on `E` (with the exact constant `(2π)^(-d/2)`, `d = finrank ℝ E`),
and `x : Fin n → E` are the data. Probability measures are `μ : Measure E` with
`[IsProbabilityMeasure μ]`; the weak topology of `ProbabilityMeasure` is only used for
existence (M7).
-/

open Finset Filter Topology MeasureTheory

noncomputable section

set_option linter.unusedSectionVars false

namespace Npmle.Meas

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E]

variable (E) in
/-- Normalizing constant `(2π)^(-d/2)`, `d = dim E`. -/
def kc : ℝ := (2 * Real.pi) ^ (-(Module.finrank ℝ E : ℝ) / 2)

/-- Gaussian kernel `φ_d(z) = (2π)^(-d/2) exp(-‖z‖²/2)`. -/
def φ (z : E) : ℝ := kc E * Real.exp (-‖z‖ ^ 2 / 2)

/-- Mixture density `P_μ(x) = ∫ φ(x - y) dμ(y)` (eq. Ppi). -/
def Pm (μ : Measure E) (x : E) : ℝ := ∫ y, φ (x - y) ∂μ

variable {n : ℕ}

/-- Normalized log-likelihood `ℓ_X(μ) = (1/n) ∑ log P_μ(x_i)` (eq. ell). -/
def ellm (x : Fin n → E) (μ : Measure E) : ℝ := (1 / n) * ∑ i, Real.log (Pm μ (x i))

/-- `D_{μ,X}(y) = (1/n) ∑ φ(x_i - y) / P_μ(x_i)` (eq. D). -/
def Dm (x : Fin n → E) (μ : Measure E) (y : E) : ℝ := (1 / n) * ∑ i, φ (x i - y) / Pm μ (x i)

/-! ### Kernel facts -/

/-- Auxiliary (M1): the normalizing constant is positive. -/
lemma kc_pos : 0 < kc E := Real.rpow_pos_of_pos (by positivity) _

/-- Auxiliary (M1): `φ > 0`. -/
lemma φ_pos (z : E) : 0 < φ z := mul_pos kc_pos (Real.exp_pos _)

/-- Auxiliary (M1): `φ ≤ (2π)^(-d/2)`. -/
lemma φ_le (z : E) : φ z ≤ kc E := by
  unfold φ
  have : Real.exp (-‖z‖ ^ 2 / 2) ≤ 1 := Real.exp_le_one_iff.2 (by nlinarith [sq_nonneg ‖z‖])
  nlinarith [kc_pos (E := E)]

/-- Auxiliary: `φ` is continuous. -/
lemma continuous_φ : Continuous (φ : E → ℝ) := by unfold φ; fun_prop

/-- `φ(z - f y)` is integrable for measurable `f` and a finite measure. -/
lemma integrable_φ_comp (μ : Measure E) [IsFiniteMeasure μ] (z : E) {f : E → E}
    (hf : Measurable f) : Integrable (fun y => φ (z - f y)) μ :=
  Integrable.of_bound
    ((continuous_φ.measurable.comp (measurable_const.sub hf)).aestronglyMeasurable)
    (kc E) (ae_of_all _ fun y => by
      rw [Real.norm_eq_abs, abs_of_pos (φ_pos _)]; exact φ_le _)

/-- M1 (integrability): `y ↦ φ(x - y)` is integrable for a finite measure. -/
lemma integrable_φ (μ : Measure E) [IsFiniteMeasure μ] (z : E) :
    Integrable (fun y => φ (z - y)) μ := integrable_φ_comp μ z measurable_id

/-! ### M1 -/

/-- M1: `P_μ(x) > 0` for every probability measure `μ`. -/
theorem Pm_pos (μ : Measure E) [IsProbabilityMeasure μ] (z : E) : 0 < Pm μ z := by
  rw [Pm, integral_pos_iff_support_of_nonneg (fun y => (φ_pos _).le) (integrable_φ μ z)]
  have : Function.support (fun y => φ (z - y)) = Set.univ :=
    Set.eq_univ_of_forall fun y => (φ_pos _).ne'
  simp [this]

/-- M1: `P_μ(x) ≤ (2π)^(-d/2)` for every probability measure `μ`. -/
theorem Pm_le (μ : Measure E) [IsProbabilityMeasure μ] (z : E) : Pm μ z ≤ kc E := by
  have := integral_mono (integrable_φ μ z) (integrable_const (kc E)) fun y => φ_le (z - y)
  simpa [Pm] using this

/-! ### M2 -/

/-- The mixture `(1-t)μ + tν` of probability measures is a probability measure. -/
lemma isProbabilityMeasure_mix (μ ν : Measure E) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ν] {t : ℝ} (ht0 : 0 ≤ t) (ht1 : t ≤ 1) :
    IsProbabilityMeasure (ENNReal.ofReal (1 - t) • μ + ENNReal.ofReal t • ν) := by
  constructor
  simp only [FunLike.coe_add, FunLike.coe_smul, Pi.add_apply, Pi.smul_apply, measure_univ,
    smul_eq_mul, mul_one]
  rw [← ENNReal.ofReal_add (by linarith) ht0, sub_add_cancel, ENNReal.ofReal_one]

/-- M2 (linearity): `P_{(1-t)μ + tν}(x) = (1-t) P_μ(x) + t P_ν(x)`. -/
theorem Pm_mix (μ ν : Measure E) [IsFiniteMeasure μ] [IsFiniteMeasure ν] {t : ℝ}
    (ht0 : 0 ≤ t) (ht1 : t ≤ 1) (z : E) :
    Pm (ENNReal.ofReal (1 - t) • μ + ENNReal.ofReal t • ν) z = (1 - t) * Pm μ z + t * Pm ν z := by
  unfold Pm
  rw [integral_add_measure ((integrable_φ μ z).smul_measure ENNReal.ofReal_ne_top)
    ((integrable_φ ν z).smul_measure ENNReal.ofReal_ne_top), integral_smul_measure,
    integral_smul_measure, ENNReal.toReal_ofReal (by linarith), ENNReal.toReal_ofReal ht0,
    smul_eq_mul, smul_eq_mul]

/-- M2 (`prop:concava`): `ℓ_X` is concave on probability measures. -/
theorem ellm_concave (x : Fin n → E) (μ ν : Measure E) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ν] {t : ℝ} (ht0 : 0 ≤ t) (ht1 : t ≤ 1) :
    (1 - t) * ellm x μ + t * ellm x ν
      ≤ ellm x (ENNReal.ofReal (1 - t) • μ + ENNReal.ofReal t • ν) := by
  have key : ∀ i, (1 - t) * Real.log (Pm μ (x i)) + t * Real.log (Pm ν (x i))
      ≤ Real.log (Pm (ENNReal.ofReal (1 - t) • μ + ENNReal.ofReal t • ν) (x i)) := fun i => by
    rw [Pm_mix μ ν ht0 ht1]
    exact strictConcaveOn_log_Ioi.concaveOn.2 (Pm_pos μ (x i)) (Pm_pos ν (x i))
      (by linarith) ht0 (by ring)
  have hn : (0 : ℝ) ≤ 1 / n := by positivity
  calc (1 - t) * ellm x μ + t * ellm x ν
      = 1 / n * ∑ i, ((1 - t) * Real.log (Pm μ (x i)) + t * Real.log (Pm ν (x i))) := by
        simp only [ellm, sum_add_distrib, ← mul_sum]; ring
    _ ≤ _ := mul_le_mul_of_nonneg_left (sum_le_sum fun i _ => key i) hn

/-! ### M3 -/

/-- Auxiliary (M3): `D_μ` is integrable against any finite measure. -/
lemma integrable_Dm (x : Fin n → E) (μ ν : Measure E) [IsFiniteMeasure ν] :
    Integrable (Dm x μ) ν :=
  (integrable_finsetSum _ fun i _ => (integrable_φ ν (x i)).div_const _).const_mul _

/-- M3 (key identity): `∫ D_μ dν = (1/n) ∑ P_ν(x_i) / P_μ(x_i)`. -/
theorem integral_Dm (x : Fin n → E) (μ ν : Measure E) [IsFiniteMeasure ν] :
    ∫ y, Dm x μ y ∂ν = 1 / n * ∑ i, Pm ν (x i) / Pm μ (x i) := by
  simp only [Dm]
  rw [integral_const_mul, integral_finsetSum _ fun i _ => (integrable_φ ν (x i)).div_const _]
  simp only [integral_div, Pm]

/-- M3 (eq. norm): `∫ D_μ dμ = 1`. -/
theorem normalization (hn : 0 < n) (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ] :
    ∫ y, Dm x μ y ∂μ = 1 := by
  rw [integral_Dm]
  simp only [fun i => div_self (Pm_pos μ (x i)).ne', sum_const, card_univ, Fintype.card_fin,
    nsmul_eq_mul, mul_one]
  have : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  field_simp

/-! ### M4 -/

/-- Auxiliary (M4): `D_μ ≤ M` everywhere gives `∫ D_μ dν ≤ M`. -/
lemma integral_Dm_le (x : Fin n → E) (μ ν : Measure E) [IsProbabilityMeasure ν] {M : ℝ}
    (hM : ∀ y, Dm x μ y ≤ M) : ∫ y, Dm x μ y ∂ν ≤ M := by
  simpa using integral_mono (integrable_Dm x μ ν) (integrable_const M) hM

/-- M4 (`prop:gap`): if `D_μ ≤ M` everywhere then `ℓ(ν) - ℓ(μ) ≤ log M`. -/
theorem gap_bound (hn : 0 < n) (x : Fin n → E) (μ ν : Measure E) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ν] {M : ℝ} (hM : ∀ y, Dm x μ y ≤ M) :
    ellm x ν - ellm x μ ≤ Real.log M := by
  have hM0 : 0 < M := by linarith [normalization hn x μ, integral_Dm_le x μ μ hM]
  have hS := integral_Dm_le x μ ν hM
  rw [integral_Dm] at hS
  have key : ∀ i, Real.log (Pm ν (x i)) - Real.log (Pm μ (x i))
      ≤ Pm ν (x i) / Pm μ (x i) / M - 1 + Real.log M := fun i => by
    have h1 := Pm_pos μ (x i)
    have h2 := Pm_pos ν (x i)
    have := Real.log_le_sub_one_of_pos (show 0 < Pm ν (x i) / Pm μ (x i) / M by positivity)
    rw [Real.log_div (by positivity) hM0.ne', Real.log_div h2.ne' h1.ne'] at this
    linarith
  have hn' : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  calc ellm x ν - ellm x μ = 1 / n * ∑ i, (Real.log (Pm ν (x i)) - Real.log (Pm μ (x i))) := by
        simp only [ellm, sum_sub_distrib]; ring
    _ ≤ 1 / n * ∑ i, (Pm ν (x i) / Pm μ (x i) / M - 1 + Real.log M) :=
        mul_le_mul_of_nonneg_left (sum_le_sum fun i _ => key i) (by positivity)
    _ = (1 / n * ∑ i, Pm ν (x i) / Pm μ (x i)) / M - 1 + Real.log M := by
        simp only [sum_add_distrib, sum_sub_distrib, ← sum_div, sum_const, card_univ,
          Fintype.card_fin, nsmul_eq_mul, mul_one]
        field_simp
    _ ≤ M / M - 1 + Real.log M := by gcongr
    _ = Real.log M := by rw [div_self hM0.ne']; ring

/-- M4 (`prop:gap`, last inequality): if `D_μ ≤ M` everywhere then `ℓ(ν) - ℓ(μ) ≤ M - 1`. -/
theorem gap_bound_lin (hn : 0 < n) (x : Fin n → E) (μ ν : Measure E) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ν] {M : ℝ} (hM : ∀ y, Dm x μ y ≤ M) :
    ellm x ν - ellm x μ ≤ M - 1 := by
  have h1 : 1 ≤ M := by linarith [normalization hn x μ, integral_Dm_le x μ μ hM]
  linarith [gap_bound hn x μ ν hM, Real.log_le_sub_one_of_pos (by linarith : (0 : ℝ) < M)]

/-- M4 (`prop:gap`, exactly as in the tex, with `sup_y D_μ(y)` written as `⨆ y, Dm x μ y`):
for an NPMLE `μhat`, `0 ≤ ℓ(μhat) - ℓ(μ) ≤ log sup D_μ ≤ sup D_μ - 1`. -/
theorem gap_sup (hn : 0 < n) (x : Fin n → E) (μ μhat : Measure E) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure μhat]
    (hmax : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μhat) :
    0 ≤ ellm x μhat - ellm x μ ∧ ellm x μhat - ellm x μ ≤ Real.log (⨆ y, Dm x μ y) ∧
      Real.log (⨆ y, Dm x μ y) ≤ (⨆ y, Dm x μ y) - 1 := by
  have hbdd : BddAbove (Set.range (Dm x μ)) := by
    refine ⟨1 / n * ∑ i, kc E / Pm μ (x i), ?_⟩
    rintro _ ⟨y, rfl⟩
    exact mul_le_mul_of_nonneg_left (sum_le_sum fun i _ =>
      div_le_div_of_nonneg_right (φ_le _) (Pm_pos μ _).le) (by positivity)
  have hM : ∀ y, Dm x μ y ≤ ⨆ y, Dm x μ y := fun y => le_ciSup hbdd y
  have h1 : 1 ≤ ⨆ y, Dm x μ y := by linarith [normalization hn x μ, integral_Dm_le x μ μ hM]
  exact ⟨by linarith [hmax μ inferInstance], gap_bound hn x μ μhat hM,
    Real.log_le_sub_one_of_pos (by linarith)⟩

/-- M4 (`prop:lindsay`, sufficiency): `D_μ ≤ 1` everywhere implies `μ` is an NPMLE. -/
theorem sufficiency (hn : 0 < n) (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ]
    (hD : ∀ y, Dm x μ y ≤ 1) (ν : Measure E) [IsProbabilityMeasure ν] :
    ellm x ν ≤ ellm x μ := by
  have := gap_bound hn x μ ν hD
  rw [Real.log_one] at this
  linarith

/-! ### M5 -/

/-- M5 (`prop:lindsay`, necessity): at an NPMLE, `D_μ(y) ≤ 1` for every `y`. -/
theorem necessity (hn : 0 < n) (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ) (y : E) :
    Dm x μ y ≤ 1 := by
  have hn' : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  set e : Measure E := Measure.dirac y with he_def
  have hPe : ∀ i, Pm e (x i) = φ (x i - y) := fun i => by simp [Pm, e]
  set A : Fin n → ℝ := fun i => φ (x i - y) with hA_def
  set P : Fin n → ℝ := fun i => Pm μ (x i) with hP_def
  have hP : ∀ i, 0 < P i := fun i => Pm_pos μ (x i)
  have hA : ∀ i, 0 < A i := fun i => φ_pos _
  set d : ℝ → Fin n → ℝ := fun t i => (1 - t) * P i + t * A i with hd_def
  set g : ℝ → ℝ := fun t => 1 / n * ∑ i, (A i - P i) / d t i with hg_def
  have hg : ∀ t ∈ Set.Ioc (0 : ℝ) 1, g t ≤ 0 := by
    rintro t ⟨ht0, ht1⟩
    have hd : ∀ i, 0 < d t i := fun i => by
      have := hP i
      have := hA i
      simp only [d]
      by_cases h : t = 1
      · subst h; simpa
      · have : 0 < 1 - t := by
          rcases lt_or_eq_of_le ht1 with h' | h'
          · linarith
          · exact absurd h' h
        positivity
    have := isProbabilityMeasure_mix μ e ht0.le ht1
    have hle := hmax _ this
    have key : ∀ i, t * ((A i - P i) / d t i)
        ≤ Real.log (Pm (ENNReal.ofReal (1 - t) • μ + ENNReal.ofReal t • e) (x i))
          - Real.log (P i) := fun i => by
      have h1 := hP i
      have h2 := hd i
      rw [Pm_mix μ e ht0.le ht1, hPe]
      have := Real.one_sub_inv_le_log_of_pos (show 0 < d t i / P i by positivity)
      rw [Real.log_div h2.ne' h1.ne', inv_div] at this
      have e1 : t * ((A i - P i) / d t i) = 1 - P i / d t i := by
        field_simp
        simp only [d]
        ring
      simp only [d, P, A] at this e1 ⊢
      linarith
    have htg : t * g t ≤ ellm x (ENNReal.ofReal (1 - t) • μ + ENNReal.ofReal t • e) - ellm x μ := by
      calc t * g t = 1 / n * ∑ i, t * ((A i - P i) / d t i) := by
            simp only [g, ← mul_sum]; ring
        _ ≤ 1 / n * ∑ i, (Real.log (Pm (ENNReal.ofReal (1 - t) • μ + ENNReal.ofReal t • e) (x i))
              - Real.log (P i)) :=
            mul_le_mul_of_nonneg_left (sum_le_sum fun i _ => key i) (by positivity)
        _ = _ := by simp only [ellm, sum_sub_distrib, P]; ring
    by_contra h
    push Not at h
    have := mul_pos ht0 h
    linarith
  have hlim : Tendsto g (𝓝[>] 0) (𝓝 (g 0)) := by
    refine Tendsto.mono_left ?_ nhdsWithin_le_nhds
    refine Tendsto.const_mul _ (tendsto_finsetSum _ fun i _ => ?_)
    refine Tendsto.div tendsto_const_nhds ?_ ?_
    · exact (Continuous.tendsto (by fun_prop) 0 : Tendsto (fun t => d t i) _ _)
    · simp only [d]; simpa using (hP i).ne'
  have h0 : g 0 ≤ 0 :=
    le_of_tendsto hlim (Filter.mem_of_superset (Ioc_mem_nhdsGT zero_lt_one) hg)
  have hg0 : g 0 = Dm x μ y - 1 := by
    simp only [g, d, Dm]
    have : ∀ i, (A i - P i) / ((1 - 0) * P i + 0 * A i) = A i / P i - 1 := fun i => by
      rw [sub_zero, one_mul, zero_mul, add_zero, sub_div, div_self (hP i).ne']
    simp only [this, sum_sub_distrib, sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul,
      mul_one, mul_sub]
    field_simp
    rfl
  linarith

/-- M5 (`prop:lindsay`, on the support): at an NPMLE, `D_μ = 1` `μ`-almost everywhere. -/
theorem Dm_eq_one_ae (hn : 0 < n) (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ) :
    ∀ᵐ y ∂μ, Dm x μ y = 1 := by
  have hD := necessity hn x μ hmax
  have hint : Integrable (fun y => 1 - Dm x μ y) μ := (integrable_const 1).sub (integrable_Dm x μ μ)
  have h0 : ∫ y, (1 - Dm x μ y) ∂μ = 0 := by
    rw [integral_sub (integrable_const 1) (integrable_Dm x μ μ), normalization hn x μ]
    simp
  have := (integral_eq_zero_iff_of_nonneg (fun y => sub_nonneg.2 (hD y)) hint).1 h0
  filter_upwards [this] with y hy
  simp only [Pi.zero_apply] at hy
  linarith

/-- Auxiliary (M5): `D_μ` is continuous. -/
lemma continuous_Dm (x : Fin n → E) (μ : Measure E) : Continuous (Dm x μ) := by
  unfold Dm
  have := continuous_φ (E := E)
  fun_prop

/-- M5 (`prop:lindsay`, on the support): at an NPMLE, `D_μ(y) = 1` for all `y ∈ supp μ`. -/
theorem Dm_eq_one_support (hn : 0 < n) (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ) :
    ∀ y ∈ μ.support, Dm x μ y = 1 := by
  intro y hy
  by_contra h
  have hopen : IsOpen {z | Dm x μ z ≠ 1} := isOpen_ne_fun (continuous_Dm x μ) continuous_const
  have hzero : μ {z | Dm x μ z ≠ 1} = 0 := by
    have := Dm_eq_one_ae hn x μ hmax
    rwa [ae_iff] at this
  exact Measure.subset_compl_support_of_isOpen hopen hzero h hy

/-- `prop:lindsay` (on the support, gradient clause): at an NPMLE, `∇D_μ(y) = 0` for all
`y ∈ supp μ` (each such `y` is a global maximum of `D_μ`). -/
theorem fderiv_Dm_eq_zero_support (hn : 0 < n) (x : Fin n → E) (μ : Measure E)
    [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ) :
    ∀ y ∈ μ.support, fderiv ℝ (Dm x μ) y = 0 := by
  intro y hy
  refine IsLocalMax.fderiv_eq_zero (Filter.Eventually.of_forall fun z => ?_)
  rw [Dm_eq_one_support hn x μ hmax y hy]
  exact necessity hn x μ hmax z

/-! ### M6 -/

/-- Auxiliary (M6, eq. proy): `φ(x_i - y) ≤ φ(x_i - q y)` under the variational inequality. -/
lemma φ_proj_le {x : Fin n → E} {q : E → E}
    (hvar : ∀ y i, inner ℝ (y - q y) (x i - q y) ≤ 0) (y : E) (i : Fin n) :
    φ (x i - y) ≤ φ (x i - q y) := by
  have := Npmle.exp_proj_le (K := Set.range x) (y := y) (p := q y)
    (by rintro _ ⟨j, rfl⟩; exact hvar y j) (Set.mem_range_self i)
  exact mul_le_mul_of_nonneg_left this kc_pos.le

/-- Auxiliary (M6): change of variables `P_{q#μ}(z) = ∫ φ(z - q y) dμ(y)`. -/
lemma Pm_map (μ : Measure E) {q : E → E} (hq : Measurable q) (z : E) :
    Pm (μ.map q) z = ∫ y, φ (z - q y) ∂μ :=
  integral_map hq.aemeasurable
    (continuous_φ.comp (continuous_const.sub continuous_id)).aestronglyMeasurable

/-- M6 (`prop:existe`, projection step): `P_μ(x_i) ≤ P_{q#μ}(x_i)`. -/
theorem Pm_le_map (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ] {q : E → E}
    (hq : Measurable q) (hvar : ∀ y i, inner ℝ (y - q y) (x i - q y) ≤ 0) (i : Fin n) :
    Pm μ (x i) ≤ Pm (μ.map q) (x i) := by
  rw [Pm_map μ hq]
  exact integral_mono (integrable_φ μ _) (integrable_φ_comp μ _ hq) (φ_proj_le hvar · i)

/-- M6 (`prop:existe`, projection step): `ℓ(μ) ≤ ℓ(q#μ)`. -/
theorem ellm_le_map (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ] {q : E → E}
    (hq : Measurable q) (hvar : ∀ y i, inner ℝ (y - q y) (x i - q y) ≤ 0) :
    ellm x μ ≤ ellm x (μ.map q) := by
  unfold ellm
  exact mul_le_mul_of_nonneg_left (sum_le_sum fun i _ =>
    Real.log_le_log (Pm_pos μ _) (Pm_le_map x μ hq hvar i)) (by positivity)

/-- M6: strict version of `Pm_le_map` when `μ {q y ≠ y} > 0`. -/
theorem Pm_lt_map (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ] {q : E → E}
    (hq : Measurable q) (hvar : ∀ y i, inner ℝ (y - q y) (x i - q y) ≤ 0)
    (hpos : 0 < μ {y | q y ≠ y}) (i : Fin n) :
    Pm μ (x i) < Pm (μ.map q) (x i) := by
  rw [Pm_map μ hq, Pm, ← sub_pos, ← integral_sub (integrable_φ_comp μ _ hq) (integrable_φ μ _),
    integral_pos_iff_support_of_nonneg (fun y => sub_nonneg.2 (φ_proj_le hvar y i))
      ((integrable_φ_comp μ _ hq).sub (integrable_φ μ _))]
  refine lt_of_lt_of_le hpos (measure_mono fun y hy => ?_)
  have := Npmle.exp_proj_lt (K := Set.range x) (y := y) (p := q y)
    (by rintro _ ⟨j, rfl⟩; exact hvar y j) (Set.mem_range_self i) (Ne.symm hy)
  have := mul_lt_mul_of_pos_left this (kc_pos (E := E))
  simp only [Function.mem_support, φ]
  linarith

/-- M6 (`prop:existe`, projection step): strict `ℓ(μ) < ℓ(q#μ)` when `μ {q y ≠ y} > 0`. -/
theorem ellm_lt_map (hn : 0 < n) (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ]
    {q : E → E} (hq : Measurable q) (hvar : ∀ y i, inner ℝ (y - q y) (x i - q y) ≤ 0)
    (hpos : 0 < μ {y | q y ≠ y}) : ellm x μ < ellm x (μ.map q) := by
  unfold ellm
  have : (0 : ℝ) < n := by exact_mod_cast hn
  have : (0 : ℝ) < 1 / n := by positivity
  refine mul_lt_mul_of_pos_left (sum_lt_sum_of_nonempty ⟨⟨0, hn⟩, mem_univ _⟩ fun i _ => ?_) this
  exact Real.log_lt_log (Pm_pos μ _) (Pm_lt_map x μ hq hvar hpos i)

/-- M6 (`prop:existe`, second claim, abstract form): an NPMLE gives zero mass to `{q y ≠ y}`. -/
theorem max_null_moved (hn : 0 < n) (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ)
    {q : E → E} (hq : Measurable q) (hvar : ∀ y i, inner ℝ (y - q y) (x i - q y) ≤ 0) :
    μ {y | q y ≠ y} = 0 := by
  by_contra h
  have := ellm_lt_map hn x μ hq hvar (pos_iff_ne_zero.2 h)
  linarith [hmax (μ.map q) inferInstance]

/-! ### Directional derivative (eq. dir) -/

/-- `prop:lindsay` (eq. dir): the right derivative of `t ↦ ℓ((1-t)μ + tν)` at `0` is
`∫ D_μ d(ν - μ)`; stated as a derivative within `[0,1]` at `0`. -/
theorem hasDerivWithinAt_ellm_mix (hn : 0 < n) (x : Fin n → E) (μ ν : Measure E)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ν] :
    HasDerivWithinAt (fun t : ℝ => ellm x (ENNReal.ofReal (1 - t) • μ + ENNReal.ofReal t • ν))
      ((∫ y, Dm x μ y ∂ν) - ∫ y, Dm x μ y ∂μ) (Set.Icc 0 1) 0 := by
  set P : Fin n → ℝ := fun i => Pm μ (x i)
  set Q : Fin n → ℝ := fun i => Pm ν (x i)
  have hP : ∀ i, 0 < P i := fun i => Pm_pos μ (x i)
  have hg : HasDerivAt (fun t : ℝ => 1 / n * ∑ i, Real.log (P i + t * (Q i - P i)))
      (1 / n * ∑ i, (Q i - P i) / (P i + 0 * (Q i - P i))) 0 := by
    refine HasDerivAt.const_mul _ (HasDerivAt.fun_sum fun i _ => ?_)
    have hu : HasDerivAt (fun t : ℝ => P i + t * (Q i - P i)) (Q i - P i) 0 := by
      simpa using ((hasDerivAt_id (0 : ℝ)).mul_const (Q i - P i)).const_add (P i)
    exact hu.log (by simpa using (hP i).ne')
  have hval : 1 / n * ∑ i, (Q i - P i) / (P i + 0 * (Q i - P i))
      = (∫ y, Dm x μ y ∂ν) - ∫ y, Dm x μ y ∂μ := by
    rw [normalization hn x μ, integral_Dm]
    have : ∀ i, (Q i - P i) / (P i + 0 * (Q i - P i)) = Q i / P i - 1 := fun i => by
      rw [zero_mul, add_zero, sub_div, div_self (hP i).ne']
    have hn' : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
    rw [sum_congr rfl fun i _ => this i]
    simp only [sum_sub_distrib, sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul,
      mul_one, mul_sub]
    field_simp
    rfl
  rw [← hval]
  refine hg.hasDerivWithinAt.congr (fun t ht => ?_) ?_
  · simp only [ellm, Pm_mix μ ν ht.1 ht.2]
    congr 1
    exact sum_congr rfl fun i _ => by congr 1; simp only [P, Q]; ring
  · simp only [ellm, sub_zero, ENNReal.ofReal_one, one_smul, ENNReal.ofReal_zero, zero_smul,
      add_zero, zero_mul, P]

/-! ### M7 -/

/-- M7 (`prop:existe`, compactness step): `ℓ` attains its maximum among probability measures
concentrated on a nonempty compact `K`. -/
theorem exists_max_compact (x : Fin n → E) {K : Set E} (hK : IsCompact K) (hne : K.Nonempty) :
    ∃ μ₀ : Measure E, IsProbabilityMeasure μ₀ ∧ μ₀ Kᶜ = 0 ∧
      ∀ ν : Measure E, IsProbabilityMeasure ν → ν Kᶜ = 0 → ellm x ν ≤ ellm x μ₀ := by
  have hKm : MeasurableSet K := hK.isClosed.measurableSet
  have : CompactSpace K := isCompact_iff_compactSpace.1 hK
  obtain ⟨k₀, hk₀⟩ := hne
  let F : ProbabilityMeasure K → ℝ := fun ν => ellm x ((ν : Measure K).map Subtype.val)
  have hPm : ∀ (ν : ProbabilityMeasure K) (z : E),
      Pm ((ν : Measure K).map Subtype.val) z = ∫ s, φ (z - (s : E)) ∂(ν : Measure K) :=
    fun ν z => integral_map measurable_subtypeVal.aemeasurable
      (continuous_φ.comp (continuous_const.sub continuous_id)).aestronglyMeasurable
  have hcont : Continuous F := by
    change Continuous fun ν : ProbabilityMeasure K =>
      1 / (n : ℝ) * ∑ i, Real.log (Pm ((ν : Measure K).map Subtype.val) (x i))
    have h1 : ∀ i, Continuous fun ν : ProbabilityMeasure K =>
        Pm ((ν : Measure K).map Subtype.val) (x i) := fun i => by
      simp only [hPm]
      have hc : Continuous fun s : K => φ (x i - (s : E)) := by
        have := continuous_φ (E := E); fun_prop
      exact ProbabilityMeasure.continuous_integral_boundedContinuousFunction
        (BoundedContinuousFunction.mkOfCompact ⟨_, hc⟩)
    have h2 : ∀ i, Continuous fun ν : ProbabilityMeasure K =>
        Real.log (Pm ((ν : Measure K).map Subtype.val) (x i)) := fun i =>
      (h1 i).log fun ν => (Pm_pos _ _).ne'
    have h3 : Continuous fun ν : ProbabilityMeasure K =>
        ∑ i, Real.log (Pm ((ν : Measure K).map Subtype.val) (x i)) :=
      continuous_finsetSum _ fun i _ => h2 i
    exact continuous_const.mul h3
  obtain ⟨ν₀, -, hν₀⟩ := isCompact_univ.exists_isMaxOn
    ⟨⟨Measure.dirac ⟨k₀, hk₀⟩, inferInstance⟩, Set.mem_univ _⟩ hcont.continuousOn
  refine ⟨(ν₀ : Measure K).map Subtype.val, inferInstance, ?_, fun ν _ hν => ?_⟩
  · rw [Measure.map_apply measurable_subtypeVal hKm.compl]
    convert measure_empty (μ := (ν₀ : Measure K))
    ext s; simp
  · have hν' : IsProbabilityMeasure (ν.comap (Subtype.val : K → E)) := by
      constructor
      rw [comap_subtypeVal_apply hKm, Set.image_univ, Subtype.range_coe]
      exact (prob_compl_eq_zero_iff hKm).1 hν
    have hmc : (ν.comap (Subtype.val : K → E)).map Subtype.val = ν := by
      rw [map_comap_subtypeVal hKm]
      exact Measure.restrict_eq_self_of_ae_mem (mem_ae_iff.2 hν)
    have : F (⟨ν.comap (Subtype.val : K → E), hν'⟩ : ProbabilityMeasure K) ≤ F ν₀ :=
      hν₀ (Set.mem_univ _)
    simpa only [F, ProbabilityMeasure.coe_mk, hmc] using this

/-! ### M8 -/

/-- M8: the metric projection onto a nonempty complete convex set exists, is continuous
(1-Lipschitz), lands in `K`, fixes exactly `K`, and satisfies the variational inequality. -/
theorem exists_proj {K : Set E} (hne : K.Nonempty) (hc : IsComplete K) (hconv : Convex ℝ K) :
    ∃ q : E → E, Continuous q ∧ (∀ y, q y ∈ K) ∧ (∀ y, q y = y ↔ y ∈ K) ∧
      ∀ y, ∀ z ∈ K, inner ℝ (y - q y) (z - q y) ≤ 0 := by
  choose q hqK hq using exists_norm_eq_iInf_of_complete_convex hne hc hconv
  have hvar : ∀ y, ∀ z ∈ K, inner ℝ (y - q y) (z - q y) ≤ 0 := fun y =>
    (norm_eq_iInf_iff_real_inner_le_zero hconv (hqK y)).1 (hq y)
  refine ⟨q, ?_, hqK, fun y => ⟨fun h => h ▸ hqK y, fun hy => ?_⟩, hvar⟩
  · refine (LipschitzWith.of_dist_le_mul (K := 1) fun a b => ?_).continuous
    simp only [NNReal.coe_one, one_mul, dist_eq_norm]
    have h1 := hvar a (q b) (hqK b)
    have h2 := hvar b (q a) (hqK a)
    have key : ‖q a - q b‖ ^ 2 ≤ inner ℝ (a - b) (q a - q b) := by
      rw [← real_inner_self_eq_norm_sq]
      simp only [inner_sub_left, inner_sub_right] at h1 h2 ⊢
      linarith [real_inner_comm (q a) (q b), real_inner_comm a (q b), real_inner_comm b (q a),
        real_inner_comm a (q a), real_inner_comm b (q b)]
    have := real_inner_le_norm (a - b) (q a - q b)
    nlinarith [norm_nonneg (q a - q b), norm_nonneg (a - b)]
  · have := hvar y y hy
    exact (sub_eq_zero.1 (real_inner_self_nonpos.1 this)).symm

/-- M8 (`prop:existe`, existence): there is an NPMLE, i.e. a probability measure maximizing `ℓ`
over all probability measures on `E`. -/
theorem npmle_exists (hn : 0 < n) (x : Fin n → E) :
    ∃ μ : Measure E, IsProbabilityMeasure μ ∧
      ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ := by
  set K := convexHull ℝ (Set.range x)
  have hKc : IsCompact K := (Set.finite_range x).isCompact_convexHull (𝕜 := ℝ)
  have hne : K.Nonempty := ⟨x ⟨0, hn⟩, subset_convexHull ℝ _ (Set.mem_range_self _)⟩
  obtain ⟨q, hqc, hqK, -, hvar⟩ := exists_proj hne hKc.isComplete (convex_convexHull ℝ _)
  obtain ⟨μ₀, hμ₀, -, hmax⟩ := exists_max_compact x hKc hne
  refine ⟨μ₀, hμ₀, fun ν _ => ?_⟩
  have hv : ∀ y i, inner ℝ (y - q y) (x i - q y) ≤ 0 := fun y i =>
    hvar y _ (subset_convexHull ℝ _ (Set.mem_range_self i))
  have hnull : (ν.map q) Kᶜ = 0 := by
    rw [Measure.map_apply hqc.measurable hKc.isClosed.measurableSet.compl]
    convert measure_empty (μ := ν)
    ext y; simp [hqK y]
  exact (ellm_le_map x ν hqc.measurable hv).trans (hmax _ inferInstance hnull)

/-- M8 (`prop:existe`, support): every NPMLE gives zero mass to the complement of
`K = conv{x_i}`, equivalently its support is contained in `K`. -/
theorem npmle_support (hn : 0 < n) (x : Fin n → E) (μ : Measure E) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ) :
    μ (convexHull ℝ (Set.range x))ᶜ = 0 ∧ μ.support ⊆ convexHull ℝ (Set.range x) := by
  set K := convexHull ℝ (Set.range x)
  have hKc : IsCompact K := (Set.finite_range x).isCompact_convexHull (𝕜 := ℝ)
  have hne : K.Nonempty := ⟨x ⟨0, hn⟩, subset_convexHull ℝ _ (Set.mem_range_self _)⟩
  obtain ⟨q, hqc, -, hfix, hvar⟩ := exists_proj hne hKc.isComplete (convex_convexHull ℝ _)
  have hv : ∀ y i, inner ℝ (y - q y) (x i - q y) ≤ 0 := fun y i =>
    hvar y _ (subset_convexHull ℝ _ (Set.mem_range_self i))
  have h0 := max_null_moved hn x μ hmax hqc.measurable hv
  have hset : {y | q y ≠ y} = Kᶜ := by ext y; simp [hfix y]
  rw [hset] at h0
  exact ⟨h0, Measure.support_subset_of_isClosed hKc.isClosed (mem_ae_iff.2 h0)⟩

end Npmle.Meas

end
