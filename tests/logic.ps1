# Offline checks of the pets' logic: copies src to a folder in %TEMP%, never calls PhoneBox, and leaves nothing behind.
# Run: powershell -NoProfile -ExecutionPolicy Bypass -File tests\logic.ps1
$ErrorActionPreference = 'Stop'
$base = Join-Path $env:TEMP ('pbpet-test-' + [guid]::NewGuid().ToString('n').Substring(0, 8))
New-Item -ItemType Directory $base | Out-Null
Copy-Item (Join-Path $PSScriptRoot '..\src\*') $base
Set-Content (Join-Path $base 'language.txt') 'es' -Encoding ASCII
$fail = 0
function Check([string]$what, [bool]$ok) { if ($ok) { "ok   $what" } else { "FAIL $what"; $script:fail++ } }
try {
  # a pet of the first version, in pet.json, before common.ps1 loads
  $now = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
  @{ name = 'Pipo'; species = 'sprout'; gen = 1; born = $now - 7200000; last = $now; growth = 120.0; water = 70.0; sun = 60.0; fun = 80.0; energy = 90.0; leaves = 1; leafClock = 0.0; napping = $false; sky = 'sunny'; skyAt = $now; emptySince = 0; gone = 0; seedReady = $false; hatched = $true; warned = @(); say = ''; sayId = '' } |
    ConvertTo-Json | Set-Content (Join-Path $base 'pet.json') -Encoding UTF8
  . (Join-Path $base 'common.ps1')
  $script:sent = @()
  function Send-Api([string]$path, $body) { $script:sent += $path }
  function Is-Night([long]$ms) { $false }
  Check 'pet.json moved to pet-sprout.json' (-not (Test-Path (Join-Path $base 'pet.json')) -and (Test-Path (State-File 'sprout')))
  $p = Read-Pet 'sprout'
  Check 'Pipo kept, without its old sky field' ($p.name -eq 'Pipo' -and $p.water -eq 70 -and -not $p.ContainsKey('sky'))
  Check 'the sky moved to sky.json' ((Read-Json $SkyFile).sky -eq 'sunny')
  Check 'only the sprout' ((Get-Kinds) -join ',' -eq 'sprout')
  $null = New-Planting 'tree' ''; Check 'a tree next to it' ((Get-Kinds).Count -eq 2 -and (Read-Pet 'sprout').name -eq 'Pipo')
  $null = New-Planting 'mushroom' 'Hongui'; Check 'and a mushroom' ((Get-Kinds).Count -eq 3)
  Check 'a second tree needs yes' ((New-Planting 'tree' '') -like '*sigue*')
  Check 'the names differ' (@(Get-Kinds | ForEach-Object { (Read-Pet $_).name } | Select-Object -Unique).Count -eq 3)
  Check 'water the sprout only' ((Invoke-Pet 'sprout' 'water') -eq $T.watered -and (Read-Pet 'tree').water -lt 81)
  Check 'a seed cannot be watered' ((Invoke-Pet 'tree' 'water') -eq $T.inSeed)
  $v = Get-SlotView 'mushroom'; Check 'slot view of a pet' ($v.name -eq 'Hongui' -and $v.gardenCount -eq 0 -and -not $v.empty)
  Remove-Pet 'tree'; $v = Get-SlotView 'tree'; Check 'an empty spot' ($v.empty -and $v.species -eq 'tree')
  $null = New-Planting 'tree' 'Ceibo'; Check 'plant on the empty spot without yes' ((Read-Pet 'tree').name -eq 'Ceibo')
  $p = Read-Pet 'sprout'; $p.growth = 21 * 1440 + 1; $p.seedReady = $true; Write-Pet $p
  $null = Invoke-Pet 'sprout' 'seed'
  Check 'its seed is the next generation' ((Read-Pet 'sprout').gen -eq 2 -and (Get-Garden 'sprout')[0].name -eq 'Pipo' -and @(Get-Garden 'tree').Count -eq 0)
  $g = @(Get-GardenView 'sprout'); Check 'garden view of the sprout' ($g.Count -eq 1 -and $g[0].name -eq 'Pipo' -and $g[0].reason -eq 'seed')
  $j = ConvertTo-Json -InputObject (Get-SlotView 'sprout') -Depth 6 -Compress; Check 'a garden of one is still a list in JSON' ($j -match '"gardenList":\[')
  # a sky is known and it is day: planting over a living pet steps it with its kind's sky first
  Set-Sky 'sunny'; $p = Read-Pet 'mushroom'; $p.growth = 600.0; Write-Pet $p
  $r = New-Planting 'mushroom' 'Otro' -Force
  Check "plant over a living pet ($r)" ((Read-Pet 'mushroom').name -eq 'Otro' -and (Get-Garden 'mushroom')[0].reason -eq 'moved')
  Set-Sky 'rain'; Check 'sky from the panel' ((Read-Json $SkyFile).sky -eq 'rain')
  $script:sent = @(); Send-All
  Check 'three pushed values' (($script:sent -join ' ') -eq 'push/pet-addon-tree push/pet-addon-sprout push/pet-addon-mushroom')
  $page = Get-PetPage 'mushroom'; Check 'the page of a kind' ($page -match "SPECIES = 'mushroom'" -and $page -notmatch '@LABELS@|@KEY@|@DOID@')
  Check 'an unknown kind is refused' $(try { Invoke-Pet 'cat' 'water'; $false } catch { $true })
  Check 'a name with markup is refused' $(try { Rename-Pet 'tree' '<b>x</b>'; $false } catch { (Read-Pet 'tree').name -eq 'Ceibo' })
} finally {
  Remove-Item $base -Recurse -Force -ErrorAction SilentlyContinue
}
"fails: $fail"
if ($fail) { exit 1 }
