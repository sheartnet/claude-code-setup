# claude-code-setup

Guía de configuración para Claude Code con delegación a modelos externos. Incluye servidores MCP para Gemini Flash, Qwen local y documentación de librerías en tiempo real.

El objetivo es delegar el trabajo pesado a modelos gratuitos o locales, reservando Claude para orquestación y decisiones.

---

## Estructura de carpetas recomendada

Mantén todo el entorno de Claude Code en **una sola carpeta raíz**. Facilita backups, restauraciones y que Claude tenga visibilidad de todo desde un único punto. Lo recomendado es crearla dentro de **Documentos** (no en la raíz de `C:\`), así no se mezcla con archivos de sistema:

```
C:\Users\TU_USUARIO\Documents\Claude\   ← carpeta raíz del entorno (recomendado en Documentos)
├── claude-code-setup\                    ← este repo (MCPs + config)
├── Proyecto-A\
│   └── .claude\
│       └── CLAUDE.md                      ← instrucciones específicas del proyecto A
├── Proyecto-B\
│   └── .claude\
│       └── CLAUDE.md
└── ...
```

Abre la carpeta raíz en Claude Code para tener visibilidad de todos los proyectos, o la carpeta de un proyecto concreto para contexto más acotado.

---

## Quick Start

```powershell
git clone https://github.com/sheartnet/claude-code-setup "$env:USERPROFILE\Documents\Claude\claude-code-setup"
cd "$env:USERPROFILE\Documents\Claude\claude-code-setup"
.\setup.ps1
```

El script configura los tres archivos de configuración, instala dependencias y descarga el modelo local. Después reinicia Claude Code.

---

## MCPs incluidos

| MCP | Herramientas | Uso |
|-----|-------------|-----|
| **gemini** | `ask_gemini`, `web_search`, `web_reader`, `parse_document` | Análisis, síntesis, búsqueda web, código complejo, PDFs |
| **qwen** | `ask_qwen` | Código rutinario <100 líneas — local, gratis, GPU |
| **context7** | `resolve-library-id`, `get-library-docs` | Documentación actualizada de librerías en tiempo real |

**Regla general:** `ask_qwen` para código rutinario (gratis, local), `ask_gemini` para análisis y código complejo, `context7` antes de usar cualquier librería desconocida o que pueda tener cambios recientes.

---

## Archivos de configuración

Claude Code usa tres archivos según el contexto:

| Archivo | Alcance | Contenido |
|---------|---------|-----------|
| `~\.claude\settings.json` | Proyecto actual | gemini + qwen |
| `~\.claude.json` | Global (todos los proyectos) | context7 + gemini + qwen |
| `%APPDATA%\Claude\claude_desktop_config.json` | Claude Desktop | context7 + gemini + qwen |

El `setup.ps1` configura los tres automáticamente. Las plantillas están en `*.template.json`.

---

## Requisitos

- **Node.js 18+**
- **Ollama** — el setup lo instala si no está
- **Google API Key** gratuita en [aistudio.google.com](https://aistudio.google.com)
- **GPU recomendada** para Qwen (AMD/NVIDIA) — también funciona en CPU, más lento

### Nota AMD RDNA 4 (RX 9070 / 9070 XT)

RDNA 4 en Windows no tiene soporte ROCm completo. Ollama debe usar Vulkan:

```cmd
set OLLAMA_VULKAN=1 && ollama serve
```

El setup genera `start-ollama.bat` con esto preconfigurado.

---

## CLAUDE.md — instrucciones persistentes para Claude

`CLAUDE.md` es el archivo que Claude lee al inicio de cada sesión. Úsalo para definir reglas que no quieres repetir cada vez.

### CLAUDE.md global (`~\.claude\CLAUDE.md`)

Aplica a todos tus proyectos. Úsalo para:
- Preferencias de idioma y tono
- Qué modelos usar para qué tareas
- Comportamientos que siempre quieres

El archivo `CLAUDE.md` de este repo es una plantilla de arranque — cópialo a `~\.claude\CLAUDE.md` y ajústalo a tu gusto.

### CLAUDE.md por proyecto (`.claude\CLAUDE.md` en la raíz del proyecto)

Aplica solo a ese proyecto. Úsalo para:
- Stack tecnológico y versiones
- Convenciones de código del proyecto
- Rutas importantes, comandos de build/test
- Decisiones de arquitectura que Claude debe respetar

**Ejemplo mínimo útil:**

```markdown
# Mi Proyecto

## Stack
- Next.js 15 (App Router), TypeScript, Tailwind CSS
- Base de datos: PostgreSQL con Prisma
- Tests: Vitest + Playwright

## Reglas
- Usar pnpm, nunca npm
- Componentes en src/components/, hooks en src/hooks/
- No modificar el schema de Prisma sin preguntar
- Respuestas siempre en español
```

---

## Referencias @ — dar contexto sin copiar y pegar

Claude puede leer archivos y carpetas directamente con `@`:

```
@archivo.ts          — un archivo concreto
@src/components/     — toda una carpeta
@.claude/docs/api.md — documentación interna del proyecto
```

**Cuándo usarlos:**
- Al empezar una tarea: "Revisa @src/auth/ y añade soporte para OAuth"
- Al pedir cambios: "Refactoriza @user.service.ts siguiendo el patrón de @base.service.ts"
- Para dar contexto puntual sin añadir todo al CLAUDE.md

**Tip:** Crea una carpeta `.claude/` en cada proyecto con:
- `arquitectura.md` — decisiones de diseño y por qué se tomaron
- `api.md` — referencia rápida de endpoints o interfaces clave
- `pendiente.md` — lo que falta implementar

Así puedes hacer `@.claude/arquitectura.md` en cualquier momento para dar contexto inmediato.

---

## Sistema de memoria persistente

Claude Code guarda memoria entre sesiones y sobrevive a la compactación del chat.

**Ubicación:** `~\.claude\projects\<proyecto>\memory\`

**Tipos de memoria:**

| Tipo | Para qué |
|------|---------|
| `user` | Tu perfil, preferencias, nivel técnico |
| `feedback` | Correcciones que le has hecho a Claude |
| `project` | Estado actual del proyecto, decisiones tomadas |
| `reference` | Punteros a recursos externos (repos, docs, dashboards) |

**Cómo usarla:**
- "Recuerda que en este proyecto usamos ports 3000/5432"
- "Recuerda que no me gusta que resumas lo que acabas de hacer"
- "Recuerda que el sistema de auth ya está implementado y funcionando"

**Para proyectos largos:** Pide a Claude que mantenga secciones `## Implementado` y `## Pendiente` en la memoria del proyecto. Así si hay compactación o abres el chat días después, Claude sabe exactamente dónde estás.

---

## Tips para proyectos de larga duración

**Un chat por proyecto.** Mezclar proyectos en el mismo chat contamina el contexto.

**La compactación no borra la memoria.** Cuando el chat se compacta (demasiado largo), el historial de conversación se resume pero los archivos de memoria persisten intactos.

**Checkpoints de estado.** Cuando termines una funcionalidad importante, di: "Actualiza la memoria: el módulo de pagos ya está implementado y testeado". Sin checkpoints, hay que releer código para reorientarse tras una compactación.

**CLAUDE.md para lo permanente, memoria para el progreso.** Las decisiones de arquitectura van en `.claude/CLAUDE.md`. El estado de avance va en memoria.

---

## Estructura del repositorio

```
claude-code-setup/
├── gemini/
│   ├── index.js                   Servidor MCP Gemini
│   └── package.json
├── qwen/
│   ├── index.js                   Servidor MCP Qwen (Ollama)
│   └── package.json
├── memory/
│   └── MEMORY.md                  Plantilla vacía para empezar
├── CLAUDE.md                      Plantilla de directrices globales
├── README.md
├── settings.template.json         Plantilla ~/.claude/settings.json
├── claude.template.json           Plantilla ~/.claude.json (global)
├── claude_desktop_config.template.json   Plantilla Claude Desktop
└── setup.ps1                      Script de instalación Windows
```

---

## Troubleshooting

**MCP no aparece en Claude:**
- Verifica que `~\.claude\settings.json` y `~\.claude.json` tienen las rutas correctas
- Reinicia Claude Code
- Comprueba que Node.js está en PATH (`where node`)

**PowerShell bloquea el script:**
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

**Qwen lento o sin GPU:**
```cmd
set OLLAMA_VULKAN=1 && ollama serve
```
O ejecuta `start-ollama.bat` (generado por el setup).

**context7 no encuentra la librería:**
Usa primero `resolve-library-id` con el nombre del paquete npm, luego `get-library-docs` con el ID que devuelve.

**Modelo no descargado:**
```cmd
set OLLAMA_VULKAN=1 && ollama pull qwen3-coder:30b
```
