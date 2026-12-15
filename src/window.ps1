# The same pets, from the computer.
. (Join-Path (Split-Path -Parent $PSCommandPath) 'common.ps1')
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace PB -Name Win -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);'
[Windows.Forms.Application]::EnableVisualStyles()
$v = New-Object Windows.Forms.Form -Property @{ Text = $T.title; ClientSize = '480,650'; StartPosition = 'CenterScreen'; FormBorderStyle = 'FixedSingle'; MaximizeBox = $false; Font = (New-Object Drawing.Font 'Segoe UI', 10) }
$v.Icon = New-Object Drawing.Icon (Join-Path $Base 'pet.ico')
function Put($type, $p, $parent = $v) { $c = New-Object "Windows.Forms.$type" -Property $p; $parent.Controls.Add($c); $c }
$images = @{}; foreach ($s in $Kinds) { $images[$s] = [Drawing.Image]::FromStream((New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes((Join-Path $Base "$s.png"))))) }
# one tab for each kind
$tabs = @{}; $x = 12
foreach ($s in $Kinds) {
  $tabs[$s] = Put RadioButton @{ Appearance = 'Button'; Location = "$x,10"; Size = '148,34'; TextAlign = 'MiddleCenter'; Tag = $s }
  $x += 154
}
$script:sp = @(Get-Kinds)[0]; if (-not $script:sp) { $script:sp = 'sprout' }
$tabs[$script:sp].Checked = $true
$pic = Put PictureBox @{ Location = '12,54'; Size = '120,120'; SizeMode = 'Zoom' }
$name = Put Label @{ Location = '144,52'; Size = '324,30'; Font = (New-Object Drawing.Font 'Segoe UI', 14, ([Drawing.FontStyle]::Bold)) }
$info = Put Label @{ Location = '144,82'; Size = '324,22' }
$bars = @{}; $labels = @{}
$y = 106
foreach ($k in 'water', 'sun', 'fun', 'energy') {
  $labels[$k] = Put Label @{ Text = $T[$k]; Location = "144,$y"; Size = '76,19' }
  $bars[$k] = Put ProgressBar @{ Location = "224,$($y + 2)"; Size = '244,15'; Maximum = 100 }
  $y += 18
}
$buttons = @{}; $x = 12
foreach ($k in @(@('water', $T.doWater), @('play', $T.play), @('clean', $T.wash), @('light', $T.lamp), @('sleep', $T.sleep))) {
  $buttons[$k[0]] = Put Button @{ Text = $k[1]; Location = "$x,184"; Size = '84,36' }; $x += 93
}
$seed = Put Button @{ Text = $T.plantSeed; Location = '12,226'; Size = '456,32'; Visible = $false; BackColor = [Drawing.Color]::FromArgb(204, 251, 241) }
$msg = Put Label @{ Location = '12,262'; Size = '456,38' }
$box = Put GroupBox @{ Location = '12,300'; Size = '456,98' }
$newName = Put TextBox @{ Location = '12,26'; Size = '300,26'; MaxLength = 16 } $box
$dice = Put Button @{ Text = $T.random; Location = '320,24'; Size = '124,30' } $box
$plant = Put Button @{ Location = '12,58'; Size = '212,32' } $box
$rename = Put Button @{ Text = $T.rename; Location = '232,58'; Size = '212,32' } $box
$gardenTitle = Put Label @{ Location = '12,404'; Size = '456,22'; Font = (New-Object Drawing.Font 'Segoe UI', 10, ([Drawing.FontStyle]::Bold)) }
$garden = Put ListBox @{ Location = '12,428'; Size = '456,120'; IntegralHeight = $false }
$phone = Put GroupBox @{ Text = $T.phoneTitle; Location = '12,554'; Size = '456,66' }
$phoneText = Put Label @{ Location = '12,22'; Size = '310,40' } $phone
$phoneBtn = Put Button @{ Location = '330,24'; Size = '114,30' } $phone
$hint = if ($Lang -eq 'es') { 'mascota estado | regar | jugar | limpiar | luz | siesta | plantar | jardin' } else { 'pet status | water | play | clean | light | nap | plant | garden' }
$null = Put Label @{ Text = $hint; Location = '12,624'; Size = '456,22'; ForeColor = [Drawing.Color]::Gray }
$script:gardenKey = $null
function Refresh-Pet {
  foreach ($s in $Kinds) { $q = Read-Pet $s; $tabs[$s].Text = if ($q) { '{0} · {1}' -f $T[$s], $q.name } else { $T[$s] } }
  $sp = $script:sp; $p = Read-Pet $sp
  $pic.Image = $images[$sp]
  $box.Text = $T.plantOne -f (Get-SpeciesWord $sp); $plant.Text = $box.Text
  $labels.sun.Text = if ($sp -eq 'mushroom') { $T.shade } else { $T.sun }
  if (-not $p) {
    $name.Text = $T[$sp]; $info.Text = $T.emptyText
    foreach ($k in $bars.Keys) { $bars[$k].Value = 0 }
    foreach ($b in $buttons.Values) { $b.Enabled = $false }
    $seed.Visible = $false; $rename.Enabled = $false
  } else {
    Step-Pet $p; $s = Get-View $p
    $name.Text = $s.name; $rename.Enabled = $true
    $info.Text = if ($s.gone) { $T.goneMood } else { ($s.stageLabel, ($T.gen -f $s.gen), $s.age, $s.moodLabel) -join ' · ' }
    foreach ($k in 'water', 'sun', 'fun', 'energy') { $bars[$k].Value = [math]::Max(0, [math]::Min(100, [int]$s[$k])) }
    foreach ($b in $buttons.Values) { $b.Enabled = -not $s.gone -and $s.stage -ne 'seed' }
    $buttons.sleep.Text = if ($s.napping) { $T.wake } else { $T.sleep }
    $buttons.light.Text = if ($s.species -eq 'mushroom') { $T.cover } else { $T.lamp }
    $seed.Visible = $s.seedReady -and -not $s.gone
  }
  $g = @(Get-Garden $sp)
  $gardenTitle.Text = '{0} · {1} ({2})' -f $T.gardenTitle, $T[$sp], $g.Count
  $key = "$sp|" + (($g | ForEach-Object { '{0}|{1}|{2}|{3}' -f $_.name, $_.gen, $_.ended, $_.reason }) -join ';')
  if ($key -ne $script:gardenKey) {
    $script:gardenKey = $key; $garden.Items.Clear()
    if (-not $g.Count) { [void]$garden.Items.Add($T.gardenEmpty) }
    foreach ($x in ($g | Sort-Object { [long]$_.ended } -Descending)) {
      $end = switch ($x.reason) { 'seed' { $T.endSeed } 'gone' { $T.endGone } default { $T.endMoved } }
      [void]$garden.Items.Add(($T.gardenRow -f $x.name, $T[$x.species], $x.gen, [math]::Floor(([long]$x.ended - [long]$x.born) / 86400000), $end))
    }
  }
  $w = Read-Json (Join-Path $Base 'web.json')
  if ($w) {
    # looking up the address is slow: once per window, not on every refresh
    if (-not $script:address) { $script:address = Get-WebAddress $w }
    $phoneText.Text = $T.phoneOn -f $script:address, $w.pin; $phoneBtn.Text = $T.phoneOff
  }
  else { $phoneText.Text = $T.phoneHint; $phoneBtn.Text = $T.phoneTurnOn }
}
function Act([scriptblock]$what) { try { $msg.Text = (@(& $what) -join '  ') } catch { $msg.Text = $_.Exception.Message }; Refresh-Pet }
foreach ($s in $Kinds) { $tabs[$s].Add_CheckedChanged({ param($o) if ($o.Checked) { $script:sp = $o.Tag; $msg.Text = ''; Refresh-Pet } }) }
$buttons.water.Add_Click({ Act { Invoke-Pet $script:sp 'water' } })
$buttons.play.Add_Click({ Act { Invoke-Pet $script:sp 'play' } })
$buttons.clean.Add_Click({ Act { Invoke-Pet $script:sp 'clean' } })
$buttons.light.Add_Click({ Act { Invoke-Pet $script:sp 'light' } })
$buttons.sleep.Add_Click({ Act { Invoke-Pet $script:sp 'sleep' } })
$seed.Add_Click({ Act { Invoke-Pet $script:sp 'seed' } })
$dice.Add_Click({ $newName.Text = Get-RandomName })
$plant.Add_Click({
  $sp = $script:sp; $p = Read-Pet $sp
  if ($p -and -not $p.gone) {
    $ask = [Windows.Forms.MessageBox]::Show(($T.confirmNew -f $p.name, (Get-SpeciesWord $sp)), $T.title, 'YesNo', 'Question')
    if ($ask -ne 'Yes') { return }
  }
  Act { New-Planting $sp $newName.Text -Force }
  $newName.Clear()
})
$rename.Add_Click({ Act { Rename-Pet $script:sp $newName.Text }; $newName.Clear() })
$phoneBtn.Add_Click({
  $f = Join-Path $Base 'web.json'
  $script:address = $null
  if (Test-Path $f) { Stop-Web; $msg.Text = '' }
  else { Start-PhonePage; $msg.Text = $T.phoneFirewall }
  Refresh-Pet
})
$timer = New-Object Windows.Forms.Timer -Property @{ Interval = 5000 }
$timer.Add_Tick({ try { Refresh-Pet } catch {} }); $timer.Start()
# the hidden console's "hide" also applies to the first window, so it is shown again
$v.Add_Shown({ [void][PB.Win]::ShowWindow($v.Handle, 5); $v.Activate() })
Refresh-Pet
[void]$v.ShowDialog()
