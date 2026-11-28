import numpy as np
import npmle as N

rng = np.random.default_rng(1)


def test_base():
    """The original script checks (homoscedastic)."""

    # 1. analytic gradient, Hessian and third derivative of ell-tilde vs finite differences (d = 1, 2, 3)
    for d in (1, 2, 3):
        X = rng.normal(size=(40, d)) * 2; k = 3
        S = rng.normal(size=k) - 1; Y = rng.normal(size=(k, d))
        g, H = N.grad_hess(X, S, Y)
        z0 = np.c_[S, Y]; e = 1e-5
        f = lambda z: N.ell_tilde(X, z[:, 0], z[:, 1:])
        gfd = np.zeros_like(z0); Hfd = np.zeros_like(H)
        for a in range(z0.size):
            dz = np.zeros(z0.size); dz[a] = e; dz = dz.reshape(z0.shape)
            gfd.flat[a] = (f(z0 + dz) - f(z0 - dz)) / (2 * e)
            Hfd[:, a] = (N.grad_hess(X, *(lambda z: (z[:, 0], z[:, 1:]))(z0 + dz))[0]
                         - N.grad_hess(X, *(lambda z: (z[:, 0], z[:, 1:]))(z0 - dz))[0]).ravel() / (2 * e)
        assert np.abs(g - gfd).max() < 1e-7, d
        assert np.abs(H - Hfd).max() < 1e-6 and np.allclose(H, H.T), d
        v = rng.normal(size=z0.shape); v /= np.linalg.norm(v)
        q = lambda z: v.ravel() @ N.grad_hess(X, z[:, 0], z[:, 1:])[1] @ v.ravel()
        assert abs(N.d3(X, S, Y, v) - (q(z0 + e * v) - q(z0 - e * v)) / (2 * e)) < 1e-5, d

    # 2. FW, PDHG and EM on the weights reach the same ell on a d = 1 instance
    X, _ = N.generar("separados", 1, 200, 0)
    C = N.candidatos(X, "grilla", 60); A = N.phi(X, C)
    ells = [m(X, C, A, 200000, 1e-5)["ell"][-1] for m in (N.frank_wolfe, N.pdhg, N.pdhg_reinicios, N.em_pesos)]
    print("ell FW, PDHG, PDHG-r, EM:", ells)
    assert max(ells) - min(ells) < 1e-5  # each one has duality gap <= 1e-5, so is within 1e-5 of the optimum on C (Prop. brecha)
    # exact duality gap (Prop. brecha): = log max D with nu = 1/(n Aw); >= f(Aw) - f* for any nu > 0; reference meets KKT
    ref = N.referencia(A); fstar = -np.mean(np.log(A @ ref["w"]))
    assert ref["kkt"] and ref["dgap"] < 1e-9 and ref["margen"] > 0
    for _ in range(20):
        w = rng.dirichlet(np.ones(len(C))); nu = rng.uniform(0.1, 2, len(X))
        Dm = (A.T @ (1 / (A @ w))).max() / len(X)
        assert abs(N.brecha_dual(A, w, 1 / (len(X) * (A @ w))) - np.log(Dm)) < 1e-12
        assert N.brecha_dual(A, w, nu) >= -np.mean(np.log(A @ w)) - fstar - 1e-12
    assert N.corridas(np.arange(6.0)[:, None], np.array([1, 1, 0, 1, 0, 1], bool)) == [2, 1, 1]

    # 3. the report's counterexample: x = 0, p = (1/2, 1/2), y_2 = 0, y_1 = 2
    Xc, Yc, pc = np.array([[0.0]]), np.array([[2.0], [0.0]]), np.array([0.5, 0.5])
    w = 0.5 * N.phi(Xc, Yc[:1])[0, 0] / (N.phi(Xc, Yc)[0] @ pc)
    f2, f3 = N.curvas_sc(Xc, Yc, pc, 0, np.array([2.0]))
    print(f"contraejemplo: w={w:.4f} f''={f2[0]:.4f}")
    assert abs(w - 1 / (1 + np.e ** 2)) < 1e-12 and round(w, 3) == 0.119 and round(f2[0], 3) == -0.301
    # f'', f''' of curvas_sc vs finite differences of -ell along the first coordinate of atom j
    X2, _ = N.generar("cercanos", 2, 50, 3); Y2 = np.array([[-1.0, 0.2], [0.8, -0.1], [0.0, 1.0]]); p2 = np.array([.3, .5, .2])
    fl = lambda t: -np.mean(np.log(N.phi(X2, np.r_[[[t, 0.2]], Y2[1:]]) @ p2))
    t, e = 0.4, 1e-3
    f2, f3 = N.curvas_sc(X2, Y2, p2, 0, np.array([t]))
    assert abs(f2[0] - (fl(t + e) - 2 * fl(t) + fl(t - e)) / e ** 2) < 1e-5
    assert abs(f3[0] - (fl(t + 2 * e) - 2 * fl(t + e) + 2 * fl(t - e) - fl(t - 2 * e)) / (2 * e ** 3)) < 1e-4
    # a zero of f'' with f''' = w u (2 - w) != 0 (Prop. contra), on the n = 1 example
    tv = np.linspace(0.5, 6, 200001); f2, f3 = N.curvas_sc(Xc, Yc, pc, 0, tv)
    i = np.nonzero(np.diff(np.sign(f2)))[0][0]
    wz = 0.5 * N.phi(Xc, tv[[i], None])[0, 0] / (0.5 * N.phi(Xc, tv[[i], None])[0, 0] + 0.5 * N.phi(Xc, Yc[1:])[0, 0])
    assert abs(f3[i] - wz * (-tv[i]) * (2 - wz)) < 1e-4 and abs(f3[i]) > 0.1

    # 4. third-derivative bound of Prop. tercera on random instances
    worst = 0
    for _ in range(300):
        d = rng.integers(1, 4); k = rng.integers(1, 6); n = rng.integers(1, 30)
        X = rng.normal(size=(n, d)) * rng.uniform(0.5, 5); Y = rng.normal(size=(k, d)) * 3; S = rng.normal(size=k) * 2
        v = rng.normal(size=(k, 1 + d)); v /= np.linalg.norm(v)
        r = abs(N.d3(X, S, Y, v)) / N.cota_tercera(X, S, Y)
        worst = max(worst, r)
        assert r <= 1
    print(f"max |D3|/cota on random instances: {worst:.3f}")
    # 5. k fixed (Pregunta 3) and the atom count on an easy instance
    X, verdad = N.generar("separados", 1, 500, 0); C = N.candidatos(X, "grilla", 200)
    out = N.correr_todos(X, C, 0, 20000, 1e-4); ell_ref, _ = N.ell_npmle(out)
    filas = N.estudio_k(X, verdad, [3], ell_ref, restarts=3)
    em = [f for f in filas if f["metodo"] == "EM"]
    assert all(abs(f["dif"]) < 1e-6 and f["cert"] < 1e-5 for f in em), [(f["dif"], f["cert"]) for f in em]
    assert {r["metodo"] for r in N.resumen_k(filas)} == set(N.METODOS_K)
    assert N.contar_atomos(X, 200)[0] == 3
    # the count must come from the exact grid optimum: Frank-Wolfe stopped at 1e-4 gave 6 and 13 atoms here
    Xc1, _ = N.generar("continua", 1, 1000, 0)
    assert [N.contar_atomos(Xc1, r)[0] for r in N.RESOLS[1]] == [5, 5]
    # refined fine gap: at least the fine-grid max, and equal to max D - 1 on a 100x denser grid (d = 1)
    Yf, pf = N.fusionar(C, out["Frank-Wolfe"]["p"])
    bf, gf = N.brecha_fina(X, Yf, pf), N.D_en(X, Yf, pf, N.grilla_fina(X)).max() - 1
    gd = N.D_en(X, Yf, pf, np.linspace(X.min(), X.max(), 200001)[:, None]).max() - 1
    assert bf >= gf and abs(bf - gd) < 1e-9, (bf, gf, gd)
    ns = np.array([50, 100, 1000]); assert abs(N.pendiente(ns, np.log(ns) ** 2) - 2) < 1e-12
    print("OK")


# ---------------------------------------------------------------- heteroscedastic noise (known sigma_i), d = 1
def _instancia_het(r, n, k):
    X = r.normal(size=(n, 1)) * r.uniform(0.5, 3); sig = np.exp(r.uniform(np.log(0.2), np.log(3), n))
    Y = X[r.choice(n, k)] + r.normal(size=(k, 1)) * 0.5; S = r.normal(size=k) - 1
    return X, sig, S, Y


def test_het_derivadas():
    """Gradient, Hessian and D^3 of ell-tilde with sigma != 1 against finite differences."""
    r = np.random.default_rng(2)
    for _ in range(5):
        X, sig, S, Y = _instancia_het(r, 40, 3)
        g, H = N.grad_hess(X, S, Y, sig); z0 = np.c_[S, Y]; e = 1e-6
        f = lambda z: N.ell_tilde(X, z[:, 0], z[:, 1:], sig)
        gh = lambda z: N.grad_hess(X, z[:, 0], z[:, 1:], sig)
        gfd = np.zeros_like(z0); Hfd = np.zeros_like(H)
        for a in range(z0.size):
            dz = np.zeros(z0.size); dz[a] = e; dz = dz.reshape(z0.shape)
            gfd.flat[a] = (f(z0 + dz) - f(z0 - dz)) / (2 * e)
            Hfd[:, a] = (gh(z0 + dz)[0] - gh(z0 - dz)[0]).ravel() / (2 * e)
        sc = 1 + np.abs(H).max()
        assert np.abs(g - gfd).max() < 1e-6 * sc and np.abs(H - Hfd).max() < 1e-5 * sc and np.allclose(H, H.T)
        v = r.normal(size=z0.shape); v /= np.linalg.norm(v)
        q = lambda t: v.ravel() @ gh(z0 + t * v)[1] @ v.ravel()
        fd3 = (q(1e-5) - q(-1e-5)) / 2e-5
        assert abs(N.d3(X, S, Y, v, sig) - fd3) < 1e-4 * (1 + abs(fd3))


def test_het_tercera():
    """|D^3 ell-tilde[v,v,v]| <= M = max_i [2 A_i^3 + 3 A_i/(2 sigma_i^2)] + max p_j (eta = 0), A_i = (1 + rho^2/sigma_i^4)^(1/2),
    rho = max |x_i - y_j|, on random heteroscedastic instances; D^3 by finite differences of the analytic Hessian."""
    r = np.random.default_rng(3); worst = 0
    for _ in range(300):
        n, k = r.integers(1, 30), r.integers(1, 6)
        X, sig, S, Y = _instancia_het(r, n, k); S = r.normal(size=k) * 2; z0 = np.c_[S, Y]
        M = N.cota_tercera(X, S, Y, sig)
        V = r.normal(size=(20, 2 * k)); V = np.r_[V, np.linalg.eigh(N.grad_hess(X, S, Y, sig)[1])[1].T]
        for v in V / np.linalg.norm(V, axis=1, keepdims=True):
            v = v.reshape(k, 2); t = 1e-5 / (1 + np.abs(z0).max())
            q = lambda u: v.ravel() @ N.grad_hess(X, (z0 + u * v)[:, 0], (z0 + u * v)[:, 1:], sig)[1] @ v.ravel()
            fd3, an = (q(t) - q(-t)) / (2 * t), N.d3(X, S, Y, v, sig)
            assert abs(fd3 - an) < 1e-3 * (1 + abs(an)), (fd3, an)
            worst = max(worst, abs(fd3) / M, abs(an) / M)
    print(f"het: max |D3|/M = {worst:.3f}")
    assert worst <= 1


def test_sigma_unos():
    """sigma = ones gives bit-identical outputs to sigma = None (the homoscedastic code path)."""
    X, _ = N.generar("separados", 1, 300, 0); C = N.candidatos(X, "grilla", 100); u = np.ones(len(X))
    assert np.array_equal(N.phi(X, C), N.phi(X, C, u))
    o0, o1 = N.correr_todos(X, C, 0, 20000, 1e-4), N.correr_todos(X, C, 0, 20000, 1e-4, sigma=u)
    for m in o0:
        assert np.array_equal(o0[m]["Y"], o1[m]["Y"]) and np.array_equal(o0[m]["p"], o1[m]["p"]) and np.array_equal(o0[m]["ell"], o1[m]["ell"]), m
    nw = o0["Newton (FW+fusión)"]
    assert [q["M"] for q in nw["kant"]] == [q["M"] for q in o1["Newton (FW+fusión)"]["kant"]]
    assert N.brecha_fina(X, nw["Y"], nw["p"]) == N.brecha_fina(X, nw["Y"], nw["p"], sigma=u)
    assert N.brecha_certificada(X, nw["Y"], nw["p"]) == N.brecha_certificada(X, nw["Y"], nw["p"], u)


def test_het_tuberia():
    """FW -> fusion -> Newton, PDHG with restarts and EM on a heteroscedastic instance (3 atoms, sigma_i in [0.3, 2])."""
    r = np.random.default_rng(4); n = 600
    sig = r.uniform(0.3, 2, n); X = (r.choice([-4.0, 0.0, 4.0], n) + sig * r.normal(size=n))[:, None]
    C = N.candidatos(X, "grilla", 300); A = N.phi(X, C, sig)
    rs = [f(X, C, A, 20000, 1e-5) for f in (N.frank_wolfe, N.pdhg_reinicios, N.em_pesos)]
    ells = [q["ell"][-1] for q in rs]
    assert all(max(ells) - q["ell"][-1] <= q["dgap"][-1] + 1e-12 for q in rs) and rs[2]["conv"]  # Prop. brecha
    out = N.correr_todos(X, C, 0, 20000, 1e-4, sigma=sig); nw = out["Newton (FW+fusión)"]
    assert nw["conv"] and nw["ell"][-1] >= max(ells) - 1e-12
    bf, (bc, eps, term) = N.brecha_fina(X, nw["Y"], nw["p"], sigma=sig), N.brecha_certificada(X, nw["Y"], nw["p"], sig)
    assert bf <= bc < 1e-9 and term <= 1e-12, (bf, bc, term)
    # first-order condition of the NPMLE at the atoms: D(y_j) = 1, D'(y_j) = 0 with D'(y) = (1/n) sum_i (x_i - y)/sigma_i^2 phi_i/P_i
    Y, p = nw["Y"], nw["p"]; P = N.phi(X, Y, sig) @ p; Wd = N.phi(X, Y, sig) / P[:, None]
    assert np.abs(Wd.mean(0) - 1).max() < 1e-10 and np.abs((Wd * (X - Y.T) / sig[:, None] ** 2).mean(0)).max() < 1e-8


def test_certificado():
    """|(t-1)e^{-t/2}| <= 1; B bounds |D''|; brecha_certificada >= brecha_fina and tends to it as eps -> 0."""
    t = np.linspace(0, 1e3, 10 ** 6)
    assert np.abs((t - 1) * np.exp(-t / 2)).max() <= 1
    r = np.random.default_rng(5)
    for fam, het in (("separados", False), ("cercanos", False), ("continua", False), ("cercanos", True), ("separados", True)):
        X, _ = N.generar(fam, 1, 400, 1); sig = r.uniform(0.5, 1.5, 400) if het else None
        C = N.candidatos(X, "grilla", 200); A = N.phi(X, C, sig)
        for Y, p in ((C, N.frank_wolfe(X, C, A, 20000, 1e-3)["p"]), (C, N.em_pesos(X, C, A, 300, 0)["p"])):
            G = np.linspace(X.min() - 1, X.max() + 1, 20001)[:, None]; hg = G[1, 0] - G[0, 0]
            Dg = N.D_en(X, Y, p, G, sig); P = N.phi(X, Y, sig) @ (p / p.sum()); s2 = 1 if sig is None else sig ** 2
            B = np.mean(1 / (np.sqrt(2 * np.pi * s2) * s2 * P))
            assert np.abs(np.diff(Dg, 2) / hg ** 2).max() <= B * (1 + 1e-6)
            bf = N.brecha_fina(X, Y, p, sigma=sig)
            cs = [N.brecha_certificada(X, Y, p, sig, eps)[0] for eps in (1e-2, 1e-3, 1e-4, 1e-6)] + [N.brecha_certificada(X, Y, p, sig)[0]]
            assert all(c >= bf - 1e-13 for c in cs), (bf, cs)
            assert cs[-1] - bf < 1e-9, (bf, cs)
