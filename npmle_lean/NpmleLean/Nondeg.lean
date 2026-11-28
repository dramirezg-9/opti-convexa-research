import NpmleLean.Extra

/-!
# Nondegeneracy (Props. `prop:rango` and `prop:atomosn`, first sentence)
-/

open Finset Real Filter Topology

noncomputable section

namespace Npmle

variable {n m : ℕ}

/-- Derivative of an exponential sum `∑_j c_j e^{a_j t}`. -/
lemma hasDerivAt_expsum {k : ℕ} (a c : Fin k → ℝ) (t : ℝ) :
    HasDerivAt (fun t => ∑ j, c j * Real.exp (a j * t))
      (∑ j, c j * a j * Real.exp (a j * t)) t := by
  refine (HasDerivAt.fun_sum fun j (_ : j ∈ univ) =>
    (((hasDerivAt_id' (x := t)).const_mul (a j)).exp.const_mul (c j))).congr_deriv ?_
  exact sum_congr rfl fun j _ => by ring

/-- Z1 with sorted zeros (Rolle induction of Prop. `prop:rango`). -/
lemma expsum_eq_zero_of_strictMono : ∀ (k : ℕ) (y c : Fin k → ℝ), Function.Injective y →
    ∀ z : Fin k → ℝ, StrictMono z → (∀ l, ∑ j, c j * Real.exp (y j * z l) = 0) → c = 0
  | 0, _, _, _, _, _, _ => Subsingleton.elim _ _
  | k + 1, y, c, hy, z, hz, h0 => by
    -- `g t = e^{-y_last t} h(t)` has the same zeros as `h`
    have hg : ∀ t, ∑ j, c j * Real.exp ((y j - y (Fin.last k)) * t)
        = Real.exp (-(y (Fin.last k) * t)) * ∑ j, c j * Real.exp (y j * t) := fun t => by
      rw [mul_sum]
      refine sum_congr rfl fun j _ => ?_
      rw [mul_left_comm, ← Real.exp_add]
      congr 2; ring
    have hcont : Continuous (fun t => ∑ j, c j * Real.exp ((y j - y (Fin.last k)) * t)) := by
      fun_prop
    have hR : ∀ l : Fin k, ∃ ξ ∈ Set.Ioo (z l.castSucc) (z l.succ),
        ∑ j, c j * (y j - y (Fin.last k)) * Real.exp ((y j - y (Fin.last k)) * ξ) = 0 :=
      fun l => exists_hasDerivAt_eq_zero (hz Fin.castSucc_lt_succ) hcont.continuousOn
        (by rw [hg, hg, h0, h0, mul_zero, mul_zero])
        (fun t _ => hasDerivAt_expsum (fun j => y j - y (Fin.last k)) c t)
    choose ξ hξ hξ0 using hR
    have hξm : StrictMono ξ := fun l l' hll' =>
      (hξ l).2.trans ((hz.monotone (Fin.succ_le_castSucc_iff.2 hll')).trans_lt (hξ l').1)
    -- the derivative is an exponential sum with `k` terms (the last coefficient vanishes)
    have hsplit : ∀ t, ∑ j, c j * (y j - y (Fin.last k)) * Real.exp ((y j - y (Fin.last k)) * t)
        = ∑ j : Fin k, c j.castSucc * (y j.castSucc - y (Fin.last k))
          * Real.exp ((y j.castSucc - y (Fin.last k)) * t) := fun t => by
      rw [Fin.sum_univ_castSucc]; simp
    have ih := expsum_eq_zero_of_strictMono k (fun j => y j.castSucc - y (Fin.last k))
      (fun j => c j.castSucc * (y j.castSucc - y (Fin.last k)))
      (fun a a' h => Fin.castSucc_injective _ (hy (sub_left_inj.1 h))) ξ hξm
      (fun l => by rw [← hsplit]; exact hξ0 l)
    have hcs : ∀ j : Fin k, c j.castSucc = 0 := fun j => by
      have h := congrFun ih j
      have hne : y j.castSucc - y (Fin.last k) ≠ 0 :=
        sub_ne_zero.2 fun h' => (Fin.castSucc_lt_last j).ne (hy h')
      exact (mul_eq_zero.1 h).resolve_right hne
    have hlast : c (Fin.last k) = 0 := by
      have h := h0 0
      rw [Fin.sum_univ_castSucc] at h
      simp only [hcs, zero_mul, sum_const_zero, zero_add] at h
      exact (mul_eq_zero.1 h).resolve_right (Real.exp_pos _).ne'
    funext j
    exact Fin.lastCases hlast (fun j => hcs j) j

/-- Z1 (Prop. `prop:rango`, core): an exponential sum `∑_j c_j e^{y_j x}` with distinct exponents
vanishing at `k` distinct points (`z` injective) has `c = 0`. -/
theorem expsum_eq_zero_of_zeros {k : ℕ} (y c : Fin k → ℝ) (hy : Function.Injective y)
    (z : Fin k → ℝ) (hz : Function.Injective z)
    (h0 : ∀ l, ∑ j, c j * Real.exp (y j * z l) = 0) : c = 0 := by
  have hcard : (univ.image z).card = k := by
    rw [card_image_of_injective _ hz, card_univ, Fintype.card_fin]
  refine expsum_eq_zero_of_strictMono k y c hy _
    ((univ.image z).orderEmbOfFin hcard).strictMono fun l => ?_
  obtain ⟨l', -, hl'⟩ := mem_image.1 ((univ.image z).orderEmbOfFin_mem hcard l)
  rw [← hl']
  exact h0 l'

/-- Z2 (Prop. `prop:rango`, rank `k`): with `φ(u) = e^{-u²/2}/√(2π)` written out, distinct atoms
`y` and `k` distinct data values `x ∘ e`, the columns `(φ(x_i - y_j))_i` are independent. -/
theorem gauss_cols_indep {k : ℕ} (x : Fin n → ℝ) (y : Fin k → ℝ) (hy : Function.Injective y)
    (e : Fin k → Fin n) (hxe : Function.Injective (x ∘ e)) :
    ∀ c : Fin k → ℝ,
      (∀ i, ∑ j, Real.exp (-(x i - y j) ^ 2 / 2) / Real.sqrt (2 * π) * c j = 0) → c = 0 := by
  intro c hc
  have key : (fun j => Real.exp (-y j ^ 2 / 2) * c j) = 0 := by
    refine expsum_eq_zero_of_zeros y _ hy (x ∘ e) hxe fun l => ?_
    have h := hc (e l)
    have hfac : 0 < Real.exp (-x (e l) ^ 2 / 2) / Real.sqrt (2 * π) := by positivity
    have hrw : ∑ j, Real.exp (-(x (e l) - y j) ^ 2 / 2) / Real.sqrt (2 * π) * c j
        = Real.exp (-x (e l) ^ 2 / 2) / Real.sqrt (2 * π)
          * ∑ j, Real.exp (-y j ^ 2 / 2) * c j * Real.exp (y j * (x ∘ e) l) := by
      rw [mul_sum]
      refine sum_congr rfl fun j _ => ?_
      have : Real.exp (-(x (e l) - y j) ^ 2 / 2)
          = Real.exp (-x (e l) ^ 2 / 2) * (Real.exp (-y j ^ 2 / 2) * Real.exp (y j * x (e l))) := by
        rw [← Real.exp_add, ← Real.exp_add]; congr 1; ring
      simp only [Function.comp, this]; ring
    rw [hrw] at h
    exact (mul_eq_zero.1 h).resolve_left hfac.ne'
  funext j
  simpa [(Real.exp_pos _).ne'] using congrFun key j

/-- Z3 (Prop. `prop:atomosn`, first sentence): all maximizers of `ℓ` on the simplex have the same
fitted vector `P(w)`. -/
theorem fitted_unique (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    {w w' : Fin m → ℝ} (hw : Simplex w) (hw' : Simplex w')
    (hmax : ∀ v, Simplex v → ell A v ≤ ell A w) (hmax' : ∀ v, Simplex v → ell A v ≤ ell A w') :
    ∀ i, P A w i = P A w' i := by
  by_contra hne
  push Not at hne
  obtain ⟨i₀, hi₀⟩ := hne
  have hv := hw.combo hw' (t := 1 / 2) (by norm_num) (by norm_num)
  have hlt : ∑ i, ((1 - 1 / 2) * Real.log (P A w i) + 1 / 2 * Real.log (P A w' i))
      < ∑ i, Real.log (P A ((1 - 1 / 2 : ℝ) • w + (1 / 2 : ℝ) • w') i) := by
    refine sum_lt_sum (fun i _ => ?_) ⟨i₀, mem_univ _, ?_⟩
    · rw [P_combo]
      exact strictConcaveOn_log_Ioi.concaveOn.2 (P_pos hA hw i) (P_pos hA hw' i)
        (by norm_num) (by norm_num) (by norm_num)
    · rw [P_combo]
      exact strictConcaveOn_log_Ioi.2 (P_pos hA hw i₀) (P_pos hA hw' i₀) hi₀
        (by norm_num) (by norm_num) (by norm_num)
  have h := mul_lt_mul_of_pos_left hlt (show (0 : ℝ) < 1 / n by positivity)
  have hcomb : (1 - 1 / 2) * ell A w + 1 / 2 * ell A w'
      < ell A ((1 - 1 / 2 : ℝ) • w + (1 / 2 : ℝ) • w') := by
    calc (1 - 1 / 2) * ell A w + 1 / 2 * ell A w'
        = 1 / n * ∑ i, ((1 - 1 / 2) * Real.log (P A w i) + 1 / 2 * Real.log (P A w' i)) := by
          simp only [ell, sum_add_distrib, ← mul_sum]; ring
      _ < _ := h
  linarith [hmax _ hv, hmax w' hw', hmax' w hw]

/-- Z4 (Prop. `prop:atomosn` + `prop:rango`): with independent columns of `A`, the maximizer of `ℓ`
on the simplex is unique. -/
theorem maximizer_unique (hn : 0 < n) {A : Fin n → Fin m → ℝ} (hA : ∀ i j, 0 < A i j)
    (hind : ∀ c : Fin m → ℝ, (∀ i, ∑ j, A i j * c j = 0) → c = 0)
    {w w' : Fin m → ℝ} (hw : Simplex w) (hw' : Simplex w')
    (hmax : ∀ v, Simplex v → ell A v ≤ ell A w) (hmax' : ∀ v, Simplex v → ell A v ≤ ell A w') :
    w = w' := by
  have h := fitted_unique hn hA hw hw' hmax hmax'
  refine sub_eq_zero.1 (hind (w - w') fun i => ?_)
  have := h i
  simp only [P] at this
  simp only [Pi.sub_apply, mul_sub, sum_sub_distrib, this, sub_self]

/-- Z5 (Prop. `prop:rango`, Hessian): with independent columns and `P(w) > 0`,
`∑_i (P(v)_i / P(w)_i)² > 0` for `v ≠ 0`. By `sc_ell_line` this is the second derivative of
`-∑ log P` (that is, `-nℓ`) along `v`, so the Hessian `Aᵀ diag((Aw)_i^{-2}) A` is positive
definite. -/
theorem curvature_pos {A : Fin n → Fin m → ℝ} {w : Fin m → ℝ} (hw : ∀ i, 0 < P A w i)
    (hind : ∀ c : Fin m → ℝ, (∀ i, ∑ j, A i j * c j = 0) → c = 0)
    {v : Fin m → ℝ} (hv : v ≠ 0) : 0 < ∑ i, (P A v i / P A w i) ^ 2 := by
  obtain ⟨i, hi⟩ : ∃ i, P A v i ≠ 0 := by
    by_contra h
    push Not at h
    exact hv (hind v h)
  exact sum_pos' (fun i _ => sq_nonneg _)
    ⟨i, mem_univ _, sq_pos_of_ne_zero (div_ne_zero hi (hw i).ne')⟩

/-! ### Z6: Hessian identity in weights and positions (`d = 1`, `k` atoms)

`g` is any twice differentiable kernel (for `g = φ`: `g₁ u = -u φ(u)`, `g₂ u = (u² - 1) φ(u)`).
Along the line `t ↦ (p + t a, y + t b)` the density at `x_l` is `Q l t`. With
`D(y) = (1/n) ∑_l g(x_l - y)/P_l` and `P_l` frozen, `D'(y) = -(1/n) ∑_l g₁(x_l - y)/P_l` and
`D''(y) = (1/n) ∑_l g₂(x_l - y)/P_l`. -/

/-- `prop:rango` for the Gaussian kernel (d = 1): with distinct atoms and at least `k` distinct
data, the quadratic form of `A_Sᵀ diag((A_S w)_i⁻²) A_S` is positive in every nonzero direction. -/
theorem gauss_curvature_pos {k : ℕ} (x : Fin n → ℝ) (y : Fin k → ℝ) (hy : Function.Injective y)
    (e : Fin k → Fin n) (hxe : Function.Injective (x ∘ e)) {w v : Fin k → ℝ}
    (hw : ∀ i, 0 < P (fun i j => Real.exp (-(x i - y j) ^ 2 / 2) / Real.sqrt (2 * π)) w i)
    (hv : v ≠ 0) :
    0 < ∑ i, (P (fun i j => Real.exp (-(x i - y j) ^ 2 / 2) / Real.sqrt (2 * π)) v i /
      P (fun i j => Real.exp (-(x i - y j) ^ 2 / 2) / Real.sqrt (2 * π)) w i) ^ 2 :=
  curvature_pos hw (gauss_cols_indep x y hy e hxe) hv

namespace Hess

variable {k : ℕ} (g g1 : ℝ → ℝ) (x : Fin n → ℝ) (p a y b : Fin k → ℝ)

/-- Density at `x_l` at the point `(p + t a, y + t b)`. -/
def Q (l : Fin n) (t : ℝ) : ℝ := ∑ i, (p i + t * a i) * g (x l - (y i + t * b i))

/-- `d/dt Q l t`. -/
def Q1 (l : Fin n) (t : ℝ) : ℝ :=
  ∑ i, (a i * g (x l - (y i + t * b i)) - (p i + t * a i) * b i * g1 (x l - (y i + t * b i)))

/-- `ℓ` along the line. -/
def L (t : ℝ) : ℝ := 1 / n * ∑ l, Real.log (Q g x p a y b l t)

/-- First derivative of `ℓ` along the line. -/
def L1 (t : ℝ) : ℝ := 1 / n * ∑ l, Q1 g g1 x p a y b l t / Q g x p a y b l t

variable {g g1}

lemma hasDerivAt_Q (hg : ∀ u, HasDerivAt g (g1 u) u) (l : Fin n) (t : ℝ) :
    HasDerivAt (fun t => Q g x p a y b l t) (Q1 g g1 x p a y b l t) t := by
  have hu : ∀ i, HasDerivAt (fun t => x l - (y i + t * b i)) (-b i) t := fun i =>
    ((hasDerivAt_mul_const (x := t) (b i)).const_add (y i)).const_sub (x l)
  refine (HasDerivAt.fun_sum fun i (_ : i ∈ univ) =>
    ((hasDerivAt_mul_const (x := t) (a i)).const_add (p i)).fun_mul
      ((hg _).comp t (hu i))).congr_deriv ?_
  exact sum_congr rfl fun i _ => by simp only [Function.comp_apply]; ring

lemma hasDerivAt_Q1 {g2 : ℝ → ℝ} (hg : ∀ u, HasDerivAt g (g1 u) u)
    (hg1 : ∀ u, HasDerivAt g1 (g2 u) u) (l : Fin n) (t : ℝ) :
    HasDerivAt (fun t => Q1 g g1 x p a y b l t)
      (∑ i, (-2 * a i * b i * g1 (x l - (y i + t * b i))
        + (p i + t * a i) * b i ^ 2 * g2 (x l - (y i + t * b i)))) t := by
  have hu : ∀ i, HasDerivAt (fun t => x l - (y i + t * b i)) (-b i) t := fun i =>
    ((hasDerivAt_mul_const (x := t) (b i)).const_add (y i)).const_sub (x l)
  refine (HasDerivAt.fun_sum fun i (_ : i ∈ univ) =>
    (((hg _).comp t (hu i)).const_mul (a i)).fun_sub
      ((((hasDerivAt_mul_const (x := t) (a i)).const_add (p i)).mul_const (b i)).fun_mul
        ((hg1 _).comp t (hu i)))).congr_deriv ?_
  exact sum_congr rfl fun i _ => by simp only [Function.comp_apply]; ring

/-- Z6 (Hessian identity, `d = 1`): along `(a, b)`, `L' = L1`, and at `t = 0`, if `P_l ≠ 0` and
`D'(y_i) = 0` for all `i`, then
`L''(0) = ∑_i p_i b_i² D''(y_i) - (1/n) ∑_l (P'_l / P_l)²`,
with `P'_l = ∑_i (a_i g_{li} - p_i b_i g₁_{li})`.
-/
theorem hess_identity {g2 : ℝ → ℝ} (hg : ∀ u, HasDerivAt g (g1 u) u)
    (hg1 : ∀ u, HasDerivAt g1 (g2 u) u) :
    (∀ t, (∀ l, Q g x p a y b l t ≠ 0) → HasDerivAt (L g x p a y b) (L1 g g1 x p a y b t) t) ∧
    ((∀ l, ∑ i, p i * g (x l - y i) ≠ 0) →
      (∀ i, ∑ l, g1 (x l - y i) / ∑ j, p j * g (x l - y j) = 0) →
      HasDerivAt (L1 g g1 x p a y b)
        (∑ i, p i * b i ^ 2 * (1 / n * ∑ l, g2 (x l - y i) / ∑ j, p j * g (x l - y j))
          - 1 / n * ∑ l, ((∑ i, (a i * g (x l - y i) - p i * b i * g1 (x l - y i)))
              / ∑ j, p j * g (x l - y j)) ^ 2) 0) := by
  refine ⟨fun t h => ?_, fun hP hcrit => ?_⟩
  · exact ((HasDerivAt.fun_sum fun l (_ : l ∈ univ) =>
      (hasDerivAt_Q x p a y b hg l t).log (h l)).const_mul (1 / (n : ℝ)))
  have hQ0 : ∀ l, Q g x p a y b l 0 = ∑ j, p j * g (x l - y j) := fun l => by simp [Q]
  have hQ10 : ∀ l, Q1 g g1 x p a y b l 0
      = ∑ i, (a i * g (x l - y i) - p i * b i * g1 (x l - y i)) := fun l => by simp [Q1]
  refine ((HasDerivAt.fun_sum fun l (_ : l ∈ univ) =>
    (hasDerivAt_Q1 x p a y b hg hg1 l 0).fun_div (hasDerivAt_Q x p a y b hg l 0)
      (by rw [hQ0]; exact hP l)).const_mul (1 / (n : ℝ))).congr_deriv ?_
  simp only [hQ0, hQ10, zero_mul, add_zero]
  have e1 : ∀ S2 Pv P1v : ℝ, Pv ≠ 0 → (S2 * Pv - P1v * P1v) / Pv ^ 2 = S2 / Pv - (P1v / Pv) ^ 2 :=
    fun S2 Pv P1v h => by field_simp
  have e2 : ∀ l, (∑ i, (-2 * a i * b i * g1 (x l - y i) + p i * b i ^ 2 * g2 (x l - y i)))
      / ∑ j, p j * g (x l - y j)
      = ∑ i, (-2 * a i * b i * (g1 (x l - y i) / ∑ j, p j * g (x l - y j))
        + p i * b i ^ 2 * (g2 (x l - y i) / ∑ j, p j * g (x l - y j))) := fun l => by
    rw [sum_div]; exact sum_congr rfl fun i _ => by ring
  calc _ = 1 / (n : ℝ) * ∑ l, ((∑ i, (-2 * a i * b i * g1 (x l - y i)
          + p i * b i ^ 2 * g2 (x l - y i)))
        / ∑ j, p j * g (x l - y j) - ((∑ i, (a i * g (x l - y i) - p i * b i * g1 (x l - y i)))
          / ∑ j, p j * g (x l - y j)) ^ 2) := by
        congr 1; exact sum_congr rfl fun l _ => e1 _ _ _ (hP l)
    _ = _ := by
        rw [sum_sub_distrib, mul_sub]
        congr 1
        rw [sum_congr rfl fun l _ => e2 l, sum_comm, mul_sum]
        refine sum_congr rfl fun i _ => ?_
        rw [sum_add_distrib, ← mul_sum, ← mul_sum, hcrit i]
        ring

end Hess

end Npmle

end
