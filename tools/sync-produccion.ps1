<#
  Sincroniza la copia local con los archivos que sirve producción.
  Motivo: entre el 19 y el 22 de noviembre se publicaron cambios directamente
  en Vercel (cinemática, menú de clubes, instalador) que nunca llegaron a main.
  Sin esto, `git clone` + `python -m http.server` muestra la web antigua.

  Uso:
    powershell -ExecutionPolicy Bypass -File tools/sync-produccion.ps1
    powershell -ExecutionPolicy Bypass -File tools/sync-produccion.ps1 -BaseUrl https://otro-entorno.vercel.app/

  Descarga HTML, CSS, JS, manifiesto e imágenes referenciadas. No toca
  Supabase, RLS ni datos. El resultado se revisa con `git diff` antes de commit.
#>
param(
  [string]$BaseUrl = "https://banquilloentrenador.vercel.app/",
  [string]$Target  = (Split-Path -Parent $PSScriptRoot),
  [int]$MaxFiles   = 300
)

$ErrorActionPreference = "Stop"
$base = [Uri]$BaseUrl
$visited = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$queue = [System.Collections.Generic.Queue[string]]::new()

$pages = @(
  "index.html",
  "clubes.html",
  "demo-club-vista.html",
  "demo-equipo-vista.html",
  "404.html",
  "legal/aviso-legal.html",
  "legal/privacidad.html"
)
foreach ($p in $pages) { $queue.Enqueue($p) }

function Get-Refs([string]$content) {
  $refs = New-Object System.Collections.Generic.List[string]
  foreach ($m in [regex]::Matches($content, "(?:href|src)\s*=\s*[""']([^""']+)[""']")) { $refs.Add($m.Groups[1].Value) }
  foreach ($m in [regex]::Matches($content, "url\(\s*['""]?([^'"")]+)['""]?\s*\)")) { $refs.Add($m.Groups[1].Value) }
  return $refs
}

$skipExt = @(".apk", ".zip", ".exe", ".dmg", ".msi", ".pdf")
$downloaded = 0
$failed = New-Object System.Collections.Generic.List[string]

while ($queue.Count -gt 0 -and $downloaded -lt $MaxFiles) {
  $rel = $queue.Dequeue()
  if (-not $rel) { continue }
  $rel = $rel.Trim()
  if ($rel -match "^(#|data:|mailto:|javascript:|tel:)") { continue }

  # Resuelve relativo a la raíz del sitio y descarta salidas de dominio.
  $abs = $null
  try { $abs = [Uri]::new($base, $rel) } catch { continue }
  if ($abs.Host -ne $base.Host) { continue }
  $pathOnly = [Uri]::UnescapeDataString($abs.AbsolutePath).TrimStart("/")
  if (-not $pathOnly) { continue }
  if ($pathOnly -match "(^|/)\.\.(/|$)") { continue }

  $visitedKey = $pathOnly
  if ($visited.Contains($visitedKey)) { continue }
  [void]$visited.Add($visitedKey)

  $ext = [System.IO.Path]::GetExtension($pathOnly).ToLowerInvariant()
  if ($skipExt -contains $ext) { continue }

  $url = $abs.GetLeftPart([UriPartial]::Path)
  $path = Join-Path $Target ($pathOnly -replace "/", [System.IO.Path]::DirectorySeparatorChar)
  $dir = Split-Path -Parent $path
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }

  try {
    Invoke-WebRequest -Uri $url -UseBasicParsing -OutFile $path -TimeoutSec 30
    $downloaded++
    Write-Host ("  ok  {0}" -f $pathOnly)
    if ($ext -eq ".html" -or $ext -eq ".css") {
      $text = Get-Content $path -Raw
      foreach ($r in (Get-Refs $text)) {
        if ($r -and $r -notmatch "^(#|data:|mailto:|javascript:|tel:)") { $queue.Enqueue($r) }
      }
    }
  } catch {
    $code = ""
    if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
    $failed.Add(("{0} ({1})" -f $pathOnly, $code))
  }
}

Write-Host ""
Write-Host ("Archivos descargados: {0}" -f $downloaded)
if ($failed.Count) {
  Write-Host ("No disponibles: {0}" -f ($failed -join ", "))
}
Write-Host "Revisa el resultado con: git status --short && git diff --stat"
