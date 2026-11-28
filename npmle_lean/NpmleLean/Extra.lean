import NpmleLean.Basic

/-!
# Extra elementary results (batch E1–E12, O1–O2)
-/

open Finset Real Filter Topology

noncomputable section

namespace Npmle

variable {n m : ℕ}

/-- E1: under the hypotheses of `gap_bound`, `ℓ(w') - ℓ(w) ≤ M - 1`. -/
theorem gap_bound_lin (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w w' : Fin m → ℝ} (hw : Simplex w) (hw' : Simplex w') {M : ℝ} (hM : ∀ j, D A w j ≤ M) :
    ell A w' - ell A w ≤ M - 1 := by
  have h1 : 1 ≤ M := by
    rw [← normalization hn hA hw]
    calc ∑ j, w j * D A w j ≤ ∑ j, w j * M :=
          sum_le_sum fun j _ => mul_le_mul_of_nonneg_left (hM j) (hw.1 j)
      _ = M := by rw [← sum_mul, hw.2, one_mul]
  linarith [gap_bound hn hA hw hw' hM, log_le_sub_one_of_pos (by linarith : (0 : ℝ) < M)]

/-- E2(a): the dual point `ν_i = 1/(n P(w)_i)` is positive. -/
theorem dual_of_primal_pos (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) (i : Fin n) : 0 < 1 / (n * P A w i) := by
  have := P_pos hA hw i
  have : (0 : ℝ) < n := by exact_mod_cast hn
  positivity

/-- E2(b): `∑_i A_ij ν_i = D(w)_j` for `ν_i = 1/(n P(w)_i)`. -/
theorem dual_of_primal_sum (A : Fin n → Fin m → ℝ) (w : Fin m → ℝ) (j : Fin m) :
    ∑ i, A i j * (1 / (n * P A w i)) = D A w j := by
  simp only [D, mul_sum]
  exact sum_congr rfl fun i _ => by ring

/-- E2(c): the dual value of `ν_i = 1/(n P(w)_i)` equals `-ℓ(w)`. -/
theorem dual_of_primal_value (hn : 0 < n) (A : Fin n → Fin m → ℝ) (w : Fin m → ℝ) :
    1 / n * ∑ i, Real.log (n * (1 / (n * P A w i))) = -ell A w := by
  have hn' : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  have : ∀ i, Real.log (n * (1 / (n * P A w i))) = -Real.log (P A w i) := fun i => by
    rw [show (n : ℝ) * (1 / (n * P A w i)) = (P A w i)⁻¹ by field_simp, Real.log_inv]
  simp only [this, sum_neg_distrib, ell]
  ring

/-- E2(d) (strong duality): at a maximizer, `ν_i = 1/(n P(w)_i)` is dual feasible. -/
theorem strong_duality (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) (hmax : ∀ w', Simplex w' → ell A w' ≤ ell A w) :
    ∀ j, ∑ i, A i j * (1 / (n * P A w i)) ≤ 1 := fun j => by
  rw [dual_of_primal_sum]
  exact necessity hn hA hw hmax j

/-- E3(a): a bound `s` on `∑_i A_ij ν_i` with `ν > 0` is positive. -/
theorem dual_scale_pos (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) (ν : Fin n → ℝ) (hν : ∀ i, 0 < ν i) {s : ℝ}
    (hs : ∀ j, ∑ i, A i j * ν i ≤ s) : 0 < s := by
  obtain ⟨j, -⟩ : ∃ j, 0 < w j := by
    by_contra h
    push Not at h
    have := sum_nonpos fun j (_ : j ∈ univ) => h j
    linarith [hw.2]
  have : 0 < ∑ i, A i j * ν i :=
    sum_pos (fun i _ => mul_pos (hA i j) (hν i)) ⟨⟨0, hn⟩, mem_univ _⟩
  linarith [hs j]

/-- E3(b): exact duality gap bound, `(1/n) ∑ log(n ν_i / s) ≤ -ℓ(w)`. -/
theorem dual_gap_bound (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) (ν : Fin n → ℝ) (hν : ∀ i, 0 < ν i) {s : ℝ}
    (hs : ∀ j, ∑ i, A i j * ν i ≤ s) :
    1 / n * ∑ i, Real.log (n * ν i / s) ≤ -ell A w := by
  have hs0 := dual_scale_pos hn hA hw ν hν hs
  have := weak_duality hn hA hw (fun i => ν i / s) (fun i => div_pos (hν i) hs0) fun j => by
    have : ∑ i, A i j * (ν i / s) = (∑ i, A i j * ν i) / s := by
      rw [sum_div]; exact sum_congr rfl fun i _ => by ring
    rw [this, div_le_one hs0]; exact hs j
  simpa only [mul_div_assoc] using this

/-- E3(c): for `ν_i = 1/(n P(w)_i)` and `s > 0`, the scaled dual value is `-ℓ(w) - log s`. -/
theorem dual_gap_exact (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) {s : ℝ} (hs : 0 < s) :
    1 / n * ∑ i, Real.log (n * (1 / (n * P A w i)) / s) = -ell A w - Real.log s := by
  have hn' : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  have : ∀ i, Real.log (n * (1 / (n * P A w i)) / s)
      = Real.log (n * (1 / (n * P A w i))) - Real.log s := fun i => by
    have := dual_of_primal_pos hn hA hw i
    have : (0 : ℝ) < n := by exact_mod_cast hn
    exact Real.log_div (by positivity) hs.ne'
  rw [← dual_of_primal_value hn A w]
  simp only [this, sum_sub_distrib, sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul]
  field_simp

/-- `P` along a line: `P(w + s v)_i = P(w)_i + s P(v)_i`. -/
lemma P_add_smul (A : Fin n → Fin m → ℝ) (w v : Fin m → ℝ) (s : ℝ) (i : Fin n) :
    P A (w + s • v) i = P A w i + s * P A v i := by
  simp only [P, Pi.add_apply, Pi.smul_apply, smul_eq_mul, mul_sum, ← sum_add_distrib]
  exact sum_congr rfl fun j _ => by ring

/-- E4: self-concordance of `-∑ log P(w + s v)_i` along a line (via `sc_line`). -/
theorem sc_ell_line (A : Fin n → Fin m → ℝ) (w v : Fin m → ℝ) (t : ℝ)
    (ht : ∀ i, 0 < P A (w + t • v) i) :
    HasDerivAt (fun s => -∑ i, Real.log (P A (w + s • v) i))
      (-∑ i, P A v i / P A (w + t • v) i) t ∧
    HasDerivAt (fun s => -∑ i, P A v i / P A (w + s • v) i)
      (∑ i, (P A v i / P A (w + t • v) i) ^ 2) t ∧
    HasDerivAt (fun s => ∑ i, (P A v i / P A (w + s • v) i) ^ 2)
      (-2 * ∑ i, (P A v i / P A (w + t • v) i) ^ 3) t ∧
    |-2 * ∑ i, (P A v i / P A (w + t • v) i) ^ 3|
      ≤ 2 * (∑ i, (P A v i / P A (w + t • v) i) ^ 2) ^ (3 / 2 : ℝ) := by
  simp only [P_add_smul] at ht ⊢
  exact sc_line _ _ t ht

/-- E5(a): `∑_j p_j D(p)_j = 1` for any `p` with `P(p) > 0` (no simplex assumption). -/
theorem normalization_pos (hn : 0 < n) {A : Fin n → Fin m → ℝ} {p : Fin m → ℝ}
    (hp : ∀ i, 0 < P A p i) : ∑ j, p j * D A p j = 1 := by
  rw [sum_mul_D]
  simp only [fun i => div_self (hp i).ne', sum_const, card_univ, Fintype.card_fin,
    nsmul_eq_mul, mul_one]
  have : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  field_simp

/-- E5(b): a critical point `p_j (D(p)_j - 1) = 0` with `P(p) > 0` has `∑_j p_j = 1`. -/
theorem crit_sum_one (hn : 0 < n) {A : Fin n → Fin m → ℝ} {p : Fin m → ℝ}
    (hp : ∀ i, 0 < P A p i) (hc : ∀ j, p j * (D A p j - 1) = 0) : ∑ j, p j = 1 := by
  have h : ∑ j, p j * (D A p j - 1) = 0 := sum_eq_zero fun j _ => hc j
  simp only [mul_sub, mul_one, sum_sub_distrib, normalization_pos hn hp] at h
  linarith

/-- E6(a): counterexample algebra, cubic identity under `u²(1-w) = 1`. -/
theorem contra_identity (w u : ℝ) (h : u ^ 2 * (1 - w) = 1) :
    3 * w * (1 - w) * u - w * (1 - w) * (1 - 2 * w) * u ^ 3 = w * u * (2 - w) := by
  linear_combination (-w * u * (1 - 2 * w)) * h

/-- E6(b): counterexample algebra, sign of `w - w(1-w)u²`. -/
theorem contra_neg (w u : ℝ) (hw0 : 0 < w) (hw1 : w < 1) (hu : 1 / (1 - w) < u ^ 2) :
    w - w * (1 - w) * u ^ 2 < 0 := by
  have h1 : 0 < 1 - w := by linarith
  rw [div_lt_iff₀ h1] at hu
  nlinarith

/-- E6(c): numeric instance `w = 1/(1+e²)`, `u = -2`. -/
theorem contra_numeric :
    (1 / (1 + Real.exp 2)) - (1 / (1 + Real.exp 2)) * (1 - 1 / (1 + Real.exp 2)) * (-2) ^ 2
      < 0 := by
  have he : 3 ≤ Real.exp 2 := by linarith [add_one_le_exp 2]
  have hp : 0 < 1 + Real.exp 2 := by linarith
  apply contra_neg
  · positivity
  · rw [div_lt_one hp]; linarith
  · have : 1 - 1 / (1 + Real.exp 2) = Real.exp 2 / (1 + Real.exp 2) := by field_simp; ring
    rw [this, one_div_div, div_lt_iff₀ (by linarith)]
    linarith

/-- E7: strict version of `exp_proj_le` when `y ≠ p`. -/
theorem exp_proj_lt {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] {K : Set E}
    {y p : E} (hp : ∀ x ∈ K, inner ℝ (y - p) (x - p) ≤ 0) {x : E} (hx : x ∈ K) (hyp : y ≠ p) :
    Real.exp (-‖x - y‖ ^ 2 / 2) < Real.exp (-‖x - p‖ ^ 2 / 2) := by
  have := proj_ineq hp hx
  have : 0 < ‖y - p‖ ^ 2 := by
    have := norm_pos_iff.2 (sub_ne_zero.2 hyp)
    positivity
  exact exp_lt_exp.2 (by linarith)

/-- E8: projecting onto `K` does not decrease a positively weighted sum of Gaussian kernels. -/
theorem sum_exp_proj_le {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] {K : Set E}
    {y p : E} (hp : ∀ x ∈ K, inner ℝ (y - p) (x - p) ≤ 0) (x : Fin n → E) (hx : ∀ i, x i ∈ K)
    (c : Fin n → ℝ) (hc : ∀ i, 0 < c i) :
    ∑ i, Real.exp (-‖x i - y‖ ^ 2 / 2) / c i ≤ ∑ i, Real.exp (-‖x i - p‖ ^ 2 / 2) / c i :=
  sum_le_sum fun i _ => div_le_div_of_nonneg_right (exp_proj_le hp (hx i)) (hc i).le

/-- E9 (Prop. "kant"): Kantorovich radius bound `(1 - √(1 - 2h))/(βM) ≤ 2η`, `h = βMη`. -/
theorem kant_radius {β M η : ℝ} (hβ : 0 < β) (hM : 0 < M) (hη : 0 ≤ η)
    (h : β * M * η ≤ 1 / 2) :
    (1 - Real.sqrt (1 - 2 * (β * M * η))) / (β * M) ≤ 2 * η := by
  have hbm : 0 < β * M := mul_pos hβ hM
  have h0 : 0 ≤ β * M * η := by positivity
  have hs : 1 - 2 * (β * M * η) ≤ Real.sqrt (1 - 2 * (β * M * η)) := by
    rw [le_sqrt (by linarith) (by linarith)]
    nlinarith
  rw [div_le_iff₀ hbm]
  linarith

/-- E10: the EM step `w_j D(w)_j` stays in the simplex. -/
theorem em_step_simplex (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) : Simplex (fun j => w j * D A w j) := by
  refine ⟨fun j => mul_nonneg (hw.1 j) ?_, normalization hn hA hw⟩
  exact mul_nonneg (by positivity)
    (sum_nonneg fun i _ => div_nonneg (hA i j).le (P_pos hA hw i).le)

/-- E11 (PDHG dual step): derivative of the prox objective and its first-order condition. -/
theorem pdhg_foc {ν σ c ν₀ : ℝ} (hν : 0 < ν) (hσ : 0 < σ) (hn : 0 < n) :
    HasDerivAt (fun x => 1 / n * Real.log (n * x) - x * c - (x - ν₀) ^ 2 / (2 * σ))
      (1 / n / ν - c - (ν - ν₀) / σ) ν ∧
    (1 / n / ν - c - (ν - ν₀) / σ = 0 ↔ ν ^ 2 - (ν₀ - σ * c) * ν - σ / n = 0) := by
  have hn' : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  constructor
  · have h1 : HasDerivAt (fun x : ℝ => (n : ℝ) * x) n ν := by
      simpa using (hasDerivAt_id ν).const_mul (n : ℝ)
    have h2 := ((h1.log (by positivity)).const_mul (1 / (n : ℝ))).sub
      ((hasDerivAt_id ν).mul_const c)
    have h3 := ((hasDerivAt_id ν).sub_const ν₀).pow 2 |>.div_const (2 * σ)
    convert h2.sub h3 using 1
    · funext x; simp only [Pi.sub_apply, Pi.pow_apply, id]
    · simp only [id, Nat.cast_ofNat]
      field_simp
      ring
  · have e : 1 / n / ν - c - (ν - ν₀) / σ = -(ν ^ 2 - (ν₀ - σ * c) * ν - σ / n) / (ν * σ) := by
      field_simp; ring
    rw [e, div_eq_zero_iff, neg_eq_zero, or_iff_left (by positivity)]

/-- E12 (Prop. "fw"): curvature bound `(b-a)²/ξ² ≤ (hi/lo - 1)²`. -/
theorem fw_curvature {lo hi a b ξ : ℝ} (hlo : 0 < lo) (ha1 : lo ≤ a) (ha2 : a ≤ hi)
    (hb1 : lo ≤ b) (hb2 : b ≤ hi) (hξ : lo ≤ ξ) :
    (b - a) ^ 2 / ξ ^ 2 ≤ (hi / lo - 1) ^ 2 := by
  have hξ0 : 0 < ξ := by linarith
  have e : hi / lo - 1 = (hi - lo) / lo := by field_simp
  rw [e, div_pow]
  calc (b - a) ^ 2 / ξ ^ 2 ≤ (hi - lo) ^ 2 / ξ ^ 2 :=
        div_le_div_of_nonneg_right (sq_le_sq' (by linarith) (by linarith)) (by positivity)
    _ ≤ (hi - lo) ^ 2 / lo ^ 2 := by gcongr

/-- O1 (EM ascent): one EM step `w_j ↦ w_j D(w)_j` does not decrease `ℓ`. -/
theorem em_ascent (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w : Fin m → ℝ} (hw : Simplex w) : ell A w ≤ ell A (fun j => w j * D A w j) := by
  set w' : Fin m → ℝ := fun j => w j * D A w j with hw'
  have hn0 : (0 : ℝ) < n := by exact_mod_cast hn
  have hD : ∀ j, 0 < D A w j := fun j => mul_pos (by positivity)
    (sum_pos (fun i _ => div_pos (hA i j) (P_pos hA hw i)) ⟨⟨0, hn⟩, mem_univ _⟩)
  have hP' : ∀ i, 0 < P A w' i := P_pos hA (em_step_simplex hn hA hw)
  -- Jensen for `log` with weights `A_ij w_j / P(w)_i`
  have key : ∀ i, ∑ j, A i j * w j / P A w i * Real.log (D A w j)
      ≤ Real.log (P A w' i) - Real.log (P A w i) := fun i => by
    have hPi := P_pos hA hw i
    rw [← Real.log_div (hP' i).ne' hPi.ne']
    have hsum : ∑ j, A i j * w j / P A w i = 1 := by
      rw [← sum_div, div_eq_one_iff_eq hPi.ne']; rfl
    have := strictConcaveOn_log_Ioi.concaveOn.le_map_sum (t := univ)
      (w := fun j => A i j * w j / P A w i) (p := fun j => D A w j)
      (fun j _ => div_nonneg (mul_nonneg (hA i j).le (hw.1 j)) hPi.le) hsum
      (fun j _ => Set.mem_Ioi.2 (hD j))
    simp only [smul_eq_mul] at this
    convert this using 2
    simp only [w', P, sum_div]
    exact sum_congr rfl fun j _ => by ring
  -- `∑_j w_j D_j log D_j ≥ 0` (Gibbs)
  have kl : ∀ j, w j * D A w j - w j ≤ w j * D A w j * Real.log (D A w j) := fun j => by
    have h := mul_le_mul_of_nonneg_left (one_sub_inv_le_log_of_pos (hD j))
      (mul_nonneg (hw.1 j) (hD j).le)
    rwa [mul_sub, mul_one, mul_assoc, mul_inv_cancel₀ (hD j).ne', mul_one] at h
  have h1 : 0 ≤ ∑ j, w j * D A w j * Real.log (D A w j) := by
    have := sum_le_sum fun j (_ : j ∈ univ) => kl j
    rwa [sum_sub_distrib, normalization hn hA hw, hw.2, sub_self] at this
  have swap : ∀ L : Fin m → ℝ, ∑ j, w j * D A w j * L j
      = 1 / n * ∑ i, ∑ j, A i j * w j / P A w i * L j := fun L => by
    simp only [D, mul_sum, sum_mul]
    rw [sum_comm]
    exact sum_congr rfl fun i _ => sum_congr rfl fun j _ => by ring
  have h2 := mul_le_mul_of_nonneg_left (sum_le_sum fun i (_ : i ∈ univ) => key i)
    (show (0 : ℝ) ≤ 1 / n by positivity)
  have h3 : ell A w' - ell A w
      = 1 / n * ∑ i, (Real.log (P A w' i) - Real.log (P A w i)) := by
    simp only [ell, sum_sub_distrib]; ring
  linarith [swap fun j => Real.log (D A w j)]

/-- O2 (moment bounds): for a probability vector `q`, `|a| ≤ Amax`, `-1 ≤ b ≤ 0`,
`μ = ∑ q a`: third-moment, variance and covariance bounds. -/
theorem moment_bounds {k : ℕ} {q a b : Fin k → ℝ} (hq : Simplex q) {Amax μ : ℝ}
    (ha : ∀ j, |a j| ≤ Amax) (hb0 : ∀ j, -1 ≤ b j) (hb1 : ∀ j, b j ≤ 0)
    (hμ : μ = ∑ j, q j * a j) :
    |∑ j, q j * (a j - μ) ^ 3| ≤ 2 * Amax * ∑ j, q j * (a j - μ) ^ 2 ∧
    ∑ j, q j * (a j - μ) ^ 2 ≤ Amax ^ 2 ∧
    |∑ j, q j * (a j - μ) * b j| ≤ Amax / 2 := by
  have hqa : ∀ j, |q j| = q j := fun j => abs_of_nonneg (hq.1 j)
  have hμA : |μ| ≤ Amax := by
    rw [hμ]
    calc |∑ j, q j * a j| ≤ ∑ j, |q j * a j| := abs_sum_le_sum_abs _ _
      _ ≤ ∑ j, q j * Amax := sum_le_sum fun j _ => by
          rw [abs_mul, hqa]; exact mul_le_mul_of_nonneg_left (ha j) (hq.1 j)
      _ = Amax := by rw [← sum_mul, hq.2, one_mul]
  have hA0 : 0 ≤ Amax := (abs_nonneg _).trans hμA
  have hdev : ∀ j, |a j - μ| ≤ 2 * Amax := fun j => by
    have := abs_le.1 (ha j); have := abs_le.1 hμA
    exact abs_le.2 ⟨by linarith, by linarith⟩
  have hsq : ∀ L : ℝ, ∀ d : Fin k → ℝ, ∑ j, q j * (d j - L) ^ 2
      = ∑ j, q j * d j ^ 2 - 2 * L * ∑ j, q j * d j + L ^ 2 * ∑ j, q j := fun L d => by
    rw [mul_sum, mul_sum, ← sum_sub_distrib, ← sum_add_distrib]
    exact sum_congr rfl fun j _ => by ring
  set V := ∑ j, q j * (a j - μ) ^ 2 with hV
  have hVle : V ≤ Amax ^ 2 := by
    have e := hsq μ a
    rw [← hμ, hq.2] at e
    have : ∑ j, q j * a j ^ 2 ≤ ∑ j, q j * Amax ^ 2 := sum_le_sum fun j _ => by
      have := abs_le.1 (ha j)
      exact mul_le_mul_of_nonneg_left (by nlinarith) (hq.1 j)
    rw [← sum_mul, hq.2, one_mul] at this
    nlinarith [sq_nonneg μ]
  refine ⟨?_, hVle, ?_⟩
  · calc |∑ j, q j * (a j - μ) ^ 3| ≤ ∑ j, |q j * (a j - μ) ^ 3| := abs_sum_le_sum_abs _ _
      _ = ∑ j, q j * (a j - μ) ^ 2 * |a j - μ| := sum_congr rfl fun j _ => by
          rw [abs_mul, hqa, abs_pow, pow_succ, ← sq_abs (a j - μ)]; ring
      _ ≤ ∑ j, q j * (a j - μ) ^ 2 * (2 * Amax) := sum_le_sum fun j _ =>
          mul_le_mul_of_nonneg_left (hdev j) (mul_nonneg (hq.1 j) (sq_nonneg _))
      _ = 2 * Amax * V := by rw [← sum_mul, mul_comm]
  · set S := ∑ j, q j * |a j - μ| with hS
    have hS2 : S ^ 2 ≤ V := by
      have e := hsq S (fun j => |a j - μ|)
      simp only [sq_abs, hq.2] at e
      have : 0 ≤ ∑ j, q j * (|a j - μ| - S) ^ 2 :=
        sum_nonneg fun j _ => mul_nonneg (hq.1 j) (sq_nonneg _)
      rw [← hV, ← hS] at e
      nlinarith
    have hS0 : 0 ≤ S := sum_nonneg fun j _ => mul_nonneg (hq.1 j) (abs_nonneg _)
    have hSA : S ≤ Amax := by nlinarith
    have hc : ∑ j, q j * (a j - μ) = 0 := by
      simp only [mul_sub, sum_sub_distrib, ← sum_mul, hq.2, one_mul, ← hμ, sub_self]
    have e : ∑ j, q j * (a j - μ) * b j = ∑ j, q j * (a j - μ) * (b j + 1 / 2) := by
      simp only [mul_add, sum_add_distrib, ← sum_mul, hc, zero_mul, add_zero]
    rw [e]
    calc |∑ j, q j * (a j - μ) * (b j + 1 / 2)|
        ≤ ∑ j, |q j * (a j - μ) * (b j + 1 / 2)| := abs_sum_le_sum_abs _ _
      _ ≤ ∑ j, q j * |a j - μ| * (1 / 2) := sum_le_sum fun j _ => by
          rw [abs_mul, abs_mul, hqa]
          refine mul_le_mul_of_nonneg_left ?_ (mul_nonneg (hq.1 j) (abs_nonneg _))
          exact abs_le.2 ⟨by linarith [hb0 j], by linarith [hb1 j]⟩
      _ = S / 2 := by rw [← sum_mul]; ring
      _ ≤ Amax / 2 := by linarith

end Npmle

end
