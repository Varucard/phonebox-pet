# The same pets, as a command. Without a kind an action goes to every pet there is:
#   pet | status | water | play | clean | light | nap | wake | plant  [tree|sprout|mushroom]
#   pet new <tree|sprout|mushroom> [name] [yes] | name <kind> <name> | garden [kind]
# Spanish works too:
#   mascota | estado | regar | jugar | limpiar | siesta | despertar | plantar  [arbol|brote|hongo]
#   mascota nueva <arbol|brote|hongo> [nombre] [si] | nombre <especie> <nombre> | jardin [especie]
$Words = @($args | ForEach-Object { [string]$_ })
. (Join-Path (Split-Path -Parent $PSCommandPath) 'common.ps1')
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
$line = ($Words -join ' ').Trim()
function Bar([int]$v) { ('#' * [math]::Round($v / 10)).PadRight(10, '.') + (' {0,3}' -f $v) }
# the kind named at the end of the line, or every kind with a pet
function Targets([string]$rest) {
  if ($rest) { $sp = Find-Species $rest; if (-not $sp) { throw $T.badSpecies }; return , @($sp) }
  $k = @(Get-Kinds); if (-not $k.Count) { throw $T.notInstalled }; , $k
}
function Each([string]$rest, [string]$do) {
  $all = Targets $rest
  foreach ($sp in $all) {
    $p = Read-Pet $sp
    if (-not $p) { $T.noneHere -f (Get-SpeciesWord $sp); continue }
    if ($do -eq 'wake' -and -not $p.napping) { if ($all.Count -eq 1) { $T.woke }; continue }
    if ($do -eq 'sleep' -and $p.napping) { continue }
    $said = Invoke-Pet $sp $(if ($do -eq 'wake') { 'sleep' } else { $do })
    if ($all.Count -gt 1) { '{0}: {1}' -f $p.name, $said } else { $said }
  }
}
try {
  # "pet", "pet status [kind]" or just "pet tree"
  if (-not $line -or $line -match '^(status|estado)(?:\s+(\S+))?$' -or (Find-Species $line)) {
    $first = $true; $rest = if (-not $line) { '' } elseif (Find-Species $line) { $line } else { $matches[2] }
    foreach ($sp in (Targets $rest)) {
      if (-not $first) { '' }; $first = $false
      $p = Read-Pet $sp
      if (-not $p) { $T.noneHere -f (Get-SpeciesWord $sp); continue }
      Step-Pet $p; $v = Get-View $p
      if ($v.gone) { $T.goneText -f $v.name; continue }
      '{0} - {1}, {2} - {3} - {4} - {5}' -f $v.name, $T[$v.species], ($T.gen -f $v.gen), $v.stageLabel, $v.age, $v.moodLabel
      if ($v.stage -ne 'seed') {
        $sunLabel = if ($v.species -eq 'mushroom') { $T.shade } else { $T.sun }
        foreach ($r in @(@($T.water, $v.water), @($sunLabel, $v.sun), @($T.fun, $v.fun), @($T.energy, $v.energy))) { '  {0,-9} {1}' -f $r[0], (Bar $r[1]) }
        if ($v.leaves) { '  ' + [char]::ConvertFromUtf32(0x1F342) * $v.leaves }
        if ($v.seedReady) { '  ' + ($T.seedReady -f $v.name) }
      }
    }
  }
  elseif ($line -match '^(?:water|regar|feed|comer)(?:\s+(\S+))?$') { Each $matches[1] 'water' }
  elseif ($line -match '^(?:play|jugar)(?:\s+(\S+))?$') { Each $matches[1] 'play' }
  elseif ($line -match '^(?:clean|limpiar)(?:\s+(\S+))?$') { Each $matches[1] 'clean' }
  elseif ($line -match '^(?:light|lamp|cover|luz|lampara|lámpara|tapar|sombra)(?:\s+(\S+))?$') { Each $matches[1] 'light' }
  elseif ($line -match '^(?:nap|siesta|dormir)(?:\s+(\S+))?$') { Each $matches[1] 'sleep' }
  elseif ($line -match '^(?:wake|despertar)(?:\s+(\S+))?$') { Each $matches[1] 'wake' }
  elseif ($line -match '^(?:plant|plantar)(?:\s+(\S+))?$') {
    $rest = $matches[1]
    if ($rest) { Invoke-Pet (Targets $rest)[0] 'seed' }
    else {
      $ready = @(Get-Kinds | Where-Object { $p = Read-Pet $_; $p.seedReady -and -not $p.gone })
      if (-not $ready.Count) { $T.noSeed } else { foreach ($sp in $ready) { Invoke-Pet $sp 'seed' } }
    }
  }
  elseif ($line -match '^(?:new|nueva|nuevo)\s+(\S+)(?:\s+(.+?))?$') {
    $sp = Find-Species $matches[1]; if (-not $sp) { throw $T.badSpecies }
    $rest = [string]$matches[2]; $force = $false
    if ($rest -match '^(.*?)\s*\b(yes|si|sí)$') { $force = $true; $rest = $matches[1] }
    New-Planting $sp $rest.Trim() -Force:$force
  }
  elseif ($line -match '^(?:name|nombre)\s+(\S+)\s+(.+)$' -and (Find-Species $matches[1])) { Rename-Pet (Find-Species $matches[1]) $matches[2] }
  elseif ($line -match '^(?:name|nombre)\s+(.+)$') {
    $k = @(Get-Kinds); if ($k.Count -ne 1) { throw $T.which }
    Rename-Pet $k[0] $matches[1]
  }
  elseif ($line -match '^(?:garden|jardin|jardín)(?:\s+(\S+))?$') {
    $sp = if ($matches[1]) { Find-Species $matches[1] } else { '' }
    if ($matches[1] -and -not $sp) { throw $T.badSpecies }
    $g = @(Get-Garden $sp)
    if (-not $g.Count) { $T.gardenEmpty } else {
      foreach ($x in $g) {
        $end = switch ($x.reason) { 'seed' { $T.endSeed } 'gone' { $T.endGone } default { $T.endMoved } }
        $T.gardenRow -f $x.name, $T[$x.species], $x.gen, [math]::Floor(([long]$x.ended - [long]$x.born) / 86400000), $end
      }
    }
  }
  else { throw $T.unclear }
} catch { $_.Exception.Message; exit 1 }
