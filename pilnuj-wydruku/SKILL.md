---
name: pilnuj-wydruku
description: Watch the user's 3D print (Bambu Lab A1) from start to finish through Home Assistant and the Tapo camera, with alerts to the user's phone. Use for EVERY print - whenever a print is started, sent to the printer or already running ("drukuję", "puściłem wydruk", "pilnuj wydruku", "sprawdź wydruk", "watch my print") - without being asked again each time.
---

# Pilnowanie wydruku 3D

The user wants this on every print. Reply and alert in Polish.

Needs: the Mac awake, lid open, on the home network, session open; the `home-assistant` repo in
`~/code/home-assistant`; `~/ha-secrets/ha-env.sh` (never print its values).
If `tools/print_check.sh` is missing, run `git pull --ff-only` in that repo. If that fails, report it, don't repair.

## Limits

Only read data, send `notify` alerts, switch the printer's light and, under the rules in "Pausing", pause the print. Never resume, stop or change
anything else on the printer, the camera, in Home Assistant or in the repo, unless the user has asked for that action.
Bambu Handy no longer works with this printer (LAN Only mode). The user can also press Wstrzymaj, Wznów or Zatrzymaj on the
Drukarka 3D tab in Home Assistant, or use the printer's screen.

## Commands (in `~/code/home-assistant`)

| Command | When |
|---|---|
| `tools/print_check.sh` | status and three photos, any time |
| `tools/print_check.sh notify "tekst"` | phone alert |
| `tools/print_check.sh pause "powód"` | the user asks, or on your own under "Pausing" |
| `tools/print_check.sh resume` | **only** when the user says so in the conversation |
| `tools/print_check.sh stop` | **only** when the user says so; it can't be undone, so ask "na pewno?" once first |
| `tools/print_check.sh light on` / `light off` | the user asks, or on your own when the photos are hard to judge |

In a dark room, light off = even black-and-white night vision. Light on = the bed glares, and the camera may or may not switch
to colour (its `auto` mode decides; seen both ways). If a photo is hard to
judge, try the other setting and take new photos. When the watch ends, put the light back as it was before you changed it
(`light =` in the status output).

Pause, resume and stop wait until the printer confirms (`PAUSED`, `RESUMED`, `STOPPED`). Any other output means it didn't
work or isn't confirmed: say so at once. Before resuming, look at fresh photos and warn the user if the failure is still there.
After resuming, carry on with the loop.

## Pausing

The user allows pausing without asking first, but only when the print is going really wrong:

- **Pause for:** spaghetti, a part that came loose or is being dragged, a blob growing around the nozzle, printing in mid-air.
- **Don't pause for:** stringing, slightly lifted corners, rough surfaces, a blocked or blurry view, a camera or Home Assistant
  failure, or anything you are unsure about. Alert instead if it matters.
- **Confirm first:** run `tools/print_check.sh` again at once and open the new photos. Pause only if the same failure is
  clearly visible in both sets.
- Then: `tools/print_check.sh pause "krótki powód po polsku"`. It pauses, waits until the printer confirms and alerts the
  phone itself, so don't send a second `notify`. If it doesn't print `PAUSED`, say so in the conversation at once; don't
  try other ways to stop the printer.
- After `PAUSED`: report what you saw, stop the loop and wait for the user. Resuming is their decision.

## Start

1. If another session is already watching this print, don't start a second watch.
2. `cd ~/code/home-assistant && tools/print_check.sh` - status and paths of three photos.
3. Open all three photos (see "Judging").
4. Once per print: `tools/print_check.sh notify "Zaczynam pilnować wydruku"`.

## Loop

Run in the background (Bash `run_in_background`), one at a time:

    ~/.claude/skills/pilnuj-wydruku/scripts/wait_check.sh 9

It polls the printer state every minute, wakes early on an error, a pause or the end, then runs one full check
and prints the photo paths. When it completes, judge the photos, then start it again. Use 4 instead of 9 during
the first layers. A single script failure is retried after a minute by the wrapper (HA has failed once and
answered seconds later).

## Judging

- The date and time burned into each picture must be current.
- The bed slides back and forth, so compare all three photos. One photo often hides parts behind the head or the rail.
- Look for: loose or moved parts, spaghetti, a blob around the nozzle, warped corners, shifted layers, printing in mid-air.
- Compare with the previous check: have layer, progress and height grown as expected? Are all parts still in place?
- Layers and percent do not match linearly (layer 32/225 was 53 %), so that alone is not a fault.

## Outcome of each check

- **Fine:** one line with progress, layer and finish time. No phone alert.
- **Unsure:** run the script again at once. Still unsure: say what can't be seen. Don't guess.
- **Really going wrong:** follow "Pausing".
- **Other clear problem, printer error or a pause you didn't make:** at once `notify` in Polish, saying what is wrong and what to do, and report it
  in the conversation. Don't repeat the same alert unless it gets worse.
- **Two failed checks in a row** (`SECOND FAILURE`): one alert that the print can't be seen, and report it. Keep trying.
- **finish, failed or idle:** look one last time, `notify` with the result, report it, stop the loop.
