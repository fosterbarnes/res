# Builds a download button SVG: the btn/blank.svg frame and icon plus a 1- or 2-line label
# drawn as Consolas Bold outlines, sized and placed by the fixed layout rules below.
# Example: .scripts\makeButton.ps1 winX64PortableZip 'x64 portable' '.zip'
param(
    [Parameter(Mandatory)][string]$name,
    [Parameter(Mandatory)][string]$line1,
    [string]$line2,
    [string]$outDir
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not $outDir) { $outDir = "$root\btn" }

# Layout rules, in blank.svg units (canvas 2627.84 x 784).
$_TEXT_LEFT = 55        # inner edge of the purple frame
$_TEXT_RIGHT = 1993     # left edge of the icon box
$_PADDING = 90          # minimum gap between text and frame or icon
$_CENTER_Y = 392        # vertical centre of the frame and icon box
$_SIZE_ONE_LINE = 250   # font size for a one-line label
$_SIZE_TWO_LINES = 210  # font size for a two-line label
$_LINE_PITCH = 1.05     # baseline-to-baseline distance, in font sizes

Add-Type -AssemblyName PresentationCore
$font = [Windows.Media.GlyphTypeface]::new([Uri]'file:///C:/Windows/Fonts/consolab.ttf')
$advance = $font.AdvanceWidths[$font.CharacterToGlyphMap[[int][char]'x']]  # monospace

$lines = @($line1) + @($line2 | Where-Object { $_ })
$longest = ($lines | Measure-Object -Property Length -Maximum).Maximum
$size = if ($lines.Count -eq 1) { $_SIZE_ONE_LINE } else { $_SIZE_TWO_LINES }
$maxWidth = $_TEXT_RIGHT - $_TEXT_LEFT - 2 * $_PADDING
$size = [Math]::Min($size, $maxWidth / ($longest * $advance))  # shrink only when a line is too wide

# The block runs from the cap height of the first line to the baseline of the last one, so
# labels line up the same way whether or not they have descenders.
$pitch = $size * $_LINE_PITCH
$blockHeight = $font.CapsHeight * $size + ($lines.Count - 1) * $pitch
$firstBaseline = $_CENTER_Y - $blockHeight / 2 + $font.CapsHeight * $size
$centerX = ($_TEXT_LEFT + $_TEXT_RIGHT) / 2

$group = [Windows.Media.GeometryGroup]::new()
$group.FillRule = 'Nonzero'
for ($i = 0; $i -lt $lines.Count; $i++) {
    $text = $lines[$i]
    $x = $centerX - $text.Length * $advance * $size / 2
    $baseline = $firstBaseline + $i * $pitch
    foreach ($ch in $text.ToCharArray()) {
        if ($ch -ne ' ') {
            $glyph = $font.GetGlyphOutline($font.CharacterToGlyphMap[[int]$ch], $size, $size)
            $glyph.Transform = [Windows.Media.TranslateTransform]::new($x, $baseline)
            $group.Children.Add($glyph)
        }
        $x += $advance * $size
    }
}
$pathData = [Windows.Media.PathGeometry]::CreateFromGeometry($group).ToString(
    [Globalization.CultureInfo]::InvariantCulture) -replace '^F[01]', ''

$template = Get-Content -LiteralPath "$root\btn\blank.svg" -Raw
$label = "<path`n     style=`"fill:#ffffff;fill-rule:nonzero`"`n     d=`"$pathData`"`n     id=`"label`" /></svg>"
$svg = $template -replace '</svg>\s*$', $label
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$outFile = "$outDir\$name.svg"
[IO.File]::WriteAllText($outFile, $svg, [Text.UTF8Encoding]::new($false))
$outFile
