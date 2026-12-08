# Shared by the watcher, the actions, the command, the window and the installer.
$Base = Split-Path -Parent $PSCommandPath
$Api = 'http://127.0.0.1:8765/api'
$PageId = 'pet-addon'
$PushKey = 'pet-addon'
$DoId = 'pet-addon-do'
$StateFile = Join-Path $Base 'pet.json'
$Lang = 'en'
$langFile = Join-Path $Base 'language.txt'
if (Test-Path $langFile) { $Lang = (Get-Content $langFile -Raw).Trim() }

# How the pet lives. Times are minutes, amounts are points out of 100, per awake hour.
$HatchMin = 10            # an egg hatches after this long
$ChildDays = 1            # a baby becomes a child after a day
$AdultDays = 4            # and an adult after four
$FoodPerHour = 5          # full to empty in 20 awake hours
$FunPerHour = 5
$PoopEveryMin = 300       # a poop every 5 awake hours, at most 3
$AsleepRate = 0.3         # asleep, it gets hungry and bored at this rate, and does not poop
$NightFrom = 23; $NightTo = 7
$LeaveAfterHours = 48     # with nothing to eat for this long it leaves
$Meal = 35; $Game = 30

$Text = @{
  en = @{ title = 'Pet'; defaultName = 'Pip'; food = 'Food'; fun = 'Fun'; clean = 'Clean'
    feed = 'Feed'; play = 'Play'; wash = 'Clean'; again = 'New egg'
    egg = 'Egg'; baby = 'Baby'; child = 'Child'; adult = 'Adult'; days = '{0} d'; hours = '{0} h'
    happy = 'Happy'; ok = 'Fine'; sad = 'Sad'; hungry = 'Hungry'; asleep = 'Asleep'; goneMood = 'Gone'
    fed = 'Yum!'; full = 'I am full'; played = 'That was fun!'; tooHungry = 'Too hungry to play'; sleeping = 'Zzz... let me sleep'
    washed = 'All clean'; alreadyClean = 'Nothing to clean'; inEgg = 'Still in its egg'; hatched = '{0} hatched!'; newEgg = 'A new egg'
    stillHere = '{0} is still here. To start over: pet new yes'; renamed = 'Now called {0}'; badName = 'A name of 1 to 16 letters'
    hungryAlert = '{0} is hungry'; boredAlert = '{0} is bored'; poopAlert = '{0} needs cleaning'
    goneAlert = '{0} left: nobody fed it for two days'; goneText = '{0} left. Nobody fed it for two days.'
    notInstalled = 'There is no pet yet. Install the add-on.'; unclear = 'Write: status, feed, play, clean, name <name>, new' }
  es = @{ title = 'Mascota'; defaultName = 'Pipo'; food = 'Comida'; fun = 'Ánimo'; clean = 'Limpieza'
    feed = 'Comer'; play = 'Jugar'; wash = 'Limpiar'; again = 'Nuevo huevo'
    egg = 'Huevo'; baby = 'Bebé'; child = 'Chico'; adult = 'Adulto'; days = '{0} d'; hours = '{0} h'
    happy = 'Contento'; ok = 'Bien'; sad = 'Triste'; hungry = 'Con hambre'; asleep = 'Durmiendo'; goneMood = 'Se fue'
    fed = '¡Ñam!'; full = 'Estoy lleno'; played = '¡Qué divertido!'; tooHungry = 'Tengo hambre para jugar'; sleeping = 'Zzz... dejame dormir'
    washed = 'Todo limpio'; alreadyClean = 'No hay nada que limpiar'; inEgg = 'Todavía está en el huevo'; hatched = '¡Nació {0}!'; newEgg = 'Un huevo nuevo'
    stillHere = '{0} sigue acá. Para empezar de cero: mascota nueva si'; renamed = 'Ahora se llama {0}'; badName = 'Un nombre de 1 a 16 letras'
    hungryAlert = '{0} tiene hambre'; boredAlert = '{0} se aburre'; poopAlert = 'Hay que limpiar a {0}'
    goneAlert = '{0} se fue: nadie le dio de comer en dos días'; goneText = '{0} se fue. Nadie le dio de comer en dos días.'
    notInstalled = 'Todavía no hay mascota. Instalá el complemento.'; unclear = 'Escribí: estado, comer, jugar, limpiar, nombre <nombre>, nueva' }
}
if (-not $Text.ContainsKey($Lang)) { $Lang = 'en' }
$T = $Text[$Lang]

function Now-Ms { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }
function Is-Night([long]$ms) {
  $h = [DateTimeOffset]::FromUnixTimeMilliseconds($ms).ToLocalTime().Hour
  if ($NightFrom -gt $NightTo) { return ($h -ge $NightFrom -or $h -lt $NightTo) }
  return ($h -ge $NightFrom -and $h -lt $NightTo)
}
function New-Pet([string]$name) {
  if (-not $name) { $name = $T.defaultName }
  $now = Now-Ms
  @{ name = $name; born = $now; last = $now; food = 80.0; fun = 80.0; poops = 0; poopClock = 0.0; emptySince = 0; gone = 0
     hatched = $false; warned = @(); say = ''; sayId = '' }
}
function Read-Pet {
  if (-not (Test-Path $StateFile)) { return $null }
  $o = Get-Content $StateFile -Raw -Encoding UTF8 | ConvertFrom-Json
  $p = New-Pet ''
  foreach ($q in $o.psobject.Properties) { $p[$q.Name] = $q.Value }
  $p.warned = @($p.warned | Where-Object { $_ })
  return $p
}
function Write-Pet($p) {
  $tmp = "$StateFile.tmp"
  $p | ConvertTo-Json -Depth 5 | Set-Content $tmp -Encoding UTF8
  Move-Item $tmp $StateFile -Force
}
# Runs one lock at a time around a read, a change and a write, so the watcher and a button never undo each other.
function Use-Pet([scriptblock]$change) {
  $m = New-Object Threading.Mutex($false, 'PhoneBoxPetState')
  [void]$m.WaitOne(10000)
  try { $p = Read-Pet; if ($p) { Step-Pet $p; $r = & $change $p; Write-Pet $p; $r } }
  finally { $m.ReleaseMutex(); $m.Dispose() }
}
function Get-AgeMin($p, [long]$at) { ($at - [long]$p.born) / 60000.0 }
function Get-Stage($p) {
  $min = Get-AgeMin $p (Now-Ms)
  if ($min -lt $HatchMin) { 'egg' } elseif ($min -lt $ChildDays * 1440) { 'baby' } elseif ($min -lt $AdultDays * 1440) { 'child' } else { 'adult' }
}
function Get-Clean($p) { [math]::Max(0, 100 - 34 * [int]$p.poops) }
# Lets the time since the last step pass, ten minutes at a time, so a night or a computer that was off counts right.
function Step-Pet($p) {
  if ($p.gone) { return }
  $now = Now-Ms; $at = [long]$p.last
  while ($at -lt $now) {
    $step = [math]::Min(600000, $now - $at); $at += $step
    if ((Get-AgeMin $p $at) -lt $HatchMin) { continue }
    $h = $step / 3600000.0
    $k = 1.0; if (Is-Night $at) { $k = $AsleepRate }
    $p.food = [math]::Max(0.0, [double]$p.food - $FoodPerHour * $h * $k)
    $p.fun = [math]::Max(0.0, [double]$p.fun - ($FunPerHour + [int]$p.poops) * $h * $k)
    if ($k -eq 1.0) {
      $p.poopClock = [double]$p.poopClock + $h * 60
      if ($p.poopClock -ge $PoopEveryMin) { $p.poopClock = 0.0; if ([int]$p.poops -lt 3) { $p.poops = [int]$p.poops + 1 } }
    }
    if ($p.food -le 0) {
      if (-not $p.emptySince) { $p.emptySince = $at }
      elseif ($at - [long]$p.emptySince -ge $LeaveAfterHours * 3600000) { $p.gone = $at; break }
    } else { $p.emptySince = 0 }
  }
  $p.last = $now
}
function Get-Mood($p) {
  if ($p.gone) { return 'gone' }
  $stage = Get-Stage $p
  if ($stage -eq 'egg') { return 'egg' }
  if (Is-Night (Now-Ms)) { return 'asleep' }
  if ($p.food -lt 15) { return 'hungry' }
  $low = [math]::Min([math]::Min([double]$p.food, [double]$p.fun), (Get-Clean $p))
  if ($low -ge 55) { 'happy' } elseif ($low -ge 25) { 'ok' } else { 'sad' }
}
function Get-Age($p) {
  $min = Get-AgeMin $p (Now-Ms)
  if ($min -ge 1440) { $T.days -f [math]::Floor($min / 1440) } else { $T.hours -f [math]::Floor($min / 60) }
}
function Say($p, [string]$text) { $p.say = $text; $p.sayId = [guid]::NewGuid().ToString('N') }
# feed, play, clean or new. Returns what the pet says.
function Invoke-Pet([string]$do, [switch]$Force) {
  if ($do -eq 'new') {
    $m = New-Object Threading.Mutex($false, 'PhoneBoxPetState'); [void]$m.WaitOne(10000)
    try {
      $p = Read-Pet
      if ($p -and -not $p.gone -and -not $Force) { return ($T.stillHere -f $p.name) }
      $name = if ($p) { $p.name } else { '' }
      $n = New-Pet $name; Say $n $T.newEgg; Write-Pet $n
    } finally { $m.ReleaseMutex(); $m.Dispose() }
    Send-Pet; return $T.newEgg
  }
  $said = Use-Pet {
    param($p)
    $stage = Get-Stage $p
    if ($p.gone) { $s = $T.goneText -f $p.name }
    elseif ($stage -eq 'egg') { $s = $T.inEgg }
    elseif ($do -eq 'feed') {
      if ($p.food -ge 95) { $s = $T.full; $p.fun = [math]::Max(0.0, [double]$p.fun - 5) }
      else { $p.food = [math]::Min(100.0, [double]$p.food + $Meal); $p.emptySince = 0; $s = $T.fed }
    } elseif ($do -eq 'play') {
      if (Is-Night (Now-Ms)) { $s = $T.sleeping }
      elseif ($p.food -lt 10) { $s = $T.tooHungry }
      else { $p.fun = [math]::Min(100.0, [double]$p.fun + $Game); $p.food = [math]::Max(0.0, [double]$p.food - 5); $s = $T.played }
    } elseif ($do -eq 'clean') {
      if ([int]$p.poops -eq 0) { $s = $T.alreadyClean } else { $p.poops = 0; $s = $T.washed }
    } else { throw $T.unclear }
    Say $p $s
    $s
  }
  if ($null -eq $said) { throw $T.notInstalled }
  Send-Pet
  return $said
}
function Rename-Pet([string]$name) {
  $name = $name.Trim()
  if ($name.Length -lt 1 -or $name.Length -gt 16 -or $name -match '[<>&"\p{C}]') { throw $T.badName }
  $r = Use-Pet { param($p) $p.name = $name; Say $p ($T.renamed -f $name); 1 }
  if (-not $r) { throw $T.notInstalled }
  Send-Pet
  return ($T.renamed -f $name)
}
# What the panel and the window show. Nothing here leaves the computer except through PhoneBox to your own phone.
function Get-View($p) {
  @{ name = $p.name; stage = (Get-Stage $p); mood = (Get-Mood $p); age = (Get-Age $p)
     food = [int][math]::Round([double]$p.food); fun = [int][math]::Round([double]$p.fun); clean = (Get-Clean $p); poops = [int]$p.poops
     gone = [bool]$p.gone; say = [string]$p.say; sayId = [string]$p.sayId }
}
function Send-Pet {
  $p = Read-Pet
  if (-not $p) { return }
  $v = Get-View $p
  $v.title = $p.name; $v.value = $T[$(if ($v.mood -eq 'gone') { 'goneMood' } else { $v.mood })]
  Send-Api "push/$PushKey" $v
}
function Send-Api([string]$path, $body) {
  $b = [Text.Encoding]::UTF8.GetBytes(($body | ConvertTo-Json -Depth 5))
  Invoke-RestMethod "$Api/$path" -Method Post -ContentType 'application/json' -Body $b -TimeoutSec 10 | Out-Null
}
function Get-Settings {
  $r = Invoke-WebRequest "$Api/settings" -UseBasicParsing -TimeoutSec 10
  @{ version = [string]$r.Headers['X-Config-Version']; config = ([Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json) }
}
function Save-Settings($s) {
  $b = [Text.Encoding]::UTF8.GetBytes(($s.config | ConvertTo-Json -Depth 100 -Compress))
  Invoke-RestMethod "$Api/settings" -Method Put -ContentType 'application/json' -Headers @{ 'X-Config-Version' = $s.version } -Body $b -TimeoutSec 20 | Out-Null
}
