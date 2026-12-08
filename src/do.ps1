# Run by the panel's buttons through a PhoneBox shortcut: 1 feed, 2 play, 3 clean, 4 a new egg (only once it has left).
param([ValidateRange(1, 4)][int]$Do)
. (Join-Path (Split-Path -Parent $PSCommandPath) 'common.ps1')
try { $null = Invoke-Pet (@('feed', 'play', 'clean', 'new')[$Do - 1]) } catch {}
