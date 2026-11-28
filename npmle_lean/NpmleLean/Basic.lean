import Mathlib

/-!
# Basic optimality theory of the NPMLE for Gaussian location mixtures (finite support form)

Elementary part of Polyanskiy–Sellke, Prop. 1.1 / 1.11, with the data `x_i` (`i : Fin n`)
and a fixed grid of atoms `y_j` (`j : Fin m`); `A i j > 0` abstracts `φ(x_i - y_j)`.
Plus the auxiliary results of `proyecto.tex` (self-concordance, PDHG dual step).
-/

open Finset Real Filter Topology

noncomputable section

namespace Npmle

variable {n m : ℕ}

/-- Probability simplex in `ℝ^m`. (Mathlib's `stdSimplex` is deprecated in this version.) -/
def Simplex (w : Fin m → ℝ) : Prop := (∀ j, 0 ≤ w j) ∧ ∑ j, w j = 1

/-- Mixture density at the data point `i`: `P(w)_i = ∑_j A_ij w_j`. -/
def P (A : Fin n → Fin m → ℝ) (w : Fin m → ℝ) (i : Fin n) : ℝ := ∑ j, A i j * w j

/-- Normalized log-likelihood `ℓ(w) = (1/n) ∑_i log P(w)_i`. -/
def ell (A : Fin n → Fin m → ℝ) (w : Fin m → ℝ) : ℝ := (1 / n) * ∑ i, Real.log (P A w i)

/-- Gradient of `ℓ`: `D(w)_j = (1/n) ∑_i A_ij / P(w)_i`. -/
def D (A : Fin n → Fin m → ℝ) (w : Fin m → ℝ) (j : Fin m) : ℝ := (1 / n) * ∑ i, A i j / P A w i

lemma Simplex.combo {w w' : Fin m → ℝ} (hw : Simplex w) (hw' : Simplex w') {t : ℝ}
    (ht0 : 0 ≤ t) (ht1 : t ≤ 1) : Simplex ((1 - t) • w + t • w') := by
  refine ⟨fun j => ?_, ?_⟩
  · simp only [Pi.add_apply, Pi.smul_apply, smul_eq_mul]
    have := hw.1 j; have := hw'.1 j
    have : 0 ≤ 1 - t := by linarith
    positivity
  · simp only [Pi.add_apply, Pi.smul_apply, smul_eq_mul, sum_add_distrib, ← mul_sum, hw.2, hw'.2]
    ring

/-- Item 1: on the simplex the mixture density is positive. -/
theorem P_pos {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j) {w : Fin m → ℝ} (hw : Simplex w)
    (i : Fin n) : 0 < P A w i := by
  obtain ⟨j, hj⟩ : ∃ j, 0 < w j := by
    by_contra h
    push Not at h
    have := sum_nonpos fun j (_ : j ∈ univ) => h j
    linarith [hw.2]
  exact sum_pos' (fun k _ => mul_nonneg (hA i k).le (hw.1 k)) ⟨j, mem_univ _, mul_pos (hA i j) hj⟩

/-- `P` is linear in `w`. -/
lemma P_combo (A : Fin n → Fin m → ℝ) (w w' : Fin m → ℝ) (t : ℝ) (i : Fin n) :
    P A ((1 - t) • w + t • w') i = (1 - t) * P A w i + t * P A w' i := by
  simp only [P, Pi.add_apply, Pi.smul_apply, smul_eq_mul, mul_sum, ← sum_add_distrib]
  exact sum_congr rfl fun j _ => by ring

/-- Item 2 (Prop. "concava"): `ℓ` is concave on the simplex. -/
theorem ell_concave {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j) {w w' : Fin m → ℝ}
    (hw : Simplex w) (hw' : Simplex w') {t : ℝ} (ht0 : 0 ≤ t) (ht1 : t ≤ 1) :
    (1 - t) * ell A w + t * ell A w' ≤ ell A ((1 - t) • w + t • w') := by
  have key : ∀ i, (1 - t) * Real.log (P A w i) + t * Real.log (P A w' i)
      ≤ Real.log (P A ((1 - t) • w + t • w') i) := fun i => by
    rw [P_combo]
    exact strictConcaveOn_log_Ioi.concaveOn.2 (P_pos hA hw i) (P_pos hA hw' i)
      (by linarith) ht0 (by ring)
  have hn : (0 : ℝ) ≤ 1 / n := by positivity
  calc (1 - t) * ell A w + t * ell A w'
      = 1 / n * ∑ i, ((1 - t) * Real.log (P A w i) + t * Real.log (P A w' i)) := by
        simp only [ell, sum_add_distrib, ← mul_sum]; ring
    _ ≤ ell A ((1 - t) • w + t • w') :=
        mul_le_mul_of_nonneg_left (sum_le_sum fun i _ => key i) hn

/-- Key identity: `∑_j w'_j D(w)_j = (1/n) ∑_i P(w')_i / P(w)_i`. -/
lemma sum_mul_D (A : Fin n → Fin m → ℝ) (w w' : Fin m → ℝ) :
    ∑ j, w' j * D A w j = 1 / n * ∑ i, P A w' i / P A w i := by
  simp only [D, P, mul_sum, sum_div]
  rw [sum_comm]
  exact sum_congr rfl fun i _ => sum_congr rfl fun j _ => by ring

/-- Item 3: normalization `∑_j w_j D(w)_j = 1` on the simplex. -/
theorem normalization (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) : ∑ j, w j * D A w j = 1 := by
  rw [sum_mul_D]
  simp only [fun i => div_self (P_pos hA hw i).ne', sum_const, card_univ, Fintype.card_fin,
    nsmul_eq_mul, mul_one]
  have : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  field_simp

/-- Item 4 (Prop. "gap"): if `D(w)_j ≤ M` for all `j`, then `ℓ(w') - ℓ(w) ≤ log M`. -/
theorem gap_bound (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w w' : Fin m → ℝ} (hw : Simplex w) (hw' : Simplex w') {M : ℝ} (hM : ∀ j, D A w j ≤ M) :
    ell A w' - ell A w ≤ Real.log M := by
  have bound : ∀ v : Fin m → ℝ, Simplex v → ∑ j, v j * D A w j ≤ M := fun v hv =>
    calc ∑ j, v j * D A w j ≤ ∑ j, v j * M :=
          sum_le_sum fun j _ => mul_le_mul_of_nonneg_left (hM j) (hv.1 j)
      _ = M := by rw [← sum_mul, hv.2, one_mul]
  have hM0 : 0 < M := by linarith [normalization hn hA hw, bound w hw]
  have hS := bound w' hw'
  rw [sum_mul_D] at hS
  have key : ∀ i, Real.log (P A w' i) - Real.log (P A w i)
      ≤ P A w' i / P A w i / M - 1 + Real.log M := fun i => by
    have h1 := P_pos hA hw i
    have h2 := P_pos hA hw' i
    have := log_le_sub_one_of_pos (show 0 < P A w' i / P A w i / M by positivity)
    rw [log_div (by positivity) hM0.ne', log_div h2.ne' h1.ne'] at this
    linarith
  have hn' : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  calc ell A w' - ell A w = 1 / n * ∑ i, (Real.log (P A w' i) - Real.log (P A w i)) := by
        simp only [ell, sum_sub_distrib]; ring
    _ ≤ 1 / n * ∑ i, (P A w' i / P A w i / M - 1 + Real.log M) :=
        mul_le_mul_of_nonneg_left (sum_le_sum fun i _ => key i) (by positivity)
    _ = (1 / n * ∑ i, P A w' i / P A w i) / M - 1 + Real.log M := by
        simp only [sum_add_distrib, sum_sub_distrib, ← sum_div, sum_const, card_univ,
          Fintype.card_fin, nsmul_eq_mul, mul_one]
        field_simp
    _ ≤ M / M - 1 + Real.log M := by gcongr
    _ = Real.log M := by rw [div_self hM0.ne']; ring

/-- Item 5 (Prop. "lindsay", sufficiency): if `D(w)_j ≤ 1` for all `j`, `w` maximizes `ℓ`. -/
theorem sufficiency (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) (hD : ∀ j, D A w j ≤ 1) {w' : Fin m → ℝ}
    (hw' : Simplex w') : ell A w' ≤ ell A w := by
  have := gap_bound hn hA hw hw' hD
  rw [Real.log_one] at this
  linarith

/-- Item 6 (Prop. "dual", weak duality): a dual-feasible `ν` bounds `-ℓ(w)` from below. -/
theorem weak_duality (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) (ν : Fin n → ℝ) (hν : ∀ i, 0 < ν i)
    (hfeas : ∀ j, ∑ i, A i j * ν i ≤ 1) :
    1 / n * ∑ i, Real.log (n * ν i) ≤ -ell A w := by
  have hn' : (0 : ℝ) < n := by exact_mod_cast hn
  have hsum : ∑ i, ν i * P A w i ≤ 1 :=
    calc ∑ i, ν i * P A w i = ∑ j, w j * ∑ i, A i j * ν i := by
          simp only [P, mul_sum]
          rw [sum_comm]
          exact sum_congr rfl fun j _ => sum_congr rfl fun i _ => by ring
      _ ≤ ∑ j, w j * 1 := sum_le_sum fun j _ => mul_le_mul_of_nonneg_left (hfeas j) (hw.1 j)
      _ = 1 := by simp [hw.2]
  have key : ∀ i, Real.log (n * ν i) + Real.log (P A w i) ≤ n * (ν i * P A w i) - 1 := by
    intro i
    have := P_pos hA hw i
    have := hν i
    rw [← log_mul (by positivity) (by positivity)]
    have := log_le_sub_one_of_pos (show (0 : ℝ) < n * ν i * P A w i by positivity)
    linarith [mul_assoc (n : ℝ) (ν i) (P A w i)]
  have h := mul_le_mul_of_nonneg_left (sum_le_sum fun i (_ : i ∈ univ) => key i)
    (show (0 : ℝ) ≤ 1 / n by positivity)
  simp only [sum_add_distrib, sum_sub_distrib, ← mul_sum, sum_const, card_univ,
    Fintype.card_fin, nsmul_eq_mul, mul_one, mul_add] at h
  have : 1 / (n : ℝ) * (n * ∑ i, ν i * P A w i - n) ≤ 0 := by
    rw [show 1 / (n : ℝ) * (n * ∑ i, ν i * P A w i - n) = ∑ i, ν i * P A w i - 1 by
      field_simp]
    linarith
  unfold ell
  linarith

/-- Item 7 (projection inequality): if `p` satisfies the variational characterization of the
projection of `y` onto `K`, then `‖x - p‖² ≤ ‖x - y‖² - ‖y - p‖²` for `x ∈ K`. -/
theorem proj_ineq {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] {K : Set E}
    {y p : E} (hp : ∀ x ∈ K, inner ℝ (y - p) (x - p) ≤ 0) {x : E} (hx : x ∈ K) :
    ‖x - p‖ ^ 2 ≤ ‖x - y‖ ^ 2 - ‖y - p‖ ^ 2 := by
  have h := norm_sub_sq_real (x - p) (y - p)
  rw [show x - p - (y - p) = x - y by abel] at h
  have := hp x hx
  rw [real_inner_comm] at this
  linarith

/-- Item 7, stated for the nearest point: `K` convex, `p ∈ K` minimizes `‖y - ·‖` on `K`. -/
theorem proj_ineq_of_min {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    {K : Set E} (hK : Convex ℝ K) {y p : E} (hpK : p ∈ K) (hmin : ‖y - p‖ = ⨅ z : K, ‖y - z‖)
    {x : E} (hx : x ∈ K) : ‖x - p‖ ^ 2 ≤ ‖x - y‖ ^ 2 - ‖y - p‖ ^ 2 :=
  proj_ineq ((norm_eq_iInf_iff_real_inner_le_zero hK hpK).1 hmin) hx

/-- Item 7, corollary: projecting onto `K` does not decrease the Gaussian kernel. -/
theorem exp_proj_le {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] {K : Set E}
    {y p : E} (hp : ∀ x ∈ K, inner ℝ (y - p) (x - p) ≤ 0) {x : E} (hx : x ∈ K) :
    Real.exp (-‖x - y‖ ^ 2 / 2) ≤ Real.exp (-‖x - p‖ ^ 2 / 2) := by
  have := proj_ineq hp hx
  have := sq_nonneg ‖y - p‖
  exact exp_le_exp.2 (by linarith)

/-- Item 8 (Prop. "lindsay", necessity): at a maximizer of `ℓ` on the simplex, `D(w)_j ≤ 1`. -/
theorem necessity (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) (hmax : ∀ w', Simplex w' → ell A w' ≤ ell A w)
    (j : Fin m) : D A w j ≤ 1 := by
  have hn' : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  set e : Fin m → ℝ := Pi.single j 1 with he_def
  have he : Simplex e := ⟨fun k => by
    simp only [e, Pi.single_apply]; split_ifs <;> norm_num, by simp [e]⟩
  have hPe : ∀ i, P A e i = A i j := fun i => by simp [P, e, Pi.single_apply]
  -- `d t i = P((1-t) w + t e_j)_i`, `g t` is the difference quotient lower bound
  set d : ℝ → Fin n → ℝ := fun t i => (1 - t) * P A w i + t * A i j with hd_def
  set g : ℝ → ℝ := fun t => 1 / n * ∑ i, (A i j - P A w i) / d t i with hg_def
  have hg : ∀ t ∈ Set.Ioc (0 : ℝ) 1, g t ≤ 0 := by
    rintro t ⟨ht0, ht1⟩
    have hd : ∀ i, 0 < d t i := fun i => by
      have := P_pos hA hw i
      have := hA i j
      simp only [d]
      by_cases h : t = 1
      · subst h; simpa
      · have : 0 < 1 - t := by
          rcases lt_or_eq_of_le ht1 with h' | h'
          · linarith
          · exact absurd h' h
        positivity
    have hle := hmax _ (hw.combo he ht0.le ht1)
    have key : ∀ i, t * ((A i j - P A w i) / d t i)
        ≤ Real.log (P A ((1 - t) • w + t • e) i) - Real.log (P A w i) := fun i => by
      have h1 := P_pos hA hw i
      have h2 := hd i
      rw [P_combo, hPe]
      have := one_sub_inv_le_log_of_pos (show 0 < d t i / P A w i by positivity)
      rw [log_div h2.ne' h1.ne', inv_div] at this
      have e1 : t * ((A i j - P A w i) / d t i) = 1 - P A w i / d t i := by
        field_simp
        simp only [d]
        ring
      simp only [d] at this e1 ⊢
      linarith
    have htg : t * g t ≤ ell A ((1 - t) • w + t • e) - ell A w := by
      calc t * g t = 1 / n * ∑ i, t * ((A i j - P A w i) / d t i) := by
            simp only [g, ← mul_sum]; ring
        _ ≤ 1 / n * ∑ i, (Real.log (P A ((1 - t) • w + t • e) i) - Real.log (P A w i)) :=
            mul_le_mul_of_nonneg_left (sum_le_sum fun i _ => key i) (by positivity)
        _ = _ := by simp only [ell, sum_sub_distrib]; ring
    by_contra h
    push Not at h
    have := mul_pos ht0 h
    linarith
  have hlim : Tendsto g (𝓝[>] 0) (𝓝 (g 0)) := by
    refine Tendsto.mono_left ?_ nhdsWithin_le_nhds
    refine Tendsto.const_mul _ (tendsto_finsetSum _ fun i _ => ?_)
    refine Tendsto.div tendsto_const_nhds ?_ ?_
    · exact (Continuous.tendsto (by fun_prop) 0 : Tendsto (fun t => d t i) _ _)
    · simp only [d]; simpa using (P_pos hA hw i).ne'
  have h0 : g 0 ≤ 0 :=
    le_of_tendsto hlim (Filter.mem_of_superset (Ioc_mem_nhdsGT zero_lt_one) hg)
  have hg0 : g 0 = D A w j - 1 := by
    simp only [g, d, D]
    have : ∀ i, (A i j - P A w i) / ((1 - 0) * P A w i + 0 * A i j)
        = A i j / P A w i - 1 := fun i => by
      rw [sub_zero, one_mul, zero_mul, add_zero, sub_div, div_self (P_pos hA hw i).ne']
    simp only [this, sum_sub_distrib, sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul,
      mul_one, mul_sub]
    field_simp
  linarith

/-- Item 9 (support condition): at a maximizer, `w_j > 0` forces `D(w)_j = 1`. -/
theorem support (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) (hmax : ∀ w', Simplex w' → ell A w' ≤ ell A w)
    {j : Fin m} (hj : 0 < w j) : D A w j = 1 := by
  have hD := necessity hn hA hw hmax
  have hsum : ∑ k, w k * (1 - D A w k) = 0 := by
    simp only [mul_sub, mul_one, sum_sub_distrib, hw.2, normalization hn hA hw, sub_self]
  have := (sum_eq_zero_iff_of_nonneg fun k _ =>
    mul_nonneg (hw.1 k) (sub_nonneg.2 (hD k))).1 hsum j (mem_univ j)
  rcases mul_eq_zero.1 this with h | h
  · linarith
  · linarith

/-- Item 10 (Prop. "sc", algebraic core): `|∑ c_i³| ≤ (∑ c_i²)^{3/2}`. -/
theorem sc_core (c : Fin n → ℝ) : |∑ i, c i ^ 3| ≤ (∑ i, c i ^ 2) ^ (3 / 2 : ℝ) := by
  set S := ∑ i, c i ^ 2 with hS_def
  have hS : 0 ≤ S := sum_nonneg fun i _ => sq_nonneg _
  have hci : ∀ i, |c i| ≤ √S := fun i => by
    rw [← sqrt_sq_eq_abs]
    exact sqrt_le_sqrt (single_le_sum (fun j _ => sq_nonneg (c j)) (mem_univ i))
  have h32 : S ^ (3 / 2 : ℝ) = √S * S := by
    rw [sqrt_eq_rpow, show (3 / 2 : ℝ) = 1 / 2 + 1 by norm_num, rpow_add' hS (by norm_num),
      rpow_one]
  rw [h32]
  calc |∑ i, c i ^ 3| ≤ ∑ i, |c i ^ 3| := abs_sum_le_sum_abs _ _
    _ = ∑ i, |c i| * c i ^ 2 := sum_congr rfl fun i _ => by rw [abs_pow, pow_succ', sq_abs]
    _ ≤ ∑ i, √S * c i ^ 2 :=
        sum_le_sum fun i _ => mul_le_mul_of_nonneg_right (hci i) (sq_nonneg _)
    _ = √S * S := by rw [← mul_sum]

/-- Item 10, derivative form (Prop. "sc" along a line): for `g(t) = -∑ log(α_i + t β_i)`, at any
`t` with all `α_i + t β_i > 0`, `g' = -∑ c_i`, `g'' = ∑ c_i²`, `g''' = -2 ∑ c_i³` with
`c_i = β_i / (α_i + t β_i)` (as `HasDerivAt` chains), and `|g'''| ≤ 2 g''^{3/2}`. -/
theorem sc_line (α β : Fin n → ℝ) (t : ℝ) (ht : ∀ i, 0 < α i + t * β i) :
    HasDerivAt (fun s => -∑ i, Real.log (α i + s * β i)) (-∑ i, β i / (α i + t * β i)) t ∧
    HasDerivAt (fun s => -∑ i, β i / (α i + s * β i)) (∑ i, (β i / (α i + t * β i)) ^ 2) t ∧
    HasDerivAt (fun s => ∑ i, (β i / (α i + s * β i)) ^ 2)
      (-2 * ∑ i, (β i / (α i + t * β i)) ^ 3) t ∧
    |-2 * ∑ i, (β i / (α i + t * β i)) ^ 3|
      ≤ 2 * (∑ i, (β i / (α i + t * β i)) ^ 2) ^ (3 / 2 : ℝ) := by
  have hu : ∀ i, HasDerivAt (fun s => α i + s * β i) (β i) t := fun i => by
    exact (hasDerivAt_mul_const (x := t) (β i)).const_add (α i)
  have hc : ∀ i, HasDerivAt (fun s => β i / (α i + s * β i))
      (-(β i / (α i + t * β i)) ^ 2) t := fun i => by
    convert (hasDerivAt_const t (β i)).div (hu i) (ht i).ne' using 1
    field_simp
    ring
  refine ⟨?_, ?_, ?_, ?_⟩
  · exact (HasDerivAt.fun_sum fun i (_ : i ∈ univ) => (hu i).log (ht i).ne').neg
  · convert (HasDerivAt.fun_sum fun i (_ : i ∈ univ) => hc i).neg using 1
    simp
  · convert HasDerivAt.fun_sum fun i (_ : i ∈ univ) => (hc i).pow 2 using 1
    rw [mul_sum]
    exact sum_congr rfl fun i _ => by norm_num; ring
  · rw [abs_mul, abs_neg, abs_two]
    exact mul_le_mul_of_nonneg_left (sc_core _) (by norm_num)

/-- Item 11 (PDHG dual step): `ν = (a + √(a² + 4s))/2` is a positive root of
`ν² - aν - s = 0`, and the only positive one. -/
theorem pdhg_root (a s : ℝ) (hs : 0 < s) :
    0 < (a + √(a ^ 2 + 4 * s)) / 2 ∧
    ((a + √(a ^ 2 + 4 * s)) / 2) ^ 2 - a * ((a + √(a ^ 2 + 4 * s)) / 2) - s = 0 ∧
    ∀ x, 0 < x → x ^ 2 - a * x - s = 0 → x = (a + √(a ^ 2 + 4 * s)) / 2 := by
  set r := √(a ^ 2 + 4 * s) with hr_def
  have hr0 : 0 ≤ r := sqrt_nonneg _
  have hr2 : r ^ 2 = a ^ 2 + 4 * s := sq_sqrt (by positivity)
  have hra : -a < r := by nlinarith
  have hra' : a < r := by nlinarith
  refine ⟨by linarith, by linear_combination hr2 / 4, fun x hx hx2 => ?_⟩
  have : (x - (a + r) / 2) * (x + (r - a) / 2) = 0 := by linear_combination hx2 - hr2 / 4
  rcases mul_eq_zero.1 this with h | h
  · linarith
  · nlinarith

/-- Item 12 (local self-concordance bound): `|g₃| ≤ M r³` and `c r² ≤ g₂` give
`|g₃| ≤ M / c^{3/2} · g₂^{3/2}`. -/
theorem local_sc {g2 g3 M c r : ℝ} (hc : 0 < c) (hr : 0 ≤ r) (hM : 0 ≤ M)
    (h3 : |g3| ≤ M * r ^ 3) (h2 : c * r ^ 2 ≤ g2) :
    |g3| ≤ M / c ^ (3 / 2 : ℝ) * g2 ^ (3 / 2 : ℝ) := by
  have hg2 : 0 ≤ g2 := le_trans (by positivity) h2
  have hr2 : r ^ 2 ≤ g2 / c := by rw [le_div_iff₀ hc]; linarith
  have hr3 : r ^ 3 ≤ (g2 / c) ^ (3 / 2 : ℝ) := by
    have : (r ^ 2) ^ (3 / 2 : ℝ) = r ^ 3 := by
      rw [← rpow_natCast r 2, ← rpow_mul hr]
      norm_num
    rw [← this]
    exact rpow_le_rpow (by positivity) hr2 (by norm_num)
  rw [div_rpow hg2 hc.le] at hr3
  calc |g3| ≤ M * r ^ 3 := h3
    _ ≤ M * (g2 ^ (3 / 2 : ℝ) / c ^ (3 / 2 : ℝ)) := mul_le_mul_of_nonneg_left hr3 hM
    _ = M / c ^ (3 / 2 : ℝ) * g2 ^ (3 / 2 : ℝ) := by ring

end Npmle

end
