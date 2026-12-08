# PhoneBox Pet

An unofficial [PhoneBox](https://github.com/ersinkoc/phonebox) add-on for Windows: a small pet to look after on the
panel. It hatches from an egg, grows up, gets hungry and bored, needs cleaning after, and sleeps at night. Feed it from
the phone, from the panel on the computer or from a window on the desktop: it is the same pet everywhere.

Maintained by [Varucard](https://github.com/Varucard). Windows only (Windows PowerShell 5.1).

## Look after it

The Pet page has three buttons:

| Button | What it does |
|---|---|
| **Feed** | fills Food a third of the way; a full pet does not want more |
| **Play** | lifts Fun a third of the way; it costs a little food, and a sleeping or very hungry pet will not play |
| **Clean** | takes the poops away |

- **Food** empties in about 20 hours awake, and **Fun** in about 20 hours, sooner with poops around. A poop comes every
  5 hours awake, at most three. Between 23:00 and 7:00 it sleeps: it gets hungry slower and does not poop.
- It grows from an egg (10 minutes) to a baby, a child after a day and an adult after four days.
- It shows how it is: happy, fine, sad or hungry, and it puts a laptop in front of it while an AI session on the
  computer is busy.
- PhoneBox tells you once when it is hungry, bored or needs cleaning (not at night), and again only after you have seen
  to it.
- With nothing to eat for two days it leaves. **New egg** starts again, with the same name.
- Time passes while the computer is off, too: when it is back, the hours it was away count.

From the computer, open **PhoneBox Pet** on the desktop, or use `%LOCALAPPDATA%\PhoneBoxPet\pet.cmd`:

```text
pet                 how it is
pet feed | play | clean
pet name Lola
pet new yes         start over with an egg while it is still there
```

Spanish words work too (`estado`, `comer`, `jugar`, `limpiar`, `nombre`, `nueva si`).

## Install

PhoneBox must be running on its default port (8765). Read the scripts first, then, in this folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1                          # add -Language es for Spanish
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Language es -Name Pipo  # and a name of your own
```

Run it again after downloading a newer version: the pet and the page's layout stay. No administrator rights and no
downloads.

## Remove

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

PhoneBox must be running. It removes everything below, the pet included.

## What it does on your computer

- **PhoneBox settings it changes:** adds one page, `pet-addon` (a Custom HTML widget that draws the pet), and one
  shortcut, `pet-addon-do`, which the page's buttons run with a number (1 feed, 2 play, 3 clean, 4 a new egg), through
  `PUT /api/settings`. Installing keeps a copy of `config.json` in its folder; that copy can hold your PhoneBox keys, and
  is deleted on removal.
- **What it sends to PhoneBox:** the pet's name, stage, age, mood and needs as the pushed value `pet-addon` every minute,
  and a notification when it needs something.
- **What the page reads:** the pushed value above, and whether an AI session is busy (PhoneBox's own work data).
- **Files:** `%LOCALAPPDATA%\PhoneBoxPet`, with the pet in `pet.json`.
- **Windows:** a shortcut in the Startup folder and another on the desktop, and a background PowerShell process.
- **What it sends outside the PC:** nothing of its own; it only calls the local agent on `127.0.0.1`. PhoneBox shows the
  pet on your paired phone.

## Limits

- The computer must be on and you signed in for the notifications; the pet's time counts anyway.
- The pet's drawing is the same at every age, only bigger, with a second leaf as a child and a flower as an adult.
- Night is fixed from 23:00 to 7:00 (`$NightFrom` and `$NightTo` in `common.ps1`).

## License

[MIT](LICENSE)
