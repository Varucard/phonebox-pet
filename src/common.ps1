# Shared by the watcher, the actions, the command, the window and the installer.
$Base = Split-Path -Parent $PSCommandPath
$Api = 'http://127.0.0.1:8765/api'
$PageId = 'pet-addon'
$PushKey = 'pet-addon'          # one pushed value for each kind: pet-addon-tree, pet-addon-sprout, pet-addon-mushroom
$DoId = 'pet-addon-do'
$Kinds = @('tree', 'sprout', 'mushroom')
$SkyFile = Join-Path $Base 'sky.json'
$GardenFile = Join-Path $Base 'garden.json'
$Lang = 'en'
$langFile = Join-Path $Base 'language.txt'
if (Test-Path $langFile) { $Lang = (Get-Content $langFile -Raw).Trim() }

# How a pet lives. Times are minutes, amounts are points out of 100 per awake hour.
$HatchMin = 10            # a seed sprouts after this long
$ChildDays = 1; $AdultDays = 4
$MatureDays = 21          # days of growth until it gives a seed
$LeafEveryMin = 300       # a dry leaf every 5 awake hours, at most 3
$AsleepRate = 0.3         # asleep it gets thirsty and bored at this rate, and drops no leaves
$EnergyDrain = 3          # energy lost per awake hour: a whole day awake leaves it near half
$NightGain = 20; $NapGain = 40   # energy won per hour asleep at night and in a nap
$LampHours = 3; $LampSun = 85    # the lamp (or the cover, for the mushroom) gives it what the sky does not, for a while
$NightFrom = 23; $NightTo = 7
$LeaveAfterHours = 48     # with no water for this long it dries up
$SkyValidMin = 180        # a weather report from the panel counts for this long
$Species = @{
  tree     = @{ water = 4; fun = 4; grow = 1.0; rain = 6;  sky = @{ sunny = 100; partly = 75; cloudy = 45; rain = 35; day = 70 } }
  sprout   = @{ water = 5; fun = 6; grow = 1.3; rain = 6;  sky = @{ sunny = 100; partly = 80; cloudy = 50; rain = 40; day = 70 } }
  mushroom = @{ water = 6; fun = 4; grow = 1.0; rain = 12; sky = @{ sunny = 45;  partly = 70; cloudy = 95; rain = 100; day = 65 } }
}
$Names = @('Pipo', 'Lolo', 'Tito', 'Fito', 'Moli', 'Kiwi', 'Nina', 'Lula', 'Coco', 'Mora', 'Toto', 'Rulo', 'Chispa', 'Pino', 'Menta',
  'Lima', 'Trébol', 'Bambú', 'Oli', 'Nube', 'Rami', 'Bruno', 'Pancho', 'Lupe', 'Maní', 'Poroto', 'Fideo', 'Tomi', 'Yuyo', 'Ceibo')

$Text = @{
  en = @{ title = 'Pet'; water = 'Water'; sun = 'Sun'; shade = 'Shade'; fun = 'Fun'; energy = 'Energy'
    doWater = 'Water'; play = 'Play'; wash = 'Clean'; sleep = 'Nap'; wake = 'Wake up'; lamp = 'Light'; cover = 'Cover'; plantSeed = 'Plant the seed'; plantNew = 'Plant'
    tree = 'Tree'; sprout = 'Sprout'; mushroom = 'Mushroom'; gen = 'Gen. {0}'; days = '{0} d'; hours = '{0} h'
    seed = 'Seed'; spore = 'Spore'
    treeBaby = 'Sapling'; treeChild = 'Young tree'; treeAdult = 'Tree'
    sproutBaby = 'Baby'; sproutChild = 'Child'; sproutAdult = 'Adult'
    mushroomBaby = 'Button'; mushroomChild = 'Mushroom'; mushroomAdult = 'Big mushroom'
    happy = 'Happy'; ok = 'Fine'; sad = 'Sad'; thirsty = 'Thirsty'; asleep = 'Asleep'; goneMood = 'Dried up'; seedMood = 'Sprouting'
    watered = 'Ahh, water!'; full = 'I have enough water'; played = 'That was fun!'; tired = 'Too tired to play'; tooThirsty = 'Too thirsty to play'
    sleeping = 'Zzz... let me sleep'; napping = 'Zzz... nap time'; woke = 'Good morning!'; night = 'It is night: I sleep until 7'; notSleepy = 'I am not sleepy'
    lampOn = 'Light on for {0} hours'; lampStill = 'The light is on until {0}'; coverOn = 'Covered for {0} hours'; coverStill = 'Covered until {0}'
    washed = 'All clean'; alreadyClean = 'Nothing to clean'; inSeed = 'Still a seed'; sprouted = '{0} sprouted!'
    noSeed = 'No seed yet: it comes after three weeks of growing'; seedReady = '{0} gave a seed!'; planted = '{0} was planted'
    stillHere = '{0} is still here. To plant another {1} anyway: pet new {1} yes'; renamed = 'Now called {0}'; badName = 'A name of 1 to 16 letters'
    thirstyAlert = '{0} is thirsty'; boredAlert = '{0} is bored'; leafAlert = '{0} needs cleaning'; sunAlert = '{0} is short of sun: turn the light on'; shadeAlert = '{0} has too much sun: cover it'
    goneAlert = '{0} dried up: nobody watered it for two days'; goneText = '{0} dried up. Nobody watered it for two days.'
    gardenTitle = 'Garden'; gardenEmpty = 'The garden is empty'; gardenRow = '{0} · {1}, gen. {2} · {3} days · {4}'
    endSeed = 'gave a seed'; endGone = 'dried up'; endMoved = 'moved to the garden'
    pick = 'Plant a new one'; random = 'Random'; rename = 'Rename'; confirmNew = '{0} goes to the garden and a new {1} is planted. Go ahead?'
    notInstalled = 'There is no pet yet: pet new tree, sprout or mushroom'; badSpecies = 'Tree, sprout or mushroom'
    getApp = 'Get the Android app'; phoneTitle = 'On the phone, without PhoneBox'; phoneHint = 'Look after them from the phone browser, on the same Wi-Fi'; phoneTurnOn = 'Turn on'; phoneOff = 'Turn off'
    phoneOn = 'In Chrome on the phone: {0}   PIN {1}'; phoneFirewall = 'If Windows asks, allow it on private networks.'; pinAsk = 'PIN shown in the PhoneBox Pet window on the computer'; pinWrong = 'Wrong PIN'; pinWait = 'Too many tries: wait 10 minutes'
    plantOne = 'Plant a {0}'; emptyText = 'Nobody lives here yet.'; daysShort = '{0} d'; back = 'Back'; noneHere = 'There is no {0}'; which = 'Which one? Add tree, sprout or mushroom'
    unclear = 'Write: status, water, play, clean, light, nap, wake, plant, new <tree|sprout|mushroom> [name], name <name>, garden' }
  es = @{ title = 'Mascota'; water = 'Agua'; sun = 'Sol'; shade = 'Sombra'; fun = 'Ánimo'; energy = 'Energía'
    doWater = 'Regar'; play = 'Jugar'; wash = 'Limpiar'; sleep = 'Siesta'; wake = 'Despertar'; lamp = 'Luz'; cover = 'Tapar'; plantSeed = 'Plantar la semilla'; plantNew = 'Plantar'
    tree = 'Árbol'; sprout = 'Brote'; mushroom = 'Hongo'; gen = 'Gen. {0}'; days = '{0} d'; hours = '{0} h'
    seed = 'Semilla'; spore = 'Espora'
    treeBaby = 'Retoño'; treeChild = 'Arbolito'; treeAdult = 'Árbol'
    sproutBaby = 'Bebé'; sproutChild = 'Chico'; sproutAdult = 'Adulto'
    mushroomBaby = 'Hongito'; mushroomChild = 'Hongo'; mushroomAdult = 'Hongo grande'
    happy = 'Contento'; ok = 'Bien'; sad = 'Triste'; thirsty = 'Con sed'; asleep = 'Durmiendo'; goneMood = 'Se secó'; seedMood = 'Germinando'
    watered = '¡Aah, agüita!'; full = 'Ya tengo agua'; played = '¡Qué divertido!'; tired = 'Estoy cansado para jugar'; tooThirsty = 'Tengo sed para jugar'
    sleeping = 'Zzz... dejame dormir'; napping = 'Zzz... hora de la siesta'; woke = '¡Buen día!'; night = 'Es de noche: duermo hasta las 7'; notSleepy = 'No tengo sueño'
    lampOn = 'Luz prendida por {0} horas'; lampStill = 'Tiene luz hasta las {0}'; coverOn = 'Tapado por {0} horas'; coverStill = 'Está tapado hasta las {0}'
    washed = 'Todo limpio'; alreadyClean = 'No hay nada que limpiar'; inSeed = 'Todavía es una semilla'; sprouted = '¡{0} germinó!'
    noSeed = 'Todavía no dio semilla: llega después de tres semanas creciendo'; seedReady = '¡{0} dio una semilla!'; planted = 'Plantaste a {0}'
    stillHere = '{0} sigue acá. Para plantar otro {1} igual: mascota nueva {1} si'; renamed = 'Ahora se llama {0}'; badName = 'Un nombre de 1 a 16 letras'
    thirstyAlert = '{0} tiene sed'; boredAlert = '{0} se aburre'; leafAlert = 'Hay que limpiar a {0}'; sunAlert = 'A {0} le falta sol: prendele la luz'; shadeAlert = 'A {0} le da mucho sol: tapalo'
    goneAlert = '{0} se secó: nadie lo regó en dos días'; goneText = '{0} se secó. Nadie lo regó en dos días.'
    gardenTitle = 'Jardín'; gardenEmpty = 'El jardín está vacío'; gardenRow = '{0} · {1}, gen. {2} · {3} días · {4}'
    endSeed = 'dio semilla'; endGone = 'se secó'; endMoved = 'se mudó al jardín'
    pick = 'Plantar otra'; random = 'Al azar'; rename = 'Cambiar nombre'; confirmNew = '{0} pasa al jardín y se planta un {1} nuevo. ¿Seguimos?'
    notInstalled = 'Todavía no hay mascotas: mascota nueva arbol, brote u hongo'; badSpecies = 'Árbol, brote u hongo'
    getApp = 'Bajar la app para Android'; phoneTitle = 'En el celular, sin PhoneBox'; phoneHint = 'Cuidalas desde el navegador del celular, en el mismo wifi'; phoneTurnOn = 'Encender'; phoneOff = 'Apagar'
    phoneOn = 'En Chrome del celular: {0}   PIN {1}'; phoneFirewall = 'Si Windows pregunta, permití el acceso en redes privadas.'; pinAsk = 'El PIN que muestra la ventana de PhoneBox Pet en la compu'; pinWrong = 'PIN incorrecto'; pinWait = 'Demasiados intentos: esperá 10 minutos'
    plantOne = 'Plantar un {0}'; emptyText = 'Acá no vive nadie todavía.'; daysShort = '{0} d'; back = 'Volver'; noneHere = 'No hay ningún {0}'; which = '¿Cuál? Agregá arbol, brote u hongo'
    unclear = 'Escribí: estado, regar, jugar, limpiar, luz, siesta, despertar, plantar, nueva <arbol|brote|hongo> [nombre], nombre <nombre>, jardin' }
}
if (-not $Text.ContainsKey($Lang)) { $Lang = 'en' }
$T = $Text[$Lang]

function Now-Ms { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }
function Is-Night([long]$ms) {
  $h = [DateTimeOffset]::FromUnixTimeMilliseconds($ms).ToLocalTime().Hour
  if ($NightFrom -gt $NightTo) { return ($h -ge $NightFrom -or $h -lt $NightTo) }
  return ($h -ge $NightFrom -and $h -lt $NightTo)
}
function Read-Json([string]$file) { if (Test-Path $file) { Get-Content $file -Raw -Encoding UTF8 | ConvertFrom-Json } }
function Write-Json([string]$file, $value) {
  $tmp = "$file.tmp"
  ConvertTo-Json -InputObject $value -Depth 5 | Set-Content $tmp -Encoding UTF8
  # one step, so a reader never finds the file missing; a reader that has it open makes it wait a moment
  for ($i = 0; ; $i++) {
    try { if (Test-Path $file) { [IO.File]::Replace($tmp, $file, [NullString]::Value) } else { [IO.File]::Move($tmp, $file) }; return }
    catch { if ($i -ge 20) { throw }; Start-Sleep -Milliseconds 50 }
  }
}
function State-File([string]$sp) { Join-Path $Base "pet-$sp.json" }
function Get-Garden([string]$sp) { @(Read-Json $GardenFile | ForEach-Object { $_ } | Where-Object { $_ -and (-not $sp -or $_.species -eq $sp) }) }
function Find-Species([string]$s) {
  switch -Regex ($s.Trim().ToLowerInvariant()) {
    '^(tree|arbol|árbol)$' { 'tree' } '^(sprout|brote)$' { 'sprout' } '^(mushroom|hongo)$' { 'mushroom' } default { $null }
  }
}
# A name from the list that no pet has and the garden's last ten do not have, when there is one.
function Get-RandomName {
  $taken = @((Get-Garden | Select-Object -Last 10).name) + @($Kinds | ForEach-Object { (Read-Json (State-File $_)).name })
  $free = @($Names | Where-Object { $taken -notcontains $_ })
  if (-not $free.Count) { $free = $Names }
  $free | Get-Random
}
function New-Pet([string]$name, [string]$kind = 'sprout', [int]$gen = 1) {
  if (-not $name) { $name = Get-RandomName }
  $now = Now-Ms
  @{ name = $name; species = $kind; gen = $gen; born = $now; last = $now; growth = 0.0
     water = 80.0; sun = 70.0; fun = 80.0; energy = 90.0; leaves = 0; leafClock = 0.0; napping = $false; lampUntil = 0
     emptySince = 0; gone = 0; seedReady = $false; hatched = $false; warned = @(); say = ''; sayId = '' }
}
# A pet of the versions before: one pet in pet.json; the first version had food and poops, and was a sprout.
function Move-OldPet {
  $old = Join-Path $Base 'pet.json'
  $o = Read-Json $old
  if (-not $o) { return }
  $p = New-Pet 'x'
  foreach ($q in $o.psobject.Properties) { $p[$q.Name] = $q.Value }
  if (-not ($o.psobject.Properties.Name -contains 'species')) {
    $p.species = 'sprout'; $p.water = [double]$o.food; $p.leaves = [int]$o.poops
    $p.growth = ([long]$o.last - [long]$o.born) / 60000.0
  }
  if ($p.sky) { Write-Json $SkyFile @{ sky = $p.sky; at = [long]$p.skyAt } }
  foreach ($k in 'food', 'poops', 'poopClock', 'sky', 'skyAt') { $p.Remove($k) }
  if (-not (Test-Path (State-File $p.species))) { Write-Pet $p } else { Add-ToGarden $p 'moved' }
  Remove-Item $old
}
function Read-Pet([string]$sp) {
  $o = Read-Json (State-File $sp)
  if (-not $o) { return $null }
  $p = New-Pet 'x' $sp
  foreach ($q in $o.psobject.Properties) { $p[$q.Name] = $q.Value }
  $p.warned = @($p.warned | Where-Object { $_ })
  return $p
}
function Write-Pet($p) { Write-Json (State-File $p.species) $p }
function Remove-Pet([string]$sp) { Remove-Item (State-File $sp) -ErrorAction SilentlyContinue }
# Kinds that have a pet, living or dried up.
function Get-Kinds { @($Kinds | Where-Object { Test-Path (State-File $_) }) }
# One lock at a time around a read, a change and a write, so the watcher and a button never undo each other.
function Lock-Pet([scriptblock]$body) {
  $m = New-Object Threading.Mutex($false, 'PhoneBoxPetState')
  try { $got = $m.WaitOne(10000) } catch [Threading.AbandonedMutexException] { $got = $true }
  if (-not $got) { $m.Dispose(); throw 'PhoneBox Pet is busy; try again in a moment' }
  try { & $body } finally { $m.ReleaseMutex(); $m.Dispose() }
}
function Use-Pet([string]$sp, [scriptblock]$change) {
  Lock-Pet { $p = Read-Pet $sp; if ($p) { Step-Pet $p; $r = & $change $p; Write-Pet $p; $r } }
}
function Get-GrowthDays($p) { [double]$p.growth / 1440.0 }
function Get-Stage($p) {
  $g = [double]$p.growth
  if ($g -lt $HatchMin) { 'seed' } elseif ($g -lt $ChildDays * 1440) { 'baby' } elseif ($g -lt $AdultDays * 1440) { 'child' } else { 'adult' }
}
# What the panel saw of the sky (only while a pet page is shown): night, cloudy, partly, sunny or rain.
function Set-Sky([string]$sky) { Lock-Pet { Write-Json $SkyFile @{ sky = $sky; at = Now-Ms } } }
function Get-Sky($sky, [long]$at) {
  if (Is-Night $at) { return 'night' }
  if ($sky -and $sky.sky -and $sky.sky -ne 'night' -and ($at - [long]$sky.at) -lt $SkyValidMin * 60000) { return $sky.sky }
  return 'day'
}
# Lets the time since the last step pass, ten minutes at a time, so a night or a computer that was off counts right.
function Step-Pet($p) {
  if ($p.gone) { return }
  $sp = $Species[$p.species]; if (-not $sp) { $sp = $Species.sprout }
  $skyNow = Read-Json $SkyFile
  $now = Now-Ms; $at = [long]$p.last
  while ($at -lt $now) {
    $step = [math]::Min(600000, $now - $at); $from = $at; $at += $step
    $h = $step / 3600000.0
    if ([double]$p.growth -lt $HatchMin) { $p.growth = [double]$p.growth + $h * 60; continue }
    $night = Is-Night $at
    if ($night) { $p.napping = $false }
    elseif (Is-Night $from) { $p.energy = 100.0 }   # the night just ended: a whole night's sleep wakes it rested
    $asleep = $night -or $p.napping
    $k = 1.0; if ($asleep) { $k = $AsleepRate }
    $sky = Get-Sky $skyNow $at
    $p.water = [double]$p.water - $sp.water * $h * $k
    if ($sky -eq 'rain') { $p.water = [double]$p.water + $sp.rain * $h }
    $p.water = [math]::Max(0.0, [math]::Min(100.0, [double]$p.water))
    $p.fun = [math]::Max(0.0, [double]$p.fun - ($sp.fun + [int]$p.leaves) * $h * $k)
    if ($asleep) { $g = $NapGain; if ($night) { $g = $NightGain }; $p.energy = [math]::Min(100.0, [double]$p.energy + $g * $h); if ($p.napping -and $p.energy -ge 95) { $p.napping = $false } }
    else { $p.energy = [math]::Max(0.0, [double]$p.energy - $EnergyDrain * $h); if ($p.energy -lt 8) { $p.napping = $true } }
    if ($sky -ne 'night') { $target = $sp.sky[$sky]; if ($at -le [long]$p.lampUntil) { $target = [math]::Max($target, $LampSun) }; $d = [math]::Max(-10 * $h, [math]::Min(10 * $h, $target - [double]$p.sun)); $p.sun = [double]$p.sun + $d }
    if (-not $asleep) {
      $p.leafClock = [double]$p.leafClock + $h * 60
      if ($p.leafClock -ge $LeafEveryMin) { $p.leafClock = 0.0; if ([int]$p.leaves -lt 3) { $p.leaves = [int]$p.leaves + 1 } }
    }
    $rate = 0.3; if ([math]::Min([double]$p.water, [double]$p.fun) -ge 25) { $rate = 1.0 }
    $p.growth = [double]$p.growth + $h * 60 * $rate * $sp.grow
    if ((Get-GrowthDays $p) -ge $MatureDays) { $p.seedReady = $true }
    if ($p.water -le 0) {
      if (-not $p.emptySince) { $p.emptySince = $at }
      elseif ($at - [long]$p.emptySince -ge $LeaveAfterHours * 3600000) { $p.gone = $at; break }
    } else { $p.emptySince = 0 }
  }
  $p.last = $now
}
function Get-Mood($p) {
  if ($p.gone) { return 'gone' }
  if ((Get-Stage $p) -eq 'seed') { return 'seed' }
  if ((Is-Night (Now-Ms)) -or $p.napping) { return 'asleep' }
  if ($p.water -lt 15) { return 'thirsty' }
  $low = @([double]$p.water, [double]$p.fun, [double]$p.sun, [double]$p.energy, (100 - 30 * [int]$p.leaves) | Measure-Object -Minimum).Minimum
  if ($low -ge 55) { 'happy' } elseif ($low -ge 25) { 'ok' } else { 'sad' }
}
function Get-Age($p) {
  $min = ((Now-Ms) - [long]$p.born) / 60000.0
  if ($min -ge 1440) { $T.days -f [math]::Floor($min / 1440) } else { $T.hours -f [math]::Floor($min / 60) }
}
function Get-StageLabel($p) {
  $s = Get-Stage $p
  if ($s -eq 'seed') { if ($p.species -eq 'mushroom') { return $T.spore } else { return $T.seed } }
  $T[$p.species + $s.Substring(0, 1).ToUpper() + $s.Substring(1)]
}
function Say($p, [string]$text) { $p.say = $text; $p.sayId = [guid]::NewGuid().ToString('N') }
function Add-ToGarden($p, [string]$reason) {
  $end = if ($p.gone) { [long]$p.gone } else { Now-Ms }
  $g = @(Get-Garden) + [pscustomobject]@{ name = $p.name; species = $p.species; gen = [int]$p.gen; born = [long]$p.born; ended = $end; reason = $reason }
  Write-Json $GardenFile @($g | Select-Object -Last 300)
}
function Get-SpeciesWord([string]$sp) { $T[$sp].ToLowerInvariant() }
# Plants a new pet of a kind. Without -Force only when there is none of that kind or it dried up; the one there goes to the garden.
function Test-Name([string]$name) { if ($name -and ($name.Length -gt 16 -or $name -match '[<>&"\p{C}]')) { throw $T.badName } }
function New-Planting([string]$kind, [string]$name, [switch]$Force) {
  $name = $name.Trim(); Test-Name $name
  $said = Lock-Pet {
    $p = Read-Pet $kind
    if ($p) { Step-Pet $p }
    if ($p -and -not $p.gone -and -not $Force) { return ($T.stillHere -f $p.name, (Get-SpeciesWord $kind)) }
    if ($p) { Add-ToGarden $p $(if ($p.gone) { 'gone' } else { 'moved' }) }
    $n = New-Pet $name $kind 1
    Say $n ($T.planted -f $n.name); Write-Pet $n
    $T.planted -f $n.name
  }
  Send-Pet $kind; return $said
}
# water, play, clean, light, sleep or seed, for the pet of one kind. Returns what it says.
function Invoke-Pet([string]$sp, [string]$do) {
  if ($Kinds -notcontains $sp) { throw "unknown kind: $sp" }
  if ($do -eq 'seed') {
    $said = Lock-Pet {
      $p = Read-Pet $sp
      if (-not $p) { throw ($T.noneHere -f (Get-SpeciesWord $sp)) }
      Step-Pet $p
      if (-not $p.seedReady -or $p.gone) { Write-Pet $p; return $T.noSeed }
      Add-ToGarden $p 'seed'
      $n = New-Pet '' $p.species ([int]$p.gen + 1)
      Say $n ($T.planted -f $n.name); Write-Pet $n
      $T.planted -f $n.name
    }
    Send-Pet $sp; return $said
  }
  if (-not (Lock-Pet { Test-Path (State-File $sp) })) { throw ($T.noneHere -f (Get-SpeciesWord $sp)) }
  $said = Use-Pet $sp {
    param($p)
    $night = Is-Night (Now-Ms)
    if ($p.gone) { $s = $T.goneText -f $p.name }
    elseif ((Get-Stage $p) -eq 'seed') { $s = $T.inSeed }
    elseif ($do -eq 'water') {
      if ($p.water -ge 90) { $s = $T.full; $p.fun = [math]::Max(0.0, [double]$p.fun - 5) }
      else { $p.water = [math]::Min(100.0, [double]$p.water + 35); $p.emptySince = 0; $s = $T.watered }
    } elseif ($do -eq 'play') {
      if ($night -or $p.napping) { $s = $T.sleeping }
      elseif ($p.energy -lt 15) { $s = $T.tired }
      elseif ($p.water -lt 10) { $s = $T.tooThirsty }
      else { $p.fun = [math]::Min(100.0, [double]$p.fun + 30); $p.energy = [math]::Max(0.0, [double]$p.energy - 12); $p.water = [math]::Max(0.0, [double]$p.water - 4); $s = $T.played }
    } elseif ($do -eq 'clean') {
      if ([int]$p.leaves -eq 0) { $s = $T.alreadyClean } else { $p.leaves = 0; $s = $T.washed }
    } elseif ($do -eq 'light') {
      $lt = $T.lampOn; $lh = $T.lampStill; if ($p.species -eq 'mushroom') { $lt = $T.coverOn; $lh = $T.coverStill }
      if ($night) { $s = $T.night }
      elseif ([long]$p.lampUntil -gt (Now-Ms)) { $s = $lh -f [DateTimeOffset]::FromUnixTimeMilliseconds([long]$p.lampUntil).ToLocalTime().ToString('HH:mm') }
      else { $p.lampUntil = (Now-Ms) + $LampHours * 3600000; $s = $lt -f $LampHours }
    } elseif ($do -eq 'sleep') {
      if ($night) { $s = $T.night }
      elseif ($p.napping) { $p.napping = $false; $s = $T.woke }
      elseif ($p.energy -ge 90) { $s = $T.notSleepy }
      else { $p.napping = $true; $s = $T.napping }
    } else { throw $T.unclear }
    Say $p $s
    $s
  }
  Send-Pet $sp
  return $said
}
function Rename-Pet([string]$sp, [string]$name) {
  $name = $name.Trim()
  if ($name.Length -lt 1 -or $name.Length -gt 16 -or $name -match '[<>&"\p{C}]') { throw $T.badName }
  if (-not (Test-Path (State-File $sp))) { throw ($T.noneHere -f (Get-SpeciesWord $sp)) }
  $null = Use-Pet $sp { param($p) $p.name = $name; Say $p ($T.renamed -f $name); 1 }
  Send-Pet $sp
  return ($T.renamed -f $name)
}
# The garden of one kind as the panel shows it: the last six, oldest first.
function Get-GardenView([string]$sp) {
  @(Get-Garden $sp | Select-Object -Last 6 | ForEach-Object {
    @{ name = $_.name; species = $_.species; gen = [int]$_.gen; reason = $_.reason; days = [int][math]::Floor(([long]$_.ended - [long]$_.born) / 86400000) } })
}
# What the panel and the window show. Nothing here leaves the computer except through PhoneBox to your own phone.
function Get-View($p) {
  $mood = Get-Mood $p
  @{ name = $p.name; species = $p.species; gen = [int]$p.gen; stage = (Get-Stage $p); stageLabel = (Get-StageLabel $p); mood = $mood
     moodLabel = $T[$(switch ($mood) { 'gone' { 'goneMood' } 'seed' { 'seedMood' } default { $mood } })]
     age = (Get-Age $p); days = [int][math]::Floor((Get-GrowthDays $p))
     water = [int][math]::Round([double]$p.water); sun = [int][math]::Round([double]$p.sun); fun = [int][math]::Round([double]$p.fun)
     energy = [int][math]::Round([double]$p.energy); leaves = [int]$p.leaves; napping = [bool]$p.napping; lamp = ([long]$p.lampUntil -gt (Now-Ms)); seedReady = [bool]$p.seedReady
     gone = [bool]$p.gone; say = [string]$p.say; sayId = [string]$p.sayId }
}
# The view of one kind's spot, with its garden; an empty spot when there is no pet of that kind.
function Get-SlotView([string]$sp) {
  $p = Read-Pet $sp
  if ($p) { Step-Pet $p; $v = Get-View $p; $v.title = $p.name; $v.value = $v.moodLabel }
  else { $v = @{ species = $sp; empty = $true; title = $T[$sp]; value = '' } }
  $v.gardenList = @(Get-GardenView $sp); $v.gardenCount = @(Get-Garden $sp).Count
  $v
}
function Send-Pet([string]$sp) { Send-Api "push/$PushKey-$sp" (Get-SlotView $sp) }
function Send-All { foreach ($sp in $Kinds) { try { Send-Pet $sp } catch {} } }
function Send-Api([string]$path, $body) {
  $b = [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $body -Depth 6))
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
# The phone page: web.json holds its port, the PIN to type once and the key the phone keeps after it.
$WebFile = Join-Path $Base 'web.json'
function Get-WebAddress($w) {
  $ip = Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
    ForEach-Object { $_.IPv4Address.IPAddress } | Select-Object -First 1
  if (-not $ip) { $ip = '127.0.0.1' }
  'http://{0}:{1}' -f $ip, $w.port
}
function Start-PhonePage {
  $r = New-Object Security.Cryptography.RNGCryptoServiceProvider
  $b = New-Object byte[] 24; $r.GetBytes($b)
  $pin = ''; foreach ($x in $b[0..5]) { $pin += [string]($x % 10) }
  Write-Json $WebFile @{ port = 8790; pin = $pin; key = ([BitConverter]::ToString($b[6..23]) -replace '-', '').ToLowerInvariant() }
  Start-Process wscript.exe -ArgumentList ('"{0}" web' -f (Join-Path $Base 'hidden.vbs'))
}
function Stop-Web {
  Remove-Item $WebFile -ErrorAction SilentlyContinue
  $mine = [regex]::Escape((Join-Path $Base 'web.ps1'))
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match $mine } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}
# The labels the pet page needs, in the panel's language.
function Get-PageLabels {
  $l = @{}
  foreach ($k in 'water', 'sun', 'shade', 'fun', 'energy', 'doWater', 'play', 'wash', 'sleep', 'wake', 'lamp', 'cover', 'plantSeed', 'plantOne', 'tree', 'sprout', 'mushroom', 'gen', 'daysShort', 'goneText', 'emptyText', 'gardenTitle', 'gardenEmpty', 'back') { $l[$k] = $T[$k] }
  $l
}
# The pet page for one kind. ConvertTo-Json writes <, > and ' as \u escapes, so the labels cannot close the script they are put in.
function Get-PetPage([string]$sp) {
  (Get-Content (Join-Path $Base 'pet.html') -Raw -Encoding UTF8).Replace('@LABELS@', ((Get-PageLabels) | ConvertTo-Json -Compress)).Replace('@SPECIES@', $sp).Replace('@KEY@', $PushKey).Replace('@DOID@', $DoId)
}
# a pet of an older version moves to its kind's file the first time any script runs
if (Test-Path (Join-Path $Base 'pet.json')) { try { Lock-Pet { Move-OldPet } } catch {} }
