"""Dashboard: streamlit run app.py"""
import numpy as np
import plotly.graph_objects as go
from plotly.subplots import make_subplots
import streamlit as st
import npmle as N

TOL = 1e-7
CONTRA = (np.array([[0.0]]), np.array([[2.0], [0.0]]), np.array([0.5, 0.5]))  # x = 0, y = (2, 0), p = (1/2, 1/2)


@st.cache_data(show_spinner="Calculando todos los métodos...")
def ejecutar(d, fam, n, seed, modo, res, iters):
    X, verdad = N.generar(fam, d, n, seed)
    C = N.candidatos(X, modo, res)
    return X, C, verdad, N.correr_todos(X, C, N.radio_fusion(X, modo, res), iters, TOL)


def _malla(X, k):
    ejes = [np.linspace(a - 0.5, b + 0.5, k) for a, b in zip(X.min(0), X.max(0))]
    return ejes


def _talla(p):
    return 6 + 40 * np.sqrt(p / p.max())


def fig_d1(X, Y, p, verdad, discreta):
    f = make_subplots(rows=2, cols=1, shared_xaxes=True, row_heights=[0.6, 0.4], vertical_spacing=0.06,
                      specs=[[{"secondary_y": True}], [{}]])
    f.add_histogram(x=X[:, 0], histnorm="probability density", nbinsx=60, name="datos", marker_color="#bbb", row=1, col=1)
    for (yy, pp, nom, c) in [(Y[:, 0], p, "átomos", "#d62728")] + ([(verdad[0][:, 0], verdad[1], "átomos verdaderos", "#1f77b4")] if discreta else []):
        xs = np.repeat(yy, 3); ys = np.c_[np.zeros_like(pp), pp, np.full_like(pp, np.nan)].ravel()
        f.add_scatter(x=xs, y=ys, mode="lines", name=nom, line_color=c, row=1, col=1, secondary_y=True)
        f.add_scatter(x=yy, y=pp, mode="markers", marker_color=c, showlegend=False, row=1, col=1, secondary_y=True)
    g = np.linspace(X.min() - 0.5, X.max() + 0.5, 600)
    f.add_scatter(x=g, y=N.D_en(X, Y, p, g[:, None]), name="D(y)", line_color="black", row=2, col=1)
    f.add_hline(y=1, line_dash="dash", line_color="gray", row=2, col=1)
    f.update_yaxes(title_text="densidad", row=1, col=1, secondary_y=False)
    f.update_yaxes(title_text="peso", row=1, col=1, secondary_y=True)
    f.update_yaxes(title_text="D(y)", row=2, col=1)
    f.update_xaxes(title_text="y", row=2, col=1)
    return f.update_layout(height=600, margin=dict(t=30))


def fig_d2(X, Y, p, vista):
    ex, ey = _malla(X, 80)
    G = np.stack(np.meshgrid(ex, ey, indexing="xy"), -1).reshape(-1, 2)
    Z = N.D_en(X, Y, p, G) if vista == "D(y)" else N.phi(G, Y) @ p
    f = go.Figure(go.Heatmap(x=ex, y=ey, z=Z.reshape(len(ey), len(ex)), colorscale="Viridis",
                             colorbar_title="D(y)" if vista == "D(y)" else "densidad"))
    if vista == "D(y)":
        f.add_contour(x=ex, y=ey, z=Z.reshape(len(ey), len(ex)), contours=dict(start=1, end=1, coloring="none"),
                      line_color="white", showscale=False, name="D = 1")
    f.add_scatter(x=X[:, 0], y=X[:, 1], mode="markers", marker=dict(size=3, color="white", opacity=0.5), name="datos")
    f.add_scatter(x=Y[:, 0], y=Y[:, 1], mode="markers", marker=dict(size=_talla(p), color="#d62728", line_color="black"),
                  name="átomos", text=[f"{q:.3g}" for q in p])
    return f.update_layout(height=600, yaxis_scaleanchor="x", margin=dict(t=30))


def fig_d3(X, Y, p):
    f = go.Figure(go.Scatter3d(x=X[:, 0], y=X[:, 1], z=X[:, 2], mode="markers", marker=dict(size=2, color="gray", opacity=0.4), name="datos"))
    f.add_scatter3d(x=Y[:, 0], y=Y[:, 1], z=Y[:, 2], mode="markers", marker=dict(size=_talla(p) / 2, color="#d62728"),
                    name="átomos", text=[f"{q:.3g}" for q in p])
    z0 = Y[np.argmax(p), 2]
    ex, ey = _malla(X[:, :2], 60)
    G = np.stack(np.meshgrid(ex, ey, indexing="xy"), -1).reshape(-1, 2)
    Z = N.D_en(X, Y, p, np.c_[G, np.full(len(G), z0)]).reshape(len(ey), len(ex))
    s = go.Figure(go.Heatmap(x=ex, y=ey, z=Z, colorscale="Viridis", colorbar_title="D(y)"))
    s.add_contour(x=ex, y=ey, z=Z, contours=dict(start=1, end=1, coloring="none"), line_color="white", showscale=False)
    s.update_layout(title=f"Corte de D(y) en z = {z0:.2f} (átomo de mayor peso)", height=450, yaxis_scaleanchor="x")
    return f.update_layout(height=550, margin=dict(t=30)), s


def fig_conv(out, marca=None):
    f = make_subplots(rows=1, cols=2, subplot_titles=("Brecha: dual exacta (métodos de pesos) o máx D − 1 en C (k fijo); "
                                                      "≤ 0 se dibuja en 1e-16", "ℓ_X"))
    for m, r in out.items():
        g = r.get("dgap", r["gap"]); it = np.arange(len(g))
        f.add_scatter(x=it, y=np.maximum(g, 1e-16), name=m, legendgroup=m, row=1, col=1)
        f.add_scatter(x=it, y=r["ell"], name=m, legendgroup=m, showlegend=False, row=1, col=2)
    if marca is not None:
        f.add_vline(x=marca, line_dash="dot", line_color="gray")
    f.update_yaxes(type="log", row=1, col=1)
    f.update_xaxes(title_text="iteración")
    return f.update_layout(height=400, margin=dict(t=40))


def tabla(X, out, verdad):
    filas = []
    for m, r in out.items():
        mt = N.metricas(X, r, verdad)
        niv = {f"iter./s a brecha {l:g}": ("no llega" if (q := N.iter_a(r, l)) is None else f"{q[0]} / {q[1]:.3f}") if "dgap" in r
               else "—" for l in (1e-3, 1e-5, 1e-7)}
        filas.append({"método": m, "iter.": mt["iters"], "tiempo (s)": mt["tiempo"], "ℓ_X": mt["ell"], "brecha dual": mt["dgap"],
                      "brecha en C": mt["gap"], "brecha fina": mt["gap_fino"], "átomos": mt["atomos"],
                      "W1" if X.shape[1] == 1 else "sliced-W1 (estim.)": mt["w1"], **niv,
                      "estado": r.get("falla") or ("convergió" if r["conv"] else "tope de iteraciones")})
    return filas


def fig_sc(X, Y, p, j, tv):
    f2, f3 = N.curvas_sc(X, Y, p, j, tv)
    f = go.Figure()
    neg = np.where(f2 < 0, max(f2.max(), f3.max()), np.nan)
    f.add_scatter(x=tv, y=neg, fill="tozeroy", mode="none", fillcolor="rgba(214,39,40,0.15)", name="f'' < 0")
    f.add_scatter(x=tv, y=np.where(f2 < 0, min(f2.min(), f3.min()), np.nan), fill="tozeroy", mode="none",
                  fillcolor="rgba(214,39,40,0.15)", showlegend=False)
    f.add_scatter(x=tv, y=f2, name="f''", line_color="black")
    f.add_scatter(x=tv, y=f3, name="f'''", line_color="#1f77b4", line_dash="dash")
    z = np.nonzero(np.diff(np.sign(f2)))[0]
    f.add_scatter(x=tv[z], y=f3[z], mode="markers", marker=dict(size=9, color="#1f77b4"), name="f''' en los ceros de f''")
    f.add_vline(x=Y[j, 0], line_dash="dot", line_color="gray")
    f.add_hline(y=0, line_color="gray")
    f.update_xaxes(title_text=f"primera coordenada del átomo {j}")
    return f.update_layout(height=450, margin=dict(t=30))


def fig_newton(r):
    err = r["err"]; h = np.array([q["h"] for q in r["kant"]]); it = np.arange(len(err))
    f = go.Figure()
    f.add_scatter(x=it, y=np.maximum(err, 1e-17), name="‖z_t − z_final‖ (0 se dibuja en 1e-17)", mode="lines+markers")
    f.add_scatter(x=it, y=h, name="h = β M η", mode="lines+markers")
    f.add_hline(y=0.5, line_dash="dash", line_color="gray", annotation_text="h = 1/2")
    pasa = np.nonzero(h <= 0.5)[0]
    if len(pasa):
        f.add_vline(x=pasa[0], line_color="green", annotation_text=f"primer h ≤ 1/2 (iter. {pasa[0]})")
    f.update_yaxes(type="log"); f.update_xaxes(title_text="iteración de Newton")
    return f.update_layout(height=450, margin=dict(t=30))


def mostrar_ajuste(X, Y, p, verdad, d, fam, clave):
    q = p >= min(N.ATOM_TOL, p.max())  # keep at least the heaviest atom (e.g. uniform start of PDHG/EM)
    if d == 1:
        st.plotly_chart(fig_d1(X, Y, p, verdad, fam in ("separados", "cercanos")), width="stretch", key=clave + "1")
    elif d == 2:
        vista = st.radio("Mapa", ["D(y)", "densidad ajustada"], horizontal=True, key=clave + "v")
        st.plotly_chart(fig_d2(X, Y[q], p[q], vista), width="stretch", key=clave + "2")
    else:
        f, s = fig_d3(X, Y[q], p[q])
        st.plotly_chart(f, width="stretch", key=clave + "3"); st.plotly_chart(s, width="stretch", key=clave + "c")


@st.cache_data(show_spinner="Reinicios con k fijo...")
def estudio(d, fam, n, seed, modo, res, iters, restarts=20):
    X, C, verdad, out = ejecutar(d, fam, n, seed, modo, res, iters)
    kstar = len(out["Newton (FW+fusión)"]["p"])
    ref = N.ell_npmle(out)
    filas = N.estudio_k(X, verdad, N.ks_alrededor(kstar), ref[0], restarts)
    return kstar, ref, filas


def fig_reinicios(filas, k, ell_ref):
    f = go.Figure()
    for m in N.METODOS_K:
        F = [x for x in filas if x["k"] == k and x["metodo"] == m]
        f.add_scatter(x=[x["ell"] for x in F], y=[m] * len(F), mode="markers", name=m, marker=dict(size=10, opacity=0.6),
                      text=[f"semilla {x['semilla']}" for x in F])
    f.add_vline(x=ell_ref, line_dash="dash", line_color="black", annotation_text="ℓ NPMLE")
    f.update_xaxes(title_text="ℓ_X final (corridas divergidas no se dibujan)")
    return f.update_layout(height=320, showlegend=False, margin=dict(t=30))


@st.cache_data(show_spinner="Barrido en n...")
def barrido(d, fam, seed):
    return N.barrido_atomos(d, fam, seed, N.RESOLS[d])


def fig_atomos(filas, d):
    ns = np.array([f["n"] for f in filas], float)
    f = go.Figure()
    for res in N.RESOLS[d]:
        f.add_scatter(x=ns, y=[x[f"atomos_{res}"] for x in filas], mode="lines+markers", name=f"átomos (grilla {res}/eje)")
    a0 = filas[0][f"atomos_{N.RESOLS[d][0]}"]
    ref = {"n": ns, "(log n)^d (conjetura)": np.log(ns) ** d, "(log n / log log n)^d (cubo)": (np.log(ns) / np.log(np.log(ns))) ** d}
    if d == 1:
        ref |= {"L² (Polyanskiy–Wu)": np.array([x["L2"] for x in filas]), "log n": np.log(ns)}
    for nom, v in ref.items():
        f.add_scatter(x=ns, y=a0 * v / v[0], mode="lines", line_dash="dot", name=nom + ", normalizada")
    f.update_xaxes(type="log", title_text="n"); f.update_yaxes(type="log", title_text="átomos")
    return f.update_layout(height=450, margin=dict(t=30))


def tabla_atomos(filas, d):
    r0 = N.RESOLS[d][0]
    return [{"n": x["n"], **{f"átomos ({res})": x[f"atomos_{res}"] for res in N.RESOLS[d]},
             **{f"brecha FW ({res})": x[f"brecha_{res}"] for res in N.RESOLS[d]}, "L²": x["L2"], "(log n)^d": x["logn_d"],
             "átomos/L²": x[f"atomos_{r0}"] / x["L2"], "átomos/(log n)^d": x[f"atomos_{r0}"] / x["logn_d"]} for x in filas]


def main():
    st.set_page_config(page_title="NPMLE", layout="wide")
    st.title("NPMLE de mezclas gaussianas de localización")
    sb = st.sidebar
    d = sb.radio("Dimensión d", [1, 2, 3], horizontal=True)
    fam = sb.selectbox("Familia de datos", N.FAMILIAS if d > 1 else N.FAMILIAS[:3])
    n = sb.slider("n", 50, 1000, 300, 50)
    seed = sb.number_input("Semilla", 0, 10_000, 0)
    modo = sb.radio("Átomos candidatos", ["grilla", "datos"], format_func=lambda s: {"grilla": "grilla", "datos": "los datos"}[s])
    res = sb.slider("Puntos de la grilla por eje", 5, 400, {1: 200, 2: 25, 3: 10}[d]) if modo == "grilla" else 0
    metodo = sb.selectbox("Método", N.METODOS)
    iters = sb.number_input("Iteraciones (tope)", 10, 100_000, 3000, 500)
    sb.caption(f"Parada: brecha de dualidad exacta ≤ {TOL:g} (métodos de pesos), brecha en C ≤ {TOL:g} (EM k fijo). Newton: a lo más 50 iteraciones, desde Frank–Wolfe + fusión"
               + ("" if d == 1 else " (fusión en d ≥ 2: agrupamiento por distancia, heurístico)") + ".")

    X, C, verdad, out = ejecutar(d, fam, n, int(seed), modo, res, int(iters))
    r = out[metodo]
    tab1, tab2, tab3, tab4 = st.tabs(["Ajuste", "Autoconcordancia", "k fijo", "Átomos vs cotas"])
    with tab1:
        ks = sorted(r["snaps"])
        t = st.select_slider("Iteración", ks, value=ks[-1])
        Y, p = r["snaps"][t]
        c = st.columns(6)
        q = p > N.ATOM_TOL
        c[0].metric("iteración", t)
        c[1].metric("ℓ_X", f"{r['ell'][t]:.6f}")
        c[2].metric("brecha dual" if "dgap" in r else "brecha en C", f"{r['dgap' if 'dgap' in r else 'gap'][t]:.2e}")
        c[3].metric(f"átomos (peso > {N.ATOM_TOL:g})", int(q.sum()))
        c[4].metric("W1" if d == 1 else "sliced-W1 (estim.)", f"{N.w1(Y, p, *verdad):.3f}")
        c[5].metric("tiempo (s)", f"{r['time'][t]:.3f}")
        mostrar_ajuste(X, Y, p, verdad, d, fam, "aj")
        st.plotly_chart(fig_conv({metodo: r}, t), width="stretch")
        st.subheader("Todos los métodos en estos datos")
        st.dataframe(tabla(X, out, verdad), width="stretch")
        st.caption("Brecha dual: brecha de dualidad exacta (con el ν de PDHG; con ν = 1/(n Aw), o sea log máx D, en FW y EM). "
                   "Brecha en C: máx de D − 1 sobre los átomos candidatos. Brecha fina: máx sobre una grilla fina de la caja de los datos.")
        st.plotly_chart(fig_conv(out), width="stretch")
    with tab2:
        st.subheader("f'' y f''' de −ℓ_X en la posición de un átomo")
        if st.checkbox("Contraejemplo del informe (x = 0, p = (1/2, 1/2), y₂ = 0)"):
            Xs, Ys, ps = CONTRA; j = 0
            tv = np.linspace(-6, 6, 2001)
        else:
            Xs, (Ys, ps) = X, r["snaps"][ks[-1]]
            keep = ps > N.ATOM_TOL; Ys, ps = Ys[keep], ps[keep]
            j = st.selectbox("Átomo (mezcla final del método elegido)", range(len(ps)),
                             format_func=lambda i: f"{i}: y = {np.round(Ys[i], 2)}, p = {ps[i]:.3f}")
            tv = np.linspace(X[:, 0].min() - 1, X[:, 0].max() + 1, 2001)
        if len(ps) < 2:
            st.info("Hace falta una mezcla con al menos dos átomos.")
        else:
            st.plotly_chart(fig_sc(Xs, Ys, ps, j, tv), width="stretch")
            st.caption("Se mueve la primera coordenada del átomo, con lo demás fijo. Zona sombreada: f'' < 0.")
        st.subheader("Newton en (s, y) y el test de Kantorovich")
        nw = out["Newton (FW+fusión)"]
        st.plotly_chart(fig_newton(nw), width="stretch")
        st.caption(f"Estado: {nw['falla'] or ('convergió' if nw['conv'] else 'no convergió')}. "
                   "z_final es el último iterado; el error solo tiene sentido si Newton convergió.")
        st.dataframe([{"iter.": i, **{k: v for k, v in qd.items()}} for i, qd in enumerate(nw["kant"])], width="stretch")
    with tab3:
        st.caption("k* = átomos del NPMLE (Frank–Wolfe + fusión). 20 reinicios desde k datos al azar (semillas 0–19), "
                   "a lo más 2000 iteraciones (Newton: 100). PDHG+EM es una heurística nuestra: 10 pasos de PDHG en los pesos "
                   "y luego la actualización de posiciones de EM. Certificado: máximo de D − 1 sobre la grilla fina, refinado por ascenso local; es una cota inferior de sup D − 1, no un certificado riguroso (si es > 0, no es el NPMLE).")
        if st.button("Calcular reinicios con k fijo") or st.session_state.get("kfijo"):
            st.session_state["kfijo"] = True
            kstar, (ell_ref, quien), filas = estudio(d, fam, n, int(seed), modo, res, int(iters))
            k = st.radio(f"k  (k* = {kstar})", N.ks_alrededor(kstar), horizontal=True, index=N.ks_alrededor(kstar).index(kstar))
            st.plotly_chart(fig_reinicios(filas, k, ell_ref), width="stretch")
            st.caption(f"ℓ del NPMLE: {ell_ref:.6f} (el mejor de la tubería NPMLE: {quien}).")
            st.dataframe([x for x in N.resumen_k(filas) if x["k"] == k], width="stretch")
            F = [x for x in filas if x["k"] == k and np.isfinite(x["ell"])]
            peor = min(range(len(F)), key=lambda i: F[i]["ell"])
            i = st.selectbox("Reinicio a dibujar (por defecto, el peor)", range(len(F)), index=peor,
                             format_func=lambda i: f"{F[i]['metodo']}, semilla {F[i]['semilla']}: ℓ = {F[i]['ell']:.6f}, "
                                                   f"cert. = {F[i]['cert']:.2e}, {F[i]['falla'] or 'convergió'}")
            mostrar_ajuste(X, F[i]["Y"], F[i]["p"], verdad, d, fam, "kf")
    with tab4:
        st.caption("Átomos: Frank–Wolfe en una grilla (brecha ≤ 1e-4 o 20000 iteraciones), fusión (pesos > 1e-3; d = 1 vecinos en la "
                   "grilla, d ≥ 2 agrupamiento por distancia, heurístico) y conteo; en d ≥ 2 es una aproximación. Dos resoluciones de grilla "
                   "para ver la sensibilidad. Las curvas de referencia son tasas de crecimiento (constantes desconocidas), "
                   "normalizadas para pasar por el primer punto; no son cotas numéricas. L = semirrango de los datos.")
        if st.button("Calcular barrido en n") or st.session_state.get("barrido"):
            st.session_state["barrido"] = True
            filas = barrido(d, fam, int(seed))
            st.plotly_chart(fig_atomos(filas, d), width="stretch")
            st.dataframe(tabla_atomos(filas, d), width="stretch")
            ns = [x["n"] for x in filas]
            st.write("Pendiente de log(átomos) contra log(log n): " + ", ".join(
                f"grilla {res}: {N.pendiente(ns, [x[f'atomos_{res}'] for x in filas]):.2f}" for res in N.RESOLS[d])
                + f"  (la conjetura (log n)^d tiene pendiente {d}).")


if __name__ == "__main__":
    main()
