# Haulkey

Haulkey is a set of keyboard shortcuts for **Front** (web version, in
**Microsoft Edge** on Windows). One key press drafts a routine freight email
for you: update requests, driver details, POD and ETA requests, detention and
layover, quick replies, POD forwards and send & snooze.

Haulkey types the email. **You still check it and press Send.** The only
hotkey that sends for you is Send & snooze (Ctrl+Alt+S), and it shows you the
recipients and waits for your OK first.

---

## Install

1. **Install AutoHotkey v2**
   - Go to <https://www.autohotkey.com> and click **Download → Download v2.0**.
   - Run the installer and accept the defaults. You don't need admin rights if
     you choose "Current user".
   - Haulkey needs **v2**. It won't run on v1.1.
2. **Get the script**
   - Download `Haulkey.ahk` from SharePoint → `Haulkey/Current/`.
   - Save it in a folder of its own, for example `Documents\Haulkey\`.
     Haulkey keeps its settings and stats next to the script, so don't move
     it around later.
3. **Run it**
   - Double-click `Haulkey.ahk`. A green **H** icon appears in the system tray
     (bottom-right of the screen, near the clock).
   - The first time, a 4-page quick tour explains the basics. You can reopen
     it later from **Menu → Settings → Show the quick tour again**.
   - Press **Ctrl+Alt+H** to open the menu, where you can change settings and
     look up every shortcut.
4. **Start it with Windows (optional)**: in **Menu → Settings**, set
   *Start with Windows* to **On**.

**Updating:** close Haulkey (Ctrl+Alt+Shift+Esc), replace `Haulkey.ahk` with
the new file from SharePoint, then double-click it again. Your settings stay.

**No AutoHotkey? Use the portable zip.** Unzip `Haulkey-portable.zip` into a
folder of its own and double-click **`Haulkey.exe`**: nothing to install.
`Haulkey.exe` is AutoHotkey v2 renamed; it runs the `Haulkey.ahk` next to it.
To update, replace only `Haulkey.ahk`. If Windows shows "Windows protected
your PC", click *More info → Run anyway* (or ask IT if it's blocked).

---

## Hotkeys

These are the default keys. They only work while Front is open in Edge. You
can change any of them in **Menu → Shortcuts**.

**[load summary]** means: copy the load summary from our system first
(select it and press Ctrl+C), then press the hotkey. Haulkey reads the load
details from the clipboard.

### Replies (you press Send)

| Keys | What it does |
|---|---|
| Ctrl+Alt+R | Reply: "Received, thank you for hauling" |
| Ctrl+Alt+E | Reply: "Received, thank you for the update" |
| Ctrl+Alt+C | Reply: "Thank you for confirming…". Press **E** for empty or **O** for on site. Also opens the call card, which walks you through check → ask → done, with Enter to reply. It also shows weather chips (top right) for pickup and delivery when it is bad; off in Settings. When the empty city and miles box allow it, the card also fills the miles to pickup itself (marked "≈ auto") and draws a small route line; off in Settings (Call card auto miles). |
| Ctrl+Alt+N | Reply: couldn't reach you, please call my direct number |

### Requests

| Keys | What it does |
|---|---|
| Ctrl+Alt+U | Update request **[load summary]** |
| Ctrl+Alt+D | Driver details request **[load summary]** |
| Ctrl+Alt+P | POD request |
| Ctrl+Alt+A | ETA request (Reply all, so the carrier sees it too) |
| Ctrl+Alt+T | Detention request **[load summary]**: you enter arrived/left times and the rate |
| Ctrl+Alt+L | Layover request **[load summary]** |

### Forward

| Keys | What it does |
|---|---|
| Ctrl+Alt+F | Forward the POD to the customer **[load summary]**: adds the customer emails from the load summary and types the message. Check the To line, then press Send. |

### Everything else

| Keys | What it does |
|---|---|
| Ctrl+Alt+X | Pick any reply or request from one list |
| Ctrl+Alt+S | **Send & snooze**: first shows who the email goes to (To / Cc). Press **Enter** to send or **Esc** to cancel. Then pick the snooze time: press 1–4 for a quick pick, or scroll to a time and stop (it goes after the *Snooze countdown* set in Menu → Settings: 1, 1.2 or 2 seconds). |
| Ctrl+Alt+Z | Snooze the conversation without sending anything |
| Ctrl+Alt+V | Fill our system with the call info from the call card |
| Ctrl+Alt+I | Test: shows what Haulkey can read from the open email |
| Ctrl+Alt+H | Open / close the menu |

### Stop switches (work in any window)

| Keys | What it does |
|---|---|
| Ctrl+Alt+Esc | **STOP**: cancels whatever is running. Hotkeys keep working. |
| Ctrl+Alt+Shift+Esc | **OFF**: closes Haulkey. Double-click `Haulkey.ahk` to start it again. |

### Typing shortcuts (Front only by default)

Type the code as its own word, then press Space or Enter. They work in Front only; to use them in every app, set **Menu → Settings → Typed words work in** to **All apps**.

| Code | Becomes |
|---|---|
| `gm` | Good morning, / Good afternoon, / Good evening, (depending on the time) |
| `ty` | Thank you |
| `updt` | Can we get an update here? |
| `gtg` | Good to go! |
| `mt` | empty |

---

## Troubleshooting

**Front is slow and the text lands in the wrong place or gets cut off**
- Press **Ctrl+Alt+Esc** to stop. Delete the partial text and try again.
- Open **Menu → Settings** (Ctrl+Alt+H) and set **Speed** to **Slow**. Haulkey then waits
  longer for Front to open replies and forwards.
- If Front is lagging badly, refresh the Front tab (F5) and wait for it to
  load fully before pressing a hotkey.

**Nothing happens, or Haulkey asks you to click where the text should go**
- The hotkeys only work while **Edge is the active window** with Front open.
  Click inside the Front tab first, then press the hotkey.
- If the cursor is in Edge's address bar, or you switch windows while it is
  typing, Haulkey pauses and asks you to click in the email. Click in the
  message body and it carries on.
- Check that the green **H** icon is in the system tray. If it isn't, Haulkey
  isn't running: double-click `Haulkey.ahk`.

**"No customer email found" or empty load details**
- The **[load summary]** hotkeys read from the clipboard. Copy the load summary
  again (select it, Ctrl+C), then press the hotkey straight away. Don't copy
  anything else in between.
- Make sure you copied the whole summary, including the Ordered By / Primary
  Contact lines. Ctrl+Alt+F needs those to find the customer email.

**Still stuck?** Press **Ctrl+Alt+I** on the open email to see what Haulkey
can read, then send a screenshot to whoever maintains Haulkey.
