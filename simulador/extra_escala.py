"""Scaling with n in d = 1: Frank-Wolfe -> merge -> Newton and restarted PDHG -> merge -> Newton, with the grid rule (200 points
on the data range), phase-1 tolerance (exact duality gap <= 1e-4, cap 20000) and Newton cap (50) of tab:tuberia.
Writes resultados_escala.csv, tablas_escala.tex and figuras/fig_escala.pdf. Run: .venv/bin/python -W ignore extra_escala.py"""
import csv
import os
import platform
import time
import numpy as np
import npmle as N
from figuras import ANCHO, DS, MET, etiqueta, guardar, plt  # figuras.py runs nothing on import

NS, FAMS, SEMILLAS = [500, 1000, 2000, 5000], N.FAMILIAS[:3], range(5)  # reduced for a deadline; planned: n to 20000, 3 families, 5 seeds
ITERS, TOL, RES, NEWTON_ITERS = 20000, 1e-4, 200, 50
FASE1 = [("Frank-Wolfe", N.frank_wolfe)]  # reduced for a deadline; planned: also ("PDHG con reinicios", N.pdhg_reinicios)
CORTO = {"Frank-Wolfe": "FW", "PDHG con reinicios": "PDHG-r"}


def num(x, sig=2):  # copied from benchmark.py (importing it reruns it)
    if not np.isfinite(x):
        return "---"
    if x == 0 or 1e-2 <= abs(x) < 1e4:
        return f"${np.format_float_positional(x, precision=sig, unique=False, fractional=False, trim='-')}$"
    m, e = f"{x:.{sig - 1}e}".split("e")
    return f"${m}\\cdot10^{{{int(e)}}}$"


def tabla(cab, filas, caption, label, align):
    s = ["\\begin{table}[htp]", "\\centering", "\\footnotesize",
         "\\begin{adjustbox}{max width=\\linewidth,max totalheight=.66\\textheight}",
         f"\\begin{{tabular}}{{@{{}}{align}@{{}}}}", "\\toprule", " & ".join(cab) + " \\\\", "\\midrule"]
    s += [" & ".join(f) + " \\\\" for f in filas]
    s += ["\\bottomrule", "\\end{tabular}", "\\end{adjustbox}", f"\\caption{{{caption}}}\\label{{{label}}}", "\\end{table}", ""]
    return "\n".join(s)


cpu = next(l.split(":", 1)[1].strip() for l in open("/proc/cpuinfo") if l.startswith("model name"))
ram = int(next(l.split()[1] for l in open("/proc/meminfo") if l.startswith("MemTotal"))) / 2 ** 20
MAQUINA = (f"{cpu}, {os.cpu_count()} hilos ({len(os.sched_getaffinity(0))} disponibles), {ram:.0f} GiB de RAM, Linux "
           f"{platform.release().replace("_", chr(92) + "_")}, Python {platform.python_version()}, NumPy {np.__version__} (OpenBLAS)")
T0 = time.perf_counter(); rows = []
for n in NS:
    for fam in FAMS:
        for sd in SEMILLAS:
            X, _ = N.generar(fam, 1, n, sd)
            t0 = time.perf_counter(); C = N.candidatos(X, "grilla", RES); A = N.phi(X, C); tA = time.perf_counter() - t0
            for nombre, f in FASE1:
                t0 = time.perf_counter(); r = f(X, C, A, ITERS, TOL); p1 = time.perf_counter() - t0
                t0 = time.perf_counter(); Yf, pf = N.fusionar(C, r["p"]); tf = time.perf_counter() - t0
                t0 = time.perf_counter()
                with np.errstate(all="ignore"):
                    try:
                        nw = N.newton(X, C, A, np.log(pf), Yf, NEWTON_ITERS)
                    except IndexError:  # as in extra_tuberias.py: singular Hessian already at z0
                        nw = dict(conv=False, falla="hessiano singular", iters=0, time=[0.0], Y=Yf, p=pf)
                pN = time.perf_counter() - t0
                ok = np.all(np.isfinite(nw["Y"])) and np.all(np.isfinite(nw["p"])) and nw["p"].sum() > 0
                t0 = time.perf_counter()
                with np.errstate(all="ignore"):
                    cert, eps, term = N.brecha_certificada(X, nw["Y"], nw["p"]) if ok else (np.nan,) * 3
                tc = time.perf_counter() - t0
                rows.append(dict(n=n, datos=fam, semilla=sd, fase1=nombre, L=np.abs(X).max(), m=len(C), t_nucleo=tA,
                                 iters1=r["iters"], conv1=r["conv"], t1=r["time"][-1], pared1=p1, t_fusion=tf, atomos=len(pf),
                                 iters_newton=nw["iters"], conv=nw["conv"], falla=nw["falla"], tN=nw["time"][-1], paredN=pN,
                                 total=tA + p1 + tf + pN, cert=cert, eps=eps, termino=term, t_cert=tc))
                print(f"n={n} {fam} s{sd} {nombre}: {p1:.1f}s+{pN:.1f}s it1={r['iters']} k={len(pf)} "
                      f"newton={'ok' if nw['conv'] else nw['falla']} cert={cert:.1e} [{time.perf_counter() - T0:.0f}s]", flush=True)

campos = list(rows[0])
with open("resultados_escala.csv", "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=campos); w.writeheader(); w.writerows(rows)


def med(R, c):
    return float(np.median([q[c] for q in R]))


def conv(R):  # "Newton converged / runs (of which certified: converged and certified gap <= 1e-6)"
    return f"{sum(q['conv'] for q in R)}/{len(R)} ({sum(q['conv'] and q['cert'] <= 1e-6 for q in R)})"


# ---------------------------------------------------------------- tables
chica, completa = [], []
for n in NS:
    Rn = {f: [q for q in rows if q["n"] == n and q["fase1"] == f] for f, _ in FASE1}
    fw, pd = Rn["Frank-Wolfe"], Rn.get("PDHG con reinicios")
    chica.append([str(n), num(med(fw, "L"), 3), f"{med(fw, 'atomos'):g}", num(med(fw, "total")), conv(fw), num(med(fw, "cert"))]
                 + ([num(med(pd, "total")), conv(pd), num(med(pd, "cert"))] if pd else []))
    for i, fam in enumerate(FAMS):
        for j, (f, _) in enumerate(FASE1):
            R = [q for q in rows if q["n"] == n and q["datos"] == fam and q["fase1"] == f]
            completa.append([str(n) if i == j == 0 else "", fam if j == 0 else "", CORTO[f], num(med(R, "L"), 3),
                             f"{med(R, 'iters1'):g} ({sum(q['conv1'] for q in R)}/{len(R)})", num(med(R, "t_nucleo")),
                             num(med(R, "pared1")), num(med(R, "t1")), f"{med(R, 'atomos'):g}", f"{med(R, 'iters_newton'):g}",
                             conv(R), num(med(R, "paredN")), num(med(R, "total")),
                             num(med(R, "cert"))])
term = max(q["termino"] for q in rows if np.isfinite(q["termino"]))
comun = (f"Datos de $d=1$ ({', '.join(FAMS)}; $n$ nuevo en cada fila, semillas 0 a {len(SEMILLAS) - 1}). Como la "
         f"Tabla~\\ref{{tab:tuberia}}: grilla de {RES} puntos en el rango de los datos, fase 1 hasta brecha de dualidad exacta "
         f"$\\le{num(TOL, 1)[1:-1]}$ o {ITERS} iteraciones, fusión de corridas de vecinos, Newton puro con tope {NEWTON_ITERS} (convergido si "
         "el último paso mide menos de $10^{-8}$). Newton conv.: semillas en que Newton converge, de cuántas, y entre "
         "paréntesis en cuántas además la brecha cert.\\ es $\\le10^{-6}$. Tiempos de pared (\\texttt{time.perf\\_counter}) en segundos, medianas; el total "
         "suma núcleo $A$, fase 1, fusión y Newton, con la instrumentación de cada iteración (brecha dual y $\\ell_X$ en la fase 1, "
         "valores propios del hessiano para Kantorovich en Newton) y sin el certificado. Brecha cert.: mediana de la cota superior "
         "de $\\sup_yD_{\\pi,X}(y)-1$ de \\texttt{brecha\\_certificada} en la salida de Newton (máximo de $D$ en una grilla "
         f"refinada más $B\\varepsilon^2/8$; término $B\\varepsilon^2/8\\le{num(term)[1:-1]}$ en todas las corridas). "
         f"Máquina: {MAQUINA}; una corrida a la vez.")
tex = [tabla(["$n$", "$L$", "Átomos FW", "FW: total (s)", "FW: Newton conv.", "FW: brecha cert."]
             + (["PDHG-r: total (s)", "PDHG-r: Newton conv.", "PDHG-r: brecha cert."] if len(FASE1) > 1 else []), chica,
             "Escalamiento con $n$ de las tuberías Frank--Wolfe (FW) y PDHG con reinicios (PDHG-r) $\\to$ fusión $\\to$ Newton, "
             f"con {', '.join(FAMS)} ({len(FAMS) * len(SEMILLAS)} instancias por fila; versión reducida). $L=\\max_i|x_i|$. Átomos FW: "
             "tras la fusión de la salida de Frank--Wolfe. " + comun,
             "tab:escala", "rrrrrr" + "rrr" * (len(FASE1) > 1)),
       tabla(["$n$", "Datos", "Fase 1", "$L$", "Iter. f1", "Núcleo (s)", "Fase 1 (s)", "Fase 1 pasos (s)", "Átomos",
              "Iter. Newton", "Newton conv.", "Newton (s)", "Total (s)", "Brecha cert."], completa,
             "Escalamiento con $n$, detalle por tipo de datos (Tabla~\\ref{tab:escala}). Iter. f1: mediana de iteraciones de la "
             "fase 1 y cuántas semillas llegan a la tolerancia. Fase 1 pasos: solo los pasos, sin la instrumentación, como en las "
             "demás tablas. Átomos: tras la fusión. Iter. Newton: mediana sobre todas las semillas. " + comun,
             "tab:escala-completa", "rllrrrrrrrrrrr")]
open("tablas_escala.tex", "w").write("\n".join(tex))

# ---------------------------------------------------------------- figure: median total wall time against n
fig, axs = plt.subplots(1, len(FASE1), figsize=(ANCHO, 2.6), sharey=True, squeeze=False); axs = axs[0]
for ax, (f, _) in zip(axs, FASE1):
    for fam in FAMS:
        y = [med([q for q in rows if q["n"] == n and q["datos"] == fam and q["fase1"] == f], "total") for n in NS]
        ax.plot(NS, y, color=DS[fam]["c"], marker=DS[fam]["m"], label=fam)
    ax.set_xscale("log"); ax.set_yscale("log"); ax.set_xlabel("$n$")
    etiqueta(ax, f"({'ab'[f != 'Frank-Wolfe']}) {MET[f]['lab']} $\\to$ fusión $\\to$ Newton")
axs[0].set_ylabel("tiempo total (s), mediana"); axs[0].legend()
guardar(fig, "fig_escala")
print(f"escrito resultados_escala.csv, tablas_escala.tex, figuras/fig_escala.pdf en {time.perf_counter() - T0:.0f}s")
