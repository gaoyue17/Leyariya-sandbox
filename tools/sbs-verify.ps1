<#
Verifies a .sbs exported by the stripe sandbox, using Substance Designer's own command-line tools.

1. Cooks the exported .sbs with sbscooker (proves Designer can load and compile it).
2. Makes a test copy with an extra graph output wired to the replaced node, cooks and renders it.
3. Compares every pixel row (three columns) of the render with the expected stripes.

Expected stripes come from the page:  JSON.stringify(stripeSandbox.exportBands(tileable))
saved to a file, i.e. an array of {a, b, h} with a, b in 0..1 from the top and h = "#rrggbb".

Example:
  .\tools\sbs-verify.ps1 -Sbs .\Lehariya-stripes.sbs -Bands .\bands.json -Graph LH-patterns -Node 1534493718 -NodeOutput 1460956972
#>
param(
  [Parameter(Mandatory)] [string]$Sbs,
  [Parameter(Mandatory)] [string]$Bands,
  [Parameter(Mandatory)] [string]$Graph,
  [Parameter(Mandatory)] [string]$Node,
  [Parameter(Mandatory)] [string]$NodeOutput,
  [int[]]$Pow = @(10, 11),
  [string]$Designer = 'C:\Program Files\Adobe\Adobe Substance 3D Designer'
)
$ErrorActionPreference = 'Stop'
$work = Join-Path ([IO.Path]::GetTempPath()) ('sbs-verify-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Force $work | Out-Null
$pk = "$Designer\resources\packages"

& "$Designer\sbscooker.exe" --inputs (Resolve-Path $Sbs) --output-path $work --includes $pk --quiet
if ($LASTEXITCODE) { throw "sbscooker failed on the export itself (exit $LASTEXITCODE)" }
"cook export: ok"

$n = [IO.File]::ReadAllText((Resolve-Path $Sbs))
$go = '<graphoutput><identifier v="stripes-test"/><uid v="1999999930"/><attributes><label v="stripes-test"/></attributes></graphoutput>'
$gi = $n.IndexOf("<identifier v=`"$Graph`"/>"); if ($gi -lt 0) { throw "graph $Graph not found" }
$gi = $n.IndexOf('<graphOutputs>', $gi) + 14; $n = $n.Insert($gi, $go)
$ob = "<compNode><uid v=`"1999999931`"/><connections><connection><identifier v=`"inputNodeOutput`"/><connRef v=`"$Node`"/><connRefOutput v=`"$NodeOutput`"/></connection></connections><GUILayout><gpos v=`"0 0 0`"/></GUILayout><compImplementation><compOutputBridge><output v=`"1999999930`"/></compOutputBridge></compImplementation></compNode>"
$ci = $n.IndexOf("<compNode><uid v=`"$Node`"/>"); if ($ci -lt 0) { throw "node $Node not found" }
$n = $n.Insert($ci, $ob)
[IO.File]::WriteAllText("$work\t.sbs", $n, (New-Object Text.UTF8Encoding $false))
& "$Designer\sbscooker.exe" --inputs "$work\t.sbs" --output-path $work --includes $pk --quiet
if ($LASTEXITCODE) { throw "sbscooker failed on the test copy (exit $LASTEXITCODE)" }

$bandList = Get-Content -Raw $Bands | ConvertFrom-Json
Add-Type -AssemblyName System.Drawing
$fail = 0
foreach ($p in $Pow) {
  & "$Designer\sbsrender.exe" render --inputs "$work\t.sbsar" --input-graph "pkg://$Graph" --input-graph-output 'stripes-test' --output-path $work --output-name "r$p" --set-value "`$outputsize@$p,$p" --output-format png *> "$work\render$p.log"
  if ($LASTEXITCODE) { throw "sbsrender failed at 2^$p (see $work\render$p.log)" }
  $b = [Drawing.Bitmap]::FromFile("$work\r$p.png"); $N = $b.Height; $bad = 0; $j = 0
  for ($y = 0; $y -lt $N; $y++) {
    $c0 = ($y + 0.5) / $N
    while ($j -lt $bandList.Count - 1 -and $c0 -ge $bandList[$j + 1].a) { $j++ }
    $h = $bandList[$j].h; $e = 1, 3, 5 | % { [Convert]::ToInt32($h.Substring($_, 2), 16) }
    foreach ($x in 0, [int]($N / 2), ($N - 1)) {
      $c = $b.GetPixel($x, $y)
      if ([Math]::Abs($c.R - $e[0]) -gt 1 -or [Math]::Abs($c.G - $e[1]) -gt 1 -or [Math]::Abs($c.B - $e[2]) -gt 1) { $bad++ }
    }
  }
  $b.Dispose()
  "render ${N}px: $bad mismatched of $($N * 3) checked"
  $fail += $bad
}
"work folder: $work"
if ($fail) { exit 1 }
