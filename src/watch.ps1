# Lets time pass for the pets, keeps the panel up to date and says when one needs something. Runs in the background.
. (Join-Path (Split-Path -Parent $PSCommandPath) 'common.ps1')
$first = $false
$mutex = New-Object Threading.Mutex($true, 'PhoneBoxPetAddon', [ref]$first)
if (-not $first) { exit }
function Tell($text, $level) {
  try { Send-Api 'notify' @{ title = $T.title; text = $text; level = $level; seconds = 8; page = $PageId; vibrate = $true } } catch {}
}
# Each need is told once, and again only after it was met.
function Check($p, $key, [bool]$now, $text) {
  $was = $p.warned -contains $key
  if ($now -and -not $was) { $p.warned = @($p.warned) + $key; return $text }
  if (-not $now -and $was) { $p.warned = @($p.warned | Where-Object { $_ -ne $key }) }
}
# the phone page, if it was turned on in the window
function Start-Web {
  if (-not (Test-Path (Join-Path $Base 'web.json'))) { return }
  $mine = [regex]::Escape((Join-Path $Base 'web.ps1'))
  if (Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match $mine }) { return }
  Start-Process wscript.exe -ArgumentList ('"{0}" web' -f (Join-Path $Base 'hidden.vbs'))
}
$lastWeb = Get-Date 0
while ($true) {
  try {
    $script:news = New-Object Collections.ArrayList
    foreach ($sp in (Get-Kinds)) {
      $null = Use-Pet $sp {
        param($p)
        if ($p.gone) { if ($p.warned -notcontains 'gone') { $p.warned = @($p.warned) + 'gone'; [void]$script:news.Add(@(($T.goneAlert -f $p.name), 'error')) }; return }
        $stage = Get-Stage $p
        if ($stage -ne 'seed' -and -not $p.hatched) { $p.hatched = $true; Say $p ($T.sprouted -f $p.name); [void]$script:news.Add(@(($T.sprouted -f $p.name), 'ok')) }
        $msg = Check $p 'seed' ([bool]$p.seedReady) ($T.seedReady -f $p.name)
        if ($msg) { Say $p $msg; [void]$script:news.Add(@($msg, 'ok')) }
        if ($stage -ne 'seed' -and -not (Is-Night (Now-Ms))) {
          foreach ($x in @(@('water', ($p.water -lt 25), $T.thirstyAlert), @('fun', ($p.fun -lt 20), $T.boredAlert), @('leaves', ([int]$p.leaves -ge 2), $T.leafAlert))) {
            $msg = Check $p $x[0] $x[1] ($x[2] -f $p.name)
            if ($msg) { [void]$script:news.Add(@($msg, 'warn')) }
          }
        }
      }
    }
    Send-All
    foreach ($n in $script:news) { Tell $n[0] $n[1] }
    if ($lastWeb -lt (Get-Date).AddMinutes(-5)) { Start-Web; $lastWeb = Get-Date }
  } catch {}
  Start-Sleep 60
}
