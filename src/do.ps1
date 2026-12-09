# Run by the panel's buttons through a PhoneBox shortcut. For the tree add 0, the sprout 10, the mushroom 20:
#   1 water, 2 play, 3 clean, 4 nap or wake up, 5 plant the seed, 6 plant one where there is none or it dried up, 7 light (cover, for the mushroom).
#   30 to 34: what the panel sees of the sky: night, cloudy, partly cloudy, sunny, rain.
param([ValidateRange(1, 34)][int]$Do)
. (Join-Path (Split-Path -Parent $PSCommandPath) 'common.ps1')
try {
  if ($Do -ge 30) { Set-Sky (@('night', 'cloudy', 'partly', 'sunny', 'rain')[$Do - 30]); exit }
  $sp = $Kinds[[math]::Floor($Do / 10)]; $n = $Do % 10
  if ($n -ge 1 -and $n -le 5) { $null = Invoke-Pet $sp (@('water', 'play', 'clean', 'sleep', 'seed')[$n - 1]) }
  elseif ($n -eq 6) { $null = New-Planting $sp '' }
  elseif ($n -eq 7) { $null = Invoke-Pet $sp 'light' }
} catch {}
