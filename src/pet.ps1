# The same pet, as a command:
#   pet | status | water | play | clean | nap | wake | plant | new <tree|sprout|mushroom> [name] [yes] | name <name> | garden
# Spanish works too:
#   mascota | estado | regar | jugar | limpiar | siesta | despertar | plantar | nueva <arbol|brote|hongo> [nombre] [si] | nombre <nombre> | jardin
$Words = @($args | ForEach-Object { [string]$_ })
. (Join-Path (Split-Path -Parent $PSCommandPath) 'common.ps1')
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
$line = ($Words -join ' ').Trim()
function Bar([int]$v) { ('#' * [math]::Round($v / 10)).PadRight(10, '.') + (' {0,3}' -f $v) }
try {
  if (-not $line -or $line -match '^(status|estado)$') {
    $p = Read-Pet; if (-not $p) { throw $T.notInstalled }
    Step-Pet $p; $v = Get-View $p
    if ($v.gone) { $T.goneText -f $v.name; exit 0 }
    '{0} - {1}, {2} - {3} - {4} - {5}' -f $v.name, $T[$v.species], ($T.gen -f $v.gen), $v.stageLabel, $v.age, $v.moodLabel
    if ($v.stage -ne 'seed') {
      $sunLabel = if ($v.species -eq 'mushroom') { $T.shade } else { $T.sun }
      foreach ($r in @(@($T.water, $v.water), @($sunLabel, $v.sun), @($T.fun, $v.fun), @($T.energy, $v.energy))) { '{0,-9} {1}' -f $r[0], (Bar $r[1]) }
      if ($v.leaves) { [char]::ConvertFromUtf32(0x1F342) * $v.leaves }
      if ($v.seedReady) { $T.seedReady -f $v.name }
    }
  } elseif ($line -match '^(water|regar|feed|comer)$') { Invoke-Pet 'water' }
  elseif ($line -match '^(play|jugar)$') { Invoke-Pet 'play' }
  elseif ($line -match '^(clean|limpiar)$') { Invoke-Pet 'clean' }
  elseif ($line -match '^(nap|siesta|dormir)$') { $p = Read-Pet; if ($p -and $p.napping) { $T.notSleepy } else { Invoke-Pet 'sleep' } }
  elseif ($line -match '^(wake|despertar)$') { $p = Read-Pet; if ($p -and $p.napping) { Invoke-Pet 'sleep' } else { $T.woke } }
  elseif ($line -match '^(plant|plantar)$') { Invoke-Pet 'seed' }
  elseif ($line -match '^(?:new|nueva|nuevo)\s+(\S+)(?:\s+(.+?))?$') {
    $sp = Find-Species $matches[1]; if (-not $sp) { throw $T.badSpecies }
    $rest = [string]$matches[2]; $force = $false
    if ($rest -match '^(.*?)\s*\b(yes|si|sí)$') { $force = $true; $rest = $matches[1] }
    $rest = $rest.Trim()
    if ($rest -and ($rest.Length -gt 16 -or $rest -match '[<>&"\p{C}]')) { throw $T.badName }
    New-Planting $sp $rest -Force:$force
  }
  elseif ($line -match '^(?:name|nombre)\s+(.+)$') { Rename-Pet $matches[1] }
  elseif ($line -match '^(garden|jardin|jardín)$') {
    $g = @(Get-Garden)
    if (-not $g.Count) { $T.gardenEmpty } else {
      foreach ($x in $g) {
        $end = switch ($x.reason) { 'seed' { $T.endSeed } 'gone' { $T.endGone } default { $T.endMoved } }
        $T.gardenRow -f $x.name, $T[$x.species], $x.gen, [math]::Floor(([long]$x.ended - [long]$x.born) / 86400000), $end
      }
    }
  }
  else { throw $T.unclear }
} catch { $_.Exception.Message; exit 1 }
