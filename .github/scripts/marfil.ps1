# Sistema «Marfil» para los SVG del perfil: tokens y utilidades de dibujo.
# Los valores salen de css/tokens.css del portfolio (claro y «Marfil de noche»).
#
# Color        claro     oscuro    uso
# ivory        #FAF7F2   #1A1714   fondo
# bone         #F1ECE4   #231F1B   superficies
# sand         #E8E1D6   #2E2924   pistas y hover
# line         #DDD5C8   #3A342E   filetes
# lineStrong   #8A8176   #7D746A   contorno de controles
# charcoal     #24201C   #F1ECE4   texto y botón primario
# stone        #5E564D   #B8AFA3   texto secundario
# clay         #A94A2A   #E08A66   único acento
#
# Tipografía: Bricolage Grotesque (titulares, tracking negativo) e Inter (texto).
# Radios: 8 / 12 / 24. Espaciado: escala de 4. Filetes de 1 px.
# Sin sombras ni degradados.
#
# Los SVG se ven en GitHub como <img> y no pueden cargar fuentes: el texto se
# dibuja con trazados tomados de glyphs.json.

$ErrorActionPreference = 'Stop'
$Inv = [Globalization.CultureInfo]::InvariantCulture

$Themes = [ordered]@{
  light = @{ ivory = '#FAF7F2'; bone = '#F1ECE4'; sand = '#E8E1D6'; line = '#DDD5C8'; lineStrong = '#8A8176'; charcoal = '#24201C'; stone = '#5E564D'; clay = '#A94A2A' }
  dark  = @{ ivory = '#1A1714'; bone = '#231F1B'; sand = '#2E2924'; line = '#3A342E'; lineStrong = '#7D746A'; charcoal = '#F1ECE4'; stone = '#B8AFA3'; clay = '#E08A66' }
}

$Glyphs = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'glyphs.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$AssetsDir = Join-Path $PSScriptRoot '../../assets'

function Format-Number([double]$n) { [Math]::Round($n, 4).ToString($Inv) }

function ConvertTo-XmlText([string]$s) { [Security.SecurityElement]::Escape($s) }

# Ancho en píxeles de un texto. $Track es el interletraje en em.
function Measure-Text([string]$Text, [string]$Font, [double]$Size, [double]$Track = 0) {
  $units = 0.0
  foreach ($c in $Text.ToCharArray()) {
    $g = $Glyphs.$Font."$([int]$c)"
    if ($null -eq $g) { $g = $Glyphs.$Font.'63' }
    $units += $g[0] + $Track * 1000
  }
  $units * $Size / 1000
}

# Parte un texto en líneas que caben en $Width.
function Split-Text([string]$Text, [string]$Font, [double]$Size, [double]$Width) {
  $lines = @(); $current = ''
  foreach ($word in ($Text -split ' ')) {
    $try = if ($current) { "$current $word" } else { $word }
    if ($current -and (Measure-Text $try $Font $Size) -gt $Width) { $lines += $current; $current = $word }
    else { $current = $try }
  }
  $lines + $current
}

function New-Canvas([int]$Width, [int]$Height, [string]$Label) {
  @{ Width = $Width; Height = $Height; Label = $Label; Style = ''
     Defs = [ordered]@{}; Body = New-Object Text.StringBuilder }
}

function Add-Raw($Canvas, [string]$Xml) { [void]$Canvas.Body.Append($Xml) }

# Escribe texto como trazados. ($X, $Y) es el inicio de la línea base.
function Add-Text($Canvas, [string]$Text, [double]$X, [double]$Y, [string]$Font, [double]$Size, [string]$Fill, [double]$Track = 0, [string]$Class = '') {
  $uses = New-Object Text.StringBuilder
  $pen = 0.0
  foreach ($c in $Text.ToCharArray()) {
    $code = [int]$c
    $g = $Glyphs.$Font."$code"
    if ($null -eq $g) { $code = 63; $g = $Glyphs.$Font.'63' }
    if ($g[1]) {
      $id = "$Font-$code"
      $Canvas.Defs[$id] = $g[1]
      [void]$uses.Append("<use href=`"#$id`" x=`"$(Format-Number $pen)`"/>")
    }
    $pen += $g[0] + $Track * 1000
  }
  $group = "<g fill=`"$Fill`" transform=`"translate($(Format-Number $X) $(Format-Number $Y)) scale($(Format-Number ($Size / 1000)))`">$uses</g>"
  if ($Class) { $group = "<g class=`"$Class`">$group</g>" }
  Add-Raw $Canvas $group
}

function Add-Rect($Canvas, [double]$X, [double]$Y, [double]$W, [double]$H, [double]$R, [string]$Fill, [string]$Stroke = '') {
  $s = if ($Stroke) { " stroke=`"$Stroke`"" } else { '' }
  Add-Raw $Canvas "<rect x=`"$(Format-Number $X)`" y=`"$(Format-Number $Y)`" width=`"$(Format-Number $W)`" height=`"$(Format-Number $H)`" rx=`"$(Format-Number $R)`" fill=`"$Fill`"$s/>"
}

function Save-Svg($Canvas, [string]$Name) {
  $label = ConvertTo-XmlText $Canvas.Label
  $svg = New-Object Text.StringBuilder
  [void]$svg.Append("<svg xmlns=`"http://www.w3.org/2000/svg`" width=`"$($Canvas.Width)`" height=`"$($Canvas.Height)`" viewBox=`"0 0 $($Canvas.Width) $($Canvas.Height)`" role=`"img`" aria-label=`"$label`">")
  [void]$svg.Append("<title>$label</title>")
  if ($Canvas.Style) { [void]$svg.Append("<style>$($Canvas.Style)</style>") }
  [void]$svg.Append('<defs>')
  foreach ($id in $Canvas.Defs.Keys) { [void]$svg.Append("<path id=`"$id`" d=`"$($Canvas.Defs[$id])`"/>") }
  [void]$svg.Append('</defs>')
  [void]$svg.Append($Canvas.Body.ToString())
  [void]$svg.Append("</svg>`n")
  [IO.File]::WriteAllText((Join-Path $AssetsDir "$Name.svg"), $svg.ToString())
}
