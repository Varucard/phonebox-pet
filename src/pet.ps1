# The same pet, as a command:   pet | pet status | feed | play | clean | name <name> | new [yes]
# Spanish works too:            mascota estado | comer | jugar | limpiar | nombre <nombre> | nueva [si]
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
    '{0} - {1}, {2} - {3}' -f $v.name, $T[$v.stage], $v.age, $T[$(if ($v.mood -eq 'gone') { 'goneMood' } else { $v.mood })]
    if ($v.stage -ne 'egg') {
      '{0,-9} {1}' -f $T.food, (Bar $v.food)
      '{0,-9} {1}' -f $T.fun, (Bar $v.fun)
      '{0,-9} {1}' -f $T.clean, (Bar $v.clean)
    }
  } elseif ($line -match '^(feed|comer|comida|alimentar)$') { Invoke-Pet 'feed' }
  elseif ($line -match '^(play|jugar)$') { Invoke-Pet 'play' }
  elseif ($line -match '^(clean|limpiar|banar|bañar)$') { Invoke-Pet 'clean' }
  elseif ($line -match '^(?:name|nombre)\s+(.+)$') { Rename-Pet $matches[1] }
  elseif ($line -match '^(new|nueva|nuevo)(\s+(yes|si|sí))?$') { Invoke-Pet 'new' -Force:([bool]$matches[2]) }
  else { throw $T.unclear }
} catch { $_.Exception.Message; exit 1 }
