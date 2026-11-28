# Simulador NPMLE
1. Crear el entorno: `uv venv .venv && uv pip install --python .venv/bin/python numpy plotly streamlit matplotlib pytest`
2. Pruebas: `.venv/bin/python -m pytest -q test_npmle.py` (incluye ruido heterocedástico, la cota de $D^3$ con $\sigma_i$ y la brecha certificada).
3. Benchmark (escribe `resultados.csv` y `tablas.tex`, unos 15 minutos): `.venv/bin/python -W ignore benchmark.py`
4. Tablero: `.venv/bin/streamlit run app.py` y abrir http://localhost:8501
5. Punto interior y datos reales (escribe `resultados_reales.csv` y `tablas_reales.tex`, unos 6 minutos, sin red): `uv pip install --python .venv/bin/python cvxpy clarabel rdata` y luego `.venv/bin/python -W ignore extra_reales.py`. Usa cvxpy 1.9.3 con Clarabel 0.11.1 y `rdata` 1.1.0 para leer `datos/batavgs.rda` (fuente y preprocesamiento en `datos/FUENTE.md`). Incluye el modelo heterocedástico de Brown (2008), $x_i=\arcsin\sqrt{(H_i+1/4)/(N_i+1/2)}$, $\sigma_i^2=1/(4N_i)$ (Tabla `tab:real-het`).
6. Tuberías: `.venv/bin/python -W ignore extra_tuberias.py` (escribe `resultados_tuberias.csv` y `tablas_tuberias.tex`).
7. Escalamiento con $n$ en $d=1$: `.venv/bin/python -W ignore extra_escala.py` (escribe `resultados_escala.csv`, `tablas_escala.tex` y `figuras/fig_escala.pdf`; unas 2 horas).

Ruido heterocedástico: `phi`, `D_en`, `brecha_fina`, `ell_tilde`, `grad_hess`, `d3`, `cota_tercera`, `kantorovich`, `newton`, `em_k`, `metricas` y `correr_todos` aceptan `sigma` (vector de $\sigma_i$ conocidos; `None` = todos 1, idéntico a antes). Los métodos de pesos solo ven la matriz `A = phi(X, C, sigma)`. `brecha_certificada(X, Y, p, sigma)` da una cota superior de $\sup_y D-1$ en $d=1$ (la `brecha_fina` es una cota inferior).
