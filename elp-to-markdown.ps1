<#
.SYNOPSIS
Convierte un eXeLearning (.elp o zip exportado) a Markdown limpio con Pandoc + filtro Lua.

.PARAMETER ElpFile
Ruta al archivo .elp (proyecto) o a un zip exportado que contenga index.html.

.PARAMETER OutFile
Ruta del archivo .md de salida.

.PARAMETER LuaFilter
Ruta al filtro Lua (por defecto: .\drop-exe.lua en la carpeta del script).

.PARAMETER Cleanup
Si se indica, elimina el .zip temporal (si se generó) y la carpeta extraída.
#>

[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)]
  [string]$ElpFile,

  [Parameter(Mandatory=$true)]
  [string]$OutFile,

  [string]$LuaFilter = (Join-Path $PSScriptRoot "drop-exe.lua"),

  [switch]$Cleanup
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# Validar entrada
if (-not (Test-Path $ElpFile)) {
  throw "No se encontró el archivo: $ElpFile"
}
if (-not (Test-Path $LuaFilter)) {
  throw "No se encontró el filtro Lua: $LuaFilter"
}

# Preparar rutas
$in          = Get-Item $ElpFile
$baseName    = [System.IO.Path]::GetFileNameWithoutExtension($in.Name)
$ext         = $in.Extension.ToLowerInvariant()
$zipPath     = $in.FullName
$madeZip     = $false

# Si es .elp, clonarlo como .zip para poder extraerlo
if ($ext -eq ".elp") {
  $zipPath = [System.IO.Path]::ChangeExtension($in.FullName, ".zip")
  Copy-Item -LiteralPath $in.FullName -Destination $zipPath -Force
  $madeZip = $true
}

# Carpeta de extracción
$destFolder = Join-Path $PSScriptRoot ($baseName + "_extracted")
if (Test-Path $destFolder) { Remove-Item -Recurse -Force $destFolder }

# Descomprimir
Expand-Archive -LiteralPath $zipPath -DestinationPath $destFolder -Force

# Localizar index.html (debe existir en exportaciones HTML; no existe dentro de un .elp “crudo”)
$index = Get-ChildItem -LiteralPath $destFolder -Recurse -Filter index.html -File -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $index) {
  Write-Warning "Este paquete no contiene 'index.html'. Eso es normal en un .elp sin exportar."
  Write-Host @"
👉 Para continuar:
   1) Abre el .elp en eXeLearning.
   2) Archivo → Exportar → HTML → Página única.
   3) Vuelve a ejecutar este script apuntando al ZIP/HTML exportado,
      o copia ese 'index.html' aquí y ejecuta Pandoc con:

      pandoc .\index.html --lua-filter="$LuaFilter" -f html+native_divs+native_spans -t gfm --wrap=none --strip-comments -o $OutFile
"@
  if ($Cleanup) {
    if ($madeZip) { Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue }
    Remove-Item -LiteralPath $destFolder -Recurse -Force -ErrorAction SilentlyContinue
  }
  exit 1
}

# Comprobar Pandoc
$pandoc = Get-Command pandoc -ErrorAction SilentlyContinue
if (-not $pandoc) {
  throw "Pandoc no está en PATH. Instálalo: https://pandoc.org/installing.html"
}

# Ejecutar Pandoc con los flags adecuados
# IMPORTANTE: usar -f html+native_divs+native_spans para que Div/Span/Figure se conviertan en nodos nativos
$cmd = @(
  $pandoc.Source,
  $index.FullName,
  "--lua-filter=$LuaFilter",
  "-f", "html+native_divs+native_spans",
  "-t", "gfm",
  "--wrap=none",
  "--strip-comments",
  "-o", $OutFile
)

Write-Host "Ejecutando Pandoc:" -ForegroundColor Cyan
Write-Host ("`n  " + ($cmd -join " ")) "`n"

& $pandoc.Source `
  $index.FullName `
  --lua-filter=$LuaFilter `
  -f html+native_divs+native_spans -t gfm `
  --wrap=none --strip-comments `
  -o $OutFile

Write-Host "✅ Conversión completada."
Write-Host "Entrada:  $ElpFile"
Write-Host "Salida:   $OutFile"
Write-Host "Extraído: $destFolder"

if ($Cleanup) {
  if ($madeZip) { Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue }
  Remove-Item -LiteralPath $destFolder -Recurse -Force -ErrorAction SilentlyContinue
  Write-Host "🧹 Limpieza realizada (zip y carpeta extraída eliminados)."
}
