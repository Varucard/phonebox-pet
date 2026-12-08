# Undoes install.ps1: the page, the shortcut, the pushed value, the startup and desktop shortcuts and the files, the pets and the garden included.
$ErrorActionPreference = 'Stop'
$dest = Join-Path $env:LOCALAPPDATA 'PhoneBoxPet'
if (-not (Test-Path (Join-Path $dest 'common.ps1'))) { 'Not installed.'; exit }
. (Join-Path $dest 'common.ps1')
$s = Get-Settings   # PhoneBox must be running; nothing is removed when it is not
$mine = [regex]::Escape($dest)
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -match "$mine\\(watch|do|window|pet|web)\.ps1" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
if (($s.config.pages | Where-Object { $_.id -eq $PageId -or $_.id -like "$PageId-*" }) -or ($s.config.shortcuts | Where-Object id -eq $DoId)) {
  try { Invoke-RestMethod "$Api/settings/shortcut-icon?id=$DoId" -Method Delete -Headers @{ 'X-Config-Version' = (Get-Settings).version } | Out-Null } catch {}
  $s = Get-Settings
  $s.config.shortcuts = @($s.config.shortcuts | Where-Object id -ne $DoId)
  $s.config.pages = @($s.config.pages | Where-Object { $_.id -ne $PageId -and $_.id -notlike "$PageId-*" })
  Save-Settings $s
}
foreach ($k in @($PushKey) + @($Kinds | ForEach-Object { "$PushKey-$_" })) { try { Invoke-RestMethod "$Api/push/$k" -Method Delete | Out-Null } catch {} }
Remove-Item (Join-Path ([Environment]::GetFolderPath('Startup')) 'PhoneBox Pet.lnk') -ErrorAction SilentlyContinue
Remove-Item (Join-Path ([Environment]::GetFolderPath('Desktop')) 'PhoneBox Pet.lnk') -ErrorAction SilentlyContinue
Remove-Item $dest -Recurse -Force
'Removed.'
