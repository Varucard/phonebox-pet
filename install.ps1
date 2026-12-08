# Installs for the current Windows user. No administrator rights and no downloads.
param([ValidateSet('en', 'es')][string]$Language = 'en', [string]$Name = '', [ValidateSet('tree', 'sprout', 'mushroom')][string]$Kind = 'sprout')
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $PSCommandPath
$dest = Join-Path $env:LOCALAPPDATA 'PhoneBoxPet'
try { $null = Invoke-RestMethod http://127.0.0.1:8765/api/push -TimeoutSec 5 } catch { throw 'PhoneBox is not running on 127.0.0.1:8765. Start it and try again.' }
New-Item -ItemType Directory -Force $dest | Out-Null
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match ([regex]::Escape($dest) + '\\watch\.ps1') } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Copy-Item (Join-Path $here 'src\*') $dest -Force -Exclude 'pet.html'
Set-Content (Join-Path $dest 'language.txt') $Language -Encoding ASCII
. (Join-Path $dest 'common.ps1')
# a pet that already lives here stays; a first install lays an egg
if (-not (Test-Path $StateFile)) { $p = New-Pet $Name $Kind; Say $p ($T.planted -f $p.name); Write-Pet $p }
Copy-Item (Join-Path $env:APPDATA 'PhoneBox\config.json') (Join-Path $dest 'config-before-install.json') -Force
$labels = @{}
foreach ($k in 'water', 'sun', 'shade', 'fun', 'energy', 'doWater', 'play', 'wash', 'sleep', 'wake', 'plantSeed', 'plantNew', 'tree', 'sprout', 'mushroom', 'gen', 'goneText') { $labels[$k] = $T[$k] }
# ConvertTo-Json writes <, > and ' as \u escapes, so the labels cannot close the script they are put in
$html = (Get-Content (Join-Path $here 'src\pet.html') -Raw -Encoding UTF8).Replace('@LABELS@', ($labels | ConvertTo-Json -Compress)).Replace('@KEY@', $PushKey).Replace('@DOID@', $DoId)
$s = Get-Settings
$changed = $false
$range = @{ min = 1; max = 14; step = 1 }
$sc = $s.config.shortcuts | Where-Object id -eq $DoId
if (-not $sc) {
  $s.config.shortcuts = @($s.config.shortcuts) + @{ id = $DoId; label = $T.title; icon = [char]::ConvertFromUtf32(0x1F331); color = '#10b981'; cmd = (Join-Path $env:SystemRoot 'System32\wscript.exe'); args = ('"{0}" do {{value}}' -f (Join-Path $dest 'hidden.vbs')); value = $range }
  $changed = $true
} elseif ([int]$sc.value.max -ne $range.max) { $sc.value = $range; $changed = $true }   # an older install took fewer numbers
# an older install: only the widget is renewed, the page keeps its layout
$mine = ($s.config.pages | Where-Object id -eq $PageId).widgets | Where-Object id -eq 'pet'
if ($mine -and $mine.options.html -ne $html) { $mine.options.html = $html; $changed = $true }
if (-not ($s.config.pages | Where-Object id -eq $PageId)) {
  $page = @{ id = $PageId; title = $T.title; icon = [char]::ConvertFromUtf32(0x1F331); enabled = $true; widgets = @(
    @{ id = 'pet'; type = 'html'; x = 0; y = 0; w = 12; h = 6; options = @{ html = $html } }) }
  $s.config.pages = @($s.config.pages) + $page
  $changed = $true
}
if ($changed) { Save-Settings $s }
# PhoneBox shows a program's own icon over the emoji, and wscript.exe has one: the shortcut gets the pet's picture
$v = (Get-Settings).version
Invoke-RestMethod "$Api/settings/shortcut-icon?id=$DoId" -Method Post -ContentType 'image/png' -Headers @{ 'X-Config-Version' = $v } -Body ([IO.File]::ReadAllBytes((Join-Path $dest 'pet.png'))) -TimeoutSec 10 | Out-Null
$lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'PhoneBox Pet.lnk'
$k = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
$k.TargetPath = Join-Path $env:SystemRoot 'System32\wscript.exe'; $k.Arguments = '"{0}"' -f (Join-Path $dest 'hidden.vbs'); $k.WorkingDirectory = $dest; $k.Save()
Start-Process $lnk
$k = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'PhoneBox Pet.lnk'))
$k.TargetPath = Join-Path $env:SystemRoot 'System32\wscript.exe'; $k.Arguments = '"{0}" window' -f (Join-Path $dest 'hidden.vbs'); $k.WorkingDirectory = $dest
$k.IconLocation = Join-Path $dest 'pet.ico'; $k.Save()
Send-Pet
'Installed. The Pet page is the last page of the panel; a new seed sprouts in 10 minutes.'
