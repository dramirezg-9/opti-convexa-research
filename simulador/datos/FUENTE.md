# batavgs.rda

- Archivo: `batavgs.rda`, copiado sin cambios de `rvalues/data/batavgs.rda` dentro de
  https://cran.r-project.org/src/contrib/rvalues_0.7.1.tar.gz (paquete de R `rvalues` 0.7.1, publicado en CRAN el 2021-03-11,
  página https://cran.r-project.org/web/packages/rvalues/index.html).
- Descargado: 2026-11-27.
- SHA-256: tarball `2dc87d7115c95f54b86a7805fb11b3c38b092407efe5abf9feb69a572afdf16d`,
  `batavgs.rda` `6e8c6182e47288774836e8477ee22a63e170e739831ccfb4fe093068c74433af`.
- Licencia: la del paquete, GPL-2 (según la página de CRAN). No dice nada aparte sobre los datos.
- Contenido (según `man/batavgs.Rd` del paquete): 929 jugadores de las Grandes Ligas en la temporada 2005; columnas
  `First.Name`, `Last.Name`, `Pitcher` (indicador de lanzador), `midseasonAB`, `midseasonH` (turnos al bate y hits en los
  primeros tres meses), `TotalAB`, `TotalH` (en toda la temporada regular). Fuente que cita el paquete: Brown, L. D. (2008),
  In-season prediction of batting averages: a field test of empirical Bayes and Bayes methodologies, The Annals of Applied
  Statistics 2(1), 113–152, doi:10.1214/07-AOAS138.
- Comprobación contra el artículo (arXiv:0803.3697): con al menos 11 turnos en la primera mitad quedan 567 jugadores
  (el P = 567 del artículo) y las medias de los promedios coinciden con su Tabla 1 (primera mitad 0.240 todos, 0.153
  lanzadores, 0.255 no lanzadores; segunda mitad 0.237, 0.145, 0.252). `extra_reales.py` comprueba la primera mitad con asserts.

## Preprocesamiento (en `extra_reales.py`)

1. Leer con el paquete de Python `rdata`.
2. Quedarse con los jugadores con `midseasonAB >= 11` (Brown: más de 10 turnos), lanzadores incluidos: n = 567.
3. Con H = `midseasonH`, N = `midseasonAB`: T = arcsin(sqrt((H + 1/4) / (N + 1/2))) (ecuación (2.2) de Brown),
   aproximadamente N(arcsin sqrt(p), 1/(4N)).
4. x = 2 sqrt(N) T, aproximadamente N(mu, 1) con mu = 2 sqrt(N) arcsin sqrt(p). Estos x (d = 1) son los datos del NPMLE.
