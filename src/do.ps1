# Run by the panel's buttons through a PhoneBox shortcut:
#   1 water, 2 play, 3 clean, 4 nap or wake up, 5 plant the seed,
#   6 a new tree, 7 a new sprout, 8 a new mushroom (only when there is none or it dried up),
#   10 to 14 what the panel sees of the sky: night, cloudy, partly cloudy, sunny, rain.
param([ValidateRange(1, 14)][int]$Do)
. (Join-Path (Split-Path -Parent $PSCommandPath) 'common.ps1')
try {
  if ($Do -le 5) { $null = Invoke-Pet (@('water', 'play', 'clean', 'sleep', 'seed')[$Do - 1]) }
  elseif ($Do -le 8) { $null = New-Planting (@('tree', 'sprout', 'mushroom')[$Do - 6]) '' }
  elseif ($Do -ge 10) { Set-Sky (@('night', 'cloudy', 'partly', 'sunny', 'rain')[$Do - 10]) }
} catch {}
