# The pets on a phone without PhoneBox: a small web page on this computer's network, turned on in the window.
# The phone types the PIN once and then keeps a key in a cookie; nothing else is served without it.
. (Join-Path (Split-Path -Parent $PSCommandPath) 'common.ps1')
$first = $false
$mutex = New-Object Threading.Mutex($true, 'PhoneBoxPetWeb', [ref]$first)
if (-not $first) { exit }
$w = Read-Json $WebFile
if (-not $w) { exit }
$utf8 = New-Object Text.UTF8Encoding $false
$script:fails = @{}   # wrong PINs, by the address they came from
$listener = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::Any, [int]$w.port)
$listener.Start()

function Send($stream, [int]$code, [string]$type, $body, [string[]]$extra = @()) {
  if ($body -is [string]) { $body = $utf8.GetBytes($body) }
  $reason = @{ 200 = 'OK'; 303 = 'See Other'; 400 = 'Bad Request'; 403 = 'Forbidden'; 404 = 'Not Found'; 429 = 'Too Many Requests' }[$code]
  $head = "HTTP/1.1 $code $reason`r`nContent-Type: $type`r`nContent-Length: $($body.Length)`r`nCache-Control: no-store`r`nX-Content-Type-Options: nosniff`r`nX-Frame-Options: SAMEORIGIN`r`nReferrer-Policy: same-origin`r`nConnection: close`r`n"
  foreach ($h in $extra) { $head += "$h`r`n" }
  $h = $utf8.GetBytes("$head`r`n")
  $stream.Write($h, 0, $h.Length); $stream.Write($body, 0, $body.Length)
}
function Query([string]$q, [string]$name) {
  foreach ($part in ($q -split '&')) { $kv = $part -split '=', 2; if ($kv[0] -eq $name -and $kv.Count -eq 2) { return [uri]::UnescapeDataString($kv[1].Replace('+', ' ')) } }
  ''
}
$htmlHead = '<!doctype html><html lang="' + $Lang + '"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="theme-color" content="#0f172a">' +
  '<link rel="manifest" href="/manifest.json"><link rel="icon" href="/icon.png"><link rel="apple-touch-icon" href="/icon-192.png"><title>' + $T.title + '</title>' +
  '<style>:root{color-scheme:dark}html,body{margin:0;background:#0f172a;color:#eef2f6;font-family:Roboto,"Segoe UI",system-ui,sans-serif}</style>'
$login = $htmlHead + '<style>form{max-width:320px;margin:20vh auto;padding:0 20px;display:flex;flex-direction:column;gap:14px;text-align:center}
input,button{font:600 22px sans-serif;padding:12px;border-radius:12px;border:0}input{text-align:center;letter-spacing:6px;background:#1e293b;color:#fff}
button{background:#0d9488;color:#fff}p{opacity:.8;margin:0}b{color:#f87171}</style><form method="post" action="/login">
<img src="/icon.png" width="96" height="96" style="margin:auto" alt=""><p>' + $T.pinAsk + '</p><b>@ERR@</b>
<input name="pin" inputmode="numeric" pattern="[0-9]{6}" maxlength="6" autocomplete="off" autofocus required><button>OK</button>@APP@</form>'
$login = $login.Replace('@APP@', $(if (Test-Path (Join-Path $Base 'PhoneBoxPet.apk')) { '<a href="/PhoneBoxPet.apk" style="color:#5eead4;margin-top:18px">' + $T.getApp + '</a>' } else { '' }))
# the screen split in three; a tap on a picture makes that one fill the screen, and another brings the three back
$app = $htmlHead + '<style>html,body{height:100%;overflow:hidden}body{display:flex;flex-direction:column}
iframe{display:block;width:100%;flex:1;min-height:0;border:0;border-bottom:1px solid #1e293b;transition:flex .25s}
body.zoom iframe{flex:0;border:0}body.zoom iframe.big{flex:1}</style>' +
  (($Kinds | ForEach-Object { '<iframe id="' + $_ + '" src="/pet?sp=' + $_ + '" title="' + $T[$_] + '"></iframe>' }) -join '') +
  '<script>var frames=document.querySelectorAll("iframe"),busy=false;
function poll(){if(busy||document.hidden)return;busy=true;fetch("/state",{credentials:"same-origin"}).then(function(r){if(r.status===403){location="/";throw 0}return r.json()})
.then(function(j){[].forEach.call(frames,function(f){f.contentWindow.postMessage({pbpet:"state",state:j},location.origin)})}).catch(function(){}).then(function(){busy=false})}
setInterval(poll,5000);document.addEventListener("visibilitychange",poll);
addEventListener("message",function(e){var m=e.data;if(!m||e.origin!==location.origin)return;if(m.pbpet==="poll"){busy=false;poll();return}if(m.pbpet!=="zoom")return;
var f=document.getElementById(m.sp);if(!f)return;var on=!f.classList.contains("big");
[].forEach.call(document.querySelectorAll("iframe"),function(x){x.classList.remove("big")});
document.body.classList.toggle("zoom",on);if(on)f.classList.add("big");
[].forEach.call(frames,function(x){x.contentWindow.postMessage({pbpet:"calm",on:!(on&&x===f)},location.origin)})});
if("serviceWorker"in navigator)navigator.serviceWorker.register("/sw.js").catch(function(){})</script>'
# the frame of one pet: PhoneBox's window.phonebox, here fed by the page around it, which asks for the three at once
$shim = '<script>(function(){var subs={},SP=@SP@,KEY=@KEY@,last=null;function emit(k,v){(subs[k]||[]).forEach(function(f){try{f(v)}catch(e){}})}
var SKY={sunny:[0,1],partly:[2,1],cloudy:[3,1],rain:[63,1],night:[0,0]};
function feed(j){var p={};p[KEY]={data:j.pets[SP]};emit("push",p);if(j.sky!==last){last=j.sky;var s=SKY[j.sky];if(s)emit("weather",{current:{weather_code:s[0],is_day:s[1]}})}}
addEventListener("message",function(e){var m=e.data;if(e.origin!==location.origin||!m)return;if(m.pbpet==="state")feed(m.state);if(m.pbpet==="calm")document.documentElement.classList.toggle("calm",m.on)});
document.documentElement.classList.add("calm");
window.phonebox={on:function(k,f){(subs[k]=subs[k]||[]).push(f)},goto:function(){},zoom:function(){parent.postMessage({pbpet:"zoom",sp:SP},location.origin)},run:function(id,v){if(!(v>0&&v<30))return;
fetch("/do?n="+v,{method:"POST",credentials:"same-origin",headers:{"X-Pet":"1"}}).then(ask,ask)}};function ask(){parent.postMessage({pbpet:"poll"},location.origin)}addEventListener("load",ask)})()</script>'
$shim = $htmlHead.Replace('<link rel="manifest" href="/manifest.json">', '') + '<style>html,body{height:100%;overflow:hidden}</style>' + $shim
$manifest = @{ id = '/'; name = 'PhoneBox Pet'; short_name = $T.title; start_url = '/'; scope = '/'; display = 'standalone'; orientation = 'portrait'; background_color = '#0f172a'; theme_color = '#0f172a'
  icons = @(@{ src = '/icon-192.png'; sizes = '192x192'; type = 'image/png'; purpose = 'any' }, @{ src = '/icon-512.png'; sizes = '512x512'; type = 'image/png'; purpose = 'any' }, @{ src = '/icon-512.png'; sizes = '512x512'; type = 'image/png'; purpose = 'maskable' }) } | ConvertTo-Json -Compress
$icon = [IO.File]::ReadAllBytes((Join-Path $Base 'pet.png'))
$apk = Join-Path $Base 'PhoneBoxPet.apk'   # the Android app, when it was built and copied here
$icons = @{ '/icon-192.png' = [IO.File]::ReadAllBytes((Join-Path $Base 'app-192.png')); '/icon-512.png' = [IO.File]::ReadAllBytes((Join-Path $Base 'app-512.png')) }
# Chrome installs a page as an app only with a service worker; this one just lets every request through
$sw = 'self.addEventListener("install",function(){self.skipWaiting()});self.addEventListener("activate",function(e){e.waitUntil(clients.claim())});self.addEventListener("fetch",function(e){e.respondWith(fetch(e.request))});'
# what the page shows: each kind's spot (a pet or an empty spot, with its garden) and what the sky was like last
function Get-State {
  $pets = @{}; foreach ($sp in $Kinds) { $pets[$sp] = Get-SlotView $sp }
  $s = Read-Json $SkyFile; $sky = ''
  $now = Now-Ms
  if (Is-Night $now) { $sky = 'night' }
  elseif ($s -and $s.sky -and $s.sky -ne 'night' -and [long]$s.at -le $now -and ($now - [long]$s.at) -lt $SkyValidMin * 60000) { $sky = $s.sky }
  ConvertTo-Json -InputObject @{ pets = $pets; sky = $sky } -Depth 6 -Compress
}

function Write-WebLog([string]$what) {
  $f = Join-Path $Base 'web.log'
  if ((Test-Path $f) -and (Get-Item $f).Length -gt 100KB) { Remove-Item $f }
  Add-Content $f ("{0} {1}" -f (Get-Date -Format s), $what) -Encoding UTF8
}
# One request, read whole. Returns $false when the page was turned off in the window.
function Serve($c, [string]$req, [int]$headEnd) {
  $st = $c.GetStream()
  $lines = $req.Substring(0, $headEnd) -split "`r`n"
  $parts = $lines[0] -split ' '; if ($parts.Count -lt 2) { return $true }
  $method = $parts[0]; $target = $parts[1]; $path = ($target -split '\?', 2)[0]; $q = if ($target.Contains('?')) { ($target -split '\?', 2)[1] } else { '' }
  $head = @{}; foreach ($l in $lines[1..($lines.Count - 1)]) { $kv = $l -split ':\s*', 2; if ($kv.Count -eq 2) { $head[$kv[0].ToLowerInvariant()] = $kv[1] } }
  # only addresses, never a name: a web page that points a name of its own at this computer (DNS rebinding) gets nothing
  $hostName = (([string]$head['host']).Trim() -replace ':\d+$', '')
  if ($hostName -notmatch '^(?i)(\d{1,3}(\.\d{1,3}){3}|localhost|\[[0-9a-f:]+\])$') { Send $st 400 'text/plain' ''; return $true }
  $w = Read-Json $WebFile
  if (-not $w) { return $false }
  $ok = [string]$head['cookie'] -match ('(^|;\s*)pbpet=' + [regex]::Escape($w.key) + '(;|$)')
  $ip = $c.Client.RemoteEndPoint.Address.ToString()
  if ($path -eq '/icon.png') { Send $st 200 'image/png' $icon }
  elseif ($icons.ContainsKey($path)) { Send $st 200 'image/png' $icons[$path] }
  elseif ($path -eq '/PhoneBoxPet.apk' -and (Test-Path $apk)) { Send $st 200 'application/vnd.android.package-archive' ([IO.File]::ReadAllBytes($apk)) @('Content-Disposition: attachment; filename="PhoneBoxPet.apk"') }
  elseif ($path -eq '/sw.js') { Send $st 200 'text/javascript; charset=utf-8' $sw @('Service-Worker-Allowed: /') }
  elseif ($path -eq '/manifest.json') { Send $st 200 'application/manifest+json' $manifest }
  elseif ($path -eq '/login' -and $method -eq 'POST') {
    # five wrong PINs from one address lock that address out for 10 minutes; the count forgets after 10 minutes too
    $f = $script:fails[$ip]
    if ($f -and $f.last -lt (Get-Date).AddMinutes(-10)) { $f = $null; $script:fails.Remove($ip) }
    $badOrigin = $false; if ($head['origin']) { try { $badOrigin = ([uri]$head['origin']).Authority -ne $head['host'] } catch { $badOrigin = $true } }
    if ($badOrigin) { Send $st 403 'text/plain' '' }
    elseif ($f -and $f.n -ge 5) { Send $st 429 'text/html; charset=utf-8' $login.Replace('@ERR@', $T.pinWait) }
    elseif ((Query $req.Substring($headEnd + 4) 'pin') -eq $w.pin) {
      $script:fails.Remove($ip)
      Send $st 303 'text/plain' '' @('Location: /', "Set-Cookie: pbpet=$($w.key); Path=/; Max-Age=31536000; HttpOnly; SameSite=Strict")
    } else {
      if (-not $f) { $f = @{ n = 0 }; $script:fails[$ip] = $f }
      $f.n++; $f.last = Get-Date
      Send $st 403 'text/html; charset=utf-8' $login.Replace('@ERR@', $T.pinWrong)
    }
  }
  elseif (-not $ok) { if ($path -eq '/') { Send $st 200 'text/html; charset=utf-8' $login.Replace('@ERR@', '') } else { Send $st 403 'text/plain' '' } }
  elseif ($path -eq '/') { Send $st 200 'text/html; charset=utf-8' $app }
  elseif ($path -eq '/state') { Send $st 200 'application/json' (Get-State) }
  elseif ($path -eq '/pet') {
    $sp = Query $q 'sp'
    if ($Kinds -notcontains $sp) { Send $st 404 'text/plain' '' }
    else { Send $st 200 'text/html; charset=utf-8' ($shim.Replace('@SP@', "'$sp'").Replace('@KEY@', "'$PushKey-$sp'") + (Get-PetPage $sp)) }
  }
  # a button: only from this page's own script (another page cannot add the header without asking first, and is not answered)
  elseif ($path -eq '/do' -and $method -eq 'POST' -and $head['x-pet'] -eq '1') {
    $n = 0; [void][int]::TryParse((Query $q 'n'), [ref]$n)
    if ($n -ge 1 -and $n -lt 30) { & (Join-Path $Base 'do.ps1') -Do $n }
    Send $st 200 'application/json' '{"ok":true}'
  }
  else { Send $st 404 'text/plain' '' }
  $true
}

# Every connection waits in a list until its request is whole, so a phone that opens a connection and says nothing
# (Chrome opens some ahead of time) or says it slowly never makes the others wait; after 10 seconds it is let go.
$pending = New-Object Collections.ArrayList
$on = $true
while ($on) {
  while ($listener.Pending()) {
    $c = $listener.AcceptTcpClient(); $c.SendTimeout = 5000
    [void]$pending.Add(@{ c = $c; buf = (New-Object byte[] 8192); got = 0; at = Get-Date })
    if ($pending.Count -gt 40) { try { $pending[0].c.Close() } catch {}; $pending.RemoveAt(0) }
  }
  $watch = New-Object Collections.ArrayList
  [void]$watch.Add($listener.Server); foreach ($x in $pending) { [void]$watch.Add($x.c.Client) }
  [Net.Sockets.Socket]::Select($watch, $null, $null, 1000000)   # until something arrives, at most a second
  foreach ($x in @($pending)) {
    $done = $false
    try {
      $c = $x.c
      if ($c.Available -gt 0) { $x.got += $c.GetStream().Read($x.buf, $x.got, [math]::Min($c.Available, $x.buf.Length - $x.got)) }
      elseif ($c.Client.Poll(0, [Net.Sockets.SelectMode]::SelectRead)) { $done = $true }   # closed by the phone
      if (-not $done -and $x.got) {
        $req = $utf8.GetString($x.buf, 0, $x.got); $he = $req.IndexOf("`r`n`r`n")
        if ($he -ge 0) {
          $len = if ($req.Substring(0, $he) -match '(?im)^Content-Length:\s*(\d+)') { [math]::Min([int]$matches[1], 1024) } else { 0 }
          if ($x.got -ge $he + 4 + $len -or $x.got -ge $x.buf.Length) { $on = Serve $c $req $he; $done = $true }
        } elseif ($x.got -ge $x.buf.Length) { $done = $true }
      }
      if (((Get-Date) - $x.at).TotalSeconds -gt 10) { $done = $true }
    } catch { Write-WebLog "$_"; $done = $true }
    if ($done) { try { $x.c.Close() } catch {}; $pending.Remove($x) }
    if (-not $on) { break }
  }
  if (-not (Test-Path $WebFile)) { $on = $false }
}
foreach ($x in $pending) { try { $x.c.Close() } catch {} }
$listener.Stop()
