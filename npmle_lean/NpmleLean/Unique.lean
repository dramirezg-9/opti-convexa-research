import NpmleLean.Measure
import NpmleLean.Close

/-!
# Uniqueness of the NPMLE in dimension one (`lema:ceros`, `prop:unica`)

* U2 (`lema:ceros`, coefficients of degree `≤ 1`, distinct zeros): a nonzero function
  `y ↦ ∑_l (α_l + β_l y) e^{ξ_l y}` with distinct exponents has fewer distinct real zeros than
  its degree budget `∑_l (deg(α_l + β_l y) + 1)` (zero polynomials count `0`), so at most `2N - 1`.
* U1 (`prop:atomosn`, first sentence, any dimension): all NPMLEs have the same fitted values.
* U3 (`prop:unica`, atoms): `{D = 1}` and the support of an NPMLE on `ℝ` are finite, with at most
  `n'` points, `n'` the number of distinct data.
* U4 (`prop:unica`, uniqueness): two NPMLEs on `ℝ` are equal.
-/

open Finset Filter Topology MeasureTheory

noncomputable section

set_option linter.unusedSectionVars false

namespace Npmle

/-! ### U2: zero counting -/

section Zeros

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- `y ↦ ∑_l (α_l + β_l y) e^{ξ_l y}`. -/
def lexp (ξ α β : ι → ℝ) (y : ℝ) : ℝ := ∑ l, (α l + β l * y) * Real.exp (ξ l * y)

/-- `deg(a + b y) + 1`, and `0` for the zero polynomial. -/
def wt (a b : ℝ) : ℕ := if b ≠ 0 then 2 else if a ≠ 0 then 1 else 0

/-- Degree budget `∑_l wt(α_l, β_l)` (the `∑_j d_j` of `lema:ceros` with `d_j` minimal). -/
def budget (α β : ι → ℝ) : ℕ := ∑ l, wt (α l) (β l)

lemma wt_le_two (a b : ℝ) : wt a b ≤ 2 := by unfold wt; split_ifs <;> omega

lemma one_le_wt {a b : ℝ} (h : a ≠ 0 ∨ b ≠ 0) : 1 ≤ wt a b := by
  unfold wt; split_ifs <;> simp_all

lemma wt_le_budget (α β : ι → ℝ) (l : ι) : wt (α l) (β l) ≤ budget α β :=
  single_le_sum (f := fun l => wt (α l) (β l)) (fun _ _ => Nat.zero_le _) (mem_univ l)

lemma budget_le_two_mul (α β : ι → ℝ) : budget α β ≤ 2 * Fintype.card ι := by
  calc budget α β ≤ ∑ _l : ι, 2 := sum_le_sum fun l _ => wt_le_two _ _
    _ = 2 * Fintype.card ι := by rw [sum_const, card_univ, smul_eq_mul, mul_comm]

lemma hasDerivAt_lexp (ξ α β : ι → ℝ) (y : ℝ) :
    HasDerivAt (lexp ξ α β) (lexp ξ (fun l => β l + α l * ξ l) (fun l => β l * ξ l) y) y := by
  unfold lexp
  refine (HasDerivAt.fun_sum fun l (_ : l ∈ univ) =>
    ((((hasDerivAt_id' (x := y)).const_mul (β l)).const_add (α l)).fun_mul
      (((hasDerivAt_id' (x := y)).const_mul (ξ l)).exp))).congr_deriv ?_
  exact sum_congr rfl fun l _ => by ring

lemma lexp_shift (ξ α β : ι → ℝ) (s y : ℝ) :
    lexp (fun l => ξ l - s) α β y = Real.exp (-(s * y)) * lexp ξ α β y := by
  unfold lexp
  rw [mul_sum]
  refine sum_congr rfl fun l _ => ?_
  rw [mul_left_comm, ← Real.exp_add]
  congr 2; ring

/-- Rolle between consecutive points: if `f` takes the same value at `k + 1` increasing points,
`f'` vanishes at `k` increasing points interlaced with them. -/
lemma rolle_fin {f f' : ℝ → ℝ} (hf : ∀ y, HasDerivAt f (f' y) y) {k : ℕ}
    (z : Fin (k + 1) → ℝ) (hz : StrictMono z) {c : ℝ} (h : ∀ j, f (z j) = c) :
    ∃ w : Fin k → ℝ, StrictMono w ∧ (∀ j, w j ∈ Set.Ioo (z j.castSucc) (z j.succ)) ∧
      ∀ j, f' (w j) = 0 := by
  have hcont : Continuous f := continuous_iff_continuousAt.2 fun y => (hf y).continuousAt
  have hR : ∀ j : Fin k, ∃ w ∈ Set.Ioo (z j.castSucc) (z j.succ), f' w = 0 := fun j =>
    exists_hasDerivAt_eq_zero (hz Fin.castSucc_lt_succ) hcont.continuousOn
      (by rw [h, h]) (fun t _ => hf t)
  choose w hw hw0 using hR
  exact ⟨w, fun j j' hjj' => (hw j).2.trans
    ((hz.monotone (Fin.succ_le_castSucc_iff.2 hjj')).trans_lt (hw j').1), hw, hw0⟩

/-- Rolle induction on the budget (proof of `lema:ceros`, distinct zeros). -/
lemma lexp_aux (b : ℕ) : ∀ (ξ α β : ι → ℝ), Function.Injective ξ → budget α β ≤ b →
    (∃ l, α l ≠ 0 ∨ β l ≠ 0) → ∀ (M : ℕ) (z : Fin M → ℝ), StrictMono z →
    (∀ j, lexp ξ α β (z j) = 0) → M < budget α β := by
  induction b with
  | zero =>
    intro ξ α β _ hb ⟨l, hl⟩
    have := (one_le_wt hl).trans (wt_le_budget α β l)
    omega
  | succ b ih =>
    intro ξ α β hξ hb ⟨l₀, hl₀⟩ M z hz h0
    have hpos : 1 ≤ budget α β := (one_le_wt hl₀).trans (wt_le_budget α β l₀)
    have hne : ∀ l, l ≠ l₀ → ξ l - ξ l₀ ≠ 0 := fun l hl => sub_ne_zero.2 fun h => hl (hξ h)
    have hξ' : Function.Injective (fun l => ξ l - ξ l₀) := fun a a' h => hξ (sub_left_inj.1 h)
    have hb' : budget (fun l => β l + α l * (ξ l - ξ l₀)) (fun l => β l * (ξ l - ξ l₀)) + 1
        ≤ budget α β := by
      unfold budget
      rw [← add_sum_erase _ _ (mem_univ l₀), ← add_sum_erase _ _ (mem_univ l₀)]
      have h1 : wt (β l₀ + α l₀ * (ξ l₀ - ξ l₀)) (β l₀ * (ξ l₀ - ξ l₀)) + 1
          ≤ wt (α l₀) (β l₀) := by
        simp only [sub_self, mul_zero, add_zero]
        unfold wt; split_ifs <;> simp_all
      have h2 : ∑ l ∈ univ.erase l₀, wt (β l + α l * (ξ l - ξ l₀)) (β l * (ξ l - ξ l₀))
          ≤ ∑ l ∈ univ.erase l₀, wt (α l) (β l) :=
        sum_le_sum fun l hl => by
          have := hne l (ne_of_mem_erase hl)
          unfold wt; split_ifs <;> simp_all
      dsimp only
      omega
    have hG : ∀ j, lexp (fun l => ξ l - ξ l₀) α β (z j) = 0 := fun j => by
      rw [lexp_shift, h0, mul_zero]
    by_cases hall : ∃ l, β l + α l * (ξ l - ξ l₀) ≠ 0 ∨ β l * (ξ l - ξ l₀) ≠ 0
    · cases M with
      | zero => omega
      | succ k =>
        obtain ⟨w, hw, -, hw0⟩ := rolle_fin (hasDerivAt_lexp _ α β) z hz hG
        have := ih _ _ _ hξ' (by omega) hall k w hw hw0
        omega
    · push Not at hall
      have hβ0 : β l₀ = 0 := by simpa using (hall l₀).1
      have hα0 : α l₀ ≠ 0 := by tauto
      have hother : ∀ l, l ≠ l₀ → α l = 0 ∧ β l = 0 := fun l hl => by
        have hb0 : β l = 0 := (mul_eq_zero.1 (hall l).2).resolve_right (hne l hl)
        have h1 := (hall l).1
        rw [hb0, zero_add] at h1
        exact ⟨(mul_eq_zero.1 h1).resolve_right (hne l hl), hb0⟩
      cases M with
      | zero => omega
      | succ k =>
        exfalso
        have h := h0 0
        unfold lexp at h
        rw [sum_eq_single l₀ (fun l _ hl => by rw [(hother l hl).1, (hother l hl).2]; ring)
          (by simp), hβ0, zero_mul, add_zero] at h
        exact hα0 ((mul_eq_zero.1 h).resolve_right (Real.exp_pos _).ne')

/-- U2 (`lema:ceros`, coefficients of degree `≤ 1`, distinct zeros, budget form): any finite set
of real zeros of a nonzero `∑_l (α_l + β_l y) e^{ξ_l y}` with distinct `ξ_l` has fewer elements
than the budget `∑_l (deg(α_l + β_l y) + 1)`. -/
theorem lexp_card_lt (ξ α β : ι → ℝ) (hξ : Function.Injective ξ)
    (hne : ∃ l, α l ≠ 0 ∨ β l ≠ 0) (S : Finset ℝ) (hS : ∀ y ∈ S, lexp ξ α β y = 0) :
    S.card < budget α β :=
  lexp_aux _ ξ α β hξ le_rfl hne S.card _ (S.orderEmbOfFin rfl).strictMono
    fun j => hS _ (S.orderEmbOfFin_mem rfl j)

/-- U2 (`lema:ceros` with `deg q_j < d_j`, `q_j` of degree `≤ 1`, distinct zeros): if
`1 ≤ d_l` and `d_l ≥ 2` whenever `β_l ≠ 0`, a nonzero `∑_l (α_l + β_l y) e^{ξ_l y}` with distinct
exponents has at most `∑_l d_l - 1` distinct real zeros. -/
theorem lexp_card_le_sum (ξ α β : ι → ℝ) (hξ : Function.Injective ξ)
    (hne : ∃ l, α l ≠ 0 ∨ β l ≠ 0) (d : ι → ℕ) (hd1 : ∀ l, 1 ≤ d l)
    (hd2 : ∀ l, β l ≠ 0 → 2 ≤ d l) (S : Finset ℝ) (hS : ∀ y ∈ S, lexp ξ α β y = 0) :
    S.card ≤ ∑ l, d l - 1 := by
  have h := lexp_card_lt ξ α β hξ hne S hS
  have : budget α β ≤ ∑ l, d l := sum_le_sum fun l _ => by
    have := hd1 l; have := hd2 l
    unfold wt; split_ifs <;> simp_all
  omega

end Zeros

lemma exists_ne_of_or {N : ℕ} {α β : Fin N → ℝ} (hne : α ≠ 0 ∨ β ≠ 0) :
    ∃ l, α l ≠ 0 ∨ β l ≠ 0 := by
  rcases hne with h | h
  · obtain ⟨l, hl⟩ := Function.ne_iff.1 h; exact ⟨l, Or.inl hl⟩
  · obtain ⟨l, hl⟩ := Function.ne_iff.1 h; exact ⟨l, Or.inr hl⟩

/-- U2 (form used for `prop:unica`): for distinct real exponents `ξ_1, …, ξ_N` and coefficients
`(α, β) ≠ 0`, `y ↦ ∑_l (α_l + β_l y) e^{ξ_l y}` has at most `2N - 1` distinct real zeros. -/
theorem lin_exp_zeros {N : ℕ} (ξ α β : Fin N → ℝ) (hξ : Function.Injective ξ)
    (hne : α ≠ 0 ∨ β ≠ 0) (S : Finset ℝ)
    (hS : ∀ y ∈ S, ∑ l, (α l + β l * y) * Real.exp (ξ l * y) = 0) : S.card ≤ 2 * N - 1 := by
  have h1 := lexp_card_lt ξ α β hξ (exists_ne_of_or hne) S hS
  have h2 := budget_le_two_mul α β
  rw [Fintype.card_fin] at h2
  omega

/-- U2 (contrapositive): vanishing on `2N` distinct points forces `α = β = 0`. -/
theorem lin_exp_eq_zero {N : ℕ} (ξ α β : Fin N → ℝ) (hξ : Function.Injective ξ) (S : Finset ℝ)
    (hcard : 2 * N ≤ S.card) (hS : ∀ y ∈ S, ∑ l, (α l + β l * y) * Real.exp (ξ l * y) = 0) :
    α = 0 ∧ β = 0 := by
  by_contra h
  have h1 := lexp_card_lt ξ α β hξ (exists_ne_of_or (by tauto)) S hS
  have h2 := budget_le_two_mul α β
  rw [Fintype.card_fin] at h2
  omega

/-! ### U1: fitted values (any dimension) -/

namespace Meas

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E] {n : ℕ}

/-- U1 (`prop:atomosn`, first sentence): two NPMLEs have the same fitted values `P(x_i)`. -/
theorem Pm_npmle_eq (hn : 0 < n) (x : Fin n → E) (μ ν : Measure E) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ν]
    (hμ : ∀ ρ : Measure E, IsProbabilityMeasure ρ → ellm x ρ ≤ ellm x μ)
    (hν : ∀ ρ : Measure E, IsProbabilityMeasure ρ → ellm x ρ ≤ ellm x ν) :
    ∀ i, Pm μ (x i) = Pm ν (x i) := by
  by_contra hne
  push Not at hne
  obtain ⟨i₀, hi₀⟩ := hne
  have hρ := isProbabilityMeasure_mix μ ν (t := 1 / 2) (by norm_num) (by norm_num)
  have hmix := Pm_mix μ ν (t := 1 / 2) (by norm_num) (by norm_num)
  have hlt : ∑ i, ((1 - 1 / 2) * Real.log (Pm μ (x i)) + 1 / 2 * Real.log (Pm ν (x i)))
      < ∑ i, Real.log (Pm (ENNReal.ofReal (1 - 1 / 2) • μ + ENNReal.ofReal (1 / 2) • ν) (x i)) := by
    refine sum_lt_sum (fun i _ => ?_) ⟨i₀, mem_univ _, ?_⟩
    · rw [hmix]
      exact strictConcaveOn_log_Ioi.concaveOn.2 (Pm_pos μ (x i)) (Pm_pos ν (x i))
        (by norm_num) (by norm_num) (by norm_num)
    · rw [hmix]
      exact strictConcaveOn_log_Ioi.2 (Pm_pos μ (x i₀)) (Pm_pos ν (x i₀)) hi₀
        (by norm_num) (by norm_num) (by norm_num)
  have h := mul_lt_mul_of_pos_left hlt (show (0 : ℝ) < 1 / n by positivity)
  have hcomb : (1 - 1 / 2) * ellm x μ + 1 / 2 * ellm x ν
      < ellm x (ENNReal.ofReal (1 - 1 / 2) • μ + ENNReal.ofReal (1 / 2) • ν) := by
    calc (1 - 1 / 2) * ellm x μ + 1 / 2 * ellm x ν
        = 1 / n * ∑ i, ((1 - 1 / 2) * Real.log (Pm μ (x i)) + 1 / 2 * Real.log (Pm ν (x i))) := by
          simp only [ellm, sum_add_distrib, ← mul_sum]; ring
      _ < _ := h
  linarith [hμ _ hρ, hμ ν inferInstance, hν μ inferInstance]

/-- U1: consequently two NPMLEs have the same `D`. -/
theorem Dm_npmle_eq (hn : 0 < n) (x : Fin n → E) (μ ν : Measure E) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ν]
    (hμ : ∀ ρ : Measure E, IsProbabilityMeasure ρ → ellm x ρ ≤ ellm x μ)
    (hν : ∀ ρ : Measure E, IsProbabilityMeasure ρ → ellm x ρ ≤ ellm x ν) :
    Dm x μ = Dm x ν := by
  funext y
  simp only [Dm, Pm_npmle_eq hn x μ ν hμ hν]

end Meas

/-! ### U3: the set `{D = 1}` and the support are finite with at most `n'` points (`d = 1`) -/

namespace Meas

variable {n : ℕ}

lemma φ_real (u : ℝ) : φ u = kc ℝ * Real.exp (-u ^ 2 / 2) := by
  simp only [φ, Real.norm_eq_abs, sq_abs]

lemma hasDerivAt_φ_sub (a y : ℝ) :
    HasDerivAt (fun y => φ (a - y)) ((a - y) * φ (a - y)) y := by
  simp only [φ_real]
  refine ((((hasDerivAt_id' (x := y)).const_sub a).fun_pow 2).fun_neg.div_const 2
    |>.exp.const_mul (kc ℝ)).congr_deriv ?_
  simp; ring

/-- `D'_μ(y) = (1/n) ∑_i (x_i - y) φ(x_i - y) / P_μ(x_i)` on `ℝ`. -/
def Dm1R (x : Fin n → ℝ) (μ : Measure ℝ) (y : ℝ) : ℝ :=
  (1 / n) * ∑ i, (x i - y) * φ (x i - y) / Pm μ (x i)

lemma hasDerivAt_DmR (x : Fin n → ℝ) (μ : Measure ℝ) (y : ℝ) :
    HasDerivAt (Dm x μ) (Dm1R x μ y) y :=
  (HasDerivAt.fun_sum fun i (_ : i ∈ univ) =>
    (hasDerivAt_φ_sub (x i) y).div_const (Pm μ (x i))).const_mul _

/-- Grouped weight `c_ξ = ∑_{x_i = ξ} e^{-x_i²/2} / P_μ(x_i)` of a data value `ξ`. -/
def cw (x : Fin n → ℝ) (μ : Measure ℝ) (v : ℝ) : ℝ :=
  ∑ i ∈ univ.filter (fun i => x i = v), Real.exp (-x i ^ 2 / 2) / Pm μ (x i)

/-- `D'(y) = (k/n) e^{-y²/2} ∑_{ξ distinct datum} c_ξ (ξ - y) e^{ξ y}`. -/
lemma Dm1R_eq (x : Fin n → ℝ) (μ : Measure ℝ) (y : ℝ) :
    Dm1R x μ y = kc ℝ / n * Real.exp (-y ^ 2 / 2) *
      lexp (fun v : univ.image x => (v : ℝ)) (fun v => cw x μ v * v) (fun v => -cw x μ v) y := by
  have h1 : ∀ i, (x i - y) * φ (x i - y) / Pm μ (x i)
      = kc ℝ * Real.exp (-y ^ 2 / 2) *
        (Real.exp (-x i ^ 2 / 2) / Pm μ (x i) * (x i - y) * Real.exp (x i * y)) := fun i => by
    rw [φ_real]
    have : Real.exp (-(x i - y) ^ 2 / 2)
        = Real.exp (-y ^ 2 / 2) * Real.exp (-x i ^ 2 / 2) * Real.exp (x i * y) := by
      rw [← Real.exp_add, ← Real.exp_add]; congr 1; ring
    rw [this]; ring
  have h2 : ∑ i, Real.exp (-x i ^ 2 / 2) / Pm μ (x i) * (x i - y) * Real.exp (x i * y)
      = lexp (fun v : univ.image x => (v : ℝ)) (fun v => cw x μ v * v) (fun v => -cw x μ v) y := by
    rw [← sum_fiberwise_of_maps_to (t := univ.image x) (g := x)
      (fun i _ => mem_image_of_mem x (mem_univ i))]
    unfold lexp
    rw [← sum_coe_sort (univ.image x)]
    refine sum_congr rfl fun v _ => ?_
    rw [show ∀ c : ℝ, (c * v + -c * y) * Real.exp (v * y) = c * ((v - y) * Real.exp (v * y))
      from fun c => by ring]
    unfold cw
    rw [sum_mul]
    refine sum_congr rfl fun i hi => ?_
    rw [(mem_filter.1 hi).2]; ring
  unfold Dm1R
  simp only [h1, ← mul_sum, h2]
  ring

lemma cw_pos (x : Fin n → ℝ) (μ : Measure ℝ) [IsProbabilityMeasure μ] {v : ℝ}
    (hv : v ∈ univ.image x) : 0 < cw x μ v := by
  obtain ⟨i, -, hi⟩ := mem_image.1 hv
  exact sum_pos (fun j _ => div_pos (Real.exp_pos _) (Pm_pos μ _)) ⟨i, mem_filter.2 ⟨mem_univ _, hi⟩⟩

/-- Zeros of `D'` are zeros of the grouped exponential polynomial. -/
lemma lexp_zero_of_Dm1R (hn : 0 < n) (x : Fin n → ℝ) (μ : Measure ℝ) {y : ℝ}
    (h : Dm1R x μ y = 0) :
    lexp (fun v : univ.image x => (v : ℝ)) (fun v => cw x μ v * v) (fun v => -cw x μ v) y = 0 := by
  rw [Dm1R_eq] at h
  have : 0 < kc ℝ / n * Real.exp (-y ^ 2 / 2) := by
    have := kc_pos (E := ℝ)
    have : (0 : ℝ) < n := by exact_mod_cast hn
    positivity
  exact (mul_eq_zero.1 h).resolve_left this.ne'

/-- Any finite set of zeros of `D'_μ` has fewer than `2 n'` points. -/
lemma card_zeros_Dm1R (hn : 0 < n) (x : Fin n → ℝ) (μ : Measure ℝ) [IsProbabilityMeasure μ]
    (S : Finset ℝ) (hS : ∀ y ∈ S, Dm1R x μ y = 0) : S.card < 2 * (univ.image x).card := by
  have hv : x ⟨0, hn⟩ ∈ univ.image x := mem_image_of_mem x (mem_univ _)
  have h1 := lexp_card_lt (fun v : univ.image x => (v : ℝ)) (fun v => cw x μ v * v)
    (fun v => -cw x μ v) Subtype.val_injective
    ⟨⟨_, hv⟩, Or.inr (neg_ne_zero.2 (cw_pos x μ hv).ne')⟩ S
    fun y hy => lexp_zero_of_Dm1R hn x μ (hS y hy)
  have h2 := budget_le_two_mul (fun v : univ.image x => cw x μ v * v) (fun v => -cw x μ v)
  rw [Fintype.card_coe] at h2
  omega

/-- U3 (`prop:unica`, atoms, on the set `{D_μ = 1}`): for an NPMLE `μ` on `ℝ`, the set
`{y | D_μ(y) = 1}` is finite and has at most `n'` points, `n'` the number of distinct data. -/
theorem Dm_eq_one_finite (hn : 0 < n) (x : Fin n → ℝ) (μ : Measure ℝ) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure ℝ, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ) :
    {y | Dm x μ y = 1}.Finite ∧ {y | Dm x μ y = 1}.ncard ≤ (univ.image x).card := by
  have hz : ∀ y, Dm x μ y = 1 → Dm1R x μ y = 0 := fun y hy =>
    IsLocalMax.hasDerivAt_eq_zero (Eventually.of_forall fun z => by
      rw [hy]; exact necessity hn x μ hmax z) (hasDerivAt_DmR x μ y)
  have hfin : {y | Dm x μ y = 1}.Finite := by
    by_contra hinf
    obtain ⟨t, ht, htc⟩ := Set.Infinite.exists_subset_card_eq hinf (2 * (univ.image x).card)
    have := card_zeros_Dm1R hn x μ t fun y hy => hz y (ht hy)
    omega
  refine ⟨hfin, ?_⟩
  rw [Set.ncard_eq_toFinset_card _ hfin]
  set Zf := hfin.toFinset with hZf
  have hmem : ∀ y, y ∈ Zf ↔ Dm x μ y = 1 := fun y => by simp [Zf]
  cases hk : Zf.card with
  | zero => exact Nat.zero_le _
  | succ k =>
    set z := Zf.orderEmbOfFin hk
    have hzm : StrictMono z := z.strictMono
    obtain ⟨w, hw, hwz, hw0⟩ := rolle_fin (hasDerivAt_DmR x μ) z hzm (c := 1)
      fun j => (hmem _).1 (Zf.orderEmbOfFin_mem hk j)
    have hdisj : Disjoint (univ.image z) (univ.image w) := by
      refine disjoint_left.2 fun a ha ha' => ?_
      obtain ⟨i, -, rfl⟩ := mem_image.1 ha
      obtain ⟨j, -, hj⟩ := mem_image.1 ha'
      have hwj := hwz j
      rw [hj] at hwj
      rcases le_or_gt i j.castSucc with hij | hij
      · exact absurd (hzm.monotone hij) (not_le.2 hwj.1)
      · exact absurd (hzm.monotone (Fin.castSucc_lt_iff_succ_le.1 hij)) (not_le.2 hwj.2)
    have hcard : (univ.image z ∪ univ.image w).card = 2 * k + 1 := by
      rw [card_union_of_disjoint hdisj, card_image_of_injective _ hzm.injective,
        card_image_of_injective _ hw.injective, card_univ, card_univ, Fintype.card_fin,
        Fintype.card_fin]
      ring
    have := card_zeros_Dm1R hn x μ (univ.image z ∪ univ.image w) fun y hy => by
      rcases mem_union.1 hy with h | h
      · obtain ⟨j, -, rfl⟩ := mem_image.1 h
        exact hz _ ((hmem _).1 (Zf.orderEmbOfFin_mem hk j))
      · obtain ⟨j, -, rfl⟩ := mem_image.1 h
        exact hw0 j
    omega

/-- U3 (`prop:unica`, "at most `n'` atoms"): the support of an NPMLE `μ` on `ℝ` is finite, has at
most `n'` points (`n'` = number of distinct data), and is contained in `{D_μ = 1}`. -/
theorem npmle_support_finite (hn : 0 < n) (x : Fin n → ℝ) (μ : Measure ℝ)
    [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure ℝ, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ) :
    μ.support.Finite ∧ μ.support.ncard ≤ (univ.image x).card ∧
      μ.support ⊆ {y | Dm x μ y = 1} := by
  obtain ⟨hfin, hcard⟩ := Dm_eq_one_finite hn x μ hmax
  have hsub : μ.support ⊆ {y | Dm x μ y = 1} := fun y hy => Dm_eq_one_support hn x μ hmax y hy
  exact ⟨hfin.subset hsub, (Set.ncard_le_ncard hsub hfin).trans hcard, hsub⟩

/-- U3 (`prop:unica`, atoms, explicit form): an NPMLE on `ℝ` is a finite mixture of Diracs at the
points of its support, a finite set with at most `n'` points. -/
theorem npmle_eq_sum_dirac (hn : 0 < n) (x : Fin n → ℝ) (μ : Measure ℝ) [IsProbabilityMeasure μ]
    (hmax : ∀ ν : Measure ℝ, IsProbabilityMeasure ν → ellm x ν ≤ ellm x μ) :
    ∃ Z : Finset ℝ, (Z : Set ℝ) = μ.support ∧ Z.card ≤ (univ.image x).card ∧
      μ = ∑ z ∈ Z, μ {z} • Measure.dirac z := by
  classical
  obtain ⟨hfin, hcard, -⟩ := npmle_support_finite hn x μ hmax
  refine ⟨hfin.toFinset, hfin.coe_toFinset, by rwa [← Set.ncard_eq_toFinset_card _ hfin], ?_⟩
  ext s hs
  rw [← measure_inter_conull (s := s) (t := ↑hfin.toFinset)
    (by rw [hfin.coe_toFinset]; exact Measure.measure_compl_support)]
  have hs' : s ∩ ↑hfin.toFinset = ↑(hfin.toFinset.filter (· ∈ s)) := by ext y; simp [and_comm]
  rw [hs', ← sum_measure_singleton, _root_.sum_apply, sum_filter]
  refine sum_congr rfl fun z _ => ?_
  rw [_root_.smul_apply, Measure.dirac_apply' _ hs, smul_eq_mul]
  by_cases hz : z ∈ s <;> simp [hz]

/-! ### U4: uniqueness -/

/-- A probability measure carried by a finite set `Z` has `P_ρ(a) = ∑_{z ∈ Z} ρ{z} φ(a - z)`. -/
lemma Pm_finset (ρ : Measure ℝ) [IsProbabilityMeasure ρ] (Z : Finset ℝ) (hZ : ρ (↑Z)ᶜ = 0)
    (a : ℝ) : Pm ρ a = ∑ z ∈ Z, ρ.real {z} * φ (a - z) := by
  have h := setIntegral_finset (μ := ρ) (f := fun y => φ (a - y)) Z
    (integrable_φ ρ a).integrableOn
  rw [Measure.restrict_eq_self_of_ae_mem (mem_ae_iff.2 hZ)] at h
  simpa [Pm] using h

/-- U4 (`prop:unica`, uniqueness): two NPMLEs on `ℝ` are equal. -/
theorem npmle_unique (hn : 0 < n) (x : Fin n → ℝ) (μ ν : Measure ℝ) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ν]
    (hμ : ∀ ρ : Measure ℝ, IsProbabilityMeasure ρ → ellm x ρ ≤ ellm x μ)
    (hν : ∀ ρ : Measure ℝ, IsProbabilityMeasure ρ → ellm x ρ ≤ ellm x ν) : μ = ν := by
  classical
  have hP := Pm_npmle_eq hn x μ ν hμ hν
  have hD := Dm_npmle_eq hn x μ ν hμ hν
  obtain ⟨hfin, hcard⟩ := Dm_eq_one_finite hn x μ hμ
  set Zf := hfin.toFinset with hZf
  have hZc : ((↑Zf : Set ℝ))ᶜ = {y | ¬ Dm x μ y = 1} := by ext y; simp [Zf]
  have hμZ : μ (↑Zf)ᶜ = 0 := by
    rw [hZc]; exact ae_iff.1 (Dm_eq_one_ae hn x μ hμ)
  have hνZ : ν (↑Zf)ᶜ = 0 := by
    rw [hZc, hD]; exact ae_iff.1 (Dm_eq_one_ae hn x ν hν)
  -- the weights solve the same Gaussian system at the `n' ≥ |Z|` distinct data
  set α : Zf → ℝ := fun z => (μ.real {(z : ℝ)} - ν.real {(z : ℝ)}) * Real.exp (-(z : ℝ) ^ 2 / 2)
  have hzero : ∀ y ∈ univ.image x, lexp (fun z : Zf => (z : ℝ)) α 0 y = 0 := fun y hy => by
    obtain ⟨i, -, rfl⟩ := mem_image.1 hy
    have h := hP i
    rw [Pm_finset μ Zf hμZ, Pm_finset ν Zf hνZ, ← sub_eq_zero, ← sum_sub_distrib] at h
    have hfac : 0 < kc ℝ * Real.exp (-x i ^ 2 / 2) := mul_pos kc_pos (Real.exp_pos _)
    refine (mul_eq_zero.1 (?_ : kc ℝ * Real.exp (-x i ^ 2 / 2) * _ = 0)).resolve_left hfac.ne'
    rw [← h, lexp, mul_sum, ← sum_coe_sort Zf]
    refine sum_congr rfl fun z _ => ?_
    simp only [α, φ_real, Pi.zero_apply, zero_mul, add_zero]
    have : Real.exp (-(x i - z) ^ 2 / 2)
        = Real.exp (-x i ^ 2 / 2) * Real.exp (-(z : ℝ) ^ 2 / 2) * Real.exp (z * x i) := by
      rw [← Real.exp_add, ← Real.exp_add]; congr 1; ring
    rw [this]; ring
  have hα : ∀ z, α z = 0 := by
    by_contra h
    push Not at h
    obtain ⟨z, hz⟩ := h
    have h1 := lexp_card_lt _ α 0 Subtype.val_injective ⟨z, Or.inl hz⟩ _ hzero
    have h2 : budget α (0 : Zf → ℝ) ≤ Fintype.card Zf := by
      calc budget α (0 : Zf → ℝ) ≤ ∑ _z : Zf, 1 := sum_le_sum fun z _ => by
            unfold wt; split_ifs <;> simp_all
        _ = Fintype.card Zf := by simp
    rw [Fintype.card_coe, ← Set.ncard_eq_toFinset_card _ hfin] at h2
    omega
  have hw : ∀ z ∈ Zf, μ {z} = ν {z} := fun z hz => by
    have h := hα ⟨z, hz⟩
    simp only [α, mul_eq_zero, (Real.exp_pos _).ne', or_false, sub_eq_zero, measureReal_def] at h
    exact (ENNReal.toReal_eq_toReal_iff' (measure_ne_top _ _) (measure_ne_top _ _)).1 h
  ext s _
  rw [← measure_inter_conull hμZ, ← measure_inter_conull hνZ]
  have hs : s ∩ ↑Zf = ↑(Zf.filter (· ∈ s)) := by ext y; simp [and_comm]
  rw [hs, ← sum_measure_singleton, ← sum_measure_singleton]
  exact sum_congr rfl fun z hz => hw z (mem_filter.1 hz).1

end Meas

end Npmle

end
