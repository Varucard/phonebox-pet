# The same pet, from the computer.
. (Join-Path (Split-Path -Parent $PSCommandPath) 'common.ps1')
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace PB -Name Win -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);'
[Windows.Forms.Application]::EnableVisualStyles()
$v = New-Object Windows.Forms.Form -Property @{ Text = $T.title; ClientSize = '420,330'; StartPosition = 'CenterScreen'; FormBorderStyle = 'FixedSingle'; MaximizeBox = $false; Font = (New-Object Drawing.Font 'Segoe UI', 10) }
$v.Icon = New-Object Drawing.Icon (Join-Path $Base 'pet.ico')
function Put($type, $p) { $c = New-Object "Windows.Forms.$type" -Property $p; $v.Controls.Add($c); $c }
$pic = Put PictureBox @{ Location = '12,12'; Size = '128,128'; SizeMode = 'Zoom'; Image = [Drawing.Image]::FromFile((Join-Path $Base 'pet.png')) }
$name = Put Label @{ Location = '152,14'; Size = '256,30'; Font = (New-Object Drawing.Font 'Segoe UI', 14, ([Drawing.FontStyle]::Bold)) }
$info = Put Label @{ Location = '152,46'; Size = '256,24' }
$bars = @{}
$y = 76
foreach ($k in 'food', 'fun', 'clean') {
  $null = Put Label @{ Text = $T[$k]; Location = "152,$y"; Size = '80,22' }
  $bars[$k] = Put ProgressBar @{ Location = "236,$($y + 2)"; Size = '172,18'; Maximum = 100 }
  $y += 24
}
$feed = Put Button @{ Text = $T.feed; Location = '12,156'; Size = '126,40' }
$play = Put Button @{ Text = $T.play; Location = '147,156'; Size = '126,40' }
$wash = Put Button @{ Text = $T.wash; Location = '282,156'; Size = '126,40' }
$again = Put Button @{ Text = $T.again; Location = '12,156'; Size = '396,40'; Visible = $false }
$msg = Put Label @{ Location = '12,206'; Size = '396,48' }
$null = Put Label @{ Text = 'mascota estado | comer | jugar | limpiar | nombre <nombre>'; Location = '12,290'; Size = '396,24'; ForeColor = [Drawing.Color]::Gray }
if ($Lang -ne 'es') { $v.Controls[$v.Controls.Count - 1].Text = 'pet status | feed | play | clean | name <name>' }
function Refresh-Pet {
  $p = Read-Pet
  if (-not $p) { $name.Text = ''; $info.Text = $T.notInstalled; return }
  Step-Pet $p; $s = Get-View $p
  $name.Text = $s.name
  $mood = if ($s.mood -eq 'gone') { 'goneMood' } else { $s.mood }
  $info.Text = if ($s.gone) { $T.goneMood } elseif ($s.stage -eq 'egg') { '{0} · {1}' -f $T.egg, $s.age } else { '{0} · {1} · {2}' -f $T[$s.stage], $s.age, $T[$mood] }
  foreach ($k in 'food', 'fun', 'clean') { $bars[$k].Value = [math]::Max(0, [math]::Min(100, [int]$s[$k])) }
  foreach ($b in $feed, $play, $wash) { $b.Visible = -not $s.gone; $b.Enabled = $s.stage -ne 'egg' }
  $again.Visible = $s.gone
  if ($s.gone -and -not $msg.Text) { $msg.Text = $T.goneText -f $s.name }
}
function Act([string]$do) { try { $msg.Text = Invoke-Pet $do } catch { $msg.Text = $_.Exception.Message }; Refresh-Pet }
$feed.Add_Click({ Act 'feed' }); $play.Add_Click({ Act 'play' }); $wash.Add_Click({ Act 'clean' }); $again.Add_Click({ $msg.Text = ''; Act 'new' })
$timer = New-Object Windows.Forms.Timer -Property @{ Interval = 5000 }
$timer.Add_Tick({ try { Refresh-Pet } catch {} }); $timer.Start()
# the hidden console's "hide" also applies to the first window, so it is shown again
$v.Add_Shown({ [void][PB.Win]::ShowWindow($v.Handle, 5); $v.Activate() })
Refresh-Pet
[void]$v.ShowDialog()
