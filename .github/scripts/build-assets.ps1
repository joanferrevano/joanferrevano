# Genera los SVG fijos del perfil (cabecera, botones, títulos y proyectos).
# Para cambiar un texto, edítalo aquí y ejecuta:
#   powershell -ExecutionPolicy Bypass -File .github\scripts\build-assets.ps1
. (Join-Path $PSScriptRoot 'marfil.ps1')

$sections = [ordered]@{
  'sobre-mi'    = 'Sobre mí'
  'proyectos'   = 'Proyectos'
  'stack'       = 'Stack'
  'ultimo-edit' = 'Último edit'
  'github'      = 'En GitHub'
}

$projects = @(
  @{ id = 'batoilogic'; name = 'BatoiLOGIC'; wide = $true; kicker = 'Proyecto principal'
     text = 'Proyecto final del ciclo DAM: sistema de gestión logística con dos apps móviles, API REST, backoffice Windows y Odoo.'
     tech = 'Flutter · Spring Boot · C# · Python / Odoo · Java · PostgreSQL · AWS EC2' }
  @{ id = 'web'; name = 'Portfolio'
     text = 'Mi web: programación y edición de vídeo en un mismo sitio.'
     tech = 'HTML · CSS · JavaScript' }
  @{ id = 'pausa'; name = 'Pausa'
     text = 'App Android de control del tiempo de pantalla, con una pausa antes de abrir cada app.'
     tech = 'Flutter · Dart · Kotlin' }
  @{ id = 'cubatis'; name = 'Cubatis'
     text = 'Juego de mesa digital de fiesta para móvil, pensado para grupos.'
     tech = 'C# · Unity' }
  @{ id = 'cortador-de-silencios'; name = 'Cortador de Silencios'
     text = 'Elimina automáticamente los silencios de cualquier vídeo.'
     tech = 'Python' }
  @{ id = 'organizador-de-fotos'; name = 'Organizador de Fotos'
     text = 'Extrae, organiza y restaura fotos y vídeos de un móvil Android mediante ADB.'
     tech = 'Python · ADB' }
  @{ id = 'la-caseta'; name = 'La Caseta'
     text = 'Sistema de reservas a medida para un evento privado anual: plaza confirmada por lista de invitados.'
     tech = 'HTML · CSS · JavaScript · API REST' }
)

foreach ($theme in $Themes.Keys) {
  $t = $Themes[$theme]

  # ── Cabecera ────────────────────────────────────────────────
  $c = New-Canvas 830 330 'Joan Ferre. Programador y editor de vídeo. Banyeres de Mariola, Alicante. Desarrollo con propósito, contenido con intención.'
  # Las mismas entradas que la portada: el nombre sube, el punto cae y el resto aparece.
  $c.Style = '.up{animation:up .6s cubic-bezier(.16,1,.3,1) both}.pop{animation:pop .3s cubic-bezier(.16,1,.3,1) .52s both}' +
    '.f1{animation:fade .42s ease .3s both}.f2{animation:fade .42s ease .52s both}.f3{animation:fade .42s ease .75s both}' +
    '.rule{transform-origin:48px 0;animation:rule .6s cubic-bezier(.16,1,.3,1) .4s both}' +
    '@keyframes up{from{transform:translateY(130px)}}@keyframes pop{from{opacity:0;transform:translateY(-20px)}}' +
    '@keyframes fade{from{opacity:0}}@keyframes rule{from{transform:scaleX(0)}}' +
    '@media (prefers-reduced-motion:reduce){*{animation:none!important}}'
  Add-Rect $c 0.5 0.5 829 329 24 $t.ivory $t.line
  Add-Raw $c '<clipPath id="name"><rect x="0" y="30" width="830" height="140"/></clipPath><g clip-path="url(#name)">'
  Add-Text $c 'Joan Ferre' 44 140 'b700' 112 $t.charcoal -0.045 'up'
  $dotX = 44 + (Measure-Text 'Joan Ferre' 'b700' 112 -0.045)
  Add-Text $c '.' $dotX 140 'b700' 112 $t.clay 0 'pop'
  Add-Raw $c '</g>'
  Add-Text $c 'Programador y editor de vídeo.' 48 198 'b500' 27 $t.charcoal -0.015 'f1'
  $place = 'BANYERES DE MARIOLA · ALICANTE'
  Add-Text $c $place (782 - (Measure-Text $place 'i600' 13 0.09)) 196 'i600' 13 $t.stone 0.09 'f2'
  Add-Raw $c "<rect class=`"rule`" x=`"48`" y=`"238`" width=`"734`" height=`"1`" fill=`"$($t.line)`"/>"
  Add-Text $c 'Desarrollo con propósito, contenido con intención.' 48 284 'b500' 20 $t.stone -0.01 'f3'
  Save-Svg $c "header-$theme"

  # ── Botones ─────────────────────────────────────────────────
  foreach ($button in @(
      @{ id = 'portfolio'; label = 'Portfolio'; primary = $true },
      @{ id = 'linkedin'; label = 'LinkedIn' },
      @{ id = 'contacto'; label = 'Contacto' })) {
    $textW = Measure-Text $button.label 'i500' 16
    $w = [int][Math]::Ceiling($textW + 48)
    $c = New-Canvas $w 48 $button.label
    if ($button.primary) {
      Add-Rect $c 0.5 0.5 ($w - 1) 47 12 $t.charcoal $t.charcoal
      Add-Text $c $button.label (($w - $textW) / 2) 30 'i500' 16 $t.ivory
    } else {
      Add-Rect $c 0.5 0.5 ($w - 1) 47 12 $t.ivory $t.lineStrong
      Add-Text $c $button.label (($w - $textW) / 2) 30 'i500' 16 $t.charcoal
    }
    Save-Svg $c "btn-$($button.id)-$theme"
  }

  # ── Títulos de sección ──────────────────────────────────────
  foreach ($id in $sections.Keys) {
    $title = $sections[$id]
    $c = New-Canvas 814 56 $title
    Add-Text $c $title 0 36 'b600' 28 $t.charcoal -0.025
    Save-Svg $c "title-$id-$theme"
  }

  # ── Tarjetas de proyecto ────────────────────────────────────
  foreach ($p in $projects) {
    $w = if ($p.wide) { 814 } else { 405 }
    $h = if ($p.wide) { 224 } else { 190 }
    $pad = if ($p.wide) { 36 } else { 24 }
    $c = New-Canvas $w $h "$($p.name). $($p.text) Tecnologías: $($p.tech)."
    $fill = if ($p.wide) { $t.bone } else { $t.ivory }
    $radius = if ($p.wide) { 24 } else { 12 }
    Add-Rect $c 0.5 0.5 ($w - 1) ($h - 1) $radius $fill $t.line
    if ($p.wide) {
      Add-Text $c $p.kicker.ToUpper() $pad 42 'i600' 12 $t.stone 0.09
      Add-Text $c $p.name $pad 92 'b700' 46 $t.charcoal -0.04
      $y = 130; $size = 16
    } else {
      Add-Text $c $p.name $pad 46 'b600' 23 $t.charcoal -0.02
      $y = 80; $size = 14.5
    }
    Add-Text $c '↗' ($w - $pad - (Measure-Text '↗' 'i500' 18)) 44 'i500' 18 $t.clay
    $lines = @(Split-Text $p.text 'i400' $size ($w - 2 * $pad))
    if ($lines.Count -gt 3) { throw "Descripción demasiado larga: $($p.name)" }
    foreach ($line in $lines) { Add-Text $c $line $pad $y 'i400' $size $t.stone; $y += 23 }
    if ((Measure-Text $p.tech 'i500' 12.5) -gt ($w - 2 * $pad)) { throw "Tecnologías demasiado largas: $($p.name)" }
    Add-Rect $c $pad ($h - 50) ($w - 2 * $pad) 1 0 $t.line
    Add-Text $c $p.tech $pad ($h - 22) 'i500' 12.5 $t.charcoal
    Save-Svg $c "project-$($p.id)-$theme"
  }
}
