# Actualiza lo que cambia solo: assets/stats-*.svg y el bloque «Último edit» del
# README. Lo ejecuta el workflow perfil.yml con GITHUB_TOKEN; en local funciona
# sin token (con el límite de peticiones anónimas de GitHub).
param([string]$User = 'joanferrevano')

# ── Exclusiones de las estadísticas de lenguajes ──────────────
# Los forks y los repositorios archivados se excluyen siempre. Añade aquí el
# nombre (sin el usuario) de cualquier otro repositorio que no deba contar.
$ExcludedRepos = @(
  'Chat-PSP'           # librerías incluidas en el repositorio
  'joanferre'          # repositorio mínimo de HTML
  'Curriculum-Vitae'   # repositorio mínimo de HTML
  'Creacion-Moduls'    # prácticas de clase
)
# Lenguajes que no cuentan: son sobre todo plantillas que añade Unity.
$ExcludedLanguages = 'ShaderLab', 'HLSL'

. (Join-Path $PSScriptRoot 'marfil.ps1')
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'

$site = 'https://joanferrevano.github.io/'
$headers = @{ 'User-Agent' = 'profile-readme'; Accept = 'application/vnd.github+json' }
if ($env:GITHUB_TOKEN) { $headers.Authorization = "Bearer $env:GITHUB_TOKEN" }

function Invoke-GitHub([string]$Path) {
  Invoke-RestMethod -Uri "https://api.github.com/$Path" -Headers $headers
}

# ── Último edit ───────────────────────────────────────────────
# Lee la primera tarjeta de video.html. Si la página cambia de forma y algo no
# encaja, falla sin tocar el README.
function Update-LastEdit {
  # se descargan los bytes y se leen como UTF-8 (Windows PowerShell no lo deduce)
  $response = Invoke-WebRequest -Uri "${site}video.html" -UseBasicParsing -Headers @{ 'User-Agent' = 'profile-readme' }
  $html = [Text.Encoding]::UTF8.GetString($response.RawContentStream.ToArray())
  $html = [regex]::Replace($html, '(?s)<!--.*?-->', '')

  $card = [regex]::Match($html, '(?s)<article class="piece[ "].*?</article>').Value
  $link = [regex]::Match($card, 'class="video-facade"\s+href="(https://(?:www\.)?(?:tiktok\.com|youtube\.com|youtu\.be)/[^"<>\s]+)"').Groups[1].Value
  $title = [regex]::Match($card, 'data-title="([^"]+)"').Groups[1].Value
  $image = [regex]::Match($card, '<img\s+src="(images/[\w./-]+\.(?:webp|jpg|png))"').Groups[1].Value
  if (-not ($link -and $title -and $image)) { throw 'No se ha podido leer la primera tarjeta de video.html.' }

  $title = [Net.WebUtility]::HtmlEncode([Net.WebUtility]::HtmlDecode($title))
  $block = @(
    '<!-- ULTIMO-EDIT:START -->'
    '<p align="center">'
    "  <a href=`"$([Net.WebUtility]::HtmlEncode($link))`">"
    "    <img src=`"$site$image`" width=`"240`" alt=`"Portada del último edit: $title`" />"
    '  </a>'
    '  <br />'
    "  <a href=`"$([Net.WebUtility]::HtmlEncode($link))`"><b>$title</b></a>"
    '  <br />'
    "  <sub><a href=`"${site}video.html`">Ver todas las piezas</a></sub>"
    '</p>'
    '<!-- ULTIMO-EDIT:END -->'
  )

  $path = Join-Path $PSScriptRoot '../../README.md'
  $readme = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
  $pattern = '(?s)<!-- ULTIMO-EDIT:START -->.*?<!-- ULTIMO-EDIT:END -->'
  if ($readme -notmatch $pattern) { throw 'Faltan los marcadores ULTIMO-EDIT en el README.' }
  $newline = if ($readme.Contains("`r`n")) { "`r`n" } else { "`n" }
  $new = [regex]::Replace($readme, $pattern, { param($m) $block -join $newline })
  if ($new -cne $readme) { [IO.File]::WriteAllText($path, $new) }
  "Último edit: $title"
}

# ── Estadísticas ──────────────────────────────────────────────
function Get-Stats {
  $repos = @()
  for ($page = 1; ; $page++) {
    $batch = @(Invoke-GitHub "users/$User/repos?type=owner&per_page=100&page=$page" | ForEach-Object { $_ })
    $repos += $batch
    if ($batch.Count -lt 100) { break }
  }

  # Cada repositorio pesa lo mismo (su reparto de lenguajes suma 1). Sumando bytes,
  # un solo repo con librerías incluidas tapa todo lo demás.
  $weights = @{}
  foreach ($repo in ($repos | Where-Object { -not $_.fork -and -not $_.archived -and $ExcludedRepos -notcontains $_.name })) {
    $languages = @((Invoke-GitHub "repos/$($repo.full_name)/languages").PSObject.Properties |
        Where-Object { $ExcludedLanguages -notcontains $_.Name })
    $size = ($languages | Measure-Object -Property Value -Sum).Sum
    foreach ($property in $languages) { $weights[$property.Name] += [double]$property.Value / $size }
  }
  $since = (Get-Date).ToUniversalTime().AddYears(-1)
  if ($env:GITHUB_TOKEN) {
    $query = 'query($login:String!){user(login:$login){contributionsCollection{totalCommitContributions}}}'
    $body = @{ query = $query; variables = @{ login = $User } } | ConvertTo-Json -Compress
    $result = Invoke-RestMethod -Uri 'https://api.github.com/graphql' -Method Post -Headers $headers -Body $body
    if ($result.errors) { throw "GraphQL: $($result.errors[0].message)" }
    $commits = $result.data.user.contributionsCollection.totalCommitContributions
  } else {
    $commits = (Invoke-GitHub "search/commits?per_page=1&q=author:$User+author-date:>$($since.ToString('yyyy-MM-dd'))").total_count
  }

  @{ Repos = $repos.Count; Commits = [int]$commits; Weights = $weights }
}

function Write-Stats($stats) {
  $total = ($stats.Weights.Values | Measure-Object -Sum).Sum
  if (-not $total) { throw 'La API no ha devuelto lenguajes.' }
  $top = @($stats.Weights.GetEnumerator() |
      Sort-Object @{ Expression = 'Value'; Descending = $true }, @{ Expression = 'Key' } |
      Select-Object -First 6 |
      ForEach-Object { @{ Name = $_.Key; Percent = 100.0 * $_.Value / $total } })

  $label = "Estadísticas de GitHub: $($stats.Repos) repositorios públicos, $($stats.Commits) commits en el último año. Lenguajes más usados: " +
    (($top | ForEach-Object { "$($_.Name) $($_.Percent.ToString('0.0', $Inv)) %" }) -join ', ') + '.'

  foreach ($theme in $Themes.Keys) {
    $t = $Themes[$theme]
    $c = New-Canvas 814 256 $label
    Add-Rect $c 0.5 0.5 813 255 24 $t.ivory $t.line

    Add-Text $c "$($stats.Repos)" 36 86 'b700' 54 $t.charcoal -0.035
    Add-Text $c 'REPOS PÚBLICOS' 36 114 'i600' 12 $t.stone 0.09
    Add-Rect $c 36 140 180 1 0 $t.line
    Add-Text $c "$($stats.Commits)" 36 200 'b700' 54 $t.charcoal -0.035
    Add-Text $c 'COMMITS · ÚLTIMO AÑO' 36 228 'i600' 12 $t.stone 0.09
    Add-Rect $c 262 32 1 192 0 $t.line

    Add-Text $c 'LENGUAJES MÁS USADOS' 298 46 'i600' 12 $t.stone 0.09
    $y = 78
    for ($i = 0; $i -lt $top.Count; $i++) {
      $lang = $top[$i]
      $percent = $lang.Percent.ToString('0.0', $Inv).Replace('.', ',') + ' %'
      $bar = if ($i -eq 0) { $t.clay } else { $t.charcoal }
      Add-Text $c $lang.Name 298 $y 'i500' 13.5 $t.charcoal
      Add-Rect $c 420 ($y - 8) 280 6 3 $t.sand
      Add-Rect $c 420 ($y - 8) ([Math]::Max(6, 280 * $lang.Percent / $top[0].Percent)) 6 3 $bar
      Add-Text $c $percent (778 - (Measure-Text $percent 'i400' 13)) $y 'i400' 13 $t.stone
      $y += 29
    }
    Save-Svg $c "stats-$theme"
  }
  $label
}

# Cada parte falla por separado: si una no puede, la otra se actualiza igual.
$failed = @()
try { Update-LastEdit } catch { $failed += "Último edit: $($_.Exception.Message)" }
try { Write-Stats (Get-Stats) } catch { $failed += "Estadísticas: $($_.Exception.Message)" }
if ($failed) { $failed | ForEach-Object { Write-Host "::warning::$_" }; exit 1 }
