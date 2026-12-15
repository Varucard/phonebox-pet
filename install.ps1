# Installs for the current Windows user. No administrator rights and no downloads.
param([string]$Language = '', [string]$Name = '', [ValidateSet('tree', 'sprout', 'mushroom')][string]$Kind = 'sprout')
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $PSCommandPath
$dest = Join-Path $env:LOCALAPPDATA 'PhoneBoxPet'
# without -Language a reinstall keeps the language it had; a first install uses English
if (-not $Language) { $lf = Join-Path $dest 'language.txt'; $Language = if ((Test-Path $lf) -and (@('en', 'es') -contains (Get-Content $lf -Raw).Trim())) { (Get-Content $lf -Raw).Trim() } else { 'en' } }
elseif (@('en', 'es') -notcontains $Language) { throw 'Language must be en or es.' }
try { $null = Invoke-RestMethod http://127.0.0.1:8765/api/push -TimeoutSec 5 } catch { throw 'PhoneBox is not running on 127.0.0.1:8765. Start it and try again.' }
New-Item -ItemType Directory -Force $dest | Out-Null
$mine = [regex]::Escape($dest)
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match "$mine\\(watch|web|window)\.ps1" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Copy-Item (Join-Path $here 'src\*') $dest -Force
$apk = Join-Path $here 'android\PhoneBoxPet.apk'; if (Test-Path $apk) { Copy-Item $apk $dest -Force }   # the phone page offers it
Set-Content (Join-Path $dest 'language.txt') $Language -Encoding ASCII
. (Join-Path $dest 'common.ps1')   # also moves a pet of an older version to its kind's file
# pets that already live here stay; a first install plants one
Test-Name $Name.Trim()
if (-not @(Get-Kinds).Count) { $p = New-Pet $Name.Trim() $Kind; Say $p ($T.planted -f $p.name); Write-Pet $p }
# the settings as they were before the first install (a reinstall keeps that copy)
$before = Join-Path $dest 'config-before-install.json'; $cfg = Join-Path $env:APPDATA 'PhoneBox\config.json'
if ((Test-Path $cfg) -and -not (Test-Path $before)) { Copy-Item $cfg $before }
$s = Get-Settings
$changed = $false
$range = @{ min = 1; max = 34; step = 1 }
$sc = $s.config.shortcuts | Where-Object id -eq $DoId
if (-not $sc) {
  $s.config.shortcuts = @(@($s.config.shortcuts) | Where-Object { $_ }) + @{ id = $DoId; label = $T.title; icon = [char]::ConvertFromUtf32(0x1F331); color = '#10b981'; cmd = (Join-Path $env:SystemRoot 'System32\wscript.exe'); args = ('"{0}" do {{value}}' -f (Join-Path $dest 'hidden.vbs')); value = $range }
  $changed = $true
} elseif ([int]$sc.value.max -ne $range.max) { $sc.value = $range; $changed = $true }   # an older install took fewer numbers
# one widget for each kind, side by side; an install of one pet gets the three, and a newer version renews their pages
$widgets = @(0..2 | ForEach-Object { @{ id = "pet-$($Kinds[$_])"; type = 'html'; x = 4 * $_; y = 0; w = 4; h = 6; options = @{ html = (Get-PetPage $Kinds[$_]) } } })
$page = $s.config.pages | Where-Object id -eq $PageId
if (-not $page) {
  $s.config.pages = @(@($s.config.pages) | Where-Object { $_ }) + @{ id = $PageId; title = $T.title; icon = [char]::ConvertFromUtf32(0x1F331); enabled = $true; widgets = $widgets }
  $changed = $true
} elseif (@($page.widgets | Where-Object id -like 'pet-*').Count -ne 3) { $page.widgets = $widgets; $changed = $true }
else {
  foreach ($x in $widgets) { $old = $page.widgets | Where-Object id -eq $x.id; if ($old.options.html -ne $x.options.html) { $old.options.html = $x.options.html; $changed = $true } }
}
# one page for the three: the pages for one pet alone of a version before go away
if ($s.config.pages | Where-Object id -like "$PageId-*") { $s.config.pages = @($s.config.pages | Where-Object id -notlike "$PageId-*"); $changed = $true }
if ($changed) { Save-Settings $s }
try { Invoke-RestMethod "$Api/push/$PushKey" -Method Delete | Out-Null } catch {}   # the one value of an older version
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
Send-All
if (Test-Path $WebFile) { Start-Process wscript.exe -ArgumentList ('"{0}" web' -f (Join-Path $dest 'hidden.vbs')) }   # the phone page, if it was on
'Installed. The Pet page is the last page of the panel, with a spot for a tree, a sprout and a mushroom.'
