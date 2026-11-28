"""Runs all methods on a fixed list of datasets and writes resultados.csv and tablas.tex."""
import csv
import numpy as np
import npmle as N

ITERS, TOL, SEED = 20000, 1e-4, 0
KFIJO = [(1, "separados"), (1, "cercanos"), (1, "continua"), (2, "separados"), (2, "cercanos"), (3, "cercanos")]
RESTARTS = 20
DATASETS = ([(1, f, 500, 200) for f in ["separados", "cercanos", "continua"]]
            + [(2, f, 400, 25) for f in N.FAMILIAS] + [(3, f, 300, 10) for f in N.FAMILIAS])


def num(x, sig=2):
    """sig significant digits; scientific notation outside [1e-2, 1e4)."""
    if not np.isfinite(x):
        return "---"
    if x == 0 or 1e-2 <= abs(x) < 1e4:
        return f"${np.format_float_positional(x, precision=sig, unique=False, fractional=False, trim='-')}$"
    m, e = f"{x:.{sig - 1}e}".split("e")
    return f"${m}\\cdot10^{{{int(e)}}}$"


def ell6(x):
    return f"${x:.6f}$" if np.isfinite(x) else "---"


def estado(r):
    if r.get("falla"):
        return r["falla"]
    return "conv." if r["conv"] else "tope de iter."


def tabla(cab, filas, caption, label, align):
    s = ["\\begin{table}[htp]", "\\centering", "\\footnotesize",
         "\\begin{adjustbox}{max width=\\linewidth,max totalheight=.66\\textheight}",  # caben en la página del informe
         f"\\begin{{tabular}}{{@{{}}{align}@{{}}}}", "\\toprule",
         " & ".join(cab) + " \\\\", "\\midrule"]
    s += [" & ".join(f) + " \\\\" for f in filas]
    s += ["\\bottomrule", "\\end{tabular}", "\\end{adjustbox}", f"\\caption{{{caption}}}\\label{{{label}}}", "\\end{table}", ""]
    return "\n".join(s)


rows, res_tex, kant_rows, contra_rows, kf_rows, at_rows, pend_rows = [], {1: [], 2: [], 3: []}, [], [], [], [], []
quienes = {}
corto = {"EM": "EM", "Newton": "Newton", "PDHG+EM (heurística propia)": "PDHG+EM$^\\dagger$"}
for d, fam, n, res in DATASETS:
    X, verdad = N.generar(fam, d, n, SEED)
    C = N.candidatos(X, "grilla", res)
    out = N.correr_todos(X, C, N.radio_fusion(X, "grilla", res), ITERS, TOL)
    nombre = f"{fam}"
    print(d, fam, flush=True)
    for m, r in out.items():
        mt = N.metricas(X, r, verdad)
        rows.append(dict(experimento="metodos", d=d, datos=fam, n=n, m=len(C), metodo=m, estado=estado(r), **mt))
        res_tex[d].append([nombre, m.replace("Frank-Wolfe", "Frank--Wolfe").replace(" k ", " $k$ "), str(mt["iters"]), num(mt["tiempo"], 2), f"${mt['ell']:.6f}$", num(mt["dgap"]), num(mt["gap"]),
                           num(mt["gap_fino"]), str(mt["atomos"]), num(mt["w1"], 3), estado(r)])
    nw = out["Newton (FW+fusión)"]
    kant, err = nw["kant"], nw["err"]
    pasa = next((t for t, q in enumerate(kant) if q["pasa"]), None)
    bajo = next((t for t, e in enumerate(err) if e < 1e-8), None) if nw["conv"] else None
    Yf, pf = N.fusionar(C, out["Frank-Wolfe"]["p"], N.radio_fusion(X, "grilla", res))
    ratio = N.d3_medida(X, np.log(pf), Yf) / kant[0]["M"]
    kant_rows.append([f"{fam} ($d={d}$)", str(len(pf)), num(kant[0]["h"]), "no pasa" if pasa is None else str(pasa),
                      "---" if bajo is None else str(bajo), str(len(kant) - 1), num(ratio, 2), estado(nw)])
    # self-concordance in the positions at the fitted mixture (Newton if it converged, otherwise FW + merge)
    Ym, pm, cual = (nw["Y"], nw["p"], "Newton") if nw["conv"] else (Yf, pf, "FW+fusión")
    j = int(np.argmax(pm))
    tv = np.linspace(X[:, 0].min(), X[:, 0].max(), 4001)
    f2, f3 = N.curvas_sc(X, Ym, pm, j, tv)
    f2a = N.curvas_sc(X, Ym, pm, j, Ym[j, :1])[0][0]
    cambios = np.nonzero(np.diff(np.sign(f2)))[0]
    contra_rows.append([f"{fam} ($d={d}$)", cual, str(len(pm)), num(pm[j], 3), num(f2a, 3), num(np.mean(f2 < 0), 3),
                        str(len(cambios)), num(np.abs(f3[cambios]).min(), 2) if len(cambios) else "---"])

    if (d, fam) in KFIJO:  # Pregunta 3: k fixed from random restarts, k around k* = atoms of FW + merge
        ell_ref, quien = N.ell_npmle(out); quienes.setdefault(quien, []).append(f"{fam} ($d={d}$)")
        filas = N.estudio_k(X, verdad, N.ks_alrededor(len(pf)), ell_ref, RESTARTS)
        rows += [dict(experimento="k_fijo", d=d, datos=fam, n=n, ell_npmle=ell_ref, **{c: f[c] for c in
                      ("k", "metodo", "semilla", "ell", "dif", "cert", "w1", "iters", "time", "falla")}) for f in filas]
        primera = True
        for q in N.resumen_k(filas):
            kf_rows.append([f"{fam} ($d={d}$)" if primera else "", str(q["k"]) + ("$^*$" if q["k"] == len(pf) else ""),
                            corto[q["metodo"]], num(q["frac"]), ell6(q["peor"]), ell6(q["mejor"]), num(q["mejor"] - ell_ref),
                            num(q["cert"]), num(q["w1"], 3), str(q["fallas"]), f"{q['iters']:g}", num(q["tiempo"])])
            primera = False

# Pregunta 2: weights-only methods, exact duality gap levels, support identification against a high-accuracy reference
PDHG_DATOS = [(1, "separados", 500, 200), (1, "cercanos", 500, 200), (1, "continua", 500, 200), (2, "separados", 400, 25),
              (2, "esfera", 400, 25), (3, "separados", 300, 10)]
SEMILLAS, NIVELES, PDHG_ITERS = range(5), (1e-3, 1e-5, 1e-7), 20000
pdhg_rows, ref_dgaps = [], []
for d, fam, n, res in PDHG_DATOS:
    print("pdhg", d, fam, flush=True)
    R = {m: [] for m in N.PESOS}; margenes, corr_ref = [], []
    for sd in SEMILLAS:
        X, _ = N.generar(fam, d, n, sd); C = N.candidatos(X, "grilla", res); A = N.phi(X, C)
        ref = N.referencia(A); margenes.append(ref["margen"]); ref_dgaps.append(ref["dgap"])
        if d == 1:
            corr_ref.append(max(N.corridas(C, ref["S"])))
        for m, f in zip(N.PESOS, (N.em_pesos, N.frank_wolfe, N.pdhg, N.pdhg_reinicios)):
            r = f(X, C, A, PDHG_ITERS, NIVELES[-1])
            q = dict(niveles=[N.iter_a(r, l) for l in NIVELES], ident=N.identificacion(r, ref["S"]),
                     corr=max(N.corridas(C, r["p"] > r["zero"]), default=0) if d == 1 else None)
            R[m].append(q)
            rows.append(dict(experimento="pdhg", d=d, datos=fam, n=n, m=len(C), semilla=sd, metodo=m, iters=r["iters"],
                             tiempo=r["time"][-1], dgap=r["dgap"][-1], ident=q["ident"], corrida_max=q["corr"],
                             margen_ref=ref["margen"], dgap_ref=ref["dgap"], kkt_ref=ref["kkt"],
                             **{f"iter_{l:g}": (q["niveles"][i] or (None, None))[0] for i, l in enumerate(NIVELES)},
                             **{f"seg_{l:g}": (q["niveles"][i] or (None, None))[1] for i, l in enumerate(NIVELES)}))
    for i, m in enumerate(N.PESOS):
        celdas = []
        for li in range(len(NIVELES)):
            ok = [q["niveles"][li] for q in R[m] if q["niveles"][li] is not None]
            celdas.append(f"{int(np.median([a for a, _ in ok]))} / {num(np.median([b for _, b in ok]))} ({len(ok)}/{len(SEMILLAS)})"
                          if ok else f"no llega (0/{len(SEMILLAS)})")
        idn = [q["ident"] for q in R[m] if q["ident"] is not None]
        pdhg_rows.append([f"{fam} ($d={d}$)" if i == 0 else "", m.replace("Frank-Wolfe", "Frank--Wolfe")] + celdas
                         + [f"{int(np.median(idn))} ({len(idn)}/{len(SEMILLAS)})" if idn else f"no (0/{len(SEMILLAS)})",
                            str(int(np.median([q["corr"] for q in R[m]]))) if d == 1 else "---",
                            (str(int(np.median(corr_ref))) if d == 1 else "---") if i == 0 else "",
                            num(np.median(margenes)) if i == 0 else ""])

for d in (1, 2, 3):  # number of atoms against n
    for fam in N.FAMILIAS[:3] if d == 1 else N.FAMILIAS:
        print("barrido", d, fam, flush=True)
        B = N.barrido_atomos(d, fam, SEED, N.RESOLS[d])
        r1, r2 = N.RESOLS[d]
        rows += [dict(experimento="atomos", **x) for x in B]
        for i, x in enumerate(B):
            at_rows.append([str(d) if i == 0 else "", fam if i == 0 else "", str(x["n"]), str(x[f"atomos_{r1}"]),
                            str(x[f"atomos_{r2}"]), num(x["L2"], 3), num(x["logn_d"], 3), num(x[f"atomos_{r1}"] / x["L2"]),
                            num(x[f"atomos_{r1}"] / x["logn_d"])])
        ns = [x["n"] for x in B]
        pend_rows.append([str(d), fam, f"{r1}, {r2}"] + [num(N.pendiente(ns, [x[f"atomos_{r}"] for x in B])) for r in (r1, r2)]
                         + [num(max(x[f"brecha_{r}"] for x in B for r in (r1, r2)))])

campos = list(dict.fromkeys(c for r in rows for c in r))
with open("resultados.csv", "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=campos, restval="")
    w.writeheader(); w.writerows(rows)

nota = (f"Tope de {ITERS} iteraciones. Parada: brecha de dualidad exacta (Proposición~\\ref{{prop:brecha}}) $\\le{TOL:g}$ "
        "para los métodos de pesos (con el $\\nu$ de PDHG, y con $\\nu_i=1/(n(Aw)_i)$, o sea $\\log\\max_jD_{\\pi,X}(y_j)$, para "
        f"Frank--Wolfe y EM), brecha en $C$ $\\le{TOL:g}$ para EM con $k$ fijo. Brecha en $C$: $\\max_jD_{{\\pi,X}}(y_j)-1$ sobre los "
        "átomos candidatos. Brecha fina: máximo de $D_{\\pi,X}-1$ sobre la grilla fina, refinado por ascenso local; es una cota "
        "inferior de $\\sup D_{\\pi,X}-1$, no un certificado riguroso (si es $>0$, $\\pi$ no es el NPMLE). El ascenso es el paso de "
        "punto fijo $y\\leftarrow\\sum_iw_i(y)x_i/\\sum_iw_i(y)$, $w_i(y)=\\varphi_d(x_i-y)/P_\\pi(x_i)$, que no decrece "
        "$D_{\\pi,X}$, desde los 20 mejores puntos de la grilla fina y los átomos con peso $>" + f"{N.ATOM_TOL:g}" + "$, a lo más 200 "
        f"pasos. Átomos: pesos $>{N.ATOM_TOL:g}$. "
        "Newton (pasos puros en $(s,y)$ sobre $\\tilde\\ell$, a lo más 50) parte de Frank--Wolfe más fusión y su tiempo no "
        "incluye esa fase; para cuando $\\lVert\\nabla\\tilde\\ell\\rVert<10^{-14}$ o el paso $\\eta<10^{-13}$, con hessiano "
        "singular o con iterados no finitos, y cuenta como convergido si el último paso es $\\eta<10^{-8}$; su tiempo incluye "
        "el cálculo de los valores propios del hessiano para el test de Kantorovich en cada iteración. "
        "EM con $k$ fijo usa el $k$ de la fusión y parte de $k$ datos al azar. Tiempo: solo los pasos, sin las métricas.")
dist = {1: "$W_1$ exacta a $\\pi_0$ (discretizada con 4000 puntos en la familia continua)",
        2: "estimación sliced-$W_1$ a $\\pi_0$ (200 direcciones; $\\pi_0$ continua aproximada por 4000 muestras)"}
rejilla = {1: "grilla de 200 puntos, $n=500$, 2001 puntos en la grilla fina", 2: "grilla de $25^2$ puntos, $n=400$, $101^2$ en la grilla fina",
           3: "grilla de $10^3$ puntos, $n=300$, $21^3$ en la grilla fina"}
tex = []
for d in (1, 2, 3):
    cab = ["Datos", "Método", "Iter.", "Tiempo (s)", "$\\ell_X$", "Brecha dual", "Brecha $C$", "Brecha fina", "Átomos",
           "$W_1$" if d == 1 else "SW$_1$", "Estado"]
    tex.append(tabla(cab, res_tex[d], f"Resultados en $d={d}$ ({rejilla[d]}, semilla {SEED}). {nota} Última columna numérica: "
                     f"{dist[1 if d == 1 else 2]}.", f"tab:res-d{d}", "llrrrrrrrrl"))
tex.append(tabla(["Datos", "$k$", "$h$ en $z_0$", "Iter. $h\\le1/2$", "Iter. error $<10^{-8}$", "Iter. Newton",
                  "$|D^3\\tilde\\ell|$ medida$/M$", "Estado"], kant_rows,
                 "Criterio de Kantorovich (Proposición~\\ref{prop:kant}) en la iteración de Newton sobre $\\tilde\\ell$ desde Frank--Wolfe "
                 "más fusión ($z_0$). Iter. $h\\le1/2$: primera iteración en que pasa el test. Iter. error $<10^{-8}$: primera iteración "
                 "con $\\lVert z_t-z_{\\mathrm{final}}\\rVert_2<10^{-8}$, solo si Newton convergió (último paso $\\eta<10^{-8}$). Última columna "
                 "numérica: máximo de $|D^3\\tilde\\ell(z_0)[v,v,v]|$ sobre 500 direcciones unitarias al azar y los vectores propios "
                 "de $H$ (una cota inferior del supremo), dividido por la $M$ de $z_0$.", "tab:kant", "lrrrrrrl"))
tex.append(tabla(["Datos", "Mezcla", "$k$", "$p_j$", "$f''$ en $y_j$", "Fracción $f''<0$", "Ceros de $f''$", "$\\min|f'''|$ en ceros"],
                 contra_rows,
                 "Autoconcordancia en las posiciones en la mezcla ajustada (Newton si convergió, si no Frank--Wolfe más fusión). "
                 "$f=-\\ell_X$ como función de la primera coordenada del átomo $j$ de mayor peso, con lo demás fijo. Fracción "
                 "$f''<0$: proporción de 4001 puntos equiespaciados entre el mínimo y el máximo de la primera coordenada de los datos. "
                 "Ceros de $f''$: cambios de signo en esos puntos, y el menor $|f'''|$ en ellos.", "tab:contra", "llrrrrrr"))
tex.append(tabla(["Datos", "$k$", "Método", "Frac. mejor", "$\\ell$ peor", "$\\ell$ mejor", "Mejor $-\\ell_{\\mathrm{NPMLE}}$",
                  "Cert.", "$W_1$/SW$_1$", "No conv.", "Iter.", "Tiempo (s)"], kf_rows,
                 f"$k$ fijo (Pregunta 3): {RESTARTS} reinicios por $(k,\\text{{método}})$ desde $k$ datos al azar (semillas 0 a {RESTARTS - 1}) "
                 "con pesos iguales; $k^*$: átomos de Frank--Wolfe más fusión. Topes: 2000 iteraciones en EM y PDHG+EM, 100 pasos en "
                 "Newton (pasos puros en $(s,y)$ sobre $\\tilde\\ell$, parada si el paso mide menos de $10^{-10}$). EM para si $\\ell$ "
                 "cambia menos de $10^{-12}$. PDHG+EM$^\\dagger$: heurística nuestra (10 pasos de PDHG en los pesos con los átomos "
                 "fijos y luego las posiciones de EM), con una parada adicional que EM no tiene (cambio relativo de $\\nu$ menor que "
                 "$10^{-12}$), así que sus iteraciones y su No conv.\\ no son comparables con los de EM. Frac. mejor: fracción de "
                 "reinicios a menos de $10^{-6}$ del mejor $\\ell$ hallado para ese $k$ (las divergidas cuentan como no). "
                 "$\\ell_{\\mathrm{NPMLE}}$: el mayor $\\ell_X$ final de la tubería NPMLE de la Tabla de resultados, de un método de "
                 "pesos (en la grilla) o de Newton desde la fusión (fuera de la grilla); aquí "
                 + "; ".join(f"{q.replace(' (FW+fusión)', '')} en {', '.join(v)}" for q, v in quienes.items())
                 + ". Si es de la grilla, $k$ fijo puede superarlo. Cert.\\ y $W_1$/SW$_1$: los del mejor reinicio; Cert.: máximo "
                 "de $D - 1$ sobre la grilla fina, refinado por ascenso local; es una cota inferior de $\\sup D - 1$, no un "
                 "certificado riguroso (si es $>0$, el reinicio no es el NPMLE). No conv.: tope, divergencia, un peso $\\to0$ o "
                 "hessiano singular. Iter.\\ y tiempo: medianas; los tiempos de EM y PDHG+EM incluyen evaluar $\\ell$ en cada "
                 "iteración, los de las tablas de resultados no incluyen las métricas.", "tab:kfijo", "lllrrrrrrrrr"))
tex.append(tabla(["$d$", "Datos", "$n$", f"Átomos (grilla 1)", "Átomos (grilla 2)", "$L^2$", "$(\\log n)^d$", "Átomos$/L^2$",
                  "Átomos$/(\\log n)^d$"], at_rows,
                 "Número de átomos del NPMLE ajustado contra $n$ (semilla 0, una muestra nueva para cada $n$). Conteo: el óptimo "
                 "exacto en una grilla de la caja de los datos (el conjunto activo de la Tabla~\\ref{tab:pdhg}, hasta KKT en la "
                 f"grilla), y sobre él la fusión de los pesos $>{N.ATOM_TOL:g}$, lo mismo en todas las dimensiones; no Frank--Wolfe, que "
                 "con paso $2/(t+2)$ nunca anula un peso y, detenido en brecha $10^{-4}$, deja átomos espurios con peso $>10^{-3}$. La fusión es de vecinos en la grilla en $d=1$ y un agrupamiento por distancia (heurístico) en "
                 "$d\\ge2$, así que en $d\\ge2$ el conteo es una aproximación. Grillas 1 y 2: "
                 + "; ".join(f"$d={d}$: {a} y {b} puntos por eje" for d, (a, b) in N.RESOLS.items())
                 + ". $L$: semirrango de los datos ($d=1$). Los cocientes usan la grilla 1. $L^2$, $(\\log n)^d$ y las demás "
                 "referencias de la Tabla~\\ref{tab:soporte} son tasas con constantes desconocidas, no cotas numéricas.",
                 "tab:atomos", "rlrrrrrrr"))
tex.append(tabla(["$d$", "Datos", "Grillas", "Pendiente (grilla 1)", "Pendiente (grilla 2)", "Brecha máx."], pend_rows,
                 "Pendiente por mínimos cuadrados de $\\log(\\text{átomos})$ contra $\\log\\log n$ en el barrido de la "
                 "Tabla~\\ref{tab:atomos} (conteo sobre el óptimo exacto en la grilla, más fusión). La conjetura $(\\log n)^d$ "
                 "corresponde a pendiente $d$. Brecha máx.: el mayor $\\max_jD_{\\pi,X}(y_j)-1$ en la grilla de ese óptimo en el "
                 "barrido (KKT en la grilla salvo esa tolerancia).", "tab:atomos-pend", "rllrrr"))
tex.append(tabla(["Datos", "Método", "Brecha $\\le10^{-3}$", "Brecha $\\le10^{-5}$", "Brecha $\\le10^{-7}$", "Soporte", "Corr. máx.",
                  "Corr. ref.", "Margen ref."], pdhg_rows,
                 f"Métodos de pesos con la brecha de dualidad exacta (Proposición~\\ref{{prop:brecha}}), {len(SEMILLAS)} semillas por "
                 f"conjunto de datos (muestras distintas), tope de {PDHG_ITERS} iteraciones, mismas grillas que en las tablas de resultados. "
                 "Cada nivel: mediana de iteraciones / mediana de segundos (solo pasos) entre las semillas que llegan, y cuántas llegan. "
                 "PDHG: $\\tau=\\sigma=0.99/\\lVert A\\rVert_2$. PDHG con reinicios: la variante de la Sección~\\ref{sec:pdhg} "
                 "(chequeo cada 64 iteraciones). Referencia: conjunto activo totalmente correctivo (Newton en el símplex restringido "
                 "al soporte, que puede sacar átomos, y se agrega el $j$ con mayor $D_{\\pi,X}(y_j)>1$ hasta que no queda ninguno), "
                 f"con brecha $\\le{num(max(ref_dgaps))[1:-1]}$ en todas las instancias. Soporte: mediana de la primera iteración desde la cual "
                 "$\\{j:w_j>0\\}$ coincide con el de la referencia y no cambia más (EM: $w_j>" + num(N.EM_ZERO, 1)[1:-1] + "$), y en cuántas "
                 "semillas pasa. Frank--Wolfe con paso $2/(t+2)$ nunca anula un peso, así que su Soporte ``no'' y sus corridas "
                 "largas son por construcción. En EM el peso fuera del soporte con mayor $D_{\\pi,X}$ decrece asintóticamente como "
                 "$(1-\\text{margen})^t$, así que con margen del orden de $10^{-6}$ el umbral $10^{-8}$ no se alcanza dentro del tope. Corr. máx.: mediana del tamaño máximo de las corridas de átomos vecinos del soporte final ($d=1$); "
                 "Corr. ref.: lo mismo en la referencia. Margen ref.: mediana de $1-\\max_{j\\notin\\operatorname{supp}}D_{\\pi,X}(y_j)$ en la "
                 "referencia.", "tab:pdhg", "llrrrrrrr"))
open("tablas.tex", "w").write("\n".join(tex))
print("escrito resultados.csv y tablas.tex")
