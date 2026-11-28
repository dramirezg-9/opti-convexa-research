"""Figures of the report (one per question) into figuras/*.pdf, per-iteration data into figuras/datos_*.csv.
Recomputes the trajectories (Newton + Kantorovich, self-concordance curves, weight methods) with the data, sizes and seeds
of benchmark.py; k fijo and atom counts are end-of-run numbers, read from resultados.csv.
Usage: .venv/bin/python -W ignore figuras.py [--solo-graficar]   (the flag re-plots from figuras/datos_*.csv)."""
import csv
import sys
import time
from pathlib import Path

import numpy as np
import matplotlib
matplotlib.use("pdf")
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D
from matplotlib.patches import Patch

import npmle as N

AQUI = Path(__file__).resolve().parent
OUT = AQUI / "figuras"
OUT.mkdir(exist_ok=True)

# ---------------------------------------------------------------- one encoding for every figure
# hue = method (validated with the dataviz validator: the 4 weight methods and the 3 k-fijo methods pass all-pairs CVD),
# marker + line style as the second channel; datasets are always neutral greys with their own marker.
MET = {
    "Frank-Wolfe": dict(c="#257de0", m="o", ls=(0, (5, 1.5, 1, 1.5)), lab="Frank–Wolfe"),
    "PDHG": dict(c="#f47230", m="v", ls="--", lab="PDHG"),
    "PDHG con reinicios": dict(c="#a33f0d", m="^", ls="-", lab="PDHG con reinicios"),
    "EM": dict(c="#008f72", m="s", ls="-", lab="EM"),
    "Newton": dict(c="#6a4ce2", m="D", ls="-", lab="Newton"),
    "PDHG+EM": dict(c="#b07c00", m="P", ls="-", lab="PDHG+EM (heurística)"),
}
DS = {"separados": dict(c="#191919", m="o"), "cercanos": dict(c="#555555", m="s"),
      "continua": dict(c="#808080", m="^"), "esfera": dict(c="#a6a6a6", m="D")}
TINTA, TINTA2, REJ, SOMBRA = "#191919", "#666666", "#e7e7e7", "#ececec"

plt.rcParams.update({
    "font.family": "DejaVu Sans", "mathtext.fontset": "dejavusans", "font.size": 8, "axes.labelsize": 8,
    "xtick.labelsize": 7, "ytick.labelsize": 7, "legend.fontsize": 7, "axes.edgecolor": "#c2c2c2",
    "axes.labelcolor": TINTA, "xtick.color": TINTA2, "ytick.color": TINTA2, "axes.spines.top": False,
    "axes.spines.right": False, "axes.grid": True, "grid.color": REJ, "grid.linewidth": 0.5, "lines.linewidth": 1.3,
    "lines.markersize": 4, "legend.frameon": False, "pdf.fonttype": 42, "savefig.bbox": "tight", "savefig.pad_inches": 0.02,
})
ANCHO = 6.3  # \linewidth of the report (A4, 2.5 cm margins) in inches


def etiqueta(ax, s):
    ax.text(0.0, 1.02, s, transform=ax.transAxes, fontsize=8, color=TINTA, ha="left", va="bottom")


def guardar(fig, nombre):
    fig.savefig(OUT / f"{nombre}.pdf")
    plt.close(fig)
    print("  escrito", OUT / f"{nombre}.pdf", flush=True)


def escribir(nombre, filas):
    with open(OUT / nombre, "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=list(filas[0]))
        w.writeheader(); w.writerows(filas)


def leer(nombre):
    return list(csv.DictReader(open(OUT / nombre)))


def f(x):
    return float(x) if x not in ("", None) else np.nan


# ---------------------------------------------------------------- Q1: Newton + Kantorovich, self-concordance
D1 = ["separados", "cercanos", "continua"]


def calcular_q1():
    filas, curvas = [], []
    for fam in D1:  # benchmark.py: d=1, n=500, 200-point grid, seed 0, Newton from FW (20000 iters, tol 1e-4) + merge
        X, _ = N.generar(fam, 1, 500, 0)
        C = N.candidatos(X, "grilla", 200); A = N.phi(X, C)
        fw = N.frank_wolfe(X, C, A, 20000, 1e-4)
        Yf, pf = N.fusionar(C, fw["p"], N.radio_fusion(X, "grilla", 200))
        nw = N.newton(X, C, A, np.log(pf), Yf, 50)
        S, Y = np.log(pf), Yf.copy()
        for t, q in enumerate(nw["kant"]):  # replay the same pure Newton steps to measure |D^3| at every iterate
            g, Hm = N.grad_hess(X, S, Y)
            kq, step = N.kantorovich(X, S, Y, g, Hm)
            assert np.isclose(kq["h"], q["h"], rtol=1e-8), (fam, t)
            d3 = N.d3_medida(X, S, Y)
            filas.append(dict(datos=fam, iter=t, err=nw["err"][t], h=q["h"], h_med=q["beta"] * d3 * q["eta"],
                              eta=q["eta"], M=q["M"], d3_med=d3, conv=nw["conv"]))
            z = np.c_[S, Y] - step.reshape(len(S), -1)
            S, Y = z[:, 0].copy(), z[:, 1:].copy()
        print(f"  Newton {fam}: k={len(pf)}, h(z0)={nw['kant'][0]['h']:.3g}, pasos={len(nw['kant']) - 1}, "
              f"conv={nw['conv']}, |D3|/M(z0)={filas[-len(nw['kant'])]['d3_med'] / nw['kant'][0]['M']:.2g}", flush=True)
        if fam == "separados":  # the fitted mixture of tab:contra (Newton converged)
            Ym, pm = nw["Y"], nw["p"]
            j = int(np.argmax(pm)); n = len(X)
            tv = np.linspace(X[:, 0].min(), X[:, 0].max(), 4001)
            f2, f3 = N.curvas_sc(X, Ym, pm, j, tv)
            # weights direction v = e_j - p at the same mixture (atom j moved to t): c_i = a_i^T v / a_i^T p
            rest = N.phi(X, np.delete(Ym, j, 0)) @ np.delete(pm, j)
            Pj = N.phi(X, tv[:, None]) * pm[j]
            P = rest[:, None] + Pj
            c = (Pj / pm[j] - P) / P
            rw = np.abs((c ** 3).sum(0)) / (c ** 2).sum(0) ** 1.5
            rp = np.where(f2 > 0, np.abs(f3) / (2 * np.maximum(f2, 1e-300) ** 1.5 * np.sqrt(n)), np.nan)
            curvas += [dict(curva="ajuste", t=a, f2=b, f3=e, r_pos=r1, r_pesos=r2) for a, b, e, r1, r2 in zip(tv, f2, f3, rp, rw)]
            curvas += [dict(curva="atomo", t=y, f2=p, f3=np.nan, r_pos=np.nan, r_pesos=np.nan) for y, p in zip(Ym[:, 0], pm)]
            cambios = np.nonzero(np.diff(np.sign(f2)))[0]
            print(f"  autoconc. ajuste separados: p_j={pm[j]:.3g}, frac f''<0={np.mean(f2 < 0):.3g}, ceros={len(cambios)}, "
                  f"min|f'''| en ceros={np.abs(f3[cambios]).min():.2g}, max cociente pesos={rw.max():.3f}", flush=True)
    # counterexample of Prop. contra: n = 1, x_1 = 0, p = (1/2, 1/2), y_2 = 0, y_1 free
    tv = np.linspace(-6, 6, 2401)
    f2, f3 = N.curvas_sc(np.zeros((1, 1)), np.array([[2.0], [0.0]]), np.array([0.5, 0.5]), 0, tv)
    curvas += [dict(curva="contraejemplo", t=a, f2=b, f3=e, r_pos=np.nan, r_pesos=np.nan) for a, b, e in zip(tv, f2, f3)]
    print(f"  contraejemplo: f''(2) = {N.curvas_sc(np.zeros((1, 1)), np.array([[2.0], [0.0]]), np.array([.5, .5]), 0, np.array([2.0]))[0][0]:.3f}")
    escribir("datos_newton.csv", filas); escribir("datos_autoconc.csv", curvas)


def figura_q1():
    nw, cu = leer("datos_newton.csv"), leer("datos_autoconc.csv")
    fig = plt.figure(figsize=(ANCHO, 5.0))
    gs = fig.add_gridspec(2, 6, hspace=0.6, wspace=1.5, top=0.9, bottom=0.18)
    axa, axb, axc = fig.add_subplot(gs[0, 0:2]), fig.add_subplot(gs[0, 2:4]), fig.add_subplot(gs[0, 4:6])
    axd, axe = fig.add_subplot(gs[1, 0:3]), fig.add_subplot(gs[1, 3:6])

    def sombra(ax, t, neg):  # shade the intervals where f'' < 0
        b = np.diff(np.r_[0, neg.astype(int), 0]); ini, fin = np.nonzero(b == 1)[0], np.nonzero(b == -1)[0] - 1
        for a, z in zip(ini, fin):
            ax.axvspan(t[a], t[z], color=SOMBRA, lw=0, zorder=0)

    for ax, nombre, lab in ((axa, "contraejemplo", "(a) contraejemplo, $n=1$"), (axb, "ajuste", "(b) mezcla ajustada")):
        r = [x for x in cu if x["curva"] == nombre]
        t, f2, f3 = (np.array([f(x[c]) for x in r]) for c in ("t", "f2", "f3"))
        sombra(ax, t, f2 < 0)
        ax.axhline(0, color="#c2c2c2", lw=0.8, zorder=1)
        ax.plot(t, f2, color=TINTA, ls="-")
        ax.plot(t, f3, color=TINTA2, ls="--")
        z = np.nonzero(np.diff(np.sign(f2)))[0]
        ax.plot(t[z], f3[z], ls="none", marker="o", mfc="white", mec=TINTA, ms=4, zorder=3)
        ax.set_xlabel("posición $y_1$" if nombre == "contraejemplo" else "posición del átomo")
        etiqueta(ax, lab)
    axa.plot([2], [f(next(x["f2"] for x in cu if x["curva"] == "contraejemplo" and abs(f(x["t"]) - 2) < 1e-9))],
             ls="none", marker="x", color=TINTA, ms=5, zorder=3)
    for x in (x for x in cu if x["curva"] == "atomo"):
        axb.plot([f(x["t"])], [0], ls="none", marker="|", color=TINTA, ms=9, mew=1.2, zorder=3)
    axa.set_ylabel("derivada de $f=-\\ell_X$")

    r = [x for x in cu if x["curva"] == "ajuste"]
    t, rp, rw, f2 = (np.array([f(x[c]) for x in r]) for c in ("t", "r_pos", "r_pesos", "f2"))
    sombra(axc, t, f2 < 0)
    axc.axhline(1, color=TINTA2, lw=0.8, ls=":")
    axc.plot(t, rp, color=TINTA, ls="-")
    axc.plot(t, rw, color=TINTA2, ls="-.")
    axc.set_yscale("log"); axc.set_ylim(1e-3, 1e3)
    axc.set_xlabel("posición del átomo")
    axc.set_ylabel("$|g'''|\\,/\\,(2\\,g''^{3/2})$")
    axc.text(t[-1], rw[-1] / 2, "pesos", fontsize=7, color=TINTA2, ha="right", va="top")  # direct labels
    axc.text(1.0, 150, "posiciones", fontsize=7, color=TINTA, ha="left", va="center")
    etiqueta(axc, "(c) cociente")
    fig.legend([Line2D([], [], color=TINTA), Line2D([], [], color=TINTA2, ls="--"),
                Line2D([], [], ls="none", marker="o", mfc="white", mec=TINTA, ms=4), Patch(color=SOMBRA),
                Line2D([], [], ls="none", marker="|", color=TINTA, ms=8, mew=1.2), Line2D([], [], ls="none", marker="x", color=TINTA, ms=5)],
               ["$f''$", "$f'''$", "$f''=0$", "$f''<0$", "átomos", "$y_1=2$"], loc="lower center", bbox_to_anchor=(0.5, 0.955),
               ncol=6, handlelength=1.8, columnspacing=1.4)

    for fam in D1:
        r = [x for x in nw if x["datos"] == fam]
        it, err, h, hm = (np.array([f(x[c]) for x in r]) for c in ("iter", "err", "h", "h_med"))
        st = dict(color=DS[fam]["c"], marker=DS[fam]["m"], ms=4)
        k = err > 0
        axd.plot(it[k], err[k], **st)
        p = np.nonzero(h <= 0.5)[0]
        if len(p):
            axd.plot(it[p[0]], err[p[0]], ls="none", marker="o", ms=9, mfc="none", mec=TINTA, mew=1.0)
        axe.plot(it, h, **st)
        axe.plot(it, hm, color=DS[fam]["c"], marker=DS[fam]["m"], ms=3, ls=":", mfc="white", lw=1.0)
    axd.set_yscale("log"); axe.set_yscale("log")
    axd.axhline(1e-8, color=TINTA2, lw=0.8, ls=":")
    axd.set_xlabel("iteración de Newton $t$"); axd.set_ylabel("$\\|z_t-z_{\\mathrm{final}}\\|_2$")
    axe.axhline(0.5, color=TINTA, lw=1.0)
    axe.text(0.5, 0.5, "$h=1/2$", transform=axe.get_yaxis_transform(), ha="center", va="bottom",
             fontsize=7, color=TINTA)
    axe.set_xlabel("iteración de Newton $t$"); axe.set_ylabel("$h_t=\\beta_t M_t\\eta_t$")
    fig.legend([Line2D([], [], color=DS[k]["c"], marker=DS[k]["m"], ms=4) for k in D1]
               + [Line2D([], [], ls="none", marker="o", ms=9, mfc="none", mec=TINTA), Line2D([], [], color=TINTA, lw=1.3),
                  Line2D([], [], color=TINTA, ls=":", lw=1.0, marker="o", ms=3, mfc="white")],
               D1 + ["primera $t$ con $h_t\\leq1/2$", "$h_t$ con la $M$ de la Prop.", "$h_t$ con $|D^3\\tilde\\ell|$ medida en $z_t$"],
               loc="upper center", bbox_to_anchor=(0.5, 0.085), ncol=3, columnspacing=1.4)
    xmax = max(f(x["iter"]) for x in nw)
    for ax in (axd, axe):
        ax.set_xlim(-0.5, xmax + 0.5); ax.xaxis.set_major_locator(matplotlib.ticker.MaxNLocator(integer=True))
    etiqueta(axd, "(d) error de Newton, $d=1$")
    etiqueta(axe, "(e) test de Kantorovich")
    guardar(fig, "fig_autoconc")


# ---------------------------------------------------------------- Q2: weight methods, exact duality gap, margin
PDHG_DATOS = [(1, "separados", 500, 200), (1, "cercanos", 500, 200), (1, "continua", 500, 200), (2, "separados", 400, 25),
              (2, "esfera", 400, 25), (3, "separados", 300, 10)]  # = benchmark.py
SEMILLAS, ITERS2, TOL2 = range(5), 20000, 1e-7
PESOS = [("EM", N.em_pesos), ("Frank-Wolfe", N.frank_wolfe), ("PDHG", N.pdhg), ("PDHG con reinicios", N.pdhg_reinicios)]
IDX = np.unique(np.r_[np.geomspace(1, ITERS2 + 1, 300).astype(int) - 1, ITERS2])


def _q2_semilla(arg):
    """All four weight methods on one (dataset, seed); runs in a worker process."""
    (d, fam, n, res), sd = arg
    X, _ = N.generar(fam, d, n, sd); C = N.candidatos(X, "grilla", res); A = N.phi(X, C)
    ref = N.referencia(A)
    filas, log = [dict(d=d, datos=fam, semilla=sd, metodo="margen", iter=-1, dgap=ref["margen"], dgap_min="", tiempo=np.nan,
                        ident="", bajo_margen="")], []
    for m, fn in PESOS:
        r = fn(X, C, A, ITERS2, TOL2)
        g = np.r_[r["dgap"], np.full(ITERS2 + 1 - len(r["dgap"]), r["dgap"][-1])]  # after the stop: hold the last value
        gmin = np.minimum.accumulate(g)  # best certificate so far: what the stopping rule sees (FW and PDHG gaps oscillate)
        tt = np.r_[r["time"], np.full(ITERS2 + 1 - len(r["time"]), np.nan)]
        ident = N.identificacion(r, ref["S"])
        bajo = np.nonzero(r["dgap"] <= ref["margen"])[0]
        bajo = int(bajo[0]) if len(bajo) else ""
        filas += [dict(d=d, datos=fam, semilla=sd, metodo=m, iter=i, dgap=g[i], dgap_min=gmin[i], tiempo=tt[i],
                       ident="" if ident is None else ident, bajo_margen=bajo) for i in IDX]
        lv = [N.iter_a(r, l) for l in (1e-3, 1e-4, 1e-5, 1e-7)]
        log.append(f"  pesos d={d} {fam} s={sd} {m}: iters={r['iters']}, niveles={[None if x is None else x[0] for x in lv]}, "
                   f"soporte={ident}, brecha<=margen desde {bajo}, seg/iter={r['time'][-1] / max(r['iters'], 1):.2e}")
    return filas, log


def calcular_q2():
    from concurrent.futures import ProcessPoolExecutor
    filas = []
    with ProcessPoolExecutor(6) as ex:  # timings are not plotted, so parallel runs are fine
        for fs, log in ex.map(_q2_semilla, [(D, sd) for D in PDHG_DATOS for sd in SEMILLAS]):
            filas += fs; print("\n".join(log), flush=True)
    escribir("datos_pesos.csv", filas)


def figura_q2():
    rows = leer("datos_pesos.csv")
    fig, axs = plt.subplots(2, 3, figsize=(ANCHO, 4.0), sharex=True, sharey=True)
    for ax, (d, fam, n, res) in zip(axs.flat, PDHG_DATOS):
        R = [x for x in rows if int(x["d"]) == d and x["datos"] == fam]
        mg = np.array([f(x["dgap"]) for x in R if x["metodo"] == "margen"])
        ax.axhspan(mg.min(), mg.max(), color="#d9d9d9", lw=0, zorder=0)
        ax.axhline(np.median(mg), color=TINTA2, lw=0.8, ls="-", zorder=1)
        for m, _ in PESOS:
            Rm = [x for x in R if x["metodo"] == m]
            it = np.array(sorted({int(x["iter"]) for x in Rm}))
            G = np.array([[f(x["dgap_min"]) for x in Rm if int(x["semilla"]) == s] for s in SEMILLAS])
            st = MET[m]; k = it >= 1
            ax.fill_between(it[k], G.min(0)[k], G.max(0)[k], color=st["c"], alpha=0.18, lw=0)
            ax.plot(it[k], np.median(G, 0)[k], color=st["c"], ls=st["ls"], marker=st["m"], ms=3.5,
                    markevery=np.unique(np.geomspace(1, k.sum() - 1, 9).astype(int)), lw=1.2)
            idn = sorted({(int(x["semilla"]), int(x["ident"])) for x in Rm if x["ident"] != ""})
            y0 = {"EM": 4.5, "Frank-Wolfe": 6.5, "PDHG": 9.4, "PDHG con reinicios": 13.5}[m]  # one row of ticks per method
            ax.plot([i for _, i in idn], [y0] * len(idn), ls="none", marker="|", ms=5, mew=1.2, color=st["c"], clip_on=False)
        ax.axhline(TOL2, color=TINTA, lw=0.6, ls=":")
        ax.set_xscale("log"); ax.set_yscale("log")
        ax.set_ylim(1e-8, 20); ax.set_xlim(1, ITERS2)
        ax.set_yticks([1e-8, 1e-6, 1e-4, 1e-2, 1])
        etiqueta(ax, f"$d={d}$, {fam}")
    for ax in axs[1]:
        ax.set_xlabel("iteración")
    for ax in axs[:, 0]:
        ax.set_ylabel("brecha de dualidad exacta")
    hs = [Line2D([], [], color=MET[m]["c"], ls=MET[m]["ls"], marker=MET[m]["m"], ms=3.5) for m, _ in PESOS]
    hs += [(Patch(color="#d9d9d9"), Line2D([], [], color=TINTA2, lw=0.8, ls="-")), Line2D([], [], color=TINTA, lw=0.6, ls=":"),
           Line2D([], [], ls="none", marker="|", ms=6, mew=1.2, color=TINTA2)]
    fig.legend(hs, [MET[m]["lab"] + (" (pesos)" if m == "EM" else "") for m, _ in PESOS]
               + ["margen de complementariedad\nestricta (referencia)", "parada $10^{-7}$", "soporte identificado\n(una marca por semilla)"],
               loc="lower center", bbox_to_anchor=(0.5, 0.875), ncol=4, columnspacing=1.0, handlelength=2.2)
    fig.subplots_adjust(hspace=0.32, wspace=0.12, top=0.85)
    guardar(fig, "fig_pesos")


# ---------------------------------------------------------------- Q3: k fixed, from resultados.csv
CORTO = {"EM": "EM", "Newton": "Newton", "PDHG+EM (heurística propia)": "PDHG+EM"}
PISO, TECHO = 1e-12, 1e4


def figura_q3():
    rows = [x for x in csv.DictReader(open(AQUI / "resultados.csv")) if x["experimento"] == "k_fijo" and x["d"] == "1"]
    fig = plt.figure(figsize=(ANCHO, 4.2))
    gs = fig.add_gridspec(2, 2, hspace=0.42, wspace=0.42, top=0.91)
    axs = [fig.add_subplot(gs[i // 2, i % 2]) for i in range(4)]
    rng = np.random.default_rng(0)  # jitter only
    certs = {}
    for ax, fam, lab in zip(axs, D1, "abc"):
        R = [x for x in rows if x["datos"] == fam]
        ks = sorted({int(x["k"]) for x in R}); kstar = max(ks) // 2
        for i, k in enumerate(ks):
            if i % 2:
                ax.axvspan(i - 0.5, i + 0.5, color="#f5f5f5", lw=0, zorder=0)
            best = np.nanmax([f(x["ell"]) for x in R if int(x["k"]) == k])
            for o, (mc, m) in enumerate(CORTO.items()):
                e = np.array([f(x["ell"]) for x in R if int(x["k"]) == k and x["metodo"] == mc])
                ax.text(i + (o - 1) * 0.27, TECHO * 8, str(int(np.sum(np.isfinite(e) & (e >= best - 1e-6)))), ha="center",
                        va="center", fontsize=6, color=TINTA2)  # restarts within 1e-6 of the best ell for this k (tab:kfijo)
                loss = f(R[0]["ell_npmle"]) - e
                y = np.where(~np.isfinite(loss), TECHO, np.clip(loss, PISO, None))
                xx = i + (o - 1) * 0.27 + rng.uniform(-0.07, 0.07, len(y))
                st = MET[m]
                ax.plot(xx, y, ls="none", marker=st["m"], ms=4, mfc=st["c"], mec="white", mew=0.3, alpha=0.85, color=st["c"])
            b = max((x for x in R if int(x["k"]) == k and x["metodo"] == "EM"), key=lambda x: f(x["ell"]))
            certs.setdefault(fam, []).append((i, f(b["cert"])))  # refined fine gap of the best EM restart for this k
        ax.set_yscale("log"); ax.set_ylim(PISO / 4, TECHO * 30)
        ax.axhline(PISO, color="#c2c2c2", lw=0.6); ax.axhline(TECHO, color="#c2c2c2", lw=0.6)
        ax.set_xticks(range(len(ks)))
        ax.set_xticklabels([f"{k}" + ("=$k^*$" if k == kstar else "") for k in ks])
        ax.set_xlim(-0.5, len(ks) - 0.5)
        ax.set_yticks([1e-12, 1e-9, 1e-6, 1e-3, 1, 1e4])
        ax.set_yticklabels(["$\\leq10^{-12}$", "$10^{-9}$", "$10^{-6}$", "$10^{-3}$", "$1$", "diverge"])
        ax.grid(axis="x", visible=False)
        ax.set_xlabel("$k$")
        etiqueta(ax, f"({lab}) {fam}, $d=1$")
    axs[0].set_ylabel("$\\ell_{\\mathrm{NPMLE}}-\\ell$ (20 reinicios)")
    axs[2].set_ylabel("$\\ell_{\\mathrm{NPMLE}}-\\ell$ (20 reinicios)")
    ax = axs[3]
    for fam in D1:
        i, c = np.array(certs[fam]).T
        y = np.clip(c, 1e-9, None)
        ax.plot(i, y, color=DS[fam]["c"], marker=DS[fam]["m"], label=fam)
        neg = c <= 0  # passes the refined fine-grid test (a lower bound on sup D - 1, not a proof of optimality)
        ax.plot(i[neg], y[neg], ls="none", marker=DS[fam]["m"], mfc="white", mec=DS[fam]["c"], ms=4)
    ax.set_yscale("log"); ax.set_ylim(3e-10, 1e2)
    ax.set_yticks([1e-9, 1e-6, 1e-3, 1]); ax.set_yticklabels(["$\\leq10^{-9}$", "$10^{-6}$", "$10^{-3}$", "$1$"])
    ax.set_xticks(range(4)); ax.set_xticklabels(["$k^*-1$", "$k^*$", "$k^*+1$", "$2k^*$"]); ax.set_xlim(-0.3, 3.3)
    ax.set_xlabel("$k$"); ax.set_ylabel("brecha fina refinada ($\\max D_{\\pi,X}-1$)")
    ax.legend(loc="upper right", borderaxespad=0.2)
    etiqueta(ax, "(d) brecha fina refinada, mejor reinicio de EM")
    hs = [Line2D([], [], ls="none", marker=MET[m]["m"], mfc=MET[m]["c"], mec="white", color=MET[m]["c"], ms=5) for m in CORTO.values()]
    fig.legend(hs, [MET[m]["lab"] for m in CORTO.values()], loc="lower center", bbox_to_anchor=(0.5, 0.95), ncol=3)
    guardar(fig, "fig_kfijo")


# ---------------------------------------------------------------- Q4: atoms against n, from resultados.csv
def figura_q4():
    rows = [x for x in csv.DictReader(open(AQUI / "resultados.csv")) if x["experimento"] == "atomos"]
    fig, axs = plt.subplots(1, 3, figsize=(ANCHO, 2.7))
    for ax, d in zip(axs, (1, 2, 3)):
        r1, r2 = N.RESOLS[d]
        fams = N.FAMILIAS[:3] if d == 1 else N.FAMILIAS
        for o, fam in enumerate(fams):
            R = [x for x in rows if int(x["d"]) == d and x["datos"] == fam]
            n = np.array([f(x["n"]) for x in R]) * 1.06 ** (o - (len(fams) - 1) / 2)  # small x offset per dataset
            a1, a2 = (np.array([f(x[f"atomos_{r}"]) for x in R]) for r in (r1, r2))
            st = DS[fam]
            ax.vlines(n, np.minimum(a1, a2), np.maximum(a1, a2), color=st["c"], lw=0.8)
            ax.plot(n, a1, color=st["c"], marker=st["m"], ls="-", lw=0.9, ms=4)
            ax.plot(n, a2, ls="none", marker=st["m"], mfc="white", mec=st["c"], ms=4)
            if d == 1:
                ax.plot(n, 32 * np.array([f(x["L2"]) for x in R]), color=st["c"], ls="--", lw=0.9)
        ns = np.array(N.NS[d], float)
        if d > 1:
            ax.plot(ns, np.log(ns) ** d, color=TINTA, ls=":", lw=1.0)
            ax.text(ns[-1], np.log(ns[-1]) ** d * 1.15, "$(\\log n)^d$", ha="right", va="bottom", fontsize=7, color=TINTA)
        else:
            ax.text(2000, 32 * 44 * 1.25, "$32L^2$", ha="right", va="bottom", fontsize=7, color=TINTA)
        ax.set_xscale("log"); ax.set_yscale("log")
        ax.set_ylim(0.8, 3000 if d == 1 else 400)
        ax.set_xlabel("$n$")
        ax.yaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: f"{v:g}"))
        ax.xaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: f"{v:g}"))
        ax.set_xticks(N.NS[d]); ax.xaxis.set_minor_formatter(matplotlib.ticker.NullFormatter())
        ax.tick_params(axis="x", labelsize=6.5)
        etiqueta(ax, f"({'abc'[d - 1]}) $d={d}$, grillas {r1}/{r2}")
    axs[0].set_ylabel("número de átomos")
    hs = [Line2D([], [], color=DS[k]["c"], marker=DS[k]["m"], ms=4) for k in N.FAMILIAS]
    hs += [Line2D([], [], ls="none", marker="o", color=TINTA, ms=4), Line2D([], [], ls="none", marker="o", mfc="white", mec=TINTA, ms=4)]
    fig.legend(hs, N.FAMILIAS + ["grilla gruesa (relleno)", "grilla fina (hueco)"], loc="lower center",
               bbox_to_anchor=(0.5, 1.0), ncol=6, columnspacing=1.0, handlelength=1.6)
    fig.subplots_adjust(wspace=0.3)
    guardar(fig, "fig_atomos")


if __name__ == "__main__":
    t0 = time.time()
    if "--solo-graficar" not in sys.argv:
        print("Pregunta 1: Newton, Kantorovich y autoconcordancia", flush=True); calcular_q1()
        print("Pregunta 2: métodos de pesos (6 conjuntos x 5 semillas x 4 métodos)", flush=True); calcular_q2()
    print("Figuras", flush=True)
    figura_q1(); figura_q2(); figura_q3(); figura_q4()
    print(f"listo en {time.time() - t0:.0f} s")
