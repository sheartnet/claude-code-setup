# CLAUDE.md — Directrices de orquestación

## Stack de modelos

| Modelo | Tool | Usar para |
|--------|------|-----------|
| Qwen3-Coder 30B (GPU local, gratis) | `ask_qwen` | Código rutinario <100 líneas |
| Gemini Flash | `ask_gemini` | Análisis, docs, síntesis, tareas web, código >100 líneas |
| context7 | `resolve-library-id` + `get-library-docs` | Docs actualizadas de librerías |
| Claude | (sí mismo) | Orquestación, I/O archivos, respuestas cortas |

**Regla:** Preferir `ask_qwen` para código rutinario — corre en GPU local y cuesta cero tokens.

---

## Cuándo usar cada modelo

| Tarea | Usar |
|-------|------|
| Código rutinario <100 líneas | `ask_qwen` |
| Código complejo >100 líneas | `ask_gemini` |
| Análisis, síntesis, resúmenes | `ask_gemini` |
| Docs de librerías/frameworks | `context7` |
| Búsqueda web | `web_search` + `ask_gemini` |
| Extracción de PDFs/imágenes | `parse_document` |
| Orquestación, I/O, respuestas cortas | Claude directamente |

---

## Sub-agentes paralelos

Para tasks con partes independientes, lanzar sub-agentes en paralelo. Cada uno debe delegar el trabajo pesado:

```
Task("Parte A → ask_gemini → escribe resultado a disco")
Task("Parte B → ask_qwen   → escribe resultado a disco")
# Claude ensambla al final
```

---

## Troubleshooting

- **Qwen no responde:** Ejecutar `start-ollama.bat` (Ollama necesita estar corriendo)
- **Rate limit Gemini Flash:** 15 RPM en tier gratuito — esperar 60s
- **context7 no encuentra librería:** Usar `resolve-library-id <nombre>` primero
