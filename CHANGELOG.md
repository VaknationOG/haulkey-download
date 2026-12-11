# Changelog

## Unreleased

- **New:** Recaps has its own page in the sidebar, with two views: *Last
  workday* and *Last week*. If nothing was logged on your last workday, it
  shows the latest workday that has numbers and says so.
- **Changed:** Home pages are the standard view. Every ready-made layout is
  a page (Today, Week, Money & time, Mission control, Heat & rhythm,
  Records, Drivers, Overview) on one rounded row of tabs. Click a name or
  press ← →. They can turn by themselves: Settings > Rotate Home pages.
- **Changed:** the Templates and Customize buttons are gone. Click the
  small ✎ at the end of the page tabs to customize the page you're on
  (◀ ▶ ✕ to arrange, click a name to swap, right-click to change), then
  *Done*. *Reset page* puts a page back the way it was.
- **New:** hover a Home graph to see its numbers, on a card in Haulkey's style.
- **Changed:** the "+ Add tile" menu is shorter, grouped like the Home pages.
- **Fixed:** the trucks in the menu yard no longer blink, run smoother, and
  keep their spots when the menu refreshes. 9 new truck looks (and holiday
  lights in December).
- **Changed:** buttons, page tabs and clocks have rounded corners like the
  tiles; pop-up menus close when you click anywhere else.
- **Changed:** Detention asks Shipper or Receiver only once, with the
  switch on the detention card.
- **Fixed:** the call note no longer says "special services" when there
  aren't any; a reefer temperature is shown instead.

- **New:** the recap cards now show real graphs. The daily card is built
  around what you did most yesterday ("Yesterday was a POD day"), compares
  it with a usual same weekday, and shows a different set of graphs each
  day (line + donut, columns + top hotkeys, running total + reach rate,
  or a heat strip + peak hour and streak badge). The Monday card asks
  "Did you beat the week before?" with a running-total chart against the
  best of the 4 weeks before, what filled the week by type, time saved
  per hotkey, detention $ and your hotkey of the week.

- **New:** The call card works out the miles to pickup by itself. Once the
  empty city and the pickup city are there and the miles box is empty, it
  looks up the driving distance in the background, fills the miles (shown in
  italics with "≈ auto" until you type your own) and the ETA estimate follows.
  A small route line with the distance and drive time appears under the
  boxes. Open map still works. Turn it off in Settings (Call card auto miles).
- **Fixed:** POD forward (Ctrl+Alt+F) put the carrier's email in *To* when
  the load had no Primary Contact email. It now reads each contact block on
  its own and never uses the carrier's or your own address.
- **Changed:** Fill our system (Ctrl+Alt+V) is more careful on both paths.
  Every step now waits for its field, reads what is there, skips it if it is
  already right, otherwise fills it, reads it back and tries once more if it
  is wrong (text boxes, dropdowns, Empty City, checkboxes). When it is done a
  small card (no focus steal, closes with ✕, Esc or after about 15 seconds)
  lists what is done and what you must fill yourself. It never clicks Save.
- **New:** *Test what the script can read* (Ctrl+Alt+I) also saves
  `form_scan.txt` in the Haulkey folder: every field, label and checkbox of
  the page with its position. Typed values are hidden (only length and shape
  are kept). Send it to the developer to fix a broken Fill.

- **New:** a portable zip: unzip and double-click `Haulkey.exe`, no
  AutoHotkey install needed. *Start with Windows* works with it too.
- **Changed:** the call card's *Highway ↗* button opens Highway in a new tab
  of the browser Front runs in (Edge), not your default browser.
- **Changed:** Fill our system (Ctrl+Alt+V) on a driver-empty update now always
  ticks Same as Booked Information (the "Same as booked" switch on the call
  card is gone). After the form autofills, it checks driver, phone, tractor,
  trailer and equipment against the call card and fixes only the ones that
  differ. It also ticks the "confirmed special services" box, and scrolls down
  to the driver fields and Additional Information so the note lands there.
- **Changed:** the call card has no Booked / Checked in buttons (or Ctrl+1 /
  Ctrl+2) any more. The empty time decides: "Now" or a time that has already
  passed means the driver is empty (like Checked in); a later time or no
  time means booked. The Reply button now takes the full width.
- **Changed:** the call note, when the pickup is not today, says where the
  driver is and when the pickup is, for example "Driver is empty in
  Springfield, IL, scheduled for pickup on Dec 8 at 08:00." (or "will be
  empty ... on Dec 7 at 18:00, scheduled for pickup ..."). Same-day pickups
  read as before.
- **Fixed:** on the call card the "Now" link is capitalized, and the Driver
  and Phone boxes line up with the Carrier phone and Carrier email boxes.
- **Fixed:** the smart reply (Ctrl+Alt+R) now sees attached files like
  scan001.pdf or IMG_2231.jpg, and only reads the open conversation, not the
  inbox list. A file plus "POD", "delivered" or "signed" in the email now
  gives "thank you for hauling". The pop-up says why it chose.
- **Fixed:** the menu no longer jumps or flickers when you change a tile,
  template, theme or colour: it stays exactly where it was.
- **Changed:** "+ Add tile" is grouped by size (Small, Wide, Tall, Large,
  Full width) and only lists tiles you don't have yet.
- **Changed:** the old templates A/B/C are gone; *My day* is the default.
  If you were on one of them, you get *My day*. *My layout* is kept.
- **Fixed:** the Clear and Crystal see-through modes run smoother and stay
  see-through after you drag the menu (they used to fall back to almost
  Simple).
- **New:** holiday heads-up. In the 3 workdays before New Year's Day,
  Memorial Day, Independence Day, Labor Day, Thanksgiving and Christmas, a
  small card in the corner (once a day) reminds you that shippers and
  receivers may be closed. The call card also warns when the pickup or
  delivery is on the holiday or the day after. Tick "Don't show again" to
  hide a holiday for that year.
- **New:** three more dashboard templates in the Templates menu:
  *Mission control* (big week graph, reach rate, work mix, pace, busiest
  hours, a heatmap by type), *Heat & rhythm* (heatmaps, stacked days,
  weekday averages, snoozing vs replying, late drivers) and *Scoreboard*
  (streak, best day, biggest detention, this week vs your best week,
  running PODs and detention, time saved per hotkey).

- **New:** the call card shows weather at pickup and delivery for the
  appointment time (snow, heavy rain, ice, storms, strong gusts, extreme
  cold or heat) and a red chip for severe weather warnings. Nothing shows
  when the weather is fine. It fills in a moment after the card opens and
  never slows it down. Turn it off in Settings: *Call card weather*.
- **New:** the dashboard templates have a bottom row of two graphs each.
  *My day*: where your day went, and snoozing vs replying. *My week*:
  your busiest weekday and the 30-day reach rate. *Money & time*:
  detention $ per week and time saved per hotkey. Three more graphs
  (PODs this week, this week vs your best week, late drivers by weekday)
  are in "+ Add tile". Layouts you saved from the old templates still
  count as templates.

- **Changed:** the Ctrl+Alt+X list is now a button grid: *Pick one*
  (Received, Call card, Unreachable, Requests ▸) and *For the customer*
  (Detention, Layover, Forward POD, Lumper), with your own shortcuts below.
  It opens on the screen you're working on.
- **Changed:** Ctrl+Alt+N is now *Unreachable*: it writes the "couldn't
  reach you" reply as before, then copies "Driver and dispatcher are
  currently unreachable, will try again in 30 minutes." for our system
  (minutes in Settings).

- **Fixed:** the Friday party can be turned off again: Settings > Friday
  party (On / Off), or the new "🎉 End party" button (ends it for the rest of
  the day, everywhere). Work mode also skips it.
- **Fixed:** the Ctrl+Alt+X list has a ✕ close button and "Esc closes" again.

- **New:** Ctrl+Alt+R is smart: it writes "thank you for hauling" when a POD
  or BOL is attached in the open email, otherwise "thank you for the update",
  and tells you which and why. Ctrl+Alt+E still always writes "update".
- **New:** the Ctrl+Alt+X list reads the open email and puts the best reply
  on top (lumper, POD, detention, ETA…). Type to filter, Enter picks the top
  one, your usual picks move up, ★ marks the last one. Number keys keep
  their fixed slots.

- **Fixed:** the call note only says the driver is aware of special services /
  requirements / load notes when the load really has some (an empty box no
  longer counts the next label as text).

- **New:** *Lumper request* in the Ctrl+Alt+X list: enter the amount, pick
  EFS / Comcheck / Relay, and Haulkey drafts the email to your Relay/Comcheck
  address (set it once in Settings). You press Send.
- **Changed:** POD forward (Ctrl+Alt+F) only shows the recipient check when
  something looks off (no address, bad address, more than 3, no load number).

- **Fixed:** call card with the same empty and pickup city: 0 miles is fine
  now (no error), and *Open map* fills 0 instead of opening a broken route.

- **New:** three dashboard templates where every chart answers a question.
  *My day*: pace vs a usual weekday, reach rate (calls answered), work mix.
  *My week*: this week vs last, best hours, stacked day-by-type columns.
  *Money & time*: detention $ this month, late vs detention, time saved.
- **New:** chart types Stacked columns, Total + area, Pace, Week vs week and
  Reach rate, plus "Running total of…" metrics and a "This month" range.
- **New:** the tile ••• menu and Templates menu match Haulkey's look, with
  little chart previews, and the animations keep running while they're open.

- **Fixed:** detention (Ctrl+Alt+D) now starts counting at the appointment
  time, not when an early driver arrived. Example: appt 11:00, arrived 10:25,
  left 14:15 → 1 hr 15 min billed, not 1 hr 50 min. The card shows the early
  time as "not billed".
- **Changed:** the detention email is simpler: Appointment, Arrival,
  Departure, Detention Hours, Total (no more "Total Time Spent On-Site").

- **New:** call card *Calc ETA* button: works out the ETA to pickup from the
  miles and empty time at 50 mph (with breaks for solo drivers).
- **New:** type *now* as the empty time (or click the *now* link) and it
  uses the current time; the real time is saved, never the word "now".

- **Changed:** Fill our system (Ctrl+Alt+V) after a *Checked in* call goes
  straight to Updates (no Carrier Information edit). It picks *Status
  Update: Checked In* and ticks *Driver Empty*. New **Same as booked**
  switch on the call card (on by default): on = Fill ticks *Same As Booked
  Information* and leaves driver, truck and equipment to the form; off = Fill
  types them in and picks the equipment from its list. Empty city: types it,
  waits for the suggestions and picks the right one. Longer waits so Front keeps up.

- **Fixed:** the see-through glass is back to the 1.0.0 look. No more lag
  when you drag the menu, and charts are solid again.
- **New:** the background picture works in every see-through mode, Simple
  too, with *Choose…* and *Remove* buttons.
- **Changed:** the Shortcuts tab has *Add your own shortcut* at the top and
  clearer group names (Quick replies, Chasing carriers, Hit snooze…).
- **New:** your own shortcuts can be edited with the ✎ button. "ETA" and
  "eta" now count as the same shortcut, so one can't overwrite the other.
- **New:** Haulkey keeps a daily count for every hotkey, ready for graphs.
- **New:** the Home dashboard has rounded tiles in four sizes. Click ••• (or
  right-click) on a tile to pick its chart (number, line, multi-line, column,
  bars, pie/donut, area, heatmap), what it shows (any hotkey too), the range
  (today, 7 days, 30 days, all) and the colours. Drag the ◢ corner to resize.
- **New:** the "This week" and "Last 30 days" line charts are back.
- **New:** *Templates* on the Home page: three ready layouts built around line
  charts that fill the space with no gaps. *My layout* brings yours back.
- **New:** a fun "Unloaded since last time" tile counts the pallets your
  forklift moved since you last opened the menu, live.
- **Changed:** the quick tour now runs on top of the menu and points at each
  part: tiles, the ••• button, Templates, the resize corner, your hotkeys and
  the tray icon.
- **New:** the tour shows a sample Front load and exactly what to copy: open
  *Carrier Information*, drag from the load number down to *Booked
  Equipment*, then Ctrl+C.
- **Changed:** typed shortcuts (ty, gm, your own words…) now work only in
  Front, so "ty" in Teams stays "ty". Settings → *Typed words work in* →
  *All apps* brings the old way back.
- **New:** recap cards. On Monday a card shows last week against the week
  before and your top 3 hotkeys. On other workdays a small corner card shows
  yesterday's numbers and one tip, then hides by itself. Settings →
  *Recap cards*: Daily, Weekly or Off.

- **New:** the call card now follows the phone call in three steps: Check,
  Ask, Done. Done lets you mark the load Booked or Checked in, then reply.
- **Changed:** the call card is simpler. The equipment, weight and price line,
  the delivery details and the delivery-time check are gone. The header shows
  the load number, pickup and delivery cities, and the pickup window.
- **New:** equipment, special services, requirements and notes show as
  reminder chips at the top of the call card.
- **New:** *Copy L#* copies the carrier's L number. *Highway ↗* copies the
  carrier name and opens Highway's carrier search, so you can paste it there.
- **New:** the call card gives one result line: either the ETA works, or it
  names the one problem with a *Use this ETA* fix. Typing `+3` in the ETA box
  turns into 3 hours from now, in the pickup's time zone.
- **New:** the call card fills the ETA by itself from the empty time and miles
  (50 mph), marked as an estimate until you type the driver's real ETA.
  Change the empty city and the old miles clear, so they always belong
  together. *Open map* goes from the empty city to the pickup only.
- **Changed:** the call card shows pickup and delivery with their
  appointments, and one short result: the arrival time, plus a notice only when
  the driver is late or the ETA is too fast for the miles. No "your time", no
  step labels, and one finish button (*Reply + copy note*).
- **New:** *Open map* reads the miles from Google Maps and fills them in.
- **New:** carrier phone and email you called go on the card, and the note
  starts with "Confirmed with the carrier at …".
- **New:** next-day pickups are counted right. A time without a date means
  today; *Today*, *Tomorrow* and *Pickup day* buttons put the date in for you;
  the arrival shows the day when it isn't today. Long deadheads (over 11 hrs
  of driving) include a 10-hr break, except team loads. A pickup on a past
  day or more than a week out gets a "check the load" warning.
- **New:** Forward the POD (Ctrl+Alt+F) shows the customer emails first. Enter
  forwards, Esc cancels and nothing is opened or typed.
- **Changed:** it says "Haulkey" everywhere now (tray, menu, messages). The
  Start-with-Windows shortcut is renamed too, and your settings carry over.
- **New:** call card details (driver names, phones) are cleared after 30 days.
- **New:** the menu has a sidebar (Home, Shortcuts, Achievements, Settings)
  and a Home page: PODs, calls, detention and time saved today compared with
  yesterday, this week's actions as bars, your busiest hours, this week by type,
  and your next achievement. The busiest-hours map fills in over the first few
  days.
- **Fixed:** PODs were counted twice in the daily history. The first week's
  "vs yesterday" numbers may look off while the old counts age out.
- **New:** call card keys: Enter = reply + copy the note, Ctrl+1 = Booked,
  Ctrl+2 = Checked in, Esc = close. The cursor starts in the first empty box,
  and Team is a small checkbox next to the driver.
- **Fixed:** Fill our system (Ctrl+Alt+V) puts the cursor in each box directly
  instead of clicking it, so it can't hit the browser's autofill list and pick
  a saved name or phone. It's also a bit quicker, with no mouse moves.

## 1.0.0 — 2026-12-01

First tracked release. The script is now called `Haulkey.ahk` (it used to be
`front_hotkeys.ahk`). Your settings carry over. If you had *Start with
Windows* turned on, turn it Off and On again in Menu → Settings so it starts
the renamed file.

- **New:** Send & snooze (Ctrl+Alt+S) now shows who the email goes to before
  sending. Press Enter to send or Esc to cancel.
- **Fixed:** the call card's *Open map* now shows the whole trip: empty city →
  pickup → delivery. Type the first leg's miles (empty → pickup) in *Miles to
  pickup*.
- **Fixed:** appointment times on the call card are shown earliest first
  (07:00 - 18:00, not 18:00 - 07:00). "Your time" now uses the opening time.
  A set appointment shows one time (13:00, not 13:00 - 13:00).
- **Fixed:** the call card now reads the load page copy properly: carrier
  name and L-number, Driver 1 name and phone, empty city, total miles. A
  000-000-0000 Driver 2 phone no longer turns on Team.
- **New:** copy the load page down through *Booking Information* and the call
  card fills *Miles to pickup* and *Empty date / time* by itself.
- **New:** the call card checks the whole trip as you type. Is the driver on
  time for the pickup window? Can they make the delivery appointment (50 mph,
  2 hrs loading, a 10-hr break after every 11 hrs of driving, no breaks for
  teams)? If not, it suggests the time to ask the shipper or receiver for.
  Time zones are handled, and the driver's ETA counts as pickup local time.
- **Changed:** the default color is green. If you already picked a color, it stays.
- **Changed:** the achievement horn is off by default. Turn it on in Menu →
  Settings → *Horn sound*. If you already chose a setting, it stays.
- **Changed:** the quick tour is now 4 short pages: where Haulkey works, copying
  the load summary, how sending works, and what to do when something goes
  wrong. It shows your own keys and settings. Reopen it from Menu → Settings →
  *Show the quick tour again*.

Hotkeys in this version (Front in Edge):

- **Ctrl+Alt+R**: reply "Received, thank you for hauling"
- **Ctrl+Alt+E**: reply "Received, thank you for the update"
- **Ctrl+Alt+C**: reply "Thank you for confirming…" (empty / on site), with the call card
- **Ctrl+Alt+N**: reply "Couldn't reach you, please call my direct number"
- **Ctrl+Alt+U**: update request
- **Ctrl+Alt+D**: driver details request
- **Ctrl+Alt+P**: POD request
- **Ctrl+Alt+A**: ETA request (Reply all)
- **Ctrl+Alt+T**: detention request
- **Ctrl+Alt+L**: layover request
- **Ctrl+Alt+F**: forward the POD to the customer
- **Ctrl+Alt+X**: pick any reply or request from one list
- **Ctrl+Alt+S**: send & snooze
- **Ctrl+Alt+Z**: snooze without sending
- **Ctrl+Alt+V**: fill our system with the call info
- **Ctrl+Alt+I**: test what Haulkey can read from the open email
- **Ctrl+Alt+H**: open / close the menu
- **Ctrl+Alt+Esc**: stop whatever is running
- **Ctrl+Alt+Shift+Esc**: turn Haulkey off
- Typing shortcuts: `gm`, `ty`, `updt`, `gtg`, `mt`
