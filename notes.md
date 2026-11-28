# Notes: digesting Polyanskiy–Sellke (NPMLE.pdf)

Goal of the reading: find what survives in dimension $d \ge 2$ (question 4 of propuesta_v2).

Tags: **[PS]** = stated in NPMLE.pdf, **[PW20]** = stated in "Self regularizing property.pdf",
**[me]** = Claude's own derivation, not checked against a reference.

---

## 2026-11-21 — Introduction (§1, Prop 1.1) and §4

### Q2. Can the convolution (1.1) be taken with $N(0, I_d)$?

**Yes, the definition goes through verbatim.** [PS] themselves use it in §4, eq. (4.1): $P_\pi = \pi * N(0, I_d)$.

$$P_\pi(x) = \mathbb{E}_{y\sim\pi}\big[\varphi_d(x-y)\big], \qquad \varphi_d(z) = (2\pi)^{-d/2} e^{-\|z\|_2^2/2}, \qquad \ell_X(\pi) = \frac1n\sum_{i=1}^n \log P_\pi(x_i).$$

- $\ell_X$ is still concave in $\pi$: log of a linear functional of $\pi$. Nothing here uses $d=1$. [me]
- A known covariance $\Sigma \succ 0$ is no more general than $I_d$: whiten the data, $x \mapsto \Sigma^{-1/2}x$, and atoms map the same way. Only heteroscedastic noise ($\Sigma_i$ per point) is a different problem. [me]

### Q1. Do the optimality conditions of Prop 1.1 generalize with $|x-y| \to \|x-y\|_2$?

**Yes for the conditions themselves. No for uniqueness, and no for everything the paper builds on top of them.**

Define, for $y \in \mathbb{R}^d$,

$$D_{\pi,X}(y) = \frac1n \sum_{i=1}^n \frac{\varphi_d(x_i - y)}{P_\pi(x_i)}.$$

What carries over (the proofs only use concavity of $\ell$ on the convex set $\mathcal{P}(\mathbb{R}^d)$) [me]:

| 1D statement in [PS] | $d$-dimensional version | Status |
|---|---|---|
| (1.4) $\mathbb{E}_{y\sim\pi} D_{\pi,X}(y) = 1$ | same | holds, one-line computation |
| (1.5) $\frac{d}{dt}\ell(\pi_t)\big|_{0^+} = \int D_{\pi,X}\, d(\pi'-\pi)$ | same | holds |
| $D_{\hat\pi,X}(y) \le 1$ for all $y$ | same, $y \in \mathbb{R}^d$ | holds; take $\pi' = \delta_y$ in (1.5). This is necessary **and sufficient** for optimality |
| (1.6) $D_{\hat\pi,X}(y) = 1$ on the support | same | holds, from (1.4) plus $D \le 1$ |
| (1.6) $D'_{\hat\pi,X}(y) = 0$ on the support | $\nabla D_{\hat\pi,X}(y) = 0$ | holds, support points are global maxima of a smooth function |
| (1.7) $\mathrm{supp}(\hat\pi) \subseteq \arg\max D_{\hat\pi,X}$ | same | holds |
| second-order: $D'' \le 0$ on the support | $\nabla^2 D_{\hat\pi,X}(y) \preceq 0$ | holds |
| some maximizer has $\le n$ atoms | same | holds (Carathéodory in $\mathbb{R}^n$; Lindsay's argument is dimension-free) |
| fitted values $(P_{\hat\pi}(x_i))_i$ are unique | same | holds, strict concavity of $\log$ |
| support inside the range of the data | support inside the ball / convex hull of the data | [PS] p. 24 calls it "well-known" |
| **$\hat\pi$ is unique** | — | **fails**, see below |

Useful form of the gradient condition [me]:

$$\nabla D_{\pi,X}(y) = \frac1n \sum_i (x_i - y)\,\frac{\varphi_d(x_i-y)}{P_\pi(x_i)} = 0
\iff y = \frac{\sum_i w_i(y)\, x_i}{\sum_i w_i(y)}, \quad w_i(y) = \frac{\varphi_d(x_i-y)}{P_\pi(x_i)}.$$

So each atom is a weighted mean of the data, a fixed-point / mean-shift equation, in any dimension.

Dimension count still balances [me]: a $k$-atomic $\pi$ in $\mathbb{R}^d$ has $kd + (k-1)$ parameters;
the conditions give $k$ equations ($D=1$) plus $kd$ equations ($\nabla D = 0$), minus one redundant by (1.4). Same heuristic as [PS] p. ~14 for $d=1$ ($2k-1$ vs $2k$ minus one).

### What kind of derivative is $D_{\pi,X}$? (eq. 1.3) [me]

- $y$ is **not** a direction: it is a point of $\mathbb{R}$ (candidate atom location). Directions are signed measures $\nu = \pi' - \pi$, and $D_{\pi,X}$ is the function representing the derivative: $d\ell(\pi;\nu) = \int D_{\pi,X}\, d\nu$ (this is (1.5)).
- Pointwise meaning: direction $\delta_y - \pi$ gives derivative $D_{\pi,X}(y) - 1$. Hence the optimality condition $D \le 1$.
- **Fréchet:** on finite signed measures with the total variation norm, $\pi \mapsto P_\pi(x_i)$ is bounded linear (bounded kernel), so $\ell$ is Fréchet differentiable wherever all $P_\pi(x_i) > 0$, with derivative $\nu \mapsto \int D\,d\nu$. It coincides with the directional (Gateaux) derivative.
- Caveats:
  - $\mathcal{P}(\mathbb{R})$ has empty interior, so only feasible directions count: one-sided derivative ($t = 0^+$) and an inequality $D \le 1$, not "derivative $=0$".
  - $D$ is defined up to an additive constant on mass-zero directions. The normalisation $\mathbb{E}_\pi D = 1$ comes from extending $\ell$ to unnormalised measures: $\ell(c\pi) = \ell(\pi) + \log c$.
  - TV does not see atoms moving ($\|\delta_y - \delta_{y+h}\|_{TV} = 2$). Location derivatives are separate: $\partial \ell / \partial y_j = p_j\, D'_{\pi,X}(y_j)$. So (1.6) is two conditions: $D = 1$ (weights) and $D' = 0$ (locations). The problem is convex in $\pi$ but not in (weights, locations), which is where Newton runs.
- Dimension-free: in $\mathbb{R}^d$ replace $D'$ by $\nabla D$.

### Thm 1.3(B) and transition points (2026-11-23)

Question: does the open neighbourhood in 1.3(B) exclude points where the number of atoms changes?

- 1.3(B) is **deterministic and conditional**: if (II) and (III) of Thm 1.2 hold at $X$, then $\hat\pi(\tilde X) \in \Pi_k$ and is smooth for $\tilde X$ near $X$. Proof [PS, Lemma C.5]: implicit function theorem on $\gamma_k(\pi) = (D_\pi(y_j) - 1,\ D'_\pi(y_j))_{j \le k} \in \mathbb{R}^{2k}$; strictness makes the $2k \times 2k$ Jacobian invertible. The same Jacobian is the Hessian of $\ell_X$ on $\Pi_k$, which gives 1.3(A).
- So $G_k = \{X : \hat\pi(X) \in \Pi_k,\ \text{(II), (III) hold}\}$ is open and $k$ is locally constant on it.
- **Transitions exist** [me]: the $G_k$ are disjoint open sets and $\mathbb{R}^n$ is connected, so they cannot cover it once two values of $k$ occur (App. C: several do). The complement is closed and non-empty.
- At a transition strictness fails:
  - (II) fails: $D_{\hat\pi,X}(y) = 1$ at some $y \notin \mathrm{supp}\,\hat\pi$ — an atom born/dying with weight 0.
  - (III) fails: $D''_{\hat\pi,X}(y) = 0$ at an atom — split/merge.
- **Thm 1.2 is the probabilistic half**: for $X$ with a density and $n > (2k+2)^2$, the transition set has probability 0. It is not empty. [PS] p. 6: unstable $\hat\pi$ should be "a low-dimensional submanifold in parameter space".
- Consequences:
  - The neighbourhood radius is not uniform; it goes to 0 near a transition. This is the data-dependent constant $K$ in the running time, and our question 1 (explicit Newton region).
  - Data with ties/rounding have no density, so Thm 1.2 does not apply directly; see Remark 1.6 (partial genericity).
- [ ] Possible experiment: move one data point along a path, track $k$ and $\min_j |D''(y_j)|$, and watch Newton's basin shrink near the transition.

### What breaks in $d \ge 2$

1. **Uniqueness.** [PS] §4: the NPMLE for a spherical Gaussian mixture need not be unique; counterexample is $X$ = vertices of an equilateral triangle ([SGS24, Lemma 2]). Note [PW20] p. ~22 called uniqueness in $d\ge2$ *open* and conjectured it holds; the later [PS] says it is false. Only the fitted values are unique.
2. **Bound on the number of atoms.** Prop 1.4 ($|\mathrm{supp}\,\hat\pi| \le CL^2$ for data in $[-L,L]$) does **not** extend: [PS] Prop 4.2 builds bounded datasets in $\mathbb{R}^d$, $d \ge 2$, with $|\mathrm{supp}(\hat\pi^{(n)})| \to \infty$. Mechanism (Lemma 4.1): for data uniform on a sphere of radius $R$, the NPMLE is uniform on a sphere of radius $r < R$, i.e. a *continuous* measure.
3. **Strictness / genericity (Thm 1.2).** Not claimed beyond $d=1$. The proof uses a Fourier estimate for non-degenerate *curves* and [PW20]'s complex-analytic zero counting; [PW20] says extending that to several dimensions "appears challenging".
4. Consequently the Newton phase (needs strict, non-degenerate maxima and a finite $k$) has no guarantee in $d \ge 2$.

### Consequences for our plan

- The certificate side survives: $\max_y D_{\pi,X}(y) - 1$ is a valid duality-gap certificate in any $d$ (it is the Frank–Wolfe gap). What gets expensive is the maximization over $y \in \mathbb{R}^d$.
- We should measure convergence in fitted values / likelihood, not in atoms: with non-uniqueness, "distance to $\hat\pi$" is not well defined in general.
- Expect the number of atoms to grow with $n$ when the data have curved structure (sphere example). Good candidate for a synthetic experiment.

### Open items

- [ ] Read [SGS24, Lemma 2] (triangle counterexample): is non-uniqueness generic, or only for symmetric configurations? [PS] does not say.
- [ ] Check whether Thm 1.3(A) (local strong concavity on $\Pi_k$) has a $d$-dimensional analogue *assuming* strict conditions hold.
- [ ] Verify the [me] rows above by writing out the proofs (short).

---

## 2026-11-27 — Self-concordance and the Newton region (report from an Opus research agent)

Tags as before; **[agent]** = the agent's own derivation, numerically tested by it, not checked by a human. **[src]** = the agent read the statement in the source. **[recalled]** = from memory, unverified.

### Negative result [agent; the second-derivative formula re-derived by Claude]
For one data point, $f(y_j) = -\log P_\pi(x)$, with $u = x - y_j$ and posterior weight $w = p_j\varphi(u)/P_\pi(x)$:
$$f'' = w - w(1-w)u^2, \qquad f''' = -w(1-w)(1-2w)u^3 + 3w(1-w)u.$$
$f'' < 0$ when $u^2 > 1/(1-w)$, and on $f''=0$ we get $f''' = wu(2-w) \ne 0$. So no bound $|f'''| \le M f''^{\nu/2}$ holds for any $\nu$: each term is in **no** self-concordant or generalized self-concordant class, and sum/composition rules cannot work term by term. Any such statement must be about the whole sum and needs a lower bound on its curvature.

### Recommended criterion: Newton–Kantorovich in log-weights [agent]
- Variables $s_j = \log p_j$, objective $\tilde\ell(s,y) = \ell(e^s, y) - \sum_j e^{s_j}$ (no simplex constraint). Critical points have $\sum_j p_j = 1$, since $\partial_{s_j}\tilde\ell = p_j(D(y_j)-1)$ and $\sum_j p_j D(y_j) = 1$ for any positive $p$. [Claude checked this step.]
- At $z_0 = (s_0, y_0)$ compute $g = \nabla\tilde\ell$, $H = \nabla^2\tilde\ell$ ($2k \times 2k$), $\eta = \|H^{-1}g\|$, $\beta = 1/\min|\mathrm{eig}\,H|$, $L_r = \max_{i,j}|x_i - y_{0,j}| + 2\eta$,
  $$M = 2(1+L_r^2)^{3/2} + 1.5(1+L_r^2)^{1/2} + e^{2\eta}\max_j p_{0,j}.$$
- **Test:** $h = \beta M \eta \le 1/2$. Then Newton converges to the unique critical point in $B(z_0, t^*)$, $t^* = (1-\sqrt{1-2h})/(\beta M) \le 2\eta$, quadratically if $h < 1/2$.
- Extra check $\lambda_{\max}(H) + M t^* < 0$ makes the limit a strict local max. Global optimality is still the separate check $D \le 1$.
- Advantages over our crude $M_3/c^{3/2}$ bound: needs $\beta$ at $z_0$ only (not $c$ on a ball); $M$ has no $p_{\min}$ and no $e^{L^2}$ factor.
- $M$ held in 2000 random instances, about 10x conservative, so the test can fail when Newton is already converging.
- [ ] Verify the bound $|D^3\tilde\ell| \le 2A^3 + 1.5A + \max p$, $A = (1+L^2)^{1/2}$, by hand.

### Alternatives
- Smale $\alpha$-test: $\alpha = \|H^{-1}g\|\gamma < (13-3\sqrt{17})/4 \approx 0.1577$ gives exactly a Shub–Smale approximate zero as in [PS] Def. 1 (Burr–Lee–Leykin, arXiv:1901.10384, Thm 6 [src]); $\gamma$ via Cauchy estimates (their Lemma 10 [src]). Sketch only, constants worse.
- Generalized self-concordance, $\nu = 2$ (Sun–Tran-Dinh, arXiv:1703.04599, Thm 3(a) [src]): only local, needs $\sigma_{\min}$ on a region, barely better than what we have. Useful in the weights-only phase.

### What [PS] actually uses [src]
Prop. D.1 (from Stoer–Bulirsch Thm 5.3.2): Hessian $C$-Lipschitz on $B_r$, $\nabla^2\ell \preceq -I/\beta$ on $B_r$, $\|H^{-1}\nabla\ell\| \le \alpha$. Their constants (Lemma 1.18) carry $e^{2L^2}$, $e^{4L^2}$. The exact formula for $h$ was garbled in extraction: check in the PDF.

### For the grid phase ($-\sum_i\log(a_i^\top p)$ on the simplex) — abstracts only
Zhao–Freund arXiv:2010.08999 (FW for log-homogeneous barriers); Dvurechensky et al. arXiv:2002.04320 (FW for self-concordant objectives); Carderera–Besançon–Pokutta arXiv:2105.13913 (FW for generalized self-concordant, step $2/(t+2)$).

### Not found
Any self-concordance rule for log-sum-exp of concave quadratics; explicit bounds on Smale's $\gamma$ for Gaussian mixtures; explicit Newton radii for empirical Gaussian-mixture likelihoods.

### [recalled], unverified
Boyd–Vandenberghe §9.6 calculus rules; quadratic region $\lambda < (3-\sqrt5)/2$; Deuflhard's affine-covariant Kantorovich; Balakrishnan–Wainwright–Yu EM basin (population result).

---

## 2026-11-27 — Bounds on $|\mathrm{supp}\,\hat\pi|$ in $d \ge 2$ (report from an Opus research agent)

**[R]** = the agent read the statement in the source; **[M]** = the agent's own argument or heuristic. Claude verified none of the sources. All 2026 items are arXiv preprints, not peer-reviewed.

### Bottom line
For the unconstrained NPMLE on $\mathbb{R}^d$, $d \ge 2$, nothing better than $n$ is proved. A log-type bound with exponent $d$ is proved only for the NPMLE **constrained to a fixed cube**, with data from a mixture whose prior lives in that cube. The unconstrained case is still the Polyanskiy–Wu conjecture.

| $d$ | proved upper bound | lower bound / example | conjecture |
|---|---|---|---|
| 1 | $C(x_{\max}-x_{\min})^2$, so $O(\log n)$ subgaussian [PW20 Thm 1, R] | $\Omega(\log n)$ for Gaussian prior, $\sigma>1$ [PW20 Rem. 1, R] | settled up to constants |
| 2 | $\le n$ for a.e. data; constrained to a cube: $O_P((\log n/\log\log n)^2)$ [HSW Thm 1.1, R] | $n=3$ with a 4-atom NPMLE [SGS Lemma 2, R]; bounded data with $|\mathrm{supp}|\to\infty$ [PS Prop 4.2, R] | $(\log n)^2$ [M] |
| 3 | $\le n$ for a.e. data; constrained: $O_P((\log n/\log\log n)^3)$ [HSW, R] | same | $(\log n)^3$ [M] |
| $d$ | $\le n$ for a.e. data; constrained: $B^{2d}(\log n/\log\log n)^d$ [HSW, R] | $\Omega(A^{2d})$ modes for means in $[-A,A]^d$ [KK20 Prop 3, R] (modes, not NPMLE atoms) | $O_P((\log n)^d)$ [M]; PW20 conjecture $(\log n)^{C(d)}$ [R] |

Pattern: exponent $d$. It comes from $R^{2d}$ with $R^2 \sim \log n$, and matches $d=1$, the constrained theorem, and KK20.

### New structural facts in $d \ge 2$ (change our Table "Qué se conserva")
- Every NPMLE is finitely supported, any $d$ (H. Wang, arXiv:2608.16675, Thm 2 [R]); every isotropic Gaussian mixture has a finite critical set (Thm 1), so $\arg\max D$ is never a continuum.
- The NPMLE is **unique for Lebesgue-a.e. data** (H. Wang, arXiv:2609.23903, Thm 1 [R]; proofs AI-assisted per the paper). This answers our open item "is non-uniqueness generic?": no. The triangle example is non-generic.
- A non-extreme NPMLE can have more than $n$ atoms (SGS: $n=3$, 4 atoms), so "$\le n$" holds for some NPMLE / a.e. data, consistent with our Prop. "a lo más $n$ átomos".
- The set of NPMLEs is a polytope: weights $w \ge 0$ on $E = \arg\max D$ with $Aw = \hat p$ [M].

### The constrained result (Han–Shen–Wu, arXiv:2610.40566, Oct 2026) [R]
$\hat G$ maximises over $\mathcal{P}([-M,M]^d)$, data i.i.d. from $p_{G^*}$, $G^* \in \mathcal{P}([-M,M]^d)$. Thm 1.1: $\sup_{G^*} P(|\mathrm{supp}\,\hat G| > B^{2d}L_n^d) \le Ce^{-cB\sqrt{L_n}} + n^{-c}$, $L_n = \log n/\log\log n$. Thm 1.2: finite $G^*$ gives $O_P(1)$. Method: a Jensen-type count of critical points needing a lower bound on $|\nabla F|$ on a whole complex sphere, obtained with high probability. They say the unconstrained case (radius $\sqrt{\log n}$) is open.

### Why the $d=1$ proof does not extend [M]
In 1-D Jensen's formula needs $|F'|$ bounded below at one point, free because $D$ is monotone outside the data range. In $d\ge2$ one needs a lower bound on a complex sphere; the sphere example shows $\nabla D$ can be nearly zero along a $(d-1)$-sphere, so no deterministic bound exists and any proof must use randomness. No range-only bound $g_d(L)$ can hold even for generic data.

### Sphere example, quantitative heuristic [M]
About $(R\sqrt{\log n})^{d-1}$ atoms: $(\log n)^{1/2}$ in $d=2$, $\log n$ in $d=3$ at fixed $R$. Breaks range-only bounds, not the conjecture.

### Mode-count bounds for $D$ (exponential in $n^2$, useless next to $n$)
Améndola–Engström–Haase arXiv:1702.05066 Thm 10; Nguyen arXiv:2605.15531 Cor 3.15/3.20; Duistermaat triangle counterexample (3 components, 4 modes).

### Not found / not verified
Any deterministic bound below $n$ for the unconstrained NPMLE in $d\ge2$; any proved result for unconstrained random data; a rate for the sphere example. HSW credit Wang with "$O(n^d)$ atoms deterministically" but the agent found no such bound in Wang's paper. KK20 = Kashyap–Krishnapur arXiv:2005.01580.

---

## 2026-11-27 — PDHG for the NPMLE, question 2 (report from an Opus research agent)

**[src]** read in the source by the agent; **[agent]** its own derivation or experiment; **[recalled]** unverified. Claude checked none of the sources.

### Answer
- **Search phase:** PDHG can stand in for Frank–Wolfe only as **restarted PDHG with primal-weight balancing** (PDLP-style), stopped by the exact duality gap. Same $O(nm)$ per iteration as FW, exact zeros, free dual certificate. It does not remove the obstacle: a merge-ready support appears only once the gap is below the complementarity margin $\delta = 1 - \max_{j\notin S} D_j$, which is tiny on a grid (measured $10^{-5}$ to $6\cdot10^{-8}$).
- **Refinement phase:** PDHG should not replace Newton: weights only on a fixed grid, at best local linear convergence with an ill-conditioned rate, vs quadratic at $O(nk^2)$ per step.
- Plain, accelerated, diagonal-preconditioned and entropic PDHG are not reliably better than plain PDHG.
- No prior use of PDHG / Chambolle–Pock for the NPMLE was found.

### Theorems to cite
- Chambolle–Pock 2011, Thm 1 [src]: finite dimension, saddle point exists, $\theta=1$, $\tau\sigma L^2 < 1$ (**strict**): bounded iterates, ergodic partial gap $\le D(B_1,B_2)/N$, convergence of the iterates. No Lipschitz condition needed, so our $G$, $F^*$ qualify. The 2016 paper (Thm 1, cond. (15)) allows equality for the ergodic rate only. Caveat [agent]: turning the partial gap into the true gap can cost a constant $e^{O(L^2)}/n$.
- Accelerated $O(1/N^2)$ (CP 2011 Alg. 2 / Thm 2) needs strong convexity on the whole domain; our $F^*$ fails it (curvature $1/(n\nu^2)\to0$) [src]. Fix [agent]: add the box $\nu_i \le 1/\max_j A_{ij}$, valid at the optimum; then $\gamma = \min_i(\max_jA_{ij})^2/n$, rate only for $\nu$.
- Liang–Fadili–Peyré 2018, Thm 3.3/3.11 [src]: under strict complementarity ($D_j<1$ off the support), plain PDHG identifies the support in finite time, then converges locally linearly. No bound on the identification time.
- Linear sharpness (Applegate et al.) fails near the optimum here; the relevant notion is a quadratic error bound / metric subregularity (Fercoq 2023 [src]). That it holds for our problem is the agent's inference, not proved.

### Exact duality gap, usable as restart and stopping criterion [agent]
For any $w\in\Delta_m$, $\nu>0$, with $s=\max_j(A^\top\nu)_j$: $\mathrm{gap}(w,\nu) = f(Aw) - \frac1n\sum_i\log(n\nu_i/s)$. Finite and exact; one extra $Aw$. With $\nu = 1/(nAw)$ it is $\log\max_jD_j$, our certificate.

### EM as mirror descent [agent]
EM on the weights is exactly mirror descent with step 1 in $\eta=\log w$ (Bregman distance KL). Entropic PDHG with exact dual response and no extrapolation is $w_j \propto w_je^{\tau D_j}$, equal to EM to first order in $D-1$ at $\tau=1$.

### Variants ready to code (all keep our $\nu$-step)
- V1 restarted: $\tau=\eta/\omega$, $\sigma=\eta\omega$, $\eta = 0.99/\|A\|$; every 64 iterations compare gap(current) and gap(epoch average), restart from the smaller if it is $\le0.2\times$ the gap at the last restart (or $\le0.8\times$ and increasing); at each restart $\omega\leftarrow\sqrt{\omega\|\Delta\nu\|/\|\Delta w\|}$.
- V2 diagonal: $\tau_j = 1/(\omega c_j)$, $\sigma_i=\omega/r_i$ (column and row sums of $A$).
- V3 accelerated with the box on $\nu$. V4 entropic: $w_j\leftarrow w_je^{\tau(A^\top\nu)_j}/Z$, $\tau\sigma\max_j\|a_j\|^2\le1$.

### Agent's experiments (one seed each, three small instances — not a benchmark)
Iterations to reach a duality gap, $d=1$:

| instance | method | gap $\le10^{-5}$ | gap $\le10^{-7}$ | support identified |
|---|---|---|---|---|
| 3 atoms, $n=200$, $m=80$ | EM | 14k | no | no |
| | FW | 25k | no | no |
| | plain PDHG | 67k | no | no |
| | restarted | 43k | 50k | at 45k |
| | diagonal | 24k | 59k | at 56k |
| | accelerated | 11k | 68k | at 64k |
| 3 atoms, $n=1000$, $m=100$ | restarted | 21k | 31k | at 29k |
| | others | $\ge$20k (FW) | no | no |
| uniform prior, $n=2000$, $m=200$ | FW | 27k | no | no |
| | all PDHG | no | no | no |

Thresholded iterates at gap $\le10^{-5}$: EM and FW have 13–45 nonzeros in runs of size 4–10; only restarted PDHG on $n=1000$ gave mergeable runs [1,2,2,2].

### Existing solvers [src]
Koenker–Mizera / REBayes: Mosek interior point on the dual. mixsqp (Kim et al., JCGS 2020): active-set SQP. Zhang–Cui–Sen–Toh (JMLR 2024): semismooth-Newton augmented Lagrangian on the dual, with quadratic growth of (D) proved.

### References
Chambolle–Pock JMIV 2011; Chambolle–Pock Math. Program. 2016; Applegate–Hinder–Lu–Lubin arXiv:2105.12715; Fercoq arXiv:2206.03041; Liang–Fadili–Peyré arXiv:1705.01926; Yuan–Zeng–Zhang JMLR 2020; Zhang–Cui–Sen–Toh arXiv:2208.07514; Kim–Carbonetto–Stephens–Anitescu arXiv:1806.01412.

---

## 2026-11-27 — Lean: reusable repositories and axiomatization (report from an Opus agent)

Mathlib items were checked by grep in our local copy; other repos read over the web. Lean mechanics are from the agent's memory, not tested.

### Recommended order
1. **No axioms, ~1 session:** the nondegeneracy core behind [PS] Thm 1.3(A): (i) [PS] Lemma 2.6 with $d_j=1$ — $\sum_{i\le k}c_ie^{xy_i}$ with distinct $y_i$, $c\ne0$ has at most $k-1$ real zeros (induction + Rolle; this is also our Prop. "rango"); (ii) Gaussian kernel columns are linearly independent for $n\ge k$ distinct data; (iii) Hessian identity [agent, unverified]: if $D'(y_i)=0$ for all $i$, then for $v=(a,b)$, $v^\top Hv = \sum_ip_ib_i^2D''(y_i) - \frac1n\sum_l(P'_l/P_l)^2$; so $D''<0$ at the atoms and $p_i>0$ give $H\prec0$.
2. **No axioms, 1–2 sessions:** [PS] Prop 1.1 in measure form on $[-L,L]$ (existence via Prokhorov, (1.4)–(1.5), $D\le1$, support $\subseteq\arg\max D$), uniqueness left as an assumption.
3. **With assumptions:** Thm 1.3(B) via Mathlib's smooth implicit function theorem, uniqueness assumed. "Smooth branch of nondegenerate stationary points": hours after step 1. Full version (the branch is the NPMLE of $\tilde X$): several days; the hard step is $D\le1$ globally for nearby data.

### In Mathlib (our version)
- Weak compactness: `MeasureTheory/Measure/Prokhorov.lean` (`isCompact_setOfPred_finiteMeasure_eq_of_compactSpace`, tightness lemmas); `Measure.support`.
- Implicit function theorem, smooth: `Analysis/Calculus/ImplicitContDiff.lean` (`ContDiffAt.implicitFunction`, `ContDiffAt.contDiffAt_implicitFunction`); `Matrix.PosDef.isUnit`.
- Jensen's formula and zero counting: `Analysis/Complex/JensenFormula.lean` (`AnalyticOnNhd.sum_divisor_le`) — the tool PW20 needs.
- Rolle (`exists_deriv_eq_zero`); `Polynomial.card_roots_toFinset_le_derivative` as a proof template.
- Carathéodory (`convexHull_eq_union`, `eq_pos_convex_span_of_mem_convexHull`); `geometric_hahn_banach_point_closed`.
- `StrongConcaveOn`, `ContractingWith`, `gaussianPDFReal`, `klDiv`.
- Not in Mathlib: Wasserstein distance, Kantorovich/Newton convergence, Frank–Wolfe, self-concordance, EM, total positivity, Fourier decay along curves, linear independence of exponentials, Hessian ⇒ local strong convexity.

### Other repositories (all Apache-2.0)
- `optsuite/optlib` (Lean 4.13, ~24 releases behind): gradient methods, proximal, ADMM, KKT, weak duality. No FW, Newton or self-concordance. Needs manual porting.
- `victorliu5296/newton-kantorovich-theorem` (Lean 4.10, abandoned 2024): Newton–Kantorovich in Banach spaces, ~650 lines. Candidate to port for [PS] Prop D.1 and our Prop. "kant".
- `Hydrodynamical/Vlasov_Meanfield_Formalization` (Lean 4.29, active): `wasserstein1` with basic properties, depends only on Mathlib; copy the file.
- Carleson project: only the linear-phase van der Corput, not what [PS] Prop 2.2 needs.
- lake needs an exactly matching Mathlib: copy files instead of `require`.

### Axiomatization design
- Do not use `axiom`: it is global, and an inconsistent one proves False everywhere. Pass deep results as **hypotheses**: `def PW20Bound : Prop := ...`, theorems `(h : PW20Bound) → ...`, or a Prop-valued class. `#print axioms` stays clean and the dependence shows in the statement; a false hypothesis only makes the conditional results vacuous.
- Guards: transcribe cited statements literally ($\exists C$ before $\forall n$); avoid junk values (`log 0 = 0`, `x/0 = 0`); test each hypothesis on a trivial instance ($n=1$, NPMLE $=\delta_{x_1}$).
- Legitimate to assume (external theorems): A1 uniqueness in $d=1$ (Lindsay–Roeder); A2 PW20 Thm 1; A3 Newton–Kantorovich ([PS] Prop D.1); A4 Fourier decay ([PS] Prop 2.2).
- Not to assume (the paper's own results): Thm 1.2 (II)/(III), Lemma 4.1.
- Effort: Prop 1.1 without uniqueness 1–3 days; 1.3(A) as Hessian $\prec0$ hours–1 day; 1.3(C) multi-day; Thm 1.2, 1.9, 1.10 not realistic now; Prop 4.2 given Lemma 4.1 2–4 days.
