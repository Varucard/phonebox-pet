What changed

install.ps1: a reinstall without -Language keeps the language in language.txt. -Language still accepts only en or es. Null shortcuts / pages lists no longer write a leading null.
src/pet.html: the no-weather night sky starts at 23:00, the same as the pet logic.
src/common.ps1: a sky report with a time after now is ignored. A report made before now still covers steps from the past, so catch-up after the computer was off still works. Water when already full no longer lowers Fun. Rename-Pet reads, changes and writes the pet under one lock, so it cannot report success for a pet that is gone.
src/web.ps1: a malformed Origin header gets 403 instead of a dropped connection. The Host check ignores letter case and trims spaces. Get-State no longer returns a stale night sky during the day.
src/window.ps1: the garden list refreshes when any entry changes, not only when the count changes.
tests/logic.ps1: two new checks, for the future sky report and for renaming a missing pet.







# PhoneBox Pet

An unofficial [PhoneBox](https://github.com/ersinkoc/phonebox) add-on for Windows: a small plant creature to look after
on the panel. Grow a **tree**, a **sprout** and a **mushroom**, one of each at a time, side by side: each sprouts from a seed, grows, gets thirsty and bored,
sleeps, and after three weeks gives a seed for its next generation. It lives under the real sky: the panel's own weather
shows as sun, clouds, mist, fog, drizzle, rain, snow, storms or a night sky, and the sun (or the shade, for a mushroom)
and the rain count for it.

Maintained by [Varucard](https://github.com/Varucard). Windows only (Windows PowerShell 5.1).

## Look after it

| Button | What it does |
|---|---|
| **Water** | fills Water a third of the way |
| **Play** | lifts Fun a third of the way; it tires it a little, and a sleeping, tired or very thirsty pet will not play |
| **Clean** | takes the dry leaves away (one falls every 5 hours awake, at most three) |
| **Light** (a mushroom: **Cover**) | three hours of the light it likes, for a run of cloudy days (or of sun, for a mushroom) |
| **Nap** / **Wake up** | a nap fills Energy in about two hours; it also naps on its own when it is worn out. A night's sleep always wakes it at full Energy |
| **Plant the seed** | once it has given one: it goes to the garden and its seed sprouts as the next generation |

- **Water** lasts about a day, **Fun** less, sooner with dry leaves around; **Energy** goes down slowly while awake (about half in a day).
- **Sun** follows the sky the panel sees: up on sunny days, down when it is cloudy. A mushroom has **Shade** instead,
  which likes clouds and rain. Rain waters it, a mushroom most of all. Without weather on the panel the hour of the day
  is used.
- From 23:00 to 7:00 it sleeps: it gets thirsty and bored slower and drops no leaves.
- It grows from a seed (10 minutes) to a baby, a child after a day and an adult after four days, a little slower when it
  is not looked after. The longer it grows the more it fills the scene: vines on a tree, little sprouts around a sprout,
  a family of small mushrooms around a mushroom. After 21 days of growing it gives a seed.
- It shows how it is (happy, fine, sad, thirsty or asleep), and puts a laptop next to it while an AI session on the
  computer is busy.
- PhoneBox tells you once when it is thirsty, bored or needs cleaning (not at night), and again only after you have seen
  to it; and once when it sprouts, has a seed or dries up (at any hour).
- With no water for two days it dries up. Its spot then offers a new one of the same kind.
- Every pet that gave a seed, dried up or made room for another stays in its kind's **garden** (the 🌿 button), with its
  days and generation.
- Time passes while the computer is off, too: when it is back, the hours it was away count.

From the computer, open **PhoneBox Pet** on the desktop: a tab for each kind, the same buttons, a new pet with a name of
your own or a random one, a new name, and that kind's garden. Or use `%LOCALAPPDATA%\PhoneBoxPet\pet.cmd`
(without a kind, the buttons go to every pet):

```text
pet [status] [tree|sprout|mushroom]  how they are
pet water | play | clean | nap | wake [kind]
pet plant [kind]                     plant the seed it gave
pet new tree Lola                    a new one (add "yes" while the one there is still alive; it goes to the garden)
pet name tree Lola
pet garden [kind]
```

Spanish words work too (`estado`, `regar`, `jugar`, `limpiar`, `siesta`, `despertar`, `plantar`, `nueva arbol|brote|hongo`,
`nombre`, `jardin`).

### On a phone without PhoneBox

In the window, **On the phone, without PhoneBox → Turn on** starts a small web page on this computer (port 8790) and
shows its address and a PIN. Open the address in the phone's browser, on the same Wi-Fi, and type the PIN once. The
screen is split in three, one pet each; a tap on a picture makes it fill the screen, and another brings the three back.
With the three on screen the sky stands still, which spares the phone. Windows may ask to let it through the firewall:
allow private networks only. **Turn off** stops it and forgets the PIN and every phone that used it. Notifications
still need PhoneBox.

For an app in the phone's app drawer, without the browser bar, there is a small Android app in `android/` that shows
only this page. Build it before installing (`KEYSTORE_PASS=… android/build.sh`, with JDK 17 and the Android SDK's
platform 35 and build tools 35.0.0); the installer copies it, and the PIN page then offers it as *Get the Android app*
(`/PhoneBoxPet.apk`). It asks once for the computer's address and keeps it; the back button lets you change it.

## Install

PhoneBox must be running on its default port (8765). Read the scripts first, then, in this folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1                          # add -Language es for Spanish
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Language es -Kind tree -Name Ceibo  # a tree called Ceibo
```

Without `-Name` it gets a random one. Run it again after downloading a newer version: the pet, the garden and the page's
layout stay. No administrator rights and no
downloads.

## Remove

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

PhoneBox must be running. It removes everything below, the pets and the garden included. One thing stays: if you
turned the phone page on and let Windows through its firewall, Windows keeps that rule (for `powershell.exe`); remove
it in *Windows Defender Firewall → Allow an app through the firewall* if you want it gone.

## What it does on your computer

- **PhoneBox settings it changes:** adds one page, `pet-addon` (three Custom HTML widgets, one for each kind), and one
  shortcut, `pet-addon-do`, which the page's buttons run with a number (1 to 34, see `do.ps1`), through `PUT /api/settings`. Installing keeps a copy of `config.json` in its folder; that copy can hold your PhoneBox keys, and
  is deleted on removal.
- **What it sends to PhoneBox:** the pet's name, stage, age, mood and needs as the pushed values `pet-addon-tree`, `pet-addon-sprout` and `pet-addon-mushroom` every minute,
  and a notification when it needs something.
- **What the page reads:** the pushed value above, whether an AI session is busy (PhoneBox's own work data) and the
  panel's weather; it tells the add-on only what the sky is like (night, cloudy, partly cloudy, sunny or rain), through
  the same shortcut (30 to 34), at most every half hour unless it changes (only the tree's widget tells it). The
  buttons of one widget go out one at a time; PhoneBox keeps only the last number given to a shortcut within 300 ms,
  so two buttons of two widgets pressed at the same instant can lose the first.
- **Files:** `%LOCALAPPDATA%\PhoneBoxPet`, with the pets in `pet-<kind>.json`, the garden in `garden.json`, the sky in
  `sky.json`, what went wrong in `watch.log` and `web.log` (at most 100 KB each) and, while the phone page is on, its
  port, PIN and key in `web.json`.
- **Windows:** a shortcut in the Startup folder and another on the desktop, and a background PowerShell process (two while the phone page is on).
- **Phone page:** off unless turned on in the window. Then it listens on port 8790 on every network the computer is on,
  as plain HTTP: without the PIN or the key a phone got with it, it serves only the PIN form, its icons, the app
  manifest, an empty service worker and the Android app; five wrong PINs from one device lock that device out for 10
  minutes. It answers only requests addressed to an IP address (not to a name), and the buttons only from its own
  page. Plain HTTP can be watched and changed by anyone on the same network: use it on your home Wi-Fi, not on a
  public one, and install the Android app from it only there.
- **What it sends outside the PC:** nothing of its own; it only calls the local agent on `127.0.0.1`. PhoneBox shows the
  pet on your paired phone.

## Limits

- The computer must be on and you signed in for the notifications; the pet's time counts anyway.
- One pet of each kind at a time.
- Night is fixed from 23:00 to 7:00 (`$NightFrom` and `$NightTo` in `common.ps1`).

## License

[MIT](LICENSE)
