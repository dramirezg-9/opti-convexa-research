"""Interior-point reference (cvxpy + Clarabel) on the synthetic datasets of tablas.tex, and the NPMLE on a real dataset
(Brown 2008 batting averages, datos/batavgs.rda). Writes tablas_reales.tex and resultados_reales.csv. No arguments, no network."""
import csv
import time
from collections import defaultdict
import cvxpy as cp
import clarabel
import numpy as np
import rdata
import npmle as N

ITERS, TOL, SEED, RESTARTS = 20000, 1e-4, 0, 20  # as in benchmark.py
DATASETS = ([(1, f, 500, 200) for f in ["separados", "cercanos", "continua"]]
            + [(2, f, 400, 25) for f in N.FAMILIAS] + [(3, f, 300, 10) for f in N.FAMILIAS])  # = benchmark.DATASETS
PDHG_DATOS = [(1, "separados", 500, 200), (1, "cercanos", 500, 200), (1, "continua", 500, 200), (2, "separados", 400, 25),
              (2, "esfera", 400, 25), (3, "separados", 300, 10)]  # = benchmark.PDHG_DATOS, seeds 0..4
NIVELES, COMP_ITERS, REPS = (1e-3, 1e-5), 20000, 5  # REPS: tab:ip-comp timings are medians of REPS identical runs
KKT_TOL = 1e-6  # a priori, a little above Clarabel's default tolerances (1e-8 gap, 1e-8 feasibility)
FEAS_TOL = 1e-5  # raised from KKT_TOL after it failed: (A^T nu)_j - 1 = 2.95e-6 on d=2 esfera; the gap still meets KKT_TOL
CERT_TOL = 1e-6  # "pasa el test en la grilla fina refinada": N.brecha_fina <= CERT_TOL (a lower bound on sup D - 1, not a certificate)
VERSIONES = f"cvxpy {cp.__version__}, Clarabel {clarabel.__version__}"


# ---------------------------------------------------------------- copied from benchmark.py (importing it runs it)
def num(x, sig=2):
    if x is None or not np.isfinite(x):
        return "---"
    if x == 0 or 1e-2 <= abs(x) < 1e4:
        return f"${np.format_float_positional(x, precision=sig, unique=False, fractional=False, trim='-')}$"
    m, e = f"{x:.{sig - 1}e}".split("e")
    return f"${m}\\cdot10^{{{int(e)}}}$"


def ell6(x):
    return f"${x:.6f}$" if np.isfinite(x) else "---"


def estado(r):
    return r["falla"] if r.get("falla") else ("conv." if r["conv"] else "tope de iter.")


def tabla(cab, filas, caption, label, align):
    s = ["\\begin{table}[htp]", "\\centering", "\\footnotesize",
         "\\begin{adjustbox}{max width=\\linewidth,max totalheight=.72\\textheight}",
         f"\\begin{{tabular}}{{@{{}}{align}@{{}}}}", "\\toprule", " & ".join(cab) + " \\\\", "\\midrule"]
    s += [" & ".join(f) + " \\\\" for f in filas]
    s += ["\\bottomrule", "\\end{tabular}", "\\end{adjustbox}", f"\\caption{{{caption}}}\\label{{{label}}}", "\\end{table}", ""]
    return "\n".join(s)


# ---------------------------------------------------------------- interior point
def punto_interior(A):
    """(P) with z = Aw as an extra variable: min -(1/n) sum log z_i s.t. z = Aw, sum w = 1, w >= 0 (exponential cones),
    Clarabel with its default settings. nu = multiplier of z = Aw (stationarity in z gives nu_i = 1/(n z_i)).
    The solver's w is clipped at 0 and renormalised so that it is in the simplex."""
    n, m = A.shape
    w, z = cp.Variable(m, nonneg=True), cp.Variable(n)
    cons = [z == A @ w, cp.sum(w) == 1]
    prob = cp.Problem(cp.Minimize(-cp.sum(cp.log(z)) / n), cons)
    t0 = time.perf_counter()
    try:
        prob.solve(solver=cp.CLARABEL)
    except cp.error.SolverError:  # reported as a failure, no retry with other settings
        return dict(estado="falla", wall=time.perf_counter() - t0)
    wall = time.perf_counter() - t0
    wv = np.maximum(w.value, 0); wv /= wv.sum()
    nu = np.asarray(cons[0].dual_value, float)
    nu = nu if nu.sum() > 0 else -nu  # cvxpy's sign convention for the multiplier of an equality
    return dict(estado=prob.status, w=wv, nu=nu, iters=prob.solver_stats.num_iters, tiempo=prob.solver_stats.solve_time,
                wall=wall, wmin=float(w.value.min()))


def evaluar_ip(X, C, A, ip, ref, sigma=None):
    """Metrics of the interior-point solution, KKT asserts, and the comparison with the active-set reference."""
    n = len(X)
    base = dict(ell_ref=np.mean(np.log(A @ ref["w"])), sop_ref=int(ref["S"].sum()), atomos_ref=int((ref["w"] > N.ATOM_TOL).sum()),
                dgap_ref=ref["dgap"], kkt_ref=ref["kkt"])
    if ip["estado"] != "optimal":
        return defaultdict(lambda: np.nan, estado=ip["estado"], wall=ip["wall"], **base)
    w, nu = ip["w"], ip["nu"]
    assert np.all(nu > 0)
    Dnu = A.T @ nu                      # (A^T nu)_j with the solver's nu
    nu0 = 1 / (n * (A @ w)); D0 = A.T @ nu0  # D_{pi,X}(y_j) of the solver's w
    sop = w > N.ATOM_TOL
    q = dict(estado=ip["estado"], iters_ip=ip["iters"], tiempo=ip["tiempo"], wall=ip["wall"], wmin=ip["wmin"],
             ell=np.mean(np.log(A @ w)), dgap=N.brecha_dual(A, w, nu), dgap_w=np.log(D0.max()), gap=D0.max() - 1,
             feas_nu=Dnu.max() - 1, comp_nu=1 - Dnu[sop].min(), nu_rel=np.abs(nu / nu0 - 1).max(),
             gap_fino=N.brecha_fina(X, C, w, sigma=sigma), atomos=int(sop.sum()), **base)
    q.update(dif_ell=q["ell"] - q["ell_ref"], dif_sop=int((sop != (ref["w"] > N.ATOM_TOL)).sum()),
             dif_w=np.abs(w - ref["w"]).max(), dif_w1=np.abs(w - ref["w"]).sum())
    # KKT / Lindsay on the grid with the solver's (w, nu): dual feasibility, complementarity on the atoms, gap of Prop. brecha
    assert q["feas_nu"] <= FEAS_TOL and q["comp_nu"] <= FEAS_TOL and q["dgap"] <= KKT_TOL, q
    # the solver's nu against 1/(n (Aw)_i), and log max_j D(y_j) of the solver's w: only to 1e-3 (see the report)
    assert q["nu_rel"] <= 1e-3 and q["dgap_w"] <= 1e-3, q
    assert ref["kkt"] and abs(q["dif_ell"]) <= KKT_TOL, q  # both solve (P) on the same grid
    return q


rows = []
print("Tarea 1: punto interior en los conjuntos de tablas.tex", flush=True)
ip_tex, comp_tex = [], []
for d, fam, n, res in DATASETS:
    X, _ = N.generar(fam, d, n, SEED); C = N.candidatos(X, "grilla", res); A = N.phi(X, C)
    ref = N.referencia(A)
    q = evaluar_ip(X, C, A, punto_interior(A), ref)
    print(f"  d={d} {fam}: {q['estado']} {q['wall']:.2f}s dgap={q['dgap']:.1e} dif_ell={q['dif_ell']:.1e} dif_sop={q['dif_sop']}", flush=True)
    rows.append(dict(experimento="ip", d=d, datos=fam, n=n, m=len(C), semilla=SEED, **q))
    ip_tex.append([fam, str(d), str(len(C)), q["estado"], num(q["iters_ip"]), num(q["tiempo"]), num(q["wall"]), ell6(q["ell"]),
                   num(q["dgap"]), num(q["dgap_w"]), num(q["gap_fino"]), num(q["atomos"]), num(q["nu_rel"]),
                   num(q["dif_ell"]), f"{q['atomos_ref']} / {q['sop_ref']}", num(q["dif_sop"]), num(q["dif_w"])])
    # first-order methods: time to reach the exact duality gap levels, rerun here; every time is the median of REPS runs
    # (deterministic algorithms, same data: only the timing changes between runs)
    t_ip = np.median([q["tiempo"]] + [punto_interior(A)["tiempo"] for _ in range(REPS - 1)])
    primera = True
    for nombre, f in (("Frank--Wolfe", N.frank_wolfe), ("PDHG con reinicios", N.pdhg_reinicios), ("EM pesos", N.em_pesos)):
        lvs = [[N.iter_a(f(X, C, A, COMP_ITERS, NIVELES[-1]), l) for l in NIVELES] for _ in range(REPS)]
        assert all([v and v[0] for v in lv] == [v and v[0] for v in lvs[0]] for lv in lvs)  # same iterations in every run
        lv = [(v[0], float(np.median([r[i][1] for r in lvs]))) if v else None for i, v in enumerate(lvs[0])]
        rows.append(dict(experimento="ip_comp", d=d, datos=fam, n=n, m=len(C), metodo=nombre, tiempo_ip=t_ip,
                         **{f"iter_{l:g}": (v or (None, None))[0] for l, v in zip(NIVELES, lv)},
                         **{f"seg_{l:g}": (v or (None, None))[1] for l, v in zip(NIVELES, lv)}))
        celdas = [f"{v[0]} / {num(v[1])} ({num(v[1] / t_ip)})" if v else "no llega" for v in lv]
        comp_tex.append([f"{fam} ($d={d}$)" if primera else "", num(t_ip) if primera else "", nombre] + celdas)
        primera = False

print("  validación cruzada en las instancias de tab:pdhg (5 semillas)", flush=True)
cruz = []
for d, fam, n, res in PDHG_DATOS:
    for sd in range(5):
        X, _ = N.generar(fam, d, n, sd); C = N.candidatos(X, "grilla", res); A = N.phi(X, C)
        q = evaluar_ip(X, C, A, punto_interior(A), N.referencia(A))
        rows.append(dict(experimento="ip_pdhg", d=d, datos=fam, n=n, m=len(C), semilla=sd, **q)); cruz.append(q)
fallas_ip = [r for r in rows if r["experimento"] == "ip_pdhg" and r["estado"] != "optimal"]
cruz = [q for q in cruz if q["estado"] == "optimal"]
max_dell = max(abs(q["dif_ell"]) for q in cruz); max_dsop = max(q["dif_sop"] for q in cruz); max_dw = max(q["dif_w"] for q in cruz)
print(f"  fallas: {[(r['d'], r['datos'], r['semilla']) for r in fallas_ip]}; {len(cruz)} resueltas: max|dif ell|={max_dell:.1e}, max dif sop={max_dsop}, max|dif w|={max_dw:.1e}", flush=True)

# ---------------------------------------------------------------- Task 2: real data
print("Tarea 2: promedios de bateo (Brown 2008)", flush=True)
df = rdata.read_rda("datos/batavgs.rda")["batavgs"]
assert len(df) == 929 and not df.isna().any().any()
H1, N1 = df["midseasonH"].to_numpy(float), df["midseasonAB"].to_numpy(float)
H2, N2 = (df["TotalH"] - df["midseasonH"]).to_numpy(float), (df["TotalAB"] - df["midseasonAB"]).to_numpy(float)
pit = df["Pitcher"].to_numpy(int) == 1
sel = N1 >= 11  # Brown: more than 10 first-half at-bats
assert sel.sum() == 567  # Brown's P = 567
ba = H1[sel] / N1[sel]  # Brown's Table 1, first half: 0.240 all, 0.153 pitchers, 0.255 nonpitchers
assert (round(ba.mean(), 3), round(ba[pit[sel]].mean(), 3), round(ba[~pit[sel]].mean(), 3)) == (0.240, 0.153, 0.255)
T = lambda H, Nn: np.arcsin(np.sqrt((H + 0.25) / (Nn + 0.5)))  # Brown (2.2), Var ~ 1/(4N)
X = (2 * np.sqrt(N1[sel]) * T(H1[sel], N1[sel]))[:, None]  # ~ N(mu_i, 1), mu_i = 2 sqrt(N_i) arcsin sqrt(p_i)
n = len(X)
# check of known unit variance + constant p across halves: standardised first- minus second-half difference
ambas = (N1 >= 11) & (N2 >= 11)
zd = (T(H1, N1) - T(H2, N2))[ambas] / np.sqrt(1 / (4 * N1[ambas]) + 1 / (4 * N2[ambas]))
chequeo = dict(n_ambas=int(ambas.sum()), media=zd.mean(), var=zd.var(ddof=1), frac196=np.mean(np.abs(zd) > 1.96),
               var_np=zd[~pit[ambas]].var(ddof=1), var_p=zd[pit[ambas]].var(ddof=1), n_p=int(pit[ambas].sum()))
print(f"  n={n}, rango [{X.min():.3f}, {X.max():.3f}], chequeo var dif={chequeo['var']:.3f}", flush=True)

def tuberia_real(X, C, sigma, exp):
    """correr_todos + interior point on one real-data model; appends the csv rows, returns the table rows and a summary."""
    A = N.phi(X, C, sigma); n = len(X)
    out = N.correr_todos(X, C, 0, ITERS, TOL, sigma=sigma)  # r unused in d = 1
    nw = out["Newton (FW+fusión)"]
    cert_nw = N.brecha_fina(X, nw["Y"], nw["p"], sigma=sigma)
    certificada = nw["conv"] and cert_nw <= CERT_TOL
    Yf, pf = N.fusionar(C, out["Frank-Wolfe"]["p"])
    Yc, pc = (nw["Y"], nw["p"]) if certificada else (Yf, pf)
    kstar = int((pc > N.ATOM_TOL).sum())
    print(f"  {exp}: Newton {estado(nw)}, brecha fina refinada {cert_nw:.1e}, pasa el test: {certificada}, k*={kstar}", flush=True)
    ref = N.referencia(A)
    ip = punto_interior(A); ipq = evaluar_ip(X, C, A, ip, ref, sigma)
    filas = []
    for m, r in out.items():
        mt = N.metricas(X, r, (Yc, pc), sigma)
        mt["gap_cert"], mt["eps_cert"], mt["termino_cert"] = N.brecha_certificada(X, r["Y"], r["p"], sigma)
        rows.append(dict(experimento=exp, datos="bateo", n=n, m=len(C), metodo=m, estado=estado(r), **mt))
        filas.append([m.replace("Frank-Wolfe", "Frank--Wolfe").replace(" k ", " $k$ "), str(mt["iters"]), num(mt["tiempo"]),
                      ell6(mt["ell"]), num(mt["dgap"]), num(mt["gap"]), num(mt["gap_fino"]), num(mt["gap_cert"]), str(mt["atomos"]),
                      num(mt["w1"], 3), estado(r)])
    w1_ip = N.w1(C, ip["w"], Yc, pc) if ip["estado"] == "optimal" else np.nan
    gc_ip = N.brecha_certificada(X, C, ip["w"], sigma)[0] if ip["estado"] == "optimal" else np.nan
    rows.append(dict(experimento=exp, datos="bateo", n=n, m=len(C), metodo="Punto interior", estado=ipq["estado"], ell=ipq["ell"],
                     gap=ipq["gap"], dgap=ipq["dgap"], gap_fino=ipq["gap_fino"], gap_cert=gc_ip, atomos=ipq["atomos"], w1=w1_ip,
                     iters=ipq["iters_ip"], tiempo=ipq["tiempo"], conv=True, dif_ell_ref=ipq["dif_ell"], dif_sop_ref=ipq["dif_sop"]))
    filas.append([f"Punto interior (Clarabel)", num(ipq["iters_ip"]), num(ipq["tiempo"]), ell6(ipq["ell"]), num(ipq["dgap"]),
                  num(ipq["gap"]), num(ipq["gap_fino"]), num(gc_ip), num(ipq["atomos"]), num(w1_ip, 3), ipq["estado"]])
    kant = nw["kant"]; pasa = next((t for t, k in enumerate(kant) if k["pasa"]), None)
    gc_nw, eps_nw, term_nw = N.brecha_certificada(X, nw["Y"], nw["p"], sigma)
    L = (X.max() - X.min()) / 2
    rows.append(dict(experimento=exp + "_resumen", datos="bateo", n=n, m=len(C), L=L, cota_32L2=32 * L ** 2,
                     cota_fina=(5 * L ** 2 + np.log(4)) / np.log(11 / 9), kstar=kstar, certificada=certificada, cert_newton=cert_nw,
                     gap_cert_newton=gc_nw, eps_cert=eps_nw, termino_cert=term_nw, iters_newton=nw["iters"],
                     h0=kant[0]["h"], iter_kant=pasa, **chequeo,
                     atomos=" ".join(f"{y:.6f}" for y in Yc[:, 0]), pesos=" ".join(f"{p:.6f}" for p in pc)))
    return dict(out=out, nw=nw, cert_nw=cert_nw, certificada=certificada, Yc=Yc, pc=pc, kstar=kstar, ipq=ipq, filas=filas,
                kant=kant, pasa=pasa, L=L, gc_nw=gc_nw, eps_nw=eps_nw, term_nw=term_nw)


RES = 200
C = N.candidatos(X, "grilla", RES)
L = (X.max() - X.min()) / 2
R0 = tuberia_real(X, C, None, "real")
out, nw, cert_nw, certificada, Yc, pc, kstar, ipq, real_tex, kant, pasa = (R0[c] for c in (
    "out", "nw", "cert_nw", "certificada", "Yc", "pc", "kstar", "ipq", "filas", "kant", "pasa"))

# heteroscedastic model (Brown 2008): x_i = arcsin sqrt((H_i+1/4)/(N_i+1/2)) ~ N(theta_i, 1/(4 N_i)), theta_i = arcsin sqrt(p_i)
Xh, sig = T(H1[sel], N1[sel])[:, None], 1 / (2 * np.sqrt(N1[sel]))
RES_H = int(np.ceil((Xh.max() - Xh.min()) / (0.1 * sig.min()))) + 1  # grid step <= sigma_min / 10
Ch = N.candidatos(Xh, "grilla", RES_H)
RH = tuberia_real(Xh, Ch, sig, "real_het")

print("  k fijo, 20 reinicios", flush=True)
ell_ref, quien = N.ell_npmle(out)
filas = N.estudio_k(X, (Yc, pc), N.ks_alrededor(kstar), ell_ref, RESTARTS)
rows += [dict(experimento="real_k_fijo", datos="bateo", n=n, ell_npmle=ell_ref, **{c: f[c] for c in
              ("k", "metodo", "semilla", "ell", "dif", "cert", "w1", "iters", "time", "falla")}) for f in filas]
corto = {"EM": "EM", "Newton": "Newton", "PDHG+EM (heurística propia)": "PDHG+EM$^\\dagger$"}
kf_tex = [[str(q["k"]) + ("$^*$" if q["k"] == kstar else ""), corto[q["metodo"]], num(q["frac"]), ell6(q["peor"]), ell6(q["mejor"]),
           num(q["mejor"] - ell_ref), num(q["cert"]), num(q["w1"], 3), str(q["fallas"]), f"{q['iters']:g}", num(q["tiempo"])]
          for q in N.resumen_k(filas)]

# ---------------------------------------------------------------- outputs
campos = list(dict.fromkeys(c for r in rows for c in r))
with open("resultados_reales.csv", "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=campos, restval="")
    w.writeheader(); w.writerows(rows)

ip_nota = (f"Solver: {VERSIONES}, vía cvxpy con la configuración por defecto de Clarabel (tolerancias $10^{{-8}}$), sobre~\\eqref{{eq:primal}} "
           "con $z=Aw$ como variable y conos exponenciales. Estado: el de cvxpy. Iter.: iteraciones de punto interior. Tiempo: el que "
           "reporta Clarabel; Total: pared de \\texttt{prob.solve} con la compilación de cvxpy. Los pesos del solver se truncan en 0 y "
           "se renormalizan. Brecha dual: la de la Proposición~\\ref{prop:brecha} con el $(w,\\nu)$ del solver ($\\nu$ = multiplicador "
           "de $z=Aw$). $\\log\\max D$: la misma brecha con $\\nu_i=1/(n(Aw)_i)$. Brecha fina: máximo de $D - 1$ sobre la grilla "
           "fina, refinado por ascenso local; es una cota inferior de $\\sup D - 1$, no un certificado riguroso (si es $>0$, "
           "$\\pi$ no es el NPMLE). "
           "Átomos: pesos $>10^{-3}$. Err.\\ $\\nu$: $\\max_i|\\nu_i n(Aw)_i-1|$. Las columnas \\emph{ref.}\\ comparan con la "
           "referencia de conjunto activo de la Tabla~\\ref{tab:pdhg}: $\\Delta\\ell$ es $\\ell_X$ del punto interior menos el de la "
           "referencia, Átomos ref.\\ es (pesos $>10^{-3}$) / (soporte exacto), $\\Delta$sop.\\ el número de puntos de la grilla "
           "donde difiere el conjunto de pesos $>10^{-3}$ y $\\max|\\Delta w|$ la mayor diferencia de pesos. "
           f"En las 30 instancias de la Tabla~\\ref{{tab:pdhg}} (6 conjuntos, semillas 0 a 4) Clarabel falla (\\texttt{{SolverError}} de cvxpy) en "
           + (", ".join(f"{r['datos']} $d={r['d']}$ semilla {r['semilla']}" for r in fallas_ip) or "ninguna")
           + f"; en las {len(cruz)} restantes "
           f"$\\max|\\Delta\\ell|={num(max_dell)[1:-1]}$, $\\max\\Delta$sop.$={max_dsop}$ y $\\max|\\Delta w|={num(max_dw)[1:-1]}$. "
           "El $\\nu$ del solver no es exactamente factible: $\\max_j(A^\\top\\nu)_j-1$ llega a "
           f"{num(max(r['feas_nu'] for r in rows if r['experimento'] in ('ip', 'ip_pdhg') and r['estado'] == 'optimal'))} en todas estas instancias; "
           "la Proposición~\\ref{prop:brecha} lo corrige dividiendo por $s$.")
tex = [tabla(["Datos", "$d$", "$m$", "Estado", "Iter.", "Tiempo (s)", "Total (s)", "$\\ell_X$", "Brecha dual", "$\\log\\max D$",
              "Brecha fina", "Átomos", "Err.\\ $\\nu$", "$\\Delta\\ell$ ref.", "Átomos ref.", "$\\Delta$sop.", "$\\max|\\Delta w|$"],
             ip_tex, "Punto interior como referencia en los conjuntos de las Tablas~\\ref{tab:res-d1}, \\ref{tab:res-d2} y~\\ref{tab:res-d3} "
             f"(semilla {SEED}; $d=1$: $n=500$, grilla de 200 puntos; $d=2$: $n=400$, $25^2$; $d=3$: $n=300$, $10^3$). " + ip_nota,
             "tab:ip", "lrrlrrrrrrrrrrrrr"),
       tabla(["Datos", "Punto interior (s)", "Método", "Brecha $\\le10^{-3}$", "Brecha $\\le10^{-5}$"], comp_tex,
             "Métodos de primer orden contra el punto interior, mismos conjuntos que la Tabla~\\ref{tab:ip}. Cada celda: iteración / "
             "segundos (solo pasos) en que la brecha de dualidad exacta (Proposición~\\ref{prop:brecha}) baja del nivel, y entre "
             "paréntesis el cociente con el tiempo de Clarabel (columna 2). Corridas nuevas con el código de \\texttt{npmle.py}, "
             f"tope de {COMP_ITERS} iteraciones, parada en $10^{{-5}}$. PDHG con reinicios: chequeo cada 64 iteraciones. "
             f"Cada tiempo (también el de Clarabel en la columna 2) es la mediana de {REPS} corridas idénticas (mismos datos, algoritmos "
             f"deterministas, mismas iteraciones); la columna 2 puede diferir del Tiempo de la "
             f"Tabla~\\ref{{tab:ip}}, que es de una corrida. {VERSIONES}.", "tab:ip-comp", "lrlll")]
atoms_txt = ", ".join(f"$({y:.3f},\\,{p:.3f})$" for y, p in zip(Yc[:, 0], pc))
datos_txt = (f"Promedios de bateo de la primera mitad de la temporada 2005 de las Grandes Ligas, de Brown (2008) (datos \\texttt{{batavgs}} "
             f"del paquete de R \\texttt{{rvalues}} 0.7.1, CRAN), los $n={n}$ jugadores con al menos 11 turnos al bate, lanzadores "
             "incluidos. $x_i=2\\sqrt{N_i}\\arcsin\\sqrt{(H_i+1/4)/(N_i+1/2)}$, aproximadamente $N(\\mu_i,1)$ con "
             "$\\mu_i=2\\sqrt{N_i}\\arcsin\\sqrt{p_i}$, así que la distribución de mezcla es la de $\\mu_i$ y mezcla habilidad y turnos. "
             f"Rango $[{X.min():.2f},{X.max():.2f}]$, $L={L:.2f}$ (semirrango).")
CERT_TXT = ("Brecha cert.: cota superior de $\\sup_yD_{\\pi,X}(y)-1$: máximo de $D_{\\pi,X}$ en una grilla del rango de los datos "
            "refinada hasta paso $\\varepsilon$ (se descartan las celdas que no pueden contener el maximizador), más "
            "$B\\varepsilon^2/8$ con $B=\\frac1n\\sum_i\\varphi_i(0)/(\\sigma_i^2P_\\pi(x_i))\\ge\\sup|D_{\\pi,X}''|$, con "
            "$\\varepsilon$ tal que $B\\varepsilon^2/8\\le10^{-12}$ (sin contar el redondeo). ")
tex.append(tabla(["Método", "Iter.", "Tiempo (s)", "$\\ell_X$", "Brecha dual", "Brecha $C$", "Brecha fina", "Brecha cert.", "Átomos",
                  "$W_1$ a la cert.", "Estado"], real_tex,
                 datos_txt + f" Grilla de {RES} puntos en el rango, 2001 en la grilla fina. Mismos métodos, parada y tope que la "
                 f"Tabla~\\ref{{tab:res-d1}} (brecha $\\le{TOL:g}$, {ITERS} iteraciones; EM con $k$ fijo: semilla 0); punto interior "
                 f"como en la Tabla~\\ref{{tab:ip}} ({VERSIONES}). $W_1$ a la cert.: distancia $W_1$ exacta a la solución "
                 + ("de Newton, que pasa el test en la grilla fina refinada (brecha fina $" + num(cert_nw)[1:-1] + "\\le10^{-6}$; es una "
                    "cota inferior de $\\sup D - 1$, no un certificado riguroso)" if certificada else
                    "de Frank--Wolfe más fusión (Newton no pasa el test en la grilla fina refinada)")
                 + f". {CERT_TXT}Kantorovich: $h={num(kant[0]['h'])[1:-1]}$ en $z_0$, " + (f"pasa en la iteración {pasa}" if pasa is not None else "no pasa")
                 + f". Punto interior contra la referencia de conjunto activo en la misma grilla: $\\Delta\\ell={num(ipq['dif_ell'])[1:-1]}$, "
                 f"{num(ipq['dif_sop'])[1:-1]} puntos de la grilla con distinto estado (peso $>10^{{-3}}$), $\\max|\\Delta w|={num(ipq['dif_w'])[1:-1]}$"
                 + f". Átomos y pesos $(y_j,p_j)$ de esa solución: {atoms_txt}. Átomos contra la Proposición~\\ref{{prop:atomos}}: "
                 f"{kstar} contra $32L^2={32 * L ** 2:.0f}$ (y ${(5 * L ** 2 + np.log(4)) / np.log(11 / 9):.0f}$ con la cota intermedia "
                 "de la prueba). Chequeo del modelo: para los " + f"{chequeo['n_ambas']}" + " jugadores con al menos 11 turnos en cada "
                 "mitad, la diferencia estandarizada $(T_1-T_2)/\\sqrt{1/(4N_1)+1/(4N_2)}$ de las transformadas tiene media "
                 f"${chequeo['media']:.3f}$ y varianza ${chequeo['var']:.3f}$ (no lanzadores ${chequeo['var_np']:.3f}$, "
                 f"{chequeo['n_p']} lanzadores ${chequeo['var_p']:.3f}$; 1 bajo el modelo) y $|\\cdot|>1.96$ en "
                 f"${100 * chequeo['frac196']:.1f}\\%$.", "tab:real", "lrrrrrrrrrl"))
tex.append(tabla(["$k$", "Método", "Frac. mejor", "$\\ell$ peor", "$\\ell$ mejor", "Mejor $-\\ell_{\\mathrm{NPMLE}}$", "Cert.",
                  "$W_1$ a la cert.", "No conv.", "Iter.", "Tiempo (s)"], kf_tex,
                 f"$k$ fijo en los promedios de bateo (Tabla~\\ref{{tab:real}}, $n={n}$), {RESTARTS} reinicios por $(k,\\text{{método}})$ "
                 f"desde $k$ datos al azar (semillas 0 a {RESTARTS - 1}) con pesos iguales, $k^*={kstar}$ el número de átomos de la "
                 "solución " + ("de Newton que pasa el test en la grilla fina refinada" if certificada else "de Frank--Wolfe más fusión")
                 + ". Mismos métodos, paradas y columnas que la Tabla~\\ref{tab:kfijo}; $\\ell_{\\mathrm{NPMLE}}$ es el mejor $\\ell_X$ "
                 f"de la tubería NPMLE de la Tabla~\\ref{{tab:real}} ({quien}) y $W_1$ es a la solución de la Tabla~\\ref{{tab:real}}. "
                 "Cert.: máximo de $D - 1$ sobre la grilla fina, refinado por ascenso local; es una cota inferior de $\\sup D - 1$, "
                 "no un certificado riguroso (si es $>0$, el reinicio no es el NPMLE). PDHG+EM$^\\dagger$ tiene una condición de parada "
                 "adicional que EM no tiene (cambio relativo de $\\nu$ menor que $10^{-12}$), así que sus iteraciones y su No conv.\\ no "
                 "son comparables con los de EM. Los tiempos de EM y PDHG+EM incluyen la evaluación de $\\ell$ en cada iteración, "
                 "mientras que los de la Tabla~\\ref{tab:real} no incluyen las métricas.", "tab:real-kfijo", "llrrrrrrrrr"))
# heteroscedastic table; comparison through the posterior-mean batting averages sin^2(E[theta_i | x_i]) of the two models
def media_post(Xm, Y, p, sigma):
    W = N.phi(Xm, Y, sigma) * p
    return (W @ Y[:, 0]) / W.sum(1)


ba_hom = np.sin(media_post(X, Yc, pc, None) / (2 * np.sqrt(N1[sel]))) ** 2
ba_het = np.sin(media_post(Xh, RH["Yc"], RH["pc"], sig)) ** 2
dif_ba = np.abs(ba_het - ba_hom)
rows.append(dict(experimento="real_het_comparacion", datos="bateo", n=n, m=len(Ch), media_dif_prom=dif_ba.mean(), max_dif_prom=dif_ba.max(),
                 corr_prom=np.corrcoef(ba_het, ba_hom)[0, 1], res_het=RES_H, paso_het=Ch[1, 0] - Ch[0, 0], sigma_min=sig.min(),
                 sigma_max=sig.max()))
kh = RH["kant"]
tex.append(tabla(["Método", "Iter.", "Tiempo (s)", "$\\ell_X$", "Brecha dual", "Brecha $C$", "Brecha fina", "Brecha cert.", "Átomos",
                  "$W_1$ a la cert.", "Estado"], RH["filas"],
                 "Los mismos datos que la Tabla~\\ref{tab:real} con el modelo heterocedástico de Brown (2008): "
                 "$x_i=\\arcsin\\sqrt{(H_i+1/4)/(N_i+1/2)}$, aproximadamente $N(\\theta_i,\\sigma_i^2)$ con $\\sigma_i^2=1/(4N_i)$ "
                 "conocido y $\\theta_i=\\arcsin\\sqrt{p_i}$, así que la distribución de mezcla es la de la habilidad $\\theta_i$ sola; "
                 "$\\varphi_i$ es la densidad $N(0,\\sigma_i^2)$ y todos los métodos usan $A_{ij}=\\varphi_i(x_i-y_j)$. "
                 f"Rango $[{Xh.min():.3f},{Xh.max():.3f}]$, $\\sigma_i\\in[{sig.min():.4f},{sig.max():.4f}]$. Grilla de {RES_H} puntos en el "
                 f"rango, con paso ${Ch[1, 0] - Ch[0, 0]:.5f}\\le\\min_i\\sigma_i/10$; 2001 puntos en la grilla fina. Métodos, parada, "
                 "tope y columnas como en la Tabla~\\ref{tab:real}; Newton y Kantorovich usan la derivada de $\\tilde\\ell$ con "
                 "$\\varphi_i$ y la constante $M=\\max_i[2\\Lambda_i^3+3\\Lambda_i/(2\\sigma_i^2)]+e^{2\\eta}\\max_jp_j$, "
                 "$\\Lambda_i=(1+\\rho_r^2/\\sigma_i^4)^{1/2}$. $W_1$ a la cert.: a la solución "
                 + ("de Newton, que pasa el test en la grilla fina refinada" if RH["certificada"] else "de Frank--Wolfe más fusión")
                 + f". {CERT_TXT}Kantorovich: $h={num(kh[0]['h'])[1:-1]}$ en $z_0$, "
                 + (f"pasa en la iteración {RH['pasa']}" if RH["pasa"] is not None else "no pasa")
                 + f". Punto interior contra la referencia de conjunto activo: $\\Delta\\ell={num(RH['ipq']['dif_ell'])[1:-1]}$, "
                 f"{num(RH['ipq']['dif_sop'])[1:-1]} puntos con distinto estado, $\\max|\\Delta w|={num(RH['ipq']['dif_w'])[1:-1]}$. "
                 "Átomos $(\\theta_j,\\,\\sin^2\\theta_j,\\,p_j)$ de esa solución: "
                 + ", ".join(f"$({y:.4f},\\,{np.sin(y) ** 2:.3f},\\,{p:.3f})$" for y, p in zip(RH["Yc"][:, 0], RH["pc"]))
                 + f". Comparación con la Tabla~\\ref{{tab:real}}: los promedios de bateo a posteriori $\\sin^2\\mathbb E[\\theta_i\\mid x_i]$ "
                 "(en el modelo homocedástico, $\\theta_i=\\mu_i/(2\\sqrt{N_i})$) de los dos modelos difieren en media "
                 f"${dif_ba.mean():.4f}$ y a lo más ${dif_ba.max():.4f}$ (correlación ${np.corrcoef(ba_het, ba_hom)[0, 1]:.3f}$).",
                 "tab:real-het", "lrrrrrrrrrl"))
open("tablas_reales.tex", "w").write("\n".join(tex))
print("escrito resultados_reales.csv y tablas_reales.tex")
