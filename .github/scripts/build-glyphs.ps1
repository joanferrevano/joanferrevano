# Genera glyphs.json (contornos de las letras) a partir de las fuentes de Marfil.
# Solo hace falta ejecutarlo si cambian las fuentes o faltan caracteres.
# Requiere Windows PowerShell (usa WPF) y los TTF estáticos b700, b600, b500,
# i400, i500 e i600 (Google Fonts; Bricolage Grotesque e Inter, licencia SIL OFL).
param([Parameter(Mandatory)][string]$FontDir)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationCore, WindowsBase
$inv = [Globalization.CultureInfo]::InvariantCulture

$chars = @(32..126) + @([int[]][char[]]'áéíóúÁÉÍÓÚàèìòùÀÈÒçÇñÑüÜïÏ¿¡·«»“”‘’–—…→↗ºª€')
$fonts = [ordered]@{}

foreach ($name in 'b700', 'b600', 'b500', 'i400', 'i500', 'i600') {
  $file = Join-Path (Resolve-Path $FontDir) "$name.ttf"
  $face = New-Object Windows.Media.GlyphTypeface -ArgumentList ([Uri]$file)
  $glyphs = [ordered]@{}
  foreach ($code in ($chars | Sort-Object -Unique)) {
    [uint16]$index = 0
    if (-not $face.CharacterToGlyphMap.TryGetValue($code, [ref]$index)) { continue }
    $path = $face.GetGlyphOutline($index, 1000, 1000).GetOutlinedPathGeometry().ToString($inv)
    $path = $path -replace '^F[01]', ''
    $path = [regex]::Replace($path, '-?\d+(\.\d+)?(E-?\d+)?', {
        param($m) [Math]::Round([double]::Parse($m.Value, $inv)).ToString($inv) })
    $glyphs["$code"] = @([Math]::Round($face.AdvanceWidths[$index] * 1000), $path)
  }
  $fonts[$name] = $glyphs
}

$json = $fonts | ConvertTo-Json -Depth 4 -Compress
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'glyphs.json'), $json + "`n")
"glyphs.json: {0:N0} bytes" -f $json.Length
