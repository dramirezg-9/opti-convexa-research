# El NPMLE de mezclas gaussianas

Proyecto del curso de Optimización Convexa. Diego Ramírez y Carlos Castillo.

| Qué | Dónde |
|---|---|
| Artículo (10 páginas) | `proyecto.tex`, `proyecto.pdf` |
| Notas y apéndice: pruebas, tablas, formalización, declaración de IA | `apendice.tex`, `apendice.pdf` |
| Bitácora y transcripción de la sesión con IA | `bitacora.tex`, `bitacora.pdf`, `bitacora/transcripcion.md` |
| Notas de lectura | `notes.md` |
| Simulador, tablas y figuras | `simulador/` (ver su `README.md`) |
| Formalización en Lean 4 | `npmle_lean/` |
| Artículos base y propuesta | `referencias/` |

Compilar: `latexmk -pdf proyecto.tex`, `latexmk -pdf apendice.tex`, `latexmk -pdf bitacora.tex`. El apéndice incluye las tablas y figuras de `simulador/`.

Lean: `cd npmle_lean && lake exe cache get && lake build`. Simulador: crear un entorno en `simulador/.venv` con las dependencias de su README y correr `streamlit run app.py`.
