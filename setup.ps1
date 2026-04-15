# setup.ps1 — Configuracion de servidores MCP para Claude Code en Windows
# Uso: .\setup.ps1 (desde la raiz del repo)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ClaudeDir = "$env:USERPROFILE\.claude"
$Settings  = "$ClaudeDir\settings.json"
$QwenModel = "qwen3-coder:30b"

function Write-OK   { param($msg) Write-Host "[OK]  $msg" -ForegroundColor Green }
function Write-Warn { param($msg) Write-Host "[!!]  $msg" -ForegroundColor Yellow }
function Write-Err  { param($msg) Write-Host "[ERR] $msg" -ForegroundColor Red }

Write-Host ""
Write-Host "================================================" -ForegroundColor Cyan
Write-Host "  Setup MCP servers - Claude Code (Windows)"     -ForegroundColor Cyan
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""

# ── 1. Verificar Node.js ──────────────────────────────────────
Write-Host ">>> Paso 1: Verificando Node.js..."

$NodeExe = Get-Command node -ErrorAction SilentlyContinue
if (-not $NodeExe) {
    $NodeExe = Get-Command "C:\Program Files\nodejs\node.exe" -ErrorAction SilentlyContinue
}
if (-not $NodeExe) {
    Write-Err "Node.js no encontrado. Instalalo desde https://nodejs.org"
    exit 1
}
$NodePath = $NodeExe.Source
Write-OK "Node.js $(& $NodePath --version) en $NodePath"

# ── 2. npm install ───────────────────────────────────────────
Write-Host ""
Write-Host ">>> Paso 2: Instalando dependencias de servidores MCP..."

foreach ($srv in @("gemini", "qwen")) {
    $srvPath = Join-Path $ScriptDir $srv
    if (Test-Path $srvPath) {
        Write-Host "  -> $srv/"
        Push-Location $srvPath
        try {
            npm install --silent
            Write-OK "$srv listo"
        } catch {
            Write-Err "Error en npm install de ${srv}: $_"
            exit 1
        } finally {
            Pop-Location
        }
    }
}

# ── 3. Google API Key ─────────────────────────────────────────
Write-Host ""
Write-Host ">>> Paso 3: Configuracion de Google API Key"
Write-Host "  Obten tu key gratis en: https://aistudio.google.com"
Write-Host ""
$apiKey = Read-Host "  Google API Key (Gemini)"
if (-not $apiKey) {
    Write-Warn "Sin API key — configura GOOGLE_API_KEY en settings.json manualmente"
    $apiKey = "TU_API_KEY_AQUI"
}

# ── 4. Crear settings.json ────────────────────────────────────
Write-Host ""
Write-Host ">>> Paso 4: Creando archivos de configuracion..."

if (-not (Test-Path $ClaudeDir)) {
    New-Item -ItemType Directory -Path $ClaudeDir -Force | Out-Null
}

$nodeEsc    = $NodePath   -replace "\\", "\\"
$geminiArgs = "$ScriptDir\gemini\index.js" -replace "\\", "\\"
$qwenArgs   = "$ScriptDir\qwen\index.js"   -replace "\\", "\\"

# ~/.claude/settings.json
@"
{
  "mcpServers": {
    "gemini": {
      "command": "$nodeEsc",
      "args": ["$geminiArgs"],
      "env": { "GOOGLE_API_KEY": "$apiKey" }
    },
    "qwen": {
      "command": "$nodeEsc",
      "args": ["$qwenArgs"],
      "env": {
        "OLLAMA_BASE_URL": "http://localhost:11434/v1",
        "QWEN_MODEL": "$QwenModel"
      }
    }
  }
}
"@ | Out-File -FilePath $Settings -Encoding UTF8 -NoNewline
Write-OK "~/.claude/settings.json"

# ~/.claude.json (global — solo si no existe para no sobreescribir datos)
$claudeJsonPath = "$env:USERPROFILE\.claude.json"
if (-not (Test-Path $claudeJsonPath)) {
    @"
{
  "mcpServers": {
    "context7": {
      "type": "stdio",
      "command": "npx",
      "args": ["-y", "@upstash/context7-mcp"],
      "env": {}
    },
    "gemini": {
      "type": "stdio",
      "command": "$nodeEsc",
      "args": ["$geminiArgs"],
      "env": { "GOOGLE_API_KEY": "$apiKey" }
    },
    "qwen": {
      "type": "stdio",
      "command": "$nodeEsc",
      "args": ["$qwenArgs"],
      "env": {
        "OLLAMA_BASE_URL": "http://localhost:11434/v1",
        "QWEN_MODEL": "$QwenModel"
      }
    }
  }
}
"@ | Out-File -FilePath $claudeJsonPath -Encoding UTF8 -NoNewline
    Write-OK "~/.claude.json (global)"
} else {
    Write-Warn "~/.claude.json ya existe — añade context7 manualmente si no lo tienes"
    Write-Host "  Plantilla: $ScriptDir\claude.template.json"
}

# Claude Desktop
$desktopConfigPath = "$env:APPDATA\Claude\claude_desktop_config.json"
$desktopConfigDir  = "$env:APPDATA\Claude"
if (Test-Path $desktopConfigDir) {
    if (-not (Test-Path $desktopConfigPath)) {
        @"
{
  "mcpServers": {
    "context7": {
      "command": "npx",
      "args": ["-y", "@upstash/context7-mcp"]
    },
    "gemini": {
      "command": "$nodeEsc",
      "args": ["$geminiArgs"],
      "env": { "GOOGLE_API_KEY": "$apiKey" }
    },
    "qwen": {
      "command": "$nodeEsc",
      "args": ["$qwenArgs"],
      "env": {
        "OLLAMA_BASE_URL": "http://localhost:11434/v1",
        "QWEN_MODEL": "$QwenModel"
      }
    }
  }
}
"@ | Out-File -FilePath $desktopConfigPath -Encoding UTF8 -NoNewline
        Write-OK "Claude Desktop config"
    } else {
        Write-Warn "Claude Desktop config ya existe — revisa manualmente"
    }
}

# ── 5. Ollama ────────────────────────────────────────────────
Write-Host ""
Write-Host ">>> Paso 5: Verificando Ollama..."

$ollamaCmd = Get-Command ollama -ErrorAction SilentlyContinue
if (-not $ollamaCmd) {
    $ollamaLocal = "$env:LOCALAPPDATA\Programs\Ollama\ollama.exe"
    if (Test-Path $ollamaLocal) { $env:PATH += ";$(Split-Path $ollamaLocal)" }
    $ollamaCmd = Get-Command ollama -ErrorAction SilentlyContinue
}

if (-not $ollamaCmd) {
    Write-Warn "Ollama no encontrado. Abriendo pagina de descarga..."
    Start-Process "https://ollama.com/download"
    Write-Host "  Instala Ollama y presiona cualquier tecla para continuar..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

# start-ollama.bat
$batPath = Join-Path $ScriptDir "start-ollama.bat"
[System.IO.File]::WriteAllText($batPath,
    "@echo off`r`necho Iniciando Ollama con Vulkan (AMD) o GPU automatica...`r`nset OLLAMA_VULKAN=1`r`nollama serve`r`n",
    [System.Text.Encoding]::ASCII)
Write-OK "start-ollama.bat creado"

# ── 6. Descargar modelo ───────────────────────────────────────
Write-Host ""
Write-Host ">>> Paso 6: Descargando modelo $QwenModel (~18GB)..."
Write-Warn "Puede tardar varios minutos."

$env:OLLAMA_VULKAN = "1"
$ollamaRunning = $false
try { Invoke-WebRequest -Uri "http://localhost:11434/api/tags" -TimeoutSec 3 -UseBasicParsing -ErrorAction Stop | Out-Null; $ollamaRunning = $true } catch {}
if (-not $ollamaRunning) {
    Start-Process -FilePath "ollama" -ArgumentList "serve" -WindowStyle Hidden
    Start-Sleep -Seconds 5
}

try {
    ollama pull $QwenModel
    Write-OK "Modelo descargado"
} catch {
    Write-Warn "Error descargando. Ejecuta manualmente: set OLLAMA_VULKAN=1 && ollama pull $QwenModel"
}

# ── Resumen ───────────────────────────────────────────────────
Write-Host ""
Write-Host "================================================" -ForegroundColor Cyan
Write-Host "  Setup completado."                              -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Pasos siguientes:" -ForegroundColor Yellow
Write-Host "  1. Ejecuta start-ollama.bat para arrancar Ollama"
Write-Host "  2. Copia CLAUDE.md a ~/.claude/CLAUDE.md y personaliza"
Write-Host "  3. Reinicia Claude Code"
Write-Host ""
