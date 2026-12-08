# The same pet, from the computer.
. (Join-Path (Split-Path -Parent $PSCommandPath) 'common.ps1')
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace PB -Name Win -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);'
[Windows.Forms.Application]::EnableVisualStyles()
$v = New-Object Windows.Forms.Form -Property @{ Text = $T.title; ClientSize = '480,590'; StartPosition = 'CenterScreen'; FormBorderStyle = 'FixedSingle'; MaximizeBox = $false; Font = (New-Object Drawing.Font 'Segoe UI', 10) }
$v.Icon = New-Object Drawing.Icon (Join-Path $Base 'pet.ico')
function Put($type, $p, $parent = $v) { $c = New-Object "Windows.Forms.$type" -Property $p; $parent.Controls.Add($c); $c }
$images = @{}; foreach ($s in 'tree', 'sprout', 'mushroom') { $images[$s] = [Drawing.Image]::FromFile((Join-Path $Base "$s.png")) }
$pic = Put PictureBox @{ Location = '12,12'; Size = '128,128'; SizeMode = 'Zoom' }
$name = Put Label @{ Location = '152,10'; Size = '316,30'; Font = (New-Object Drawing.Font 'Segoe UI', 14, ([Drawing.FontStyle]::Bold)) }
$info = Put Label @{ Location = '152,40'; Size = '316,22' }
$bars = @{}; $labels = @{}
$y = 66
foreach ($k in 'water', 'sun', 'fun', 'energy') {
  $labels[$k] = Put Label @{ Text = $T[$k]; Location = "152,$y"; Size = '76,20' }
  $bars[$k] = Put ProgressBar @{ Location = "232,$($y + 2)"; Size = '236,16'; Maximum = 100 }
  $y += 19
}
$buttons = @{}; $x = 12
foreach ($k in @(@('water', $T.doWater), @('play', $T.play), @('clean', $T.wash), @('sleep', $T.sleep))) {
  $buttons[$k[0]] = Put Button @{ Text = $k[1]; Location = "$x,150"; Size = '108,38' }; $x += 116
}
$seed = Put Button @{ Text = $T.plantSeed; Location = '12,194'; Size = '456,34'; Visible = $false; BackColor = [Drawing.Color]::FromArgb(204, 251, 241) }
$msg = Put Label @{ Location = '12,234'; Size = '456,40' }
$box = Put GroupBox @{ Text = $T.pick; Location = '12,276'; Size = '456,104' }
$kind = Put ComboBox @{ Location = '12,26'; Size = '130,26'; DropDownStyle = 'DropDownList' } $box
$kinds = @('tree', 'sprout', 'mushroom'); [void]$kind.Items.AddRange(@($kinds | ForEach-Object { $T[$_] })); $kind.SelectedIndex = 1
$newName = Put TextBox @{ Location = '150,26'; Size = '170,26'; MaxLength = 16 } $box
$dice = Put Button @{ Text = $T.random; Location = '328,24'; Size = '116,30' } $box
$plant = Put Button @{ Text = $T.plantNew; Location = '12,62'; Size = '210,32' } $box
$rename = Put Button @{ Text = $T.rename; Location = '234,62'; Size = '210,32' } $box
$null = Put Label @{ Text = $T.gardenTitle; Location = '12,388'; Size = '456,22'; Font = (New-Object Drawing.Font 'Segoe UI', 10, ([Drawing.FontStyle]::Bold)) }
$garden = Put ListBox @{ Location = '12,412'; Size = '456,140'; IntegralHeight = $false }
$hint = if ($Lang -eq 'es') { 'mascota estado | regar | jugar | limpiar | siesta | plantar | jardin' } else { 'pet status | water | play | clean | nap | plant | garden' }
$null = Put Label @{ Text = $hint; Location = '12,560'; Size = '456,22'; ForeColor = [Drawing.Color]::Gray }
$script:gardenKey = $null
function Refresh-Pet {
  $p = Read-Pet
  if (-not $p) { $name.Text = ''; $info.Text = $T.notInstalled; return }
  Step-Pet $p; $s = Get-View $p
  $pic.Image = $images[$s.species]
  $name.Text = $s.name
  $info.Text = if ($s.gone) { $T.goneMood } else { ($T[$s.species], $s.stageLabel, ($T.gen -f $s.gen), $s.age, $s.moodLabel) -join ' · ' }
  $labels.sun.Text = if ($s.species -eq 'mushroom') { $T.shade } else { $T.sun }
  foreach ($k in 'water', 'sun', 'fun', 'energy') { $bars[$k].Value = [math]::Max(0, [math]::Min(100, [int]$s[$k])) }
  foreach ($b in $buttons.Values) { $b.Enabled = -not $s.gone -and $s.stage -ne 'seed' }
  $buttons.sleep.Text = if ($s.napping) { $T.wake } else { $T.sleep }
  $seed.Visible = $s.seedReady -and -not $s.gone
  if ($s.gone -and -not $msg.Text) { $msg.Text = $T.goneText -f $s.name }
  $g = @(Get-Garden)
  $key = "$($g.Count)"
  if ($key -ne $script:gardenKey) {
    $script:gardenKey = $key; $garden.Items.Clear()
    if (-not $g.Count) { [void]$garden.Items.Add($T.gardenEmpty) }
    foreach ($x in ($g | Sort-Object { [long]$_.ended } -Descending)) {
      $end = switch ($x.reason) { 'seed' { $T.endSeed } 'gone' { $T.endGone } default { $T.endMoved } }
      [void]$garden.Items.Add(($T.gardenRow -f $x.name, $T[$x.species], $x.gen, [math]::Floor(([long]$x.ended - [long]$x.born) / 86400000), $end))
    }
  }
}
function Act([scriptblock]$what) { try { $msg.Text = & $what } catch { $msg.Text = $_.Exception.Message }; Refresh-Pet }
$buttons.water.Add_Click({ Act { Invoke-Pet 'water' } })
$buttons.play.Add_Click({ Act { Invoke-Pet 'play' } })
$buttons.clean.Add_Click({ Act { Invoke-Pet 'clean' } })
$buttons.sleep.Add_Click({ Act { Invoke-Pet 'sleep' } })
$seed.Add_Click({ Act { Invoke-Pet 'seed' } })
$dice.Add_Click({ $newName.Text = Get-RandomName })
$plant.Add_Click({
  $sp = $kinds[$kind.SelectedIndex]; $p = Read-Pet
  if ($p -and -not $p.gone) {
    $ask = [Windows.Forms.MessageBox]::Show(($T.confirmNew -f $p.name, $T[$sp].ToLowerInvariant()), $T.title, 'YesNo', 'Question')
    if ($ask -ne 'Yes') { return }
  }
  Act { New-Planting $sp $newName.Text.Trim() -Force }
  $newName.Clear(); $script:gardenKey = $null; Refresh-Pet
})
$rename.Add_Click({ Act { Rename-Pet $newName.Text }; $newName.Clear() })
$timer = New-Object Windows.Forms.Timer -Property @{ Interval = 5000 }
$timer.Add_Tick({ try { Refresh-Pet } catch {} }); $timer.Start()
# the hidden console's "hide" also applies to the first window, so it is shown again
$v.Add_Shown({ [void][PB.Win]::ShowWindow($v.Handle, 5); $v.Activate() })
Refresh-Pet
[void]$v.ShowDialog()
