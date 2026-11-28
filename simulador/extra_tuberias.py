"""Extra experiments on top of npmle.py (same data, seeds, methods, merge, Newton and metrics as benchmark.py):
A. data points as candidate atoms (m = n) against the grid in d = 2, 3, and data-as-atoms alone in d = 5, 10 (Pregunta 4);
B. restarted PDHG -> merge -> Newton against Frank-Wolfe -> merge -> Newton, for several phase-1 tolerances (Pregunta 2).
Run with no arguments: .venv/bin/python -W ignore extra_tuberias.py  (writes resultados_tuberias.csv and tablas_tuberias.tex)."""
import csv
import time
import numpy as np
import npmle as N

ITERS, TOL, SEED = 20000, 1e-4, 0
METODOS = [("Frank-Wolfe", N.frank_wolfe), ("PDHG con reinicios", N.pdhg_reinicios), ("EM pesos", N.em_pesos)]
DATOS_A = [(2, f, 400, 25) for f in N.FAMILIAS] + [(3, f, 300, 10) for f in N.FAMILIAS]  # as tab:res-d2 and tab:res-d3
DATOS_ALTO = [(d, f, 300) for d in (5, 10) for f in N.FAMILIAS[1:]]  # 'separados' is only defined for d <= 3 in N.generar
MS_ITERS, MS_TOL = 2000, 1e-7  # mean-shift ascent: step cap and stopping step length
FASE1 = METODOS[:2]
NIVELES_B, SEMILLAS_B, NEWTON_ITERS, CERT = (1e-2, 1e-3, 1e-4, 1e-5), range(5), 50, 1e-6
DATOS_B = [(1, f, 500, 200) for f in N.FAMILIAS[:3]] + [(2, f, 400, 25) for f in N.FAMILIAS]


# ---------------------------------------------------------------- formatting, copied from benchmark.py (importing it reruns it)
def num(x, sig=2):
    if not np.isfinite(x):
        return "---"
    if x == 0 or 1e-2 <= abs(x) < 1e4:
        return f"${np.format_float_positional(x, precision=sig, unique=False, fractional=False, trim='-')}$"
    m, e = f"{x:.{sig - 1}e}".split("e")
    return f"${m}\\cdot10^{{{int(e)}}}$"


def estado(r):
    if r.get("falla"):
        return r["falla"]
    return "conv." if r["conv"] else "tope de iter."


def tabla(cab, filas, caption, label, align):
    s = ["\\begin{table}[htp]", "\\centering", "\\footnotesize",
         "\\begin{adjustbox}{max width=\\linewidth,max totalheight=.62\\textheight}",
         f"\\begin{{tabular}}{{@{{}}{align}@{{}}}}", "\\toprule", " & ".join(cab) + " \\\\", "\\midrule"]
    s += [" & ".join(f) + " \\\\" for f in filas]
    s += ["\\bottomrule", "\\end{tabular}", "\\end{adjustbox}", f"\\caption{{{caption}}}\\label{{{label}}}", "\\end{table}", ""]
    return "\n".join(s)


# ---------------------------------------------------------------- helpers
def mean_shift(X, Y, p, Z):
    """Fixed-point ascent y <- sum_i w_i(y) x_i / sum_i w_i(y), w_i(y) = phi(x_i - y)/P(x_i), of D_{pi,X} from every row of Z.
    D never decreases (Gaussian mean shift is a minorise-maximise step; asserted at every step). Returns max D - 1 over
    the end points, a lower bound on sup_y D - 1 (not a certificate), and the number of starts still moving at the cap."""
    n = len(X)
    P = N.phi(X, Y) @ (p / p.sum())
    W = N.phi(X, Z) / P[:, None]; D = W.sum(0) / n  # D(z) = (1/n) sum_i w_i(z)
    best = -np.inf
    for _ in range(MS_ITERS):
        Zn = (W.T @ X) / W.sum(0)[:, None]
        Wn = N.phi(X, Zn) / P[:, None]; Dn = Wn.sum(0) / n
        assert np.all(Dn >= D * (1 - 1e-12)), "mean shift decreased D"
        mov = np.linalg.norm(Zn - Z, axis=1) >= MS_TOL
        best = max(best, Dn[~mov].max(initial=-np.inf))
        Z, W, D = Zn[mov], Wn[:, mov], Dn[mov]
        if not len(Z):
            break
    return max(best, D.max(initial=-np.inf)) - 1, len(Z)


def medir(X, r, verdad, fina=True):
    """npmle.metricas plus the mean-shift estimate of sup D - 1 from the data and the atoms (weight > ATOM_TOL), and the
    estimated Prop. gap bound log(1 + max(fine gap, mean-shift gap)) on ell(NPMLE) - ell. fina=False (d > 3): no fine grid."""
    Y, p = r["Y"], r["p"]
    if fina:
        mt = N.metricas(X, r, verdad)
    else:
        mt = dict(ell=r["ell"][-1], gap=r["gap"][-1], dgap=r["dgap"][-1], gap_fino=np.nan, atomos=int((p > N.ATOM_TOL).sum()),
                  w1=N.w1(Y, p, *verdad), iters=r["iters"], tiempo=r["time"][-1], conv=r["conv"])
    mt["gap_ms"], mt["ms_sin_conv"] = mean_shift(X, Y, p, np.r_[X, Y[p > N.ATOM_TOL]])
    mt["cota"] = np.log1p(np.nanmax([mt["gap_fino"], mt["gap_ms"]]))
    return mt


def mediana(v, fmt=lambda x: str(int(round(x)))):
    return fmt(np.median(v)) if len(v) else "---"


T0 = time.perf_counter()
rows, filas_A, filas_alto, filas_B = [], [], [], []
ms_sin_conv = 0
NOMBRE = {"Frank-Wolfe": "Frank--Wolfe", "PDHG con reinicios": "PDHG reinicios", "EM pesos": "EM pesos",
          "conjunto activo": "conjunto activo"}

# ---------------------------------------------------------------- A. data points as candidate atoms, d = 2, 3 (grid recomputed)
for d, fam, n, res in DATOS_A:
    X, verdad = N.generar(fam, d, n, SEED)
    G = N.grilla_fina(X)
    corridas = []
    for cand in ("grilla", "datos"):
        C = N.candidatos(X, cand, res); A = N.phi(X, C)
        for nombre, f in METODOS:
            r = f(X, C, A, ITERS, TOL)
            corridas.append((cand, nombre, len(C), r, medir(X, r, verdad)))
    # reference: the optimum on the fine grid, by the fully corrective active set of tab:pdhg (KKT on the grid)
    AG = N.phi(X, G); t0 = time.perf_counter(); ref = N.referencia(AG); T = time.perf_counter() - t0
    assert ref["kkt"] and ref["dgap"] < 1e-7, (d, fam, ref["dgap"])
    w = ref["w"]; P = AG @ w; Dg = AG.T @ (1 / P) / n
    rref = dict(Y=G, p=w / w.sum(), ell=[np.mean(np.log(P))], gap=[Dg.max() - 1], dgap=[ref["dgap"]], iters=-1, time=[T], conv=True)
    mref = medir(X, rref, verdad)
    corridas.append(("grilla fina (ref.)", "conjunto activo", len(G), rref, mref))
    # Prop. gap (Jensen) holds for any pi and any finite candidate set: ell(opt on G) - ell(pi) <= log max_G D_pi, and
    # ell(opt on X) - ell(ref) <= log max_X D_ref; ell(ref) <= ell(opt on G), ell(data run) <= ell(opt on X).
    Dref_X = N.D_en(X, G, rref["p"], X).max()
    for cand, nombre, m, r, mt in corridas:
        assert mref["ell"] - mt["ell"] <= np.log1p(mt["gap_fino"]) + 1e-12, (d, fam, cand, nombre)
        if cand == "datos":
            assert mt["ell"] - mref["ell"] <= np.log(Dref_X) + 1e-12, (d, fam, nombre)
        # empirical check (not a theorem): the mean-shift estimate of the sup is at least the fine-grid maximum
        assert mt["gap_ms"] >= mt["gap_fino"] - 1e-9, (d, fam, cand, nombre)
    for i, (cand, nombre, m, r, mt) in enumerate(corridas):
        ms_sin_conv += mt["ms_sin_conv"]
        rows.append(dict(experimento="atomos_datos", d=d, datos=fam, n=n, semilla=SEED, candidatos=cand, metodo=nombre, m=m,
                         estado=estado(r), ell_ref=mref["ell"], **mt))
        filas_A.append([str(d) if i == 0 and fam == N.FAMILIAS[0] else "", fam if i == 0 else "", cand, NOMBRE[nombre], str(m),
                        str(mt["iters"]) if mt["iters"] >= 0 else "---", num(mt["tiempo"]), f"${mt['ell']:.6f}$",
                        num(mref["ell"] - mt["ell"]), num(mt["gap"]),
                        num(mt["gap_fino"]), num(mt["gap_ms"]), num(mt["cota"]), str(mt["atomos"]), num(mt["w1"], 3), estado(r)])
    print(f"A d={d} {fam}: {time.perf_counter() - T0:.0f}s", flush=True)

ms_A = ms_sin_conv
# ---------------------------------------------------------------- A'. data points as atoms in d = 5, 10 (no grid is feasible)
viol = 0
for d, fam, n in DATOS_ALTO:
    X, verdad = N.generar(fam, d, n, SEED); A = N.phi(X, X)
    corridas = [(nombre, f(X, X, A, ITERS, TOL)) for nombre, f in METODOS]
    corridas = [(nombre, r, medir(X, r, verdad, fina=False)) for nombre, r in corridas]
    mejor = max(mt["ell"] for _, _, mt in corridas)
    for i, (nombre, r, mt) in enumerate(corridas):
        # falsification check of the estimate: by Prop. gap, best ell found - ell <= log sup D; a violation would prove the
        # mean-shift estimate missed the sup
        viol += mejor - mt["ell"] > mt["cota"] + 1e-12
        ms_sin_conv += mt["ms_sin_conv"]
        rows.append(dict(experimento="atomos_datos_alto", d=d, datos=fam, n=n, semilla=SEED, candidatos="datos", metodo=nombre,
                         m=n, estado=estado(r), **mt))
        filas_alto.append([str(d) if i == 0 and fam == DATOS_ALTO[0][1] else "", fam if i == 0 else "", NOMBRE[nombre],
                           str(mt["iters"]), num(mt["tiempo"]), f"${mt['ell']:.6f}$", num(mt["gap"]), num(mt["gap_ms"]),
                           str(mt["ms_sin_conv"]), num(mt["cota"]), str(mt["atomos"]), num(mt["w1"], 3), estado(r)])
    print(f"A d={d} {fam}: {time.perf_counter() - T0:.0f}s", flush=True)
print(f"mean shift: {ms_sin_conv} starts not converged in total; Prop. gap check violations in d >= 5: {viol}", flush=True)

# ---------------------------------------------------------------- B. phase 1 -> merge -> Newton
CORTO = {"diverge": "div.", "hessiano singular": "hes.", "un peso tiende a 0": "$p\\to0$", "no converge": "no conv."}
for d, fam, n, res in DATOS_B:
    R = {(l, m): [] for l in NIVELES_B for m, _ in FASE1}
    for sd in SEMILLAS_B:
        X, verdad = N.generar(fam, d, n, sd); C = N.candidatos(X, "grilla", res); A = N.phi(X, C)
        G = N.grilla_fina(X); rad = N.radio_fusion(X, "grilla", res)
        for l in NIVELES_B:
            for nombre, f in FASE1:
                r = f(X, C, A, ITERS, l)
                assert not r["conv"] or r["dgap"][-1] <= l
                t0 = time.perf_counter(); Yf, pf = N.fusionar(C, r["p"], rad); tf = time.perf_counter() - t0
                assert abs(pf.sum() - 1) < 1e-12 and len(pf) <= (r["p"] > N.ATOM_TOL).sum()
                with np.errstate(all="ignore"):
                    try:
                        nw = N.newton(X, C, A, np.log(pf), Yf, NEWTON_ITERS)
                    except IndexError:  # npmle.newton cannot build its history when the Hessian is singular already at z0
                        nw = dict(conv=False, falla="hessiano singular", kant=[], iters=0, time=[0.0], Y=Yf, p=pf)
                    ok = np.all(np.isfinite(nw["Y"])) and np.all(np.isfinite(nw["p"])) and nw["p"].sum() > 0
                    fino = N.D_en(X, nw["Y"], nw["p"], G).max() - 1 if ok else np.nan
                    # mean shift only where it can change the verdict (it is the costly part)
                    gms = mean_shift(X, nw["Y"], nw["p"], np.r_[X, nw["Y"]])[0] if ok and nw["conv"] and fino <= CERT else np.nan
                    bcert = (N.brecha_certificada(X, nw["Y"], nw["p"])[0] if ok else np.inf) if d == 1 else np.nan
                pasa = next((t for t, q in enumerate(nw["kant"]) if q["pasa"]), None)
                cert = bool(nw["conv"] and fino <= CERT and gms <= CERT)
                q = dict(iters1=r["iters"], conv1=r["conv"], t1=r["time"][-1], atomos=len(pf), conv=nw["conv"], falla=nw["falla"],
                         iters_newton=nw["iters"], pasa=pasa, gap_fino=fino, gap_ms=gms, cert=cert, gap_cert=bcert,
                         total=r["time"][-1] + tf + nw["time"][-1])
                R[(l, nombre)].append(q)
                rows.append(dict(experimento="tuberia", d=d, datos=fam, n=n, m=len(C), semilla=sd, tol_fase1=l, fase1=nombre,
                                 dgap1=r["dgap"][-1], ell=np.mean(np.log(N.phi(X, nw["Y"]) @ nw["p"])) if ok else np.nan, **q))
    k = len(SEMILLAS_B)
    for i, l in enumerate(NIVELES_B):
        for j, (nombre, _) in enumerate(FASE1):
            Q = R[(l, nombre)]
            fallas = {}
            for q in Q:
                if q["falla"]:
                    fallas[CORTO[q["falla"]]] = fallas.get(CORTO[q["falla"]], 0) + 1
            at = [q["atomos"] for q in Q]
            pas = [q["pasa"] for q in Q if q["pasa"] is not None]
            filas_B.append([f"{fam} ($d={d}$)" if i == j == 0 else "", num(l, 1) if j == 0 else "", NOMBRE[nombre],
                            f"{mediana([q['iters1'] for q in Q])} ({sum(q['conv1'] for q in Q)}/{k})",
                            mediana([q["t1"] for q in Q], num), f"{int(np.median(at))} ({min(at)}--{max(at)})",
                            f"{sum(q['conv'] for q in Q)}/{k}", mediana([q["iters_newton"] for q in Q if q["conv"]]),
                            f"{mediana(pas)} ({len(pas)}/{k})", f"{sum(q['cert'] for q in Q)}/{k}",
                            f"{mediana([q['gap_cert'] for q in Q], num)} ({sum(q['conv'] and q['gap_cert'] <= CERT for q in Q)}/{k})"
                            if d == 1 else "---",
                            mediana([q["total"] for q in Q], num), ", ".join(f"{c} {v}" for v, c in sorted(fallas.items())) or "---"])
    print(f"B d={d} {fam}: {time.perf_counter() - T0:.0f}s", flush=True)

# ---------------------------------------------------------------- outputs
campos = list(dict.fromkeys(c for r in rows for c in r))
with open("resultados_tuberias.csv", "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=campos, restval="")
    w.writeheader(); w.writerows(rows)

ms_txt = (f"Brecha m.-s.: $\\max D_{{\\pi,X}}-1$ en los puntos finales del ascenso de punto fijo $y\\leftarrow\\sum_iw_i(y)x_i/"
          f"\\sum_iw_i(y)$, $w_i(y)=\\varphi_d(x_i-y)/P_\\pi(x_i)$, desde cada dato y cada átomo con peso $>{N.ATOM_TOL:g}$ "
          f"(a lo más {MS_ITERS} pasos por punto, parada cuando el paso mide menos de $10^{{-7}}$). El ascenso no decrece "
          "$D_{\\pi,X}$, así que es una cota inferior de $\\sup_yD_{\\pi,X}(y)-1$ y no un certificado. ")
parada = (f"Métodos de pesos sobre los candidatos con parada en brecha de dualidad exacta (Proposición~\\ref{{prop:brecha}}) "
          f"$\\le10^{{-4}}$ y tope de {ITERS} iteraciones; PDHG con reinicios es la variante de la Sección~\\ref{{sec:pdhg}}. ")
cota_txt = ("Cota: $\\log(1+b)$ con $b$ la mayor de las brechas estimadas, que es la cota de $\\ell_X(\\hat\\pi)-\\ell_X(\\pi)$ "
            "de la Proposición~\\ref{prop:gap} con el supremo estimado (así que tampoco es una cota garantizada). "
            f"Átomos: pesos $>{N.ATOM_TOL:g}$. SW$_1$: estimación sliced-$W_1$ a $\\pi_0$ (200 direcciones; $\\pi_0$ continua "
            "aproximada por 4000 muestras). Tiempo: solo los pasos, sin las métricas.")
tex = [tabla(["$d$", "Datos", "Candidatos", "Método", "$m$", "Iter.", "Tiempo (s)", "$\\ell_X$", "$\\ell_{\\mathrm{ref}}-\\ell_X$",
              "Brecha $C$", "Brecha fina", "Brecha m.-s.", "Cota", "Átomos", "SW$_1$", "Estado"], filas_A,
             "Átomos candidatos en una grilla contra los datos como átomos ($m=n$), en $d=2$ ($n=400$, grilla de $25^2$ puntos en la "
             "caja de los datos) y $d=3$ ($n=300$, grilla de $10^3$), semilla 0: los mismos datos que las Tablas~\\ref{tab:res-d2} "
             "y~\\ref{tab:res-d3}, con las corridas en la grilla recalculadas. " + parada
             + "Referencia: el óptimo en la grilla fina ($101^2$ puntos en $d=2$, $21^3$ en $d=3$, la misma de la brecha fina), "
             "calculado con el conjunto activo totalmente correctivo de la Tabla~\\ref{tab:pdhg} hasta KKT en esa grilla (brecha "
             "$<10^{-7}$; sin conteo de iteraciones); su $\\ell_{\\mathrm{ref}}$ es una cota inferior del $\\ell_X$ del NPMLE, no el "
             "NPMLE. Brecha $C$: $\\max_jD_{\\pi,X}(y_j)-1$ en los candidatos. "
             "Brecha fina: el máximo en la grilla fina. " + ms_txt + f"En las {len(filas_A)} corridas la brecha m.-s. es al menos "
             f"la brecha fina; {ms_A} puntos de partida en total seguían moviéndose al tope (su valor de $D_{{\\pi,X}}$ cuenta igual, "
             "porque es el de un punto alcanzado). " + cota_txt, "tab:atomos-datos", "rlllrrrrrrrrrrrl"),
       tabla(["$d$", "Datos", "Método", "Iter.", "Tiempo (s)", "$\\ell_X$", "Brecha $C$", "Brecha m.-s.", "M.-s. sin conv.", "Cota",
              "Átomos", "SW$_1$", "Estado"], filas_alto,
             "Datos como átomos ($m=n=300$) en $d=5$ y $d=10$, semilla 0, donde una grilla no es factible. La familia separados no "
             "está definida para $d>3$ en el simulador. " + parada + "No hay brecha fina. " + ms_txt
             + "M.-s. sin conv.: puntos de partida que seguían moviéndose al tope. " + cota_txt
             + f" En las {len(DATOS_ALTO)} instancias, el mejor $\\ell_X$ hallado menos el de cada método nunca supera su cota "
             "estimada" + ("" if viol == 0 else f" salvo en {viol} casos, donde la estimación del supremo falló") + ".",
             "tab:atomos-datos-alto", "rllrrrrrrrrrl"),
       tabla(["Datos", "Tol.", "Fase 1", "Iter. f1", "Tiempo f1 (s)", "Átomos", "Newton conv.", "Iter. Newton", "Iter. $h\\le1/2$",
              "Cert.", "Brecha cert.", "Tiempo total (s)", "Fallas Newton"], filas_B,
             "Tubería fase 1 $\\to$ fusión $\\to$ Newton con dos fases 1: Frank--Wolfe y PDHG con reinicios (Sección~\\ref{sec:pdhg}), "
             "cada una desde su punto inicial habitual hasta brecha de dualidad exacta (Proposición~\\ref{prop:brecha}) $\\le$ Tol. o "
             f"{ITERS} iteraciones. $d=1$: $n=500$, grilla de 200 puntos; $d=2$: $n=400$, grilla de $25^2$; semillas 0 a "
             f"{len(SEMILLAS_B) - 1} (muestras distintas). Fusión: pesos $>{N.ATOM_TOL:g}$ y corridas de vecinos en la grilla en $d=1$ "
             "(Teorema~\\ref{teo:fusion}); en $d=2$ agrupamiento por distancia con umbral $1.01$ veces la diagonal de la celda "
             f"(heurístico). Newton: pasos puros en $(s,y)$ sobre $\\tilde\\ell$, a lo más {NEWTON_ITERS}, convergido si el último "
             "paso mide menos de $10^{-8}$. Iter. f1: mediana de iteraciones y cuántas semillas llegan a Tol. Átomos: mediana "
             "(mínimo--máximo) tras la fusión. Iter. Newton: mediana entre las que convergen. Iter. $h\\le1/2$: mediana de la primera "
             "iteración en que pasa el test de la Proposición~\\ref{prop:kant}, entre las semillas en que pasa (cuántas). Cert.: "
             f"Newton convergió y $\\max D_{{\\pi,X}}-1\\le10^{{-6}}$ tanto en la grilla fina (2001 puntos en $d=1$, $101^2$ en $d=2$) "
             "como en los puntos finales del ascenso de punto fijo de $D_{\\pi,X}$ desde cada dato y cada átomo (el de la "
             "Tabla~\\ref{tab:atomos-datos}); el supremo es estimado, así que es un certificado aproximado. Brecha cert.\\ ($d=1$): "
             "mediana sobre las semillas de la cota superior de $\\sup_yD_{\\pi,X}(y)-1$ en la salida de Newton (máximo de "
             "$D_{\\pi,X}$ en una grilla del rango de los datos refinada hasta paso $\\varepsilon$, más $B\\varepsilon^2/8$ con "
             "$B\\ge\\sup|D_{\\pi,X}''|$ y $B\\varepsilon^2/8\\le10^{-12}$), y entre paréntesis en cuántas semillas Newton "
             "convergió y esa cota es $\\le10^{-6}$. Tiempo total: mediana de "
             "fase 1 + fusión + Newton, solo pasos. Fallas Newton: div.\\ diverge, hes.\\ hessiano singular, $p\\to0$ un peso tiende "
             "a 0, no conv.\\ sin convergencia en el tope.", "tab:tuberia", "lllrrrrrrrrrl")]
open("tablas_tuberias.tex", "w").write("\n".join(tex))
print(f"escrito resultados_tuberias.csv y tablas_tuberias.tex en {time.perf_counter() - T0:.0f}s")
