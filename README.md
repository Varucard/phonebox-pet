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
| **Nap** / **Wake up** | a nap fills Energy; it also naps on its own when it is worn out |
| **Plant the seed** | once it has given one: it goes to the garden and its seed sprouts as the next generation |

- **Water** lasts about a day, **Fun** less, sooner with dry leaves around; **Energy** goes down while awake.
- **Sun** follows the sky the panel sees: up on sunny days, down when it is cloudy. A mushroom has **Shade** instead,
  which likes clouds and rain. Rain waters it, a mushroom most of all. Without weather on the panel the hour of the day
  is used.
- From 23:00 to 7:00 it sleeps: it gets thirsty and bored slower and drops no leaves.
- It grows from a seed (10 minutes) to a baby, a child after a day and an adult after four days, a little slower when it
  is not looked after. The longer it grows the more it fills the scene: vines on a tree, little sprouts around a sprout,
  a family of small mushrooms around a mushroom. After 21 days of growing it gives a seed.
- It shows how it is (happy, fine, sad, thirsty or asleep), and puts a laptop next to it while an AI session on the
  computer is busy.
- PhoneBox tells you once when it is thirsty, bored, needs cleaning or has a seed (not at night), and again only after
  you have seen to it.
- With no water for two days it dries up. Its spot then offers a new one of the same kind.
- Every pet that gave a seed, dried up or made room for another stays in its kind's **garden** (the 🌿 button), with its
  days and generation.
- Time passes while the computer is off, too: when it is back, the hours it was away count.

From the computer, open **PhoneBox Pet** on the desktop: a tab for each kind, the same buttons, a new pet with a name of
your own or a random one, a new name, and that kind's garden. Or use `%LOCALAPPDATA%\PhoneBoxPet\pet.cmd`
(without a kind, the buttons go to every pet):

```text
pet [tree|sprout|mushroom]           how they are
pet water | play | clean | nap | wake [kind]
pet plant [kind]                     plant the seed it gave
pet new tree Lola                    a new one (add "yes" while the one there is still alive; it goes to the garden)
pet name tree Lola
pet garden [kind]
```

### On a phone without PhoneBox

In the window, **On the phone, without PhoneBox → Turn on** starts a small web page on this computer (port 8790) and
shows its address and a PIN. Open the address in the phone's browser, on the same Wi-Fi, and type the PIN once; *Add to
Home screen* adds a shortcut. To install it as an app (in the app drawer, without the browser bar), Chrome needs to trust
the address first, because it is plain HTTP on your network: open `chrome://flags/#unsafely-treat-insecure-origin-as-secure`,
enable it, add the address (for example `http://192.168.1.20:8790`), relaunch Chrome, and choose *Install app* in the menu. The screen is split in three, one pet each; a tap on a picture makes it fill
the screen, and another brings the three back. Windows may ask to let it through the firewall: allow private networks
only. For an app in the app drawer, with no browser bar, build the small Android app in `android/` (`android/build.sh`, with
JDK 17 and the Android SDK) before installing: the page then offers it as *Get the Android app*, at
`/PhoneBoxPet.apk`. It asks once for the address and keeps it; the back button lets you change it. **Turn off** stops it and forgets the PIN and every phone that used it. Notifications still need PhoneBox.

Spanish words work too (`estado`, `regar`, `jugar`, `limpiar`, `siesta`, `despertar`, `plantar`, `nueva arbol|brote|hongo`,
`nombre`, `jardin`).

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

PhoneBox must be running. It removes everything below, the pet included.

## What it does on your computer

- **PhoneBox settings it changes:** adds one page, `pet-addon` (three Custom HTML widgets, one for each kind), and one
  shortcut, `pet-addon-do`, which the page's buttons run with a number (1 to 34, see `do.ps1`), through `PUT /api/settings`. Installing keeps a copy of `config.json` in its folder; that copy can hold your PhoneBox keys, and
  is deleted on removal.
- **What it sends to PhoneBox:** the pet's name, stage, age, mood and needs as the pushed values `pet-addon-tree`, `pet-addon-sprout` and `pet-addon-mushroom` every minute,
  and a notification when it needs something.
- **What the page reads:** the pushed value above, whether an AI session is busy (PhoneBox's own work data) and the
  panel's weather; it tells the add-on only what the sky is like (night, cloudy, partly cloudy, sunny or rain), through
  the same shortcut (30 to 34), at most every half hour unless it changes.
- **Files:** `%LOCALAPPDATA%\PhoneBoxPet`, with the pets in `pet-<kind>.json`, the garden in `garden.json`, the sky in
  `sky.json` and, while the phone page is on, its port, PIN and key in `web.json`.
- **Windows:** a shortcut in the Startup folder and another on the desktop, and a background PowerShell process (two while the phone page is on).
- **Phone page:** off unless turned on in the window. Then it listens on port 8790 on every network the computer is on,
  as plain HTTP: without the PIN or the key a phone got with it, it shows only the PIN form and the icon, and it locks
  for 10 minutes after five wrong PINs. Use it on your home Wi-Fi, not on a public one.
- **What it sends outside the PC:** nothing of its own; it only calls the local agent on `127.0.0.1`. PhoneBox shows the
  pet on your paired phone.

## Limits

- The computer must be on and you signed in for the notifications; the pet's time counts anyway.
- One pet of each kind at a time.
- Night is fixed from 23:00 to 7:00 (`$NightFrom` and `$NightTo` in `common.ps1`).

## License

[MIT](LICENSE)
