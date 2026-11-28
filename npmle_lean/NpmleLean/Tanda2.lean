import NpmleLean.Tanda1

/-!
# Tanda 2: Frank–Wolfe rate, third derivative, `n` atoms, grid neighbours, box, EM pieces

* M1 (`prop:fw`): Frank–Wolfe rate `2κ²/(t+2)` and `κ ≤ e^{2L²}`.
* M5 (`sec:pdhg`, "Aceleración"): the box `ν_i ≤ 1/max_j A_ij` does not change the dual optimum
  nor the saddle points.
* M4 (`sec:pdhg`, "Identificación del soporte"): grid neighbours of an atom have
  `1 - D = O(ε²)`.
* M2 (`prop:tercera`): third derivative of `ℓ̃` along a unit direction.
* M3 (`prop:atomosn`, second sentence): an NPMLE with at most `n` atoms exists, any dimension.
* M6: (a) EM Jacobian eigenvalues `> -1` (`teo:local`(C), spectral inequality); (b) repeated
  atom gives a singular Hessian (`sec:kfijo`); (c) the EM position step does not decrease `ℓ`.
-/

open Finset Filter Topology MeasureTheory

noncomputable section

set_option linter.unusedSectionVars false

namespace Npmle

variable {n m : ℕ}

/-! ### A Taylor bound -/

/-- Taylor upper bound: if `g' = g1` and `g1' = g2 ≤ C` on `[0, h]`, then
`g h ≤ g 0 + h g1(0) + C h² / 2`. -/
lemma taylor_upper {g g1 g2 : ℝ → ℝ} {C h : ℝ} (hh : 0 ≤ h)
    (hg : ∀ s ∈ Set.Icc 0 h, HasDerivAt g (g1 s) s)
    (hg1 : ∀ s ∈ Set.Icc 0 h, HasDerivAt g1 (g2 s) s)
    (hC : ∀ s ∈ Set.Icc 0 h, g2 s ≤ C) :
    g h ≤ g 0 + h * g1 0 + C * h ^ 2 / 2 := by
  have k1 : ∀ s ∈ Set.Icc 0 h, HasDerivAt (fun s => g1 s - g1 0 - C * s) (g2 s - C) s :=
    fun s hs => (((hg1 s hs).sub_const _).sub ((hasDerivAt_id s).const_mul C)).congr_deriv
      (by simp)
  have a1 : AntitoneOn (fun s => g1 s - g1 0 - C * s) (Set.Icc 0 h) :=
    antitoneOn_of_deriv_nonpos (convex_Icc 0 h)
      (fun s hs => (k1 s hs).continuousAt.continuousWithinAt)
      (fun s hs => (k1 s (interior_subset hs)).differentiableAt.differentiableWithinAt)
      (fun s hs => by
        rw [(k1 s (interior_subset hs)).deriv]; linarith [hC s (interior_subset hs)])
  have k2 : ∀ s ∈ Set.Icc 0 h, HasDerivAt (fun s => g s - g 0 - s * g1 0 - C * s ^ 2 / 2)
      (g1 s - g1 0 - C * s) s := fun s hs => by
    refine ((((hg s hs).sub_const (g 0)).sub ((hasDerivAt_id' s).mul_const (g1 0))).sub
      (((hasDerivAt_pow 2 s).const_mul C).div_const 2)).congr_deriv ?_
    push_cast; ring
  have a2 : AntitoneOn (fun s => g s - g 0 - s * g1 0 - C * s ^ 2 / 2) (Set.Icc 0 h) :=
    antitoneOn_of_deriv_nonpos (convex_Icc 0 h)
      (fun s hs => (k2 s hs).continuousAt.continuousWithinAt)
      (fun s hs => (k2 s (interior_subset hs)).differentiableAt.differentiableWithinAt)
      (fun s hs => by
        rw [(k2 s (interior_subset hs)).deriv]
        have hs' := interior_subset hs
        have := a1 ⟨le_rfl, hh⟩ hs' hs'.1
        simp only [sub_self, mul_zero] at this
        linarith)
  have := a2 ⟨le_rfl, hh⟩ ⟨hh, le_rfl⟩ hh
  simp only [sub_self, zero_mul, ne_eq, OfNat.ofNat_ne_zero, not_false_eq_true, zero_pow,
    mul_zero, zero_div] at this
  linarith

/-! ### M1 (`prop:fw`): Frank–Wolfe -/

lemma P_sub (A : Fin n → Fin m → ℝ) (u w : Fin m → ℝ) (i : Fin n) :
    P A (u - w) i = P A u i - P A w i := by
  simp only [P, Pi.sub_apply, mul_sub, sum_sub_distrib]

lemma P_single (A : Fin n → Fin m → ℝ) (j : Fin m) (i : Fin n) :
    P A (Pi.single j 1) i = A i j := by
  simp [P, Pi.single_apply]

lemma simplex_single (j : Fin m) : Simplex (Pi.single j (1 : ℝ) : Fin m → ℝ) :=
  ⟨fun k => by simp only [Pi.single_apply]; split_ifs <;> norm_num, by simp⟩

/-- If `A_ij ≤ (1 + κ) A_ij'` for all `j, j'`, then `|A_ij - P(w)_i| ≤ κ P(ξ)_i` for `w, ξ` in
the simplex (row-wise curvature bound of `prop:fw`). -/
lemma abs_P_dir_le {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j) {κ : ℝ}
    (hκ : ∀ i j j', A i j ≤ (1 + κ) * A i j') {w ξ : Fin m → ℝ} (hw : Simplex w)
    (hξ : Simplex ξ) (j : Fin m) (i : Fin n) :
    |A i j - P A w i| ≤ κ * P A ξ i := by
  obtain ⟨jlo, -, hlo⟩ := exists_min_image univ (A i) ⟨j, mem_univ _⟩
  obtain ⟨jhi, -, hhi⟩ := exists_max_image univ (A i) ⟨j, mem_univ _⟩
  have hκ0 : 0 ≤ κ := by
    have h := hκ i j j
    have := hA i j
    nlinarith
  have hd : ∀ a b, |A i a - A i b| ≤ κ * A i jlo := fun a b => by
    have h1 := hκ i jhi jlo
    rw [abs_le]
    constructor <;> nlinarith [hlo a (mem_univ _), hlo b (mem_univ _), hhi a (mem_univ _),
      hhi b (mem_univ _)]
  have e : A i j - P A w i = ∑ l, w l * (A i j - A i l) := by
    simp only [P, mul_sub, sum_sub_distrib, ← sum_mul, hw.2, one_mul]
    congr 1
    exact sum_congr rfl fun l _ => mul_comm _ _
  have hlow : A i jlo ≤ P A ξ i := by
    calc A i jlo = ∑ l, A i jlo * ξ l := by rw [← mul_sum, hξ.2, mul_one]
      _ ≤ P A ξ i := sum_le_sum fun l _ =>
          mul_le_mul_of_nonneg_right (hlo l (mem_univ _)) (hξ.1 l)
  rw [e]
  calc |∑ l, w l * (A i j - A i l)| ≤ ∑ l, |w l * (A i j - A i l)| := abs_sum_le_sum_abs _ _
    _ ≤ ∑ l, w l * (κ * A i jlo) := sum_le_sum fun l _ => by
        rw [abs_mul, abs_of_nonneg (hw.1 l)]
        exact mul_le_mul_of_nonneg_left (hd j l) (hw.1 l)
    _ = κ * A i jlo := by rw [← sum_mul, hw.2, one_mul]
    _ ≤ κ * P A ξ i := mul_le_mul_of_nonneg_left hlow hκ0

/-- One Frank–Wolfe step (`prop:fw`, recursion): for `w` in the simplex, `j` maximizing `D(w)`,
`γ ∈ [0,1]` and every `w'` in the simplex, `h⁺ ≤ (1 - γ) h + γ² κ² / 2`, where
`h = ℓ(w') - ℓ(w)` and `h⁺ = ℓ(w') - ℓ((1-γ) w + γ e_j)`. -/
theorem fw_one_step (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j) {κ : ℝ}
    (hκ : ∀ i j j', A i j ≤ (1 + κ) * A i j') {w : Fin m → ℝ} (hw : Simplex w) {j : Fin m}
    (hj : ∀ l, D A w l ≤ D A w j) {γ : ℝ} (hγ0 : 0 ≤ γ) (hγ1 : γ ≤ 1) {w' : Fin m → ℝ}
    (hw' : Simplex w') :
    ell A w' - ell A ((1 - γ) • w + γ • Pi.single j 1)
      ≤ (1 - γ) * (ell A w' - ell A w) + γ ^ 2 * κ ^ 2 / 2 := by
  have hn0 : (0 : ℝ) < n := by exact_mod_cast hn
  set e : Fin m → ℝ := Pi.single j 1 with he
  set v : Fin m → ℝ := e - w with hv
  have hline : ∀ s : ℝ, w + s • v = (1 - s) • w + s • e := fun s => by
    ext l; simp only [hv, Pi.add_apply, Pi.smul_apply, Pi.sub_apply, smul_eq_mul]; ring
  have hsimp : ∀ s ∈ Set.Icc (0 : ℝ) 1, Simplex (w + s • v) := fun s hs => by
    rw [hline]; exact hw.combo (simplex_single j) hs.1 hs.2
  have hpos : ∀ s ∈ Set.Icc (0 : ℝ) 1, ∀ i, 0 < P A (w + s • v) i := fun s hs i =>
    P_pos hA (hsimp s hs) i
  have hPv : ∀ i, P A v i = A i j - P A w i := fun i => by rw [hv, P_sub, he, P_single]
  have hT := taylor_upper (g := fun s => -∑ i, Real.log (P A (w + s • v) i))
    (g1 := fun s => -∑ i, P A v i / P A (w + s • v) i)
    (g2 := fun s => ∑ i, (P A v i / P A (w + s • v) i) ^ 2) (C := n * κ ^ 2) hγ0
    (fun s hs => (sc_ell_line A w v s (hpos s ⟨hs.1, hs.2.trans hγ1⟩)).1)
    (fun s hs => (sc_ell_line A w v s (hpos s ⟨hs.1, hs.2.trans hγ1⟩)).2.1)
    (fun s hs => by
      have hs' : s ∈ Set.Icc (0 : ℝ) 1 := ⟨hs.1, hs.2.trans hγ1⟩
      calc ∑ i, (P A v i / P A (w + s • v) i) ^ 2 ≤ ∑ _i : Fin n, κ ^ 2 :=
            sum_le_sum fun i _ => by
              have hP := hpos s hs' i
              have h1 : |P A v i / P A (w + s • v) i| ≤ κ := by
                rw [abs_div, abs_of_pos hP, div_le_iff₀ hP, hPv]
                exact abs_P_dir_le hA hκ hw (hsimp s hs') j i
              rw [← sq_abs]
              exact pow_le_pow_left₀ (abs_nonneg _) h1 2
        _ = n * κ ^ 2 := by simp)
  simp only [zero_smul, add_zero] at hT
  rw [hline] at hT
  -- translate to `ℓ`
  have hell : ∀ u : Fin m → ℝ, ∑ i, Real.log (P A u i) = n * ell A u := fun u => by
    simp only [ell]; field_simp
  have hD : ∑ i, P A v i / P A w i = n * (D A w j - 1) := by
    have hP := fun i => (P_pos hA hw i).ne'
    simp only [hPv, sub_div, fun i => div_self (hP i), sum_sub_distrib, sum_const, card_univ,
      Fintype.card_fin, nsmul_eq_mul, mul_one, D]
    field_simp
  rw [hell, hell, hD] at hT
  have hgap := gap_bound_lin hn hA hw hw' hj
  have h1 : γ * (ell A w' - ell A w) ≤ γ * (D A w j - 1) := mul_le_mul_of_nonneg_left hgap hγ0
  have h2 : ell A w - ell A ((1 - γ) • w + γ • e) ≤ -(γ * (D A w j - 1)) + γ ^ 2 * κ ^ 2 / 2 := by
    have : n * (ell A w - ell A ((1 - γ) • w + γ • e))
        ≤ n * (-(γ * (D A w j - 1)) + γ ^ 2 * κ ^ 2 / 2) := by nlinarith
    exact le_of_mul_le_mul_left this hn0
  linarith

/-- Frank–Wolfe step size `γ_t = 2/(t+2)`. -/
def fwGamma (t : ℕ) : ℝ := 2 / ((t : ℝ) + 2)

/-- Frank–Wolfe iterates (Algorithm `alg:fw`, without the stopping test) started at `w0`, with
`choice w` the index of the vertex selected at `w` (in the theorems: any maximizer of `D(w)`):
`w_{t+1} = (1 - γ_t) w_t + γ_t e_{choice(w_t)}`. -/
def fwIter (choice : (Fin m → ℝ) → Fin m) (w0 : Fin m → ℝ) : ℕ → (Fin m → ℝ)
  | 0 => w0
  | t + 1 => (1 - fwGamma t) • fwIter choice w0 t + fwGamma t • Pi.single (choice (fwIter choice w0 t)) 1

lemma fwGamma_nonneg (t : ℕ) : 0 ≤ fwGamma t := by unfold fwGamma; positivity

lemma fwGamma_le_one (t : ℕ) : fwGamma t ≤ 1 := by
  unfold fwGamma; rw [div_le_one (by positivity)]; have : (0 : ℝ) ≤ t := t.cast_nonneg; linarith

lemma fwIter_simplex (choice : (Fin m → ℝ) → Fin m) {w0 : Fin m → ℝ} (h0 : Simplex w0) :
    ∀ t, Simplex (fwIter choice w0 t)
  | 0 => h0
  | t + 1 => (fwIter_simplex choice h0 t).combo (simplex_single _) (fwGamma_nonneg t)
      (fwGamma_le_one t)

/-- M1 (`prop:fw`, rate): let `A > 0`, `n > 0`, and `κ` with `A_ij ≤ (1 + κ) A_ij'` for all
`i, j, j'` (i.e. `κ ≥ max_i (max_j A_ij / min_j A_ij - 1)`). For every choice function selecting
a maximizer of `D(w)` and every starting vertex `e_{j₀}`, the Frank–Wolfe iterates with
`γ_t = 2/(t+2)` satisfy `ℓ(w') - ℓ(w_t) ≤ 2κ²/(t+2)` for all `t ≥ 1` and every `w'` in the
simplex (in particular every maximizer `wh`). -/
theorem fw_rate (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j) {κ : ℝ}
    (hκ : ∀ i j j', A i j ≤ (1 + κ) * A i j') (choice : (Fin m → ℝ) → Fin m)
    (hchoice : ∀ w l, D A w l ≤ D A w (choice w)) (j₀ : Fin m) :
    ∀ t, 1 ≤ t → ∀ w', Simplex w' →
      ell A w' - ell A (fwIter choice (Pi.single j₀ 1) t) ≤ 2 * κ ^ 2 / ((t : ℝ) + 2) := by
  have hsx := fwIter_simplex choice (simplex_single j₀)
  have step : ∀ t w', Simplex w' →
      ell A w' - ell A (fwIter choice (Pi.single j₀ 1) (t + 1))
        ≤ (1 - fwGamma t) * (ell A w' - ell A (fwIter choice (Pi.single j₀ 1) t))
          + fwGamma t ^ 2 * κ ^ 2 / 2 := fun t w' hw' =>
    fw_one_step hn hA hκ (hsx t) (hchoice _) (fwGamma_nonneg t) (fwGamma_le_one t) hw'
  intro t ht
  induction t, ht using Nat.le_induction with
  | base =>
    intro w' hw'
    have h := step 0 w' hw'
    simp only [fwGamma, Nat.cast_zero, zero_add, div_self (two_ne_zero' ℝ), sub_self,
      zero_mul, one_pow, one_mul] at h
    have : κ ^ 2 / 2 ≤ 2 * κ ^ 2 / ((1 : ℕ) + 2 : ℝ) := by
      norm_num; nlinarith [sq_nonneg κ]
    linarith
  | succ t ht ih =>
    intro w' hw'
    have h := step t w' hw'
    have hih := ih w' hw'
    have ht0 : (1 : ℝ) ≤ t := by exact_mod_cast ht
    have hg : 0 ≤ 1 - fwGamma t := sub_nonneg.2 (fwGamma_le_one t)
    have h2 := mul_le_mul_of_nonneg_left hih hg
    have key : (1 - fwGamma t) * (2 * κ ^ 2 / ((t : ℝ) + 2)) + fwGamma t ^ 2 * κ ^ 2 / 2
        ≤ 2 * κ ^ 2 / (((t + 1 : ℕ) : ℝ) + 2) := by
      simp only [fwGamma, Nat.cast_add, Nat.cast_one]
      have ht2 : (0 : ℝ) < t + 2 := by linarith
      have e : (1 - 2 / ((t : ℝ) + 2)) * (2 * κ ^ 2 / ((t : ℝ) + 2))
          + (2 / ((t : ℝ) + 2)) ^ 2 * κ ^ 2 / 2 = 2 * κ ^ 2 * (t + 1) / ((t : ℝ) + 2) ^ 2 := by
        field_simp; ring
      rw [e, div_le_div_iff₀ (by positivity) (by linarith)]
      nlinarith [sq_nonneg κ]
    linarith

/-- `κ = max_i (max_j A_ij / min_j A_ij - 1)` of `prop:fw` (needs `n, m > 0`). -/
def fwKappa (hn : 0 < n) (hm : 0 < m) (A : Fin n → Fin m → ℝ) : ℝ :=
  univ.sup' ⟨⟨0, hn⟩, mem_univ _⟩ fun i =>
    univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i) / univ.inf' ⟨⟨0, hm⟩, mem_univ _⟩ (A i) - 1

/-- The exact `κ` of `prop:fw` satisfies the hypothesis of `fw_rate`. -/
lemma le_fwKappa (hn : 0 < n) (hm : 0 < m) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j) :
    ∀ i j j', A i j ≤ (1 + fwKappa hn hm A) * A i j' := by
  intro i j j'
  set hi := univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)
  set lo := univ.inf' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)
  have hlo : 0 < lo := by
    obtain ⟨l, -, hl⟩ := exists_mem_eq_inf' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)
    change 0 < univ.inf' _ (A i); rw [hl]; exact hA i l
  have h1 : hi / lo - 1 ≤ fwKappa hn hm A :=
    le_sup' (fun i => univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i) /
      univ.inf' ⟨⟨0, hm⟩, mem_univ _⟩ (A i) - 1) (mem_univ i)
  have h2 : A i j ≤ hi := le_sup' (A i) (mem_univ j)
  have h3 : lo ≤ A i j' := inf'_le (A i) (mem_univ j')
  have h4 : hi / lo * A i j' ≤ (1 + fwKappa hn hm A) * A i j' :=
    mul_le_mul_of_nonneg_right (by linarith) (hA i j').le
  have h5 : hi ≤ hi / lo * A i j' := by
    rw [div_mul_eq_mul_div, le_div_iff₀ hlo]
    exact mul_le_mul_of_nonneg_left h3 ((hA i j).le.trans h2)
  linarith

/-- M1 (`prop:fw`, as stated): with `κ = max_i (max_j A_ij / min_j A_ij - 1)`, `A > 0`,
`n, m > 0`, every argmax choice and every starting vertex, `ℓ(w') - ℓ(w_t) ≤ 2κ²/(t+2)` for all
`t ≥ 1` and all `w'` in the simplex. -/
theorem fw_rate_kappa (hn : 0 < n) (hm : 0 < m) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    (choice : (Fin m → ℝ) → Fin m) (hchoice : ∀ w l, D A w l ≤ D A w (choice w)) (j₀ : Fin m) :
    ∀ t, 1 ≤ t → ∀ w', Simplex w' →
      ell A w' - ell A (fwIter choice (Pi.single j₀ 1) t)
        ≤ 2 * fwKappa hn hm A ^ 2 / ((t : ℝ) + 2) :=
  fw_rate hn hA (le_fwKappa hn hm hA) choice hchoice j₀

/-- Gaussian kernel ratio: if `‖b‖ ≤ R` then `φ(a) ≤ e^{R²/2} φ(b)`. -/
lemma φ_le_exp_mul {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] (a b : E) {R : ℝ}
    (hb : ‖b‖ ≤ R) :
    Meas.φ a ≤ Real.exp (R ^ 2 / 2) * Meas.φ b := by
  unfold Meas.φ
  have h0 := Meas.kc_pos (E := E)
  have hb' : ‖b‖ ^ 2 ≤ R ^ 2 := pow_le_pow_left₀ (norm_nonneg _) hb 2
  rw [mul_left_comm, ← Real.exp_add]
  refine mul_le_mul_of_nonneg_left (Real.exp_le_exp.2 ?_) h0.le
  nlinarith [sq_nonneg ‖a‖]

/-- M1 (`prop:fw`, last sentence, any dimension): if `‖x_i - y_j‖ ≤ R` for all `i, j`, the kernel
matrix `A_ij = φ(x_i - y_j)` has `κ ≤ e^{R²/2} - 1`. -/
theorem fwKappa_Akern_le {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] (hn : 0 < n) (hm : 0 < m)
    (x : Fin n → E) (y : Fin m → E) {R : ℝ} (hR : ∀ i j, ‖x i - y j‖ ≤ R) :
    fwKappa hn hm (Meas.Akern x y) ≤ Real.exp (R ^ 2 / 2) - 1 := by
  refine sup'_le _ _ fun i _ => ?_
  have hpos : ∀ j, 0 < Meas.Akern x y i j := fun j => Meas.φ_pos _
  obtain ⟨jh, -, hjh⟩ := exists_mem_eq_sup' ⟨⟨0, hm⟩, mem_univ _⟩ (Meas.Akern x y i)
  obtain ⟨jl, -, hjl⟩ := exists_mem_eq_inf' ⟨⟨0, hm⟩, mem_univ _⟩ (Meas.Akern x y i)
  rw [hjh, hjl, sub_le_sub_iff_right, div_le_iff₀ (hpos jl)]
  exact φ_le_exp_mul _ _ (hR i jl)

/-- M1 (`prop:fw`, last sentence, `d = 1`): for data and grid in `[-L, L]`, `κ ≤ e^{2L²}`
(in fact `κ ≤ e^{2L²} - 1`). -/
theorem fwKappa_Akern_le_real (hn : 0 < n) (hm : 0 < m) (x : Fin n → ℝ) (y : Fin m → ℝ) {L : ℝ}
    (hx : ∀ i, |x i| ≤ L) (hy : ∀ j, |y j| ≤ L) :
    fwKappa hn hm (Meas.Akern x y) ≤ Real.exp (2 * L ^ 2) - 1 ∧
      fwKappa hn hm (Meas.Akern x y) ≤ Real.exp (2 * L ^ 2) := by
  have h := fwKappa_Akern_le hn hm x y (R := 2 * L) fun i j => by
    rw [Real.norm_eq_abs]
    calc |x i - y j| ≤ |x i| + |y j| := abs_sub _ _
      _ ≤ 2 * L := by linarith [hx i, hy j]
  have e : (2 * L) ^ 2 / 2 = 2 * L ^ 2 := by ring
  rw [e] at h
  exact ⟨h, by linarith⟩

/-! ### M5 (`sec:pdhg`, "Aceleración"): the box `ν_i ≤ 1/max_j A_ij` -/

/-- M5(a): every dual-feasible `ν` (`ν > 0`, `Aᵀν ≤ 1`) satisfies `ν_i A_ij ≤ 1` for all `i, j`,
i.e. `ν_i max_j A_ij ≤ 1` and `ν_i ≤ 1/max_j A_ij` (`m > 0`); it lies in the box `nuBox` of
`strongConvexOn_Fstar`. -/
theorem dualFeas_box (hm : 0 < m) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {ν : Fin n → ℝ} (hν : DualFeas A ν) :
    (∀ i j, ν i * A i j ≤ 1) ∧
    (∀ i, ν i * univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i) ≤ 1 ∧
      ν i ≤ 1 / univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)) ∧
    WithLp.toLp 2 ν ∈ nuBox (fun i => univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)) := by
  have h1 : ∀ i j, ν i * A i j ≤ 1 := fun i j => by
    have := single_le_sum (f := fun i' => A i' j * ν i')
      (fun i' _ => (mul_pos (hA i' j) (hν.1 i')).le) (mem_univ i)
    linarith [hν.2 j, mul_comm (ν i) (A i j)]
  have h2 : ∀ i, ν i * univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i) ≤ 1 ∧
      ν i ≤ 1 / univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i) := fun i => by
    obtain ⟨j, -, hj⟩ := exists_mem_eq_sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)
    rw [hj]
    exact ⟨h1 i j, by rw [le_div_iff₀ (hA i j)]; exact h1 i j⟩
  exact ⟨h1, h2, fun i => ⟨hν.1 i, (h2 i).2⟩⟩

/-- M5(b): for `n ≥ 2` the box constraint is never active at a dual-feasible point:
`ν_i A_ij < 1` for all `i, j`, hence `ν_i < 1/max_j A_ij`. -/
theorem dualFeas_box_strict (hn : 2 ≤ n) (hm : 0 < m) {A : Fin n → Fin m → ℝ}
    (hA : ∀ i j, 0 < A i j) {ν : Fin n → ℝ} (hν : DualFeas A ν) :
    (∀ i j, ν i * A i j < 1) ∧ ∀ i, ν i < 1 / univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i) := by
  have h1 : ∀ i j, ν i * A i j < 1 := fun i j => by
    obtain ⟨i', hi'⟩ := Fintype.exists_ne_of_one_lt_card (by simp; omega) i
    have hpos : ∀ l, 0 ≤ A l j * ν l := fun l => (mul_pos (hA l j) (hν.1 l)).le
    have h := add_sum_erase univ (fun l => A l j * ν l) (mem_univ i)
    have h' := single_le_sum (f := fun l => A l j * ν l) (fun l _ => hpos l)
      (mem_erase.2 ⟨hi', mem_univ i'⟩)
    have := mul_pos (hA i' j) (hν.1 i')
    linarith [hν.2 j, mul_comm (ν i) (A i j)]
  refine ⟨h1, fun i => ?_⟩
  obtain ⟨j, -, hj⟩ := exists_mem_eq_sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)
  rw [hj, lt_div_iff₀ (hA i j)]
  exact h1 i j

/-- M5(c): adding the box does not change the dual problem: `ν` is dual optimal iff it is
optimal for the dual restricted to the box `0 < ν_i ≤ 1/max_j A_ij`. -/
theorem dualOpt_iff_box (hm : 0 < m) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    (ν : Fin n → ℝ) :
    DualOpt A ν ↔ (DualFeas A ν ∧ (∀ i, ν i ≤ 1 / univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)) ∧
      ∀ ν', DualFeas A ν' → (∀ i, ν' i ≤ 1 / univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)) →
        dualVal ν' ≤ dualVal ν) := by
  constructor
  · rintro ⟨hf, hopt⟩
    exact ⟨hf, fun i => ((dualFeas_box hm hA hf).2.1 i).2, fun ν' hν' _ => hopt ν' hν'⟩
  · rintro ⟨hf, -, hopt⟩
    exact ⟨hf, fun ν' hν' => hopt ν' hν' fun i => ((dualFeas_box hm hA hν').2.1 i).2⟩

/-- The saddle function of `eq:silla`: `L(w, ν) = 1 + (1/n) ∑ log(n ν_i) - νᵀ A w`. -/
def saddleL (A : Fin n → Fin m → ℝ) (w : Fin m → ℝ) (ν : Fin n → ℝ) : ℝ :=
  1 + 1 / n * ∑ i, Real.log (n * ν i) - ∑ i, ν i * P A w i

/-- `(w, ν)` is a saddle point of `L` on `Δ_m × N` (min in `w`, max in `ν`). -/
def IsSaddleOn (A : Fin n → Fin m → ℝ) (N : Set (Fin n → ℝ)) (w : Fin m → ℝ) (ν : Fin n → ℝ) :
    Prop :=
  Simplex w ∧ ν ∈ N ∧ (∀ ν' ∈ N, saddleL A w ν' ≤ saddleL A w ν) ∧
    ∀ w', Simplex w' → saddleL A w ν ≤ saddleL A w' ν

/-- For fixed `w` (with `P(w) > 0`), `ν ↦ L(w, ν)` on `ν > 0` has the unique maximizer
`ν_i = 1/(n P(w)_i)`. -/
lemma saddleL_max (hn : 0 < n) {A : Fin n → Fin m → ℝ} {w : Fin m → ℝ}
    (hP : ∀ i, 0 < P A w i) {ν : Fin n → ℝ} (hν : ∀ i, 0 < ν i) :
    saddleL A w ν ≤ saddleL A w (fun i => 1 / (n * P A w i)) ∧
    (ν ≠ (fun i => 1 / (n * P A w i)) →
      saddleL A w ν < saddleL A w (fun i => 1 / (n * P A w i))) := by
  have hn0 : (0 : ℝ) < n := by exact_mod_cast hn
  set f : Fin n → ℝ → ℝ := fun i t => 1 / n * Real.log (n * t) - t * P A w i
  have hS : ∀ μ : Fin n → ℝ, saddleL A w μ = 1 + ∑ i, f i (μ i) := fun μ => by
    simp only [saddleL, f, sum_sub_distrib, mul_sum]; ring
  have key : ∀ i t, 0 < t → f i t ≤ f i (1 / (n * P A w i)) ∧
      (t ≠ 1 / (n * P A w i) → f i t < f i (1 / (n * P A w i))) := fun i t ht => by
    have hPi := hP i
    have hx : 0 < n * t * P A w i := by positivity
    have e : f i (1 / (n * P A w i)) - f i t = 1 / n * ((n * t * P A w i - 1)
        - Real.log (n * t * P A w i)) := by
      simp only [f]
      rw [show (n : ℝ) * (1 / (n * P A w i)) = (P A w i)⁻¹ by field_simp, Real.log_inv,
        show n * t * P A w i = (n * t) * P A w i by ring,
        Real.log_mul (by positivity) hPi.ne']
      field_simp
      ring
    constructor
    · have := Real.log_le_sub_one_of_pos hx
      have : 0 ≤ f i (1 / (n * P A w i)) - f i t := by rw [e]; positivity
      linarith
    · intro hne
      have hne' : n * t * P A w i ≠ 1 := by
        intro h; apply hne; field_simp; linarith
      have := Real.log_lt_sub_one_of_pos hx hne'
      have : 0 < f i (1 / (n * P A w i)) - f i t := by
        rw [e]; exact mul_pos (by positivity) (by linarith)
      linarith
  refine ⟨?_, fun hne => ?_⟩
  · rw [hS, hS]
    exact (add_le_add_iff_left 1).2 (sum_le_sum fun i _ => (key i _ (hν i)).1)
  · obtain ⟨i, hi⟩ := Function.ne_iff.1 hne
    rw [hS, hS]
    exact (add_lt_add_iff_left 1).2 (sum_lt_sum (fun i _ => (key i _ (hν i)).1)
      ⟨i, mem_univ _, (key i _ (hν i)).2 hi⟩)

/-- `ν ↦ L(w, ν)` is concave on `ν > 0`. -/
lemma saddleL_concave {A : Fin n → Fin m → ℝ} (w : Fin m → ℝ) {ν ν' : Fin n → ℝ}
    (hν : ∀ i, 0 < ν i) (hν' : ∀ i, 0 < ν' i) {t : ℝ} (ht0 : 0 ≤ t) (ht1 : t ≤ 1) :
    (1 - t) * saddleL A w ν + t * saddleL A w ν'
      ≤ saddleL A w (fun i => (1 - t) * ν i + t * ν' i) := by
  have hlog : ∀ i, (1 - t) * Real.log (n * ν i) + t * Real.log (n * ν' i)
      ≤ Real.log (n * ((1 - t) * ν i + t * ν' i)) := fun i => by
    rcases Nat.eq_zero_or_pos n with h | h
    · subst h; simp
    have hn0 : (0 : ℝ) < n := by exact_mod_cast h
    have := strictConcaveOn_log_Ioi.concaveOn.2 (show n * ν i ∈ Set.Ioi 0 from
      mul_pos hn0 (hν i)) (show n * ν' i ∈ Set.Ioi 0 from mul_pos hn0 (hν' i))
      (by linarith : (0 : ℝ) ≤ 1 - t) ht0 (by ring)
    simp only [smul_eq_mul] at this
    convert this using 2; ring
  have h := mul_le_mul_of_nonneg_left (sum_le_sum fun i (_ : i ∈ univ) => hlog i)
    (show (0 : ℝ) ≤ 1 / n by positivity)
  simp only [saddleL, sum_add_distrib, mul_add, ← mul_sum] at h ⊢
  have e : ∑ i, ((1 - t) * ν i + t * ν' i) * P A w i
      = (1 - t) * ∑ i, ν i * P A w i + t * ∑ i, ν' i * P A w i := by
    rw [mul_sum, mul_sum, ← sum_add_distrib]; exact sum_congr rfl fun i _ => by ring
  rw [e]
  nlinarith

/-- M5(d) (`sec:pdhg`, "Aceleración", saddle points): for `n ≥ 2`, `m > 0` and `A > 0`, `(w, ν)`
is a saddle point of `L(w, ν) = 1 + (1/n) ∑ log(n ν_i) - νᵀ A w` on `Δ_m × {ν > 0}` iff it is a
saddle point of `L` on `Δ_m × {0 < ν_i ≤ 1/max_j A_ij}`: adding the box does not change the
saddle points. -/
theorem isSaddleOn_box_iff (hn : 2 ≤ n) (hm : 0 < m) {A : Fin n → Fin m → ℝ}
    (hA : ∀ i j, 0 < A i j) (w : Fin m → ℝ) (ν : Fin n → ℝ) :
    IsSaddleOn A {ν | ∀ i, 0 < ν i} w ν ↔
      IsSaddleOn A {ν | ∀ i, 0 < ν i ∧ ν i ≤ 1 / univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)} w ν := by
  have hn1 : 0 < n := by omega
  have hn0 : (0 : ℝ) < n := by exact_mod_cast hn1
  set M : Fin n → ℝ := fun i => univ.sup' ⟨⟨0, hm⟩, mem_univ _⟩ (A i)
  -- the right inequality against vertices gives dual feasibility of `1/(n P(w))`
  have feas : ∀ w, Simplex w → (∀ w', Simplex w' →
      saddleL A w (fun i => 1 / (n * P A w i)) ≤ saddleL A w' (fun i => 1 / (n * P A w i))) →
      DualFeas A (fun i => 1 / (n * P A w i)) := fun w hw hr => by
    refine ⟨dual_of_primal_pos hn1 hA hw, fun j => ?_⟩
    have h := hr _ (simplex_single j)
    have e1 : ∑ i, 1 / (n * P A w i) * P A w i = 1 := by
      have : ∀ i, 1 / (n * P A w i) * P A w i = 1 / n := fun i => by
        field_simp [(P_pos hA hw i).ne']
      simp only [this, sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul]; field_simp
    have e2 : ∑ i, 1 / (n * P A w i) * P A (Pi.single j 1) i = ∑ i, A i j * (1 / (n * P A w i)) :=
      sum_congr rfl fun i _ => by rw [P_single]; ring
    simp only [saddleL, e1, e2] at h
    linarith
  constructor
  · rintro ⟨hw, hν, hl, hr⟩
    have hνeq : ν = fun i => 1 / (n * P A w i) := by
      by_contra hne
      have := (saddleL_max hn1 (P_pos hA hw) hν).2 hne
      linarith [hl _ fun i => dual_of_primal_pos hn1 hA hw i]
    subst hνeq
    have hf := feas w hw hr
    exact ⟨hw, fun i => ⟨hf.1 i, ((dualFeas_box hm hA hf).2.1 i).2⟩,
      fun ν' hν' => hl ν' fun i => (hν' i).1, hr⟩
  · rintro ⟨hw, hν, hl, hr⟩
    obtain ⟨wh, hwh, hmax⟩ := exists_max hm hA
    set νh : Fin n → ℝ := fun i => 1 / (n * P A wh i)
    have hνh : DualFeas A νh := ⟨dual_of_primal_pos hn1 hA hwh, strong_duality hn1 hA hwh hmax⟩
    have hνhbox : ∀ i, 0 < νh i ∧ νh i ≤ 1 / M i := fun i =>
      ⟨hνh.1 i, ((dualFeas_box hm hA hνh).2.1 i).2⟩
    -- `(wh, νh)` is a saddle point on the full domain
    have hfl : ∀ ν', (∀ i, 0 < ν' i) → saddleL A wh ν' ≤ saddleL A wh νh := fun ν' hν' =>
      (saddleL_max hn1 (P_pos hA hwh) hν').1
    have hfr : ∀ w', Simplex w' → saddleL A wh νh ≤ saddleL A w' νh := fun w' hw' => by
      have e : ∀ v : Fin m → ℝ, ∑ i, νh i * P A v i = ∑ j, v j * D A wh j := fun v => by
        rw [sum_mul_D, mul_sum]; exact sum_congr rfl fun i _ => by simp only [νh]; ring
      have h1 : ∑ j, w' j * D A wh j ≤ 1 := by
        calc ∑ j, w' j * D A wh j ≤ ∑ j, w' j * 1 := sum_le_sum fun j _ =>
              mul_le_mul_of_nonneg_left (necessity hn1 hA hwh hmax j) (hw'.1 j)
          _ = 1 := by simp [hw'.2]
      have h2 := normalization hn1 hA hwh
      simp only [saddleL, e]
      linarith
    have c1 := hl νh hνhbox
    have c2 := hr wh hwh
    have c3 := hfl ν fun i => (hν i).1
    have c4 := hfr w hw
    have hνeq : ν = νh := by
      by_contra hne
      have := (saddleL_max hn1 (P_pos hA hwh) fun i => (hν i).1).2 hne
      linarith
    subst hνeq
    refine ⟨hw, fun i => (hν i).1, fun ν' hν' => ?_, hr⟩
    -- `νh` is strictly inside the box, so its local maximality is global (concavity)
    have hstrict := (dualFeas_box_strict hn hm hA hνh).2
    have hev : ∀ᶠ t in 𝓝 (0 : ℝ), ∀ i, (1 - t) * νh i + t * ν' i < 1 / M i := by
      refine Filter.eventually_all.2 fun i => ?_
      have hc : Continuous fun t : ℝ => (1 - t) * νh i + t * ν' i := by fun_prop
      have := hc.continuousAt (x := 0) |>.eventually (gt_mem_nhds (a := 1 / M i)
        (by simpa using hstrict i))
      exact this
    obtain ⟨t, ht, ht01⟩ := ((hev.filter_mono nhdsWithin_le_nhds).and
      (Ioo_mem_nhdsGT (zero_lt_one' ℝ))).exists
    have hin : ∀ i, 0 < (1 - t) * νh i + t * ν' i ∧ (1 - t) * νh i + t * ν' i ≤ 1 / M i :=
      fun i => ⟨by have := hνh.1 i; have := hν' i; have := ht01.1; have := ht01.2
                   nlinarith, (ht i).le⟩
    have h1 := hl _ hin
    have h2 := saddleL_concave (A := A) wh hνh.1 hν' ht01.1.le ht01.2.le
    have h3 : t * saddleL A w ν' ≤ t * saddleL A w νh := by
      have h4 := saddleL_concave (A := A) w hνh.1 hν' ht01.1.le ht01.2.le
      linarith
    exact le_of_mul_le_mul_left h3 ht01.1

/-! ### M4 (`sec:pdhg`, "Identificación del soporte"): grid neighbours of an atom -/

/-- M4 (abstract form): let `D` be twice differentiable on `[y - ε, y + ε]` with `|D''| ≤ B`
there, `D(y) = 1` and `D(y ± ε) ≤ 1`. Then `|D'(y)| ε ≤ B ε²/2` and
`0 ≤ 1 - D(y ± ε) ≤ B ε²`. (No assumption `D'(y) = 0`.) -/
theorem grid_neighbor_gap {D D1 D2 : ℝ → ℝ} {y ε B : ℝ} (hε : 0 ≤ ε)
    (hD : ∀ z ∈ Set.Icc (y - ε) (y + ε), HasDerivAt D (D1 z) z)
    (hD1 : ∀ z ∈ Set.Icc (y - ε) (y + ε), HasDerivAt D1 (D2 z) z)
    (hB : ∀ z ∈ Set.Icc (y - ε) (y + ε), |D2 z| ≤ B)
    (h0 : D y = 1) (hp : D (y + ε) ≤ 1) (hm : D (y - ε) ≤ 1) :
    |D1 y| * ε ≤ B * ε ^ 2 / 2 ∧
    0 ≤ 1 - D (y + ε) ∧ 1 - D (y + ε) ≤ B * ε ^ 2 ∧
    0 ≤ 1 - D (y - ε) ∧ 1 - D (y - ε) ≤ B * ε ^ 2 := by
  have inR : ∀ s ∈ Set.Icc 0 ε, y + s ∈ Set.Icc (y - ε) (y + ε) := fun s hs =>
    ⟨by linarith [hs.1], by linarith [hs.2]⟩
  have inL : ∀ s ∈ Set.Icc 0 ε, y - s ∈ Set.Icc (y - ε) (y + ε) := fun s hs =>
    ⟨by linarith [hs.2], by linarith [hs.1]⟩
  have r1 := taylor_upper (g := fun s => -D (y + s)) (g1 := fun s => -D1 (y + s))
    (g2 := fun s => -D2 (y + s)) (C := B) hε
    (fun s hs => ((hD _ (inR s hs)).comp_const_add y s).neg)
    (fun s hs => ((hD1 _ (inR s hs)).comp_const_add y s).neg)
    (fun s hs => by have := abs_le.1 (hB _ (inR s hs)); linarith)
  have l1 := taylor_upper (g := fun s => -D (y - s)) (g1 := fun s => D1 (y - s))
    (g2 := fun s => -D2 (y - s)) (C := B) hε
    (fun s hs => ((hD _ (inL s hs)).comp_const_sub y s).neg.congr_deriv (neg_neg _))
    (fun s hs => (hD1 _ (inL s hs)).comp_const_sub y s)
    (fun s hs => by have := abs_le.1 (hB _ (inL s hs)); linarith)
  simp only [add_zero, sub_zero, h0] at r1 l1
  have hd : |D1 y * ε| ≤ B * ε ^ 2 / 2 := abs_le.2 ⟨by linarith, by linarith⟩
  rw [abs_mul, abs_of_nonneg hε] at hd
  refine ⟨hd, by linarith, ?_, by linarith, ?_⟩
  · have := neg_abs_le (D1 y)
    nlinarith
  · have := le_abs_self (D1 y)
    nlinarith

/-- `|(u² - 1) φ₁(u)| ≤ 1/√(2π)`. -/
lemma abs_phi2_le (u : ℝ) : |(u ^ 2 - 1) * phi u| ≤ 1 / Real.sqrt (2 * Real.pi) := by
  unfold phi
  have hs : 0 < Real.sqrt (2 * Real.pi) := by positivity
  rw [abs_mul, abs_div, abs_of_pos (Real.exp_pos _), abs_of_pos hs, mul_div_assoc', div_le_div_iff_of_pos_right hs]
  have key : |u ^ 2 - 1| ≤ Real.exp (u ^ 2 / 2) := by
    have h := Real.quadratic_le_exp_of_nonneg (x := u ^ 2 / 2) (by positivity)
    rw [abs_le]; constructor <;> nlinarith [sq_nonneg (u ^ 2), sq_nonneg (u ^ 2 - 2)]
  have e : Real.exp (-u ^ 2 / 2) * Real.exp (u ^ 2 / 2) = 1 := by
    rw [← Real.exp_add]; ring_nf; exact Real.exp_zero
  calc |u ^ 2 - 1| * Real.exp (-u ^ 2 / 2) ≤ Real.exp (u ^ 2 / 2) * Real.exp (-u ^ 2 / 2) :=
        mul_le_mul_of_nonneg_right key (Real.exp_pos _).le
    _ = 1 := by rw [mul_comm, e]

/-- `φ₁(u) ≥ φ₁(2L) = e^{-2L²}/√(2π)` for `|u| ≤ 2L`. -/
lemma phi_ge (u : ℝ) {L : ℝ} (hu : |u| ≤ 2 * L) :
    Real.exp (-(2 * L ^ 2)) / Real.sqrt (2 * Real.pi) ≤ phi u := by
  unfold phi
  refine div_le_div_of_nonneg_right (Real.exp_le_exp.2 ?_) (Real.sqrt_nonneg _)
  have : u ^ 2 ≤ (2 * L) ^ 2 := by rw [← sq_abs]; exact pow_le_pow_left₀ (abs_nonneg _) hu 2
  nlinarith

/-- M4 (explicit `B`): for data and atoms in `[-L, L]` and `p` in the simplex,
`|D''_{π,X}(z)| ≤ e^{2L²}` for every `z ∈ ℝ` (`π = ∑_j p_j δ_{y_j}`, `d = 1`). -/
theorem Dk2_abs_le {k : ℕ} (x : Fin n → ℝ) {p : Fin k → ℝ} (y : Fin k → ℝ) (hp : Simplex p)
    {L : ℝ} (hx : ∀ i, |x i| ≤ L) (hy : ∀ j, |y j| ≤ L) (z : ℝ) :
    |Dk2 x p y z| ≤ Real.exp (2 * L ^ 2) := by
  rcases Nat.eq_zero_or_pos n with hn | hn
  · subst hn; simp [Dk2, (Real.exp_pos _).le]
  have hs : 0 < Real.sqrt (2 * Real.pi) := by positivity
  have hlow : ∀ l, Real.exp (-(2 * L ^ 2)) / Real.sqrt (2 * Real.pi)
      ≤ ∑ j, p j * phi (x l - y j) := fun l => by
    calc Real.exp (-(2 * L ^ 2)) / Real.sqrt (2 * Real.pi)
        = ∑ j, p j * (Real.exp (-(2 * L ^ 2)) / Real.sqrt (2 * Real.pi)) := by
          rw [← sum_mul, hp.2, one_mul]
      _ ≤ ∑ j, p j * phi (x l - y j) := sum_le_sum fun j _ =>
          mul_le_mul_of_nonneg_left (phi_ge _ (by
            calc |x l - y j| ≤ |x l| + |y j| := abs_sub _ _
              _ ≤ 2 * L := by linarith [hx l, hy j])) (hp.1 j)
  have hterm : ∀ l, |((x l - z) ^ 2 - 1) * phi (x l - z) / ∑ j, p j * phi (x l - y j)|
      ≤ Real.exp (2 * L ^ 2) := fun l => by
    have hP : 0 < Real.exp (-(2 * L ^ 2)) / Real.sqrt (2 * Real.pi) := by positivity
    rw [abs_div, abs_of_pos (hP.trans_le (hlow l)), div_le_iff₀ (hP.trans_le (hlow l))]
    calc |((x l - z) ^ 2 - 1) * phi (x l - z)| ≤ 1 / Real.sqrt (2 * Real.pi) := abs_phi2_le _
      _ = Real.exp (2 * L ^ 2) * (Real.exp (-(2 * L ^ 2)) / Real.sqrt (2 * Real.pi)) := by
          rw [mul_div_assoc', ← Real.exp_add, add_neg_cancel, Real.exp_zero]
      _ ≤ Real.exp (2 * L ^ 2) * ∑ j, p j * phi (x l - y j) :=
          mul_le_mul_of_nonneg_left (hlow l) (Real.exp_pos _).le
  have hn0 : (0 : ℝ) < n := by exact_mod_cast hn
  unfold Dk2
  rw [abs_mul, abs_of_pos (by positivity : (0 : ℝ) < 1 / n)]
  calc 1 / (n : ℝ) * |∑ l, ((x l - z) ^ 2 - 1) * phi (x l - z) / ∑ j, p j * phi (x l - y j)|
      ≤ 1 / n * ∑ _l : Fin n, Real.exp (2 * L ^ 2) :=
        mul_le_mul_of_nonneg_left ((abs_sum_le_sum_abs _ _).trans (sum_le_sum fun l _ => hterm l))
          (by positivity)
    _ = Real.exp (2 * L ^ 2) := by simp; field_simp

/-- M4 (`sec:pdhg`, "Identificación del soporte", `d = 1`): let `ŵ` maximize `ℓ` on a grid
`y_1, …, y_m ⊆ [-L, L]` with data in `[-L, L]` and `A_ij = φ₁(x_i - y_j)`. If `ŵ_s > 0` (an atom)
and `y_s ± ε` are grid points `y_{j₋}, y_{j₊}` (`ε ≥ 0`), then
`0 ≤ 1 - D(ŵ)_{j±} ≤ e^{2L²} ε²`, i.e. `1 - D_{π,X} = O(ε²)` at the neighbours. -/
theorem grid_neighbors_npmle (hn : 0 < n) (x : Fin n → ℝ) (y : Fin m → ℝ) {L : ℝ}
    (hx : ∀ i, |x i| ≤ L) (hy : ∀ j, |y j| ≤ L) {w : Fin m → ℝ} (hw : Simplex w)
    (hmax : ∀ w', Simplex w' →
      ell (fun i j => phi (x i - y j)) w' ≤ ell (fun i j => phi (x i - y j)) w)
    {s jm jp : Fin m} (hs : 0 < w s) {ε : ℝ} (hε : 0 ≤ ε) (hjm : y jm = y s - ε)
    (hjp : y jp = y s + ε) :
    0 ≤ 1 - D (fun i j => phi (x i - y j)) w jm ∧
      1 - D (fun i j => phi (x i - y j)) w jm ≤ Real.exp (2 * L ^ 2) * ε ^ 2 ∧
    0 ≤ 1 - D (fun i j => phi (x i - y j)) w jp ∧
      1 - D (fun i j => phi (x i - y j)) w jp ≤ Real.exp (2 * L ^ 2) * ε ^ 2 := by
  have hA : ∀ i j, 0 < (fun i j => phi (x i - y j)) i j := fun i j => phi_pos _
  have hDk : ∀ j, D (fun i j => phi (x i - y j)) w j = Dk x w y (y j) := fun j => by
    simp only [D, Dk, P]
    congr 1
    exact sum_congr rfl fun i _ => by congr 1; exact sum_congr rfl fun l _ => mul_comm _ _
  have h0 : Dk x w y (y s) = 1 := by rw [← hDk]; exact support hn hA hw hmax hs
  have hp : Dk x w y (y s + ε) ≤ 1 := by rw [← hjp, ← hDk]; exact necessity hn hA hw hmax jp
  have hm : Dk x w y (y s - ε) ≤ 1 := by rw [← hjm, ← hDk]; exact necessity hn hA hw hmax jm
  obtain ⟨-, h1, h2, h3, h4⟩ := grid_neighbor_gap hε (fun z _ => (hasDerivAt_Dk x w y z).1)
    (fun z _ => (hasDerivAt_Dk x w y z).2) (fun z _ => Dk2_abs_le x y hw hx hy z) h0 hp hm
  rw [hDk, hDk, hjm, hjp]
  exact ⟨h3, h4, h1, h2⟩

/-! ### M2 (`prop:tercera`): third derivative of `ℓ̃` along a line -/

section LSE

variable {k : ℕ}

/-- `e^{θ_j(t)}` with `θ_j(t) = c_j + a_j t + b_j t²/2`. -/
def lseE (c a b : Fin k → ℝ) (j : Fin k) (t : ℝ) : ℝ := Real.exp (c j + a j * t + b j * t ^ 2 / 2)

/-- `Z = ∑_j e^{θ_j}`. -/
def lseZ (c a b : Fin k → ℝ) (t : ℝ) : ℝ := ∑ j, lseE c a b j t
/-- `Z' = ∑_j θ_j' e^{θ_j}`. -/
def lseZ1 (c a b : Fin k → ℝ) (t : ℝ) : ℝ := ∑ j, (a j + b j * t) * lseE c a b j t
/-- `Z'' = ∑_j (θ_j'² + θ_j'') e^{θ_j}`. -/
def lseZ2 (c a b : Fin k → ℝ) (t : ℝ) : ℝ := ∑ j, ((a j + b j * t) ^ 2 + b j) * lseE c a b j t
/-- `Z''' = ∑_j (θ_j'³ + 3 θ_j' θ_j'') e^{θ_j}`. -/
def lseZ3 (c a b : Fin k → ℝ) (t : ℝ) : ℝ :=
  ∑ j, ((a j + b j * t) ^ 3 + 3 * (a j + b j * t) * b j) * lseE c a b j t

lemma hasDerivAt_lseE (c a b : Fin k → ℝ) (j : Fin k) (t : ℝ) :
    HasDerivAt (lseE c a b j) ((a j + b j * t) * lseE c a b j t) t := by
  have h : HasDerivAt (fun t => c j + a j * t + b j * t ^ 2 / 2) (a j + b j * t) t := by
    refine ((((hasDerivAt_id' t).const_mul (a j)).const_add (c j)).add
      (((hasDerivAt_pow 2 t).const_mul (b j)).div_const 2)).congr_deriv ?_
    push_cast; ring
  exact h.exp.congr_deriv (by unfold lseE; ring)

lemma hasDerivAt_lseZ (c a b : Fin k → ℝ) (t : ℝ) :
    HasDerivAt (lseZ c a b) (lseZ1 c a b t) t :=
  HasDerivAt.fun_sum fun j _ => hasDerivAt_lseE c a b j t

lemma hasDerivAt_lseZ1 (c a b : Fin k → ℝ) (t : ℝ) :
    HasDerivAt (lseZ1 c a b) (lseZ2 c a b t) t := by
  refine (HasDerivAt.fun_sum fun j _ =>
    (((hasDerivAt_id' t).const_mul (b j)).const_add (a j)).mul (hasDerivAt_lseE c a b j t))
    |>.congr_deriv ?_
  exact sum_congr rfl fun j _ => by ring

lemma hasDerivAt_lseZ2 (c a b : Fin k → ℝ) (t : ℝ) :
    HasDerivAt (lseZ2 c a b) (lseZ3 c a b t) t := by
  refine (HasDerivAt.fun_sum fun j _ =>
    (((((hasDerivAt_id' t).const_mul (b j)).const_add (a j)).fun_pow 2).add_const (b j)).mul
      (hasDerivAt_lseE c a b j t)) |>.congr_deriv ?_
  exact sum_congr rfl fun j _ => by push_cast; ring

lemma lseZ_pos (hk : 0 < k) (c a b : Fin k → ℝ) (t : ℝ) : 0 < lseZ c a b t :=
  sum_pos (fun _ _ => Real.exp_pos _) ⟨⟨0, hk⟩, mem_univ _⟩

/-- Derivatives of `F = log Z`: `F' = Z'/Z`, `F'' = Z''/Z - (Z'/Z)²`, and
`F''' = Z'''/Z - 3 (Z''/Z)(Z'/Z) + 2 (Z'/Z)³`. -/
lemma hasDerivAt_log_lseZ (hk : 0 < k) (c a b : Fin k → ℝ) (t : ℝ) :
    HasDerivAt (fun t => Real.log (lseZ c a b t)) (lseZ1 c a b t / lseZ c a b t) t ∧
    HasDerivAt (fun t => lseZ1 c a b t / lseZ c a b t)
      (lseZ2 c a b t / lseZ c a b t - (lseZ1 c a b t / lseZ c a b t) ^ 2) t ∧
    HasDerivAt (fun t => lseZ2 c a b t / lseZ c a b t - (lseZ1 c a b t / lseZ c a b t) ^ 2)
      (lseZ3 c a b t / lseZ c a b t - 3 * (lseZ2 c a b t / lseZ c a b t) *
        (lseZ1 c a b t / lseZ c a b t) + 2 * (lseZ1 c a b t / lseZ c a b t) ^ 3) t := by
  have hZ := lseZ_pos hk c a b t
  have d0 := hasDerivAt_lseZ c a b t
  have d1 := hasDerivAt_lseZ1 c a b t
  have d2 := hasDerivAt_lseZ2 c a b t
  have q1 : HasDerivAt (fun t => lseZ1 c a b t / lseZ c a b t)
      (lseZ2 c a b t / lseZ c a b t - (lseZ1 c a b t / lseZ c a b t) ^ 2) t :=
    (d1.div d0 hZ.ne').congr_deriv (by field_simp)
  refine ⟨d0.log hZ.ne', q1, ?_⟩
  refine ((d2.div d0 hZ.ne').sub (q1.fun_pow 2)).congr_deriv ?_
  generalize lseZ c a b t = Z at hZ ⊢
  generalize lseZ1 c a b t = Z1
  generalize lseZ2 c a b t = Z2
  generalize lseZ3 c a b t = Z3
  have hZ' := hZ.ne'
  simp only [Nat.cast_ofNat, Nat.add_one_sub_one, pow_one]
  field_simp
  ring

/-- `κ₃ + 3 Cov` identity: for `∑ q = 1`, `μ = ∑ q a`,
`∑ q (a³ + 3ab) - 3 (∑ q (a² + b)) μ + 2 μ³ = ∑ q (a - μ)³ + 3 ∑ q (a - μ) b`. -/
lemma cumulant_identity (q a b : Fin k → ℝ) (hq : ∑ j, q j = 1) :
    ∑ j, q j * (a j ^ 3 + 3 * a j * b j) - 3 * (∑ j, q j * (a j ^ 2 + b j)) * (∑ j, q j * a j)
      + 2 * (∑ j, q j * a j) ^ 3
      = ∑ j, q j * (a j - ∑ l, q l * a l) ^ 3
        + 3 * ∑ j, q j * (a j - ∑ l, q l * a l) * b j := by
  set μ := ∑ l, q l * a l with hμ
  have h : ∑ j, q j * (a j - μ) ^ 3 + 3 * ∑ j, q j * (a j - μ) * b j
      = ∑ j, (q j * (a j ^ 3 + 3 * a j * b j) - 3 * μ * (q j * (a j ^ 2 + b j))
        + 3 * μ ^ 2 * (q j * a j) - μ ^ 3 * q j) := by
    rw [mul_sum, ← sum_add_distrib]; exact sum_congr rfl fun j _ => by ring
  rw [h]
  simp only [sum_add_distrib, sum_sub_distrib, ← mul_sum, hq, ← hμ]
  ring

/-- Per-data-point bound: with `q_j ∝ e^{c_j}`, `|a_j| ≤ A`, `-1 ≤ b_j ≤ 0`, the third
derivative at `0` of `log ∑_j e^{c_j + a_j t + b_j t²/2}` is at most `2A³ + (3/2) A`. -/
lemma lse_third_bound (hk : 0 < k) (c a b : Fin k → ℝ) {Amax : ℝ}
    (ha : ∀ j, |a j| ≤ Amax) (hb0 : ∀ j, -1 ≤ b j) (hb1 : ∀ j, b j ≤ 0) :
    |lseZ3 c a b 0 / lseZ c a b 0 - 3 * (lseZ2 c a b 0 / lseZ c a b 0) *
        (lseZ1 c a b 0 / lseZ c a b 0) + 2 * (lseZ1 c a b 0 / lseZ c a b 0) ^ 3|
      ≤ 2 * Amax ^ 3 + 3 / 2 * Amax := by
  have hZ := lseZ_pos hk c a b 0
  set q : Fin k → ℝ := fun j => lseE c a b j 0 / lseZ c a b 0 with hqdef
  have hq : Simplex q := ⟨fun j => div_nonneg (Real.exp_pos _).le hZ.le, by
    simp only [q, ← sum_div]; exact div_self hZ.ne'⟩
  have e : ∀ f : Fin k → ℝ, (∑ j, f j * lseE c a b j 0) / lseZ c a b 0 = ∑ j, q j * f j :=
    fun f => by rw [sum_div]; exact sum_congr rfl fun j _ => by simp only [q]; ring
  have e1 : lseZ1 c a b 0 / lseZ c a b 0 = ∑ j, q j * a j := by
    rw [lseZ1, e]; simp
  have e2 : lseZ2 c a b 0 / lseZ c a b 0 = ∑ j, q j * (a j ^ 2 + b j) := by
    rw [lseZ2, e]; simp
  have e3 : lseZ3 c a b 0 / lseZ c a b 0 = ∑ j, q j * (a j ^ 3 + 3 * a j * b j) := by
    rw [lseZ3, e]; exact sum_congr rfl fun j _ => by ring
  rw [e1, e2, e3, cumulant_identity q a b hq.2]
  obtain ⟨m3, hV, hcov⟩ := moment_bounds hq ha hb0 hb1 rfl
  have hA0 : 0 ≤ Amax := (abs_nonneg _).trans (ha ⟨0, hk⟩)
  calc |∑ j, q j * (a j - ∑ l, q l * a l) ^ 3 + 3 * ∑ j, q j * (a j - ∑ l, q l * a l) * b j|
      ≤ |∑ j, q j * (a j - ∑ l, q l * a l) ^ 3| + 3 * |∑ j, q j * (a j - ∑ l, q l * a l) * b j| := by
        refine (abs_add_le _ _).trans ?_
        rw [abs_mul, abs_of_pos (by norm_num : (0 : ℝ) < 3)]
    _ ≤ 2 * Amax * Amax ^ 2 + 3 * (Amax / 2) := by
        gcongr
        exact m3.trans (mul_le_mul_of_nonneg_left hV (by positivity))
    _ = 2 * Amax ^ 3 + 3 / 2 * Amax := by ring

end LSE

namespace Meas

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E]

/-- M2 (`prop:tercera`): let `L ≥ ‖x_i - y_j‖` for all `i, j`, `A = (1 + L²)^{1/2}`,
`pmax ≥ e^{s_j} = p_j` for all `j`, and a direction `v = (ds, dy)` with
`∑_j (ds_j² + ‖dy_j‖²) = 1`. Then the third derivative at `t = 0` of
`t ↦ ℓ̃(s + t ds, y + t dy)` has absolute value at most `2A³ + (3/2)A + pmax`.
The third derivative is expressed by a chain of `HasDerivAt` (`f' = f1` everywhere,
`f1' = f2` everywhere, `f2'(0) = c`); since derivatives are unique, `c` is the third derivative.
(For `pmax = max_j p_j` this is exactly the tex bound.) -/
theorem ellTilde_third_deriv {n k : ℕ} (x : Fin n → E) (s ds : Fin k → ℝ) (y dy : Fin k → E)
    {L pmax : ℝ} (hL : ∀ i j, ‖x i - y j‖ ≤ L) (hp : ∀ j, Real.exp (s j) ≤ pmax)
    (hv : ∑ j, (ds j ^ 2 + ‖dy j‖ ^ 2) = 1) :
    ∃ (f1 f2 : ℝ → ℝ) (c : ℝ),
      (∀ t, HasDerivAt (fun t => ellTilde x (s + t • ds) (y + t • dy)) (f1 t) t) ∧
      (∀ t, HasDerivAt f1 (f2 t) t) ∧ HasDerivAt f2 c 0 ∧
      |c| ≤ 2 * Real.sqrt (1 + L ^ 2) ^ 3 + 3 / 2 * Real.sqrt (1 + L ^ 2) + pmax := by
  have hk : 0 < k := by
    rcases Nat.eq_zero_or_pos k with h | h
    · subst h; simp at hv
    · exact h
  set cc : Fin n → Fin k → ℝ := fun i j => s j - ‖x i - y j‖ ^ 2 / 2
  set aa : Fin n → Fin k → ℝ := fun i j => ds j + inner ℝ (x i - y j) (dy j)
  set bb : Fin k → ℝ := fun j => -‖dy j‖ ^ 2
  have key : ∀ (t : ℝ) (i : Fin n),
      ∑ j, Real.exp (s j + t * ds j) * φ (x i - (y j + t • dy j))
        = kc E * lseZ (cc i) (aa i) bb t := fun t i => by
    unfold lseZ lseE φ
    rw [mul_sum]
    refine sum_congr rfl fun j _ => ?_
    rw [show x i - (y j + t • dy j) = (x i - y j) - t • dy j by abel, norm_sub_sq_real,
      inner_smul_right, norm_smul, mul_pow, Real.norm_eq_abs, sq_abs, mul_left_comm,
      ← Real.exp_add]
    congr 2
    simp only [cc, aa, bb]
    ring
  have hZ := fun i t => lseZ_pos hk (cc i) (aa i) bb t
  have hf : (fun t => ellTilde x (s + t • ds) (y + t • dy)) = fun t =>
      1 / n * ∑ i, (Real.log (kc E) + Real.log (lseZ (cc i) (aa i) bb t))
        - ∑ j, Real.exp (s j + t * ds j) := by
    funext t
    simp only [ellTilde, Pi.add_apply, Pi.smul_apply, smul_eq_mul, key]
    congr 2
    exact sum_congr rfl fun i _ => Real.log_mul kc_pos.ne' (hZ i t).ne'
  have hexp : ∀ j t, HasDerivAt (fun t => Real.exp (s j + t * ds j))
      (Real.exp (s j + t * ds j) * ds j) t := fun j t =>
    ((hasDerivAt_mul_const (ds j)).const_add (s j)).exp
  refine ⟨fun t => 1 / n * ∑ i, lseZ1 (cc i) (aa i) bb t / lseZ (cc i) (aa i) bb t
      - ∑ j, ds j * Real.exp (s j + t * ds j),
    fun t => 1 / n * ∑ i, (lseZ2 (cc i) (aa i) bb t / lseZ (cc i) (aa i) bb t
      - (lseZ1 (cc i) (aa i) bb t / lseZ (cc i) (aa i) bb t) ^ 2)
      - ∑ j, ds j ^ 2 * Real.exp (s j + t * ds j),
    1 / n * ∑ i, (lseZ3 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0
      - 3 * (lseZ2 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0)
        * (lseZ1 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0)
      + 2 * (lseZ1 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0) ^ 3)
      - ∑ j, ds j ^ 3 * Real.exp (s j), ?_, ?_, ?_, ?_⟩
  · intro t
    rw [hf]
    refine ((HasDerivAt.fun_sum fun i _ => (hasDerivAt_const t (Real.log (kc E))).add
      (hasDerivAt_log_lseZ hk (cc i) (aa i) bb t).1).const_mul (1 / (n : ℝ))).sub
      (HasDerivAt.fun_sum fun j _ => hexp j t) |>.congr_deriv ?_
    simp only [zero_add]
    congr 1
    exact sum_congr rfl fun j _ => mul_comm _ _
  · intro t
    refine ((HasDerivAt.fun_sum fun i _ =>
      (hasDerivAt_log_lseZ hk (cc i) (aa i) bb t).2.1).const_mul (1 / (n : ℝ))).sub
      (HasDerivAt.fun_sum fun j _ => (hexp j t).const_mul (ds j)) |>.congr_deriv ?_
    congr 1
    exact sum_congr rfl fun j _ => by ring
  · refine ((HasDerivAt.fun_sum fun i _ =>
      (hasDerivAt_log_lseZ hk (cc i) (aa i) bb 0).2.2).const_mul (1 / (n : ℝ))).sub
      (HasDerivAt.fun_sum fun j _ => (hexp j 0).const_mul (ds j ^ 2)) |>.congr_deriv ?_
    congr 1
    exact sum_congr rfl fun j _ => by simp only [zero_mul, add_zero]; ring
  · -- the bound
    set A := Real.sqrt (1 + L ^ 2)
    have hA0 : 0 ≤ A := Real.sqrt_nonneg _
    have hj1 : ∀ j, ds j ^ 2 + ‖dy j‖ ^ 2 ≤ 1 := fun j => by
      rw [← hv]
      exact single_le_sum (f := fun j => ds j ^ 2 + ‖dy j‖ ^ 2) (fun j _ => by positivity)
        (mem_univ j)
    have ha : ∀ i j, |aa i j| ≤ A := fun i j => by
      refine Real.abs_le_sqrt ?_
      have h1 : |aa i j| ≤ |ds j| + ‖x i - y j‖ * ‖dy j‖ :=
        (abs_add_le _ _).trans (by linarith [abs_real_inner_le_norm (x i - y j) (dy j)])
      have h2 : aa i j ^ 2 ≤ (|ds j| + ‖x i - y j‖ * ‖dy j‖) ^ 2 := by
        rw [← sq_abs]; exact pow_le_pow_left₀ (abs_nonneg _) h1 2
      have h3 : (|ds j| + ‖x i - y j‖ * ‖dy j‖) ^ 2
          ≤ (1 + ‖x i - y j‖ ^ 2) * (ds j ^ 2 + ‖dy j‖ ^ 2) := by
        rw [← sq_abs (ds j)]
        nlinarith [sq_nonneg (‖x i - y j‖ * |ds j| - ‖dy j‖)]
      have h4 : ‖x i - y j‖ ^ 2 ≤ L ^ 2 := pow_le_pow_left₀ (norm_nonneg _) (hL i j) 2
      have h5 : (1 + ‖x i - y j‖ ^ 2) * (ds j ^ 2 + ‖dy j‖ ^ 2) ≤ (1 + L ^ 2) * 1 :=
        mul_le_mul (by linarith) (hj1 j) (by positivity) (by positivity)
      linarith
    have hb0 : ∀ j, -1 ≤ bb j := fun j => by
      have := hj1 j; have := sq_nonneg (ds j); simp only [bb]; linarith
    have hb1 : ∀ j, bb j ≤ 0 := fun j => by simp only [bb]; have := sq_nonneg ‖dy j‖; linarith
    have hT : ∀ i, |lseZ3 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0
        - 3 * (lseZ2 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0)
          * (lseZ1 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0)
        + 2 * (lseZ1 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0) ^ 3|
        ≤ 2 * A ^ 3 + 3 / 2 * A := fun i =>
      lse_third_bound hk (cc i) (aa i) bb (ha i) hb0 hb1
    have hB0 : 0 ≤ 2 * A ^ 3 + 3 / 2 * A := by positivity
    have hpm : 0 ≤ pmax := (Real.exp_pos _).le.trans (hp ⟨0, hk⟩)
    have h1 : |1 / (n : ℝ) * ∑ i, (lseZ3 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0
        - 3 * (lseZ2 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0)
          * (lseZ1 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0)
        + 2 * (lseZ1 (cc i) (aa i) bb 0 / lseZ (cc i) (aa i) bb 0) ^ 3)|
        ≤ 2 * A ^ 3 + 3 / 2 * A := by
      rw [abs_mul, abs_of_nonneg (by positivity : (0 : ℝ) ≤ 1 / n)]
      calc 1 / (n : ℝ) * |∑ i, _| ≤ 1 / n * ∑ _i : Fin n, (2 * A ^ 3 + 3 / 2 * A) :=
            mul_le_mul_of_nonneg_left ((abs_sum_le_sum_abs _ _).trans
              (sum_le_sum fun i _ => hT i)) (by positivity)
        _ = (n / n : ℝ) * (2 * A ^ 3 + 3 / 2 * A) := by simp; ring
        _ ≤ 1 * (2 * A ^ 3 + 3 / 2 * A) :=
            mul_le_mul_of_nonneg_right (div_self_le_one _) hB0
        _ = _ := one_mul _
    have h2 : |∑ j, ds j ^ 3 * Real.exp (s j)| ≤ pmax := by
      have hds : ∀ j, |ds j| ≤ 1 := fun j => by
        have := hj1 j; have := sq_nonneg ‖dy j‖
        rw [← abs_one]; exact sq_le_sq.1 (by simpa using (by linarith : ds j ^ 2 ≤ 1))
      calc |∑ j, ds j ^ 3 * Real.exp (s j)| ≤ ∑ j, |ds j ^ 3 * Real.exp (s j)| :=
            abs_sum_le_sum_abs _ _
        _ ≤ ∑ j, ds j ^ 2 * pmax := sum_le_sum fun j _ => by
            rw [abs_mul, abs_of_pos (Real.exp_pos _), abs_pow]
            have e : |ds j| ^ 3 = |ds j| * ds j ^ 2 := by rw [← sq_abs (ds j)]; ring
            rw [e]
            have := sq_nonneg (ds j)
            calc |ds j| * ds j ^ 2 * Real.exp (s j) ≤ 1 * ds j ^ 2 * Real.exp (s j) := by
                  gcongr; exact hds j
              _ ≤ ds j ^ 2 * pmax := by
                  rw [one_mul]; exact mul_le_mul_of_nonneg_left (hp j) this
        _ = pmax * ∑ j, ds j ^ 2 := by rw [← sum_mul, mul_comm]
        _ ≤ pmax * 1 := by
            refine mul_le_mul_of_nonneg_left ?_ hpm
            rw [← hv]; exact sum_le_sum fun j _ => by have := sq_nonneg ‖dy j‖; linarith
        _ = pmax := mul_one _
    calc _ ≤ _ := abs_sub _ _
      _ ≤ 2 * A ^ 3 + 3 / 2 * A + pmax := add_le_add h1 h2

end Meas

/-! ### M3 (`prop:atomosn`, second sentence): an NPMLE with at most `n` atoms -/

/-- Sums over `κ` of a function of extensions by an embedding `f : ι ↪ κ` (extending weights by
`0`) reduce to sums over `ι`. -/
lemma sum_extend_embedding {ι κ X M : Type*} [Fintype ι] [Fintype κ] [AddCommMonoid M]
    (f : ι ↪ κ) (w : ι → ℝ) (z : ι → X) (d : X) (G : ℝ → X → M) (hG : ∀ x, G 0 x = 0) :
    ∑ l, G (Function.extend f w 0 l) (Function.extend f z (fun _ => d) l) = ∑ i, G (w i) (z i) :=
  (Fintype.sum_of_injective f f.injective (fun i => G (w i) (z i))
    (fun l => G (Function.extend f w 0 l) (Function.extend f z (fun _ => d) l))
    (fun l hl => by
      rw [Function.extend_apply' _ _ _ (by simpa using hl)]; exact hG _)
    (fun i => by simp only [f.injective.extend_apply])).symm

/-- Membership of extended values: `extend f z (fun _ => d) l` is a value of `z` or `d`. -/
lemma extend_mem {ι κ X : Type*} (f : ι ↪ κ) (z : ι → X) (d : X) {S : Set X}
    (hz : ∀ i, z i ∈ S) (hd : d ∈ S) (l : κ) : Function.extend f z (fun _ => d) l ∈ S := by
  by_cases h : ∃ i, f i = l
  · obtain ⟨i, rfl⟩ := h; rw [f.injective.extend_apply]; exact hz i
  · rw [Function.extend_apply' _ _ _ h]; exact hd

/-- Weights extended by `0` along an embedding stay in the simplex. -/
lemma simplex_extend {ι : Type*} [Fintype ι] {N : ℕ} (f : ι ↪ Fin N) {w : ι → ℝ}
    (hw0 : ∀ i, 0 ≤ w i) (hw1 : ∑ i, w i = 1) : Simplex (Function.extend f w 0) := by
  refine ⟨fun l => ?_, ?_⟩
  · by_cases h : ∃ i, f i = l
    · obtain ⟨i, rfl⟩ := h; rw [f.injective.extend_apply]; exact hw0 i
    · rw [Function.extend_apply' _ _ _ h]; simp
  · have := sum_extend_embedding f w (fun _ => (0 : ℝ)) 0 (fun a _ => a) (fun _ => rfl)
    simpa [hw1] using this

/-- In a finite-dimensional real normed space the convex hull of a compact set is compact
(Carathéodory: it is the image of `Δ_N × S^N`, `N = dim + 1`). -/
theorem isCompact_convexHull_of_isCompact {V : Type*} [NormedAddCommGroup V] [NormedSpace ℝ V]
    [FiniteDimensional ℝ V] {S : Set V} (hS : IsCompact S) : IsCompact (convexHull ℝ S) := by
  classical
  set N := Module.finrank ℝ V + 1
  set T : Set ((Fin N → ℝ) × (Fin N → V)) := {l | Simplex l} ×ˢ Set.univ.pi (fun _ => S)
  have hT : IsCompact T := isCompact_simplex.prod (isCompact_univ_pi fun _ => hS)
  set F : (Fin N → ℝ) × (Fin N → V) → V := fun q => ∑ l, q.1 l • q.2 l
  have hF : Continuous F := continuous_finsetSum _ fun l _ =>
    ((continuous_apply l).comp continuous_fst).smul ((continuous_apply l).comp continuous_snd)
  have heq : convexHull ℝ S = F '' T := by
    apply Set.Subset.antisymm
    · intro x hx
      obtain ⟨ι, _, z, w, hzS, hai, hw0, hw1, hx⟩ := eq_pos_convex_span_of_mem_convexHull hx
      have hcard : Fintype.card ι ≤ Fintype.card (Fin N) := by
        rw [Fintype.card_fin]
        exact hai.card_le_finrank_succ.trans (Nat.succ_le_succ (Submodule.finrank_le _))
      obtain ⟨f⟩ := Function.Embedding.nonempty_of_card_le hcard
      obtain ⟨i0⟩ : Nonempty ι := by
        by_contra h; rw [not_nonempty_iff] at h; simp at hw1
      refine ⟨(Function.extend f w 0, Function.extend f z (fun _ => z i0)),
        ⟨simplex_extend f (fun i => (hw0 i).le) hw1, fun l _ => ?_⟩, ?_⟩
      · exact extend_mem f z (z i0) (fun i => hzS ⟨i, rfl⟩) (hzS ⟨i0, rfl⟩) l
      · rw [← hx]
        exact sum_extend_embedding f w z (z i0) (fun a v => a • v) (fun v => zero_smul ℝ v)
    · rintro _ ⟨⟨lam, pts⟩, ⟨hlam, hpts⟩, rfl⟩
      exact (convex_convexHull ℝ S).sum_mem (fun l _ => hlam.1 l) hlam.2
        (fun l _ => subset_convexHull ℝ S (hpts l (Set.mem_univ l)))
  rw [heq]
  exact hT.image hF

namespace Meas

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E]

/-- M3 (`prop:atomosn`, second sentence, any dimension): for `n > 0` there is an NPMLE with at
most `n` atoms, all in `K = conv{x_i}`: there are `p ∈ Δ_n` and `y ∈ K^n` such that
`π = ∑_j p_j δ_{y_j}` maximizes `ℓ_X` over all probability measures on `E`. -/
theorem npmle_exists_n_atoms {n : ℕ} (hn : 0 < n) (x : Fin n → E) :
    ∃ (p : Fin n → ℝ) (y : Fin n → E), Simplex p ∧
      (∀ j, y j ∈ convexHull ℝ (Set.range x)) ∧ IsProbabilityMeasure (mixMeas p y) ∧
      (∀ ν : Measure E, IsProbabilityMeasure ν → ellm x ν ≤ ellm x (mixMeas p y)) ∧
      AtMostAtoms (mixMeas p y) n := by
  classical
  have hn0 : (0 : ℝ) < n := by exact_mod_cast hn
  obtain ⟨μh, hprob, hmax⟩ := npmle_exists hn x
  set vh : Fin n → ℝ := fun i => Pm μh (x i)
  set γ : E → (Fin n → ℝ) := fun y i => φ (x i - y)
  set K := convexHull ℝ (Set.range x)
  set C := K ∩ {y | Dm x μh y = 1}
  set S := γ '' C
  have hγc : Continuous γ :=
    continuous_pi fun i => continuous_φ.comp (continuous_const.sub continuous_id)
  have hC : IsCompact C := ((Set.finite_range x).isCompact_convexHull (𝕜 := ℝ)).inter_right
    (isClosed_eq (continuous_Dm x μh) continuous_const)
  have hS : IsCompact S := hC.image hγc
  have hint : Integrable γ μh := Integrable.of_eval fun i => integrable_φ μh (x i)
  have hvh : ∫ y, γ y ∂μh = vh := funext fun i => eval_integral (fun i => integrable_φ μh (x i)) i
  have hae : ∀ᵐ y ∂μh, γ y ∈ convexHull ℝ S := by
    have h2 : K ∈ ae μh := mem_ae_iff.2 (npmle_support hn x μh hmax).1
    filter_upwards [Dm_eq_one_ae hn x μh hmax, h2] with y hy1 hy2
    exact subset_convexHull ℝ S ⟨y, ⟨hy2, hy1⟩, rfl⟩
  have hmem : vh ∈ convexHull ℝ S := hvh ▸ (convex_convexHull ℝ S).integral_mem
    (isCompact_convexHull_of_isCompact hS).isClosed hae hint
  obtain ⟨ι, _, z, w, hzS, hai, hw0, hw1, hsum⟩ := eq_pos_convex_span_of_mem_convexHull hmem
  choose yy hyC hyz using fun i => hzS ⟨i, rfl⟩
  -- all `z i` lie in the hyperplane `∑_l v_l / vh_l = n`
  have hH : ∀ i, ∑ l, z i l / vh l = n := fun i => by
    rw [← hyz i]
    have h := (hyC i).2
    simp only [Set.mem_ofPred_eq, Dm] at h
    simp only [γ, vh]
    field_simp at h
    linarith
  -- hence affine independence gives linear independence, so at most `n` points
  have hli : LinearIndependent ℝ z := by
    rw [linearIndependent_iff']
    intro s g hg i hi
    have hsum0 : ∑ i ∈ s, g i = 0 := by
      have h := congrArg (fun v : Fin n → ℝ => ∑ l, v l / vh l) hg
      simp only [Finset.sum_apply, Pi.smul_apply, smul_eq_mul, Pi.zero_apply, zero_div,
        sum_const_zero, sum_div] at h
      rw [sum_comm] at h
      have e : ∀ i ∈ s, ∑ l, g i * z i l / vh l = g i * n := fun i _ => by
        rw [← hH i, mul_sum]; exact sum_congr rfl fun l _ => by ring
      rw [sum_congr rfl e, ← sum_mul] at h
      exact (mul_eq_zero.1 h).resolve_right hn0.ne'
    exact hai s g hsum0 (by rw [Finset.weightedVSub_eq_linear_combination s hsum0]; exact hg) i hi
  have hcard : Fintype.card ι ≤ Fintype.card (Fin n) := by
    simpa [Module.finrank_fin_fun] using hli.fintype_card_le_finrank
  obtain ⟨f⟩ := Function.Embedding.nonempty_of_card_le hcard
  obtain ⟨i0⟩ : Nonempty ι := by
    by_contra h; rw [not_nonempty_iff] at h; simp at hw1
  set p : Fin n → ℝ := Function.extend f w 0
  set yv : Fin n → E := Function.extend f yy (fun _ => yy i0)
  have hp : Simplex p := simplex_extend f (fun i => (hw0 i).le) hw1
  have hPm : ∀ i, Pm (mixMeas p yv) (x i) = vh i := fun i => by
    rw [Pm_mixMeas yv hp.1, sum_extend_embedding f w yy (yy i0) (fun a y => a * φ (x i - y))
      (fun y => zero_mul _), ← hsum]
    simp only [Finset.sum_apply, Pi.smul_apply, smul_eq_mul, ← hyz, γ]
  have hprob' := isProbabilityMeasure_mixMeas yv hp
  refine ⟨p, yv, hp, extend_mem f yy (yy i0) (fun i => (hyC i).1) (hyC i0).1, hprob',
    fun ν hν => ?_, atMostAtoms_mixMeas p yv⟩
  have : ellm x (mixMeas p yv) = ellm x μh := by simp only [ellm, hPm, vh]
  rw [this]
  exact hmax ν hν

end Meas

/-! ### M6 (partial pieces) -/

/-- Jensen for the square: `(∑ r c)² ≤ ∑ r c²` for `r ≥ 0`, `∑ r = 1`. -/
lemma sq_sum_le_sum_sq {k : ℕ} (r c : Fin k → ℝ) (hr : ∀ j, 0 ≤ r j) (h1 : ∑ j, r j = 1) :
    (∑ j, r j * c j) ^ 2 ≤ ∑ j, r j * c j ^ 2 := by
  have e : ∀ M : ℝ, ∑ j, r j * (c j - M) ^ 2
      = ∑ j, r j * c j ^ 2 - 2 * M * ∑ j, r j * c j + M ^ 2 * ∑ j, r j := fun M => by
    rw [mul_sum, mul_sum, ← sum_sub_distrib, ← sum_add_distrib]
    exact sum_congr rfl fun j _ => by ring
  have h0 : 0 ≤ ∑ j, r j * (c j - ∑ l, r l * c l) ^ 2 :=
    sum_nonneg fun j _ => mul_nonneg (hr j) (sq_nonneg _)
  rw [e, h1] at h0
  nlinarith

/-- M6(a) (`teo:local`(C), spectral inequality): let `π = ∑_j p_j δ_{y_j}` with `p_j > 0`,
`D_{π,X}(y_j) = 1` and `D'_{π,X}(y_j) = 0` for all `j` (`d = 1`), and let
`Q(a, b) = ∑_j p_j b_j² D''(y_j) - (1/n) ∑_l (P'_l / P_π(x_l))²` be the quadratic form of
`hess_gauss` (eq. `hess`). Then `-Q(a, b) ≤ ∑_j (a_j²/p_j + p_j b_j²)`, hence
`-Q(a, b) < 2 ∑_j (a_j²/p_j + p_j b_j²)` for every `(a, b) ≠ 0`: the EM Jacobian `I + SH` has
all eigenvalues `> -1`. (Uses `D' = 0` in place of the sign of `D''`.) -/
theorem em_jacobian_bound {k : ℕ} (x : Fin n → ℝ) (p y : Fin k → ℝ) (hp : ∀ j, 0 < p j)
    (hD : ∀ j, Dk x p y (y j) = 1) (hD1 : ∀ j, Dk1 x p y (y j) = 0) (a b : Fin k → ℝ) :
    -(∑ j, p j * b j ^ 2 * Dk2 x p y (y j) - 1 / n * ∑ l,
        ((∑ j, (a j + p j * b j * (x l - y j)) * phi (x l - y j)) /
          ∑ j, p j * phi (x l - y j)) ^ 2) ≤ ∑ j, (a j ^ 2 / p j + p j * b j ^ 2) ∧
    ((a ≠ 0 ∨ b ≠ 0) →
      -(∑ j, p j * b j ^ 2 * Dk2 x p y (y j) - 1 / n * ∑ l,
        ((∑ j, (a j + p j * b j * (x l - y j)) * phi (x l - y j)) /
          ∑ j, p j * phi (x l - y j)) ^ 2) < 2 * ∑ j, (a j ^ 2 / p j + p j * b j ^ 2)) := by
  set P : Fin n → ℝ := fun l => ∑ j, p j * phi (x l - y j) with hPdef
  have hle : -(∑ j, p j * b j ^ 2 * Dk2 x p y (y j) - 1 / n * ∑ l,
        ((∑ j, (a j + p j * b j * (x l - y j)) * phi (x l - y j)) / P l) ^ 2)
        ≤ ∑ j, (a j ^ 2 / p j + p j * b j ^ 2) := by
    rcases Nat.eq_zero_or_pos k with hk | hk
    · subst hk; simp
    have hP : ∀ l, 0 < P l := fun l =>
      sum_pos (fun j _ => mul_pos (hp j) (phi_pos _)) ⟨⟨0, hk⟩, mem_univ _⟩
    set r : Fin n → Fin k → ℝ := fun l j => p j * phi (x l - y j) / P l
    set c : Fin n → Fin k → ℝ := fun l j => a j / p j + b j * (x l - y j)
    have h1 : ∀ l, (∑ j, (a j + p j * b j * (x l - y j)) * phi (x l - y j)) / P l
        = ∑ j, r l j * c l j := fun l => by
      rw [sum_div]
      exact sum_congr rfl fun j _ => by
        simp only [r, c]; field_simp [(hp j).ne', (hP l).ne']
    have h2 : ∀ l, ∑ j, r l j = 1 := fun l => by
      simp only [r, ← sum_div]; exact div_self (hP l).ne'
    have hm : ∀ j (F : ℝ → ℝ), 1 / n * ∑ l, r l j * F (x l - y j)
        = p j * (1 / n * ∑ l, F (x l - y j) * phi (x l - y j) / P l) := fun j F => by
      rw [mul_sum, mul_sum, mul_sum]
      exact sum_congr rfl fun l _ => by simp only [r]; ring
    have hm0 : ∀ j, 1 / n * ∑ l, r l j = p j := fun j => by
      have := hm j fun _ => 1
      simp only [mul_one, one_mul] at this
      rw [this]
      have h := hD j
      simp only [Dk] at h
      rw [h, mul_one]
    have hm1 : ∀ j, 1 / n * ∑ l, r l j * (x l - y j) = 0 := fun j => by
      have := hm j fun u => u
      beta_reduce at this
      rw [this]
      have h := hD1 j
      simp only [Dk1] at h
      rw [show (1 / (n : ℝ)) * ∑ l, (x l - y j) * phi (x l - y j) / P l = 0 from h, mul_zero]
    have hm2 : ∀ j, 1 / n * ∑ l, r l j * (x l - y j) ^ 2 = p j * (Dk2 x p y (y j) + 1) := fun j => by
      rw [hm j fun u => u ^ 2]
      congr 1
      have h := hD j
      unfold Dk at h
      unfold Dk2
      have e : 1 / (n : ℝ) * ∑ l, (x l - y j) ^ 2 * phi (x l - y j) / P l
          = 1 / n * ∑ l, ((x l - y j) ^ 2 - 1) * phi (x l - y j) / ∑ j, p j * phi (x l - y j)
            + 1 / n * ∑ l, phi (x l - y j) / ∑ j, p j * phi (x l - y j) := by
        rw [← mul_add, ← sum_add_distrib]
        congr 1
        exact sum_congr rfl fun l _ => by simp only [hPdef]; ring
      rw [e, h]
    have hj : ∀ j, 1 / n * ∑ l, r l j * c l j ^ 2
        = a j ^ 2 / p j + p j * b j ^ 2 * (Dk2 x p y (y j) + 1) := fun j => by
      have e : 1 / n * ∑ l, r l j * c l j ^ 2 = (a j / p j) ^ 2 * (1 / n * ∑ l, r l j)
          + 2 * (a j / p j) * b j * (1 / n * ∑ l, r l j * (x l - y j))
          + b j ^ 2 * (1 / n * ∑ l, r l j * (x l - y j) ^ 2) := by
        simp only [mul_sum, ← sum_add_distrib]
        exact sum_congr rfl fun l _ => by simp only [c]; ring
      rw [e, hm0, hm1, hm2]
      field_simp [(hp j).ne']
      ring
    have hJ : 1 / n * ∑ l, (∑ j, r l j * c l j) ^ 2
        ≤ ∑ j, (a j ^ 2 / p j + p j * b j ^ 2 * (Dk2 x p y (y j) + 1)) := by
      calc 1 / n * ∑ l, (∑ j, r l j * c l j) ^ 2 ≤ 1 / n * ∑ l, ∑ j, r l j * c l j ^ 2 := by
            gcongr with l
            exact sq_sum_le_sum_sq _ _ (fun j => div_nonneg (mul_pos (hp j) (phi_pos _)).le
              (hP l).le) (h2 l)
        _ = ∑ j, 1 / n * ∑ l, r l j * c l j ^ 2 := by rw [sum_comm, mul_sum]
        _ = _ := sum_congr rfl fun j _ => hj j
    simp only [h1]
    have e2 : ∑ j, (a j ^ 2 / p j + p j * b j ^ 2 * (Dk2 x p y (y j) + 1))
        = ∑ j, (a j ^ 2 / p j + p j * b j ^ 2) + ∑ j, p j * b j ^ 2 * Dk2 x p y (y j) := by
      rw [← sum_add_distrib]; exact sum_congr rfl fun j _ => by ring
    linarith
  refine ⟨hle, fun hab => ?_⟩
  have hpos : 0 < ∑ j, (a j ^ 2 / p j + p j * b j ^ 2) := by
    have hnn : ∀ j, 0 ≤ a j ^ 2 / p j + p j * b j ^ 2 := fun j => by
      have := hp j; positivity
    rcases hab with ha | hb
    · obtain ⟨j, hj⟩ := Function.ne_iff.1 ha
      exact sum_pos' (fun j _ => hnn j) ⟨j, mem_univ _, by
        have := div_pos (sq_pos_of_ne_zero hj) (hp j)
        have := mul_nonneg (hp j).le (sq_nonneg (b j)); linarith⟩
    · obtain ⟨j, hj⟩ := Function.ne_iff.1 hb
      exact sum_pos' (fun j _ => hnn j) ⟨j, mem_univ _, by
        have := mul_pos (hp j) (sq_pos_of_ne_zero hj)
        have := div_nonneg (sq_nonneg (a j)) (hp j).le; linarith⟩
  linarith

/-- `∑_i (e_{i₁} - e_{i₂})_i G_i = G_{i₁} - G_{i₂}`. -/
lemma sum_single_sub {k : ℕ} (i₁ i₂ : Fin k) (G : Fin k → ℝ) :
    ∑ i, (Pi.single i₁ (1 : ℝ) - Pi.single i₂ 1 : Fin k → ℝ) i * G i = G i₁ - G i₂ := by
  simp [sub_mul, sum_sub_distrib, Pi.single_apply]

/-- M6(b) (`sec:kfijo`, `k > k*`): with a repeated atom `y_{i₁} = y_{i₂}` (`i₁ ≠ i₂`), moving
weight from one copy to the other does not change the mixture: along `t ↦ (p + t a, y)` with
`a = e_{i₁} - e_{i₂} ≠ 0`, `ℓ` is constant (for any kernel `g`), its derivative `L1` vanishes
identically, and the Hessian quadratic form of `hess_gauss` (eq. `hess`) vanishes at `(a, 0)`;
so that Hessian is singular. -/
theorem hess_repeated_atom {k : ℕ} (g g1 : ℝ → ℝ) (x : Fin n → ℝ) (p y : Fin k → ℝ)
    {i₁ i₂ : Fin k} (hne : i₁ ≠ i₂) (hy : y i₁ = y i₂) :
    (Pi.single i₁ 1 - Pi.single i₂ 1 : Fin k → ℝ) ≠ 0 ∧
    (∀ t, Hess.L g x p (Pi.single i₁ 1 - Pi.single i₂ 1) y 0 t
      = Hess.L g x p (Pi.single i₁ 1 - Pi.single i₂ 1) y 0 0) ∧
    (∀ t, Hess.L1 g g1 x p (Pi.single i₁ 1 - Pi.single i₂ 1) y 0 t = 0) ∧
    (∑ j, p j * (0 : Fin k → ℝ) j ^ 2 * Dk2 x p y (y j) - 1 / n * ∑ l,
      ((∑ j, ((Pi.single i₁ 1 - Pi.single i₂ 1 : Fin k → ℝ) j + p j * (0 : Fin k → ℝ) j *
        (x l - y j)) * phi (x l - y j)) / ∑ j, p j * phi (x l - y j)) ^ 2 = 0) := by
  set a : Fin k → ℝ := Pi.single i₁ 1 - Pi.single i₂ 1
  have hQ : ∀ l t, Hess.Q g x p a y 0 l t = Hess.Q g x p a y 0 l 0 := fun l t => by
    simp only [Hess.Q, Pi.zero_apply, mul_zero, add_zero, zero_mul, add_mul, sum_add_distrib]
    have : ∑ i, t * a i * g (x l - y i) = t * (g (x l - y i₁) - g (x l - y i₂)) := by
      rw [← sum_single_sub i₁ i₂ (fun i => g (x l - y i)), mul_sum]
      exact sum_congr rfl fun i _ => by ring
    rw [this, hy, sub_self, mul_zero, add_zero]
  refine ⟨fun h => by simpa [a, Pi.single_apply, hne] using congrFun h i₁,
    fun t => by simp only [Hess.L, hQ _ t], fun t => ?_, ?_⟩
  · have : ∀ l, Hess.Q1 g g1 x p a y 0 l t = 0 := fun l => by
      simp only [Hess.Q1, Pi.zero_apply, mul_zero, zero_mul, sub_zero, add_zero]
      rw [sum_single_sub i₁ i₂ (fun i => g (x l - y i)), hy, sub_self]
    simp [Hess.L1, this]
  · have : ∀ l, ∑ j, (a j + p j * (0 : Fin k → ℝ) j * (x l - y j)) * phi (x l - y j) = 0 :=
      fun l => by
        simp only [Pi.zero_apply, mul_zero, zero_mul, add_zero]
        rw [sum_single_sub i₁ i₂ (fun j => phi (x l - y j)), hy, sub_self]
    rw [show (∑ l, ((∑ j, (a j + p j * (0 : Fin k → ℝ) j * (x l - y j)) * phi (x l - y j)) /
        ∑ j, p j * phi (x l - y j)) ^ 2) = 0 from
      sum_eq_zero fun l _ => by rw [this l, zero_div, zero_pow two_ne_zero]]
    simp

namespace Meas

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
  [MeasurableSpace E] [BorelSpace E]

/-- Weighted mean minimizes the weighted sum of squares: for `r ≥ 0` and
`m = (∑ r)⁻¹ ∑ r_i x_i`, `∑ r_i ‖x_i - m‖² ≤ ∑ r_i ‖x_i - z‖²` for every `z`. -/
lemma weighted_mean_le {n : ℕ} (x : Fin n → E) (r : Fin n → ℝ) (hr : ∀ i, 0 ≤ r i) (z : E) :
    ∑ i, r i * ‖x i - (∑ l, r l)⁻¹ • ∑ l, r l • x l‖ ^ 2 ≤ ∑ i, r i * ‖x i - z‖ ^ 2 := by
  set R := ∑ l, r l
  set m := R⁻¹ • ∑ l, r l • x l
  have hc : ∑ i, r i • (x i - m) = 0 := by
    simp only [smul_sub, sum_sub_distrib, ← sum_smul]
    rcases (sum_nonneg fun i (_ : i ∈ univ) => hr i).lt_or_eq with hR | hR
    · simp only [m, smul_smul, mul_inv_cancel₀ hR.ne', one_smul, R, sub_self]
    · have h0 : ∀ i, r i = 0 := fun i =>
        (sum_eq_zero_iff_of_nonneg fun i _ => hr i).1 hR.symm i (mem_univ i)
      simp [h0]
  have e : ∀ i, ‖x i - z‖ ^ 2 = ‖x i - m‖ ^ 2 + 2 * inner ℝ (x i - m) (m - z) + ‖m - z‖ ^ 2 :=
    fun i => by rw [show x i - z = (x i - m) + (m - z) by abel, norm_add_sq_real]
  have hinner : ∑ i, r i * inner ℝ (x i - m) (m - z) = 0 := by
    have := congrArg (fun v => inner ℝ v (m - z)) hc
    simpa [sum_inner, inner_smul_left] using this
  have : ∑ i, r i * ‖x i - z‖ ^ 2
      = ∑ i, r i * ‖x i - m‖ ^ 2 + 2 * ∑ i, r i * inner ℝ (x i - m) (m - z)
        + R * ‖m - z‖ ^ 2 := by
    simp only [e, mul_add, sum_add_distrib, mul_sum, R, sum_mul]
    congr 1; congr 1
    exact sum_congr rfl fun i _ => by ring
  rw [this, hinner]
  have : 0 ≤ R * ‖m - z‖ ^ 2 := mul_nonneg (sum_nonneg fun i _ => hr i) (sq_nonneg _)
  linarith

/-- M6(c) (`sec:kfijo`, generalized EM step): with the weights `p ∈ Δ_k` fixed, the EM position
update `y'_j = ∑_i r_ij x_i / ∑_i r_ij` does not decrease `ℓ_X(∑_j p_j δ_{y_j})`
(any dimension; for `p_j = 0` the value of `y'_j` is irrelevant). -/
theorem em_position_ascent {n k : ℕ} (x : Fin n → E) {p : Fin k → ℝ} (hp : Simplex p)
    (y : Fin k → E) :
    ell (Akern x y) p
      ≤ ell (Akern x (fun j => (∑ i, resp x p y i j)⁻¹ • ∑ i, resp x p y i j • x i)) p := by
  set y' : Fin k → E := fun j => (∑ i, resp x p y i j)⁻¹ • ∑ i, resp x p y i j • x i
  have hp' : ∃ j, 0 < p j := by
    by_contra h; push Not at h
    have := sum_nonpos fun j (_ : j ∈ univ) => h j
    linarith [hp.2]
  have hP : ∀ i, 0 < P (Akern x y) p i := P_Akern_pos x y hp.1 hp'
  have hP' : ∀ i, 0 < P (Akern x y') p i := P_Akern_pos x y' hp.1 hp'
  have hr0 : ∀ i j, 0 ≤ resp x p y i j := fun i j =>
    div_nonneg (mul_nonneg (hp.1 j) (φ_pos _).le) (hP i).le
  have hr1 : ∀ i, ∑ j, resp x p y i j = 1 := fun i => by
    simp only [resp, ← sum_div]
    rw [div_eq_one_iff_eq (hP i).ne', P]
    exact sum_congr rfl fun j _ => by simp only [Akern]; ring
  -- Jensen per data point
  have hlogratio : ∀ i j, Real.log (φ (x i - y' j) / φ (x i - y j))
      = (‖x i - y j‖ ^ 2 - ‖x i - y' j‖ ^ 2) / 2 := fun i j => by
    unfold φ
    rw [mul_div_mul_left _ _ kc_pos.ne', ← Real.exp_sub, Real.log_exp]
    ring
  have key : ∀ i, ∑ j, resp x p y i j * ((‖x i - y j‖ ^ 2 - ‖x i - y' j‖ ^ 2) / 2)
      ≤ Real.log (P (Akern x y') p i) - Real.log (P (Akern x y) p i) := fun i => by
    rw [← Real.log_div (hP' i).ne' (hP i).ne']
    have h := strictConcaveOn_log_Ioi.concaveOn.le_map_sum (t := univ)
      (w := fun j => resp x p y i j) (p := fun j => φ (x i - y' j) / φ (x i - y j))
      (fun j _ => hr0 i j) (hr1 i) (fun j _ => Set.mem_Ioi.2 (div_pos (φ_pos _) (φ_pos _)))
    simp only [smul_eq_mul, hlogratio] at h
    convert h using 2
    rw [P, sum_div]
    exact sum_congr rfl fun j _ => by
      simp only [resp, Akern]; field_simp [(φ_pos (x i - y j)).ne', (hP i).ne']
  -- the weighted means minimize
  have hmean : ∀ j, 0 ≤ ∑ i, resp x p y i j * (‖x i - y j‖ ^ 2 - ‖x i - y' j‖ ^ 2) := fun j => by
    have := weighted_mean_le x (fun i => resp x p y i j) (fun i => hr0 i j) (y j)
    simp only [mul_sub, sum_sub_distrib]
    linarith
  have htot : 0 ≤ ∑ i, ∑ j, resp x p y i j * ((‖x i - y j‖ ^ 2 - ‖x i - y' j‖ ^ 2) / 2) := by
    rw [sum_comm]
    refine sum_nonneg fun j _ => ?_
    have := hmean j
    have e : ∑ i, resp x p y i j * ((‖x i - y j‖ ^ 2 - ‖x i - y' j‖ ^ 2) / 2)
        = (∑ i, resp x p y i j * (‖x i - y j‖ ^ 2 - ‖x i - y' j‖ ^ 2)) / 2 := by
      rw [sum_div]; exact sum_congr rfl fun i _ => by ring
    rw [e]; positivity
  have h2 := sum_le_sum fun i (_ : i ∈ univ) => key i
  have h3 : ell (Akern x y') p - ell (Akern x y) p
      = 1 / n * ∑ i, (Real.log (P (Akern x y') p i) - Real.log (P (Akern x y) p i)) := by
    simp only [ell, sum_sub_distrib]; ring
  have h4 : 0 ≤ 1 / (n : ℝ) * ∑ i, (Real.log (P (Akern x y') p i)
      - Real.log (P (Akern x y) p i)) := mul_nonneg (by positivity) (htot.trans h2)
  linarith

end Meas

end Npmle

end
