"""Numerics for the NPMLE of Gaussian location mixtures (notation of proyecto.tex). Pure numpy, d = 1, 2, 3."""
import time
import numpy as np

ATOM_TOL = 1e-3  # an atom counts (and survives the merge) if its weight is > ATOM_TOL


def _s2(X, sigma):
    """Per-observation noise variances sigma_i^2 as an (n, 1) column (ones when sigma is None: x_i ~ N(y_i, I))."""
    return np.ones((len(X), 1)) if sigma is None else np.asarray(sigma, float)[:, None] ** 2


def phi(X, Y, sigma=None):
    """A_ij = phi_i(x_i - y_j) = N(x_i; y_j, sigma_i^2 I) density, shape (n, m)."""
    d = X.shape[1]; s2 = _s2(X, sigma)
    return np.exp(-((X[:, None, :] - Y[None, :, :]) ** 2).sum(-1) / (2 * s2)) / (2 * np.pi * s2) ** (d / 2)


def D_en(X, Y, p, G, sigma=None):
    """D_{pi,X} evaluated at the points G, with pi = sum p_j delta_{y_j} normalised to mass 1."""
    P = phi(X, Y, sigma) @ (p / p.sum())
    return phi(X, G, sigma).T @ (1 / P) / len(X)


# ---------------------------------------------------------------- data
FAMILIAS = ["separados", "cercanos", "continua", "esfera"]


def generar(familia, d, n, seed):
    """Returns X (n,d) and the true mixing distribution (Y, p). Continuous priors are given by a fixed discretisation."""
    rng = np.random.default_rng(seed)
    if familia == "separados":
        Y = {1: [[-4.0], [0.0], [4.0]],
             2: [[4 * np.cos(a), 4 * np.sin(a)] for a in 2 * np.pi * np.arange(3) / 3],
             3: (4 / np.sqrt(3)) * np.array([[1, 1, 1], [1, -1, -1], [-1, 1, -1], [-1, -1, 1]])}[d]
        Y = np.array(Y, float)
    elif familia == "cercanos":
        Y = np.zeros((2, d)); Y[:, 0] = [-1, 1]
    elif familia == "continua":  # uniform on [-3, 3]^d
        Y = (np.arange(4000)[:, None] + 0.5) / 4000 * 6 - 3 if d == 1 else np.random.default_rng(seed + 1).uniform(-3, 3, (4000, d))
    elif familia == "esfera":  # uniform on the sphere of radius 4
        if d == 1:
            raise ValueError("la familia 'esfera' requiere d >= 2")
        Z = np.random.default_rng(seed + 1).standard_normal((4000, d))
        Y = 4 * Z / np.linalg.norm(Z, axis=1, keepdims=True)
    else:
        raise ValueError(familia)
    p = np.full(len(Y), 1 / len(Y))
    if familia in ("separados", "cercanos"):
        theta = Y[rng.choice(len(Y), n, p=p)]
    elif familia == "continua":
        theta = rng.uniform(-3, 3, (n, d))
    else:
        Z = rng.standard_normal((n, d)); theta = 4 * Z / np.linalg.norm(Z, axis=1, keepdims=True)
    return theta + rng.standard_normal((n, d)), (Y, p)


def candidatos(X, modo="grilla", res=100):
    """Candidate atoms: a res^d grid on the bounding box of the data, or the data points themselves."""
    if modo == "datos":
        return X.copy()
    ejes = [np.linspace(a, b, res) for a, b in zip(X.min(0), X.max(0))]
    return np.stack(np.meshgrid(*ejes, indexing="ij"), -1).reshape(-1, X.shape[1])


def grilla_fina(X):
    """Set on which the 'fine' gap is evaluated: grid on the bounding box (by (proy) the sup of D is attained in conv X)."""
    return candidatos(X, "grilla", {1: 2001, 2: 101, 3: 21}[X.shape[1]])


def brecha_fina(X, Y, p, AG=None, top=20, iters=200, sigma=None):
    """'Fine gap': max of D - 1 over grilla_fina(X) (AG = phi(X, grilla_fina(X)) if precomputed), refined by a bounded local
    ascent of D from the `top` best grid points and the atoms with weight > ATOM_TOL (clipped to the data box): the mean-shift
    step y <- sum_i w_i(y) x_i / sum_i w_i(y), w_i = phi_i(x_i - y)/(P(x_i) sigma_i^2), stays in conv X and never decreases D
    (asserted). A lower bound on sup_y D - 1, not a rigorous certificate; if it is > 0, pi is not an NPMLE."""
    q = p / p.sum(); P = phi(X, Y, sigma) @ q; c = 1 / _s2(X, sigma)
    G = grilla_fina(X)
    with np.errstate(divide="ignore", over="ignore", invalid="ignore"):
        Dg = (phi(X, G, sigma) if AG is None else AG).T @ (1 / P) / len(X)
    if P.min() < 1e-250:  # degenerate mixture (e.g. a diverged k-fixed Newton run): D ~ 1/P is astronomical or inf; grid value only
        return Dg.max() - 1
    Z = np.clip(np.r_[G[np.argsort(Dg)[-top:]], Y[q > ATOM_TOL]], X.min(0), X.max(0))
    W = phi(X, Z, sigma) / P[:, None]; D = W.mean(0)
    for _ in range(iters):
        Zn = ((W * c).T @ X) / (W * c).sum(0)[:, None]
        W = phi(X, Zn, sigma) / P[:, None]; Dn = W.mean(0)
        assert np.all(Dn >= D * (1 - 1e-12)), "mean shift decreased D"
        D, mov, Z = Dn, np.abs(Zn - Z).max(), Zn
        if mov < 1e-10:
            break
    return max(Dg.max(), D.max()) - 1


def brecha_certificada(X, Y, p, sigma=None, eps=None, tol=1e-12):
    """Upper bound on sup_y D - 1 (d = 1). Any global maximiser y* of D lies in [min x, max x] and has D'(y*) = 0, so if every
    point of that interval is within eps/2 of a grid point, sup D <= max_grid D + B eps^2/8 with
    B = (1/n) sum_i phi_i(0)/(sigma_i^2 P(x_i)) >= sup |D''| (|(t-1)e^{-t/2}| <= 1). The grid is built by refinement: start
    with grilla_fina's cells, split by 20 every cell whose centre g has D(g) + B h^2/8 >= best D so far (h = cell width; a
    discarded cell cannot contain y*), until h <= eps or more than 1e5 cells are
    left (then the returned eps is larger than asked). eps=None: the largest eps with B eps^2/8 <= tol.
    Returns (bound, eps used, B eps^2/8). Floating-point rounding is not accounted for."""
    assert X.shape[1] == 1
    P = phi(X, Y, sigma) @ (p / p.sum()); s2 = _s2(X, sigma)[:, 0]
    B = np.mean(1 / (np.sqrt(2 * np.pi * s2) * s2 * P))
    eps = np.sqrt(8 * tol / B) if eps is None else eps
    G = grilla_fina(X)[:, 0]; h = G[1] - G[0]; best = -np.inf
    while True:
        K = max(1, int(2e7 // len(X)))  # chunks of the n x |G| kernel matrix
        Dg = np.concatenate([D_en(X, Y, p, G[i:i + K, None], sigma) for i in range(0, len(G), K)])
        best = max(best, Dg.max())
        G = G[Dg + B * h ** 2 / 8 >= best * (1 - 1e-12)]  # slack for rounding in D: keeps more cells, never fewer
        if h <= eps or len(G) > 1e5:  # shortcut: stops early (larger eps, still a valid bound) when D is flat near its max
            return best - 1 + B * h ** 2 / 8, h, B * h ** 2 / 8
        G = (G[:, None] + h * ((np.arange(20) + 0.5) / 20 - 0.5)).ravel(); h /= 20


# ---------------------------------------------------------------- history
class _Hist:
    """Per-iteration ell, gap (max of D-1 over the candidate atoms C), cumulative step time; snapshots of (Y, p).
    Weights-only methods (Y=None) also record the exact duality gap dgap (Prop. brecha) and the support bits."""

    def __init__(s, X, AC, iters, zero=0.0, sigma=None):
        s.X, s.AC, s.T, s.zero, s.sigma = X, AC, 0.0, zero, sigma
        s.ell, s.gap, s.dgap, s.supp, s.time, s.snaps = [], [], [], [], [], {}
        s.keep = set(np.linspace(0, iters, 150).astype(int)) | set(np.geomspace(1, iters + 1, 80).astype(int) - 1)

    def add(s, t, Y, p, dt, nu=None):
        """Y=None means the atoms are the candidates C; then returns dgap (stopping criterion), else max D - 1 on C.
        nu=None means nu_i = 1/(n (Aw)_i), for which dgap = log max_j D(y_j)."""
        s.T += dt
        q = p / p.sum()
        P = (s.AC if Y is None else phi(s.X, Y, s.sigma)) @ q
        D = s.AC.T @ (1 / P) / len(s.X)
        g = D.max() - 1
        s.ell.append(np.mean(np.log(P))); s.gap.append(g); s.time.append(s.T)
        if t in s.keep:
            s.snaps[t] = (Y, q.copy())
        if Y is not None:
            return g
        s.dgap.append(np.log(D.max()) if nu is None else brecha_dual(s.AC, q, nu))
        s.supp.append(np.packbits(p > s.zero))
        return s.dgap[-1]

    def out(s, Y, p, conv, **kw):
        s.snaps[len(s.ell) - 1] = (Y, p / p.sum())
        s.snaps = {t: (Y if y is None else y, q) for t, (y, q) in s.snaps.items()}
        extra = dict(dgap=np.array(s.dgap), supp=s.supp, zero=s.zero) if s.dgap else {}
        return dict(ell=np.array(s.ell), gap=np.array(s.gap), time=np.array(s.time), snaps=s.snaps,
                    Y=Y, p=p / p.sum(), iters=len(s.ell) - 1, conv=conv, **extra, **kw)


# ---------------------------------------------------------------- fixed atoms: weights only
def brecha_dual(A, w, nu):
    """Exact duality gap of Prop. brecha: f(Aw) - (1/n) sum_i log(n nu_i / s), s = max_j (A^T nu)_j."""
    n = len(nu)
    return -np.mean(np.log(A @ w)) - np.mean(np.log(n * nu / (A.T @ nu).max()))


def proj_simplex(v):  # from check_pdhg.py
    u = np.sort(v)[::-1]; css = np.cumsum(u) - 1
    k = np.nonzero(u - css/np.arange(1, len(v)+1) > 0)[0][-1]
    return np.maximum(v - css[k]/(k+1), 0)


def frank_wolfe(X, C, A, iters, tol):
    """Algorithm 1 with gamma_t = 2/(t+2), started at the best single atom; stops when dgap = log max_j D(y_j) <= tol."""
    H = _Hist(X, A, iters)
    t0 = time.perf_counter()
    n, m = A.shape
    w = np.zeros(m); w[np.argmax(np.log(A).sum(0))] = 1
    dt = time.perf_counter() - t0
    for t in range(iters + 1):
        if H.add(t, None, w, dt) <= tol:
            return H.out(C, w, True)
        t0 = time.perf_counter()
        D = A.T @ (1 / (A @ w)) / n
        g = 2 / (t + 2); w *= 1 - g; w[np.argmax(D)] += g
        dt = time.perf_counter() - t0
    return H.out(C, w, False)


def _pdhg_paso(A, w, nu, tau, sigma):
    n = len(nu)
    w_new = proj_simplex(w + tau * (A.T @ nu))
    a = nu - sigma * (A @ (2 * w_new - w))
    return w_new, (a + np.sqrt(a * a + 4 * sigma / n)) / 2


def pdhg(X, C, A, iters, tol):
    """(pdhg-w), (pdhg-nu) with tau = sigma = 0.99/||A||_2, as in check_pdhg.py; stops when dgap(w, nu) <= tol."""
    H = _Hist(X, A, iters)
    t0 = time.perf_counter()
    n, m = A.shape
    tau = sigma = 0.99 / np.linalg.norm(A, 2)
    w = np.ones(m) / m; nu = 1 / (n * (A @ w))
    dt = time.perf_counter() - t0
    for t in range(iters + 1):
        if H.add(t, None, w, dt, nu) <= tol:
            return H.out(C, w, True, nu=nu)
        t0 = time.perf_counter()
        w, nu = _pdhg_paso(A, w, nu, tau, sigma)
        dt = time.perf_counter() - t0
    return H.out(C, w, False, nu=nu)


def pdhg_reinicios(X, C, A, iters, tol, cada=64):
    """Restarted PDHG (section 'Variantes', 'Reinicios'): tau = eta/omega, sigma = eta*omega, eta = 0.99/||A||_2, omega = 1 at start.
    Every `cada` iterations the candidate is the current iterate or the epoch average, whichever has smaller dgap; restart from it
    if its dgap <= 0.2 * dgap at the last restart, or <= 0.8 * that and larger than at the previous check of the epoch.
    At a restart omega <- sqrt(omega ||dnu|| / ||dw||), with the changes measured from the last restart point."""
    H = _Hist(X, A, iters)
    t0 = time.perf_counter()
    n, m = A.shape
    eta = 0.99 / np.linalg.norm(A, 2); omega = 1.0
    w = np.ones(m) / m; nu = 1 / (n * (A @ w))
    w0, nu0, g0, gprev = w, nu, brecha_dual(A, w, nu), np.inf
    sw, snu, cnt, reinicios = np.zeros(m), np.zeros(n), 0, []
    dt = time.perf_counter() - t0
    for t in range(iters + 1):
        if H.add(t, None, w, dt, nu) <= tol:
            return H.out(C, w, True, nu=nu, reinicios=reinicios)
        t0 = time.perf_counter()
        w, nu = _pdhg_paso(A, w, nu, eta / omega, eta * omega)
        sw += w; snu += nu; cnt += 1
        if cnt % cada == 0:
            wa, nua = sw / cnt, snu / cnt
            gc, ga = brecha_dual(A, w, nu), brecha_dual(A, wa, nua)
            wc, nuc, g = (w, nu, gc) if gc <= ga else (wa, nua, ga)
            if g <= 0.2 * g0 or (g <= 0.8 * g0 and g > gprev):
                dw, dnu = np.linalg.norm(wc - w0), np.linalg.norm(nuc - nu0)
                if dw > 0 and dnu > 0:
                    omega = np.sqrt(omega * dnu / dw)
                w, nu = wc.copy(), nuc.copy()
                w0, nu0, g0, gprev = w, nu, g, np.inf
                sw, snu, cnt = np.zeros(m), np.zeros(n), 0
                reinicios.append(t + 1)
            else:
                gprev = g
        dt = time.perf_counter() - t0
    return H.out(C, w, False, nu=nu, reinicios=reinicios)


EM_ZERO = 1e-8  # EM weights are never exactly 0: support = {w_j > EM_ZERO}


def em_pesos(X, C, A, iters, tol):
    """EM on the weights, w_j <- w_j D(y_j), from uniform weights; stops when dgap = log max_j D(y_j) <= tol."""
    H = _Hist(X, A, iters, zero=EM_ZERO)
    n, m = A.shape
    w = np.ones(m) / m
    dt = 0.0
    for t in range(iters + 1):
        if H.add(t, None, w, dt) <= tol:
            return H.out(C, w, True)
        t0 = time.perf_counter()
        w = w * (A.T @ (1 / (A @ w))) / n
        dt = time.perf_counter() - t0
    return H.out(C, w, False)


def _newton_simplice(A, F, w0, iters=500):
    """min f(A w) over the simplex with w_j = 0 off the mask F, from w0 (feasible, may have zeros in F): Newton on {sum w = 1}
    with backtracking, so f decreases monotonically; a weight that blocks a full step is set to 0 and leaves F.
    Returns w and the final F."""
    n, m = A.shape
    idx = np.flatnonzero(F); ws = w0[idx].copy()
    for _ in range(iters):
        As = A[:, idx]; P = As @ ws; k = len(idx)
        g = -As.T @ (1 / P) / n; B = As / P[:, None]
        K = np.block([[B.T @ B / n, np.ones((k, 1))], [np.ones((1, k)), np.zeros((1, 1))]])
        try:
            dw = np.linalg.solve(K, np.r_[-g, 0])[:k]
        except np.linalg.LinAlgError:
            break
        if -g @ dw < 1e-24:  # squared Newton decrement
            break
        neg = dw < 0
        r = np.where(neg, -ws / np.where(neg, dw, -1), np.inf)
        alpha = min(1.0, r.min()); a = alpha; f0 = -np.mean(np.log(P))
        while a > 1e-14 and -np.mean(np.log(np.maximum(As @ (ws + a * dw), 1e-300))) > f0 + 0.25 * a * (g @ dw):
            a /= 2
        ws = np.maximum(ws + a * dw, 0)
        if a == alpha < 1:
            keep = np.arange(k) != np.argmin(r)
            idx, ws = idx[keep], ws[keep] / ws[keep].sum()
    w = np.zeros(m); w[idx] = ws
    return w, w > 0


def referencia(A):
    """High-accuracy reference on the grid: fully corrective active set. Start from the best single atom; solve the problem
    restricted to S with _newton_simplice (which can drop atoms); add the j outside S with the largest D_j if D_j > 1 + 1e-12;
    stop when none is left (KKT on the grid). Returns w, support S, margin 1 - max_{j not in S} D_j, dgap = log max_j D_j, kkt."""
    n, m = A.shape
    S = np.zeros(m, bool); S[np.argmax(np.log(A).sum(0))] = True
    w = S / 1.0; kkt = False
    for _ in range(3 * m):
        w, S = _newton_simplice(A, S, w)
        D = A.T @ (1 / (A @ w)) / n
        j = np.argmax(np.where(S, -np.inf, D))
        if S.all() or D[j] <= 1 + 1e-12:
            kkt = True
            break
        S[j] = True
    marg = 1 - D[~S].max() if (~S).any() else np.nan
    return dict(w=w, S=S, margen=marg, dgap=np.log(D.max()), kkt=kkt)


def identificacion(res, S):
    """First iteration from which the support {w_j > res['zero']} equals S and stays equal (None if never)."""
    b = np.packbits(S)
    eq = np.array([np.array_equal(x, b) for x in res["supp"]])
    if not eq[-1]:
        return None
    malos = np.nonzero(~eq)[0]
    return int(malos[-1] + 1) if len(malos) else 0


def corridas(C, S):
    """Sizes of the runs of consecutive (sorted) d = 1 candidates in the support S."""
    s = S[np.argsort(C[:, 0])].astype(int)
    e = np.diff(np.r_[0, s, 0])
    return list(np.nonzero(e == -1)[0] - np.nonzero(e == 1)[0])


def iter_a(res, nivel):
    """(iteration, seconds) at which dgap first is <= nivel, or None."""
    i = np.nonzero(res["dgap"] <= nivel)[0]
    return (int(i[0]), float(res["time"][i[0]])) if len(i) else None


# ---------------------------------------------------------------- merge
def fusionar(C, w, r=1.0):
    """Merge atoms with weight > ATOM_TOL into their weighted mean.
    d = 1: runs of consecutive candidates (sorted) in the support, as in the report.
    d >= 2: heuristic, single-linkage clusters with distance threshold r."""
    keep = w > ATOM_TOL
    if C.shape[1] == 1:
        o = np.argsort(C[:, 0]); s = keep[o]
        run = np.cumsum(s & ~np.r_[False, s[:-1]])  # run id along the sorted candidates
        lab = np.empty(len(C), int); lab[o] = run
        lab = lab[keep]
    else:
        Y = C[keep]
        adj = np.linalg.norm(Y[:, None] - Y[None], axis=-1) <= r
        lab = np.arange(len(Y))
        while True:
            new = np.where(adj, lab[None, :], len(Y)).min(1)
            if (new == lab).all():
                break
            lab = new
    Y, p = C[keep], w[keep]
    u = np.unique(lab)
    P = np.array([p[lab == l].sum() for l in u])
    Ym = np.array([(p[lab == l, None] * Y[lab == l]).sum(0) for l in u]) / P[:, None]
    return Ym, P / P.sum()


def radio_fusion(X, modo, res):
    """Merge threshold: 1.01 * grid diagonal step for grids, 1.0 (noise scale) for data-as-atoms. Only used for d >= 2."""
    if modo == "datos":
        return 1.0
    return 1.01 * np.sqrt(X.shape[1]) * ((X.max(0) - X.min(0)) / (res - 1)).max()


# ---------------------------------------------------------------- k fixed: EM and Newton on ell-tilde
def em_k(X, C, A, k, iters, tol, seed=0, sigma=None):
    """EM with k fixed (Pregunta 3): p_j <- p_j D(y_j), y_j <- sum_i c_i w_i(y_j) x_i / sum_i c_i w_i(y_j), c_i = 1/sigma_i^2.
    Init: k random data points, equal weights."""
    H = _Hist(X, A, iters, sigma=sigma); c = 1 / _s2(X, sigma)
    Y = X[np.random.default_rng(seed).choice(len(X), k, replace=False)].copy(); p = np.ones(k) / k
    dt = 0.0
    for t in range(iters + 1):
        if H.add(t, Y, p, dt) <= tol:
            return H.out(Y, p, True)
        t0 = time.perf_counter()
        W = phi(X, Y, sigma); W /= (W @ p)[:, None]
        p = p * W.mean(0); Y = ((W * c).T @ X) / (W * c).sum(0)[:, None]
        dt = time.perf_counter() - t0
    return H.out(Y, p, False)


def _post(X, S, Y, sigma=None):
    """Also returns c_i = 1/sigma_i^2 (n, 1) and U_ij = c_i (x_i - y_j), the y_j-gradient of log phi_i(x_i - y_j)."""
    p = np.exp(S); R = phi(X, Y, sigma) * p
    P = R.sum(1); R /= P[:, None]; c = 1 / _s2(X, sigma)
    return p, P, R, (X[:, None, :] - Y[None]) * c[:, :, None], c


def ell_tilde(X, S, Y, sigma=None):
    return np.mean(np.log(phi(X, Y, sigma) @ np.exp(S))) - np.exp(S).sum()


def grad_hess(X, S, Y, sigma=None):
    """Gradient and Hessian of ell-tilde in z = per-atom blocks (s_j, y_j); returned as (k,1+d) and (k(1+d), k(1+d))."""
    n, d = X.shape; k = len(S)
    p, P, R, U, c = _post(X, S, Y, sigma)
    Uh = np.concatenate([np.ones((n, k, 1)), U], -1)  # gradient of theta_ij w.r.t. (s_j, y_j)
    G = R[..., None] * Uh
    g = G.mean(0); g[:, 0] -= p
    E = G.reshape(n, -1)
    Hm = -E.T @ E / n
    B = np.einsum("ik,ika,ikb->kab", R, Uh, Uh) / n
    B[:, 1:, 1:] -= (R * c).mean(0)[:, None, None] * np.eye(d)
    B[:, 0, 0] -= p
    q = 1 + d
    for j in range(k):
        Hm[j * q:(j + 1) * q, j * q:(j + 1) * q] += B[j]
    return g, Hm


def d3(X, S, Y, v, sigma=None):
    """D^3 ell-tilde(z)[v,v,v], v of shape (k,1+d): (1/n) sum_i (kappa_3(a_J) + 3 Cov(a_J,b_J)) - sum_j p_j ds_j^3 (Prop. tercera),
    a_ij = ds_j + (x_i - y_j).dy_j / sigma_i^2, b_ij = -|dy_j|^2 / sigma_i^2."""
    p, P, R, U, c = _post(X, S, Y, sigma)
    ds, dy = v[:, 0], v[:, 1:]
    a = ds[None] + np.einsum("ikd,kd->ik", U, dy)
    b = -(dy ** 2).sum(1)[None] * c
    ca = a - (R * a).sum(1, keepdims=True); cb = b - (R * b).sum(1, keepdims=True)
    return ((R * ca ** 3).sum(1) + 3 * (R * ca * cb).sum(1)).mean() - (p * ds ** 3).sum()


def cota_tercera(X, S, Y, sigma=None, eta=0.0):
    """Right-hand side of Prop. tercera on the ball of radius 2 eta around z = (S, Y): max_i [2 A_i^3 + 3 A_i / (2 sigma_i^2)]
    + e^{2 eta} max p_j, A_i = (1 + rho^2/sigma_i^4)^(1/2), rho = max ||x_i - y_j|| + 2 eta (sigma = 1: 2A^3 + 3A/2 + max p_j)."""
    c = 1 / _s2(X, sigma)[:, 0]
    A2 = 1 + (np.linalg.norm(X[:, None] - Y[None], axis=-1).max() + 2 * eta) ** 2 * c ** 2
    return (2 * A2 ** 1.5 + 1.5 * A2 ** 0.5 * c).max() + np.exp(2 * eta) * np.exp(S).max()


def kantorovich(X, S, Y, g, Hm, sigma=None):
    """eta, beta, M, h, t* of Prop. kant at z = (S, Y)."""
    lam = np.linalg.eigvalsh(Hm)
    step = np.linalg.solve(Hm, g.ravel())
    eta = np.linalg.norm(step); beta = 1 / np.abs(lam).min()
    M = cota_tercera(X, S, Y, sigma, eta)
    h = beta * M * eta
    tstar = (1 - np.sqrt(1 - 2 * h)) / (beta * M) if h <= 0.5 else np.nan
    return dict(eta=eta, beta=beta, M=M, h=h, tstar=tstar, pasa=bool(h <= 0.5), lam_max=lam.max()), step


def newton(X, C, A, S, Y, iters=50, sigma=None):
    """Pure Newton z <- z - H^{-1} g on grad ell-tilde = 0, from (S, Y). Records the Kantorovich quantities at every iterate.
    Stops when ||g|| < 1e-14 or eta < 1e-13, on a singular Hessian or on non-finite iterates.
    Converged means the last Newton step eta < 1e-8 (||g|| alone is not enough: g -> 0 also when a weight e^{s_j} -> 0)."""
    H = _Hist(X, A, iters, sigma=sigma)
    S, Y = S.copy(), Y.copy(); k, d = Y.shape
    kant, Z, falla = [], [], None
    dt = 0.0
    for t in range(iters + 1):
        H.add(t, Y, np.exp(S), dt)
        t0 = time.perf_counter()
        g, Hm = grad_hess(X, S, Y, sigma)
        try:
            kq, step = kantorovich(X, S, Y, g, Hm, sigma)
        except np.linalg.LinAlgError:
            falla = "hessiano singular"; break
        kq["grad"] = np.linalg.norm(g)
        kant.append(kq); Z.append(np.c_[S, Y].ravel())
        if kq["grad"] < 1e-14 or kq["eta"] < 1e-13 or t == iters:
            break
        z = np.c_[S, Y] - step.reshape(k, 1 + d)
        dt = time.perf_counter() - t0
        if not np.all(np.isfinite(z)) or np.abs(z).max() > 1e6:
            falla = "diverge"; break
        S, Y = z[:, 0].copy(), z[:, 1:].copy()
    Z = np.array(Z)
    err = np.linalg.norm(Z - Z[-1], axis=1)
    conv = falla is None and kant[-1]["eta"] < 1e-8
    if not conv and falla is None:
        falla = "un peso tiende a 0" if S.min() < -30 else "no converge"
    return H.out(Y, np.exp(S), conv, kant=kant, err=err, falla=falla, S=S)


def d3_medida(X, S, Y, nrand=500, seed=0):
    """Lower estimate of sup_{||v||=1} |D^3 ell-tilde[v,v,v]|: max over random unit directions and the Hessian eigenvectors."""
    k, d = Y.shape
    V = np.random.default_rng(seed).standard_normal((nrand, k * (1 + d)))
    V = np.r_[V, np.linalg.eigh(grad_hess(X, S, Y)[1])[1].T]
    V /= np.linalg.norm(V, axis=1, keepdims=True)
    return max(abs(d3(X, S, Y, v.reshape(k, 1 + d))) for v in V)


# ---------------------------------------------------------------- metrics and diagnostics
def w1_1d(a, pa, b, pb):
    z = np.r_[a, b]; c = np.r_[pa, -pb]; o = np.argsort(z)
    return np.sum(np.abs(np.cumsum(c[o])[:-1]) * np.diff(z[o]))


def w1(Ya, pa, Yb, pb, nproj=200, seed=0):
    """Exact W1 for d = 1; for d >= 2 a sliced-W1 estimate (mean over nproj random directions, fixed seed)."""
    if Ya.shape[1] == 1:
        return w1_1d(Ya[:, 0], pa, Yb[:, 0], pb)
    U = np.random.default_rng(seed).standard_normal((nproj, Ya.shape[1]))
    U /= np.linalg.norm(U, axis=1, keepdims=True)
    return np.mean([w1_1d(Ya @ u, pa, Yb @ u, pb) for u in U])


def metricas(X, res, verdad, sigma=None):
    """ell, gap on C (last entry of the history), exact duality gap (weights-only methods), gap on the fine grid, atoms (> ATOM_TOL), W1 / sliced-W1, iterations, time."""
    Y, p = res["Y"], res["p"]
    return dict(ell=res["ell"][-1], gap=res["gap"][-1], dgap=res["dgap"][-1] if "dgap" in res else np.nan, gap_fino=brecha_fina(X, Y, p, sigma=sigma),
                atomos=int((p > ATOM_TOL).sum()), w1=w1(Y, p, *verdad), iters=res["iters"], tiempo=res["time"][-1],
                conv=res["conv"])


def curvas_sc(X, Y, p, j, tv):
    """f'' and f''' of f = -ell_X as a function of the first coordinate t of atom j (other atoms fixed), at the values tv.
    Per sample: f_i'' = w - w(1-w)a^2, f_i''' = 3w(1-w)a - w(1-w)(1-2w)a^3, a = x_i1 - t (Prop. contra, averaged over i)."""
    Yj = np.repeat(Y[j][None], len(tv), 0); Yj[:, 0] = tv
    rest = phi(X, np.delete(Y, j, 0)) @ np.delete(p, j)
    Pj = phi(X, Yj) * p[j]
    w = Pj / (Pj + rest[:, None])
    a = X[:, [0]] - tv[None]
    return (w - w * (1 - w) * a ** 2).mean(0), (3 * w * (1 - w) * a - w * (1 - w) * (1 - 2 * w) * a ** 3).mean(0)


# ---------------------------------------------------------------- everything on one dataset
METODOS = ["Frank-Wolfe", "PDHG", "PDHG con reinicios", "EM pesos", "Newton (FW+fusión)", "EM k fijo"]
PESOS = ["EM pesos", "Frank-Wolfe", "PDHG", "PDHG con reinicios"]


def correr_todos(X, C, r, iters, tol, newton_iters=50, sigma=None):
    """All methods on one dataset. Newton starts from the merged FW output; EM k fijo uses k = number of merged FW atoms."""
    A = phi(X, C, sigma)
    out = {"Frank-Wolfe": frank_wolfe(X, C, A, iters, tol), "PDHG": pdhg(X, C, A, iters, tol),
           "PDHG con reinicios": pdhg_reinicios(X, C, A, iters, tol), "EM pesos": em_pesos(X, C, A, iters, tol)}
    Yf, pf = fusionar(C, out["Frank-Wolfe"]["p"], r)
    out["Newton (FW+fusión)"] = newton(X, C, A, np.log(pf), Yf, newton_iters, sigma)
    out["EM k fijo"] = em_k(X, C, A, len(pf), iters, tol, sigma=sigma)
    return out


# ---------------------------------------------------------------- k fixed from random restarts (Pregunta 3)
METODOS_K = ["EM", "Newton", "PDHG+EM (heurística propia)"]


def k_fijo(X, k, metodo, seed, iters=2000):
    """One run with k fixed from k random data points (seed) and equal weights.
    EM: the report's update. Newton: pure steps z <- z - H^{-1} g on ell-tilde, as newton(). PDHG+EM: our own heuristic,
    10 PDHG steps (pdhg-w, pdhg-nu) on the weights with the atoms fixed, then the EM position update.
    EM stops when ell changes by < 1e-12, PDHG+EM when also nu stops moving (rel. 1e-12); Newton when eta < 1e-10 (at most 100 steps).
    A diverged Newton run returns p = nan."""
    n = len(X)
    Y = X[np.random.default_rng(seed).choice(n, k, replace=k > n)].copy(); p = np.ones(k) / k
    t0 = time.perf_counter(); falla = None; prev = -np.inf; t = 0
    if metodo == "Newton":
        S = np.log(p)
        for t in range(min(iters, 100)):
            g, Hm = grad_hess(X, S, Y)
            try:
                step = np.linalg.solve(Hm, g.ravel())
            except np.linalg.LinAlgError:
                falla = "hessiano singular"; break
            if np.linalg.norm(step) < 1e-10:
                break
            z = np.c_[S, Y] - step.reshape(k, -1)
            if not np.all(np.isfinite(z)) or np.abs(z).max() > 1e6:
                falla = "diverge"; break
            S, Y = z[:, 0].copy(), z[:, 1:].copy()
        else:
            falla = "no converge"
        p = np.exp(S)
        if not np.all(np.isfinite(p)):
            falla, p = "diverge", np.full(k, np.nan)
        elif falla is None and S.min() < -30:
            falla = "un peso tiende a 0"
    else:
        nu = nu_prev = None
        for t in range(iters):
            W = phi(X, Y); P = W @ p
            ell = np.mean(np.log(P / p.sum()))
            if abs(ell - prev) < 1e-12 and (metodo == "EM" or (nu_prev is not None and np.abs(nu - nu_prev).max() < 1e-12 * nu.max())):
                break
            prev, nu_prev = ell, nu
            if metodo == "EM":
                W /= P[:, None]; p = p * W.mean(0)
            else:
                tau = sigma = 0.99 / np.linalg.norm(W, 2)
                nu = 1 / (n * P) if nu is None else nu
                for _ in range(10):
                    w_new = proj_simplex(p + tau * (W.T @ nu)); wbar = 2 * w_new - p; p = w_new
                    a = nu - sigma * (W @ wbar); nu = (a + np.sqrt(a * a + 4 * sigma / n)) / 2
                W /= (W @ p)[:, None]
            Y = (W.T @ X) / W.sum(0)[:, None]
        else:
            falla = "tope de iter."
    return dict(Y=Y, p=p / p.sum(), iters=t, time=time.perf_counter() - t0, falla=falla)


def ell_npmle(out):
    """Reference NPMLE value: best ell among the NPMLE pipeline methods (all except 'EM k fijo'), and that run's name."""
    m = max((m for m in out if m != "EM k fijo"), key=lambda m: out[m]["ell"][-1])
    return out[m]["ell"][-1], m


def ks_alrededor(kstar):
    return sorted({max(1, kstar - 1), kstar, kstar + 1, 2 * kstar})


def estudio_k(X, verdad, ks, ell_ref, restarts=20, iters=2000):
    """All restarts for each k and method. 'cert': brecha_fina (max D - 1 on grilla_fina(X), refined; a lower bound on sup D - 1)."""
    AG = phi(X, grilla_fina(X)); filas = []
    for k in ks:
        for metodo in METODOS_K:
            for s in range(restarts):
                with np.errstate(over="ignore", invalid="ignore"):
                    r = k_fijo(X, k, metodo, s, iters)
                ok = np.all(np.isfinite(r["p"])) and np.all(np.isfinite(r["Y"]))
                P = phi(X, r["Y"]) @ r["p"] if ok else None
                ell = np.mean(np.log(P)) if ok else np.nan
                filas.append(dict(k=k, metodo=metodo, semilla=s, ell=ell, dif=ell - ell_ref,
                                  cert=brecha_fina(X, r["Y"], r["p"], AG) if ok else np.nan,
                                  w1=w1(r["Y"], r["p"], *verdad) if ok else np.nan, **r))
    return filas


def resumen_k(filas, tol=1e-6):
    """Per (k, method): fraction of restarts within tol of the best ell found for that k (over all methods), worst and best ell
    (diverged runs count as not reaching it), certificate and W1 of the method's best restart, failures, median iters and time."""
    out = []
    for k in sorted({f["k"] for f in filas}):
        best = np.nanmax([f["ell"] for f in filas if f["k"] == k])
        for m in METODOS_K:
            F = [f for f in filas if f["k"] == k and f["metodo"] == m]
            e = np.array([f["ell"] for f in F])
            ok = np.isfinite(e)
            i = int(np.nanargmax(np.where(ok, e, -np.inf)))
            out.append(dict(k=k, metodo=m, frac=np.mean(ok & (e >= best - tol)), peor=e[ok].min() if ok.any() else np.nan,
                            mejor=e[i], mejor_k=best, cert=F[i]["cert"], w1=F[i]["w1"],
                            fallas=sum(f["falla"] is not None for f in F), iters=np.median([f["iters"] for f in F]),
                            tiempo=np.median([f["time"] for f in F])))
    return out


# ---------------------------------------------------------------- number of atoms against n
NS = {1: [50, 100, 200, 500, 1000, 2000], 2: [50, 100, 200, 500, 1000], 3: [50, 100, 200, 500]}
RESOLS = {1: (200, 400), 2: (20, 30), 3: (8, 12)}  # two grid resolutions per axis, for the sensitivity check


def contar_atomos(X, res):
    """Atoms of the fitted NPMLE: the exact optimum on a res^d grid (referencia, KKT on the grid), then fusionar
    (weights > ATOM_TOL; d = 1 runs of adjacent grid points, d >= 2 distance clusters). Returns (atoms, max_j D(y_j) - 1 on the grid).
    Not Frank-Wolfe: with step 2/(t+2) it never zeroes a weight, so stopped at gap 1e-4 it leaves spurious atoms > ATOM_TOL."""
    C = candidatos(X, "grilla", res)
    ref = referencia(phi(X, C))
    return len(fusionar(C, ref["w"], radio_fusion(X, "grilla", res))[1]), np.expm1(ref["dgap"])


def barrido_atomos(d, fam, seed, resols, ns=None):
    """Atoms vs n for each grid resolution in resols, with the reference growth quantities of tab:soporte."""
    filas = []
    for n in ns or NS[d]:
        X, _ = generar(fam, d, n, seed)
        f = dict(d=d, datos=fam, n=n, L2=((X.max() - X.min()) / 2) ** 2 if d == 1 else np.nan,
                 logn_d=np.log(n) ** d, cubo=(np.log(n) / np.log(np.log(n))) ** d)
        for res in resols:
            f[f"atomos_{res}"], f[f"brecha_{res}"] = contar_atomos(X, res)
        filas.append(f)
    return filas


def pendiente(ns, atomos):
    """Least-squares slope of log(atoms) against log(log n)."""
    return np.polyfit(np.log(np.log(ns)), np.log(atomos), 1)[0]
