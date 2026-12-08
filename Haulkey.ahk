#Requires AutoHotkey v2.0
#SingleInstance Force
CoordMode("ToolTip", "Screen")

global HAULKEY_VERSION := "1.0.0"

; =====================================================================
;  FRONT EMAIL HOTKEYS  (Edge)
;
;  CONTENTS  (search for the name in CAPITALS to jump there)
;    HOTKEY ACTIONS          what every hotkey types
;    TRUCK PROGRESS BAR      the little truck while it works
;    DETENTION PUNCH CLOCK   clock + piggy bank
;    PLACEMENT CHECK         stops if the cursor is in the address bar
;    SNOOZE PICKER           the snooze card
;    MENU                    control center (Ctrl+Alt+H)
;    TRUCK YARD              menu trucks + forklift
;    ACHIEVEMENTS            stats and badges
;    DETENTION CARD          arrived / left window
;    YOUR OWN SHORTCUTS      
;    READING THE OPEN EMAIL  
;    REPLY PICKER            Ctrl+Alt+X
;    QUICK TOUR              
;    SHARE WITH A COWORKER   export / import
;    SELF-CHECK              
;    CALL CARD               Ctrl+Alt+C
;    FILL OUR SYSTEM         Ctrl+Alt+V
;    US TIME ZONES           
;    REPLY TEXTS             editable wording
;    CHANGING THE HOTKEYS    
;    SNOOZE MENU EDITOR      
;    POPUP WINDOWS           
;    SHARED HELPERS          
;    PIXEL-ART SPRITES       pictures, keep at the end
;    STARTUP                 
;
;  KILL SWITCHES (work in any window)
;    Ctrl+Alt+Esc          STOP: cancels whatever is running. Hotkeys keep working.
;    Ctrl+Alt+Shift+Esc    OFF: closes the script. Open the .ahk file to start again.
;    Ctrl+Alt+H            Open / close the menu (settings + all shortcuts)
;
;  HOTKEYS (Front in Edge). Defaults - change them in Menu > Shortcuts.
;   REPLIES (you press send)
;    Ctrl+Alt+R   Received, thank you (smart: hauling if a POD is there, else update)
;    Ctrl+Alt+E   Received, thank you for the update (manual)
;    Ctrl+Alt+C   Call card (thank you for confirming... empty / on site)
;    Ctrl+Alt+N   Unreachable: copies a short note for our system (no email)
;   REQUESTS
;    Ctrl+Alt+U   Update request                       [load summary]
;    Ctrl+Alt+D   Driver details request               [load summary]
;    Ctrl+Alt+P   POD request
;    Ctrl+Alt+A   ETA request (reply all)
;    Ctrl+Alt+T   Detention request                    [load summary]
;    Ctrl+Alt+L   Layover request                      [load summary]
;   FORWARD
;    Ctrl+Alt+F   Forward the POD to the customer      [load summary]
;   ALL IN ONE
;    Ctrl+Alt+X   Picker: button grid of every reply and request (type to filter)
;   SNOOZE
;    Ctrl+Alt+S   Send & snooze (scroll to a tile and stop, goes after 2 s)
;    Ctrl+Alt+Z   Snooze without a message
;
;  EXTRAS
;    - Placement check: if Front loses focus or the cursor lands in Edge's address
;      bar, everything pauses and asks you to click where the text should go.
;    - Detention shows a punch clock + piggy bank while the email is filled in.
;    - Achievements (menu > Achievements tab). Horn on unlock: off by default (Settings).
;
;  TYPING SHORTCUTS (Front only, or all apps in Settings): type the code, then Space or Enter
;    gm     Good morning, / Good afternoon, / Good evening,  (follows the clock)
;    ty     Thank you
;    updt   Can we get an update here?
; =====================================================================


; ---------- TIMING (in seconds) ----------
; Set from the menu (Speed: Slow / Normal / Fast). These are the Normal values.
WAIT_SHORT := 0.25   ; between small steps: pressing Enter/Tab, bold on/off
WAIT_LOAD  := 1.5    ; waiting for Front to open something: new email, reply, forward


; ---------- TRUCK ANIMATION ----------
ANIMATION  := true    ; on/off from the menu (scripts run exactly the same either way)
TRUCK_FLIP := true    ; true = drives right to left (matches the way the truck faces)


; ---------- OTHER SETTINGS ----------
FREE_HOURS  := 2              ; free detention hours
RATE_DEFAULT := 50            ; $ per billable hour (can be changed in the detention window)
RATE        := RATE_DEFAULT
LAYOVER_MAX := 250            ; layover: highest rate per day you can enter (typed each time)
TAB_TO_BODY := 2              ; Forward: Tab presses from the To field to the body
KEY_REPLY   := "r"            ; Front shortcuts
KEY_REPLY_ALL := "+r"         ; Front: Reply all = Shift+R (so the carrier sees it too)
KEY_FORWARD := "j"
KEY_SEND_SNOOZE := "^+l"      ; Front: Send & snooze (Ctrl+Shift+L)
KEY_SNOOZE  := "s"            ; Front: snooze the conversation (no message)
HIGHWAY_URL := "https://highway.com/broker/carriers"   ; Highway's carrier search (the card's Highway button)
DAILY_GOAL_MIN := 45          ; Home tab: daily goal for time saved, in minutes

; Send & snooze quick picks: number key -> how many times to press Down.
; Menu order: 15 min, In 30 mins, In 1h, In 2 h, Later today, This evening, Tomorrow...
; Nothing is highlighted when the menu opens: the first Down lands on 15 min.
; If every pick lands one row off, add or subtract 1 from all four numbers.
SNOOZE_PICKS := Map("1", 1     ; 15 min
                  , "2", 3     ; In 1h
                  , "3", 4     ; In 2 h
                  , "4", 7)    ; Tomorrow (9:00 AM)
EMAIL       := "([A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,})"
TIME_RE     := "(\d{1,2}:\d{2}\s*(?:AM|PM)?(?:\s*-\s*\d{1,2}:\d{2}\s*(?:AM|PM)?)?)"


; ---------- TYPING SHORTCUTS ----------
; Only replaced when typed as a separate word, never inside a longer word.
; To add one: copy a Hotstring line, change the code and the text.
; They work in Front only, unless Menu > Settings > "Typed words work in" is "All apps".
; The setting is read each time a word is typed, so a change applies right away.
HotIf(TypedWordsOK)
Hotstring(":B0:ty", (*) => TypeShortcut("ty", "Thank you"))
Hotstring(":B0:updt", (*) => TypeShortcut("updt", "Can we get an update here?"))
Hotstring(":B0:gm", (*) => TypeShortcut("gm", TimeGreeting() ","))     ; follows the clock
Hotstring(":B0:gtg", (*) => TypeShortcut("gtg", "Good to go!"))
Hotstring(":B0:mt", (*) => TypeShortcut("mt", "empty"))
HotIf()

; Should typed words expand in the active window right now?
TypedWordsOK(*) {
    return (CFG.Has("typedwhere") && CFG["typedwhere"] = "All apps") || FrontWindow()
}

; Erases the code you typed (+ the Space/Enter after it), types the text, counts it.
TypeShortcut(code, text) {
    Send("{BS " (StrLen(code) + 1) "}")
    SendText(text A_EndChar)
    Stat(code)
}


; ---------- KILL SWITCHES (keep working even when hotkeys are paused) ----------
;   Stop / turn off / menu / test are set up with the other keys (BINDS_DEF)
;   and keep working while the hotkeys are paused.

; ---------- SNOOZE CARD: scroll to choose (only while the card is open) ----------
#HotIf MenuWheelOK() && !SnoozeGuard()
WheelDown::MenuScroll(1)
WheelUp::MenuScroll(-1)
#HotIf SnoozeGuard()
WheelDown::SnoozeWheel(1)
WheelUp::SnoozeWheel(-1)
MButton::SnoozeWheel(0)
MButton Up::return
#HotIf

; ---------- HOTKEYS (Edge only) ----------
; These can be changed in Menu > Shortcuts (click a key). Defaults below.
; id: [default keys, what it runs, name]
BINDS_DEF := Map("reply",      ["^!r", (*) => Guarded(PodReply),      "Received, thank you (smart: hauling or update)"]
               , "replyupd",   ["^!e", (*) => Guarded(UpdateReply),   "Received, thank you for the update (manual)"]
               , "forward",    ["^!f", (*) => Guarded(PodForward),    "Forward the POD"]
               , "sendsnooze", ["^!s", (*) => SnoozeKey(),            "Send & snooze"]
               , "snooze",     ["^!z", (*) => SnoozeOnlyKey(),        "Snooze (no message)"]
               , "confirm",    ["^!c", (*) => Guarded(ConfirmedInfo), "Call card"]
               , "noanswer",   ["^!n", (*) => Guarded(Unreachable),   "Unreachable (copy note)"]
               , "update",     ["^!u", (*) => Guarded(UpdateRequest), "Update request"]
               , "driver",     ["^!d", (*) => Guarded(DriverDetails), "Driver details"]
               , "detention",  ["^!t", (*) => Guarded(Detention),     "Detention request"]
               , "podreq",     ["^!p", (*) => Guarded(PodRequest),    "POD request"]
               , "layover",    ["^!l", (*) => Guarded(Layover),       "Layover request"]
               , "picker",     ["^!x", (*) => ReplyPicker(),          "Pick from a list"]
               , "eta",        ["^!a", (*) => Guarded(EtaRequest),    "ETA request"]
               , "fill",       ["^!v", (*) => FillSystem(),           "Fill our system with the call info", true]
               , "stop",       ["^!Esc", (*) => StopNow(),            "Stop whatever is running", true]
               , "off",        ["^!+Esc", (*) => TurnOff(),           "Turn the script off", true]
               , "menu",       ["^!h", (*) => ToggleMenu(),           "Open / close the menu", true]
               , "test",       ["^!i", (*) => FrontReader(),          "Test: what the script can read", true])
BINDS := Map()                   ; id -> keys in use
FIXED_KEYS := []                 ; (all keys can be changed now)


; =====================================================================
;  KILL SWITCHES / SAFETY
; =====================================================================

StopNow() {
    SoundBeep(600, 150)
    try Stat("stop")
    ReleaseModifiers()
    try IniWrite(1, A_ScriptDir "\front_hotkeys.ini", "runtime", "skip_menu")   ; no menu after a STOP
    Reload()                    ; ends anything running, hotkeys stay on
}

TurnOff() {
    SoundBeep(400, 400)
    ExitApp()
}

; One action at a time; waits until you let go of Ctrl/Alt/Shift so the
; keys we send aren't read as Ctrl+Alt+<key>.
Guarded(fn) {
    global EDGE_WIN
    static busy := false
    if busy {
        SoundBeep(300, 150)
        return
    }
    busy := true
    EDGE_WIN := WinExist("A")   ; the Front window, so we can get back to it
    KeyWait("Ctrl", "T2")
    KeyWait("Alt", "T2")
    KeyWait("Shift", "T2")
    try RecordUse()
    Log("== " (fn.HasProp("Name") ? fn.Name : "action") " in: " ActiveTitle())
    try
        fn()
    catch as err {
        Log("  stopped: " err.Message)
        TruckHide()
        PlaceHide()
        busy := false
        ReleaseModifiers()
        if (err.Message = "PLACE_CANCEL")      ; you pressed Esc at "click where the text goes"
            return
        if (err.Message = "NO_EMAIL") {        ; no reply box opened: nothing was typed
            SoundBeep(400, 120)
            ToolTip("No email open - open the email first.`nNothing was typed.")
            SetTimer(() => ToolTip(), -3500)
            return
        }
        throw err
    }
    busy := false
    ReleaseModifiers()
    TruckDone()                 ; no-op if the hotkey already finished or hid the truck
}

; If Windows still thinks Ctrl/Alt/Shift/Win is down but you're not holding it,
; let it go (a stuck modifier makes normal typing trigger random shortcuts).
ReleaseModifiers() {
    for k in ["LCtrl", "RCtrl", "LAlt", "RAlt", "LShift", "RShift", "LWin", "RWin"]
        if (GetKeyState(k) && !GetKeyState(k, "P"))
            Send("{" k " up}")
}


; =====================================================================
;  HOTKEY ACTIONS
; =====================================================================

; Smart reply (Ctrl+Alt+R): reads the open conversation and types "thank you for
; hauling" when a POD/BOL is there, otherwise "thank you for the update".
; Can't read Front = hauling (the old behaviour). Typed only, you press send.
PodReply() {
    txt := "", files := [], items := 0
    try {
        cv := ConvText()                      ; read first, nothing is clicked
        txt := cv["text"], files := cv["files"], items := cv["items"]
    }
    if (txt = "") {
        try txt := ScreenText()               ; fall back to the old text-only read
        items := txt = "" ? 0 : StrSplit(txt, "`n").Length
    }
    kind := ["hauling", "couldn't read the email"]
    if (txt != "")
        kind := ReplyKind(txt, files)
    key := kind[1] = "update" ? "replyupd" : "reply"
    names := ""
    for f in files
        names .= (names = "" ? "" : ", ") f
    Log("  reply: " kind[1] " | " kind[2] " | items read: " items " | files: " (names = "" ? "none" : names))
    try TrayTip(kind[1] = "update" ? "No POD found, so: thank you for the update (" kind[2] ")" : (txt = "" ? "Couldn't read the email, so: thank you for hauling" : "POD found, so: thank you for hauling (" kind[2] ")"), "Haulkey", "Iconi Mute")
    TruckStart("Replying to carrier...", 2)
    OpenReply(KEY_REPLY)                      ; wait for the reply box
    TruckStep("Typing reply...")
    StartOfBody()
    TypeText(key)
    Stat("reply")
    TruckDone("Reply ready - press send")
}

; "hauling" when the conversation shows a POD / BOL / delivery proof, else "update".
; Returns [kind, short reason]. Whole words only, so "pod" inside other words doesn't count.
ReplyKind(txt, files := "") {
    why := PodEvidence(txt, files)
    if (why != "")
        return ["hauling", why]
    return ["update", "no POD or BOL attached"]
}

; Real proof of delivery in the open conversation: a POD/BOL-like file name, "attached" next
; to POD/BOL, or "signed POD/BOL". Our own request lines ("please send the POD") don't count.
; Returns a short reason, or "" when there is none.
PodEvidence(txt, files := "") {
    doc := "(POD|BOL|proof\s+of\s+delivery|bill\s+of\s+lading)"
    hasFile := IsObject(files) && files.Length > 0
    kwFound := ""
    for line in StrSplit(txt, "`n", "`r") {
        isReq := false
        if RegExMatch(line, "i)(please|kindly)\s+(send|provide)|send\s+us|\bneed\b.{0,20}\b" doc)   ; our own request line...
            && !RegExMatch(line, "i)\b(attached|attaching|here is|here's)\b")                     ; ...unless it also has the file ("attached as requested")
            isReq := true
        if (!isReq && kwFound = "" && !RegExMatch(line, "i)to\s+follow|will\s+(send|forward)|pending|once\s+(we|I)\s+get")
            && RegExMatch(line, "i)(?<![A-Za-z])(POD|BOL|proof\s+of\s+delivery|bill\s+of\s+lading|delivered|signed)(?![A-Za-z])", &km))
            kwFound := km[1]
        if isReq
            continue
        if RegExMatch(line, "i)(?<![A-Za-z])(pod|bol|delivery)(?![A-Za-z])[\w\- ]*\.(pdf|jpe?g|png|heic|tiff?)\b")
            return "POD/BOL file attached"
        if RegExMatch(line, "i)\b(attached|attaching|here is|here's|see attached)\b.{0,30}\b" doc "\b|\b" doc "\b.{0,30}\b(attached|attaching)\b")
            return "POD/BOL attached"
        if RegExMatch(line, "i)\bsigned\s+" doc "\b")
            return "signed POD/BOL"
    }
    if (hasFile && kwFound != "")
        return "file attached + '" kwFound "' in the email"
    return ""
}

; Reply: received, thank you for the update. Typed only, you press send.
UpdateReply() {
    TruckStart("Replying to carrier...", 2)
    OpenReply(KEY_REPLY)
    TruckStep("Typing reply...")
    StartOfBody()
    TypeText("replyupd")
    Stat("reply")
    TruckDone("Reply ready - press send")
}

; Forward the open email (with the POD) to the customer. Fills the draft
; and stops, so you can check who it's going to before pressing send.
PodForward() {
    toList := CustomerEmails(ParseLoad(LoadText()))
    if (toList.Length = 0) {
        Popup("No customer email found", "No Ordered By / Primary Contact email`non the clipboard. Copy the load summary first.")
        return
    }

    ld := ParseLoad(LoadText())
    why := FwdLooksOff(ld, toList)
    if (why = "") {
        Log("  podfwd: auto, recipients ok")
        try TrayTip("POD forward ready for " toList.Length " customer contact" (toList.Length = 1 ? "" : "s") " - check To, press Send", "Haulkey", "Iconi Mute")
    } else {
        info := why "`n`n"
        for addr in toList
            info .= (A_Index > 1 ? "`n" : "") addr
        if (Popup("Forward the POD to:", info, "", true) != "ok") {
            Log("  POD forward cancelled at the recipient check")
            return
        }
    }
    BackToFront()
    Sleep(300)

    TruckStart("Opening forward...", 4)
    OpenReply(KEY_FORWARD, false)               ; always a fresh forward box
    Log("  forward opened, focused: " FocusedName())
    TruckStep("Adding customer emails...")
    for addr in toList
        PasteText(addr, true)
    TruckStep("Moving to the body...")
    TabToBody()                 ; To -> body, past any number of attachments
    TruckStep("Typing message...")
    StartOfBody()
    TypeText("forward")
    Stat("pod")
    TruckDone("Forward ready - check To, press send")
}

; "" when the POD forward recipients look fine (the box is skipped), else a
; short reason. One contact (no Primary Contact) is fine; the list comes only
; from the load's customer contacts and is already de-duplicated.
FwdLooksOff(info, list) {
    if (list.Length = 0)
        return "No customer address found."
    if (info.load = "")
        return "Couldn't read the load number."
    if (list.Length > 3)
        return "More than 3 recipients."
    for addr in list
        if !RegExMatch(addr, "i)^[A-Z0-9._%+\-]+@[A-Z0-9\-]+(\.[A-Z0-9\-]+)*\.[A-Z]{2,}$")
            return "Odd-looking address: " addr
    return ""
}

; Opens Front's Send & snooze menu. Press 1-4 for a quick pick, or choose
; in the menu yourself (Esc, arrows, Enter and clicks work as normal).
SendSnooze(frontKey := KEY_SEND_SNOOZE) {
    if (frontKey = KEY_SEND_SNOOZE && !ConfirmSend())   ; this one sends: check who gets it first
        return
    opened := A_TickCount
    Send(frontKey)
    SnoozeShow()
    SnoozeTitle(frontKey = KEY_SNOOZE ? "Snooze  (no message)" : "Send & snooze", UI_TEXT)

    ; Wait for: a number key, the wheel (handled by SnoozeMove / SnoozeConfirm),
    ; Enter on a highlighted tile, or a menu key / other key to pass through
    SNZ.sel := 0
    SNZ.choice := ""
    SNZ.frontPos := 0                       ; where Front's own highlight is (0 = nothing yet)
    SNZ.openedAt := opened
    ih := InputHook("L1 T6", "{Esc}{Enter}{Up}{Down}{Tab}")
    ih.KeyOpt("{LCtrl}{RCtrl}{LAlt}{RAlt}{LShift}{RShift}{LWin}{RWin}", "V")   ; let modifier keys through
    SNZ.ih := ih
    SNZ.waiting := true
    SetTimer(SnoozeCountdown, 30)           ; runs the little scene
    ih.Start()
    ih.Wait()
    SNZ.waiting := false

    Log("snooze card: end=" ih.EndReason " key=" ih.EndKey " input=" ih.Input " choice=" SNZ.choice " sel=" SNZ.sel)
    pick := ""
    if (SNZ.choice != "")                                           ; wheel click / tilt again
        pick := SNZ.choice
    else if (ih.EndReason = "EndKey" && ih.EndKey = "Enter" && SNZ.sel > 0)
        pick := SNOOZE_TILES[SNZ.sel][1]                            ; Enter on the highlighted tile
    else if (ih.EndReason = "Max" && SNOOZE_PICKS.Has(ih.Input))
        pick := ih.Input                                            ; number key
    else if (ih.EndReason = "Max" && (GetKeyState("Ctrl") || GetKeyState("Alt"))) {
        ; the "s" of a 2nd Ctrl+Alt+S: confirm the highlight, never type it
        if (SNZ.sel = 0) {
            SnoozeHide()
            return
        }
        pick := SNOOZE_TILES[SNZ.sel][1]
    }

    if (pick = "") {                                                ; not a pick: hand it to Front
        if (ih.EndReason = "EndKey" && ih.EndKey = "Escape") {
            Send("{Esc}")                                           ; close Front's menu
            SnoozeStealStart()                                      ; ...and he steals a box
            Stat("stolen")
            return
        }
        SnoozeHide()
        if (ih.EndReason = "EndKey")
            Send("{" ih.EndKey "}")
        else if (ih.EndReason = "Max")
            SendText(ih.Input)
        Log("  no pick: passed '" (ih.EndKey != "" ? ih.EndKey : ih.Input) "' to Front")
        return                                                      ; timed out: leave the menu
    }

    foiled := (SNZ.choice != "" && SNZ.started)   ; the truck escaped the robber
    SnoozePick(pick)                        ; light up the chosen tile
    untilText := SnoozeUntil(pick)
    if (SNZ.phase != "escape")
        SnoozeEscapeStart()                 ; the truck drives off on every snooze
    SnoozeTitle("Snoozing until " untilText "...", UI_TEXT)
    if (SNZ.frontPos = 0) {                 ; nothing moved in Front yet: make sure its menu is open
        left := Round(WAIT_LOAD * 1000) - (A_TickCount - opened)
        Sleep(Max(left, 300))
    }
    BackToFront()

    ; 1st choice: find the option in Front's real menu by its name and click it
    ; (works whatever order Front shows them in)
    if SnoozeClickOption(pick) {
        Stat("snooze")
        if foiled
            Stat("foiled")
        SnoozeTitle("💤  Snoozed until " untilText, "" UI_GOOD "")
        SnoozeHideLater(650)
        return
    }
    ; otherwise: Front's highlight usually already followed your scrolling; this
    ; only catches up the difference (number keys, very fast picks). Esc stops it.
    diff := SNOOZE_PICKS[pick] - SNZ.frontPos
    Loop Abs(diff) {
        if GetKeyState("Escape", "P")
            return SnoozeAbort()
        Send(diff > 0 ? "{Down}" : "{Up}")
        Sleep(70)
    }
    SNZ.frontPos := SNOOZE_PICKS[pick]
    if GetKeyState("Escape", "P")
        return SnoozeAbort()
    Log("  Enter (pick " pick ", position " SNOOZE_PICKS[pick] ", caught up " diff ")")
    Send("{Enter}")                         ; picks it: sends + snoozes
    Stat("snooze")
    if foiled
        Stat("foiled")
    SnoozeTitle("💤  Snoozed until " untilText, "" UI_GOOD "")
    SnoozeHideLater(650)
}

; How Front may write each option ("1 hour" can be "In 1h", "1 hour", "In 1 hour"...)
SNOOZE_NAME_RX := Map("15 min", "i)^(in\s*)?15\s*min", "30 min", "i)^(in\s*)?30\s*min", "1 hour", "i)^(in\s*)?1\s*h(ou)?r?\b"
                    , "2 hours", "i)^(in\s*)?2\s*h", "Later today", "i)^later\s*today", "This evening", "i)^this\s*evening"
                    , "Tomorrow", "i)^tomorrow", "This week", "i)^(later\s*)?this\s*week", "Next week", "i)^next\s*week")

; Looks for the tile's option in Front's open snooze menu and clicks it.
; Returns false if it can't find it (then the script counts rows instead).
SnoozeClickOption(key) {
    name := ""
    for tile in SNOOZE_TILES
        if (tile[1] = key)
            name := tile[2]
    if !SNOOZE_NAME_RX.Has(name)
        return false
    t0 := A_TickCount
    ok := UiaClick(SNOOZE_NAME_RX[name], [50011, 50007, 50000])   ; menu item / list item / button (not plain text: could be email text)
    Log("  snooze by name '" name "': " (ok ? "clicked" : "not found, counting rows") " (" (A_TickCount - t0) " ms)")
    return ok
}

; Moves Front's own menu highlight to the option of this tile, as you scroll,
; so when you stop there's nothing left to do but press Enter.
SnoozeSyncFront(key) {
    try {
        if !SNOOZE_PICKS.Has(key)
            return
        if (A_TickCount - SNZ.openedAt < 400)      ; Front's menu may not be open yet: catch up later
            return
        diff := SNOOZE_PICKS[key] - SNZ.frontPos
        if diff
            Send(diff > 0 ? "{Down " diff "}" : "{Up " (-diff) "}")
        SNZ.frontPos := SNOOZE_PICKS[key]
    }
}

; "2:15 PM" / "tomorrow 9:00 AM" for a tile key
SnoozeUntil(key) {
    for tile in SNOOZE_TILES
        if (tile[1] = key)
            return SnoozeWhen(tile[3], true)
    return ""
}

SnoozeTitle(text, color) {
    try {
        SNZ.title.Opt("c" color)
        SNZ.title.Value := text
    }
}

; Esc while the snooze keys were being sent: stop, close Front's menu.
SnoozeAbort() {
    KeyWait("Escape")
    Send("{Esc}")
    SnoozeHide()
}

; Closes the card after a moment (unless a new one opened in the meantime).
SnoozeHideLater(ms) {
    tok := SNZ.tok
    SetTimer(() => (SNZ.tok = tok ? SnoozeHide() : 0), -ms)
}

; Ctrl+Alt+S: opens snooze, or confirms the highlighted tile if the card is open
; Is a reply / draft open in Front? (its Send button is on screen)
DraftOpen() {
    static uia := 0
    found := false
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        root := 0, el := 0, cond := 0
        ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
        v := Buffer(24, 0), bstr := DllCall("OleAut32\SysAllocString", "str", "Send", "ptr")
        NumPut("ushort", 8, v, 0), NumPut("ptr", bstr, v, 8)
        ComCall(23, uia, "int", 30005, "ptr", v, "ptr*", &cond)          ; Name = "Send"
        ComCall(5, root, "int", 4, "ptr", cond, "ptr*", &el)              ; FindFirst
        DllCall("OleAut32\SysFreeString", "ptr", bstr)
        found := el != 0
        if el
            ObjRelease(el)
        ObjRelease(cond), ObjRelease(root)
    } catch
        return true                                   ; can't tell: keep the old behaviour
    return found
}

; Send & snooze sends the email, so first show who it goes to and wait for
; Send (Enter) or Cancel (Esc). Returns true only if you chose Send.
ConfirmSend() {
    list := DraftRecipients()
    Log("  send & snooze recipients: " (list.Length ? list.Length : "none read"))
    info := ""
    for line in list
        info .= (A_Index > 1 ? "`n" : "") line
    if (info = "")
        info := "Couldn't read the recipients.`nCheck the To and Cc lines in Front."
    ok := Popup("Send this email?", info, "", true) = "ok"
    if !ok {
        Log("  send & snooze cancelled at the recipient check")
        return false
    }
    BackToFront()
    Sleep(300)
    return true
}

; Reads the To / Cc / Bcc lines of the reply that's open in Front (the one
; above its Send button). Returns lines like "To:   name@example.com".
; Empty if it can't find them - the confirmation box says so.
DraftRecipients() {
    static uia := 0
    out := [], items := [], seen := Map()
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        hwnd := (EDGE_WIN && WinExist("ahk_id " EDGE_WIN)) ? EDGE_WIN : WinExist("A")
        root := 0
        ComCall(6, uia, "ptr", hwnd, "ptr*", &root)                     ; ElementFromHandle
        ; button / text / list item / link / custom (recipient chips are one of these)
        for typ in [50000, 50020, 50007, 50005, 50025]
            for it in UiaList(uia, root, typ) {
                it.typ := typ
                items.Push(it)
            }
        ObjRelease(root)
        k := A_ScreenDPI / 96

        send := 0                                   ; the reply's Send button (lowest one on screen)
        for it in items
            if (it.typ = 50000 && it.name = "Send" && (!send || it.t > send.t))
                send := it
        if !send
            throw Error("no Send button")

        labels := []                                ; To / Cc / Bcc labels of that reply
        toLab := 0
        for it in items
            if (it.b <= send.t && RegExMatch(it.name, "i)^To:?$") && (!toLab || it.t > toLab.t))
                toLab := it
        if !toLab
            throw Error("no To line")
        for it in items
            if (it.t >= toLab.t && it.b <= send.t && RegExMatch(it.name, "i)^(To|Cc|Bcc):?$"))
                labels.Push(it)

        for lab in labels {
            word := StrTitle(RTrim(lab.name, ":")) ":"
            bottom := lab.b + 34 * k                 ; its row, plus one wrapped row
            for other in labels
                if (other.t > lab.t + 4 * k && other.t - 2 < bottom)
                    bottom := other.t - 2            ; stop at the next label
            for it in items {
                cy := (it.t + it.b) // 2
                if (it = lab || it.l < lab.r - 2 || cy < lab.t - 6 * k || cy > bottom || it.b > send.t)
                    continue
                if RegExMatch(it.name, "i)" EMAIL, &m)
                    who := m[1]
                else if ((it.typ = 50000 || it.typ = 50007)  ; a chip that shows a name only
                      && StrLen(it.name) > 1 && !RegExMatch(it.name, "i)^(To|Cc|Bcc|Send|Add|Remove|More|Close|x|×)\b"))
                    who := it.name
                else
                    continue
                key := word StrLower(who)
                if seen.Has(key)
                    continue
                seen[key] := true
                out.Push(Format("{:-5}", word) who)
            }
        }
    } catch as err
        Log("  recipients: " err.Message)
    for it in items
        try ObjRelease(it.el)
    return out
}

; Snooze without writing anything (Front's own snooze, key S in Front).
SnoozeOnlyKey() {
    Log("snooze only" (SnoozeIsOpen() ? " (confirm)" : ""))
    if SnoozeIsOpen()
        SnoozeConfirm()
    else
        Guarded(() => SendSnooze(KEY_SNOOZE))
}

SnoozeKey() {
    Log("Ctrl+Alt+S" (SnoozeIsOpen() ? " (confirm)" : ""))
    if !SnoozeIsOpen() && !DraftOpen() {             ; nothing written: plain snooze instead
        Log("  no draft open -> snooze only")
        return SnoozeOnlyKey()
    }
    if SnoozeIsOpen()
        SnoozeConfirm()
    else
        Guarded(SendSnooze)
}


; Unreachable (Ctrl+Alt+N): copies a one-line note for our system. No email is opened or sent.
Unreachable() {
    NoAnswer()                                    ; 1) the "couldn't reach you" reply (counts the stat)
    Sleep(400)                                    ; let the typing finish before the clipboard changes
    mins := CFG.Has("retrymins") ? CFG["retrymins"] : "30"
    if !RegExMatch(mins, "^\d+$")
        mins := "30"
    A_Clipboard := "Driver and dispatcher are currently unreachable, will try again in " mins " minutes."   ; 2) note for our system
    try ClipWait(1)
    UnreachableNote()
}

; Small note that doesn't block anything and goes away by itself.
UnreachableNote() {
    W := 330, H := 44
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 +E0x20")
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w4 h" H " Background" UI_ACCENT)
    g.SetFont("s10 w600 c" UI_TEXT, "Segoe UI")
    g.AddText("x16 y0 w" (W - 24) " h" H " +0x200", "✔  Reply ready · note copied for our system")
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b, true)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    g.Show("NA x" (l + (r - l - sw) // 2) " y" (b - sh - Round(80 * A_ScreenDPI / 96)) " w" W " h" H)
    SetTimer(Gone, -2500)
    Gone() {
        try g.Destroy()
    }
}

; (Not used any more: Ctrl+Alt+N now runs Unreachable.)
; Reply: couldn't get hold of anyone, call my direct number (signature has it).
; Typed only, you press send.
NoAnswer() {
    TruckStart("Replying: couldn't reach you...", 2)
    OpenReply(KEY_REPLY_ALL)
    TruckStep("Typing reply...")
    StartOfBody()
    TypeText("noanswer")
    Stat("noanswer")
    TruckDone("Reply ready - press send")
}

; Reply to the ratecon email: driver "empty" (Booked) or "on site" (Checked In).
ConfirmedInfo() {
    raw := LoadText()
    if RegExMatch(raw, "i)Driver\s*Information|Tractor\s*Number|Empty\s*City")
        return CallFlow(raw)                  ; booked-load email: the call card
    info := ParseLoad(raw)                    ; driver = carrier contact? then "once you're..."
    same := SameName(info.driver, info.carrierFull)
    Log("  driver '" info.driver "' / contact '" info.carrierFull "' -> same: " same)
    pick := ChooseState(same)                 ; E = empty, O = on site, D = talking to the driver
    if !IsObject(pick)
        return
    BackToFront()

    TruckStart("Replying to ratecon email...", 2)
    OpenReply(KEY_REPLY)
    TruckStep("Typing reply...")
    StartOfBody()
    TypeText(pick.you ? "confirm_you" : "confirm", Map("{state}", pick.state, "{name}", FirstName(info.carrierFull)))
    Stat("confirm")
}

; Reply all in the carrier's thread asking for the driver's ETA.
EtaRequest() {
    TruckStart("Replying: ETA request...", 2)
    OpenReply(KEY_REPLY_ALL)
    TruckStep("Typing reply...")
    StartOfBody()
    TypeText("eta")
    Stat("eta")
    TruckDone("Reply ready - press send")
}

; Reply in the carrier's thread asking for the POD. Typed only, you press send.
PodRequest() {
    TruckStart("Replying: POD request...", 2)
    OpenReply(KEY_REPLY)
    TruckStep("Typing reply...")
    StartOfBody()
    TypeText("podreq")
    Stat("podreq")
    TruckDone("Reply ready - press send")
}

UpdateRequest() {
    raw  := LoadText()
    info := ParseLoad(raw)

    ; After 17:00 also send to the after-hours / tracking contact
    toList := [info.email]
    afterHours := Grab(raw, "i)(?:Tracking\s*Info|After\s*Hours|Afterhours)[\s\S]*?\b" EMAIL "\b")
    if (CtHour() >= 17 && afterHours != info.email)            ; 5 PM Central
        toList.Push(afterHours)

    if RegExMatch(raw, "i)\b(picked|unloading|in[\s\-]?transit|en[\s\-]?route)\b")
        msg := "update_del"
    else if RegExMatch(raw, "i)\b(checked[\s\-]?in|loading|dispatched)\b|\bbooked\b(?!\s*by)")
        msg := "update_pu"
    else
        msg := "update"

    TruckStart("Update request...", 6)      ; 5 steps inside OpenDraft + body
    OpenDraft(toList, info.rep, BuildSubject(info), info.name)
    TruckStep("Typing message...")
    TypeText(msg)
    Stat("update")
    TruckDone("Update request ready - press send")
}

DriverDetails() {
    raw  := LoadText()
    info := ParseLoad(raw)

    items := []
    for it in StrSplit(CustomFill(GetText("driver_items")), "`n", "`r")
        if (Trim(it) != "")
            items.Push(Trim(it))

    if RegExMatch(raw, "i)targeted|high\s*value") {
        items.Push("👤 Same driver on PU and DEL?")
        items.Push("🛡️ Will the driver be dropping at a secured yard/facility, or delivering it straight? (send address if dropping off)")
        items.Push("⭐ Driver is aware that the freight is a targeted commodity and cannot be left unsupervised.")
    }

    TruckStart("Driver details request...", 6)
    OpenDraft([info.email], info.rep, BuildSubject(info), info.name)
    TruckStep("Typing the list...")
    TypeText("driver_intro")
    Send("{Enter}")
    TypeBullets(items)
    Send("{Enter}{Enter}")
    Short()
    TypeText("driver_end")
    Stat("driver")
    TruckDone("Driver details ready - press send")
}

Detention() {
    global RATE
    RATE := RATE_DEFAULT                                              ; $50/hr unless changed in the window
    raw  := LoadText()
    info := ParseLoad(raw)

    ; Which appointment is billed: receiver if delivered, otherwise shipper
    delivered := RegExMatch(raw, "i)\b(Delivered|Discharged|Completed)\b")
    where     := delivered ? "RECEIVER" : "SHIPPER"

    shipAppt := Grab(raw, "i)Origin[\s\S]*?" TIME_RE) || "N/A"
    recvAppt := Grab(raw, "i)Destination[\s\S]*?" TIME_RE) || "N/A"
    appt := delivered ? recvAppt : shipAppt
    if (appt = "N/A")
        appt := Grab(raw, "i)(?:Appt|Appointment|Scheduled)[\s#:]*(\d{1,2}:\d{2}\s*(?:AM|PM)?)") || "N/A"

    ; Both appointments shown in the popups; ">>" marks the billed one
    apptLine := (delivered ? "   " : ">> ") "Shipper   " (info.origin != "" ? info.origin "   " : "") shipAppt "`n"
              . (delivered ? ">> " : "   ") "Receiver  " (info.dest != "" ? info.dest "   " : "") recvAppt

    ; One paper sheet for both times (Enter = next / done, Esc = cancel).
    ; It starts on the side picked above; the switch on the card flips shipper / receiver.
    sides := Map("SHIPPER", {appt: shipAppt, place: info.origin}, "RECEIVER", {appt: recvAppt, place: info.dest})
    sides[where].appt := appt                          ; (keeps the "Appt / Scheduled" fallback)
    pod := DetentionCard(where, appt, delivered ? info.dest : info.origin, sides)
    if !IsObject(pod)
        return
    where := pod.where, appt := pod.appt
    kind := (where = "RECEIVER") ? "delivery" : "pickup"
    arr := pod.arr
    ; No detention if the driver arrived after the appointment window closed
    ; (pickup window at the shipper, delivery window at the receiver)
    if pod.late {
        Stat("late")
        Popup("No detention: driver was late"
            , StrTitle(kind) " window   " appt "`nDriver arrived    " PadTime(arr)
            . "`n`nThe driver arrived after the " kind " window,`nso no detention is payable. Nothing was drafted.")
        return
    }
    dep := pod.dep
    RATE := pod.rate                                                  ; this request only
    BackToFront()                                                     ; the card had the focus

    mins := 0, billMin := 0, amount := 0, startMin := 0, billFrom := 0
    try {
        startMin := ToMinutes(arr)
        mins := ToMinutes(dep) - startMin
        if (mins <= 0)              ; left after midnight, e.g. 1900 -> 0230
            mins += 1440
        total := HrsMin(mins)

        ; the detention clock starts at the appointment (start of a window), or at
        ; arrival if the driver came after it: early arrival time is never billed
        billFrom := mins
        if RegExMatch(appt, "i)(\d{1,2}:\d{2}\s*(?:AM|PM)?)", &am) {
            early := ToMinutes(am[1]) - startMin          ; minutes the driver was early
            if (early < -720)                              ; appointment just after midnight
                early += 1440
            else if (early > 720)                          ; arrival just after midnight, appt before
                early -= 1440
            if (early > 0)
                billFrom := Max(0, mins - early)
        }
        ; everything after the free hours is billed by the minute
        billMin := Max(0, billFrom - FREE_HOURS * 60)
        amount := Round(billMin * RATE / 60, 2)
        if (billMin > 0) {
            detHrs := HrsMin(billMin) " @ $" RATE "/hr"
            charge := "$" Money(amount)
        } else {
            detHrs := "0 (under " FREE_HOURS " free hrs)"
            charge := "$0"
        }

        arrShown := PadTime(arr)
        depShown := PadTime(dep)
    } catch {
        total := detHrs := charge := "Pending verification"
        arrShown := arr
        depShown := dep
    }

    subject := BuildSubject(info, "DETENTION REQUEST" . (info.load != "" ? " - Load #" info.load : ""))

    ; To = customer (Ordered By + Primary Contact), no CC, greeting uses the Ordered By first name
    ClockStart("Detention request...", Mod(startMin + mins - billFrom, 1440), billFrom, billMin, amount)   ; punch clock from the appointment (early time left out)
    greetName := FirstName(info.ordFull)
    OpenDraft(CustomerEmails(info), "", subject, greetName)
    TruckStep("Typing detention details...")

    SendText("Please see the detention details for this load below:")
    Send("{Enter}")

    ; Pasted as HTML: labels bold, values highlighted yellow,
    ; and the amount requested bold + highlighted so it stands out
    html := "• <b>Appointment:</b> " . Hl(appt)
          . "<br>• <b>Arrival:</b> " . Hl(arrShown)
          . "<br>• <b>Departure:</b> " . Hl(depShown)
          . "<br>• <b>Detention Hours:</b> " . Hl(detHrs)
          . "<br>• <b>Total:</b> " . Hl("<b>" charge "</b>")
          . "<br><br>Please see the bills attached and let us know if you need anything else."
    SetHtmlClipboard(html)
    Short()
    Send("^v")
    Stat("detention")
    Stat("money", amount)
    StatAtLeast("bigdet", amount)
    TruckDone("Detention request ready - press send")
}


; Lumper request (picker only): asks for the amount and how to pay, then drafts a
; new email to the lumper address from Menu > Settings. Draft only: you press Send.
LumperRequest() {
    info := ParseLoad(LoadText())
    ans := LumperCard()
    if !IsObject(ans)
        return
    BackToFront()
    subject := BuildSubject(info, "LUMPER REQUEST" . (info.load != "" ? " - Load #" info.load : ""))
    TruckStart("Lumper request...", 6)
    OpenDraft([CFG["lumpermail"]], "", subject, "", false)   ; no greeting line from OpenDraft: the body has its own
    TruckStep("Typing lumper request...")
    SendText("Hello team,")
    Send("{Enter}{Enter}")
    SendText("There is a lumper at the receiver.")
    Send("{Enter}")
    SendText("Please send $" Format("{:.2f}", ans.amount) " via " ans.pay ".")
    Stat("lumper")
    TruckDone("Lumper request ready - press send")
}

; Small pop-up: amount + pay method (+ the lumper email when it isn't saved yet).
; Returns {amount, pay} (settings already saved) or "" when cancelled.
LumperCard() {
    res := {ok: false, amount: 0, pay: CFG["lumperpay"]}
    if !(res.pay = "EFS" || res.pay = "Comcheck" || res.pay = "Relay")
        res.pay := "EFS"
    needMail := (Trim(CFG["lumpermail"]) = "")
    W := 380, X := 26, TW := W - 2 * X
    g := Gui("+AlwaysOnTop -Caption +ToolWindow")
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)
    g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
    g.AddText("x" X " y20 w" TW, "LUMPER REQUEST")
    g.SetFont("s9 w700 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y48 w" TW, "AMOUNT")
    g.SetFont("s16 w700 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y66 w22 h34 +0x200", "$")
    g.SetFont("s16 w400 c" UI_TEXT, "Segoe UI")
    amt := g.AddEdit("x" (X + 24) " y66 w" (TW - 24) " r1 -E0x200 Background" UI_PANEL)
    g.SetFont("s9 w700 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y116 w" TW, "PAY VIA")
    g.SetFont("s10 w600", "Segoe UI")
    bw := (TW - 16) // 3
    btns := []
    for i, opt in ["EFS", "Comcheck", "Relay"] {
        b := g.AddText("x" (X + (i - 1) * (bw + 8)) " y134 w" bw " h34 Center +0x200", opt)
        b.OnEvent("Click", PayFn(opt))
        btns.Push({ctl: b, value: opt})
    }
    y := 184
    mail := ""
    if needMail {
        g.SetFont("s9 w700 c" UI_DIM, "Segoe UI")
        g.AddText("x" X " y" y " w" TW, "LUMPER EMAIL  (saved in Settings)")
        g.SetFont("s11 w400 c" UI_TEXT, "Segoe UI")
        mail := g.AddEdit("x" X " y" (y + 18) " w" TW " r1 -E0x200 Background" UI_PANEL)
        y += 62
    }
    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    bw2 := (TW - 12) // 2
    g.AddText("x" X " y" y " w" bw2 " h38 Center +0x200 Background" UI_ACCENT, "OK   (Enter)").OnEvent("Click", Enter)
    g.SetFont("s10 w600 c" UI_DIM, "Segoe UI")
    g.AddText("x" (X + bw2 + 12) " y" y " w" bw2 " h38 Center +0x200 Background" UI_PANEL, "Cancel   (Esc)").OnEvent("Click", Close)
    g.AddButton("x-200 y-200 w10 h10 Default").OnEvent("Click", Enter)
    g.OnEvent("Escape", Close)
    g.OnEvent("Close", Close)
    H := y + 62
    Paint()
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    g.Show("x" (l + (r - l - sw) // 2) " y" (t + (b - t - sh) // 2) " w" W " h" H)
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    amt.Focus()
    ModalWait(g.Hwnd)
    return res.ok ? res : ""

    PayFn(opt) => (*) => (res.pay := opt, Paint())
    Paint() {
        for b in btns
            ColSet(b.ctl, b.value = res.pay ? UI_ACCENT : UI_PANEL, b.value = res.pay ? "FFFFFF" : UI_DIM)
    }
    Amount() {
        v := RegExReplace(amt.Value, "[\s$]")
        if (InStr(v, ",") && !InStr(v, ".") && RegExMatch(v, ",\d{1,2}$"))   ; "62,50" = 62.50
            v := StrReplace(v, ",", ".")
        v := StrReplace(v, ",")                             ; "1,250.00" = 1250.00
        return (IsNumber(v) && v > 0) ? Round(Number(v), 2) : 0
    }
    Enter(*) {
        if !Amount()
            return amt.Focus()
        if (needMail && !RegExMatch(Trim(mail.Value), "^\S+@\S+\.\S+$"))
            return mail.Focus()
        res.amount := Amount()
        SaveSetting("lumperpay", res.pay)
        if needMail
            SaveSetting("lumpermail", Trim(mail.Value))
        res.ok := true
        g.Destroy()
    }
    Close(*) {
        g.Destroy()
    }
}

; Layover request to the customer (Ordered By + Primary Contact).
; A small window asks for the days and the rate per day.
Layover() {
    raw  := LoadText()
    info := ParseLoad(raw)
    toList := CustomerEmails(info)
    if (toList.Length = 0) {
        Popup("No customer email found", "No Ordered By / Primary Contact email found.`nCopy the load summary first.")
        return
    }
    delivered := RegExMatch(raw, "i)\b(Delivered|Discharged|Completed)\b")
    where := delivered ? "RECEIVER" : "SHIPPER"
    place := delivered ? info.dest : info.origin
    appt := Grab(raw, "i)" (delivered ? "Destination" : "Origin") "[\s\S]*?" TIME_RE) || "N/A"
    lay := LayoverCard(where, appt, place)
    if !IsObject(lay)
        return
    BackToFront()
    total := lay.days * lay.rate
    subject := BuildSubject(info, "LAYOVER REQUEST" . (info.load != "" ? " - Load #" info.load : ""))
    TruckStart("Layover request...", 6)
    OpenDraft(toList, "", subject, FirstName(info.ordFull))
    TruckStep("Typing layover details...")
    SendText("Please see the layover details for this load below:")
    Send("{Enter}")
    html := "• <b>Location:</b> " . Hl((place != "" ? place " (" StrTitle(where) ")" : StrTitle(where)))
          . "<br>• <b>Scheduled Appointment:</b> " . Hl(appt)
          . "<br>• <b>Layover:</b> " . Hl(lay.days " day" (lay.days = 1 ? "" : "s") " @ $" Money(lay.rate) "/day")
          . (lay.reason != "" ? "<br>• <b>Reason:</b> " . Hl(lay.reason) : "")
          . "<br>• <b>Layover Requested:</b> " . Hl("<b>$" Money(total) "</b>")
          . "<br><br>Please let us know if you need anything else."
    SetHtmlClipboard(html)
    Short()
    Send("^v")
    Stat("layover")
    Stat("money", total)
    TruckDone("Layover request ready - press send")
}

; Days, rate per day (typed each time, max LAYOVER_MAX) and an optional reason.
; Enter = next / done, Esc = cancel. Returns {days, rate, reason} or "".
LayoverCard(where, appt, place) {
    res := {ok: false, days: 1, rate: 0, reason: ""}
    W := 460, X := 26, TW := W - 2 * X, RX := X + TW
    g := Gui("+AlwaysOnTop -Caption +ToolWindow")
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)
    g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
    g.AddText("x" X " y20 w" TW, "LAYOVER  ·  " where)
    g.SetFont("s18 w700 c" UI_TEXT, "Segoe UI")
    g.AddText("x" X " y38 w" TW " +0xC", "Appointment   " appt)
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    yt := ApptYourTime(appt, place)
    g.AddText("x" X " y72 w" TW " +0xC", place (yt != "" ? "      " yt : ""))
    edits := []
    for i, lbl in ["DAYS", "RATE PER DAY  ($, max " LAYOVER_MAX ")"] {
        ex := X + (i - 1) * (TW // 2 + 6), ew := TW // 2 - 6
        g.SetFont("s9 w700 c" UI_DIM, "Segoe UI")
        g.AddText("x" ex " y102 w" ew, lbl)
        g.SetFont("s16 w400 c" UI_TEXT, "Segoe UI")
        e := g.AddEdit("x" ex " y120 w" ew " r1 -E0x200 Background" UI_PANEL, i = 1 ? 1 : "")
        e.OnEvent("Change", Update)
        edits.Push(e)
    }
    g.SetFont("s9 w700 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y168 w" TW, "REASON  (optional)")
    g.SetFont("s11 w400 c" UI_TEXT, "Segoe UI")
    reason := g.AddEdit("x" X " y186 w" TW " r1 -E0x200 Background" UI_PANEL)
    g.AddText("x" X " y230 w" TW " h1 Background" UI_PANEL)
    g.SetFont("s11 w700 c" UI_TEXT, "Segoe UI")
    g.AddText("x" X " y246 w120", "Layover")
    g.SetFont("s11 w400 c" UI_TEXT, "Segoe UI")
    calc := g.AddText("x" (RX - 260) " y246 w260 Right", "")
    g.SetFont("s22 w800 c" UI_GOLD "", "Segoe UI")
    total := g.AddText("x" X " y274 w" TW " h40 Right +0xC", "")
    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    bw := (TW - 12) // 2
    g.AddText("x" X " y330 w" bw " h38 Center +0x200 Background" UI_ACCENT, "Done   (Enter)").OnEvent("Click", Enter)
    g.SetFont("s10 w600 c" UI_DIM, "Segoe UI")
    g.AddText("x" (X + bw + 12) " y330 w" bw " h38 Center +0x200 Background" UI_PANEL, "Cancel   (Esc)").OnEvent("Click", Close)
    g.AddButton("x-200 y-200 w10 h10 Default").OnEvent("Click", Enter)
    g.OnEvent("Escape", Close)
    g.OnEvent("Close", Close)
    H := 392
    Update()
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    g.Show("x" (l + (r - l - sw) // 2) " y" (t + (b - t - sh) // 2) " w" W " h" H)
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    edits[1].Focus()
    ModalWait(g.Hwnd)
    return res.ok ? res : ""

    Num(ctl) {
        v := Trim(StrReplace(StrReplace(ctl.Value, ",", "."), "$", ""))
        return (IsNumber(v) && v > 0) ? Number(v) : 0
    }
    Update(*) {
        d := Num(edits[1]), rt := Num(edits[2])
        try {
            over := rt > LAYOVER_MAX
            calc.Value := over ? "" : (d && rt) ? d " day" (d = 1 ? "" : "s") "   ×   $" Money(rt) : ""
            total.Opt(over ? "c" UI_BAD "" : "c" UI_GOLD "")
            total.Value := over ? "Max $" LAYOVER_MAX " per day" : (d && rt) ? "$" Money(d * rt) : ""
        }
    }
    Enter(*) {
        if (g.FocusedCtrl = edits[1] && Num(edits[1]))
            return edits[2].Focus()
        if !Num(edits[1])
            return edits[1].Focus()
        if (!Num(edits[2]) || Num(edits[2]) > LAYOVER_MAX)
            return edits[2].Focus()
        res.ok := true, res.days := Num(edits[1]), res.rate := Num(edits[2]), res.reason := Trim(reason.Value)
        g.Destroy()
    }
    Close(*) {
        g.Destroy()
    }
}


; =====================================================================
;  TRUCK PROGRESS BAR
;  A small dark bar at the top center of the screen Front is on. It can't
;  take focus and clicks pass through it, so Front keeps getting every key.
;  The truck glides toward the warehouse as each hotkey works. Behind it the
;  road burns: white-hot right behind the truck, cooling through orange and
;  red to embers and smoke, each flame flickering on its own. When the truck
;  arrives the fire burns out, the warehouse lights up and the bar fades.
; =====================================================================

TK := {gui: "", party: -1, lbl: "", truck: "", house: "", road: "", flames: [], phase: []
     , W: 340, H: 58, truckW: 48, truckH: 24, houseW: 44, houseH: 30, ground: 50, slotW: 14, look: "", step: ""
     , total: 1, done: 0, x: 0, target: 0, active: false
     , arrivedAt: 0, hideAt: 0, t0: 0, alpha: 0
     , crowd: "", disco: "", lampL: "", lampR: "", stars: []}
BAR_MODE := "truck"        ; "truck" = progress bar, "clock" = detention punch clock

; Fire colors from hottest (right behind the truck) to coolest; the last
; three are smoke. Change these to restyle the fire.
FIRE_COLORS := ["FFF4C2", "FFE066", "FFC233", "FF9A1F", "FF7417", "F2541B"
              , "D63A1E", "A82C1E", "7A2A22", "8A8A94", "6A6A73", "4C4C55"]
FIRE_SMOKE_FROM := 10      ; from this color on, flames become smoke
FIRE_COOL_PX    := 16      ; how fast the trail cools with distance (px per color)
NIGHT_BG := "0C1026"       ; party night sky
PARTY_COLORS := ["pink", "green", "blue", "yellow"]

; Is the active window the browser Front runs in? (Settings > Browser)
FrontWindow() {
    b := CFG.Has("browser") ? CFG["browser"] : "Edge"
    return (b != "Chrome" && WinActive("ahk_exe msedge.exe")) || (b != "Edge" && WinActive("ahk_exe chrome.exe"))
}

; Friday after 4 PM: party mode everywhere
; Friday after 4 PM US Central time (your work clock, not the PC clock)
; Off in Settings, in work mode, or ended for today (PARTY_OFF_DAY, saved in the ini) = no party anywhere
PartyNow() => (CFG["party"] = "On" && CFG["workmode"] != "On" && PARTY_OFF_DAY != FormatTime(ZoneNow("CT"), "yyyyMMdd")
    && FormatTime(ZoneNow("CT"), "WDay") = 6 && CtHour() >= 16)
CtHour() => Integer(FormatTime(ZoneNow("CT"), "H"))

TruckStartX() => TRUCK_FLIP ? TK.W - 12 - TK.truckW : 12
TruckEndX()   => TRUCK_FLIP ? 12 + TK.houseW + 4 : TK.W - 12 - TK.houseW - 4 - TK.truckW

; Which truck picture: party truck (Friday), golden (500 PODs) or the normal one.
; night = add the night-sky version suffix.
TruckSpriteName(now, party, scale2 := true) {
    if party
        return (Mod(now // 260, 2) ? "party_b" : "party_a") (TRUCK_FLIP ? "" : "_r") "_n"
    name := (TRUCK_FLIP ? "truck_l" : "truck_r") (UNLOCKED.Has("pod500") ? "_gold" : "")
    return name
}

; Starts the truck at the beginning of the road. total = number of steps.
TruckStart(label, total) {
    global BAR_MODE
    if !ANIMATION || CFG["workmode"] = "On"               ; work mode: no truck bar
        return
    BAR_MODE := "truck"
    party := PartyNow()
    if (party != TK.party || TK.look != CFG["theme"] "|" CFG["accent"])   ; follows the current theme
        TruckRebuild(party)
    SetTimer(TruckTick, 0)
    TK.total     := Max(total, 1)
    TK.done      := 0
    TK.active    := true
    TK.arrivedAt := 0
    TK.hideAt    := 0
    TK.x := TK.target := TruckStartX()
    TK.lbl.Opt("c" UI_TEXT)
    TK.lbl.Value := (party ? "Friday!  " : "") label
    TK.step.Value := TK.total > 1 ? "0 / " TK.total : ""
    PicSwap(TK.house, "warehouse" (party ? "_lit_n" : ""), TK.houseW, TK.houseH)
    for i, f in TK.flames {
        f.level := -1
        try f.ctl.Visible := false
    }
    TruckDraw(false, A_TickCount)

    FrontScreen(&l, &t, &r, &b)
    sw := Round(TK.W * A_ScreenDPI / 96)
    TK.alpha := 0
    WinSetTransparent(0, TK.gui.Hwnd)
    TK.gui.Show("NA x" (l + (r - l - sw) // 2) " y" (t + 8) " w" TK.W " h" TK.H)
    TK.t0 := A_TickCount
    BackToFront()                       ; extra safety: Front keeps focus
    SetTimer(TruckTick, 15)
}

; Moves the truck one step closer to the warehouse.
TruckStep(label := "") {
    if (BAR_MODE = "clock")
        return ClockLabel(label)
    if !ANIMATION || !TK.active
        return
    TK.done := Min(TK.done + 1, TK.total)
    if (label != "")
        TK.lbl.Value := (TK.party ? "Friday!  " : "") label
    try TK.step.Value := TK.total > 1 ? TK.done " / " TK.total : ""
    s := TruckStartX(), e := TruckEndX()
    TK.target := s + (e - s) * TK.done / (TK.total + 1)   ; last stretch is saved for "done"
}

; Drives to the warehouse and shows the message in green.
; The burn-out and fade happen once it arrives (see TruckTick).
TruckDone(msg := "") {
    if (BAR_MODE = "clock")
        return ClockDone(msg)
    if !ANIMATION || !TK.active
        return
    TK.active := false
    TK.lbl.Opt("c" UI_GOOD "")
    TK.lbl.Value := "✔  " (msg != "" ? msg : "Delivered!")
    try TK.step.Value := ""
    TK.target := TruckEndX()
}

; Hides the truck right away (cancelled, or nothing to do).
TruckHide() {
    TK.active := false
    TK.hideAt := 0
    SetTimer(TruckTick, 0)
    if IsObject(TK.gui)
        TK.gui.Hide()
    ClockHide()
}

; (Re)builds the bar: normal, or the night party version (taller, with a
; crowd and flashing lamps).
TruckRebuild(party) {
    if IsObject(TK.gui)
        TK.gui.Destroy()
    TK.party := party
    TK.look := CFG["theme"] "|" CFG["accent"]
    TK.H := party ? 92 : 58
    TK.ground := TK.H - 8
    TK.truckH := party ? 32 : 24
    TK.flames := [], TK.phase := [], TK.stars := []
    ; no focus (0x08000000), clicks pass through (0x20), double-buffered (0x02000000)
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 +E0x20 +E0x02000000")
    g.BackColor := party ? NIGHT_BG : UI_BG
    g.MarginX := 0
    g.MarginY := 0
    if !party
        g.AddText("x0 y0 w" TK.W " h2 Background" UI_ACCENT)               ; thin line in your color
    g.SetFont("s9 w600 c" UI_TEXT, "Segoe UI")
    TK.lbl  := g.AddText("x12 y5 h18 w" (TK.W - 70) " +0xC +0x80", "")   ; what it's doing now; 0x80: show & as-is
    g.SetFont("s9 w600 c" UI_DIM, "Segoe UI")
    TK.step := g.AddText("x" (TK.W - 56) " y5 h18 w44 Right", "")         ; step 2 / 4
    gy := TK.ground
    TK.road := g.AddText("x12 y" gy " h2 w" (TK.W - 24) " Background" (party ? "2D2D44" : UI_PANEL))

    if party {
        TK.crowd := AddPic(g, "crowd_0_n", TK.W // 2 - 100, gy - TK.truckH - 30, 200, 28)
        TK.lampL := AddPic(g, "lamp_pink_n", 2, gy - 28, 8, 28)
        TK.lampR := AddPic(g, "lamp_blue_n", TK.W - 10, gy - 28, 8, 28)
    }

    ; one flame per spot along the road
    g.SetFont("s8 w400", "Segoe UI Emoji")
    slots := (TK.W - 24) // TK.slotW
    Loop slots {
        sx := 12 + (A_Index - 1) * TK.slotW
        ctl := g.AddText("x" sx " y" (gy - 18) " w" TK.slotW " h18 Center Hidden c" FIRE_COLORS[1], "🔥")
        TK.flames.Push({ctl: ctl, cx: sx + TK.slotW // 2, level: -1, glyph: "🔥"})
        TK.phase.Push(Random(0.0, 6.28))
    }

    ; pixel-art warehouse and truck (each art pixel = 2 screen pixels)
    houseX   := TRUCK_FLIP ? 12 : TK.W - 12 - TK.houseW
    TK.house := AddPic(g, party ? "warehouse_lit_n" : "warehouse", houseX, gy - TK.houseH, TK.houseW, TK.houseH)
    TK.truck := AddPic(g, TruckSpriteName(A_TickCount, party), 18, gy - TK.truckH, TK.truckW, TK.truckH)
    TK.gui := g
    Rounded(g.Hwnd)
}

; Runs about 60 times a second while the bar is up.
TruckTick() {
    try TruckTickBody()
    catch {
        TruckHide()                 ; never leave a frozen truck on screen
    }
}

TruckTickBody() {
    now := A_TickCount

    ; Glide toward the target, slowing down as it gets close (no jumps)
    d := TK.target - TK.x
    moving := Abs(d) > 0.5
    if moving {
        stepPx := (d > 0) ? Max(0.7, d * 0.09) : Min(-0.7, d * 0.09)
        TK.x := (Abs(stepPx) >= Abs(d)) ? TK.target : TK.x + stepPx
    }

    ; Arrived after "done": warehouse lights up, fire starts burning out
    if (!TK.active && !moving && !TK.arrivedAt) {
        TK.arrivedAt := now
        TK.hideAt := now + 1400
        PicSwap(TK.house, TK.party ? "warehouse_lit_n" : "warehouse_lit", TK.houseW, TK.houseH)
    }

    TruckDraw(moving, now)
    if TK.party
        PartyTick(now, TK.crowd, TK.lampL, TK.lampR, true)

    ; Fade in at the start, fade out at the end
    if (TK.hideAt && now >= TK.hideAt) {
        a := TruckAlphaMax() - (now - TK.hideAt) // 2
        if (a <= 0) {
            TruckHide()
            return
        }
        SetAlpha(a)
    } else if (TK.alpha < TruckAlphaMax()) {
        SetAlpha(Min(TruckAlphaMax(), (now - TK.t0) * 2))
    }
}

TruckAlphaMax() => THEME_GLASS ? GlassAlpha() - 6 : 240      ; glass: a bit more see-through

; Crowd dances and the lamps flash, on the beat.
PartyTick(now, crowd, lampL, lampR, small := false) {
    beat := now // 240
    try {
        PicSwap(crowd, "crowd_" Mod(beat, 4) "_n", small ? 200 : 320, small ? 28 : 44)
        PicSwap(lampL, "lamp_" PARTY_COLORS[Mod(beat, 4) + 1] "_n", small ? 8 : 12, small ? 28 : 42)
        PicSwap(lampR, "lamp_" PARTY_COLORS[Mod(beat + 2, 4) + 1] "_n", small ? 8 : 12, small ? 28 : 42)
    }
}

; Puts the truck in place and updates every flame for this frame.
TruckDraw(moving, now) {
    x := Round(TK.x)
    if moving
        bob := Round(Sin(now / 80))                  ; gentle 1px rumble while driving
    else
        bob := (Mod(now // 120, 3) = 0) ? -1 : 0     ; engine idling while parked
    PicSwap(TK.truck, TruckSpriteName(now, TK.party), TK.truckW, TK.truckH)
    TK.truck.Move(x, TK.ground - TK.truckH + bob)

    rear := TRUCK_FLIP ? x + TK.truckW : x           ; back of the truck
    startEdge := TRUCK_FLIP ? TruckStartX() + TK.truckW : TruckStartX()
    burnOut := TK.arrivedAt ? (now - TK.arrivedAt) / 90 : 0   ; cools everything after arrival

    for i, f in TK.flames {
        if TRUCK_FLIP
            behind := (f.cx > rear && f.cx <= startEdge)
        else
            behind := (f.cx < rear && f.cx >= startEdge)
        level := -1
        if behind {
            heat := Abs(rear - f.cx) / FIRE_COOL_PX               ; further back = cooler
            heat += Sin(now / (70 + Mod(i, 5) * 17) + TK.phase[i]) * 0.7   ; own flicker
            heat += burnOut
            level := Round(heat)
            if (level < 0)
                level := 0
            if (level >= FIRE_COLORS.Length)
                level := -1                                       ; burned out
        }
        FlameSet(f, level)
    }
}

; Changes one flame only when its look actually changes (keeps it smooth).
FlameSet(f, level) {
    if !IsObject(f) || !f.HasProp("ctl")
        return
    if (f.HasProp("level") && level = f.level)
        return
    f.level := level
    if (level < 0) {
        f.ctl.Visible := false
        return
    }
    glyph := (level + 1 >= FIRE_SMOKE_FROM) ? "💨" : "🔥"
    if (!f.HasProp("glyph") || glyph != f.glyph) {
        f.glyph := glyph
        f.ctl.Value := glyph
    }
    f.ctl.Opt("c" FIRE_COLORS[level + 1])
    f.ctl.Visible := true
    f.ctl.Redraw()
}

SetAlpha(a) {
    if (a = TK.alpha)
        return
    TK.alpha := a
    WinSetTransparent(a, TK.gui.Hwnd)
}

; Adds a picture and remembers which sprite it shows.
AddPic(g, name, x, y, w, h, extra := "") {
    ctl := g.AddPicture("x" x " y" y " w" w " h" h (extra != "" ? " " extra : ""), Spr(name))
    PIC_NOW[ctl.Hwnd] := name
    return ctl
}

; Swaps a picture only when the sprite actually changes (keeps it smooth).
PIC_NOW := Map()
PicSwap(ctl, name, w, h) {
    try {
        if (PIC_NOW.Has(ctl.Hwnd) && PIC_NOW[ctl.Hwnd] = name)
            return
        PIC_NOW[ctl.Hwnd] := name
        SetPic(ctl, name, w, h)
    }
}


; =====================================================================
;  DETENTION PUNCH CLOCK
;  Shown instead of the truck while a detention request is drafted:
;  the clock runs from arrival to departure, hour blocks fill (green =
;  free, red = billed, by the minute) and for every billed hour money
;  falls into the piggy bank while the total counts up.
; =====================================================================

CK := {gui: "", lbl: "", clock: "", time: "", sub: "", blocks: [], pig: "", total: "", pool: [], drops: []
     , W: 600, H: 150, ground: 136, t0: 0, start: 0, mins: 0, hours: 0, billed: 0, amount: 0
     , got: 0, perDrop: 0, doneMsg: "", finishedAt: 0, hideAt: 0, alpha: 0, gulpUntil: 0, lastMin: -1}
CLOCK_RUN_MS := 2400       ; how long the clock takes to run from arrival to departure

ClockStart(label, startMin, mins, billMin, amount) {
    global BAR_MODE
    if !ANIMATION || CFG["workmode"] = "On"               ; work mode: no punch clock / piggy bank
        return
    BAR_MODE := "clock"
    ClockHide()
    CK.start := startMin, CK.mins := Max(mins, 0), CK.hours := Max(mins, 0) / 60
    CK.billMin := billMin, CK.amount := amount, CK.got := 0
    CK.doneMsg := "", CK.finishedAt := 0, CK.hideAt := 0, CK.gulpUntil := 0, CK.lastMin := -1

    W := CK.W, gy := CK.ground
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 +E0x20")
    g.BackColor := UI_BG
    g.MarginX := 0
    g.MarginY := 0
    g.SetFont("s10 w600 c" UI_TEXT, "Segoe UI")
    CK.lbl := g.AddText("x18 y10 h20 w" (W - 230) " +0xC +0x80", label)
    CK.clock := AddPic(g, "clock_0", 18, 40, 34, 34)
    g.SetFont("s12 w700 c" UI_TEXT, "Segoe UI")
    CK.time := g.AddText("x62 y38 w300 h22 +0xC", "")
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    CK.sub := g.AddText("x62 y62 w300 h16 +0xC", "")

    ; one block per hour on site
    n := Min(12, Max(1, Ceil(CK.hours)))
    bw := Min(34, (W - 64 - 200) // n - 4)
    CK.blocks := []
    Loop n {
        i := A_Index - 1
        bx := 64 + i * (bw + 4)
        blk := g.AddText("x" bx " y88 w" bw " h16 Hidden Background5A5A66", "")
        g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
        lab := g.AddText("x" bx " y108 w" (bw + 4) " h14 Hidden", "")
        CK.blocks.Push({ctl: blk, lab: lab, x: bx, w: bw, state: ""})
    }

    ; piggy bank, the total, and a few coins/bills to drop
    pigX := W - 24 - 44
    CK.pig := AddPic(g, "piggy2", pigX, gy - 28, 44, 28)
    g.SetFont("s20 w800 c" UI_GOLD "", "Segoe UI")
    CK.total := g.AddText("x" (pigX - 190) " y40 w170 h36 Right", "$0")
    CK.pool := []
    Loop 3
        CK.pool.Push({ctl: AddPic(g, "coin_a", 0, 0, 12, 12, "Hidden"), kind: "coin"})
    Loop 3
        CK.pool.Push({ctl: AddPic(g, "bill_a", 0, 0, 16, 8, "Hidden"), kind: "bill"})

    ; plan the drops: 2 coins + 1 bill for every billed hour (part hours too)
    CK.drops := []
    shown := Min(Ceil(billMin / 60), Max(0, n - FREE_HOURS))
    if (shown > 0 && CK.hours > 0) {
        CK.perDrop := amount / (shown * 3)
        Loop shown {
            j := A_Index - 1
            doneAt := CLOCK_RUN_MS * Min(FREE_HOURS + j + 1, CK.hours) / CK.hours
            Loop 3 {
                k := A_Index - 1
                CK.drops.Push({at: doneAt + k * 110, slot: (k = 1) ? 4 + Mod(j, 2) : 1 + Mod(j * 2 + k, 3)
                             , ox: Random(-6, 6), landed: false})
            }
        }
    }
    CK.slotX := pigX + 22, CK.slotY := gy - 26

    Rounded(g.Hwnd)
    CK.gui := g
    FrontScreen(&l, &t, &r, &b)
    sw := Round(W * A_ScreenDPI / 96)
    CK.alpha := 0
    WinSetTransparent(0, g.Hwnd)
    g.Show("NA x" (l + (r - l - sw) // 2) " y" (t + 14) " w" W " h" CK.H)
    CK.t0 := A_TickCount
    BackToFront()
    SetTimer(ClockTick, 30)
}

ClockLabel(label) {
    if (label != "" && IsObject(CK.gui) && CK.doneMsg = "")
        try CK.lbl.Value := label
}

ClockDone(msg) {
    if !IsObject(CK.gui) || CK.doneMsg != ""
        return
    CK.doneMsg := (msg != "") ? msg : "Detention request ready"
}

ClockHide() {
    SetTimer(ClockTick, 0)
    if IsObject(CK.gui)
        CK.gui.Destroy()
    CK.gui := ""
}

ClockTick() {
    try ClockTickBody()
    catch
        ClockHide()
}

ClockTickBody() {
    if !IsObject(CK.gui) {
        SetTimer(ClockTick, 0)
        return
    }
    now := A_TickCount
    t := now - CK.t0
    prog := Min(1, t / CLOCK_RUN_MS)
    allLanded := true
    try {
        ; clock face + times
        PicSwap(CK.clock, "clock_" (prog < 1 ? Mod(t // 60, 12) : 0), 34, 34)
        curMin := Round(CK.mins * prog)
        if (curMin != CK.lastMin) {
            CK.lastMin := curMin
            CK.time.Value := ClockFmt(CK.start) "  →  " ClockFmt(CK.start + curMin)
            CK.sub.Value := HrsMin(curMin) " on site"
        }
        ; hour blocks
        elapsed := CK.hours * prog
        for i, blk in CK.blocks {
            idx := i - 1
            fill := Max(0, Min(1, elapsed - idx))
            if (fill <= 0)
                continue
            ; how much of this hour there is (the last one can be a part hour)
            need := Min(1, CK.hours - idx)
            done := fill >= need - 0.0001
            if (idx < FREE_HOURS)
                state := done ? "free" : "freefill"
            else
                state := done ? "paid" : "fill"
            blk.ctl.Move(, , Max(1, Round(blk.w * Min(fill, 1))))
            if (state != blk.state) {
                blk.state := state
                blk.ctl.Opt("Background" (InStr(state, "free") ? "3FA34D" : state = "paid" ? "E05A47" : "8A4A40"))
                blk.ctl.Visible := true
                blk.ctl.Redraw()
                if done {
                    partMin := Round(need * 60)
                    blk.lab.Value := InStr(state, "free") ? "free" : (partMin >= 60 ? "$" RATE : partMin "m")
                    blk.lab.Visible := true
                }
            }
        }
        ; money falling into the piggy bank
        for d in CK.drops {
            if d.landed
                continue
            allLanded := false
            if (t < d.at)
                continue
            p := (t - d.at) / 520
            item := CK.pool[d.slot]
            if (p >= 1) {
                d.landed := true
                item.ctl.Visible := false
                CK.got += CK.perDrop
                CK.total.Value := "$" Money(CK.got)
                CK.gulpUntil := now + 120
                continue
            }
            y := 34 + (CK.slotY - 10 - 34) * p * p              ; speeds up as it falls
            if (item.kind = "bill") {
                x := CK.slotX - 8 + d.ox + 6 * Sin(p * 9)        ; flutters
                PicSwap(item.ctl, (Mod(Floor(p * 10), 2) ? "bill_a" : "bill_b"), 16, 8)
            } else {
                x := CK.slotX - 6 + d.ox * (1 - p)
                PicSwap(item.ctl, (Mod(Floor(p * 8), 2) ? "coin_a" : "coin_b"), 12, 12)
            }
            item.ctl.Move(Round(x), Round(y))
            item.ctl.Visible := true
        }
        PicSwap(CK.pig, now < CK.gulpUntil ? "piggy2_b" : "piggy2", 44, 28)
    }

    if (prog >= 1 && allLanded && !CK.finishedAt)
        CK.finishedAt := now
    if (CK.finishedAt && CK.doneMsg != "" && !CK.hideAt) {
        try {
            CK.total.Value := "$" Money(CK.amount)
            CK.lbl.Opt("c" UI_GOOD "")
            CK.lbl.Value := "✔  " CK.doneMsg "  ·  $" Money(CK.amount)
        }
        CK.hideAt := now + 1800
    }
    ; fade in, fade out at the end
    if (CK.hideAt && now >= CK.hideAt) {
        a := 240 - (now - CK.hideAt) // 2
        if (a <= 0) {
            ClockHide()
            return
        }
        WinSetTransparent(a, CK.gui.Hwnd)
    } else if (CK.alpha < 240) {
        CK.alpha := Min(240, t * 2)
        WinSetTransparent(CK.alpha, CK.gui.Hwnd)
    }
}

ClockFmt(m) => Format("{:02}:{:02}", Mod(Floor(m / 60), 24), Mod(Round(m), 60))

; 285 -> "4 hrs 45 min", 120 -> "2 hrs", 45 -> "45 min"
HrsMin(m) {
    m := Round(m), h := m // 60, r := Mod(m, 60)
    if (h && r)
        return h (h = 1 ? " hr " : " hrs ") r " min"
    return h ? h (h = 1 ? " hr" : " hrs") : r " min"
}

; 137.5 -> "137.50", 100 -> "100", 1250 -> "1,250"
Money(v) {
    cents := Round(v * 100)
    whole := Thou(cents // 100)
    return Mod(cents, 100) ? whole "." Format("{:02}", Mod(cents, 100)) : whole
}

; 1234567 -> "1,234,567"
Thou(n) {
    s := String(Integer(n)), out := ""
    while (StrLen(s) > 3) {
        out := "," SubStr(s, -3) out
        s := SubStr(s, 1, StrLen(s) - 3)
    }
    return s out
}


; =====================================================================
;  PLACEMENT CHECK
;  Before anything is pasted or typed: Front must still be the active
;  window, and the cursor must not be in Edge's address bar. If something
;  is off, everything pauses and asks you to click where the text should
;  go; Esc cancels the hotkey.
; =====================================================================

PL := {gui: ""}

CheckPlace() {
    global EDGE_WIN
    if (CFG["placement"] = "Off")
        return true
    Loop {
        problem := ""
        if (EDGE_WIN && !WinActive("ahk_id " EDGE_WIN))
            problem := "Front isn't the active window anymore."
        else if InStr(FocusedName(), "Address and search bar")
            problem := "The cursor is in Edge's address bar."
        if (problem = "")
            return true
        if !PlaceAsk(problem)
            throw Error("PLACE_CANCEL")
        if FrontWindow()                               ; you clicked back into Front
            EDGE_WIN := WinExist("A")
    }
}

; Small card: E = empty, O = on site (1/2 work too), D = the driver is the
; carrier contact ("once you're..."), Esc = cancel. Returns {state, you} or "".
ChooseState(you := false) {
    res := {v: "", you: you}
    W := 360
    g := Gui("+AlwaysOnTop -Caption +ToolWindow")
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)
    g.SetFont("s12 w600 c" UI_TEXT, "Segoe UI")
    title := g.AddText("x24 y18 w" (W - 48), "Driver is…")
    bw := (W - 48 - 12) // 2
    for i, opt in [["E", "Empty", "empty"], ["O", "On site", "on site"]] {
        x := 24 + (i - 1) * (bw + 12)
        g.SetFont("s20 w800 c" UI_ACCENT, "Segoe UI")
        k := g.AddText("x" x " y52 w" bw " h40 Center +0x200 Background" UI_PANEL, opt[1])
        g.SetFont("s10 w600 c" UI_TEXT, "Segoe UI")
        n := g.AddText("x" x " y92 w" bw " h26 Center Background" UI_PANEL, opt[2])
        k.OnEvent("Click", PickFn(opt[3])), n.OnEvent("Click", PickFn(opt[3]))
    }
    g.SetFont("s9 w600 c" UI_DIM, "Segoe UI")
    tog := g.AddText("x24 y128 w" (W - 48) " h28 Center +0x200 Background" UI_PANEL, "")
    tog.OnEvent("Click", (*) => Toggle())
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x24 y164 w" (W - 48) " Center", "press E or O   ·   D switches   ·   Esc cancels")
    g.OnEvent("Escape", (*) => g.Destroy())
    H := 192
    Toggle(false)
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    g.Show("x" (l + (r - l - sw) // 2) " y" (t + (b - t - sh) // 2) " w" W " h" H)
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    Loop {
        ih := InputHook("L1 T20", "{Esc}")
        ih.KeyOpt("{LCtrl}{RCtrl}{LAlt}{RAlt}{LShift}{RShift}", "V")
        ih.Start()
        while ih.InProgress && WinExist("ahk_id " g.Hwnd) && res.v = ""
            Sleep(30)
        key := StrLower(ih.Input)
        ih.Stop()
        if (res.v = "" && key = "d" && WinExist("ahk_id " g.Hwnd)) {
            Toggle()
            continue
        }
        break
    }
    if (res.v = "")
        res.v := (key = "e" || key = "1") ? "empty" : (key = "o" || key = "2") ? "on site" : ""
    try g.Destroy()
    return res.v = "" ? "" : {state: res.v, you: res.you}

    PickFn(v) => (*) => (res.v := v)
    Toggle(flip := true) {
        if flip
            res.you := !res.you
        try {
            title.Value := res.you ? "You're…   (talking to the driver)" : "Driver is…"
            tog.Value := res.you ? "✓  Driver is the contact   (D)" : "Driver is the contact?   (D)"
            tog.Opt(res.you ? "Background" UI_ACCENT " cFFFFFF" : "Background" UI_PANEL " c" UI_DIM)
            tog.Redraw()
        }
    }
}

; ---- step log: front_hotkeys_log.txt next to the script ----
LOG_FILE := A_ScriptDir "\front_hotkeys_log.txt"
Log(msg) {
    try {
        if (FileExist(LOG_FILE) && FileGetSize(LOG_FILE) > 200000) {   ; keep it small
            old := FileRead(LOG_FILE)
            FileDelete(LOG_FILE)
            FileAppend(SubStr(old, -100000), LOG_FILE, "UTF-8")
        }
        FileAppend(FormatTime(, "MM-dd HH:mm:ss") "  " msg "`n", LOG_FILE, "UTF-8")
    }
}

ActiveTitle() {
    try return WinGetTitle("A")
    return "?"
}

LogTail(n := 25) {
    try {
        lines := StrSplit(RTrim(FileRead(LOG_FILE), "`n"), "`n")
        out := ""
        Loop Min(n, lines.Length)
            out .= lines[lines.Length - Min(n, lines.Length) + A_Index] "`n"
        return out
    }
    return "(no log yet)`n"
}

; ---- test tool: Ctrl+Alt+I ----
; Reads what Windows can see around the focused thing in Front (its name,
; its parents and the items next to it), shows it and copies it, so you
; can paste it to Claude. Nothing is clicked or typed.
FrontReader() {
    static uia := 0
    try StatAtLeast("reader", 1)
    scanWin := WinExist("A")                         ; the Edge window, for the form scan below
    out := ""
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        walker := 0, el := 0
        ComCall(14, uia, "ptr*", &walker)                ; ControlViewWalker
        ComCall(8, uia, "ptr*", &el)                     ; GetFocusedElement
        out .= "FOCUSED:  " Describe(el) "`n`nPARENTS:`n"
        cur := el, ObjAddRef(cur), chain := []
        Loop 4 {
            p := 0
            try ComCall(3, walker, "ptr", cur, "ptr*", &p)    ; GetParentElement
            ObjRelease(cur)
            if !p
                break
            chain.Push(p), ObjAddRef(p)
            out .= "  " A_Index ". " Describe(p) "`n"
            cur := p
        }
        try ObjRelease(cur)
        for lvl, p in chain {
            if (lvl > 2)
                break
            out .= "`nITEMS UNDER PARENT " lvl ":`n"
            c := 0, n := 0
            try ComCall(4, walker, "ptr", p, "ptr*", &c)     ; GetFirstChildElement
            while c && n < 40 {
                n++
                out .= "  - " Describe(c) "`n"
                nx := 0
                try ComCall(6, walker, "ptr", c, "ptr*", &nx) ; GetNextSiblingElement
                ObjRelease(c)
                c := nx
            }
            if c
                ObjRelease(c)
        }
        for p in chain
            ObjRelease(p)
        ObjRelease(el), ObjRelease(walker)
    } catch as err
        out .= "`n(error: " err.Message ")"
    ; menus anywhere in the window (Front draws its snooze menu in its own layer)
    try {
        root := 0
        ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)        ; ElementFromHandle
        for typ, label in Map(50009, "MENUS", 50011, "MENU ITEMS", 50007, "LIST ITEMS") {
            v := Buffer(24, 0)
            NumPut("ushort", 3, v, 0), NumPut("int", typ, v, 8)    ; VT_I4 control type
            cond := 0, arr := 0, n := 0
            ComCall(23, uia, "int", 30003, "ptr", v, "ptr*", &cond) ; CreatePropertyCondition
            ComCall(6, root, "int", 4, "ptr", cond, "ptr*", &arr)   ; FindAll descendants
            ComCall(3, arr, "int*", &n)
            out .= "`n" label " ON SCREEN (" n "):`n"
            Loop Min(n, 30) {
                e := 0, kf := 0
                ComCall(4, arr, "int", A_Index - 1, "ptr*", &e)
                try ComCall(26, e, "int*", &kf)                    ; HasKeyboardFocus
                out .= "  - " Describe(e) (kf ? "   <== FOCUSED" : "") "`n"
                ObjRelease(e)
            }
            ObjRelease(arr), ObjRelease(cond)
        }
        ObjRelease(root)
    } catch as err
        out .= "`n(menu search error: " err.Message ")"
    try {
        lines := StrSplit(ScreenText(), "`n")
        out .= "`nOPEN EMAIL TEXT (" lines.Length " lines, first 25):`n"
        Loop Min(25, lines.Length)
            out .= "  " SubStr(lines[A_Index], 1, 90) "`n"
    }
    out .= "`nLAST STEPS:`n" LogTail()
    A_Clipboard := out
    MsgBox(out "`n`n(Copied - paste it to Claude)", "What the script can read", "0x40000")
    try FormScan(scanWin)                            ; form_scan.txt: every control, values masked

    Describe(e) {
        if !e
            return "(nothing)"
        name := "", typ := "", b := 0
        try {
            ComCall(23, e, "ptr*", &b)                   ; CurrentName
            name := b ? StrGet(b) : ""
            if b
                DllCall("OleAut32\SysFreeString", "ptr", b)
            b := 0
            ComCall(22, e, "ptr*", &b)                   ; CurrentLocalizedControlType
            typ := b ? StrGet(b) : ""
            if b
                DllCall("OleAut32\SysFreeString", "ptr", b)
        }
        return "[" typ "] " (StrLen(name) > 90 ? SubStr(name, 1, 90) "…" : name)
    }
}

; ---- form scan (Ctrl+Alt+I): every control of the page, one line each, to form_scan.txt ----
; Reads only (nothing is clicked or typed). Values of edits / boxes are MASKED: only the
; length and the shape (digits -> 9, letters -> x) are written. A Name with digits or "@" too.
FormScan(hwnd) {
    static uia := 0
    types := Map(50020, "Text", 50004, "Edit", 50003, "ComboBox", 50002, "CheckBox", 50000, "Button"
               , 50008, "List", 50007, "ListItem", 50005, "Hyperlink", 50026, "Group", 50025, "Custom")
    path := A_ScriptDir "\form_scan.txt"
    out := "Haulkey form scan " FormatTime(, "yyyy-MM-dd HH:mm") " (values masked: digits 9, letters x)`n"
        . "type | name | automationId | class | x,y,w,h | offscreen | enabled | toggle | expand | value`n"
    kept := 0, seen := 0
    root := 0, cond := 0, arr := 0, n := 0
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        ComCall(6, uia, "ptr", hwnd, "ptr*", &root)            ; ElementFromHandle
        ComCall(21, uia, "ptr*", &cond)                        ; CreateTrueCondition
        ComCall(6, root, "int", 4, "ptr", cond, "ptr*", &arr)  ; FindAll descendants: document order
        ComCall(3, arr, "int*", &n)
        Loop Min(n, 25000) {
            if (kept >= 3000)
                break
            e := 0, ct := 0
            ComCall(4, arr, "int", A_Index - 1, "ptr*", &e)
            seen++
            try ComCall(21, e, "int*", &ct)                    ; CurrentControlType
            if !types.Has(ct) {
                ObjRelease(e)
                continue
            }
            kept++
            nm := ScanStr(e, 23), id := ScanStr(e, 29), cls := ScanStr(e, 30)
            nm := StrReplace(StrReplace(nm, "`r"), "`n", " ")
            if (nm != "" && !ScanLabelLike(nm))              ; over-mask: only short label-like names stay readable
                nm := MaskTxt(nm)
            rc := Buffer(16, 0), off := 0, en := 0
            try ComCall(43, e, "ptr", rc)
            try ComCall(38, e, "int*", &off)
            try ComCall(28, e, "int*", &en)
            l := NumGet(rc, 0, "Int"), t := NumGet(rc, 4, "Int")
            tg := "", ex := "", val := ""
            if (ct = 50002 || ct = 50013) {
                s := UiaToggleState(e)
                tg := (s = 1 ? "on" : s = 0 ? "off" : s = 2 ? "indeterminate" : "?")
            }
            if (ct = 50003) {
                try {
                    pat := 0, s := 0
                    ComCall(16, e, "int", 10005, "ptr*", &pat)  ; ExpandCollapsePattern
                    if pat {
                        ComCall(5, pat, "int*", &s)            ; CurrentExpandCollapseState
                        ObjRelease(pat)
                        ex := (s = 0 ? "collapsed" : s = 1 ? "expanded" : s = 2 ? "partial" : "leaf")
                    }
                }
            }
            if (ct = 50004 || ct = 50003) {
                val := "[no value pattern]"
                try {
                    pat := 0, bs := 0
                    ComCall(16, e, "int", 10002, "ptr*", &pat) ; ValuePattern
                    if pat {
                        ComCall(4, pat, "ptr*", &bs)
                        v := bs ? StrGet(bs) : ""
                        if bs
                            DllCall("OleAut32\SysFreeString", "ptr", bs)
                        ObjRelease(pat)
                        val := (v = "") ? "[empty]" : MaskTxt(v)
                    }
                }
            }
            out .= types[ct] " | " nm " | " id " | " cls " | " l "," t "," (NumGet(rc, 8, "Int") - l) "," (NumGet(rc, 12, "Int") - t)
                . " | " (off ? "offscreen" : "visible") " | " (en ? "enabled" : "disabled") " | " tg " | " ex " | " val "`n"
            ObjRelease(e)
        }
        out .= "(" kept " elements kept of " seen " scanned" (kept >= 3000 ? ", capped" : "") ")`n"
    } catch as err {
        out .= "(scan error: " err.Message ")`n"
    } finally {
        if arr
            ObjRelease(arr)
        if cond
            ObjRelease(cond)
        if root
            ObjRelease(root)
    }
    try {
        try FileDelete(path)
        FileAppend(out, path, "UTF-8")
    } catch as err {
        MsgBox("Couldn't save form_scan.txt: " err.Message, "Form scan", "0x40010")
        return
    }
    Log("form scan: " kept " elements -> form_scan.txt")
    MsgBox("Form scan saved: form_scan.txt in the Haulkey folder. Check it, then send it to me.", "Form scan", "0x40000")
    try Run('explorer /select,"' path '"')
}
; Short label-like name: up to 4 words, no comma / digit / @ (or ends with ":" or "*" and has no digit / @).
ScanLabelLike(nm) {
    if RegExMatch(nm, "[\d@]")
        return false
    nm := Trim(nm)
    if RegExMatch(nm, "[:*]$")
        return StrLen(nm) <= 80
    if InStr(nm, ",")
        return false
    return StrSplit(nm, [" ", "`t"], " `t").Length <= 4 && StrLen(nm) <= 40
}
; A BSTR property of an element by vtable slot (23 name, 29 automation id, 30 class name).
ScanStr(e, slot) {
    s := "", b := 0
    try {
        ComCall(slot, e, "ptr*", &b)
        s := b ? StrGet(b) : ""
        if b
            DllCall("OleAut32\SysFreeString", "ptr", b)
    }
    return s
}
; "[12 chars] xxxxx, xx" / "[14 chars] (999) 999-9999": length + shape, never the text.
MaskTxt(s) {
    p := RegExReplace(RegExReplace(s, "\d", "9"), "[^\W\d_]", "x")
    return "[" StrLen(s) " chars] " (StrLen(p) > 60 ? SubStr(p, 1, 60) "…" : p)
}

; Forward: Tab from the To field to the message box. Extra attachments add
; extra Tab stops, so it keeps going while it's on an attachment (or on
; To / Cc / Bcc / Subject). If it can't find one it pauses for your click.
TabToBody() {
    Loop TAB_TO_BODY {
        Send("{Tab}")
        Short()
    }
    Loop 15 {
        f := FocusedInfo()
        Log("  tab -> [" f.type "] " f.name)
        ; attachments show up as buttons / links / list items / images: skip those
        onAttachment := InStr(" 50000 50002 50005 50006 50007 50008 50031 ", " " f.type " ")
        if (!onAttachment && !RegExMatch(f.name, "i)^(to|cc|bcc|subject|from|search)\b"))
            return
        Send("{Tab}")
        Short()
    }
    Log("  message box not found")
    if !PlaceAsk("Couldn't find the message box. Click into it.")
        throw Error("PLACE_CANCEL")
}

; Screen rectangle of the focused thing {l, t, r, b}, or "".
FocusedRect() {
    static uia := 0
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        el := 0
        ComCall(8, uia, "ptr*", &el)
        if !el
            return ""
        rc := Buffer(16, 0)
        ComCall(43, el, "ptr", rc)
        ObjRelease(el)
        return {l: NumGet(rc, 0, "Int"), t: NumGet(rc, 4, "Int"), r: NumGet(rc, 8, "Int"), b: NumGet(rc, 12, "Int")}
    }
    return ""
}

; {name, type} of the focused thing (type: 50004 = edit box, 50000 = button...)
FocusedInfo() {
    static uia := 0
    info := {name: "", type: 0}
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        el := 0
        ComCall(8, uia, "ptr*", &el)                   ; GetFocusedElement
        if !el
            return info
        typ := 0, bstr := 0
        ComCall(21, el, "int*", &typ)                  ; CurrentControlType
        ComCall(23, el, "ptr*", &bstr)                 ; CurrentName
        info.type := typ
        info.name := bstr ? StrGet(bstr) : ""
        if bstr
            DllCall("OleAut32\SysFreeString", "ptr", bstr)
        ObjRelease(el)
    }
    return info
}

; Name of the thing that has keyboard focus (via Windows accessibility).
FocusedName() {
    static uia := 0
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        el := 0
        ComCall(8, uia, "ptr*", &el)                   ; GetFocusedElement
        if !el
            return ""
        bstr := 0
        ComCall(23, el, "ptr*", &bstr)                 ; CurrentName
        name := bstr ? StrGet(bstr) : ""
        if bstr
            DllCall("OleAut32\SysFreeString", "ptr", bstr)
        ObjRelease(el)
        return name
    }
    return ""
}

; Shows "Paused" and waits for your click (true) or Esc (false).
PlaceAsk(problem) {
    PlaceShow(problem)
    KeyWait("LButton")
    KeyWait("Escape")
    start := A_TickCount
    result := false
    while (A_TickCount - start < 60000) {
        if GetKeyState("Escape", "P") {
            KeyWait("Escape")
            break
        }
        if GetKeyState("LButton", "P") {
            KeyWait("LButton")
            Sleep(250)
            result := true
            break
        }
        Sleep(30)
    }
    PlaceHide()
    return result
}

PlaceShow(problem) {
    PlaceHide()
    W := 460
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
    g.BackColor := UI_BG
    g.MarginX := 0
    g.MarginY := 0
    g.AddText("x0 y0 w" W " h4 Background" UI_WARN "")
    g.SetFont("s12 w700 c" UI_WARN "", "Segoe UI")
    g.AddText("x20 y16 w" (W - 40), "⏸  Paused")
    g.SetFont("s10 w400 c" UI_TEXT, "Segoe UI")
    g.AddText("x20 y44 w" (W - 40), problem)
    g.SetFont("s10 w600 c" UI_TEXT, "Segoe UI")
    g.AddText("x20 y68 w" (W - 40), "Click where the text should go and I'll carry on.")
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x20 y92 w" (W - 40), "Esc: cancel this hotkey")
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b)
    sw := Round(W * A_ScreenDPI / 96)
    g.Show("NA x" (l + (r - l - sw) // 2) " y" (t + 220) " w" W " h120")
    PL.gui := g
    try PlayHorn()
}

PlaceHide() {
    if IsObject(PL.gui)
        PL.gui.Destroy()
    PL.gui := ""
}


; =====================================================================
;  SNOOZE PICKER
;  Card at the top center of Front's screen while the Send & snooze menu
;  is open. Shows each number key, what it does, and the exact time.
;  Can't take focus, so Front's menu stays open.
; =====================================================================

; key, name on the tile, minutes from now (0 = tomorrow 9:00 AM)
SNOOZE_AUTO := 1.2     ; seconds resting on a tile before it goes ahead by itself
SNOOZE_TILES := [["1", "15 min", 15], ["2", "1 hour", 60], ["3", "2 hours", 120], ["4", "Tomorrow", 0]]
; Front's snooze options: name, minutes from now (0 = tomorrow 9 AM) or the text shown.
; The order and the 4 picks can be changed in Menu > Settings > Edit snooze menu.
SNOOZE_OPTIONS := [["15 min", 15], ["30 min", 30], ["1 hour", 60], ["2 hours", 120], ["Later today", "later today"]
                 , ["This evening", "this evening"], ["Tomorrow", 0], ["This week", "this week"], ["Next week", "next week"]]
SNOOZE_DEFAULT := ["15 min|30 min|1 hour|2 hours|Later today|This evening|Tomorrow|This week|Next week", "15 min|30 min|1 hour|2 hours|Later today|Tomorrow"]
SNOOZE_MAX := 6           ; tiles on the card (4 to 6)
SNZ := {gui: "", tiles: Map(), sel: 0, choice: "", ih: "", waiting: false, frontPos: 0, openedAt: 0, W: 462
      , title: "", robber: "", box: "", truck: "", smoke: "", tree: "", trucker: ""
      , say: "", sayUntil: 0, lastLine: 0, tsay: "", tsayL: 0, tsayR: 0
      , treeX: 0, truckX: 0, truckerX: 0, rStart: 0, rEnd: 0, robX: 0, started: false
      , movedAt: 0, retreatAt: 0, retreatFrom: 0, escAt: 0, stealAt: 0, stealFrom: 0
      , pics: Map(), phase: "idle", party: false, tok: 0}
SCENE_GROUND := 250     ; the road line the little scene stands on
SNOOZE_PHRASES := ["Don't let him get the package!", "Quick, before he grabs a box!", "He's eyeing the trailer...", "Keep the load safe!"
                 , "Pick fast, the cargo's at risk!", "Tick tock, he wants the pallets!", "Protect the freight!", "Don't let him near the dock!"]
RETREAT_MS := 280       ; how long the robber takes to scurry back when you scroll

; What the robber blurts out when you scroll (scares him off). Add your own!
ROBBER_LINES := ["Didn't see nothin'!", "Just looking!", "Whoa, easy!", "I'll be back...", "Not my truck, officer"
               , "Nice freight you got...", "Oops, wrong truck", "I was never here", "Relax, I'm the lumper"
               , "Just checking the tires"]

; Sprite sizes on the card (each art pixel = 2 screen pixels)
SZ := Map("tree", [52, 52], "truck", [96, 48], "robber", [18, 26], "trucker", [18, 26]
        , "box", [10, 8], "smoke", [18, 12])


SnoozeShow() {
    SnoozeHide()
    SNZ.tok += 1
    n := SNOOZE_TILES.Length, tileW := n > 4 ? 84 : 98, gap := 10
    SNZ.W := Max(462, 40 + n * tileW + (n - 1) * gap)       ; card grows with the number of tiles
    W := SNZ.W
    SNZ.party := PartyNow()                       ; Friday after 4 PM: night party version
    SZ["truck"] := [96, SNZ.party ? 64 : 48]
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 +E0x20")
    g.BackColor := SNZ.party ? NIGHT_BG : UI_BG
    g.MarginX := 0
    g.MarginY := 0
    g.AddText("x0 y0 w" W " h4 Background" UI_ACCENT)                 ; orange strip

    g.SetFont("s12 w600 c" UI_TEXT, "Segoe UI")
    SNZ.title := g.AddText("x20 y16 w260 +0x80 +0xC", "Send & snooze")
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" (W - 180) " y20 w160 Right", "scroll, or press a number")

    SNZ.tiles := Map()
    x := 20
    for tile in SNOOZE_TILES {
        key := tile[1], name := tile[2], mins := tile[3]
        when := SnoozeWhen(mins)
        g.SetFont("s18 w700 c" UI_ACCENT, "Segoe UI")
        t1 := g.AddText("x" x " y48 w" tileW " h36 Center +0x200 Background" UI_PANEL, key)
        g.SetFont("s10 w600 c" UI_TEXT, "Segoe UI")
        t2 := g.AddText("x" x " y84 w" tileW " h20 Center Background" UI_PANEL, name)
        g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
        t3 := g.AddText("x" x " y104 w" tileW " h24 Center Background" UI_PANEL, when)
        SNZ.tiles[key] := [[t1, UI_ACCENT], [t2, UI_TEXT], [t3, UI_DIM]]   ; control + its normal color
        x += tileW + gap
    }

    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x20 y142 w" (W - 40) " Center +0x80", "🖱 Scroll to choose   ·   Esc to cancel   ·   " SNOOZE_PHRASES[Random(1, SNOOZE_PHRASES.Length)])

    ; ---- The little scene along the bottom ----
    ; The trucker is having a break at a tree beside his truck; the robber
    ; sneaks in from the other side while you rest on a tile.
    if TRUCK_FLIP {                     ; truck on the left (cab facing left), robber from the right
        SNZ.treeX    := 8
        SNZ.truckerX := SNZ.treeX + 34   ; where he stands inside the tree picture
        SNZ.truckX   := SNZ.treeX + 52 + 6
        SNZ.rStart   := W - 16 - 18
        SNZ.rEnd     := SNZ.truckX + 96 + 4
    } else {                            ; mirrored: truck on the right, robber from the left
        SNZ.treeX    := W - 8 - 52
        SNZ.truckerX := SNZ.treeX
        SNZ.truckX   := SNZ.treeX - 6 - 96
        SNZ.rStart   := 16
        SNZ.rEnd     := SNZ.truckX - 4 - 18
    }
    gy := SCENE_GROUND
    g.AddText("x12 y" gy " w" (W - 24) " h2 Background" (SNZ.party ? "2D2D44" : UI_PANEL))     ; road

    SNZ.pics := Map()
    SNZ.tree    := AddSprite(g, "tree", SceneTreeName(true, 1), SNZ.treeX)
    SNZ.trucker := AddSprite(g, "trucker", TRUCK_FLIP ? "trucker_l" : "trucker_r", SNZ.truckerX, true)
    SNZ.truck   := AddSprite(g, "truck", SceneTruckBase(A_TickCount), SNZ.truckX)
    smokeX := TRUCK_FLIP ? SNZ.truckX + 96 : SNZ.truckX - 18
    SNZ.smoke   := AddSprite(g, "smoke", "smoke", smokeX, true, -16)
    SNZ.box     := AddSprite(g, "box", "box", SNZ.rStart, true, -10)
    SNZ.robber  := AddSprite(g, "robber", RobberName(true, false), SNZ.rStart, true)

    ; speech bubbles: robber (follows him) and trucker (over his head)
    g.SetFont("s9 w600 c" UI_TEXT, "Segoe UI")
    SNZ.say  := g.AddText("x" SNZ.rStart " y" (gy - 74) " w170 h20 Center +0x200 +0x80 Hidden Background" UI_PANEL, "")
    g.SetFont("s9 w600 c" UI_TEXT, "Segoe UI")
    tsayX := Max(6, Min(W - 96, SNZ.truckerX + 9 - 45))
    SNZ.tsay := g.AddText("x" tsayX " y" (gy - 74) " w90 h20 Center +0x200 +0x80 Hidden Background" UI_PANEL, "")
    SNZ.tsayL := tsayX, SNZ.tsayR := tsayX + 90

    SNZ.started := false
    SNZ.retreatAt := 0
    SNZ.phase := "idle"

    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b)
    sw := Round(W * A_ScreenDPI / 96)
    g.Show("NA x" (l + (r - l - sw) // 2) " y" (t + 14) " w" W " h" (gy + 14))
    SNZ.gui := g
    BackToFront()                       ; Front keeps focus, menu stays open
}

; Adds a sprite standing on the road. kind picks its size from SZ.
AddSprite(g, kind, name, x, hidden := false, lift := 0) {
    w := SZ[kind][1], h := SZ[kind][2]
    ctl := g.AddPicture("x" x " y" (SCENE_GROUND - h + lift) " w" w " h" h (hidden ? " Hidden" : ""), Spr(SceneName(name)))
    SNZ.pics[ctl.Hwnd] := name
    return ctl
}

; Swaps a scene sprite's picture, only when it actually changes.
ScenePic(ctl, kind, name) {
    if (SNZ.pics.Has(ctl.Hwnd) && SNZ.pics[ctl.Hwnd] = name)
        return
    SNZ.pics[ctl.Hwnd] := name
    SetPic(ctl, SceneName(name), SZ[kind][1], SZ[kind][2])
}

; Night versions of the scene sprites during the Friday party.
SceneName(name) => SNZ.party ? name "_n" : name

; Truck picture for the scene: party truck (2 frames) on Friday, golden after 500 PODs.
SceneTruckBase(now) {
    if SNZ.party
        return (Mod(now // 260, 2) ? "party_b" : "party_a") (TRUCK_FLIP ? "" : "_r")
    return (TRUCK_FLIP ? "truck_l" : "truck_r") (UNLOCKED.Has("pod500") ? "_gold" : "")
}

; Tree picture: with the trucker + stream (2 frames) or empty, swaying (2 frames).
SceneTreeName(withTrucker, now) {
    sway := Mod(now // 520, 2) ? "2" : "1"
    m := TRUCK_FLIP ? "" : "_m"
    if withTrucker
        return (Mod(now // 160, 2) ? "pee_b_" : "pee_a_") sway m
    return (sway = "1" ? "tree" : "tree_2") m
}

; Robber picture: facing the truck or away, walking frame or standing.
RobberName(towardTruck, stepFrame) {
    faceLeft := TRUCK_FLIP ? towardTruck : !towardTruck
    return (faceLeft ? "robber_l" : "robber_r") (stepFrame ? "_2" : "")
}

SnoozeIsOpen() => IsObject(SNZ.gui) && SNZ.waiting

; While the card is up (and 1.2 s after it closes) the wheel and the wheel
; click belong to the card, so a late click can't close a tab or open a link.
SNZ_CLOSED := 0
SnoozeGuard() => IsObject(SNZ.gui) || (A_TickCount - SNZ_CLOSED < 1200)

SnoozeWheel(dir) {
    if !SnoozeIsOpen() {
        Log("wheel/click swallowed (card busy or just closed)")
        return
    }
    if dir
        SnoozeMove(dir)
    else
        SnoozeConfirm()
}

; Robber says something for a moment (bubble follows him).
RobberSay(text, ms := 1400) {
    try {
        SNZ.say.Value := text
        SNZ.sayUntil := A_TickCount + ms
        SayFollow()
        SNZ.say.Visible := true
    }
}

; Trucker says something (bubble over his head).
TruckerSay(text) {
    try {
        SNZ.tsay.Value := text
        SNZ.tsay.Visible := true
    }
}

; A random line, never the same one twice in a row.
RobberRandomLine() {
    n := ROBBER_LINES.Length
    i := Random(1, n)
    if (n > 1 && i = SNZ.lastLine)
        i := Mod(i, n) + 1
    SNZ.lastLine := i
    return ROBBER_LINES[i]
}

; Keeps the bubble over the robber (inside the card) and hides it when done.
SayFollow() {
    try {
        bx := Round(SNZ.robX) + 9 - 85
        bx := Max(6, Min(SNZ.W - 176, bx))
        if SNZ.tsay.Visible                 ; don't cover the trucker's bubble
            bx := TRUCK_FLIP ? Max(bx, SNZ.tsayR + 6) : Min(bx, SNZ.tsayL - 176)
        SNZ.say.Move(bx)
        if (A_TickCount > SNZ.sayUntil)
            SNZ.say.Visible := false
    }
}

; Lights up one tile (by its key, e.g. "2") and dims the rest.
SnoozePick(key) {
    if !IsObject(SNZ.gui)
        return
    for tile in SNOOZE_TILES {
        on := (tile[1] = key)
        for part in SNZ.tiles[tile[1]] {
            part[1].Opt(on ? "Background" UI_ACCENT " cFFFFFF" : "Background" UI_PANEL " c" part[2])
            part[1].Redraw()
        }
    }
}

; Wheel: move the highlight one tile right (1) or left (-1).
SnoozeMove(dir) {
    n := SNOOZE_TILES.Length
    if (SNZ.sel = 0)
        SNZ.sel := (dir > 0) ? 1 : n
    else
        SNZ.sel := Max(1, Min(n, SNZ.sel + dir))
    SnoozePick(SNOOZE_TILES[SNZ.sel][1])
    SnoozeSyncFront(SNOOZE_TILES[SNZ.sel][1])  ; Front's menu follows the card right away
    try SNZ.ih.Timeout := SNOOZE_AUTO + 5    ; scrolling keeps the card open

    now := A_TickCount
    if (CFG["workmode"] = "On") {            ; work mode: just the tiles, no robber
    } else if !SNZ.started {                 ; first scroll: robber shows up
        SNZ.started := true
        SNZ.robX := SNZ.rStart
        SNZ.retreatAt := 0
        SNZ.movedAt := now
        RobberSay("psst...", 1000)
    } else {                                 ; startled: he scurries back and blurts something
        SNZ.retreatFrom := SNZ.robX
        SNZ.retreatAt := now
        SNZ.movedAt := now + RETREAT_MS      ; countdown restarts once he's back
        RobberSay(RobberRandomLine())
    }
}

; Runs the whole scene while the card waits (about 30 times a second):
; tree sways, stream flows, truck idles, robber sneaks up or scurries back,
; and it goes ahead when he reaches the truck.
SnoozeCountdown() {
    try SnoozeCountdownBody()
    catch {
        SetTimer(SnoozeCountdown, 0)
    }
}

SnoozeCountdownBody() {
    if !SnoozeIsOpen() {
        SetTimer(SnoozeCountdown, 0)
        return
    }
    now := A_TickCount
    try {
        ScenePic(SNZ.tree, "tree", SceneTreeName(true, now))
        ScenePic(SNZ.truck, "truck", SceneTruckBase(now))
        SNZ.truck.Move(, SCENE_GROUND - SZ["truck"][2] + ((Mod(now // 120, 3) = 0) ? -1 : 0))   ; engine idling
    }
    if !SNZ.started
        return

    if (SNZ.retreatAt && now < SNZ.retreatAt + RETREAT_MS) {    ; scurrying back
        t := (now - SNZ.retreatAt) / RETREAT_MS
        t := 1 - (1 - t) ** 2                                    ; fast, then slows
        x := SNZ.retreatFrom + (SNZ.rStart - SNZ.retreatFrom) * t
        frac := 0
        toward := false
    } else {                                                    ; sneaking up
        frac := Max(0, (now - SNZ.movedAt) / (SNOOZE_AUTO * 1000))
        x := SNZ.rStart + (SNZ.rEnd - SNZ.rStart) * Min(frac, 1)
        toward := true
    }
    SNZ.robX := x
    stepFrame := Mod(now // 150, 2) = 1                         ; legs alternate
    try {
        ScenePic(SNZ.robber, "robber", RobberName(toward, stepFrame))
        SNZ.robber.Move(Round(x), SCENE_GROUND - 26 - (stepFrame ? 1 : 0))
        SNZ.robber.Visible := true
    }
    SayFollow()
    if (frac >= 1) {
        SetTimer(SnoozeCountdown, 0)
        SnoozeConfirm()
    }
}

; Wheel click / tilt again / countdown done: use the highlighted tile.
SnoozeConfirm() {
    if (SNZ.sel = 0) {
        SoundBeep(300, 120)                  ; nothing highlighted yet: scroll first
        return
    }
    SNZ.choice := SNOOZE_TILES[SNZ.sel][1]
    SnoozeEscapeStart()                      ; the truck gets away
    try SNZ.ih.Stop()
}

; The trucker zips up and dashes to the cab, then the truck speeds off in a
; puff of smoke, just before the robber grabs it.
SnoozeEscapeStart() {
    if !IsObject(SNZ.gui)
        return
    SNZ.escAt := A_TickCount
    SNZ.phase := "escape"
    try {
        ScenePic(SNZ.tree, "tree", SceneTreeName(false, A_TickCount))
        SNZ.trucker.Visible := true
        TruckerSay("gotta go!")
        if SNZ.started {
            ScenePic(SNZ.robber, "robber", RobberName(true, false))
            SNZ.robber.Move(, SCENE_GROUND - 26)
        }
    }
    if SNZ.started
        RobberSay("Nooo!", 1400)
    SetTimer(SnoozeEscape, 15)
}

SnoozeEscape() {                         ; timer: a slip here can't freeze the window
    try SnoozeEscapeBody()
    catch
        SetTimer(SnoozeEscape, 0)
}

SnoozeEscapeBody() {
    if !IsObject(SNZ.gui) {
        SetTimer(SnoozeEscape, 0)
        return
    }
    now := A_TickCount
    t := now - SNZ.escAt
    cabX := TRUCK_FLIP ? SNZ.truckX + 8 : SNZ.truckX + 70
    try {
        ScenePic(SNZ.tree, "tree", SceneTreeName(false, now))
        SayFollow()
        if (t < 200) {                                          ; trucker dashes to the cab
            x := SNZ.truckerX + (cabX - SNZ.truckerX) * (t / 200)
            SNZ.trucker.Move(Round(x), SCENE_GROUND - 26 - (Mod(t // 60, 2) ? 1 : 0))
        } else {
            SNZ.trucker.Visible := false
            SNZ.tsay.Visible := false
            d := t - 200
            dist := Round(d * d / 900)                          ; speeds up as it goes
            x := SNZ.truckX + (TRUCK_FLIP ? -dist : dist)
            ScenePic(SNZ.truck, "truck", SceneTruckBase(now))
            SNZ.truck.Move(x, SCENE_GROUND - SZ["truck"][2])
            ; smoke drifts up and back behind the truck
            sx := TRUCK_FLIP ? x + 96 + d // 40 : x - 18 - d // 40
            SNZ.smoke.Move(sx, SCENE_GROUND - 28 - d // 60)
            SNZ.smoke.Visible := true
        }
    }
    if (t > 1000)
        SetTimer(SnoozeEscape, 0)
}

; Esc: you cancelled, so the robber wins: he grabs a box and runs off.
SnoozeStealStart() {
    if !IsObject(SNZ.gui)
        return
    SNZ.stealAt := A_TickCount
    SNZ.phase := "steal"
    SNZ.stealFrom := SNZ.started ? SNZ.robX : SNZ.rStart
    SNZ.robX := SNZ.stealFrom
    try {
        SNZ.title.Value := "Cancelled... and he grabbed a box 📦"
        ScenePic(SNZ.tree, "tree", SceneTreeName(false, A_TickCount))
        SNZ.trucker.Visible := true
        TruckerSay("HEY!!")
        SNZ.robber.Visible := true
    }
    RobberSay("Thanks for the box!", 1600)
    SetTimer(SnoozeSteal, 15)
}

SnoozeSteal() {                         ; timer: a slip here can't freeze the window
    try SnoozeStealBody()
    catch
        SetTimer(SnoozeSteal, 0)
}

SnoozeStealBody() {
    if !IsObject(SNZ.gui) {
        SetTimer(SnoozeSteal, 0)
        return
    }
    now := A_TickCount
    t := now - SNZ.stealAt
    away := (SNZ.rStart > SNZ.rEnd) ? 1 : -1                    ; direction he runs off
    if (t < 300) {                                              ; runs to the truck
        x := SNZ.stealFrom + (SNZ.rEnd - SNZ.stealFrom) * (t / 300)
        toward := true
    } else if (t < 450) {                                       ; grabs a box
        x := SNZ.rEnd
        toward := true
    } else {                                                    ; makes off with it
        x := SNZ.rEnd + away * (t - 450) * 0.9
        toward := false
    }
    SNZ.robX := x
    stepFrame := (t < 300 || t >= 450) && Mod(t // 110, 2) = 1
    try {
        ScenePic(SNZ.tree, "tree", SceneTreeName(false, now))
        ScenePic(SNZ.robber, "robber", RobberName(toward, stepFrame))
        SNZ.robber.Move(Round(x), SCENE_GROUND - 26 - (stepFrame ? 1 : 0))
        if (t >= 300) {
            SNZ.box.Move(Round(x) + (away > 0 ? 14 : -6), SCENE_GROUND - 18)   ; carried under his arm
            SNZ.box.Visible := true
        }
    }
    SayFollow()
    if (t > 1500) {
        SetTimer(SnoozeSteal, 0)
        SnoozeHide()
    }
}

SnoozeHide() {
    SetTimer(SnoozeCountdown, 0)
    SetTimer(SnoozeEscape, 0)
    SetTimer(SnoozeSteal, 0)
    global SNZ_CLOSED
    if IsObject(SNZ.gui) {
        SNZ.gui.Destroy()
        SNZ_CLOSED := A_TickCount
    }
    SNZ.gui := ""
}


; =====================================================================
;  MENU  (opens when the script starts, and with Ctrl+Alt+H)
;  Settings on the left (saved to front_hotkeys.ini next to the script),
;  every shortcut on the right. A short truck intro plays when it opens.
;  Drag it by any empty spot. Esc or Start tucks it away.
; =====================================================================

; [keys, what it does, needs the load summary copied?]  "" keys = section title
HELP_ROWS := [
    ["", "QUICK REPLIES"],
    ["@reply", "Received, thank you (smart: hauling or update)", false],
    ["@replyupd", "Received, thank you for the update (manual)", false],
    ["@confirm", "Call card (thank you for confirming)", false],
    ["@noanswer", "Unreachable (copies a note for our system)", false],
    ["", "CHASING CARRIERS"],
    ["@update", "Update request", true],
    ["@driver", "Driver details request", true],
    ["@podreq", "POD request", false],
    ["@eta", "ETA request", false],
    ["@detention", "Detention request", true],
    ["@layover", "Layover request", true],
    ["", "PAPERWORK & SYSTEM"],
    ["@forward", "Forward the POD to the customer", true],
    ["@picker", "Everything in one list", false],
    ["@fill", "Fill our system from the call card", false],
    ["", "HIT SNOOZE"],
    ["@sendsnooze", "Snooze  (sends your reply first if one is open)", false],
    ["@snooze", "Snooze only, never sends", false],
    ["", "PANIC BUTTONS  (WORK ANYWHERE, EVEN WHEN PAUSED)"],
    ["@stop", "Stop whatever is running", false],
    ["@off", "Turn the script off", false],
    ["@menu", "Open / close this menu", false],
    ["@test", "Test: what the script can read", false],
    ["", "SPEED TYPING"],                     ; from here on: the Extras tab
    ["gm", "Good morning  /  afternoon  /  evening", false],
    ["ty", "Thank you", false],
    ["updt", "Can we get an update here?", false],
    ["gtg", "Good to go!", false],
    ["mt", "empty", false],
]

; ---- settings (saved between restarts) ----
INI_FILE := A_ScriptDir "\front_hotkeys.ini"
CFG := Map("speed", "Normal", "anim", "On", "snooze", "1.2", "sound", "Off", "startup", "On"
         , "placement", "On", "browser", "Edge", "popups", "On", "autostart", "Off", "theme", "Dark", "accent", "Green", "workmode", "Off", "wall", "Off", "wallfile", ""
         , "typedwhere", "Front", "recap", "Daily"       ; recap: Daily (daily + weekly cards) / Weekly / Off
         , "frost", "Off", "clarity", "Smoky", "party", "On"
         , "weather", "On"                               ; call card weather chips (Open-Meteo + NWS alerts)
         , "automiles", "On"                             ; call card: miles + route line from OSRM (only city coordinates leave the PC)
         , "retrymins", "30"                           ; Unreachable note: "try again in N minutes"
         , "lumpermail", "", "lumperpay", "EFS")        ; lumper request: where it goes (your ini only) + last "Pay via"
SPEEDS := Map("Slow", [0.4, 2.5], "Normal", [0.25, 1.5], "Fast", [0.15, 1.0])   ; [short, load] seconds

PARTY_OFF_DAY := ""                                   ; yyyyMMdd of the day you ended the Friday party
LoadSettings() {
    global PARTY_OFF_DAY
    for key, def in CFG.Clone()
        try CFG[key] := IniRead(INI_FILE, "settings", key, def)
    try PARTY_OFF_DAY := IniRead(INI_FILE, "state", "partyoff", "")
    if (CFG["startup"] = "1" || CFG["startup"] = "0")             ; older settings file
        CFG["startup"] := (CFG["startup"] = "1") ? "On" : "Off"
    if FileExist(OLD_AUTOSTART_LNK) {                ; one-time move to the new shortcut name: new one first
        try FileCreateShortcut(A_AhkPath, AUTOSTART_LNK, A_ScriptDir, Chr(34) A_ScriptFullPath Chr(34))   ; runs this exe (AutoHotkey or the portable Haulkey.exe) with this script
        try FileDelete(OLD_AUTOSTART_LNK)
        if FileExist(OLD_AUTOSTART_LNK)
            Log("couldn't delete the old 'Front hotkeys' startup shortcut")
    }
    CFG["autostart"] := (FileExist(AUTOSTART_LNK) || FileExist(OLD_AUTOSTART_LNK)) ? "On" : "Off"
    if (CFG["autostart"] = "On")                     ; keep the shortcut pointing at what runs now (installed AutoHotkey or portable Haulkey.exe)
        try FileCreateShortcut(A_AhkPath, AUTOSTART_LNK, A_ScriptDir, Chr(34) A_ScriptFullPath Chr(34))
    ApplySetting("speed", CFG["speed"])
    ApplySetting("anim", CFG["anim"])
    ApplySetting("snooze", CFG["snooze"])
    if (CFG["frost"] != "Off" && ACCENTS.Has(CFG["frost"]) && CFG["frost"] != "Sunset")   ; older file: frost colors are normal colors now
        CFG["accent"] := CFG["frost"], CFG["frost"] := "Off"
    if !(CFG["clarity"] = "Simple" || CFG["clarity"] = "Smoky" || CFG["clarity"] = "Clear" || CFG["clarity"] = "Crystal")
        CFG["clarity"] := (CFG["clarity"] = "Frosted" || CFG["clarity"] = "Clear bg") ? "Clear" : "Smoky"
    ApplyTheme()
}

ApplySetting(key, value) {
    global WAIT_SHORT, WAIT_LOAD, ANIMATION, SNOOZE_AUTO
    CFG[key] := value
    switch key {
        case "theme", "accent":
            ApplyTheme()
        case "speed":
            if !SPEEDS.Has(value)
                value := CFG["speed"] := "Normal"
            WAIT_SHORT := SPEEDS[value][1]
            WAIT_LOAD  := SPEEDS[value][2]
        case "anim":
            ANIMATION := (value = "On")
            if !ANIMATION
                TruckHide()
        case "snooze":
            SNOOZE_AUTO := IsNumber(value) ? Number(value) : 1.2
        case "autostart":                       ; shortcut in the Windows Startup folder
            try {
                if (value = "On")
                    FileCreateShortcut(A_AhkPath, AUTOSTART_LNK, A_ScriptDir, Chr(34) A_ScriptFullPath Chr(34))   ; runs this exe (AutoHotkey or the portable Haulkey.exe) with this script
                else if FileExist(AUTOSTART_LNK)
                    FileDelete(AUTOSTART_LNK)
            }
            try {                                   ; never leave the old-name shortcut behind
                if FileExist(OLD_AUTOSTART_LNK)
                    FileDelete(OLD_AUTOSTART_LNK)
            }
    }
}

AUTOSTART_LNK := A_Startup "\Haulkey.lnk"
OLD_AUTOSTART_LNK := A_Startup "\Front hotkeys.lnk"     ; the name before the rename (removed on start)

SaveSetting(key, value) {
    ApplySetting(key, value)
    try IniWrite(value, INI_FILE, "settings", key)
}

; ---- the window ----
MNU := {gui: "", bd: "", top: "", hov: Map(), fades: Map(), colNow: Map(), tabPos: Map(), tabLine: "", tabLineX: "", tabLineW: 0, tl: "", tlOn: false, max: false, mon: "", W: 900, clockCtl: Map(), userW: 0, userH: 0, vp: "", cg: "", scroll: 0, viewH: 0, Yh: 0, tabH: Map(), clocks: "", hdr: Map(), hoverOn: 0, seg: Map(), startup: "", status: "", pauseBtn: "", tab: "home", tabBtns: Map(), side: false
       , tabHome: [], custom: false, picker: "", tabShort: [], tabTyping: [], tabAch: [], tabSet: [], party: false, secret: false, ground: 120, big: false
       , truck: "", house: "", flames: [], phase: [], t0: 0, x: 0, parkX: 0, arrivedAt: 0
       , crowd: "", disco: "", lampL: "", lampR: "", stars: []
       , fork: "", forkAt: 0, forkBase: 0, forkHonked: false, clicks: [], palBase: -1, palCtl: "", tileRects: [], tourMore: "", tourTpl: ""}

MENU_OLD := ""
; Home tab tiles: id -> {name, wide, draw(g, list, x, y, w, h, c)}. TILE_ORDER = order in the picker.
; Templates: My day (the default), My week, Money & time. Codes D / E / F are kept as ids (old saved layouts).
; The old A / B / C templates are gone, but their tpl_* tiles stay defined (not in TILE_ORDER) so a saved layout still shows them.
TILE_DEFAULT := "tpl_pace,tpl_reach,tpl_mix,tpl_where,tpl_snzrep"
; The removed A / B / C templates' tile lists: a saved layout equal to one of these counts as "a template" (never saved as My layout) and is rewritten to the default once.
OLD_TEMPLATE_TILES := ["tpl_calls,tpl_pods,tpl_det,tpl_saved,tpl_week,tpl_month,tpl_saved7,tpl_det30"
    , "tpl_calls,tpl_pods,tpl_det,tpl_saved,tpl_hero,tpl_sv30,tpl_pc30"
    , "tpl_calls,tpl_pods,tpl_det,tpl_saved,tpl_week,tpl_month,hours,tpl_saved7"]
; The D / E / F lists from before the bottom row of graphs: a saved layout equal to one of these still counts as "a template" in TemplateApply.
PREV_TEMPLATE_TILES := ["tpl_pace,tpl_reach,tpl_mix", "tpl_wow,hours,tpl_stack", "tpl_cumdet,tpl_latedet,tpl_savedtot"]
TILE_TEMPLATES := [{code: "D", name: "My day", tiles: "tpl_pace,tpl_reach,tpl_mix,tpl_where,tpl_snzrep"}
    , {code: "E", name: "My week", tiles: "tpl_wow,hours,tpl_stack,tpl_wdavg,tpl_reach30"}
    , {code: "F", name: "Money & time", tiles: "tpl_cumdet,tpl_latedet,tpl_savedtot,tpl_wkdet,tpl_savedby"}
    ; G / H / I: 16 cells each (4 x 4), see the tile sizes in TplDef: l = 2x2, w = 2x1, s = 1x1.
    , {code: "G", name: "Mission control", tiles: "tpl_hero7,tpl_reach,tpl_mix,tpl_pace,hours,tpl_mc_heat"}
    , {code: "H", name: "Heat & rhythm", tiles: "tpl_rh_stack,hours,tpl_wdavg,tpl_rh_heat,tpl_snzrep,tpl_reach30,tpl_latewd"}
    , {code: "I", name: "Scoreboard", tiles: "streak,bestday,bigdet,saved,tpl_sb_best,tpl_sb_pods,tpl_sb_det,tpl_savedby,tpl_savedtot"}]
TILE_ORDER := ["calls", "pods", "replies", "detention", "saved", "bestday", "bigdet", "pallets", "sincelast", "streak", "achv"
             , "month", "week", "hours", "types", "nextach", "lineweek", "linemonth", "wkbytype"
             , "tpl_pace", "tpl_reach", "tpl_mix", "tpl_wow", "tpl_stack", "tpl_cumdet", "tpl_latedet", "tpl_savedtot"
             , "tpl_where", "tpl_snzrep", "tpl_podweek", "tpl_wdavg", "tpl_reach30", "tpl_vsbest", "tpl_wkdet", "tpl_savedby", "tpl_latewd"
             , "tpl_hero7", "tpl_mc_heat", "tpl_rh_stack", "tpl_rh_heat", "tpl_sb_best", "tpl_sb_pods", "tpl_sb_det"]
TILE_DEFS := Map("calls", {name: "Calls today", wide: false, draw: (g, l, x, y, w, h, c) => TileCount(g, l, x, y, w, h, c, Max(PeriodGet("today", "confirm"), 0), "call", false)}
    , "pods", {name: "PODs forwarded", wide: false, draw: (g, l, x, y, w, h, c) => TileCount(g, l, x, y, w, h, c, PeriodGet("today", "pod"), "pod", false)}
    , "replies", {name: "Replies", wide: false, draw: (g, l, x, y, w, h, c) => TileCount(g, l, x, y, w, h, c, IniNum(c.daily, FormatTime(, "yyyyMMdd") "_reply"), "reply", false)}
    , "detention", {name: "Detention today", wide: false, draw: (g, l, x, y, w, h, c) => TileCount(g, l, x, y, w, h, c, PeriodGet("today", "money"), "money", true)}
    , "saved", {name: "Time saved", wide: false, draw: (g, l, x, y, w, h, c) => TileSaved(g, l, x, y, w, h, c)}
    , "bestday", {name: "Best day", wide: false, draw: (g, l, x, y, w, h, c) => TileBestDay(g, l, x, y, w, h, c)}
    , "bigdet", {name: "Biggest detention", wide: false, draw: (g, l, x, y, w, h, c) => TileSimple(g, l, x, y, w, h, c, StatGet("bigdet") ? "$" Money(StatGet("bigdet")) : "—")}
    , "pallets", {name: "Pallets unloaded", wide: false, draw: (g, l, x, y, w, h, c) => TileSimple(g, l, x, y, w, h, c, Thou(StatGet("pallets")), "today " Thou(PeriodGet("today", "pallets")))}
    , "streak", {name: "Streak", wide: false, draw: (g, l, x, y, w, h, c) => TileSimple(g, l, x, y, w, h, c, StatGet("streak") " " (StatGet("streak") = 1 ? "day" : "days"))}
    , "achv", {name: "Achievements", wide: false, draw: (g, l, x, y, w, h, c) => TileAchv(g, l, x, y, w, h, c)}
    , "month", {name: "Last 30 days · actions", wide: true, draw: (g, l, x, y, w, h, c) => TileMonth(g, l, x, y, w, h, c)}
    , "week", {name: "Last 7 days", wide: true, draw: (g, l, x, y, w, h, c) => TileWeek(g, l, x, y, w, h, c)}
    , "hours", {name: "Busiest hours (4 weeks)", wide: true, draw: (g, l, x, y, w, h, c) => TileHours(g, l, x, y, w, h, c)}
    , "types", {name: "Last 7 days by type", wide: true, draw: (g, l, x, y, w, h, c) => TileTypes(g, l, x, y, w, h, c)}
    , "nextach", {name: "Next achievement", wide: true, draw: (g, l, x, y, w, h, c) => TileNext(g, l, x, y, w, h, c)}
    , "lineweek", {name: "This week", wide: true, draw: (g, l, x, y, w, h, c) => TileChartDraw(g, l, x, y, w, h, c, "lineweek")}
    , "linemonth", {name: "Last 30 days", wide: true, draw: (g, l, x, y, w, h, c) => TileChartDraw(g, l, x, y, w, h, c, "linemonth")}
    , "wkbytype", {name: "This week by type", wide: true, draw: (g, l, x, y, w, h, c) => TileChartDraw(g, l, x, y, w, h, c, "wkbytype")}
    , "sincelast", {name: "Unloaded since last time", wide: false, draw: (g, l, x, y, w, h, c) => TileSinceLast(g, l, x, y, w, h, c)}
    , "tpl_calls", TplDef("tpl_calls", "Calls today", "s")
    , "tpl_pods", TplDef("tpl_pods", "PODs today", "s")
    , "tpl_det", TplDef("tpl_det", "Detention today", "s")
    , "tpl_saved", TplDef("tpl_saved", "Time saved today", "s")
    , "tpl_week", TplDef("tpl_week", "This week", "l")
    , "tpl_month", TplDef("tpl_month", "Last 30 days", "l")
    , "tpl_saved7", TplDef("tpl_saved7", "Time saved · 7 days", "w")
    , "tpl_det30", TplDef("tpl_det30", "Detention $ · 30 days", "w")
    , "tpl_hero", TplDef("tpl_hero", "Everything · this week", "x")
    , "tpl_sv30", TplDef("tpl_sv30", "Saved + $ · 30 days", "w")
    , "tpl_pc30", TplDef("tpl_pc30", "PODs + calls · 30 days", "w")
    , "tpl_pace", TplDef("tpl_pace", "Pace (all actions) vs a usual day", "l")
    , "tpl_reach", TplDef("tpl_reach", "Reach rate today", "w")
    , "tpl_mix", TplDef("tpl_mix", "Work mix today", "w")
    , "tpl_wow", TplDef("tpl_wow", "This week vs last week", "l")
    , "tpl_stack", TplDef("tpl_stack", "Last 7 days by type", "w")
    , "tpl_cumdet", TplDef("tpl_cumdet", "Detention $ this month", "l")
    , "tpl_latedet", TplDef("tpl_latedet", "Late drivers vs detention · 30 days", "w")
    , "tpl_savedtot", TplDef("tpl_savedtot", "Time saved · 30 days", "w")
    , "tpl_where", TplDef("tpl_where", "Where did my day go?", "w")
    , "tpl_snzrep", TplDef("tpl_snzrep", "Am I snoozing or replying?", "w")
    , "tpl_podweek", TplDef("tpl_podweek", "How many PODs this week?", "w")
    , "tpl_wdavg", TplDef("tpl_wdavg", "Which weekday is my busiest?", "w")
    , "tpl_reach30", TplDef("tpl_reach30", "Are drivers picking up? (30 days)", "w")
    , "tpl_vsbest", TplDef("tpl_vsbest", "Am I beating my best week?", "w")
    , "tpl_wkdet", TplDef("tpl_wkdet", "What did detention add up to each week?", "w")
    , "tpl_savedby", TplDef("tpl_savedby", "Which hotkeys save me the most time?", "w")
    , "tpl_latewd", TplDef("tpl_latewd", "Which weekday are drivers late?", "w")
    , "tpl_hero7", TplDef("tpl_hero7", "How busy has my week been?", "l")
    , "tpl_mc_heat", TplDef("tpl_mc_heat", "Which days were heavy, by type?", "w")
    , "tpl_rh_stack", TplDef("tpl_rh_stack", "What filled my last 30 days?", "l")
    , "tpl_rh_heat", TplDef("tpl_rh_heat", "When was each kind of work heaviest?", "w")
    , "tpl_sb_best", TplDef("tpl_sb_best", "Am I ahead of my best week?", "l")
    , "tpl_sb_pods", TplDef("tpl_sb_pods", "Are the PODs adding up this month?", "w")
    , "tpl_sb_det", TplDef("tpl_sb_det", "How much detention has stacked up?", "w"))
TplDef(id, name, size) {
    return {name: name, wide: (size = "w"), size: size, draw: (g, l, x, y, w, h, c) => TileChartDraw(g, l, x, y, w, h, c, id)}
}
; Preset chart settings (type_/metrics_/range_/color_ keys as in [home]), used only until the user saves their own.
; "lineweek" / "linemonth" are the two line charts of the 1.0.0 menu: time saved, $ requested, actions.
TILE_PRESETS := Map("type_lineweek", "multi", "metrics_lineweek", "c:s,c:money,c:all", "range_lineweek", "7"
    , "color_lineweek_c_s", "good", "color_lineweek_c_money", "gold", "color_lineweek_c_all", "accent"
    , "type_linemonth", "multi", "metrics_linemonth", "c:s,c:money,c:all", "range_linemonth", "30"
    , "color_linemonth_c_s", "good", "color_linemonth_c_money", "gold", "color_linemonth_c_all", "accent"
    , "type_wkbytype", "col", "metrics_wkbytype", "c:rep,c:pod,c:req,c:snz,c:typ", "range_wkbytype", "7")
; Template tiles: id, type, metrics, range, one colour per metric (no column charts).
TplPreset("tpl_calls", "num", "c:call", "1", ["accent"])
TplPreset("tpl_pods", "num", "c:pod", "1", ["good"])
TplPreset("tpl_det", "num", "c:money", "1", ["gold"])
TplPreset("tpl_saved", "num", "c:s", "1", ["good"])
TplPreset("tpl_week", "multi", "c:pod,c:call,c:rep,c:req", "7", ["good", "accent", "4FA3FF", "B07CFF"])
TplPreset("tpl_month", "multi", "c:s,c:money,c:all", "30", ["good", "gold", "accent"])
TplPreset("tpl_saved7", "line", "c:s", "7", ["good"])
TplPreset("tpl_det30", "line", "c:money", "30", ["gold"])
TplPreset("tpl_hero", "multi", "c:pod,c:call,c:rep,c:req,c:snz,c:typ,c:s,c:money", "7", ["good", "accent", "4FA3FF", "B07CFF", "FF7EB6", "F2F2F2", "2EC4B6", "gold"])
TplPreset("tpl_sv30", "multi", "c:s,c:money", "30", ["good", "gold"])
TplPreset("tpl_pc30", "multi", "c:pod,c:call", "30", ["good", "accent"])
TplPreset("tpl_pace", "pace", "c:all", "1", ["accent"])
TplPreset("tpl_reach", "reach", "x:reach", "7", ["good"])
TplPreset("tpl_mix", "pie", "c:call,c:pod,x:otherrep,c:req,c:snz,c:typ", "1", ["accent", "good", "4FA3FF", "B07CFF", "FF7EB6", "F2F2F2"])
TplPreset("tpl_wow", "wow", "c:all", "7", ["accent"])
TplPreset("tpl_stack", "stack", "c:rep,c:pod,c:req,c:snz,c:typ", "7", ["4FA3FF", "good", "B07CFF", "FF7EB6", "F2F2F2"])
TplPreset("tpl_cumdet", "area", "cum:c:money", "m", ["gold"])
TplPreset("tpl_latedet", "bar", "k:late,k:detention", "30", ["FF5A5F", "gold"])
TplPreset("tpl_savedtot", "total", "c:s", "30", ["good"])
TplPreset("tpl_where", "stack", "c:rep,c:pod,c:req,c:snz,c:typ", "1", ["4FA3FF", "good", "B07CFF", "FF7EB6", "F2F2F2"])
TplPreset("tpl_snzrep", "multi", "c:snz,c:rep", "7", ["FF7EB6", "4FA3FF"])
TplPreset("tpl_podweek", "total", "c:pod", "7", ["good"])
TplPreset("tpl_wdavg", "line", "x:wdavg", "7", ["accent"])
TplPreset("tpl_reach30", "line", "x:reach", "30", ["good"])
TplPreset("tpl_vsbest", "wow", "cum:c:all", "7", ["accent"])
TplPreset("tpl_wkdet", "col", "c:money", "all", ["gold"])
TplPreset("tpl_savedby", "bar", "x:savedby", "30", ["good"])
TplPreset("tpl_latewd", "bar", "k:late", "30", ["FF5A5F"])
TplPreset("tpl_hero7", "total", "c:all", "7", ["accent"])
TplPreset("tpl_mc_heat", "heat", "c:rep,c:pod,c:req,c:snz,c:typ", "7", ["4FA3FF", "good", "B07CFF", "FF7EB6", "2EC4B6"])
TplPreset("tpl_rh_stack", "stack", "c:rep,c:pod,c:req,c:snz,c:typ", "30", ["4FA3FF", "good", "B07CFF", "FF7EB6", "2EC4B6"])
TplPreset("tpl_rh_heat", "heat", "c:rep,c:pod,c:req,c:snz,c:typ", "all", ["4FA3FF", "good", "B07CFF", "FF7EB6", "2EC4B6"])
TplPreset("tpl_sb_best", "wow", "cum:c:all", "7", ["good"])
TplPreset("tpl_sb_pods", "area", "cum:c:pod", "m", ["good"])
TplPreset("tpl_sb_det", "area", "cum:c:money", "m", ["gold"])
TplPreset(id, typ, mets, rng, cols) {
    TILE_PRESETS["type_" id] := typ, TILE_PRESETS["metrics_" id] := mets, TILE_PRESETS["range_" id] := rng
    for i, m in StrSplit(mets, ",")
        TILE_PRESETS["color_" id "_" RegExReplace(m, "\W", "_")] := cols[i]
}
; Tile sizes (cells): s small 1x1, w wide 2x1, t tall 1x2, l large 2x2, x full width 4x2 (clamped to the grid). Saved as [home] size_<id>.
; "wide: true" above is just the default size for a tile with no saved size (a def's "size" wins when it has one).
TILE_SIZES := Map("s", {name: "Small", sw: 1, sh: 1}, "w", {name: "Wide", sw: 2, sh: 1}
    , "t", {name: "Tall", sw: 1, sh: 2}, "l", {name: "Large", sw: 2, sh: 2}, "x", {name: "Full width", sw: 4, sh: 2})
; Per-tile chart choices (menu lists: [saved code, label]). Must stay up here in the auto-execute part.
TILE_CHART_TYPES := [["num", "Number"], ["line", "Line"], ["multi", "Multi-line"], ["col", "Column"]
    , ["bar", "Horizontal bars"], ["pie", "Pie / Donut"], ["area", "Area"], ["heat", "Heatmap"]
    , ["stack", "Stacked columns"], ["total", "Total + area"], ["pace", "Pace vs a usual day"], ["wow", "This week vs last week"], ["reach", "Reach rate"]]
TILE_CATS := [["all", "Actions"], ["pod", "PODs"], ["rep", "Replies"], ["req", "Requests"], ["snz", "Snoozes"], ["call", "Calls"]
    , ["typ", "Typing"], ["s", "Time saved"], ["money", "Detention ($)"]]
TILE_RANGES := [["1", "Today"], ["7", "7 days"], ["30", "30 days"], ["m", "This month"], ["all", "All (35 days)"]]
TILE_COLORS := [["Accent", "accent"], ["Blue", "4FA3FF"], ["Green", "4CD964"], ["Red", "FF5A5F"], ["Yellow", "FFD60A"]
    , ["Purple", "B07CFF"], ["Teal", "2EC4B6"], ["Pink", "FF7EB6"], ["White", "F2F2F2"]]

; State of the themed pop-up menu (HkMenu): lv = open levels (0 = none), down = mouse button state at the last tick.
HKM := {lv: [], down: false, mx: -1, my: -1, keys: false}

ToggleMenu() {
    if IsObject(MNU.gui)
        HideMenu()
    else
        ShowMenu()
}

; Hides the menu; the script keeps running in the tray.
; Hover look for the title buttons (grey, red for exit) + a small tooltip.
MenuHoverTick() {
    try {
        if !(IsObject(MNU.gui) && WinActive("ahk_id " MNU.gui.Hwnd)) && !MNU.hoverOn
            return                                    ; menu not in use: nothing to check
        MouseGetPos(, , &win, &ctl, 2)
        over := (IsObject(MNU.gui) && (win = MNU.gui.Hwnd || (IsObject(MNU.top) && win = MNU.top.Hwnd))
            && (MNU.hdr.Has(ctl) || MNU.hov.Has(ctl))) ? ctl : 0
        if (over = MNU.hoverOn)
            return
        if MNU.hoverOn && IsObject(info := HoverInfo(MNU.hoverOn))
            FadeTo(info.ctl, info.rest)               ; fades back
        MNU.hoverOn := over
        ToolTip()
        if over && IsObject(info := HoverInfo(over)) {
            FadeTo(info.ctl, info.hot)                ; fades into your color
            if MNU.hdr.Has(over)
                ToolTip(MNU.hdr[over].tip)
        }
    }
}

; What a button looks like resting and hovered ("" = selected, it stays as it is).
HoverInfo(hwnd) {
    if MNU.hdr.Has(hwnd) {
        h := MNU.hdr[hwnd]
        return {ctl: h.ctl, hot: [h.hover, "FFFFFF"], rest: [UI_BG, UI_TEXT]}
    }
    if !MNU.hov.Has(hwnd)
        return ""
    h := MNU.hov[hwnd]
    if (h.kind = "tab" && h.key = MNU.tab) || (h.kind = "seg" && CFG.Has(h.key) && h.value = CFG[h.key])
        return ""
    return {ctl: h.ctl, hot: [Mix(UI_ACCENT, UI_PANEL, 0.38), UI_TEXT], rest: [UI_PANEL, UI_DIM]}
}

; Smooth color change on a button (about 0.15 s).
FadeTo(ctl, pair) {
    try {
        hw := ctl.Hwnd
        from := MNU.colNow.Has(hw) ? MNU.colNow[hw] : pair[1]
        MNU.fades[hw] := {ctl: ctl, from: from, to: pair[1], txt: pair[2], t0: A_TickCount}
        ctl.Opt("c" pair[2])
        SetTimer(FadeTick, 16)
    }
}
FadeTick() {
    done := []
    for hw, f in MNU.fades {
        k := Min(1, (A_TickCount - f.t0) / 150), e := 1 - (1 - k) ** 2
        col := Mix(f.to, f.from, e)
        try {
            f.ctl.Opt("Background" col " c" f.txt), f.ctl.Redraw()
            MNU.colNow[hw] := col
        } catch
            k := 1
        if (k >= 1)
            done.Push(hw)
    }
    for hw in done
        MNU.fades.Delete(hw)
    if !MNU.fades.Count
        SetTimer(FadeTick, 0)
}
; Sets a button's colors right away (no fade).
ColSet(ctl, bg, txt) {
    try {
        if MNU.fades.Has(ctl.Hwnd)
            MNU.fades.Delete(ctl.Hwnd)
        ctl.Opt("Background" bg " c" txt), ctl.Redraw()
        MNU.colNow[ctl.Hwnd] := bg
    }
}

; The underline under the selected tab slides over to the new one.
TabLineTo(key) {
    try {
        if !MNU.tabPos.Has(key) || !IsObject(MNU.tabLine)
            return
        p := MNU.tabPos[key]
        if (MNU.tabLineX = "") {                     ; first time: just put it there
            MNU.tabLine.Move(p[1], , p[2])
            MNU.tabLineX := p[1], MNU.tabLineW := p[2]
            return
        }
        MNU.tl := {x0: MNU.tabLineX, w0: MNU.tabLineW, x1: p[1], w1: p[2], t0: A_TickCount}
        MNU.tlOn := true
        SetTimer(TabLineTick, 15)
    }
}
TabLineTick() {
    try {
        t := MNU.tl, k := Min(1, (A_TickCount - t.t0) / 230), e := 1 - (1 - k) ** 3
        x := Round(t.x0 + (t.x1 - t.x0) * e), w := Round(t.w0 + (t.w1 - t.w0) * e)
        MNU.tabLine.Move(x, , w)
        MNU.tabLineX := x, MNU.tabLineW := w
        if (k < 1)
            return
    }
    MNU.tlOn := false
    SetTimer(TabLineTick, 0)
}

; Mouse wheel over the menu: scroll the part below the header.
MenuWheelOK() {
    try {
        if HkOpen()                                    ; a pop-up menu is open: the wheel scrolls it instead
            return false
        if !IsObject(MNU.gui) || !MNU.HasProp("cg")
            return false
        MouseGetPos(, , &win)
        return (win = MNU.gui.Hwnd || (IsObject(MNU.bd) && win = MNU.bd.Hwnd)) && MNU.tabH[MNU.tab] > MNU.viewH
    }
    return false
}

MenuScroll(steps, reset := false) {
    try {
        ch := MNU.tabH[MNU.tab], vh := MNU.viewH
        MNU.scroll := reset ? 0 : Max(0, Min(Max(0, ch - vh), MNU.scroll + steps * 60))
        k := A_ScreenDPI / 96
        DllCall("SetWindowPos", "Ptr", MNU.cg.Hwnd, "Ptr", 0, "Int", 0, "Int", -Round(MNU.scroll * k)
            , "Int", 0, "Int", 0, "UInt", 0x0001 | 0x0004 | 0x0010)    ; move only, keep size / order / focus
        if (ch > vh) {                                   ; thin bar on the right shows where you are
            barH := Max(30, Round(vh * vh / ch)), barY := MNU.Yh + Round((vh - barH) * MNU.scroll / Max(1, ch - vh))
            MNU.sbar.Move(, barY, , barH)
            MNU.sbar.Visible := true
        } else
            MNU.sbar.Visible := false
    }
}

; Drag the ◢ corner to make the menu bigger or smaller. It redraws to fit when you let go.
MenuResize(*) {
    if MNU.max
        return
    hwnd := MNU.gui.Hwnd
    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
    sx := CursorX(), sy := CursorY(), k := A_ScreenDPI / 96
    while GetKeyState("LButton", "P") {
        nw := Max(Round(760 * k), ww + CursorX() - sx), nh := Max(Round(420 * k), wh + CursorY() - sy)
        WinMove(, , nw, nh, "ahk_id " hwnd)
        Sleep(30)
    }
    WinGetPos(, , &ww, &wh, "ahk_id " hwnd)
    MNU.userW := Round(ww / k), MNU.userH := Round(wh / k)
    try IniWrite(MNU.userW, INI_FILE, "runtime", "menu_w"), IniWrite(MNU.userH, INI_FILE, "runtime", "menu_h")
    SetTimer(() => ShowMenu(true), -30)
}

; Full screen on / off (remembered).
MenuMaximize() {
    if !MNU.max && IsObject(MNU.gui)
        try {
            WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " MNU.gui.Hwnd)
            MNU.mon := ScreenAt(wx + ww // 2, wy + 20)
        }
    MNU.max := !MNU.max
    try IniWrite(MNU.max ? 1 : 0, INI_FILE, "runtime", "menu_max")
    SetTimer(() => ShowMenu(true), -30)       ; rebuild after this click is done (the button gets destroyed)
}

MenuOldKill() {
    global MENU_OLD
    old := MENU_OLD
    MENU_OLD := ""
    if !IsObject(old)
        return
    if IsObject(old[1])
        try GlassStop(old[1].Hwnd)
    for i in [3, 2, 1]                                ; panel, scroll panel, window
        if IsObject(old[i])
            try old[i].Destroy()
}

MenuToTray() {
    HideMenu()
    try TrayTip("Double-click the tray icon to open the menu again.", "Haulkey is still running", "Iconi Mute")
}

MenuClockTick() {
    try {
        for z, ctl in MNU.clockCtl {
            now := FormatTime(ZoneNow(z), "HH:mm")
            if (ctl.Value != now)
                ctl.Value := now
        }
    } catch
        SetTimer(MenuClockTick, 0)
}

; keep = a rebuild: the old window stays on screen (put in MENU_OLD, declared up in the auto-execute part)
; until the new one is shown, then MenuOldKill removes it.
HideMenu(keep := false) {
    global MENU_OLD
    if !keep
        MenuOldKill()
    SetTimer(YardArrive, 0)
    SetTimer(YardTick, 0)
    SetTimer(PalTick, 0)
    MNU.palCtl := ""
    SetTimer(MenuClockTick, 0)
    SetTimer(MenuHoverTick, 0)
    HkClose()                                         ; a pop-up menu goes before the window it belongs to
    ToolTip()
    SetTimer(MenuIntroTick, 0)
    SetTimer(ForkTick, 0)
    if keep {                                         ; rebuild: the old window goes only after the new one is up
        MenuOldKill()                                 ; (a leftover from an earlier failed rebuild)
        MENU_OLD := [MNU.gui, MNU.vp, MNU.cg]
        MNU.cg := "", MNU.vp := "", MNU.gui := ""
    } else {
        if IsObject(MNU.gui)                          ; the glass picture goes first (it belongs to the window)
            GlassStop(MNU.gui.Hwnd)
        for x in [MNU.cg, MNU.vp]                     ; the scroll panel first, then the window
            if IsObject(x)
                try x.Destroy()
        MNU.cg := "", MNU.vp := ""
        if IsObject(MNU.gui)
            MNU.gui.Destroy()
        MNU.gui := ""
    }
    if IsObject(MNU.top)
        try MNU.top.Destroy()
    MNU.top := ""
    MNU.secret := false            ; the secret party ends when the menu closes
    MNU.custom := false            ; so does Home's customize mode
    ClosePicker()
    HkClose()                                         ; any open pop-up menu
    SetTimer(BackdropSync, 0)
    try if IsObject(MNU.bd)
        MNU.bd.Destroy()
    MNU.bd := ""
}

ShowMenu(keepSecret := false) {
    static building := false
    if building                                          ; never build two menus at once
        return
    building := true
    Critical("On")                                       ; nothing may interrupt the build
    try ShowMenuBody(keepSecret)
    catch as err {
        Log("menu error: " err.Message " (line " err.Line ")")
        try TrayTip("The menu hit an error (line " err.Line "): " err.Message, "Haulkey", "Iconx Mute")
        try MenuOldKill()                                ; a half-built rebuild must not leave the old window orphaned
    }
    Critical("Off")
    building := false
}

ShowMenuBody(keepSecret) {
    secret := keepSecret && MNU.secret
    keepPos := false
    if IsObject(MNU.gui) && !MNU.max                     ; remember which screen it was on
        try {
            WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " MNU.gui.Hwnd)
            MNU.mon := ScreenAt(wx + ww // 2, wy + 20)
            keepPos := true                              ; a rebuild opens at exactly the same spot
        }
    keepCustom := IsObject(MNU.gui) && MNU.custom         ; a rebuild keeps customize mode
    wasOpen := IsObject(MNU.gui)
    HideMenu(wasOpen)                                     ; rebuild: the old window stays up until the new one is ready
    if !wasOpen {                                         ; a fresh open (not a rebuild): remember the pallet count for "Unloaded since last time"
        PalOpenMark()
        SetTimer(RecapCheck, -1500)                       ; first menu open of the day / week: recap card (once per day / week)
    }
    MNU.secret := secret
    MNU.custom := keepCustom
    work := (CFG["workmode"] = "On")                      ; work mode: no scene, no animations
    party := !work && (PartyNow() || MNU.secret)          ; PartyNow: setting On, not ended today, not work mode
    if IsObject(MNU.mon)                                 ; the screen the menu was on / dragged to
        l := MNU.mon[1], t := MNU.mon[2], r := MNU.mon[3], b := MNU.mon[4]
    else
        FrontScreen(&l, &t, &r, &b, true)
    scrW := Round((r - l) * 96 / A_ScreenDPI), scrH := Round((b - t) * 96 / A_ScreenDPI)
    W := 900, colL := 28, colR := 448, colW := 372
    if MNU.max                      ; full screen: the layout stretches to the whole screen
        W := scrW
    else if MNU.userW               ; the size you dragged it to
        W := Max(760, Min(scrW, MNU.userW))
    if (W != 900)
        colW := Round((W - 104) * 0.42), colR := colL + colW + 48
    if (CFG["workmode"] = "On") {                        ; work mode: just the shortcuts and settings
        if !MNU.max
            W := Min(W, 640)
        colR := colL
    }
    MNU.W := W
    bg := UI_BG
    MNU.top := ""
    g := Gui("+AlwaysOnTop -Caption +ToolWindow", "Haulkey")
    g.BackColor := bg
    g.MarginX := 0
    g.MarginY := 0
    MNU.bd := ""
    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)                 ; orange strip

    ; header: name in the top-left corner, work mode + status under it
    g.SetFont("s15 w700 c" UI_TEXT, "Segoe UI")
    g.AddText("x16 y10 w220", "Haulkey")
    MNU.sub := ""
    g.SetFont("s9 w600", "Segoe UI")
    wm := g.AddText("x16 y42 w118 h24 Center +0x200 Background" (work ? UI_ACCENT " cFFFFFF" : UI_PANEL " c" UI_DIM)
        , (work ? "●  Work mode" : "○  Work mode"))
    wm.OnEvent("Click", (*) => (SaveSetting("workmode", work ? "Off" : "On"), SetTimer(() => ShowMenu(true), -30)))
    g.SetFont("s10 w600", "Segoe UI")
    MNU.status := g.AddText("x142 y46 w120 +0x80", "")
    g.SetFont("s9 w600", "Segoe UI")
    MNU.endBtn := g.AddText("x270 y42 w110 h24 Center +0x200 Hidden Background" UI_PANEL " c" UI_TEXT, "🎉 End party")   ; shown while the party is on
    MNU.endBtn.OnEvent("Click", (*) => PartyEnd())
    g.SetFont("s10 w600", "Segoe UI")
    ; US clocks across the top, west to east
    MNU.clockCtl := Map()
    cx0 := 270, cx1 := W - 4 * 46 - 16, cwid := (cx1 - cx0) // 4
    if (work && cwid >= 72) {                         ; work mode, full screen: big clocks between the title and the buttons
        for i, z in ["PT", "MT", "CT", "ET"] {
            g.SetFont("s8 w700 c" UI_DIM, "Segoe UI")
            g.AddText("x" (cx0 + (i - 1) * cwid) " y10 w" cwid " Center", z)
            g.SetFont("s15 w700 c" UI_TEXT, "Segoe UI")
            MNU.clockCtl[z] := g.AddText("x" (cx0 + (i - 1) * cwid) " y26 w" cwid " Center", FormatTime(ZoneNow(z), "HH:mm"))
        }
    } else {                                          ; one line next to Work mode, "PT 06:15"
        cx1 := W - 16, cwid := (cx1 - cx0) // 4
        if !work                                      ; normal layout: the one line sits at the right
            cwid := 86, cx0 := W - 16 - 4 * cwid
        for i, z in ["PT", "MT", "CT", "ET"] {
            x := cx0 + (i - 1) * cwid
            g.SetFont("s8 w700 c" UI_DIM, "Segoe UI")
            g.AddText("x" x " y48 w22", z)
            g.SetFont("s11 w700 c" UI_TEXT, "Segoe UI")
            MNU.clockCtl[z] := g.AddText("x" (x + 22) " y44 w" (cwid - 24), FormatTime(ZoneNow(z), "HH:mm"))
        }
    }
    MNU.clocks := ""
    SetTimer(MenuClockTick, 1000)

    ; Windows-style buttons, top right: minimize to tray, maximize, pause, exit
    MNU.hdr := Map()
    g.SetFont("s10 w400 c" UI_TEXT, "Segoe MDL2 Assets")     ; built into Windows 10/11
    for i, hb in [[Chr(0xE921), "Minimize to tray", (*) => MenuToTray(), "" UI_HOVER ""]
                , [Chr(MNU.max ? 0xE923 : 0xE922), MNU.max ? "Restore" : "Full screen", (*) => MenuMaximize(), "" UI_HOVER ""]
                , [Chr(0xE769), "Pause hotkeys", (*) => TogglePause(), "" UI_HOVER ""]
                , [Chr(0xE8BB), "Exit (turns the hotkeys off)", (*) => ExitApp(), "C42B1C"]] {
        btn := g.AddText("x" (W - 4 * 46 + (i - 1) * 46) " y5 w46 h32 Center +0x200 Background" bg, hb[1])
        btn.OnEvent("Click", hb[3])
        MNU.hdr[btn.Hwnd] := {ctl: btn, tip: hb[2], hover: hb[4]}
        MNU.colNow[btn.Hwnd] := bg
        if (i = 3)
            MNU.pauseBtn := btn
    }
    MNU.hoverOn := 0
    MNU.hov := Map(), MNU.fades := Map(), MNU.tabPos := Map(), MNU.tabLine := "", MNU.tabLineX := ""
    SetTimer(FadeTick, 0), SetTimer(TabLineTick, 0)
    SetTimer(MenuHoverTick, 50)

    ; ---- intro scene (party bits are built hidden and switched on in place) ----
    MNU.flames := [], MNU.phase := [], MNU.stars := []
    ground := 156                       ; keeps the party crowd below the header buttons
    MNU.crowd := AddPic(g, "crowd_0_n", W - 28 - 350, ground - 32 - 46, 320, 44, "Hidden")
    MNU.lampL := AddPic(g, "lamp_pink_n", 6, ground - 42, 12, 42, "Hidden")
    MNU.lampR := AddPic(g, "lamp_blue_n", W - 18, ground - 42, 12, 42, "Hidden")
    MNU.road := g.AddText("x" colL " y" ground " w" (W - 2 * colL) " h2 Background" UI_PANEL)
    MNU.house := AddPic(g, "warehouse", colL, ground - 30, 44, 30)
    MNU.house.OnEvent("Click", MenuHouseClick)                  ; psst... try clicking it
    MNU.parkX := colL + 44 + 6
    g.SetFont("s13 w400", "Segoe UI Emoji")
    Loop 14 {
        ctl := g.AddText("x0 y" (ground - 28) " w22 h26 Center Hidden c" FIRE_COLORS[1], "🔥")
        MNU.flames.Push({ctl: ctl, level: -1, glyph: "🔥"})
        MNU.phase.Push(Random(0.0, 6.28))
    }
    MNU.truck := AddPic(g, TruckSpriteName(A_TickCount, false), W, ground - 24, 48, 24)
    MNU.fork := AddPic(g, "forklift2_r", colL + 46, ground + 1, 36, 24, "Hidden")   ; secret forklift lane
    ; the yard: as many trucks as fit on the road, a few already waiting
    yMax := Max(4, Min(YARD_MAX, (W - 28 - (colL + 50) - 48) // YARD_GAP + 1))
    MNU.yard := {trucks: [], pool: [], unl: "", savageUntil: 0, max: yMax}
    Loop yMax + 1                                            ; +1 for the intro truck
        MNU.yard.pool.Push(AddPic(g, "yard_1", W, ground - 24, 48, 24, "Hidden"))
    if work {                                                ; work mode: the scene stays hidden and still
        for c in [MNU.road, MNU.house, MNU.truck]
            c.Visible := false
    } else if !party {
        MNU.yard.adopted := false                            ; trucks start coming once the main truck has parked
        MNU.yard.quick := 0
    }
    g.SetFont("s8 w600 c" UI_TEXT, "Segoe UI")              ; up above the warehouse, clear of the trucks and the forklift
    MNU.knock := g.AddText("x" colL " y" (ground - 50) " w160 h16 Hidden +0x80", "")
    MNU.forkSay := g.AddText("x" (colL + 90) " y" (ground - 50) " w90 h16 Center +0x200 Hidden Background" UI_PANEL, "You called?")
    MNU.big := false
    MNU.ground := ground
    Yh := work ? 80 : ground + 34       ; header height: room for the forklift lane (none in work mode)
    ; everything below the header lives in a panel that scrolls with the mouse wheel
    hdrG := g, MNU.gui := g
    vp := Gui("-Caption +Parent" hdrG.Hwnd), vp.BackColor := bg, vp.MarginX := 0, vp.MarginY := 0
    cg := Gui("-Caption +Parent" vp.Hwnd), cg.BackColor := bg, cg.MarginX := 0, cg.MarginY := 0
    MNU.vp := vp, MNU.cg := cg, MNU.scroll := 0
    for x in [vp, cg]
        x.OnEvent("Escape", (*) => HideMenu())
    g := cg, Y0 := 0

    MNU.tabBtns := Map()
    MNU.side := !work
    sideW := 150
    cx := work ? colR : colL + sideW + 20               ; where the content (right of the sidebar) starts
    leftBottom := 0
    if work {
        ; work mode: no left column at all, tabs across the top
        divider := g.AddText("x" (colR - 22) " y" Y0 " w1 h10 Background" UI_PANEL " Hidden")
        g.SetFont("s10 w700", "Segoe UI")
        tabs := [["short", "Shortcuts"], ["set", "Settings"]]
        if (MNU.tab = "ach" || MNU.tab = "home")
            MNU.tab := "short"
        tabW := (W - 28 - colR - (tabs.Length - 1) * 6) // tabs.Length
        for i, tb in tabs {
            ctl := g.AddText("x" (colR + (i - 1) * (tabW + 6)) " y" Y0 " w" tabW " h30 Center +0x200", tb[2])
            ctl.OnEvent("Click", MenuTabFn(tb[1]))
            MNU.tabBtns[tb[1]] := ctl
            MNU.tabPos[tb[1]] := [colR + (i - 1) * (tabW + 6), tabW]
            MNU.hov[ctl.Hwnd] := {ctl: ctl, kind: "tab", key: tb[1]}
        }
        MNU.tabLine := g.AddText("x" colR " y" (Y0 + 30) " w" tabW " h3 Background" UI_ACCENT)   ; slides to the selected tab
        top := Y0 + 44
    } else {
        ; sidebar on the left (no top tabs, no underline)
        divider := g.AddText("x" (colL + sideW + 8) " y" Y0 " w1 h10 Background" UI_PANEL)
        g.SetFont("s10 w600", "Segoe UI Emoji")
        for i, tb in [["home", "🏠", "Home"], ["short", "⌨", "Shortcuts"], ["ach", "🏆", "Achievements"], ["set", "⚙", "Settings"]] {
            ctl := g.AddText("x" colL " y" (Y0 + (i - 1) * 42) " w" sideW " h36 +0x200", "  " tb[2] "   " tb[3])
            ctl.OnEvent("Click", MenuTabFn(tb[1]))
            MNU.tabBtns[tb[1]] := ctl
            MNU.hov[ctl.Hwnd] := {ctl: ctl, kind: "tab", key: tb[1]}
        }
        leftBottom := Y0 + 4 * 42
        top := Y0
    }
    MNU.tabHome := []
    homeBottom := work ? 0 : top + MenuHomeTab(g, cx, top, W - 28 - cx)
    shortBottom := MenuShortcutsTab(g, cx, top, W)
    achBottom := MenuAchievementsTab(g, cx, top, W)
    setBottom := MenuSettingsTab(g, cx, top, W)
    MNU.tabH := Map("home", Max(leftBottom, homeBottom) + 10, "short", Max(leftBottom, shortBottom) + 10
                  , "ach", Max(leftBottom, achBottom) + 10, "set", Max(leftBottom, setBottom) + 10)
    contentH := Max(leftBottom, homeBottom, shortBottom, achBottom, setBottom) + 10
    divider.Move(, , , contentH - 16)

    g := hdrG
    g.OnEvent("Escape", (*) => HideMenu())
    g.OnEvent("Close", (*) => HideMenu())
    Rounded(g.Hwnd)
    MenuStatus()
    MNU.party := false
    if party
        MenuPartyOn(false)

    ; window height: everything if it fits, otherwise the screen (or the size you
    ; dragged it to) and the rest scrolls
    foot := 22                                            ; bottom strip with the resize grip
    maxH := MNU.max ? scrH : Min(scrH - 10, MNU.userH ? Max(420, MNU.userH) : 99999)
    H := Min(Yh + contentH + foot, maxH)
    if MNU.max
        H := scrH
    MNU.viewH := H - Yh - foot, MNU.Yh := Yh
    g.SetFont("s12 w700 c" UI_ACCENT, "Segoe UI Symbol")
    MNU.grip := g.AddText("x" (W - 30) " y" (H - foot) " w28 h" foot " Center +0x200 +0x100" (MNU.max ? "" : " Background" UI_PANEL), MNU.max ? "" : "◢")   ; 0x100 = clickable; a visible chip in the accent colour
    MNU.sbar := g.AddText("x" (W - 5) " y" Yh " w3 h10 Background" UI_BAR " Hidden")   ; scroll position
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    ; Everything is laid out while the window is still hidden (tab visibility, scroll, panels),
    ; then it appears in one step. On a rebuild it opens exactly over the old window, which goes after.
    vp.Show("x0 y" Round(Yh * A_ScreenDPI / 96) " w" W " h" MNU.viewH " NA Hide")
    cg.Show("x0 y0 w" W " h" contentH " NA Hide")
    MenuShowTab(MNU.tab)
    if wasOpen && !work {                                      ; rebuild: no intro, the truck is already parked
        MNU.x := MNU.parkX, MNU.arrivedAt := A_TickCount - 100000, MNU.t0 := A_TickCount
        try MNU.truck.Move(MNU.parkX, ground - (party ? 32 : 24), 48, party ? 32 : 24)
        try PicSwap(MNU.house, party ? "warehouse_lit_n" : "warehouse_lit", 44, 30)
    }
    if MNU.max
        g.Show("x" l " y" t " w" W " h" H)
    else if keepPos
        g.Show("x" Max(l, Min(wx, r - sw)) " y" Max(t, Min(wy, b - sh)) " w" W " h" H)
    else
        g.Show("x" (l + (r - l - sw) // 2) " y" Max(t, t + (b - t - sh) // 2) " w" W " h" H)
    vp.Show("NA")
    cg.Show("NA")
    DllCall("RedrawWindow", "Ptr", g.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x185)   ; paint it fully, then drop the old one
    MenuOldKill()
    WinRedraw(g.Hwnd)
    if THEME_GLASS
        GlassApply(g.Hwnd)                                     ; glass: what's behind shows through

    if !(wasOpen && !work)
        MNU.x := W, MNU.arrivedAt := 0, MNU.t0 := A_TickCount
    if !work
        SetTimer(MenuIntroTick, 25)
}

; Left column, compact: one table (today / this week side by side), the
; 12-week chart, and personal bests on two short lines.
MenuStatsPanel(g, x, y, w) {
    daily := IniSection("daily")
    ; header row with achievements count
    got := 0
    for d in ACH_DEFS
        if UNLOCKED.Has(d.id)
            got++
    c1 := Round(w * 0.42), c2 := Round(w * 0.29)           ; label | today | this week
    g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
    g.AddText("x" x " y" y " w" c1, "STATS")
    g.AddText("x" (x + c1) " y" y " w" c2 " Right", "TODAY")
    g.AddText("x" (x + c1 + c2) " y" y " w" (w - c1 - c2) " Right", "THIS WEEK")
    y += 22
    yk := FormatTime(DateAdd(A_Now, -1, "Days"), "yyyyMMdd")
    rows := [["pod", "PODs"], ["reply", "Replies"], ["money", "Detention"], ["saved", "Time saved"]]
    for i, it in rows {
        tv := PeriodGet("today", it[1]), wv := PeriodGet("week", it[1])
        fmt := (it[1] = "money") ? (v) => "$" Money(v) : (it[1] = "saved") ? (v) => SavedText(v) : (v) => Thou(v)
        col := (it[1] = "money") ? UI_GOLD : (it[1] = "saved") ? UI_GOOD : UI_TEXT
        g.SetFont("s10 w400 c" UI_DIM, "Segoe UI")
        g.AddText("x" (x + 8) " y" (y + 2) " w" (c1 - 8) "", it[2])
        ; vs yesterday, small, next to today's number
        dk := yk "_" it[1], arrow := ""
        if (it[1] != "saved" && daily.Has(dk)) {
            diff := tv - IniNum(daily, dk)
            arrow := diff > 0 ? "▲" : diff < 0 ? "▼" : ""
        }
        g.SetFont("s12 w700 c" col, "Segoe UI")
        g.AddText("x" (x + c1) " y" y " w" c2 " Right +0xC", (arrow != "" ? arrow " " : "") fmt(tv))
        g.AddText("x" (x + c1 + c2) " y" y " w" (w - c1 - c2 - 8) " Right +0xC", fmt(wv))
        g.AddText("x" x " y" (y + 24) " w" w " h1 Background" UI_PANEL)   ; thin line between rows
        y += 26
    }
    g.SetFont("s8 w400 c" UI_GOLD, "Segoe UI")
    g.AddText("x" x " y" (y + 4) " w" w " Right", "★ " got " / " ACH_DEFS.Length " achievements   ·   all time saved " SavedText(StatGet("saved")))
    y += 30

    ; two charts: this week (day by day) and below the last 30 days.
    ; Lines: time saved, $ requested, actions - each scaled to its own top.
    dly := IniSection("daily"), today := FormatTime(, "yyyyMMdd")
    DaySeries(days) {                                      ; own names only (no clash with the code above)
        dsS := [], dsM := [], dsA := [], dsD := []
        Loop days {
            dsDate := DateAdd(A_Now, -(days - A_Index), "Days"), dsKey := FormatTime(dsDate, "yyyyMMdd")
            dsV1 := IniNum(dly, dsKey "_s"), dsV2 := IniNum(dly, dsKey "_money"), dsV3 := IniNum(dly, dsKey)
            if (dsKey = today)                             ; today: never less than the live totals
                dsV1 := Max(dsV1, PeriodGet("today", "saved")), dsV2 := Max(dsV2, PeriodGet("today", "money"))
            dsS.Push(dsV1), dsM.Push(dsV2), dsA.Push(dsV3), dsD.Push(dsDate)
        }
        return {s: dsS, m: dsM, a: dsA, d: dsD}
    }
    for ch in [["THIS WEEK", 7, 78], ["LAST 30 DAYS", 30, 78]] {
        g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
        g.AddText("x" x " y" y " w200", ch[1])
        ds := DaySeries(ch[2]), chH := ch[3]
        try {
            hbm := LineChart(w, chH, [[ds.s, UI_GOOD], [ds.m, UI_GOLD], [ds.a, UI_ACCENT]])
            g.AddPicture("x" x " y" (y + 20) " w" w " h" chH, "HBITMAP:" hbm)
        } catch
            g.AddText("x" x " y" (y + 50) " w" w " Center c" UI_DIM, "(chart unavailable)")
        g.SetFont("s7 w400 c" UI_DIM, "Segoe UI")
        if (ch[2] = 7) {                                   ; a day name under every point
            step := (w - 16) / 6
            for i, dte in ds.d
                g.AddText("x" Round(x + 8 + (i - 1) * step - 16) " y" (y + 20 + chH + 2) " w32 Center"
                    , i = 7 ? "today" : FormatTime(dte, "ddd"))
        } else {
            g.AddText("x" x " y" (y + 20 + chH + 2) " w80", FormatTime(ds.d[1], "MMM d"))
            g.AddText("x" (x + w // 2 - 40) " y" (y + 20 + chH + 2) " w80 Center", FormatTime(ds.d[15], "MMM d"))
            g.AddText("x" (x + w - 80) " y" (y + 20 + chH + 2) " w80 Right", "today")
        }
        y += 20 + chH + 20
    }
    ly := y, lx := x, cw3 := w // 3
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    for it in [[UI_GOOD, "Time saved"], [UI_GOLD, "$ requested"], [UI_ACCENT, "Actions"]] {
        g.AddText("x" lx " y" (ly + 4) " w14 h3 Background" it[1])
        g.AddText("x" (lx + 18) " y" ly " w" (cw3 - 20) " +0xC", it[2])
        lx += cw3
    }
    y := ly + 26

    ; personal bests, two short lines
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    bd := IniRead(INI_FILE, "stats", "bestdayDate", "")
    g.AddText("x" x " y" y " w" w " +0xC", "🏆 Best day " (StatGet("bestday") ? StatGet("bestday") " actions" (bd != "" ? " (" FormatTime(bd, "M/d") ")" : "") : "—")
        . "   ·   💰 Biggest detention " (StatGet("bigdet") ? "$" Money(StatGet("bigdet")) : "—"))
    g.AddText("x" x " y" (y + 18) " w" w " +0xC", "📦 Pallets unloaded " Thou(StatGet("pallets")) " (today " Thou(PeriodGet("today", "pallets")) ")")
    return y + 40
}

; Home tab: a customizable grid of tiles (see TILE_DEFS). Built into MNU.tabHome at
; x / y0 with width w. Returns its height. Layout: a grid of cells (about 150 wide, at least
; 2 columns), gap 10, 134 high; tiles span 1x1, 2x1, 1x2 or 2x2 cells.
MenuHomeTab(g, x, y0, w) {
    list := MNU.tabHome
    ids := TilesGet()
    c := {daily: IniSection("daily"), yk: FormatTime(DateAdd(A_Now, -1, "Days"), "yyyyMMdd")
        , track: Mix(UI_DIM, UI_PANEL, 0.25), custom: MNU.custom, name: "", idx: 0}
    MNU.palCtl := ""

    ; top row: Templates + Customize / Done at the right
    g.SetFont("s9 w600 c" UI_ACCENT, "Segoe UI")
    btn := g.AddText("x" (x + w - 90) " y" y0 " w90 h22 Right +0x200 +0x100 Background" UI_BG, MNU.custom ? "Done" : "Customize")
    btn.OnEvent("Click", (*) => HomeCustomToggle())
    list.Push(btn)
    tbtn := g.AddText("x" (x + w - 200) " y" y0 " w100 h22 Right +0x200 +0x100 Background" UI_BG, "Templates")
    tbtn.OnEvent("Click", (*) => TemplatesMenu())
    list.Push(tbtn)
    MNU.tourTpl := tbtn, MNU.tourMore := ""            ; the quick tour points at these
    if MNU.custom {
        g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
        list.Push(g.AddText("x" x " y" y0 " w" (w - 210) " h22 +0x200 Background" UI_BG, "Use ◀ ▶ ✕ to arrange. Click a name to swap. Right-click or ••• to change a tile."))
    }

    ; sizes: s 1x1, w 2x1, t 1x2, l 2x2 (TILE_SIZES). Packed first-fit into a grid of equal
    ; cells, so nothing overlaps and the grid always fills the window width.
    items := []
    for id in ids {
        sz := TILE_SIZES[TileSizeGet(id)]
        items.Push({id: id, sw: sz.sw, sh: sz.sh})
    }
    if MNU.custom
        items.Push({id: "", sw: 1, sh: 1})

    gap := 10, uh := 134                               ; uh = height of one cell
    cols := Max(2, (w + gap) // 160)                   ; cells are at least ~150 wide
    curIds := StrJoin(ids, ",")
    for t in TILE_TEMPLATES
        if (t.tiles = curIds)
            cols := 4                                  ; a template: always 4 columns, so it never has gaps
    occ := Map(), rows := 0
    MNU.tileRects := []
    g.OnEvent("ContextMenu", HomeContextMenu)          ; right-click a tile: its menu (size, ...)
    for i, it in items {
        sw := Min(it.sw, cols), sh := it.sh
        r := 0, col := 0, found := false
        while !found {                                 ; first free spot, row by row
            col := 0
            while (col + sw <= cols) {
                free := true
                Loop sh {
                    rr := r + A_Index - 1
                    Loop sw
                        if occ.Has(rr "," (col + A_Index - 1))
                            free := false
                }
                if free {
                    found := true
                    break
                }
                col++
            }
            if !found
                r++
        }
        Loop sh {
            rr := r + A_Index - 1
            Loop sw
                occ[rr "," (col + A_Index - 1)] := true
        }
        rows := Max(rows, r + sh)
        tx := x + Round(col * (w + gap) / cols)
        tww := Round((col + sw) * (w + gap) / cols) - Round(col * (w + gap) / cols) - gap
        ty := y0 + 30 + r * (uh + gap), th := sh * uh + (sh - 1) * gap
        if (it.id = "") {                              ; "+ Add tile"
            TileBgPic(g, list, tx, ty, tww, th)
            g.SetFont("s10 w400 c" UI_DIM, "Segoe UI")
            add := g.AddText("x" (tx + 6) " y" (ty + 6) " w" (tww - 12) " h" (th - 12) " Center +0x200 +0x100 Background" UI_PANEL, "+  Add tile")
            add.OnEvent("Click", (*) => SetTimer(() => TileAddMenu(), -10))
            list.Push(add)
        } else {
            TileBgPic(g, list, tx, ty, tww, th)
            MNU.tileRects.Push({id: it.id, x: tx, y: ty, w: tww, h: th})
            d := TILE_DEFS[it.id]
            c.name := d.name, c.idx := i
            try {
                if TileMetrics(it.id).Length                ; metrics chosen: the chosen chart type
                    TileChartDraw(g, list, tx, ty, tww, th, c, it.id)
                else
                    (d.draw).Call(g, list, tx, ty, tww, th, c)   ; none: the tile's built-in drawing
            }
            if MNU.custom
                TileControls(g, list, tx, ty, tww, i, ids.Length)
            else {                                     ; "•••" button: same menu as right-click
                g.SetFont("s8 w700 c" UI_DIM, "Segoe UI")
                more := g.AddText("x" (tx + tww - 32) " y" (ty + 4) " w26 h22 Center +0x200 +0x100 Background" UI_PANEL, "•••")
                more.OnEvent("Click", TileMenuFn(it.id))
                list.Push(more)
                if !IsObject(MNU.tourMore)             ; the first tile's button, for the quick tour
                    MNU.tourMore := more
            }
        }
    }
    if IsObject(MNU.palCtl)                            ; "Unloaded since last time" is on screen: keep it ticking
        SetTimer(PalTick, 1000)
    return 30 + rows * (uh + gap) - gap
}

; ---- live pallet tile ("Unloaded since last time") ----
; [runtime] pallets_last = the pallet total when the menu was last opened. MNU.palBase = that value
; as it was at THIS open, so the tile shows: pallets now - pallets at the previous open.
PalOpenMark() {
    cur := StatGet("pallets"), last := ""
    try last := IniRead(INI_FILE, "runtime", "pallets_last", "")
    MNU.palBase := IsInteger(last) ? Integer(last) : cur
    try IniWrite(cur, INI_FILE, "runtime", "pallets_last")
}

PalCount() => (MNU.palBase < 0) ? 0 : Max(0, StatGet("pallets") - MNU.palBase)

TileSinceLast(g, list, x, y, w, h, c) {
    TileLabel(g, list, x, y, w, c)
    TileValue(g, list, x, y + 27, w, Thou(PalCount()))
    MNU.palCtl := list[list.Length]                    ; PalTick updates this text, no rebuild
    TileSub(g, list, x + 10, y + 64, w - 20, "the forklift never clocks out")
}

PalTick() {
    try {
        if (!IsObject(MNU.gui) || !IsObject(MNU.palCtl)) {
            SetTimer(PalTick, 0)
            return
        }
        if (MNU.tab != "home")                         ; other tab shown: nothing to update
            return
        v := Thou(PalCount())
        if (MNU.palCtl.Value != v)
            MNU.palCtl.Value := v
    } catch
        SetTimer(PalTick, 0)
}

; ---- themed pop-up menu (HkMenu) ----
; Replaces the native Menu() on the dashboard. NOT blocking: timers keep running; the chosen callback runs
; ~10 ms after the menu has closed. Each level is one small window holding ONE picture (GDI+, redrawn on
; hover); a 30 ms timer (HkTick) handles hover, clicks, clicking outside and the app losing focus.
; items = [{t: "label", fn: callback, chk: true, dis: true, sep: true, sub: [items...], ico: "line" or "sw:RRGGBB"}]
; x, y = screen pixels (default: the mouse). Keys: Up/Down/Left/Right/Enter/Esc, wheel scrolls a long list.
HkOpen(*) => HKM.lv.Length > 0

HkMenu(items, x := "", y := "") {
    HkClose()
    if !items.Length
        return
    if (x = "" || y = "") {
        x := CursorX(), y := CursorY()                 ; screen pixels (MouseGetPos is window-relative here)
    }
    HkKeysOn()
    HKM.down := GetKeyState("LButton", "P") || GetKeyState("RButton", "P")   ; the click that opened us doesn't count
    HKM.mx := CursorX(), HKM.my := CursorY()
    HkLevel(items, x, y, "")
    SetTimer(HkTick, 30)
}

HkKeysOn() {
    if HKM.keys
        return
    HKM.keys := true
    HotIf(HkOpen)                                      ; only while a pop-up menu is open
    for key in ["Esc", "Up", "Down", "Left", "Right", "Enter", "NumpadEnter"]
        try Hotkey(key, HkKey.Bind(key), "On")
    for key in ["WheelUp", "WheelDown"]
        try Hotkey(key, HkWheel.Bind(key), "On")
    HotIf()
}

; Builds, measures and shows one level at x, y (flipX = the parent's left edge, used if it doesn't fit on the right).
HkLevel(items, x, y, flipX) {
    norm := []
    for it in items {
        o := {t: "", fn: "", chk: false, dis: false, sep: false, sub: "", ico: ""}
        for p in ["t", "fn", "chk", "dis", "sep", "sub", "ico"]
            if it.HasProp(p)
                o.%p% := it.%p%
        o.t := StrReplace(o.t, "&&", "&")              ; (the old Menu() labels used && for a literal &)
        norm.Push(o)
    }
    k := A_ScreenDPI / 96
    hasIco := false, maxLen := 0
    for it in norm {
        if it.ico != ""
            hasIco := true
        if !it.sep
            maxLen := Max(maxLen, StrLen(it.t))
    }
    w := Max(150, Round(maxLen * 7.1) + (hasIco ? 24 : 0) + 58)
    rows := [], yy := 5
    for it in norm {
        h := it.sep ? 9 : 26
        rows.Push({y: yy, h: h}), yy += h
    }
    total := yy + 5
    scr := ScreenAt(x, y)                              ; [left, top, right, bottom] of that screen's work area
    viewH := Min(total, Floor((scr[4] - scr[2] - 12) / k))
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000" (IsObject(MNU.gui) ? " +Owner" MNU.gui.Hwnd : ""))   ; no-activate: clicks don't take focus
    g.BackColor := UI_PANEL
    g.MarginX := 0
    g.MarginY := 0
    L := {g: g, pic: "", items: norm, rows: rows, w: w, viewH: viewH, total: total, k: k, x: 0, y: 0, pw: 0, ph: 0
        , sel: 0, open: 0, sy: 0, hbm: 0, pendRow: 0, pendT: 0, hasIco: hasIco}
    L.pic := g.AddText("x0 y0 w" w " h" viewH " +0xE")     ; SS_BITMAP: an empty picture box; the image is set only via HkSetImg
    HkSetImg(L, HkRender(L))
    Rounded(g.Hwnd)
    g.Show("Hide w" w " h" viewH)
    g.GetPos(, , &pw, &ph)
    px := x, py := y
    if (px + pw > scr[3])                              ; no room on the right: open to the left of the parent (or push in)
        px := (flipX != "") ? flipX - pw + Round(4 * k) : scr[3] - pw
    if (px < scr[1])
        px := scr[1]
    if (py + ph > scr[4])
        py := scr[4] - ph
    if (py < scr[2])
        py := scr[2]
    L.x := px, L.y := py, L.pw := pw, L.ph := ph
    g.Show("NA x" px " y" py)
    HKM.lv.Push(L)
    return L
}

; Draws a level: panel, border, rows (hover highlight, tick, icon, label, submenu arrow). Returns an HBITMAP.
HkRender(L) {
    bg := UI_PANEL, dimC := UI_DIM, txtC := UI_TEXT, w := L.w, h := L.viewH
    cv := GdipCanvas(w, h, bg), gfx := cv.gfx
    tx := {gfx: gfx, ff: 0, sf: []}, err := ""
    argb := (hex, a := 255) => (a << 24) | Integer("0x" hex)
    try {
        DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", gfx, "Float", cv.k, "Float", cv.k, "Int", 0)
        DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", gfx, "Int", 4)
        ff := 0
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI", "Ptr", 0, "Ptr*", &ff)
        tx.ff := ff
        Loop 3 {
            sf := 0
            DllCall("gdiplus\GdipCreateStringFormat", "Int", 0x1000, "Int", 0, "Ptr*", &sf)
            DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", sf, "Int", A_Index - 1)
            DllCall("gdiplus\GdipSetStringFormatLineAlign", "Ptr", sf, "Int", 1)
            DllCall("gdiplus\GdipSetStringFormatTrimming", "Ptr", sf, "Int", 3)
            tx.sf.Push(sf)
        }
        edge := Mix(dimC, bg, 0.45)                    ; 1 px border
        for ln in [[0, 0.5, w, 0.5], [0, h - 0.5, w, h - 0.5], [0.5, 0, 0.5, h], [w - 0.5, 0, w - 0.5, h]]
            GdipSeg(gfx, argb(edge), 1, ln[1], ln[2], ln[3], ln[4])
        hot := Mix(UI_ACCENT, bg, 0.26)
        txtX := L.hasIco ? 50 : 30
        for i, it in L.items {
            ry := L.rows[i].y - L.sy, rh := L.rows[i].h
            if (ry + rh < 0 || ry > h)
                continue
            if it.sep {
                GdipSeg(gfx, argb(dimC, 70), 1, 12, ry + rh / 2, w - 12, ry + rh / 2)
                continue
            }
            if ((i = L.sel || i = L.open) && !it.dis)
                HkRRect(gfx, argb(hot), 4, ry + 1, w - 8, rh - 2, 6)
            col := it.dis ? Mix(dimC, bg, 0.6) : txtC
            if it.chk {                                ; tick
                GdipSeg(gfx, argb(UI_ACCENT), 2, 9, ry + rh / 2, 12.5, ry + rh / 2 + 3.5)
                GdipSeg(gfx, argb(UI_ACCENT), 2, 12.5, ry + rh / 2 + 3.5, 19, ry + rh / 2 - 4)
            }
            if (it.ico != "")
                HkIcon(tx, it.ico, 28, ry + (rh - 16) / 2, it.dis ? dimC : txtC, dimC, bg, hot)
            GdipTxt(tx, it.t, txtX, ry, w - txtX - 22, rh, col, 12.5, false, 0)
            if IsObject(it.sub) {                      ; submenu arrow
                GdipSeg(gfx, argb(col), 1.6, w - 17, ry + rh / 2 - 4, w - 12.5, ry + rh / 2)
                GdipSeg(gfx, argb(col), 1.6, w - 12.5, ry + rh / 2, w - 17, ry + rh / 2 + 4)
            }
        }
    } catch as e
        err := e
    for sf in tx.sf
        DllCall("gdiplus\GdipDeleteStringFormat", "Ptr", sf)
    if tx.ff
        DllCall("gdiplus\GdipDeleteFontFamily", "Ptr", tx.ff)
    if err {
        DllCall("gdiplus\GdipDeleteGraphics", "Ptr", cv.gfx)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", cv.bmp)
        throw err
    }
    return GdipFinish(cv, bg)
}

HkRRect(gfx, argb, x, y, w, h, r) {
    path := 0, br := 0, d := 2 * r
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y, "Float", d, "Float", d, "Float", 180, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + w - d, "Float", y, "Float", d, "Float", d, "Float", 270, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + w - d, "Float", y + h - d, "Float", d, "Float", d, "Float", 0, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y + h - d, "Float", d, "Float", d, "Float", 90, "Float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", &br)
    DllCall("gdiplus\GdipFillPath", "Ptr", gfx, "Ptr", br, "Ptr", path)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
}

; Polyline of [x, y] points (offset by ox, oy).
HkPoly(gfx, argb, pw, pts, ox, oy) {
    Loop pts.Length - 1
        GdipSeg(gfx, argb, pw, ox + pts[A_Index][1], oy + pts[A_Index][2], ox + pts[A_Index + 1][1], oy + pts[A_Index + 1][2])
}

; A 16 x 16 icon at x, y: a tiny preview of a chart type ("line", "col", ...) or a colour swatch ("sw:RRGGBB").
HkIcon(tx, key, x, y, col, dimC, bg, hot) {
    gfx := tx.gfx, c := 0xFF000000 | Integer("0x" col), d := (0x99 << 24) | Integer("0x" dimC)
    if (SubStr(key, 1, 3) = "sw:") {
        HkRRect(gfx, 0xFF000000 | Integer("0x" SubStr(key, 4)), x + 1, y + 1, 14, 14, 4)
        return
    }
    switch key {
    case "num":
        GdipTxt(tx, "12", x - 3, y, 22, 16, col, 12, true, 1)
    case "line":
        HkPoly(gfx, c, 1.8, [[0, 12], [5, 6], [9, 9], [15, 2]], x, y)
    case "multi":
        HkPoly(gfx, d, 1.8, [[0, 5], [5, 11], [10, 4], [15, 9]], x, y)
        HkPoly(gfx, c, 1.8, [[0, 13], [5, 6], [9, 9], [15, 2]], x, y)
    case "col":
        for i, hh in [7, 11, 5, 14]
            GdipShape(gfx, c, x + (i - 1) * 4, y + 15 - hh, 3, hh)
    case "bar":
        for i, ww in [14, 9, 12]
            GdipShape(gfx, c, x, y + 1 + (i - 1) * 5, ww, 3)
    case "pie":
        GdipShape(gfx, d, x, y, 15, 15, "e")
        pb := 0
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", c, "Ptr*", &pb)
        DllCall("gdiplus\GdipFillPie", "Ptr", gfx, "Ptr", pb, "Float", x, "Float", y, "Float", 15, "Float", 15, "Float", -90, "Float", 250)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", pb)
        GdipShape(gfx, 0xFF000000 | Integer("0x" bg), x + 4.5, y + 4.5, 6, 6, "e")
    case "area":
        pts := Buffer(8 * 6), br := 0
        for i, pt in [[0, 12], [5, 6], [9, 9], [15, 2], [15, 15], [0, 15]]
            NumPut("Float", x + pt[1], "Float", y + pt[2], pts, (i - 1) * 8)
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", (0x70 << 24) | Integer("0x" col), "Ptr*", &br)
        DllCall("gdiplus\GdipFillPolygon2", "Ptr", gfx, "Ptr", br, "Ptr", pts, "Int", 6)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
        HkPoly(gfx, c, 1.8, [[0, 12], [5, 6], [9, 9], [15, 2]], x, y)
    case "heat":
        for r in [0, 1, 2]
            for q in [0, 1, 2]
                GdipShape(gfx, ((40 + Mod(r * 3 + q * 5, 7) * 30) << 24) | Integer("0x" col), x + q * 5.3, y + r * 5.3, 4.6, 4.6)
    case "stack":
        for i, p2 in [[5, 4], [8, 5], [4, 3], [9, 6]] {
            GdipShape(gfx, c, x + (i - 1) * 4, y + 15 - p2[1], 3, p2[1])
            GdipShape(gfx, d, x + (i - 1) * 4, y + 15 - p2[1] - p2[2], 3, p2[2])
        }
    case "total":
        GdipTxt(tx, "Σ", x - 3, y - 1, 22, 17, col, 14, true, 1)
    case "pace":
        HkPoly(gfx, d, 1.6, [[0, 12], [5, 9], [10, 6], [15, 3]], x, y)
        HkPoly(gfx, c, 1.8, [[0, 14], [4, 10], [8, 9], [12, 4]], x, y)
    case "wow":
        HkPoly(gfx, d, 1.6, [[0, 4], [4, 9], [8, 6], [12, 11], [15, 8]], x, y)
        HkPoly(gfx, c, 1.8, [[0, 11], [4, 5], [8, 8], [12, 3]], x, y)
    case "reach":
        GdipTxt(tx, "%", x - 3, y, 22, 16, col, 13, true, 1)
    }
}

; ~30 ms: close on a click outside / another app in front; hover highlight; delayed submenu open / close.
HkTick() {
    if !HkOpen() {
        SetTimer(HkTick, 0)
        return
    }
    try {
        a := WinExist("A")
        if (a && WinGetPID("ahk_id " a) != ProcessExist())     ; another program got the focus
            return HkClose()
        mx := CursorX(), my := CursorY()
        down := GetKeyState("LButton", "P") || GetKeyState("RButton", "P")
        pressed := down && !HKM.down
        HKM.down := down
        moved := (mx != HKM.mx || my != HKM.my)
        HKM.mx := mx, HKM.my := my
        li := HkLevelAt(mx, my)
        if pressed {
            if !li
                return HkClose()                       ; click outside: closes every level
            return HkClickAt(li, my)
        }
        if (li && moved) {
            L := HKM.lv[li], ri := HkRowAt(L, my)
            Loop li - 1 {                              ; the mouse reached this level: parents stop waiting, keep their open row lit
                P := HKM.lv[A_Index], P.pendRow := 0
                if (P.open && P.sel != P.open)
                    P.sel := P.open, HkRedraw(P)
            }
            if (ri && !L.items[ri].sep && ri != L.sel) {
                L.sel := ri, L.pendRow := ri, L.pendT := A_TickCount
                HkRedraw(L)
            }
        }
        for i, L in HKM.lv {
            if (L.pendRow && A_TickCount - L.pendT >= 220 && L.sel = L.pendRow) {
                row := L.pendRow, L.pendRow := 0
                if (L.open != row && i < HKM.lv.Length)
                    HkCloseAbove(i)
                if (L.open != row && IsObject(L.items[row].sub) && !L.items[row].dis)
                    HkOpenSub(i, row)
                break                                  ; (the level list may have changed)
            }
        }
    }
}

HkLevelAt(mx, my) {
    i := HKM.lv.Length
    while (i >= 1) {
        L := HKM.lv[i]
        if (mx >= L.x && mx < L.x + L.pw && my >= L.y && my < L.y + L.ph)
            return i
        i--
    }
    return 0
}

HkRowAt(L, my) {
    ly := (my - L.y) / L.k + L.sy
    for i, r in L.rows
        if (ly >= r.y && ly < r.y + r.h)
            return i
    return 0
}

HkClickAt(li, my) {
    L := HKM.lv[li], ri := HkRowAt(L, my)
    if (!ri || L.items[ri].sep || L.items[ri].dis)
        return
    it := L.items[ri]
    if IsObject(it.sub) {
        HkCloseAbove(li)
        L.sel := ri
        HkOpenSub(li, ri)
        return
    }
    HkPick(it)
}

; Opens the submenu of row `row` in level i, to the right of it.
HkOpenSub(i, row) {
    L := HKM.lv[i], it := L.items[row]
    if !(IsObject(it.sub) && it.sub.Length)
        return
    HkCloseAbove(i)
    L.open := row
    HkRedraw(L)
    HkLevel(it.sub, L.x + L.pw - Round(4 * L.k), L.y + Round((L.rows[row].y - L.sy - 5) * L.k), L.x)
}

; Closes every level deeper than i.
HkCloseAbove(i) {
    while (HKM.lv.Length > i)
        HkDrop(HKM.lv.Pop())
    if (i >= 1 && i <= HKM.lv.Length && HKM.lv[i].open) {
        HKM.lv[i].open := 0
        HkRedraw(HKM.lv[i])
    }
}

; The only way an image gets into a level: STM_SETIMAGE. We always free the handle it returns; if the control
; made its own copy (STM_GETIMAGE differs), ours is freed right away.
HkSetImg(L, hbm) {
    old := 0
    try old := SendMessage(0x172, 0, hbm, L.pic.Hwnd)
    if (old && old != hbm)
        DllCall("DeleteObject", "Ptr", old)
    cur := 0
    try cur := SendMessage(0x173, 0, 0, L.pic.Hwnd)    ; STM_GETIMAGE
    if (cur != hbm) {
        DllCall("DeleteObject", "Ptr", hbm)
        hbm := 0
    }
    L.hbm := hbm
}

HkDrop(L) {
    try {
        old := SendMessage(0x172, 0, 0, L.pic.Hwnd)    ; take the picture out and free it
        if old
            DllCall("DeleteObject", "Ptr", old)
    }
    L.hbm := 0
    try L.g.Destroy()
}

HkClose() {
    SetTimer(HkTick, 0)
    while HKM.lv.Length
        HkDrop(HKM.lv.Pop())
}

; Runs the item's callback after the menu is gone.
HkPick(it) {
    fn := it.fn
    HkClose()
    if IsObject(fn)
        SetTimer(() => fn.Call(), -10)
}

HkRedraw(L) {
    try {
        HkSetImg(L, HkRender(L))
        L.pic.Redraw()
    }
}

; Keyboard: Up / Down move (skipping separators and greyed items), Right / Enter open a submenu or pick, Left goes back, Esc closes.
HkKey(name, *) {
    n := HKM.lv.Length
    if !n
        return
    L := HKM.lv[n]
    if (name = "Esc")
        return HkClose()
    if (name = "Up" || name = "Down")
        return HkMove(L, name = "Down" ? 1 : -1)
    if (name = "Left") {
        if (n > 1)
            HkCloseAbove(n - 1)
        return
    }
    if (!L.sel || L.sel > L.items.Length)
        return
    it := L.items[L.sel]
    if it.dis || it.sep
        return
    if IsObject(it.sub) {                              ; Right / Enter on a submenu row: open it and select its first item
        HkOpenSub(n, L.sel)
        if (HKM.lv.Length > n)
            HkMove(HKM.lv[n + 1], 1)
        return
    }
    if (name = "Enter" || name = "NumpadEnter")
        HkPick(it)
}

HkMove(L, dir) {
    cnt := L.items.Length, idx := L.sel
    Loop cnt {
        idx += dir
        if (idx < 1)
            idx := cnt
        else if (idx > cnt)
            idx := 1
        if (!L.items[idx].sep && !L.items[idx].dis)
            break
    }
    if (L.items[idx].sep || L.items[idx].dis)
        return
    L.sel := idx, L.pendRow := 0
    r := L.rows[idx]
    if (r.y - L.sy < 0)                                ; keep the row in view on a scrolling list
        L.sy := Max(0, r.y - 5)
    else if (r.y + r.h - L.sy > L.viewH)
        L.sy := Min(L.total - L.viewH, r.y + r.h - L.viewH + 5)
    HkRedraw(L)
}

HkWheel(key, *) {
    li := HkLevelAt(HKM.mx, HKM.my)
    if !li
        li := HKM.lv.Length
    if !li
        return
    L := HKM.lv[li]
    if (L.total <= L.viewH)
        return
    L.sy := Max(0, Min(L.total - L.viewH, L.sy + (key = "WheelDown" ? 52 : -52)))
    HkRedraw(L)
}

; ---- dashboard templates ----
; [home] holds the live layout (tiles, size_<id>, type_/metrics_/range_/color_ keys). Applying a
; template copies the current [home] into [mylayout] first (unless it already is a template).
TemplatesMenu() {
    cur := StrJoin(TilesGet(), ","), items := []
    for t in TILE_TEMPLATES {
        if (A_Index = 4)
            items.Push({sep: true})                    ; the first three, then the picture-heavy ones
        items.Push({t: t.name, fn: TemplateFn(t.code), chk: (t.tiles = cur)})
    }
    items.Push({sep: true})
    mine := ""
    try mine := IniRead(INI_FILE, "mylayout", "tiles", "")
    items.Push({t: "My layout  (restore)", fn: (*) => MyLayoutRestore(), dis: (mine = "")})
    items.Push({sep: true})
    items.Push({t: "Last week's recap", fn: (*) => SetTimer(() => RecapWeekly(true), -20)})
    HkMenu(items)
}

TemplateFn(code) => (*) => SetTimer(() => TemplateApply(code), -20)

TemplateApply(code) {
    tpl := ""
    for t in TILE_TEMPLATES
        if (t.code = code)
            tpl := t
    if !IsObject(tpl)
        return
    cur := StrJoin(TilesGet(), ",")
    isTpl := false
    for t in TILE_TEMPLATES
        if (t.tiles = cur)
            isTpl := true
    for old in OLD_TEMPLATE_TILES
        if (old = cur)
            isTpl := true
    for old in PREV_TEMPLATE_TILES
        if (old = cur)
            isTpl := true
    if !isTpl
        MyLayoutSave()
    ids := StrSplit(tpl.tiles, ",")
    keys := []
    try for line in StrSplit(IniRead(INI_FILE, "home"), "`n", "`r")
        if (p := InStr(line, "="))
            keys.Push(SubStr(line, 1, p - 1))
    for k in keys                                      ; clear per-tile overrides of the template's tiles: presets apply again
        for id in ids
            if (k = "type_" id || k = "metrics_" id || k = "range_" id || k = "size_" id || SubStr(k, 1, StrLen("color_" id "_")) = "color_" id "_")
                try IniDelete(INI_FILE, "home", k)
    for id in ids {
        d := TILE_DEFS[id]
        try IniWrite(d.HasProp("size") ? d.size : (d.wide ? "w" : "s"), INI_FILE, "home", "size_" id)
    }
    TilesSave(ids)
    SetTimer(() => ShowMenu(true), -30)
}

MyLayoutSave() {
    try IniDelete(INI_FILE, "mylayout")
    try for line in StrSplit(IniRead(INI_FILE, "home"), "`n", "`r")
        if ((p := InStr(line, "=")) && SubStr(line, 1, p - 1) != "tiles")
            IniWrite(SubStr(line, p + 1), INI_FILE, "mylayout", SubStr(line, 1, p - 1))
    try IniWrite(StrJoin(TilesGet(), ","), INI_FILE, "mylayout", "tiles")
}

MyLayoutRestore() {
    mine := ""
    try mine := IniRead(INI_FILE, "mylayout", "tiles", "")
    if (mine = "")
        return
    lines := []
    try for line in StrSplit(IniRead(INI_FILE, "mylayout"), "`n", "`r")
        if (InStr(line, "="))
            lines.Push(line)
    try IniDelete(INI_FILE, "home")
    for line in lines {
        p := InStr(line, "=")
        try IniWrite(SubStr(line, p + 1), INI_FILE, "home", SubStr(line, 1, p - 1))
    }
    SetTimer(() => ShowMenu(true), -30)
}

; Rounded tile background (GDI+, opaque: corners are the window colour).
TileBgPic(g, list, x, y, w, h) {
    try
        list.Push(g.AddPicture("x" x " y" y " w" w " h" h, "HBITMAP:" TileBg(w, h)))
    catch
        list.Push(g.AddText("x" x " y" y " w" w " h" h " Background" UI_PANEL))
}

TileBg(wLog, hLog) {
    cv := GdipCanvas(wLog, hLog, UI_BG), k := cv.k, w := cv.w, h := cv.h, gfx := cv.gfx
    d := 2 * Min(10 * k, w / 2, h / 2), path := 0, br := 0
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", 0, "Float", 0, "Float", d, "Float", d, "Float", 180, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", w - d - 1, "Float", 0, "Float", d, "Float", d, "Float", 270, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", w - d - 1, "Float", h - d - 1, "Float", d, "Float", d, "Float", 0, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", 0, "Float", h - d - 1, "Float", d, "Float", d, "Float", 90, "Float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF000000 | Integer("0x" UI_PANEL), "Ptr*", &br)
    DllCall("gdiplus\GdipFillPath", "Ptr", gfx, "Ptr", br, "Ptr", path)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    return GdipFinish(cv, UI_BG)
}

; ---- tile size + right-click menu ----
TileSizeGet(id) {
    raw := ""
    try raw := IniRead(INI_FILE, "home", "size_" id, "")
    d := TILE_DEFS[id]
    return TILE_SIZES.Has(raw) ? raw : (d.HasProp("size") ? d.size : (d.wide ? "w" : "s"))
}

TileSizeSet(id, code) {
    try IniWrite(code, INI_FILE, "home", "size_" id)
    SetTimer(() => ShowMenu(true), -30)
}
TileSizeFn(id, code) => (*) => TileSizeSet(id, code)

; Right-click on the Home tab: find the tile under the mouse and open its menu.
HomeContextMenu(*) {
    try {
        if (MNU.tab != "home" || !IsObject(MNU.cg))
            return
        pt := Buffer(8, 0)
        DllCall("GetCursorPos", "Ptr", pt)
        DllCall("ScreenToClient", "Ptr", MNU.cg.Hwnd, "Ptr", pt)
        k := A_ScreenDPI / 96, px := NumGet(pt, 0, "Int") / k, py := NumGet(pt, 4, "Int") / k
        for r in MNU.tileRects
            if (px >= r.x && px < r.x + r.w && py >= r.y && py < r.y + r.h)
                return TileMenu(r.id)
    }
}

TileMenuFn(id) => (*) => TileMenu(id)

; ---- per-tile chart settings, all in [home]: type_<id>, metrics_<id> (comma list),
; range_<id>, color_<id>_<metric with non-word chars as _>. Metric ids: "c:<daily
; category>" (pod, rep, ...) or "k:<hotkey key>" (per-key counts). Step 3 charts read
; these through TileType / TileMetrics / TileRange / TileColor and TileMetricSeries.
; (the TILE_CHART_TYPES / TILE_CATS / TILE_RANGES / TILE_COLORS lists are next to TILE_SIZES)
TileCfg(name, id, def := "") {
    raw := "~unset~"
    try raw := IniRead(INI_FILE, "home", name "_" id, "~unset~")
    if (raw != "~unset~" && !(raw = "" && TILE_PRESETS.Has(name "_" id)))     ; saved "" on a preset tile = use the preset
        return raw
    return TILE_PRESETS.Has(name "_" id) ? TILE_PRESETS[name "_" id] : def     ; nothing saved: the tile's preset (defaults only)
}
TileCfgSet(name, id, val) {
    try IniWrite(val, INI_FILE, "home", name "_" id)
    SetTimer(() => ShowMenu(true), -30)
}
TileCfgFn(name, id, val) => (*) => TileCfgSet(name, id, val)

TileType(id) {
    t := TileCfg("type", id)
    for p in TILE_CHART_TYPES
        if (p[1] = t)
            return t
    return "num"
}
TileRange(id) {
    r := TileCfg("range", id)
    for p in TILE_RANGES
        if (p[1] = r)
            return r
    return "7"
}
TileMetrics(id) {
    s := TileCfg("metrics", id)
    out := []
    for v in StrSplit(s, ",")
        if RegExMatch(v, "^(?:[ck]:|cum:c:|x:)\S+$")       ; c: category, k: hotkey, cum:c: running total, x: special (x:reach)
            out.Push(v)
    return out
}
TileColorKey(id, metric) => id "_" RegExReplace(metric, "\W", "_")   ; -> color_<id>_c_pod
TileColor(id, metric, n := 1) {                        ; n = position, only picks the default colour
    c := TileCfg("color", TileColorKey(id, metric))
    if (c = "")
        c := TILE_COLORS[Mod(n - 1, TILE_COLORS.Length) + 1][2]
    if (c != "accent" && c != "good" && c != "gold" && !RegExMatch(c, "^[0-9A-Fa-f]{6}$"))      ; bad value in the ini: default colour
        c := TILE_COLORS[Mod(n - 1, TILE_COLORS.Length) + 1][2]
    return (c = "accent") ? UI_ACCENT : (c = "good") ? UI_GOOD : (c = "gold") ? UI_GOLD : c
}
TileMetricToggle(id, metric) {
    cur := TileMetrics(id), out := [], had := false
    special := (m) => (m = "x:wdavg" || m = "x:savedby")     ; these two have their own points: never mixed with other metrics
    for v in cur {
        if (v = metric)
            had := true
        else if !(special(v) || special(metric))
            out.Push(v)
    }
    if !had
        out.Push(metric)
    TileCfgSet("metrics", id, StrJoin(out, ","))
}
TileMetricFn(id, metric) => (*) => TileMetricToggle(id, metric)
TileColorFn(id, metric, hex) => (*) => TileCfgSet("color", TileColorKey(id, metric), hex)

; Friendly name of a metric id ("k:eta" -> "ETA request" from HELP_ROWS, else the raw key).
TileMetricName(metric) {
    if (SubStr(metric, 1, 4) = "cum:")
        return "Running " StrLower(TileMetricName(SubStr(metric, 5)))
    if (metric = "x:reach")
        return "Reach rate (%)"
    if (metric = "x:otherrep")
        return "Other replies"
    if (metric = "x:wdavg")
        return "Actions per weekday (avg)"
    if (metric = "x:savedby")
        return "Time saved per hotkey"
    kind := SubStr(metric, 1, 1), key := SubStr(metric, 3)
    if (kind = "c") {
        for p in TILE_CATS
            if (p[1] = key)
                return p[2]
        return key
    }
    if (key = "money")
        return "Detention requests"
    for row in HELP_ROWS
        if (row[1] = "@" key && row.Length >= 2)
            return StrReplace(row[2], "&", "&&")       ; "&&" = a literal & in a menu label
    return key
}

; Unique menu label: friendly name, plus "(key)" for per-key metrics.
TileMetricLabel(metric) {
    nm := TileMetricName(metric)
    return (SubStr(metric, 1, 2) = "k:" && nm != SubStr(metric, 3)) ? nm "  (" SubStr(metric, 3) ")" : nm
}

; The whole [daily] section as a Map (key -> value). Read it once per render, pass to TileMetricSeries.
TileDailyMap() {
    mp := Map()
    try for line in StrSplit(IniRead(INI_FILE, "daily"), "`n", "`r")
        if (p := InStr(line, "="))
            mp[SubStr(line, 1, p - 1)] := SubStr(line, p + 1)
    return mp
}

; Central data function (the older TileSeries below is the legacy tile helper): daily values of a
; metric, oldest -> newest. range = "1", "7", "30" or "all" (35 days). Reads [daily]
; "<day>_<category>" or "<day>_k_<key>"; missing days are 0. daily = optional TileDailyMap().
TileMetricSeries(metric, range := "7", daily := "") {
    if !IsObject(daily)
        daily := TileDailyMap()
    if (SubStr(metric, 1, 4) = "cum:") {                 ; running total of another metric over the range
        out := TileMetricSeries(SubStr(metric, 5), range, daily), rsum := 0
        for i, v in out
            rsum += v, out[i] := rsum
        return out
    }
    if (metric = "x:otherrep") {                       ; replies that were not calls: <day>_rep - <day>_call
        a := TileMetricSeries("c:rep", range, daily), b := TileMetricSeries("c:call", range, daily)
        for i, v in a
            a[i] := Max(0, v - b[i])
        return a
    }
    if (metric = "x:wdavg")                            ; Mon-Fri: actions per weekday, averaged over the last 4 weeks
        return WeekdayStats("c:all", 28, daily, true)
    if (metric = "x:savedby") {                        ; seconds saved per hotkey (top 6), biggest first
        out := []
        for r in SavedByData(range, daily)
            out.Push(r.v)
        return out
    }
    if (range = "m")                                   ; this month so far
        range := Integer(A_DD)
    n := (range = "all") ? 35 : Max(1, Integer(range)), out := []
    if (metric = "x:reach") {                          ; answered / (answered + no answer) in %, 0 on days without calls
        Loop n
            out.Push(Max(0, ReachDay(daily, FormatTime(DateAdd(A_Now, A_Index - n, "Days"), "yyyyMMdd"))))
        return out
    }
    key := (SubStr(metric, 1, 1) = "k" ? "k_" : "") SubStr(metric, 3)
    if (metric = "c:all")                              ; all actions: the bare "<day>" key
        key := ""
    Loop n {
        day := FormatTime(DateAdd(A_Now, A_Index - n, "Days"), "yyyyMMdd")
        v := 0
        try v := Number(daily.Get(day (key = "" ? "" : "_" key), 0))
        if (A_Index = n && (metric = "c:s" || metric = "c:money"))     ; today: never less than the live totals
            v := Max(v, PeriodGet("today", metric = "c:s" ? "saved" : "money"))
        out.Push(v)
    }
    return out
}

; Reach rate of one day in %: calls answered (k_confirm) / (answered + no answer (k_noanswer)). -1 = no calls that day.
ReachDay(daily, day) {
    ok := IniNum(daily, day "_k_confirm"), na := IniNum(daily, day "_k_noanswer")
    return (ok + na > 0) ? Round(100 * ok / (ok + na)) : -1
}

; Mon-Fri values of a metric over the last `days` days: per-weekday sums, or (avg) the average of the
; days that had any data. Returns 5 numbers (Mon..Fri).
WeekdayStats(metric, days, daily, avg := false) {
    sr := TileMetricSeries(metric, days, daily), sum := [0, 0, 0, 0, 0], cnt := [0, 0, 0, 0, 0]
    for i, v in sr {
        idx := Mod(Integer(FormatTime(DateAdd(A_Now, i - days, "Days"), "WDay")) + 5, 7) + 1     ; Mon = 1 ... Sun = 7
        if (idx > 5)
            continue
        sum[idx] += v, cnt[idx] += (v > 0) ? 1 : 0
    }
    if avg
        for i, v in sum
            sum[i] := cnt[i] ? Round(v / cnt[i]) : 0
    return sum
}

; Calendar-week sums of a metric: the last 5 weeks (4 before this one, then this week so far), oldest first.
; Returns {vals, xl}: xl = the Monday of each week as M/d, "This wk" for the current one.
WeekSums(metric, daily) {
    sr := TileMetricSeries(metric, 35, daily), sinceMon := Mod(Integer(A_WDay) + 5, 7)
    vals := [], xl := []
    Loop 5 {
        wk := 5 - A_Index, s := 0                      ; 4 = oldest ... 0 = this week
        Loop 7 {
            d := sinceMon + 7 * wk - (A_Index - 1)     ; days ago
            if (d >= 0 && d <= 34)
                s += sr[35 - d]
        }
        vals.Push(s), xl.Push(wk = 0 ? "This wk" : FormatTime(DateAdd(A_Now, -(sinceMon + 7 * wk), "Days"), "M/d"))
    }
    return {vals: vals, xl: xl}
}

; Seconds saved per hotkey over the range (count x SAVE_SECONDS), top 6, biggest first: [{key, v}].
SavedByData(rng, daily) {
    rng := String(rng), n := (rng = "all") ? 35 : (rng = "m") ? Integer(A_DD) : Integer(rng)
    rows := [], out := []
    for key, secs in SAVE_SECONDS {
        cnt := 0
        Loop n
            cnt += IniNum(daily, FormatTime(DateAdd(A_Now, A_Index - n, "Days"), "yyyyMMdd") "_k_" key)
        if (cnt > 0)
            rows.Push({key: key, v: cnt * secs})
    }
    Loop Min(6, rows.Length) {
        bi := 1
        for i, r in rows
            if (r.v > rows[bi].v)
                bi := i
        out.Push(rows.RemoveAt(bi))
    }
    return out
}

; One tile's menu (right-click or the "•••" button).
TileMenu(id) {
    m := [], cur := TileSizeGet(id)                    ; (themed pop-up: HkMenu; same entries as the old Menu())

    tm := [], ct := TileType(id)                       ; chart type, each with a tiny preview icon
    for p in TILE_CHART_TYPES
        tm.Push({t: p[2], fn: TileCfgFn("type", id, p[1]), chk: (p[1] = ct), ico: p[1]})
    m.Push({t: "Chart type", sub: tm})

    mm := [], chosen := TileMetrics(id), has := Map()  ; metrics (checkable)
    for v in chosen
        has[v] := true
    for p in TILE_CATS
        mm.Push({t: p[2], fn: TileMetricFn(id, "c:" p[1]), chk: has.Has("c:" p[1])})
    mm.Push({sep: true})
    rt := []                                           ; running totals + special metrics
    for p in TILE_CATS
        rt.Push({t: p[2], fn: TileMetricFn(id, "cum:c:" p[1]), chk: has.Has("cum:c:" p[1])})
    mm.Push({t: "Running total of…", sub: rt})
    mm.Push({t: "Reach rate (%)", fn: TileMetricFn(id, "x:reach"), chk: has.Has("x:reach")})
    mm.Push({t: "Actions per weekday (avg)", fn: TileMetricFn(id, "x:wdavg"), chk: has.Has("x:wdavg")})
    mm.Push({t: "Time saved per hotkey", fn: TileMetricFn(id, "x:savedby"), chk: has.Has("x:savedby")})
    keys := DailyKeyList(), seen := Map()              ; keys with data, plus chosen ones whose data was pruned
    for k in keys
        seen["k:" k] := true
    for v in chosen
        if (SubStr(v, 1, 2) = "k:" && !seen.Has(v))
            keys.Push(SubStr(v, 3))
    if keys.Length
        mm.Push({sep: true})
    for k in keys
        mm.Push({t: TileMetricLabel("k:" k), fn: TileMetricFn(id, "k:" k), chk: has.Has("k:" k)})
    m.Push({t: "Metrics", sub: mm})

    rm := [], cr := TileRange(id)                      ; range
    for p in TILE_RANGES
        rm.Push({t: p[2], fn: TileCfgFn("range", id, p[1]), chk: (p[1] = cr)})
    m.Push({t: "Range", sub: rm})

    if chosen.Length {                                 ; colour per chosen metric (with colour swatches)
        cm := []
        for n, v in chosen {
            pm := [], curc := TileColor(id, v, n)
            for p in TILE_COLORS {
                hex := (p[2] = "accent") ? UI_ACCENT : (p[2] = "good") ? UI_GOOD : (p[2] = "gold") ? UI_GOLD : p[2]
                pm.Push({t: p[1], fn: TileColorFn(id, v, p[2]), chk: (hex = curc), ico: "sw:" hex})
            }
            cm.Push({t: TileMetricLabel(v), sub: pm})
        }
        m.Push({t: "Colour", sub: cm})
    }

    sm := []                                           ; size
    for code in ["s", "w", "t", "l", "x"] {
        sz := TILE_SIZES[code]
        sm.Push({t: sz.name "  (" sz.sw "×" sz.sh ")", fn: TileSizeFn(id, code), chk: (code = cur)})
    }
    m.Push({t: "Size", sub: sm})
    HkMenu(m)
}

; The tile's name (clickable in customize mode: swap it).
TileLabel(g, list, x, y, w, c, nm := "") {
    g.SetFont("s9 w400 c" (c.custom ? UI_ACCENT : UI_DIM), "Segoe UI")
    ctl := g.AddText("x" (x + 10) " y" (y + 8) " w" (c.custom ? w - 96 : w - 52) " h19 +0xC" (c.custom ? " +0x100" : "") " Background" UI_PANEL, nm = "" ? c.name : nm)
    if c.custom
        ctl.OnEvent("Click", TilePickFn("swap", c.idx))
    list.Push(ctl)
}

; Big value text of a tile.
TileValue(g, list, x, y, w, txt, sz := "") {
    if (sz = "")
        sz := (w < 150) ? 15 : 20                      ; narrow tile: smaller so "1 h 20 min" fits
    g.SetFont("s" sz " w700 c" UI_TEXT, "Segoe UI")
    list.Push(g.AddText("x" (x + 10) " y" y " w" (w - 20) " h34 +0xC Background" UI_PANEL, txt))
}

; Small grey line of a tile.
TileSub(g, list, x, y, w, txt, col := "") {
    g.SetFont("s8 w400 c" (col = "" ? UI_DIM : col), "Segoe UI")
    list.Push(g.AddText("x" x " y" y " w" w " h14 +0xC Background" UI_PANEL, txt))
}

; A picture on a tile; falls back to a short text if GDI+ fails.
TilePic(g, list, x, y, w, h, fn) {
    try
        list.Push(g.AddPicture("x" x " y" y " w" w " h" h, "HBITMAP:" fn()))
    catch {
        g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
        list.Push(g.AddText("x" x " y" y " w" w " h" h " Center +0x200 Background" UI_PANEL, "(chart unavailable)"))
    }
}

; Values for the last `days` days from the daily counts (suf "" = actions).
; live: today's value from the live counters (never less than what is stored).
TileSeries(c, days, suf, live := "") {
    vals := []
    Loop days {
        dk := FormatTime(DateAdd(A_Now, -(days - A_Index), "Days"), "yyyyMMdd")
        vals.Push(IniNum(c.daily, dk (suf != "" ? "_" suf : "")))
    }
    if (live != "")
        vals[days] := Max(vals[days], live)
    return vals
}

; Count tile: value, change vs yesterday, 7-day sparkline.
TileCount(g, list, x, y, w, h, c, now, suf, money) {
    fmt := money ? (v) => "$" Money(v) : (v) => Thou(v)
    diff := now - IniNum(c.daily, c.yk "_" suf)
    TileLabel(g, list, x, y, w, c)
    TileValue(g, list, x, y + 27, w, fmt(now))
    amt := fmt(Abs(diff))
    TileSub(g, list, x + 10, y + 62, w - 20
        , diff > 0 ? "+" amt " vs yesterday" : diff < 0 ? "−" amt " vs yesterday" : "same as yesterday", diff > 0 ? UI_GOOD : UI_DIM)
    vals := TileSeries(c, 7, suf, now)
    TilePic(g, list, x + 10, y + 80, w - 20, 22, () => Sparkline(w - 20, 22, vals, UI_PANEL))
}

; Plain tile: value + optional small line.
TileSimple(g, list, x, y, w, h, c, val, sub := "") {
    TileLabel(g, list, x, y, w, c)
    TileValue(g, list, x, y + 27, w, val)
    if (sub != "")
        TileSub(g, list, x + 10, y + 64, w - 20, sub)
}

; Time saved: ring toward the daily goal.
TileSaved(g, list, x, y, w, h, c) {
    savT := PeriodGet("today", "saved"), frac := savT / 60 / Max(1, DAILY_GOAL_MIN)
    TileLabel(g, list, x, y, w, c)
    rs := 56
    TilePic(g, list, x + 10, y + 40, rs, rs, () => Ring(rs, frac, UI_PANEL))
    avail := w - 10 - rs - 8 - 8
    sz := (avail >= 100) ? 20 : (avail >= 76) ? 15 : 12
    g.SetFont("s" sz " w700 c" UI_TEXT, "Segoe UI")
    list.Push(g.AddText("x" (x + 10 + rs + 8) " y" (y + 46) " w" avail " h30 +0xC Background" UI_PANEL, savT < 60 ? "0 min" : SavedText(savT)))
    TileSub(g, list, x + 10 + rs + 8, y + 78, avail, "goal " DAILY_GOAL_MIN " min")
}

TileBestDay(g, list, x, y, w, h, c) {
    n := StatGet("bestday"), bd := IniRead(INI_FILE, "stats", "bestdayDate", "")
    TileSimple(g, list, x, y, w, h, c, n ? Thou(n) : "—"
        , n ? "actions" (bd != "" ? " · " FormatTime(bd, "M/d") : "") : "")
}

; Wide: last 30 days of actions (area chart).
TileMonth(g, list, x, y, w, h, c) {
    TileLabel(g, list, x, y, w, c)
    vals := TileSeries(c, 30, "", "")
    cw := w - 20
    TilePic(g, list, x + 10, y + 30, cw, 84, () => AreaChart(cw, 84, vals, UI_PANEL))
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    list.Push(g.AddText("x" (x + 10) " y" (y + 116) " w80 h14 +0xC Background" UI_PANEL, FormatTime(DateAdd(A_Now, -29, "Days"), "MMM d")))
    list.Push(g.AddText("x" (x + w - 90) " y" (y + 116) " w80 h14 Right +0xC Background" UI_PANEL, "today"))
}

; Wide: this week, one gradient bar per day.
TileWeek(g, list, x, y, w, h, c) {
    TileLabel(g, list, x, y, w, c)
    vals := TileSeries(c, 7, "", "")
    cw := w - 20
    TilePic(g, list, x + 10, y + 30, cw, 78, () => GradBars(cw, 78, vals, 7, UI_PANEL))
    pitch := (cw + 3) / 7, step := (pitch < 34) ? 2 : 1       ; narrow tile: every other label, so they don't overlap
    for i in [1, 2, 3, 4, 5, 6, 7] {
        if (Mod(7 - i, step) != 0)
            continue
        g.SetFont("s8 w" (i = 7 ? 700 : 400) " c" (i = 7 ? UI_TEXT : UI_DIM), "Segoe UI")
        list.Push(g.AddText("x" Round(x + 10 + (i - 0.5) * pitch - pitch * step / 2) " y" (y + 110) " w" Round(pitch * step) " h14 Center +0xC Background" UI_PANEL
            , i = 7 ? "Today" : FormatTime(DateAdd(A_Now, -(7 - i), "Days"), "ddd")))
    }
}

; Wide: busiest hours of the last 4 weeks.
TileHours(g, list, x, y, w, h, c) {
    TileLabel(g, list, x, y, w, c)
    hg := HourGrid(), mapX := x + 10 + 26, mapW := w - 20 - 26
    if (hg.total < 20) {
        g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
        list.Push(g.AddText("x" (x + 10) " y" (y + 30) " w" (w - 20) " h90 Center +0x200 Background" UI_PANEL, "Collecting data…"))
        return
    }
    TilePic(g, list, mapX, y + 30, mapW, 86, () => HeatMap(mapW, 86, hg.grid, UI_PANEL))
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    chh := (86 - 8) / 5
    for r, nm in ["Mo", "Tu", "We", "Th", "Fr"]
        list.Push(g.AddText("x" (x + 10) " y" Round(y + 30 + (r - 1) * (chh + 2) + (chh - 14) / 2) " w24 h14 Background" UI_PANEL, nm))
    hp := (mapW + 2) / 12
    for hr in (hp * 2 < 24 ? [7, 11, 15] : [7, 9, 11, 13, 15, 17])   ; narrow tile: every 4th hour
        list.Push(g.AddText("x" Round(mapX + (hr - 7) * hp + (hp - 2) / 2 - 11) " y" (y + 118) " w22 h14 Center Background" UI_PANEL, hr))
}

; Wide: this week by type, five bar rows.
TileTypes(g, list, x, y, w, h, c) {
    TileLabel(g, list, x, y, w, c)
    kinds := [["rep", "Replies"], ["pod", "PODs"], ["req", "Requests"], ["snz", "Snoozes"], ["typ", "Typing"]]
    sums := [], smx := 0
    for kd in kinds {
        s := 0
        Loop 7
            s += IniNum(c.daily, FormatTime(DateAdd(A_Now, -(A_Index - 1), "Days"), "yyyyMMdd") "_" kd[1])
        sums.Push(s), smx := Max(smx, s)
    }
    maxBW := Max(10, w - 20 - 70 - 44)
    for i, kd in kinds {
        ry := y + 30 + (i - 1) * 21
        g.SetFont("s9 w400 c" UI_TEXT, "Segoe UI")
        list.Push(g.AddText("x" (x + 10) " y" ry " w66 h18 +0xC Background" UI_PANEL, kd[2]))
        if (sums[i] > 0)
            list.Push(g.AddText("x" (x + 80) " y" (ry + 4) " w" Max(3, Round(maxBW * sums[i] / smx)) " h10 Background" UI_ACCENT))
        g.SetFont("s9 w700 c" UI_TEXT, "Segoe UI")
        list.Push(g.AddText("x" (x + w - 10 - 40) " y" ry " w40 h18 Right +0xC Background" UI_PANEL, Thou(sums[i])))
    }
}

; Wide: the achievement you are closest to.
TileNext(g, list, x, y, w, h, c) {
    TileLabel(g, list, x, y, w, c)
    nxt := NextAchievement()
    if !IsObject(nxt) {
        g.SetFont("s10 w400 c" UI_DIM, "Segoe UI")
        list.Push(g.AddText("x" (x + 10) " y" (y + 40) " w" (w - 20) " h22 +0xC Background" UI_PANEL, "Nothing left to chase."))
        return
    }
    g.SetFont("s11 w700 c" UI_TEXT, "Segoe UI")
    list.Push(g.AddText("x" (x + 10) " y" (y + 34) " w" (w - 20) " h22 +0xC +0x80 Background" UI_PANEL, nxt.name))
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    list.Push(g.AddText("x" (x + 10) " y" (y + 62) " w" (w - 20) " h16 +0xC Background" UI_PANEL, AchProgressText(nxt.d)))
    bwid := w - 20, fw := Round(bwid * nxt.frac)
    if (fw > 0)
        list.Push(g.AddText("x" (x + 10) " y" (y + 90) " w" fw " h6 Background" UI_ACCENT))
    if (fw < bwid)
        list.Push(g.AddText("x" (x + 10 + fw) " y" (y + 90) " w" (bwid - fw) " h6 Background" c.track))
}

TileAchv(g, list, x, y, w, h, c) {
    got := 0
    for d in ACH_DEFS
        if UNLOCKED.Has(d.id)
            got++
    TileSimple(g, list, x, y, w, h, c, got " / " ACH_DEFS.Length)
}

; ---- customize mode ----

; The tile ids to show, from the settings file ([home] tiles); unknown ids are ignored.
TilesGet() {
    arr := [], seen := Map(), raw := ""
    try raw := IniRead(INI_FILE, "home", "tiles", "")
    for tid in StrSplit(raw, ",") {
        tid := Trim(tid)
        if (tid != "" && TILE_DEFS.Has(tid) && !seen.Has(tid))
            arr.Push(tid), seen[tid] := true
    }
    if arr.Length {                                    ; a saved layout that is exactly a removed A / B / C template: switch to the default once
        joined := StrJoin(arr, ",")
        for old in OLD_TEMPLATE_TILES
            if (old = joined) {
                arr := []
                try IniWrite(TILE_DEFAULT, INI_FILE, "home", "tiles")
                break
            }
    }
    if !arr.Length
        for tid in StrSplit(TILE_DEFAULT, ",")
            arr.Push(tid)
    return arr
}

TilesSave(arr) {
    s := ""
    for tid in arr
        s .= (s = "" ? "" : ",") tid
    try IniWrite(s, INI_FILE, "home", "tiles")
}

; ◀ ▶ ✕ in the top-right corner of a tile.
TileControls(g, list, x, y, w, idx, n) {
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI Symbol")
    for j, b in [["◀", "move", -1, UI_DIM], ["▶", "move", 1, UI_DIM], ["✕", "del", 0, UI_BAD]] {
        if (b[2] = "del" && n <= 1)                    ; never remove the last tile
            continue
        g.SetFont("s9 w400 c" b[4], "Segoe UI Symbol")
        ctl := g.AddText("x" (x + w - 74 + (j - 1) * 22) " y" (y + 7) " w22 h18 Center +0x200 +0x100 Background" UI_PANEL, b[1])
        ctl.OnEvent("Click", TileActFn(b[2], idx, b[3]))
        list.Push(ctl)
    }
}

TileActFn(act, idx, arg) => (*) => SetTimer(() => TileAct(act, idx, arg), -20)
TilePickFn(mode, idx) => (*) => SetTimer(() => TilePicker(mode, idx), -10)
TileChooseFn(mode, idx, id) => (*) => TileChoose(mode, idx, id)

TileAct(act, idx, arg) {
    arr := TilesGet()
    if (idx < 1 || idx > arr.Length)
        return
    if (act = "move") {
        j := idx + arg
        if (j < 1 || j > arr.Length)
            return
        t := arr[idx], arr[idx] := arr[j], arr[j] := t
    } else if (act = "del") {
        if (arr.Length <= 1)
            return
        arr.RemoveAt(idx)
    }
    TilesSave(arr)
    ShowMenu(true)
}

HomeCustomToggle() {
    MNU.custom := !MNU.custom
    ClosePicker()
    SetTimer(() => ShowMenu(true), -30)
}

ClosePicker() {
    if IsObject(MNU.picker)
        try MNU.picker.Destroy()
    MNU.picker := ""
}

; Small popup listing the tiles that are not shown. mode "add" appends, "swap" replaces tile idx.
TilePicker(mode, idx) {
    if !IsObject(MNU.gui)
        return
    ClosePicker()
    shown := Map()
    for tid in TilesGet()
        shown[tid] := true
    W := 320
    pg := Gui("-Caption +ToolWindow +Owner" MNU.gui.Hwnd)
    pg.BackColor := UI_BG
    pg.MarginX := 0
    pg.MarginY := 0
    pg.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)
    pg.SetFont("s12 w600 c" UI_TEXT, "Segoe UI")
    pg.AddText("x20 y18 w" (W - 40), mode = "add" ? "Add a tile" : "Replace this tile")
    y := 54, n := 0
    pg.SetFont("s10 w400 c" UI_TEXT, "Segoe UI")
    for tid in TILE_ORDER {
        if shown.Has(tid)
            continue
        d := TILE_DEFS[tid]
        row := pg.AddText("x20 y" y " w" (W - 40) " h30 +0x200 +0x100 Background" UI_PANEL, "  " d.name "   (" StrLower(TILE_SIZES[TileSizeGet(tid)].name) ")")
        row.OnEvent("Click", TileChooseFn(mode, idx, tid))
        y += 34, n++
    }
    if !n {
        pg.SetFont("s10 w400 c" UI_DIM, "Segoe UI")
        pg.AddText("x20 y" y " w" (W - 40) " h30 +0x200", "Every tile is already on the dashboard.")
        y += 34
    }
    pg.SetFont("s9 w600 c" UI_DIM, "Segoe UI")
    cl := pg.AddText("x20 y" (y + 6) " w" (W - 40) " h28 Center +0x200 +0x100 Background" UI_PANEL, "Close   (Esc)")
    cl.OnEvent("Click", (*) => ClosePicker())
    pg.AddText("x0 y" (y + 34) " w1 h24")                     ; bottom space
    pg.OnEvent("Escape", (*) => ClosePicker())
    pg.OnEvent("Close", (*) => ClosePicker())
    Rounded(pg.Hwnd)
    pg.Show("Hide AutoSize")
    pg.GetPos(, , &pw, &ph)
    WinGetPos(&mx, &my, &mw, &mh, "ahk_id " MNU.gui.Hwnd)
    pg.Show("x" (mx + (mw - pw) // 2) " y" Max(0, my + (mh - ph) // 2))
    MNU.picker := pg
    try GlassPopup(pg)
}

; "+ Add tile": a themed menu, submenus by size (Small / Wide / Tall / Large / Full width), only tiles not shown yet.
TileAddMenu() {
    if !IsObject(MNU.gui)
        return
    ClosePicker()
    shown := Map()
    for tid in TilesGet()
        shown[tid] := true
    items := []
    for code in ["s", "w", "t", "l", "x"] {
        sub := []
        for tid in TILE_ORDER
            if (!shown.Has(tid) && TileSizeGet(tid) = code)
                sub.Push({t: TILE_DEFS[tid].name, fn: TileChooseFn("add", 0, tid)})
        if sub.Length
            items.Push({t: TILE_SIZES[code].name, sub: sub})
    }
    if !items.Length
        items.Push({t: "Every tile is already on the dashboard", dis: true})
    HkMenu(items)
}

TileChoose(mode, idx, id) {
    ClosePicker()
    arr := TilesGet()
    if (mode = "add")
        arr.Push(id)
    else if (idx >= 1 && idx <= arr.Length)
        arr[idx] := id
    TilesSave(arr)
    SetTimer(() => ShowMenu(true), -30)
}

; Shortcut list (right column). Returns the bottom y.
; One list: hotkeys in rows, typing shortcuts in a 2-column grid, safety
; keys as a small line at the bottom. Click a key to change it, ✎ to edit the text.
MenuShortcutsTab(g, colR, top, W) {
    MNU.tabShort := [], MNU.tabTyping := []
    list := MNU.tabShort
    P := {y: top}, keyW := 132, rowH := 23, R := W - 28
    Head(txt) {
        if (P.y > top)
            P.y += 5
        g.SetFont("s8 w700 c" UI_ACCENT, "Segoe UI")
        list.Push(g.AddText("x" colR " y" P.y " w" (R - colR) " +0x80", txt))   ; +0x80: show "&" as a plain character
        P.y += 18
    }
    g.SetFont("s9 w600 c" UI_TEXT, "Segoe UI")      ; "add your own" sits at the very top, above all groups
    add := g.AddText("x" colR " y" P.y " w" (R - colR) " h24 Center +0x200 Background" UI_PANEL, CUSTOM.Count ? "Add / remove your own shortcuts…" : "+  Add your own shortcut…")
    add.OnEvent("Click", (*) => CustomEditor())
    list.Push(add)
    P.y += 32
    for row in HELP_ROWS {
        if (row[1] = "" && row[2] = "SPEED TYPING")
            break
        if (row[1] = "") {
            Head(row[2])
            continue
        }
        id := SubStr(row[1], 2)
        g.SetFont("s8 w700 c" UI_ACCENT, "Segoe UI")
        chip := g.AddText("x" colR " y" P.y " w" keyW " h20 Center +0x200 Background" UI_PANEL, KeyText(BINDS.Has(id) ? BINDS[id] : BINDS_DEF[id][1]))
        chip.OnEvent("Click", RebindFn(id))              ; click to change the keys
        list.Push(chip)
        g.SetFont("s9 w400 c" UI_TEXT, "Segoe UI")
        editable := TEXTS_DEF.Has(id) || TEXT_GROUPS.Has(id)
        desc := g.AddText("x" (colR + keyW + 10) " y" (P.y + 2) " w" (R - colR - keyW - 40) " h18 +0xC", row[2] (editable ? "  ✎" : ""))
        if editable
            desc.OnEvent("Click", TextFn(id))            ; click to change the wording
        list.Push(desc)
        if row[3] {
            g.SetFont("s8 w400 c" UI_DIM, "Segoe UI Emoji")
            list.Push(g.AddText("x" (R - 24) " y" (P.y + 2) " w24 Center", "📋"))
        }
        P.y += rowH
    }
    ; typing shortcuts (built-in + yours) in two columns
    Head("SPEED TYPING   ·   type the word, then Space")
    words := [["gm", "Good morning / afternoon"], ["ty", "Thank you"], ["updt", "Can we get an update here?"]
            , ["gtg", "Good to go!"], ["mt", "empty"]]
    for trig, txt in CUSTOM
        words.Push([CustomLabel(trig), StrReplace(txt, "`n", " ")])
    colW2 := (R - colR - 10) // 2
    for i, wd in words {
        cx := colR + Mod(i - 1, 2) * (colW2 + 10)
        if (i > 1 && Mod(i - 1, 2) = 0)
            P.y += rowH
        g.SetFont("s8 w700 c" UI_ACCENT, "Segoe UI")
        list.Push(g.AddText("x" cx " y" P.y " w" (StrLen(wd[1]) > 6 ? 96 : 52) " h20 Center +0x200 Background" UI_PANEL, wd[1]))
        g.SetFont("s9 w400 c" UI_TEXT, "Segoe UI")
        off := StrLen(wd[1]) > 6 ? 104 : 60
        list.Push(g.AddText("x" (cx + off) " y" (P.y + 2) " w" (colW2 - off) " h18 +0xC", wd[2]))
    }
    P.y += rowH + 4
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    list.Push(g.AddText("x" colR " y" P.y " w" (R - colR) " h16", "📋 copy the load first  ·  click a key to change it  ·  ✎ change what it types"))
    return P.y + 20
}

; Achievements grid (right column). Returns the bottom y.
MenuAchievementsTab(g, colR, top, W) {
    MNU.tabAch := []
    colWidth := W - colR - 28
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    statLine := "PODs " Thou(StatGet("pod")) "   ·   Robbers foiled " Thou(StatGet("foiled"))
              . "   ·   Boxes stolen " Thou(StatGet("stolen")) "   ·   Requested $" Money(StatGet("money"))
    MNU.tabAch.Push(g.AddText("x" colR " y" top " w" colWidth " +0xC", statLine))
    unlockedCount := 0
    for d in ACH_DEFS
        if UNLOCKED.Has(d.id)
            unlockedCount++
    g.SetFont("s9 w600 c" UI_TEXT, "Segoe UI")
    MNU.tabAch.Push(g.AddText("x" colR " y" (top + 18) " w" colWidth " +0xC", unlockedCount " of " ACH_DEFS.Length " unlocked"))

    tileW := (colWidth - 12) // 2, textW := tileW - 40
    y0 := top + 44
    for i, grp in ACH_GROUPS {
        col := Mod(i - 1, 2), row := (i - 1) // 2
        x := colR + col * (tileW + 12), y := y0 + row * 48
        defs := []
        for id in grp.ids
            defs.Push(ACH_BY_ID[id])
        got := 0, nxt := ""
        for d in defs {
            if UNLOCKED.Has(d.id)
                got++
            else if (nxt = "")
                nxt := d
        }
        secretLocked := grp.secret && got = 0
        ; icon
        g.SetFont("s16 w400 c" (got ? "" UI_GOLD "" : "" UI_BAR ""), "Segoe UI Emoji")
        MNU.tabAch.Push(g.AddText("x" x " y" y " w32 h30 Center", secretLocked ? "❔" : grp.icon))
        ; title + stars
        stars := ""
        if (defs.Length > 1)
            Loop defs.Length
                stars .= (A_Index <= got) ? "★" : "☆"
        g.SetFont("s10 w700 c" (got ? UI_TEXT : UI_DIM), "Segoe UI")
        MNU.tabAch.Push(g.AddText("x" (x + 38) " y" y " w" textW " +0xC +0x80"
            , secretLocked ? "???" : grp.label (stars != "" ? "   " stars : "")))
        ; next goal / done
        if secretLocked
            sub := "Secret achievement"
        else if (nxt = "")
            sub := "✔ " defs[defs.Length].name (defs.Length > 1 ? " · complete" : "")
        else
            sub := "Next: " nxt.name " · " AchProgressText(nxt)
        g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
        MNU.tabAch.Push(g.AddText("x" (x + 38) " y" (y + 18) " w" textW " +0xC +0x80", sub))
        ; progress bar (two pieces side by side, no overlap)
        if !secretLocked {
            frac := (nxt = "") ? 1 : Min(1, StatGet(nxt.stat) / nxt.n)
            fw := Round(textW * frac)
            if (fw > 0)
                MNU.tabAch.Push(g.AddText("x" (x + 38) " y" (y + 36) " w" fw " h5 Background" (nxt = "" ? "" UI_GOLD "" : UI_ACCENT)))
            if (fw < textW)
                MNU.tabAch.Push(g.AddText("x" (x + 38 + fw) " y" (y + 36) " w" (textW - fw) " h5 Background" UI_PANEL))
        }
    }
    rows := (ACH_GROUPS.Length + 1) // 2
    yEnd := y0 + rows * 48 + 4
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    rs := g.AddText("x" colR " y" yEnd " w120", "Reset stats")
    rs.OnEvent("Click", (*) => ResetStats())
    MNU.tabAch.Push(rs)
    return yEnd + 24
}

; Settings tab (right column). Returns the bottom y.
MenuSettingsTab(g, colR, top, W) {
    MNU.tabSet := []
    MNU.seg := Map()
    R := W - 28, y := top
    ; glass themes get extra rows: how see-through it is, and a background picture
    ; (the picture works in every see-through mode, Simple included)
    lookGlass := [["mode", "Mode", ["Dark", "Light"], ""]
                , ["style", "Style", ["Classic", "Echo", "Glass"], ""]
                , ["accent", "Color", ACCENT_LIST, ""]
                , ["clarity", "See-through", ["Simple", "Smoky", "Clear", "Crystal"], ""]]
    lookGlass.Push(["wall", "Background picture", ["Off", "On", "Choose…", "Remove"], ""])   ; every see-through mode, Simple too
    groups := [["TECHNICAL", [["speed", "Speed", ["Slow", "Normal", "Fast"], ""]
                            , ["snooze", "Snooze countdown", ["1", "1.2", "2"], " s"]
                            , ["placement", "Placement check", ["On", "Off"], ""]
                            , ["weather", "Call card weather", ["On", "Off"], ""]
                            , ["automiles", "Call card auto miles", ["On", "Off"], ""]
                            , ["browser", "Browser", ["Edge", "Chrome", "Both"], ""]
                            , ["typedwhere", "Typed words work in", ["Front", "All apps"], ""]
                            , ["autostart", "Start with Windows", ["On", "Off"], ""]
                            , ["startup", "Show menu on startup", ["On", "Off"], ""]
                            , ["retrymins", "Unreachable: try again in", ["15", "30", "45", "60"], " min"]]]
             , ["LOOK", THEME_GLASS ? lookGlass
                    : [["mode", "Mode", ["Dark", "Light"], ""]
                     , ["style", "Style", ["Classic", "Echo", "Glass"], ""]
                     , ["accent", "Color", ACCENT_LIST, ""]]]
             , ["FUN", [["anim", "Animations", ["On", "Off"], ""]
                      , ["party", "Friday party", ["On", "Off"], ""]
                      , ["recap","Recap cards", ["Daily", "Weekly", "Off"], ""]]]   ; Daily = daily + weekly
             , ["ACHIEVEMENTS", [["popups", "Unlock pop-ups", ["On", "Off"], ""]
                               , ["sound", "Horn sound", ["On", "Off"], ""]]]]
    for grp in groups {
        g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
        MNU.tabSet.Push(g.AddText("x" colR " y" y " w" (R - colR), grp[1]))
        y += 24
        for row in grp[2] {
            g.SetFont("s10 w400 c" UI_TEXT, "Segoe UI")
            opts := row[3], pw := 66
            perRow := opts.Length > 6 ? Ceil(opts.Length / 2) : opts.Length   ; long lists (colors) take two lines
            x0 := R - perRow * pw
            MNU.tabSet.Push(g.AddText("x" colR " y" (y + 6) " w" Min(170, x0 - colR - 6) " +0xC", row[2]))
            btns := []
            for i, opt in opts {
                g.SetFont("s9 w600", "Segoe UI")
                ctl := g.AddText("x" (x0 + Mod(i - 1, perRow) * pw) " y" (y + ((i - 1) // perRow) * 32) " w" (pw - 4) " h28 Center +0x200", opt row[4])
                ctl.OnEvent("Click", MenuChooseFn(row[1], opt))
                btns.Push({ctl: ctl, value: opt})
                MNU.hov[ctl.Hwnd] := {ctl: ctl, kind: "seg", key: row[1], value: opt}
                MNU.tabSet.Push(ctl)
            }
            MNU.seg[row[1]] := btns
            MenuHighlight(row[1])
            y += 36 + ((opts.Length - 1) // perRow) * 32
        }
        y += 10
    }
    g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
    MNU.tabSet.Push(g.AddText("x" colR " y" y " w" (R - colR), "LUMPER REQUEST"))
    y += 24
    g.SetFont("s10 w400 c" UI_TEXT, "Segoe UI")
    MNU.tabSet.Push(g.AddText("x" colR " y" (y + 6) " w" Min(200, (R - colR) // 2 - 6) " +0xC", "Lumper email (Relay / Comcheck)"))
    lmx := colR + Min(200, (R - colR) // 2 - 6) + 6
    lme := g.AddEdit("x" lmx " y" y " w" (R - lmx) " h28 r1 -E0x200 Background" UI_PANEL, CFG["lumpermail"])
    lme.OnEvent("Change", (c, *) => SaveSetting("lumpermail", Trim(c.Value)))
    MNU.tabSet.Push(lme)
    y += 46
    g.SetFont("s10 w600 c" UI_TEXT, "Segoe UI")
    bw3 := ((R - colR) - 16) // 3
    for i, btn in [["Edit snooze menu…", (*) => SnoozeEditor()], ["Export settings…", (*) => ExportSettings()], ["Import settings…", (*) => ImportSettings()]] {
        ed := g.AddText("x" (colR + (i - 1) * (bw3 + 8)) " y" y " w" bw3 " h32 Center +0x200 Background" UI_PANEL, btn[1])
        ed.OnEvent("Click", btn[2])
        MNU.tabSet.Push(ed)
    }
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    tour := g.AddText("x" colR " y" (y + 42) " w200", "Show the quick tour again")
    tour.OnEvent("Click", (*) => SetTimer(() => ShowTour(), -30))   ; the tour sits on top of the open menu
    MNU.tabSet.Push(tour)
    return y + 68
}

AchProgressText(d) {
    v := Min(StatGet(d.stat), d.n)
    return (d.stat = "money" ? "$" Thou(v) " / $" Thou(d.n) : Thou(v) " / " Thou(d.n))
}

MenuTabFn(name) => (*) => MenuShowTab(name)

MenuShowTab(name) {
    ClosePicker()
    MNU.tab := name
    try {                                                ; panel height follows the tab
        ch := MNU.tabH[name]
        MNU.cg.Move(, , , ch)
        MenuScroll(0, true)
    }
    for ctl in MNU.tabHome
        try ctl.Visible := (name = "home")
    for ctl in MNU.tabShort
        try ctl.Visible := (name = "short")
    for ctl in MNU.tabTyping
        try ctl.Visible := (name = "typing")
    for ctl in MNU.tabAch
        try ctl.Visible := (name = "ach")
    for ctl in MNU.tabSet
        try ctl.Visible := (name = "set")
    for key, ctl in MNU.tabBtns                         ; selected: sidebar = accent block, top tabs = bright text + underline
        if MNU.side
            ColSet(ctl, key = name ? UI_ACCENT : UI_PANEL, key = name ? "FFFFFF" : UI_DIM)
        else
            ColSet(ctl, UI_PANEL, key = name ? UI_TEXT : UI_DIM)
    TabLineTo(name)
}

ResetStats() {
    ans := Popup("Reset stats", "This clears all your stats and achievements.", "Type RESET to confirm")
    if (ans != "RESET")
        return
    try IniDelete(INI_FILE, "stats")
    try IniDelete(INI_FILE, "achievements")
    LoadStats()
    ShowMenu()
}

MenuChooseFn(key, value) => (*) => MenuChoose(key, value)

MenuChoose(key, value) {
    if (key = "wall" && value = "Remove") {            ; forget the picture, background off
        SaveSetting("wallfile", "")
        value := "Off"
    }
    if (key = "wall" && value = "Choose…") {         ; choose a picture for the glass background
        mh := IsObject(MNU.gui) ? MNU.gui.Hwnd : 0
        glass := mh && GLW.Has(mh)
        if glass
            GlassPause(mh)                              ; the glass picture would cover the file window
        try MNU.gui.Opt("+OwnDialogs")
        f := FileSelect(3, CFG["wallfile"] != "" ? CFG["wallfile"] : A_MyDocuments "\..\Pictures"
            , "Pick a background picture", "Pictures (*.jpg; *.jpeg; *.png; *.bmp)")
        if glass
            GlassResume(mh)
        if (f = "")
            return
        SaveSetting("wallfile", f)
        value := "On"
    }
    if (key = "wall" && value = "On" && (CFG["wallfile"] = "" || !FileExist(CFG["wallfile"])))
        return MenuChoose("wall", "Choose…")            ; no picture yet: pick one first
    if (key = "mode" || key = "style") {              ; Mode + Style = the theme
        m := key = "mode" ? value : CFG["mode"], st := key = "style" ? value : CFG["style"]
        key := "theme", value := ThemeName(m, st)
    }
    if (key = "party" && value = "On") {              ; turning it back on also clears "ended for today"
        global PARTY_OFF_DAY
        PARTY_OFF_DAY := ""
        try IniWrite("", INI_FILE, "state", "partyoff")
    }
    SaveSetting(key, value)
    if ((key = "theme" && value != "Glass" && value != "Glass light") || (key = "clarity" && value = "Simple" && CFG["wallfile"] = ""))
        GlassSrcFree()                                ; glass is off: let go of the cached picture
    if (key = "wall")
        GlassRefreshAll()                            ; open glass windows pick up the change
    if (key = "theme" || key = "accent" || key = "clarity" || key = "party") {
        MNU.tab := "set"
        SetTimer(() => ShowMenu(true), -30)   ; rebuild after this click is done
        return
    }
    MenuHighlight(key)
}

; Selected choice orange, the others dark.
MenuHighlight(key) {
    for b in MNU.seg[key] {
        on := (b.value = CFG[key])
        ColSet(b.ctl, on ? UI_ACCENT : UI_PANEL, on ? "FFFFFF" : UI_DIM)
    }
}

TogglePause(*) {
    Suspend(-1)
    try A_TrayMenu.Rename(A_IsSuspended ? "Pause hotkeys" : "Resume hotkeys", A_IsSuspended ? "Resume hotkeys" : "Pause hotkeys")
    MenuStatus()
}

; "● Running" / "⏸ Paused" next to the title, and the pause button's text.
MenuStatus() {
    if !IsObject(MNU.gui)
        return
    try {
        MNU.status.Opt(A_IsSuspended ? "c" UI_WARN "" : "c" UI_GOOD "")
        MNU.status.Value := A_IsSuspended ? "⏸  Paused" : "●  Running"
        MNU.pauseBtn.Value := A_IsSuspended ? Chr(0xE768) : Chr(0xE769)
        MNU.hdr[MNU.pauseBtn.Hwnd].tip := A_IsSuspended ? "Resume hotkeys" : "Pause hotkeys"
    }
}

; Intro: the truck rolls in from the right, fire trailing behind, parks at
; the warehouse, the windows light up and the fire burns out. In party mode
; the crowd and lamps keep going while the menu is open.
MenuIntroTick() {
    try MenuIntroBody()
    catch
        SetTimer(MenuIntroTick, 0)
}

MenuIntroBody() {
    if !IsObject(MNU.gui) {
        SetTimer(MenuIntroTick, 0)
        return
    }
    now := A_TickCount
    tw := 48, th := MNU.party ? 32 : 24, slot := 22
    d := MNU.parkX - MNU.x
    moving := Abs(d) > 0.5
    if moving {
        stepPx := Min(-0.7, d * 0.06)
        MNU.x := (Abs(stepPx) >= Abs(d)) ? MNU.parkX : MNU.x + stepPx
    } else if !MNU.arrivedAt {
        MNU.arrivedAt := now
        PicSwap(MNU.house, MNU.party ? "warehouse_lit_n" : "warehouse_lit", 44, 30)
    }
    x := Round(MNU.x)
    bob := moving ? Round(Sin(now / 80)) : ((Mod(now // 120, 3) = 0) ? -1 : 0)
    try {
        PicSwap(MNU.truck, TruckSpriteName(now, MNU.party), tw, th)
        MNU.truck.Move(x, MNU.ground - th + bob, tw, th)
    }
    if MNU.party
        PartyTick(now, MNU.crowd, MNU.lampL, MNU.lampR)

    rear := x + tw
    burnOut := MNU.arrivedAt ? (now - MNU.arrivedAt) / 90 : 0
    firesOut := true
    for i, f in MNU.flames {
        fx := rear + (i - 1) * slot
        level := -1
        if (fx < MNU.W - 28) {
            heat := (i - 1) * 0.8 + Sin(now / (70 + Mod(i, 5) * 17) + MNU.phase[i]) * 0.7 + burnOut
            level := Round(heat)
            if (level < 0)
                level := 0
            if (level >= FIRE_COLORS.Length)
                level := -1
        }
        if (level >= 0)
            firesOut := false
        try f.ctl.Move(fx)
        FlameSet(f, level)
    }
    if (MNU.arrivedAt && firesOut && !MNU.party) {               ; nothing left to animate
        SetTimer(MenuIntroTick, 0)
        YardAdoptIntro()                                          ; the first truck joins the line
    }
}

; Secret: every click on the warehouse knocks (with progress dots); 5 clicks
; brings out the forklift driver, 10 starts the after-hours party.
MenuHouseClick(*) {
    if (CFG["workmode"] = "On")
        return
    now := A_TickCount
    if (MNU.clicks.Length && now - MNU.clicks[MNU.clicks.Length] > 3000)
        MNU.clicks := []
    MNU.clicks.Push(now)
    n := MNU.clicks.Length
    if MNU.party {                                          ; at the party: 3 knocks end it
        try {
            MNU.knock.Value := "end the party?   " (n >= 1 ? "●" : "○") (n >= 2 ? "●" : "○") (n >= 3 ? "●" : "○")
            MNU.knock.Visible := true
            SetTimer(() => (IsObject(MNU.gui) ? (MNU.knock.Visible := false) : 0), -1500)
        }
        if (n >= 3)
            PartyEnd()
        return
    }
    try {                                                   ; knock: jiggle + dots
        MNU.house.Move(, MNU.ground - 30 + 2)
        SetTimer(() => (IsObject(MNU.gui) ? MNU.house.Move(, MNU.ground - 30) : 0), -90)
        dots := ""
        Loop 10
            dots .= (A_Index <= n) ? "●" : "○"
        MNU.knock.Value := "knock!   " dots
        ; savage mode (3+ fast knocks) talks in the same spot: then the knock text stays away
        MNU.knock.Visible := !(n >= 3 && YardBusy()) && A_TickCount >= MNU.yard.savageUntil
        SetTimer(() => (IsObject(MNU.gui) ? (MNU.knock.Visible := false) : 0), -1200)
    }
    if (n >= 3 && !MNU.party)                        ; clicking fast: the forklift goes savage
        YardSavage()
    if (n = 5 && !MNU.party && YardBusy()) {          ; forklift is busy in the yard: he just answers
        Stat("forklift")
        try {
            MNU.forkSay.Value := "You called?"
            MNU.knock.Visible := false
            MNU.forkSay.Move(28, , 90)
            MNU.forkSay.Visible := true
            SetTimer(() => (IsObject(MNU.gui) && A_TickCount >= MNU.yard.savageUntil ? (MNU.forkSay.Visible := false) : 0), -1500)
        }
    } else if (n = 5 && !MNU.party) {
        MNU.forkAt := now, MNU.forkHonked := false
        SetTimer(ForkTick, 30)
        Stat("forklift")
    } else if (n >= 10) {
        MNU.clicks := []
        try MNU.fork.Visible := false
        try MNU.forkSay.Visible := false
        SetTimer(ForkTick, 0)
        Stat("afterhours")
        MNU.secret := true
        MenuPartyOn(true)
    }
}

; The forklift driver drives out of the warehouse with his energy drinks,
; says hi, honks, and backs in again.
ForkTick() {
    try {
        if !IsObject(MNU.gui) {
            SetTimer(ForkTick, 0)
            return
        }
        t := A_TickCount - MNU.forkAt
        base := 28 + 46
        if (t < 900) {
            x := base + 150 * (t / 900)
            PicSwap(MNU.fork, "forklift2_r", 36, 24)
            MNU.knock.Visible := false
        } else if (t < 2000) {
            x := base + 150
            MNU.forkSay.Move(Round(x) + 42)
            MNU.forkSay.Visible := true
            if !MNU.forkHonked {
                MNU.forkHonked := true
                PlayHorn()
            }
        } else if (t < 2900) {
            MNU.forkSay.Visible := false
            x := base + 150 * (1 - (t - 2000) / 900)
            PicSwap(MNU.fork, "forklift2_l", 36, 24)
        } else {
            MNU.fork.Visible := false
            SetTimer(ForkTick, 0)
            return
        }
        MNU.fork.Move(Round(x), MNU.ground + 1 + ((Mod(t // 90, 2) && (t < 900 || t >= 2000)) ? 1 : 0))
        MNU.fork.Visible := true
    } catch
        SetTimer(ForkTick, 0)
}

; =====================================================================
;  TRUCK YARD (menu): a new truck pulls in every 12 seconds and waits.
;  The forklift unloads them slowly by itself (2-3 pallets per truck); click
;  the warehouse quickly 3+ times and it goes savage for a while, and each truck
;  backs out when it's empty. Nothing is skipped, it's just quick.
; =====================================================================
YARD_EVERY := 6000        ; ms between arrivals (faster than he unloads: the line builds up)
YARD_MAX   := 12          ; most trucks in the line (fewer if the road is short)
YARD_START := 4           ; trucks already waiting when the menu opens
YARD_LANE  := 26          ; px below the road: the lane trucks leave on
YARD_GAP   := 56          ; px between parked trucks

YardArrive() {
    try {
        y := MNU.yard
        waiting := 0
        for tr in y.trucks
            waiting += (tr.state != "leave")
        if !IsObject(MNU.gui) || MNU.party || waiting >= y.max || !y.HasProp("adopted") || !y.adopted
            return
        for k, ctl in y.pool {                        ; first free truck
            free := true
            for tr in y.trucks
                if (tr.ctl = ctl)
                    free := false
            if free {
                y.trucks.Push(YardTruck(ctl, MNU.W, "arrive"))
                YardTargets()
                SetTimer(YardTick, 40)
                if (y.quick > 0)                      ; the first few come in quick succession
                    y.quick--, SetTimer(YardArrive, y.quick ? 1800 : YARD_EVERY)
                return
            }
        }
    }
}

; The truck from the intro becomes the first truck in the yard, with pallets.
YardAdoptIntro() {
    try {
        y := MNU.yard
        for k, ctl in y.pool {
            free := true
            for tr in y.trucks
                if (tr.ctl = ctl)
                    free := false
            if free {
                y.trucks.InsertAt(1, {ctl: ctl, sprite: TruckSpriteName(A_TickCount, false), cargo: "", pallets: Random(2, 3), x: MNU.parkX + 0.0
                                    , target: MNU.parkX, state: "wait"})
                MNU.truck.Visible := false
                YardTargets()
                SetTimer(YardTick, 40)
                y.adopted := true, y.quick := YARD_START       ; now the line starts to fill up
                SetTimer(YardArrive, 1800)
                return
            }
        }
    }
}

; Open-deck trucks carry one big thing instead of pallets; the forklift takes it in.
YARD_CARGO := Map("yard_5", "duck", "yard_6", "donut", "yard_7", "cow", "yard_8", "pineapple", "yard_9", "cow", "yard_12", "cow")

YardTruck(ctl, x, state) {
    spr := "yard_" Random(1, 12)
    cargo := YARD_CARGO.Has(spr) ? YARD_CARGO[spr] : ""
    return {ctl: ctl, sprite: spr, cargo: cargo, pallets: cargo != "" ? 1 : Random(2, 3), x: x + 0.0, target: x, state: state}
}

; Line up: first truck at the dock, the rest behind it (leaving trucks don't count).
YardTargets() {
    k := 0
    for tr in MNU.yard.trucks
        if (tr.state != "leave")
            tr.target := MNU.parkX + YARD_GAP * k, k++
}

; Right-facing picture for a truck that drives away.
YardOutSprite(name) => RegExReplace(name, "^truck_l", "truck_r") = name ? name "_r" : RegExReplace(name, "^truck_l", "truck_r")

; 3+ quick clicks on the warehouse: savage mode for the next 8 seconds.
YardSavage() {
    try {
        y := MNU.yard
        if !y.trucks.Length
            return
        if (A_TickCount >= y.savageUntil)
            PlayHorn()
        y.savageUntil := A_TickCount + 8000
        MNU.forkSay.Value := "SAVAGE MODE 🔥"
        MNU.knock.Visible := false
        MNU.forkSay.Move(28, , 120)
        SetTimer(YardTick, 40)
    }
}

YardBusy() {
    try return MNU.yard.trucks.Length > 0
    return false
}


YardTick() {
    try YardTickBody()
    catch
        SetTimer(YardTick, 0)
}

YardTickBody() {
    if !IsObject(MNU.gui) {
        SetTimer(YardTick, 0)
        return
    }
    y := MNU.yard, now := A_TickCount, busy := false
    ; trucks: roll up to their spot (never through the one in front), or pull
    ; out onto the lower lane and drive away to the right when empty
    i := 1, prevX := -9999
    while (i <= y.trucks.Length) {
        tr := y.trucks[i]
        if (tr.state = "leave") {
            busy := true
            if (tr.lane < YARD_LANE)                     ; pulling out: drop down to the exit lane
                tr.lane := Min(YARD_LANE, tr.lane + 3), tr.x += 1
            else
                tr.x += 5
            if (tr.x > MNU.W) {
                tr.ctl.Visible := false
                y.trucks.RemoveAt(i)
                continue
            }
        } else {
            d := tr.target - tr.x
            if (Abs(d) > 0.5) {
                tr.x += (d > 0 || Abs(d) < 0.8) ? d : Max(-6, Min(-0.8, d * 0.08))   ; ease in from the right
                tr.x := Max(tr.x, prevX + YARD_GAP)       ; keep its distance from the truck in front
                tr.state := "arrive"
                busy := true
            } else {
                tr.x := tr.target
                tr.state := "wait"
            }
            prevX := tr.x
        }
        moving := (tr.state != "wait")
        PicSwap(tr.ctl, tr.state = "leave" ? YardOutSprite(tr.sprite) : tr.sprite, 48, 24)
        nx := Round(tr.x), ny := MNU.ground - 24 + (tr.HasProp("lane") ? tr.lane : 0) + (moving ? Round(Sin(now / 80 + i)) : 0)
        if !(tr.HasProp("px") && tr.px = nx && tr.py = ny) {     ; only redraw when it actually moved
            tr.ctl.Move(nx, ny)
            tr.px := nx, tr.py := ny
        }
        if !tr.ctl.Visible
            tr.ctl.Visible := true
        i++
    }
    if y.trucks.Length
        busy := true                                  ; trucks waiting = keep the yard alive
    ; the forklift unloads by itself (slowly); rapid clicks on the warehouse = savage mode
    front := ""                                       ; the first truck in line, once it's at the dock
    for tr in y.trucks
        if (tr.state != "leave") {
            if (tr.state = "wait" && tr.x = MNU.parkX)
                front := tr
            break
        }
    if !IsObject(y.unl) && IsObject(front)
        y.unl := {leg: 0, t0: now, front: front}
    if IsObject(y.unl) && IsObject(front) && y.unl.front != front
        y.unl.front := front, y.unl.t0 := now         ; new truck at the dock: start a fresh trip
    if IsObject(y.unl) {
        left := 0
        for tr in y.trucks
            left += (tr.state != "leave")
        if !left {                                    ; all done
            y.unl := ""
            MNU.fork.Visible := false
            MNU.forkSay.Visible := false
            MNU.forkSay.Value := "You called?"
            MNU.forkSay.Move(, , 90)
        } else if !IsObject(front) && Mod(y.unl.leg, 2) = 0 && now - y.unl.t0 >= 400 {
            MNU.fork.Visible := false                 ; back inside, waiting for the next truck to pull up
        } else if IsObject(front) {
            savage := now < y.savageUntil
            legMs := savage ? Max(160, 420 - 50 * left) : 1600   ; savage: faster with a longer line
            if (MNU.forkSay.Visible != savage)               ; steady, no flicker
                MNU.forkSay.Visible := savage
            t := now - y.unl.t0
            base := 28, dest := front.x + 12                ; from the warehouse door to the truck
            if (t >= legMs) {                         ; next leg: out / back
                y.unl.leg++, y.unl.t0 := now, t := 0
                if (Mod(y.unl.leg, 2) = 1) {          ; reached the truck: takes a pallet (or the big thing) off
                    front.pallets := Max(0, front.pallets - 1)
                    y.unl.carry := front.cargo != "" ? "forklift_" front.cargo "_l" : "forklift2_l"
                    if (front.cargo != "")
                        front.sprite := front.sprite "e"      ; the deck is empty now
                    Stat("pallets")
                }
                else if (front.pallets = 0) {         ; back with the last pallet: truck can go
                    front.state := "leave", front.lane := 0
                    Stat("trucks")
                    YardTargets()                     ; the line moves up
                }
            }
            out := Mod(y.unl.leg, 2) = 0              ; even leg = driving out (empty), odd = back with a pallet
            f := t / legMs
            fx := out ? base + (dest - base) * f : dest - (dest - base) * f
            PicSwap(MNU.fork, out ? "forklift_empty_r" : (y.unl.HasProp("carry") ? y.unl.carry : "forklift2_l"), 36, 24)
            MNU.fork.Move(Round(fx), MNU.ground + 1 + (Mod(now // 60, 2)))
            MNU.fork.Visible := true
        }
    }
    if !busy
        SetTimer(YardTick, 0)
    else {                                            ; menu in the background: animate slower
        rate := WinActive("ahk_id " MNU.gui.Hwnd) ? (THEME_GLASS ? 80 : MNU.max ? 50 : 40) : 160
        if (!y.HasProp("rate") || y.rate != rate)
            SetTimer(YardTick, rate), y.rate := rate
    }
}

; Turns the open menu into the night party: dark sky,
; crowd, flashing lamps and the party truck rolling in again.
; Ends the party (3 knocks on the warehouse, or the secret one after a minute):
; back to day, trucks start coming again. A Friday party stays off for the day.
PartyEnd() {
    if !IsObject(MNU.gui) || !MNU.party
        return
    global PARTY_OFF_DAY
    MNU.clicks := []
    if !MNU.secret {                               ; a real Friday party: off for the rest of today (menu, truck bar, snooze card), also after a restart
        PARTY_OFF_DAY := FormatTime(ZoneNow("CT"), "yyyyMMdd")
        try IniWrite(PARTY_OFF_DAY, INI_FILE, "state", "partyoff")
    }
    MNU.secret := false
    SetTimer(() => ShowMenu(true), -30)
}

MenuPartyOn(replay := true) {
    if !IsObject(MNU.gui) || MNU.party
        return
    MNU.party := true
    if MNU.secret                                  ; the secret party lasts a minute
        SetTimer(() => (MNU.secret ? PartyEnd() : 0), -60000)
    try MNU.endBtn.Visible := true                 ; visible way out
    try {                                          ; tell how to get out
        MNU.knock.Value := "knock 3× on the warehouse to end the party"
        MNU.knock.Move(, , 260)
        MNU.knock.Visible := true
        SetTimer(() => (IsObject(MNU.gui) ? (MNU.knock.Visible := false, MNU.knock.Move(, , 160)) : 0), -4000)
    }
    SetTimer(YardArrive, 0), SetTimer(YardTick, 0)          ; no yard at the party
    try {
        for tr in MNU.yard.trucks
            tr.ctl.Visible := false
        MNU.yard.trucks := [], MNU.yard.unl := ""
        MNU.fork.Visible := false, MNU.forkSay.Visible := false
        MNU.truck.Visible := true
    }
    try {
        MNU.gui.BackColor := NIGHT_BG
        try MNU.vp.BackColor := NIGHT_BG, MNU.cg.BackColor := NIGHT_BG
        MNU.road.Opt("Background2D2D44")
        for ctl in [MNU.crowd, MNU.lampL, MNU.lampR]
            ctl.Visible := true
        PicSwap(MNU.house, "warehouse_lit_n", 44, 30)
        PicSwap(MNU.truck, TruckSpriteName(A_TickCount, true), 48, 32)
        WinRedraw(MNU.gui.Hwnd)
    }
    if replay {                                    ; truck drives in again with the fire
        MNU.x := 900, MNU.arrivedAt := 0
        for i, f in MNU.flames
            f.level := -1
    }
    SetTimer(MenuIntroTick, 25)
}

; Drag the menu by any empty spot.
MenuDrag(wParam, lParam, msg, hwnd) {
    if POPDRAG.Has(hwnd)                                  ; a pop-up (detention, layover, editors...)
        return PopupDrag(hwnd)
    try if (MNU.HasProp("grip") && IsObject(MNU.gui) && hwnd = MNU.grip.Hwnd)
        return MenuResize()                             ; the ◢ corner: resize while the button is held
    if (IsObject(MNU.bd) && IsObject(MNU.gui) && hwnd = MNU.bd.Hwnd) {   ; a clear spot (frosted glass)
        hwnd := MNU.gui.Hwnd
        try WinActivate("ahk_id " hwnd)
    }
    if !(IsObject(MNU.gui) && hwnd = MNU.gui.Hwnd)
        return
    try {                                               ; pressed in the bottom-right corner: resize
        WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
        if (!MNU.max && CursorX() > wx + ww - 24 && CursorY() > wy + wh - 24)
            return MenuResize()
    }
    if MNU.max {                                        ; full screen: dragging restores it, like Windows
        MNU.max := false
        try IniWrite(0, INI_FILE, "runtime", "menu_max")
        MNU.mon := ScreenAt(CursorX(), CursorY())
        SetTimer(MenuRestoreDrag, -30)
        return
    }
    if THEME_GLASS && GLW.Has(hwnd)                     ; glass: our own drag, window + picture together
        return GlassDrag(hwnd)
    PostMessage(0xA1, 2, , , "ahk_id " hwnd)      ; WM_NCLBUTTONDOWN on the caption
}

; Glass windows are dragged by the script itself: the (invisible) window and
; its picture are moved together, every few milliseconds, until you let go.
; Nothing is repainted while it moves, so it stays smooth and can't break.
GlassDrag(hwnd) {
    G := GLW[hwnd]
    Loop 40                                               ; let a picture in progress finish first
        if G.busy
            Sleep(10)
    G.moving := true
    mx0 := CursorX(), my0 := CursorY(), lastX := mx0, lastY := my0
    WinGetPos(&wx, &wy, , , "ahk_id " hwnd)
    while GetKeyState("LButton", "P") {
        mx := CursorX(), my := CursorY()
        if (mx != lastX || my != lastY) {
            nx := wx + mx - mx0, ny := wy + my - my0
            DllCall("SetWindowPos", "Ptr", hwnd, "Ptr", 0, "Int", nx, "Int", ny, "Int", 0, "Int", 0, "UInt", 0x15)
            DllCall("SetWindowPos", "Ptr", G.ovH, "Ptr", 0, "Int", nx + G.offX, "Int", ny + G.offY, "Int", 0, "Int", 0, "UInt", 0x15)
            lastX := mx, lastY := my
        }
        Sleep(8)
    }
    G.moving := false
    if (lastX != mx0 || lastY != my0)
        MenuMoved(0, 0, 0x232, hwnd)                    ; same as dropping it: fresh picture, full screen at the top edge
}
OnMessage(0x201, MenuDrag)
OnMessage(0x232, MenuMoved)              ; WM_EXITSIZEMOVE: finished dragging the menu
OnMessage(0x231, MenuMoveStart)          ; WM_ENTERSIZEMOVE: started dragging
OnMessage(0x216, GlassMoving)            ; WM_MOVING: the window is being dragged right now

; Glass: while you drag a window, its picture just slides along with it
; (no repainting, nothing switched off - smooth, and it can't break).
GlassMoving(wParam, lParam, msg, hwnd) {
    if !GLW.Has(hwnd)
        return
    G := GLW[hwnd]
    DllCall("SetWindowPos", "Ptr", G.ovH, "Ptr", 0, "Int", NumGet(lParam, 0, "Int") + G.offX, "Int", NumGet(lParam, 4, "Int") + G.offY
        , "Int", 0, "Int", 0, "UInt", 0x15)       ; move only: no size, no z-order, no activate
}

; Glass is see-through, which is heavy to redraw: solid while it moves.
MenuMoveStart(wParam, lParam, msg, hwnd) {
    if THEME_GLASS && GLW.Has(hwnd)                       ; menu or a pop-up: keep the picture, just follow
        GLW[hwnd].moving := true
    else if THEME_GLASS && IsObject(MNU.gui) && hwnd = MNU.gui.Hwnd
        try WinSetTransparent("Off", "ahk_id " hwnd)
}

; Dropped the menu against the top of a screen: full screen on that screen
; (like Windows does with normal windows). Otherwise remember the screen.
MenuMoved(wParam, lParam, msg, hwnd) {
    if THEME_GLASS && GLW.Has(hwnd) {
        G := GLW[hwnd]
        G.moving := false, G.full := true                 ; one fresh picture at the new spot
        try GlassFrame(G)
    } else if THEME_GLASS && IsObject(MNU.gui) && hwnd = MNU.gui.Hwnd
        GlassApply(hwnd)
    if !(IsObject(MNU.gui) && hwnd = MNU.gui.Hwnd && !MNU.max)
        return
    cx := CursorX(), cy := CursorY()
    MNU.mon := ScreenAt(cx, cy, true)
    if (cy <= MNU.mon[5] + 3) {                          ; at the very top edge of that screen
        MNU.max := true
        try IniWrite(1, INI_FILE, "runtime", "menu_max")
        SetTimer(() => ShowMenu(true), -30)
    }
}

; After restoring from full screen: put the menu under the mouse and keep dragging.
MenuRestoreDrag() {
    ShowMenu(true)
    try {
        WinGetPos(, , &ww, , "ahk_id " MNU.gui.Hwnd)
        WinMove(CursorX() - ww // 2, CursorY() - 15, , , "ahk_id " MNU.gui.Hwnd)
        if GetKeyState("LButton", "P") {
            if THEME_GLASS && GLW.Has(MNU.gui.Hwnd)
                GlassDrag(MNU.gui.Hwnd)
            else
                PostMessage(0xA1, 2, , , "ahk_id " MNU.gui.Hwnd)
        }
    }
}

CursorX() {
    pt := Buffer(8, 0)
    DllCall("GetCursorPos", "Ptr", pt)
    return NumGet(pt, 0, "Int")
}
CursorY() {
    pt := Buffer(8, 0)
    DllCall("GetCursorPos", "Ptr", pt)
    return NumGet(pt, 4, "Int")
}

; Work area of the screen at a point: [left, top, right, bottom, screenTop]
ScreenAt(x, y, withTop := false) {
    hMon := DllCall("MonitorFromPoint", "Int64", (y << 32) | (x & 0xFFFFFFFF), "UInt", 2, "Ptr")
    mi := Buffer(40, 0)
    NumPut("UInt", 40, mi)
    if (hMon && DllCall("GetMonitorInfo", "Ptr", hMon, "Ptr", mi))
        return [NumGet(mi, 20, "Int"), NumGet(mi, 24, "Int"), NumGet(mi, 28, "Int"), NumGet(mi, 32, "Int"), NumGet(mi, 8, "Int")]
    MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
    return [l, t, r, b, t]
}


; =====================================================================
;  ACHIEVEMENTS
;  Counted from what you do with the hotkeys and saved in front_hotkeys.ini.
;  Unlocks pop up at the top of the screen with a short truck horn.
; =====================================================================

STATS := Map()
UNLOCKED := Map()
STAT_KEYS := ["pod", "reply", "snooze", "foiled", "stolen", "detention", "money", "late", "update", "confirm"
            , "noanswer", "driver", "gm", "ty", "updt", "stop", "total", "dawn", "night", "streak", "beststreak"
            , "days", "pedal", "daymax", "forklift", "afterhours", "tgif", "saved", "bestday", "bigdet", "custom", "podreq", "layover", "picker", "reader", "gtg", "mt", "trucks", "unloaded", "eta", "pallets", "fill", "lumper"]

; {id, name, what you did, stat, count}
ACH_DEFS := []
ACH_BY_ID := Map()
AchDef(id, name, desc, stat, n) {
    d := {id: id, name: name, desc: desc, stat: stat, n: n}
    ACH_DEFS.Push(d)
    ACH_BY_ID[id] := d
}
AchDef("pod1", "First Delivery", "Forwarded your first POD", "pod", 1)
AchDef("pod25", "Paper Trail", "Forwarded 25 PODs", "pod", 25)
AchDef("pod100", "Iron Hauler", "Forwarded 100 PODs", "pod", 100)
AchDef("pod500", "Million Mile Club", "Forwarded 500 PODs (golden truck unlocked!)", "pod", 500)
AchDef("reply10", "Thanks, Driver", "10 thank-you replies", "reply", 10)
AchDef("reply100", "Hauling Gratitude", "100 thank-you replies", "reply", 100)
AchDef("reply500", "Driver's Favorite", "500 thank-you replies", "reply", 500)
AchDef("snooze10", "Nap Time", "10 send & snoozes", "snooze", 10)
AchDef("snooze100", "Snooze Pro", "100 send & snoozes", "snooze", 100)
AchDef("snooze500", "Master of Time", "500 send & snoozes", "snooze", 500)
AchDef("foiled1", "Not Today", "The truck got away from the robber", "foiled", 1)
AchDef("foiled25", "Neighborhood Watch", "Foiled 25 robbers", "foiled", 25)
AchDef("foiled100", "Cargo Cop", "Foiled 100 robbers", "foiled", 100)
AchDef("stolen1", "Oops", "The robber got a box", "stolen", 1)
AchDef("stolen10", "Inside Job", "The robber got 10 boxes", "stolen", 10)
AchDef("det1", "Clock Watcher", "First detention request", "detention", 1)
AchDef("det25", "Time Is Money", "25 detention requests", "detention", 25)
AchDef("money1000", "Piggy Bank", "Requested $1,000 in detention", "money", 1000)
AchDef("money10000", "Detention Tycoon", "Requested $10,000 in detention", "money", 10000)
AchDef("late1", "Nice Try", "Caught a late driver", "late", 1)
AchDef("late10", "Not On My Watch", "Caught 10 late drivers", "late", 10)
AchDef("upd25", "Where You At?", "25 update requests", "update", 25)
AchDef("upd250", "Dispatch Radar", "250 update requests", "update", 250)
AchDef("conf25", "Locked & Loaded", "25 confirmations", "confirm", 25)
AchDef("na10", "Voicemail Veteran", "Couldn't reach them 10 times", "noanswer", 10)
AchDef("gm50", "Rise & Grind", "Typed gm 50 times", "gm", 50)
AchDef("ty100", "Polite Pro", "Typed ty 100 times", "ty", 100)
AchDef("updt100", "Status Seeker", "Typed updt 100 times", "updt", 100)
AchDef("stop1", "Emergency Brake", "Used the kill switch", "stop", 1)
AchDef("dawn", "Dawn Patrol", "Used a hotkey before 7 AM", "dawn", 1)
AchDef("night", "Night Shift", "Used a hotkey after 9 PM", "night", 1)
AchDef("week", "Full Week Haul", "5 weekdays in a row", "beststreak", 5)
AchDef("days30", "Seasoned Driver", "Used the script on 30 days", "days", 30)
AchDef("pedal", "Pedal to the Metal", "5 hotkeys in 2 minutes", "pedal", 1)
AchDef("hammer", "Hammer Down", "50 hotkeys in one day", "daymax", 50)
AchDef("forklift", "Forklift Certified", "Called the forklift driver out", "forklift", 1)
AchDef("afterhours", "After Hours", "Found the secret warehouse party", "afterhours", 1)
AchDef("tgif", "TGIF", "Worked through the Friday party", "tgif", 1)
AchDef("podreq10", "Paper Chaser", "Asked for 10 PODs", "podreq", 10)
AchDef("driver25", "Who's Driving?", "25 driver details requests", "driver", 25)
AchDef("layover1", "Overnighter", "First layover request", "layover", 1)
AchDef("bigdet250", "Big Ticket", "One detention worth $250 or more", "bigdet", 250)
AchDef("saved1h", "Hour Back", "Saved 1 hour of typing", "saved", 3600)
AchDef("saved10h", "Day Off", "Saved 10 hours of typing", "saved", 36000)
AchDef("saved40h", "Paid Vacation", "Saved a whole 40-hour week", "saved", 144000)
AchDef("custom1", "Made It Mine", "Used one of your own shortcuts", "custom", 1)
AchDef("custom100", "House Style", "Used your own shortcuts 100 times", "custom", 100)
AchDef("picker25", "Menu Person", "Picked from the list 25 times", "picker", 25)
AchDef("streak20", "Month Strong", "20 workdays in a row", "beststreak", 20)
AchDef("reader", "Under the Hood", "Peeked at what the script can read", "reader", 1)
AchDef("yard1", "Dock Open", "Unloaded a truck in the menu yard", "trucks", 1)
AchDef("yard25", "Savage Mode", "Unloaded 25 trucks in the menu yard", "trucks", 25)
AchDef("pallets100", "Pallet Jack", "100 pallets unloaded in the yard", "pallets", 100)

; Tiles in the menu: one per group (tiers shown as stars)
ACH_GROUPS := [
    {label: "PODs", icon: "📦", ids: ["pod1", "pod25", "pod100", "pod500"], secret: false},
    {label: "Thank-yous", icon: "🤝", ids: ["reply10", "reply100", "reply500"], secret: false},
    {label: "Snoozes", icon: "💤", ids: ["snooze10", "snooze100", "snooze500"], secret: false},
    {label: "Robbers foiled", icon: "🚓", ids: ["foiled1", "foiled25", "foiled100"], secret: false},
    {label: "Boxes stolen", icon: "🥷", ids: ["stolen1", "stolen10"], secret: false},
    {label: "Detention", icon: "💰", ids: ["det1", "bigdet250", "det25", "money1000", "money10000"], secret: false},
    {label: "Requests", icon: "📝", ids: ["podreq10", "driver25", "layover1"], secret: false},
    {label: "Time saved", icon: "⏱", ids: ["saved1h", "saved10h", "saved40h"], secret: false},
    {label: "Your shortcuts", icon: "✏", ids: ["custom1", "custom100", "picker25"], secret: false},
    {label: "Truck yard", icon: "🏭", ids: ["yard1", "yard25", "pallets100"], secret: false},
    {label: "Late drivers", icon: "⏰", ids: ["late1", "late10"], secret: false},
    {label: "Updates", icon: "📍", ids: ["upd25", "upd250"], secret: false},
    {label: "Confirm & call", icon: "📞", ids: ["conf25", "na10"], secret: false},
    {label: "Typing", icon: "⌨", ids: ["gm50", "ty100", "updt100"], secret: false},
    {label: "Habits", icon: "📅", ids: ["dawn", "night", "week", "streak20", "days30"], secret: false},
    {label: "Speed", icon: "🏁", ids: ["pedal", "hammer", "stop1"], secret: false},
    {label: "Secret", icon: "🚜", ids: ["forklift"], secret: true},
    {label: "Secret", icon: "🪩", ids: ["afterhours"], secret: true},
    {label: "Secret", icon: "🎉", ids: ["tgif"], secret: true},
    {label: "Secret", icon: "🔧", ids: ["reader"], secret: true}
]
; secret tiles show the achievement's own name once found
for grp in ACH_GROUPS
    if grp.secret
        grp.label := ACH_BY_ID[grp.ids[1]].name

LoadStats() {
    global UNLOCKED
    for key in STAT_KEYS {
        v := 0
        try v := IniRead(INI_FILE, "stats", key, 0)
        STATS[key] := IsNumber(v) ? Number(v) : 0
    }
    UNLOCKED := Map()
    try {
        for line in StrSplit(IniRead(INI_FILE, "achievements"), "`n", "`r")
            if (p := InStr(line, "="))
                UNLOCKED[SubStr(line, 1, p - 1)] := SubStr(line, p + 1)
    }
}

; Reads a stat (0 if it doesn't exist yet). Loads the stats file if needed.
StatGet(key) {
    if !STATS.Count
        try LoadStats()
    return STATS.Has(key) ? STATS[key] : 0
}

; Today / this-week counters for the menu cards.
PeriodAdd(key, inc) {
    for sec, stamp in Map("today", FormatTime(, "yyyyMMdd"), "week", FormatTime(, "YWeek")) {
        try {
            if (IniRead(INI_FILE, sec, "stamp", "") != stamp) {
                IniDelete(INI_FILE, sec)
                IniWrite(stamp, INI_FILE, sec, "stamp")
            }
            IniWrite(Number(IniRead(INI_FILE, sec, key, 0)) + inc, INI_FILE, sec, key)
        }
    }
}

PeriodGet(sec, key) {
    stamp := (sec = "today") ? FormatTime(, "yyyyMMdd") : FormatTime(, "YWeek")
    try {
        if (IniRead(INI_FILE, sec, "stamp", "") = stamp)
            return Number(IniRead(INI_FILE, sec, key, 0))
    }
    return 0
}

; Adds to a stat, saves it, and checks for new achievements.
Stat(key, inc := 1) {
    try PeriodAdd(key, inc)
    if SAVE_SECONDS.Has(key) {
        try TimeSaved(SAVE_SECONDS[key] * inc, key)
        try WeekAdd("a", inc), WeekAdd("s", SAVE_SECONDS[key] * inc)   ; for the 12-week chart
    }
    if (key = "money") {
        try WeekAdd("m", inc)
        try DayAdd("money", inc)
    } else if (key = "reply")
        try DayAdd(key, inc)                          ; for "vs yesterday" on the menu (PODs are counted per day by TimeSaved: kind "pod")
    if (key = "confirm")
        try DayAdd("call", inc)                       ; calls per day, for the Home tab
    if (key != "pallets")                             ; truck-yard tick: fires very often, no per-day key
        try DayAdd("k_" key, (key = "money") ? 1 : inc)   ; per-key daily count (<yyyyMMdd>_k_<key>) for the dashboard; pruned with [daily]
    StatGet(key)
    if !STATS.Has(key)
        STATS[key] := 0
    STATS[key] += inc
    try IniWrite(STATS[key], INI_FILE, "stats", key)
    AchCheck()
}

; Adds to this week's total ("a" actions, "s" seconds saved, "m" $ requested).
WeekAdd(field, amount) {
    k := FormatTime(, "YWeek") "_" field
    IniWrite(Round(Number(IniRead(INI_FILE, "weeks", k, 0)) + amount, 2), INI_FILE, "weeks", k)
}
; Adds to today's total of something (kept 35 days with the daily counts).
DayAdd(field, amount) {
    k := FormatTime(, "yyyyMMdd") "_" field
    IniWrite(Round(Number(IniRead(INI_FILE, "daily", k, 0)) + amount, 2), INI_FILE, "daily", k)
    DailyPrune()
}
; Once a day, on any daily write: forget [daily] entries (counts and _k_ keys) older than 35 days (month chart).
DailyPrune() {
    static last := ""
    today := FormatTime(, "yyyyMMdd")
    if (last = today)
        return
    if (last = "")
        last := IniRead(INI_FILE, "stats", "dailyPruned", "")
    if (last = today)
        return
    last := today
    IniWrite(today, INI_FILE, "stats", "dailyPruned")
    try for line in StrSplit(IniRead(INI_FILE, "daily"), "`n", "`r")
        if (p := InStr(line, "=")) && RegExMatch(line, "^\d{8}") && DateDiff(today, SubStr(line, 1, 8), "Days") > 35
            IniDelete(INI_FILE, "daily", SubStr(line, 1, p - 1))
}

; Count of one hotkey/shortcut on one day (day = "yyyyMMdd", default today). From [daily] "<day>_k_<key>".
DailyKeyCount(key, day := "") {
    try return Number(IniRead(INI_FILE, "daily", (day != "" ? day : FormatTime(, "yyyyMMdd")) "_k_" key, 0))
    return 0
}
; Sorted list of keys that have per-day data (for a metric picker).
DailyKeyList() {
    seen := Map(), out := []
    try for line in StrSplit(IniRead(INI_FILE, "daily"), "`n", "`r")
        if RegExMatch(line, "^\d{8}_k_([^=]+)=", &m) && !seen.Has(m[1])
            seen[m[1]] := 1, out.Push(m[1])
    return out.Length > 1 ? StrSplit(Sort(StrJoin(out, "`n"), "D`n"), "`n") : out
}
StrJoin(arr, sep) {
    s := ""
    for v in arr
        s .= (A_Index > 1 ? sep : "") v
    return s
}

; =====================================================================
;  RECAP CARDS
;  Weekly: a normal centred card, once per ISO week ([runtime] recap_week), on the first
;  start / menu open of a workday. Daily: a small no-focus corner card, once per workday
;  ([runtime] recap_day), Tuesday to Friday. Setting "recap": Daily / Weekly / Off.
;  Never during the first-run tour, never on top of a call card or send-confirmation box.
; =====================================================================
MODAL_N := 0                                              ; open call card / confirmation box / detention / layover cards
RECAP := {wgui: "", dgui: "", left: 0, tries: 0, whome: 0, wleft: 0, wact: false, dx: 0}
OnMessage(0x202, RecapClickAny)                           ; WM_LBUTTONUP: backup way to close a recap card
; What you can do the most of in a day (daily card): keys = [daily] hotkey counts; the "all" stand-in = every action, used when no key data exists.
RECAP_ACTS := [{id: "pod", keys: ["pod"], title: "a POD day", many: "PODs", one: "POD", col: "good"}
    , {id: "call", keys: ["confirm", "noanswer"], title: "a calls day", many: "calls", one: "call", col: "accent"}
    , {id: "reply", keys: ["reply"], title: "a reply day", many: "replies", one: "reply", col: "4FA3FF"}
    , {id: "snooze", keys: ["snooze"], title: "a snooze day", many: "snoozes", one: "snooze", col: "FF7EB6"}
    , {id: "det", keys: ["detention"], title: "a detention day", many: "detention requests", one: "detention request", col: "gold"}
    , {id: "req", keys: ["update", "driver", "podreq", "eta", "layover", "lumper"], title: "a check-in day", many: "check-ins", one: "check-in", col: "B07CFF"}]
RECAP_ACT_ALL := {id: "all", keys: [], title: "a busy day", many: "actions", one: "action", col: "accent"}

; Waits for a card to close and counts it as open meanwhile (so a recap never lands on top of it).
ModalWait(hwnd) {
    global MODAL_N
    MODAL_N += 1
    try {
        WinWaitClose("ahk_id " hwnd)
    } finally {
        MODAL_N -= 1
    }
}

RecapRetry() => RecapCheck(true)

; Called on start and on every fresh menu open. Safe to call often: each card is once per week / day.
RecapCheck(retry := false) {
    if (CFG["recap"] = "Off")
        return
    toured := 0
    try toured := IniRead(INI_FILE, "runtime", "toured", 0)
    if (toured != 1 || TOUR.on || A_WDay = 1 || A_WDay = 7)   ; tour not seen yet / running, or weekend
        return
    if !retry
        RECAP.tries := 0
    if (MODAL_N > 0 || WinExist("ahk_class #32770 ahk_pid " ProcessExist())) {   ; a card or one of our MsgBoxes (#32770) is open: try again in 30 s, a few times
        if (RECAP.tries < 4) {
            RECAP.tries += 1
            SetTimer(RecapRetry, -30000)
        }
        return
    }
    wk := FormatTime(A_Now, "YWeek"), today := FormatTime(A_Now, "yyyyMMdd")
    rt := IniSection("runtime")
    if (rt.Get("recap_week", "") != wk) {                    ; this week's card is due
        try IniWrite(wk, INI_FILE, "runtime", "recap_week")
        if RecapWeekly(false) {
            try IniWrite(today, INI_FILE, "runtime", "recap_day")
            return
        }
    }
    if (CFG["recap"] = "Daily" && A_WDay != 2 && rt.Get("recap_day", "") != today) {
        try IniWrite(today, INI_FILE, "runtime", "recap_day")
        RecapDaily()
    }
}

RecapData(daily) {
    out := Map()
    for m in ["c:call", "c:pod", "c:s", "c:money"]
        out[m] := TileMetricSeries(m, "all", daily)
    return out
}
RecapAt(ser, ago) => (ago >= 0 && ago < ser.Length) ? ser[ser.Length - ago] : 0       ; ago 0 = today
RecapSum(ser, a, b) {                                                                  ; days a..b ago
    s := 0
    Loop b - a + 1
        s += RecapAt(ser, a + A_Index - 1)
    return s
}
RecapFmt(metric, v) {
    if (metric = "c:s") {
        m := Round(v / 60)
        return v < 60 ? Round(v) "s" : (m >= 60 ? (m // 60) "h " Mod(m, 60) "m" : m "m")
    }
    return TileFmt(metric, v)
}
; [text, colour] for "now vs before"
RecapDelta(metric, cur, prev) {
    d := cur - prev
    if (Abs(d) < 0.005)
        return ["same as before", UI_DIM]
    return d > 0 ? ["▲ " RecapFmt(metric, d), UI_GOOD] : ["▼ " RecapFmt(metric, -d), UI_BAD]
}
; Top n hotkeys over days a..b ago: [[count, key], ...]
RecapTopKeys(daily, a, b, n) {
    sums := []
    for k in DailyKeyList() {
        if (k = "money" || k = "pallets")
            continue
        s := 0
        Loop b - a + 1 {
            day := FormatTime(DateAdd(A_Now, -(a + A_Index - 1), "Days"), "yyyyMMdd")
            try s += Number(daily.Get(day "_k_" k, 0))
        }
        if (s > 0)
            sums.Push([s, k])
    }
    out := []
    while (out.Length < n && sums.Length) {
        bi := 1
        for i, it in sums
            if (it[1] > sums[bi][1])
                bi := i
        out.Push(sums.RemoveAt(bi))
    }
    return out
}
RecapKeyName(k) {
    nm := StrReplace(TileMetricName("k:" k), "&&", "&")
    return StrUpper(SubStr(nm, 1, 1)) SubStr(nm, 2)
}

; ---- recap card charts: small pictures drawn by the same code as the Home tiles (TileChartBmp) ----
RecapCol(c) => (c = "accent") ? UI_ACCENT : (c = "good") ? UI_GOOD : (c = "gold") ? UI_GOLD : c

; One chart picture on a recap card (logical px, like TilePic). Falls back to a short text if GDI+ fails.
RecapChart(g, list, x, y, w, h, typ, ser, cols, names, tot, n, mets, ex := "") {
    TilePic(g, list, x, y, w, h, () => TileChartBmp(w, h, typ, ser, cols, names, tot, n, mets, 0, 0, ex))
}

; Running total Mon-Fri of a day series for the week `wk` weeks back (1 = last week); sm = days since this Monday.
RecapWeekRow(sr, sm, wk) {
    row := [], cum := 0, L := sr.Length
    Loop 5 {
        d := sm + 7 * wk - (A_Index - 1)
        cum += (d >= 0 && d < L) ? sr[L - d] : 0
        row.Push(cum)
    }
    return row
}

; The quiet "nothing yet" line where a chart would be.
RecapNoData(g, x, y, w, h) {
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" x " y" y " w" w " h" h " Center +0x200 Background" UI_PANEL, "No data yet")
}

; A small tile: dim caption over a bold value.
RecapChip(g, x, y, w, h, cap, val, col) {
    TileBgPic(g, [], x, y, w, h)
    g.SetFont("s8 w700 c" UI_DIM, "Segoe UI")
    g.AddText("x" (x + 12) " y" (y + 5) " w" (w - 24) " h16 +0x200 Background" UI_PANEL, cap)
    g.SetFont("s12 w700 c" col, "Segoe UI")
    g.AddText("x" (x + 12) " y" (y + 21) " w" (w - 24) " h22 +0x200 Background" UI_PANEL, val)
}

; A rounded tile with a small caption; the chart goes at (x + 8, y + 22, w - 16, h - 30).
RecapTile(g, list, x, y, w, h, cap) {
    TileBgPic(g, list, x, y, w, h)
    g.SetFont("s8 w700 c" UI_DIM, "Segoe UI")
    list.Push(g.AddText("x" (x + 10) " y" (y + 5) " w" (w - 20) " h16 +0x200 Background" UI_PANEL, cap))
}

; Count of one activity on the day `dago` days ago.
RecapActCount(daily, act, dago) {
    day := FormatTime(DateAdd(A_Now, -dago, "Days"), "yyyyMMdd"), s := 0
    if !act.keys.Length
        return IniNum(daily, day)
    for k in act.keys
        s += IniNum(daily, day "_k_" k)
    return s
}

; Yesterday's top activity (most counts), or the "all actions" stand-in, or "" when there is nothing.
RecapPickAct(daily, ya) {
    best := "", bc := 0
    for act in RECAP_ACTS {
        c := RecapActCount(daily, act, ya)
        if (c > bc)
            best := act, bc := c
    }
    if IsObject(best)
        return best
    return (RecapActCount(daily, RECAP_ACT_ALL, ya) > 0) ? RECAP_ACT_ALL : ""
}

; Days-ago of the last n workdays up to `start` days ago, newest first.
RecapWorkDays(start, n) {
    out := [], d := start
    while (out.Length < n) {
        d := RecapWorkAgo(d)
        out.Push(d), d += 1
    }
    return out
}

; Average of the same weekday in the 4 weeks before (only days that had any): {avg, n}.
RecapUsual(daily, act, ya) {
    s := 0, n := 0
    Loop 4 {
        c := RecapActCount(daily, act, ya + 7 * A_Index)
        if (c > 0)
            s += c, n += 1
    }
    return {avg: n ? Round(s / n) : 0, n: n}
}

; Busiest hour of a day as "10a" / "2p", "" when [hours] has nothing.
RecapPeakHour(dago) {
    hrs := IniSection("hours"), day := FormatTime(DateAdd(A_Now, -dago, "Days"), "yyyyMMdd"), bh := -1, bc := 0
    Loop 24 {
        c := IniNum(hrs, day Format("{:02}", A_Index - 1))
        if (c > bc)
            bc := c, bh := A_Index - 1
    }
    return (bh < 0) ? "" : (Mod(bh, 12) = 0 ? 12 : Mod(bh, 12)) (bh >= 12 ? "p" : "a")
}

; Time saved per hotkey (count x SAVE_SECONDS) over days a..b ago, top n: [{key, v}].
RecapSavedBy(daily, a, b, n) {
    rows := [], out := []
    for key, secs in SAVE_SECONDS {
        cnt := 0
        Loop b - a + 1
            cnt += IniNum(daily, FormatTime(DateAdd(A_Now, -(a + A_Index - 1), "Days"), "yyyyMMdd") "_k_" key)
        if (cnt > 0)
            rows.Push({key: key, v: cnt * secs})
    }
    while (out.Length < n && rows.Length) {
        bi := 1
        for i, r in rows
            if (r.v > rows[bi].v)
                bi := i
        out.Push(rows.RemoveAt(bi))
    }
    return out
}

RecapOpenHome() {
    MNU.tab := "home"
    SetTimer(() => ShowMenu(), -30)
}

; The weekly card. force = opened by hand from Home (shows a note instead of staying quiet).
; Returns true when a card was shown.
RecapWeekly(force := false) {
    daily := TileDailyMap(), ser := RecapData(daily)
    sm := Mod(A_WDay + 5, 7)                                 ; days since Monday
    a := sm + 1, b := sm + 7, pa := sm + 8, pb := sm + 14    ; last week / the week before, as "days ago"
    mets := [["c:call", "CALLS"], ["c:pod", "PODs"], ["c:s", "TIME SAVED"], ["c:money", "DETENTION $"]]
    cur := Map(), prv := Map(), any := 0
    for mt in mets {
        cur[mt[1]] := RecapSum(ser[mt[1]], a, b), prv[mt[1]] := RecapSum(ser[mt[1]], pa, pb)
        any += cur[mt[1]]
    }
    if (any <= 0) {
        if force
            try TrayTip("Nothing logged last week yet. The recap fills up as you use Haulkey.", "Haulkey", "Mute")
        return false
    }
    if IsObject(RECAP.wgui)
        try RECAP.wgui.Destroy()
    rangeTxt := FormatTime(DateAdd(A_Now, -b, "Days"), "MMM d") " - " FormatTime(DateAdd(A_Now, -a, "Days"), "MMM d")
    W := 540, X := 22, cw := W - 2 * X
    ; --- data: last week vs the week before vs the best of the 4 before that (running totals Mon-Fri) ---
    wsr := TileMetricSeries("c:all", 42, daily)
    wrow := (wk) => RecapWeekRow(wsr, sm, wk)
    r1 := wrow(1), r2 := wrow(2), bestW := 2, bestR := r2
    Loop 4 {                                                 ; weeks 2..5 back
        rr := wrow(A_Index + 1)
        if (rr[5] > bestR[5])
            bestW := A_Index + 1, bestR := rr
    }
    lt := r1[5], pt := r2[5], bt := bestR[5]
    if (lt > pt && pt > 0)
        vtxt := "Yes: " Thou(lt) " actions, up " Round(100 * (lt - pt) / pt) "% on the week before", vcol := UI_GOOD
    else if (lt > pt)
        vtxt := "Yes: " Thou(lt) " actions, and nothing to compare with before", vcol := UI_GOOD
    else if (lt < pt)
        vtxt := "Not this time: " Thou(lt) " actions, " Thou(pt - lt) " fewer than the week before", vcol := UI_WARN
    else
        vtxt := "A dead heat with the week before (" Thou(lt) " actions)", vcol := UI_DIM
    medal := (lt > 0 && lt >= bt && bt > 0)
    g := Gui("+AlwaysOnTop -Caption +ToolWindow")
    RECAP.wgui := g
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)
    g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
    g.AddText("x" X " y16 w" (cw - 40), "LAST WEEK  ·  " rangeTxt)
    g.SetFont("s16 w700 c" UI_TEXT, "Segoe UI")
    g.AddText("x" X " y34 w" (cw - 40) " h30 +0x200", "Did you beat the week before?")
    g.SetFont("s10 w600 c" vcol, "Segoe UI")
    g.AddText("x" X " y64 w" cw " h20 +0x200", vtxt (medal ? "   ★ best of the last 5 weeks" : ""))
    g.SetFont("s12 w700 c" UI_DIM, "Segoe UI")
    g.AddText("x" (W - 44) " y12 w32 h32 Center +0x200 +0x100", "✕").OnEvent("Click", (*) => RecapWeeklyDone("✕"))   ; always-there close
    ; --- row 1: the wow lines + stacked columns by type ---
    colw := (cw - 8) // 2, gap := 8                          ; ONE column split + ONE gap for row 1, the chips and the buttons
    y := 94, lw := colw, rw := cw - colw - gap, th := 176, ch := th - 30
    RecapTile(g, [], X, y, lw, th, "RUNNING TOTAL, MON-FRI")
    nm2 := (bestW = 2) ? "Week before (best) " Thou(pt) : "Week before " Thou(pt)
    sers := [r1, r2], cls := [UI_ACCENT, UI_DIM], nms := ["Last week " Thou(lt), nm2], dsh := [false, true]
    if (bestW != 2)
        sers.Push(bestR), cls.Push(UI_GOLD), nms.Push("Best of 4 before " Thou(bt)), dsh.Push(true)
    mm := [], tt := []
    for s in sers
        mm.Push("c:all"), tt.Push(s[5])
    if (lt + pt + bt > 0)
        RecapChart(g, [], X + 8, y + 22, lw - 16, ch, "line", sers, cls, nms, tt, 5, mm, {xl: ["Mon", "Tue", "Wed", "Thu", "Fri"], dash: dsh})
    else
        RecapNoData(g, X + 8, y + 22, lw - 16, ch)
    RecapTile(g, [], X + lw + 8, y, rw, th, "WHAT FILLED THE WEEK")
    cats := ["rep", "pod", "req", "snz", "typ"], ccol := ["4FA3FF", UI_GOOD, "B07CFF", "FF7EB6", "2EC4B6"]
    cs := [], cn := [], cm := [], ctot := [], csum := 0
    for cat in cats {
        cser := TileMetricSeries("c:" cat, 42, daily), row := [], rs := 0
        Loop 5 {
            d := sm + 7 - (A_Index - 1), v := (d >= 0 && d <= 41) ? cser[42 - d] : 0
            row.Push(v), rs += v
        }
        cs.Push(row), cn.Push(TileMetricName("c:" cat)), cm.Push("c:" cat), ctot.Push(rs), csum += rs
    }
    if (csum > 0)
        RecapChart(g, [], X + lw + 16, y + 22, rw - 16, ch, "stack", cs, ccol, cn, ctot, 5, cm, {xl: ["Mon", "Tue", "Wed", "Thu", "Fri"]})
    else
        RecapNoData(g, X + lw + 16, y + 22, rw - 16, ch)
    y += th + 8
    ; --- row 2: time saved per hotkey (top 5) ---
    sb := RecapSavedBy(daily, a, b, 5), bh := 112
    RecapTile(g, [], X, y, cw, bh, "TIME SAVED PER HOTKEY")
    if sb.Length {
        bs := [], bn := [], bt2 := [], bm := [], bc := []
        for r in sb
            bs.Push([r.v]), bn.Push(RecapKeyName(r.key)), bt2.Push(r.v), bm.Push("x:savedby"), bc.Push(UI_ACCENT)
        RecapChart(g, [], X + 8, y + 22, cw - 16, bh - 30, "bar", bs, bc, bn, bt2, 1, bm)
    } else
        RecapNoData(g, X + 8, y + 22, cw - 16, bh - 30)
    y += bh + 8
    ; --- chips: detention $ and the hotkey of the week ---
    chh := 46, keys := RecapTopKeys(daily, a, b, 1)
    RecapChip(g, X, y, colw, chh, "DETENTION $ LAST WEEK", "$" Money(cur["c:money"]), UI_GOLD)
    RecapChip(g, X + colw + gap, y, rw, chh, "HOTKEY OF THE WEEK", keys.Length ? RecapKeyName(keys[1][2]) "  ·  " Thou(keys[1][1]) "×" : "none yet", UI_ACCENT)
    y += chh + 14
    bw := colw
    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    hm := g.AddText("x" X " y" y " w" bw " h36 Center +0x200 +0x100 Background" UI_ACCENT, "Open Home")
    hm.OnEvent("Click", RecapWeeklyHome)
    RECAP.whome := hm.Hwnd
    g.SetFont("s10 w600 c" UI_TEXT, "Segoe UI")
    TileBgPic(g, [], X + colw + gap, y, rw, 36)
    g.AddText("x" (X + colw + gap) " y" y " w" rw " h36 Center +0x200 +0x100 Background" UI_PANEL, "Close").OnEvent("Click", (*) => RecapWeeklyDone("Close button"))
    g.OnEvent("Escape", (*) => RecapWeeklyDone("Esc (gui)"))
    g.OnEvent("Close", (*) => RecapWeeklyDone("window close"))
    H := y + 36 + 22
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &bt)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    RECAP.wleft := 60000, RECAP.wact := false
    g.Show("NA x" (l + (r - l - sw) // 2) " y" (t + (bt - t - sh) // 2) " w" W " h" H)   ; NA: never grabs focus from a timer
    ; no GlassPopup here: solid rounded card, nothing sits between the mouse and the buttons
    try {
        HotIf(RecapCardUp)
        Hotkey("~Escape", (*) => RecapEscape(), "On")
    }
    HotIf()
    SetTimer(RecapWeeklyTick, 250)
    Log("recap: shown")
    return true
}
RecapCardUp(*) => IsObject(RECAP.wgui) || IsObject(RECAP.dgui) || IsObject(HOL.gui) || IsObject(FILL_CARD.gui)   ; (holiday + fill cards share this Esc)
RecapEscape() {
    if IsObject(FILL_CARD.gui)
        SetTimer(FillCardClose, -10)
    if IsObject(RECAP.wgui)
        SetTimer(() => RecapWeeklyDone("Esc hotkey"), -10)
    if IsObject(RECAP.dgui)
        SetTimer(() => RecapDailyClose("Esc hotkey"), -10)
    if IsObject(HOL.gui)
        SetTimer(HolClose, -10)
}
; Every way of closing the weekly card ends here.
RecapWeeklyDone(how := "?") {
    SetTimer(RecapWeeklyTick, 0)
    if !IsObject(RECAP.wgui)
        return
    g := RECAP.wgui
    RECAP.wgui := ""
    try g.Destroy()
    Log("recap: closed via " how)
}
RecapWeeklyHome(*) {
    RecapWeeklyDone("Open Home")
    RecapOpenHome()
}
; Waits for the mouse: first time it is over the card the card is activated (so Esc works); closes itself after 60 s.
RecapWeeklyTick() {
    if !IsObject(RECAP.wgui)
        return SetTimer(RecapWeeklyTick, 0)
    try {
        hw := RECAP.wgui.Hwnd
        if !WinExist("ahk_id " hw)
            return RecapWeeklyDone("window gone")
        MouseGetPos(, , &win)
        if (win = hw)                                    ; mouse on the card: no countdown (never grabs focus; Esc works via the hotkey)
            return
    } catch
        return RecapWeeklyDone("tick error")
    RECAP.wleft -= 250
    if (RECAP.wleft <= 0)
        RecapWeeklyDone("60 s timeout")
}
; Any click on the card (except Open Home, which does its own thing) closes it; daily card: ✕ closes, anywhere else opens Home.
RecapClickAny(wParam, lParam, msg, hwnd) {
    try {
        root := DllCall("GetAncestor", "Ptr", hwnd, "UInt", 2, "Ptr")
        if (IsObject(RECAP.wgui) && root = RECAP.wgui.Hwnd && hwnd != RECAP.whome)
            SetTimer(() => RecapWeeklyDone("click"), -10)
        else if (IsObject(RECAP.dgui) && root = RECAP.dgui.Hwnd) {
            if (hwnd = RECAP.dx)
                SetTimer(() => RecapDailyClose("✕"), -10)
            else
                SetTimer(RecapDailyClick, -10)
        }
    }
}

; Short useful tip: a hotkey not used in the last 14 days, else a generic one.
; "days ago" of the latest workday (Mon-Fri) that is `start` days ago or older
RecapWorkAgo(start) {
    n := start
    while (Mod(A_WDay - 1 - n + 70, 7) + 1 = 1 || Mod(A_WDay - 1 - n + 70, 7) + 1 = 7)   ; 1 = Sunday, 7 = Saturday
        n += 1
    return n
}

RecapTip(daily) {
    cands := []
    for row in HELP_ROWS {
        if (row.Length < 2 || SubStr(row[1], 1, 1) != "@")
            continue
        k := SubStr(row[1], 2)
        if !SAVE_SECONDS.Has(k)                              ; only hotkeys that are counted per day
            continue
        used := false
        Loop 14
            if (Number(daily.Get(FormatTime(DateAdd(A_Now, -A_Index + 1, "Days"), "yyyyMMdd") "_k_" k, 0)) > 0) {
                used := true
                break
            }
        if !used
            cands.Push(row[2])
    }
    if cands.Length
        return "Tip: you haven't used `"" StrReplace(cands[Random(1, cands.Length)], "&&", "&") "`" in 2 weeks. It's in the Shortcuts tab."
    tips := ["Tip: Templates on Home swaps your whole dashboard in one click."
           , "Tip: right-click any tile on Home to change its chart or numbers."
           , "Tip: Ctrl+Alt+H opens this menu any time, Esc tucks it away."
           , "Tip: Customize on Home lets you rearrange and resize the tiles."]
    return tips[Random(1, tips.Length)]
}

; The small corner card: yesterday's numbers vs the day before. Returns true when shown.
RecapDaily() {
    daily := TileDailyMap()
    ya := RecapWorkAgo(1)                                    ; last workday (Tuesday: Monday)
    act := RecapPickAct(daily, ya)
    if !IsObject(act)                                        ; yesterday has no data: stay quiet
        return false
    RecapDailyClose()
    cnt := RecapActCount(daily, act, ya), usual := RecapUsual(daily, act, ya)
    wdn := FormatTime(DateAdd(A_Now, -ya, "Days"), "dddd")
    if !usual.n
        vtxt := "no usual " wdn " to compare with yet", vcol := UI_DIM
    else if (cnt > usual.avg)
        vtxt := "▲ " (cnt - usual.avg) " above a usual " wdn, vcol := UI_GOOD
    else if (cnt < usual.avg)
        vtxt := "▼ " (usual.avg - cnt) " below a usual " wdn, vcol := UI_BAD
    else
        vtxt := "right on a usual " wdn, vcol := UI_DIM
    ; last 10 workdays of this activity, oldest first (the last point is yesterday)
    wl := RecapWorkDays(ya, 10), c := {daily: daily, act: act, ya: ya, cnt: cnt, ser: [], xl: [], sum: 0}
    Loop wl.Length {
        d := wl[wl.Length - A_Index + 1], v := RecapActCount(daily, act, d)
        c.ser.Push(v), c.sum += v
        c.xl.Push(A_Index = wl.Length ? "Yest" : FormatTime(DateAdd(A_Now, -d, "Days"), "ddd"))
    }
    last := -1                                               ; the graph set rotates: never the same one two days in a row
    try last := Integer(IniRead(INI_FILE, "state", "recap_layout", -1))
    lay := (last < 0 || last > 3) ? Random(0, 3) : Mod(last + 1, 4)
    try IniWrite(lay, INI_FILE, "state", "recap_layout")
    W := 360, X := 16, cw := W - 2 * X
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")   ; E0x08000000: never takes focus
    RECAP.dgui := g
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    ctls := [g.AddText("x0 y0 w" W " h4 Background" UI_ACCENT)]
    g.SetFont("s8 w700 c" UI_ACCENT, "Segoe UI")
    ctls.Push(g.AddText("x" X " y12 w150", "YESTERDAY  ·  " StrUpper(FormatTime(DateAdd(A_Now, -ya, "Days"), "ddd"))))
    g.SetFont("s7 w400 c" UI_DIM, "Segoe UI")
    ctls.Push(g.AddText("x" (W - X - 170 - 14) " y13 w170 Right", "click to open Home"))
    g.SetFont("s13 w700 c" UI_TEXT, "Segoe UI")
    ctls.Push(g.AddText("x" X " y28 w" cw " h26 +0x200", "Yesterday was " act.title))
    g.SetFont("s9 w600 c" vcol, "Segoe UI")
    ctls.Push(g.AddText("x" X " y54 w" cw " h18 +0x200", cnt " " (cnt = 1 ? act.one : act.many) "  ·  " vtxt))
    y := 80
    switch lay {
        case 0: y := RecapDailyLay0(g, ctls, X, y, cw, c)
        case 1: y := RecapDailyLay1(g, ctls, X, y, cw, c)
        case 2: y := RecapDailyLay2(g, ctls, X, y, cw, c)
        default: y := RecapDailyLay3(g, ctls, X, y, cw, c)
    }
    ; clicks are handled by RecapClickAny (WM_LBUTTONUP): ✕ closes at once, anywhere else opens Home
    g.SetFont("s10 w700 c" UI_DIM, "Segoe UI")
    dxc := g.AddText("x" (W - 32) " y6 w26 h24 Center +0x200 +0x100", "✕")
    dxc.OnEvent("Click", (*) => RecapDailyClose("✕"))      ; fallback; safe if RecapClickAny also closes it
    RECAP.dx := dxc.Hwnd
    H := y + 10
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &bt)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96), pad := Round(16 * A_ScreenDPI / 96)
    g.Show("NA x" (r - sw - pad) " y" (bt - sh - pad) " w" W " h" H)   ; NA: shown without stealing focus
    RECAP.left := 10000                                      ; (no GlassPopup: solid card, clicks always reach it)
    try {
        HotIf(RecapCardUp)
        Hotkey("~Escape", (*) => RecapEscape(), "On")
    }
    HotIf()
    SetTimer(RecapDailyTick, 250)
    return true
}
; ---- the four graph sets of the daily card (each takes the card, x / y / width and the data object c; returns the next y) ----
; Set 0: line of the activity + donut of what yesterday was made of.
RecapDailyLay0(g, ls, x, y, w, c) {
    col := RecapCol(c.act.col)
    RecapTile(g, ls, x, y, w, 114, "LAST 10 WORKDAYS")
    RecapChart(g, ls, x + 8, y + 22, w - 16, 84, "line", [c.ser], [col], [c.act.many], [c.sum], 10, ["c:all"], {xl: c.xl})
    y += 122
    mix := []
    for a in RECAP_ACTS {
        n := RecapActCount(c.daily, a, c.ya)
        if (n > 0)
            mix.Push({a: a, n: n})
    }
    RecapTile(g, ls, x, y, w, 98, "WHAT YESTERDAY WAS MADE OF")
    if mix.Length {
        ser := [], cols := [], names := [], tot := [], mets := []
        while mix.Length {
            bi := 1
            for i, it in mix
                if (it.n > mix[bi].n)
                    bi := i
            it := mix.RemoveAt(bi)
            ser.Push([it.n]), cols.Push(RecapCol(it.a.col)), names.Push(it.a.many), tot.Push(it.n), mets.Push("c:all")
        }
        RecapChart(g, ls, x + 8, y + 22, w - 16, 68, "pie", ser, cols, names, tot, 1, mets)
    } else
        RecapNoData(g, x + 8, y + 22, w - 16, 68)
    return y + 98 + 12
}

; Set 1: columns of the activity + bars of yesterday's top hotkeys.
RecapDailyLay1(g, ls, x, y, w, c) {
    col := RecapCol(c.act.col)
    RecapTile(g, ls, x, y, w, 114, "LAST 10 WORKDAYS")
    RecapChart(g, ls, x + 8, y + 22, w - 16, 84, "col", [c.ser], [col], [c.act.many], [c.sum], 10, ["c:all"], {xl: c.xl})
    y += 122
    keys := RecapTopKeys(c.daily, c.ya, c.ya, 4)
    RecapTile(g, ls, x, y, w, 94, "YESTERDAY'S TOP HOTKEYS")
    if keys.Length {
        ser := [], cols := [], names := [], tot := [], mets := []
        for it in keys
            ser.Push([it[1]]), cols.Push(col), names.Push(RecapKeyName(it[2])), tot.Push(it[1]), mets.Push("c:all")
        RecapChart(g, ls, x + 8, y + 22, w - 16, 66, "bar", ser, cols, names, tot, 1, mets)
    } else
        RecapNoData(g, x + 8, y + 22, w - 16, 66)
    return y + 94 + 12
}

; Set 2: running total area of the activity + reach rate sparkline.
RecapDailyLay2(g, ls, x, y, w, c) {
    col := RecapCol(c.act.col)
    RecapTile(g, ls, x, y, w, 102, "10-WORKDAY RUNNING TOTAL")
    RecapChart(g, ls, x + 8, y + 22, w - 16, 74, "total", [c.ser], [col], [c.act.many], [c.sum], 10, ["c:all"])
    y += 110
    vals := [], any := false
    Loop 7                                                   ; the 7 days ending yesterday's workday
        vals.Push(ReachDay(c.daily, FormatTime(DateAdd(A_Now, -(c.ya + 7 - A_Index), "Days"), "yyyyMMdd"))), any := any || vals[A_Index] >= 0
    yd :=FormatTime(DateAdd(A_Now, -c.ya, "Days"), "yyyyMMdd"), ok := IniNum(c.daily, yd "_k_confirm"), na := IniNum(c.daily, yd "_k_noanswer")
    RecapTile(g, ls, x, y, w, 90, "ARE DRIVERS PICKING UP?")
    if any {
        pct := (ok + na > 0) ? Round(100 * ok / (ok + na)) : -1
        ex := {reach: vals, txt: pct < 0 ? "—" : pct "%", sub: (ok + na > 0) ? ok " of " (ok + na) " calls reached" : "no calls that day", days: 7
            , l0: FormatTime(DateAdd(A_Now, -(c.ya + 6), "Days"), "ddd"), l1: FormatTime(DateAdd(A_Now, -c.ya, "Days"), "ddd")}
        RecapChart(g, ls, x + 8, y + 22, w - 16, 62, "reach", [vals], [UI_GOOD], ["Reach rate"], [0], 7, ["x:reach"], ex)
    } else
        RecapNoData(g, x + 8, y + 22, w - 16, 62)
    return y + 90 + 12
}

; Set 3: big number + peak hour / streak badge, heat strip of the week by type.
RecapDailyLay3(g, ls, x, y, w, c) {
    col := RecapCol(c.act.col)
    TileBgPic(g, ls, x, y, w, 60)
    big := Thou(c.cnt), sz := (StrLen(big) <= 3) ? 24 : (StrLen(big) <= 5) ? 18 : 14     ; long numbers get a smaller font so they never clip
    g.SetFont("s" sz " w700 c" col, "Segoe UI")
    ls.Push(g.AddText("x" (x + 12) " y" (y + 8) " w96 h44 +0x200 Background" UI_PANEL, big))
    ph := RecapPeakHour(c.ya), sk := StatGet("streak")
    g.SetFont("s9 w700 c" UI_TEXT, "Segoe UI")
    ls.Push(g.AddText("x" (x + 114) " y" (y + 10) " w" (w - 126) " h18 +0x200 Background" UI_PANEL, c.cnt = 1 ? c.act.one : c.act.many))
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    badge := (ph != "" ? "★ peak hour " ph : "★ a quiet clock")
    badge .= (sk >= 2) ? "  ·  " sk "-day streak" : ""
    ls.Push(g.AddText("x" (x + 114) " y" (y + 30) " w" (w - 126) " h18 +0x200 Background" UI_PANEL, badge))
    y += 68
    RecapTile(g, ls, x, y, w, 110, "WHICH DAYS WERE HEAVY, BY TYPE")
    cats := ["rep", "pod", "req", "snz", "typ"], pal := ["4FA3FF", UI_GOOD, "B07CFF", "FF7EB6", "2EC4B6"]
    ser := [], names := [], tot := [], mets := [], sum := 0
    xl := []
    Loop 7
        xl.Push(FormatTime(DateAdd(A_Now, -(c.ya + 7 - A_Index), "Days"), "ddd"))     ; the 7 days ending yesterday's workday
    xl[7] := "Yest"
    for cat in cats {
        s := [], t := 0
        Loop 7 {
            v := IniNum(c.daily, FormatTime(DateAdd(A_Now, -(c.ya + 7 - A_Index), "Days"), "yyyyMMdd") "_" cat)
            s.Push(v), t += v
        }
        ser.Push(s), names.Push(TileMetricName("c:" cat)), tot.Push(t), mets.Push("c:" cat), sum += t
    }
    if (sum > 0)
        RecapChart(g, ls, x + 8, y + 22, w - 16, 82, "heat", ser, pal, names, tot, 7, mets, {xl: xl})
    else
        RecapNoData(g, x + 8, y + 22, w - 16, 82)
    return y + 110 + 12
}

RecapDailyClick(*) {
    RecapDailyClose()
    RecapOpenHome()
}
RecapDailyClose(how := "") {
    SetTimer(RecapDailyTick, 0)
    if (how != "" && IsObject(RECAP.dgui))
        Log("recap: daily closed via " how)
    if IsObject(RECAP.dgui)
        try RECAP.dgui.Destroy()
    RECAP.dgui := ""
}
; Counts down ~10 s; stands still while the mouse is over the card.
RecapDailyTick() {
    try {
        hw := RECAP.dgui.Hwnd
        if !WinExist("ahk_id " hw)
            return RecapDailyClose()
        MouseGetPos(, , &win)
        if (win = hw)
            return
    } catch
        return RecapDailyClose()
    RECAP.left -= 250
    if (RECAP.left <= 0)
        RecapDailyClose()
}

; =====================================================================
;  HOLIDAYS: major US holidays, computed locally (no web).
;  Call card line (day of / day after) + a small corner heads-up in the 3 workdays before.
;  "Don't show again" is stored per year: [holidays] <year>_<id>=1
; =====================================================================
HOL := {gui: "", chkCtl: "", chk: 0, x: 0, left: 0, tries: 0, key: "", name: "", on: false}
OnMessage(0x202, HolClick)

HolNth(y, m, wd, n) {                                     ; n-th weekday (1 = Sunday) of a month
    d := Format("{:04}{:02}01", y, m)
    while (FormatTime(d, "WDay") != wd)
        d := DateAdd(d, 1, "Days")
    return SubStr(DateAdd(d, (n - 1) * 7, "Days"), 1, 8)
}
HolidayList(y) {
    mem := y "0531"
    while (FormatTime(mem, "WDay") != 2)                  ; last Monday of May
        mem := SubStr(DateAdd(mem, -1, "Days"), 1, 8)
    return [{id: "ny", name: "New Year's Day", icon: "🥳", date: y "0101"}
          , {id: "mem", name: "Memorial Day", icon: "🎖", date: mem}
          , {id: "jul4", name: "Independence Day", icon: "🎆", date: y "0704"}
          , {id: "labor", name: "Labor Day", icon: "🛠", date: HolNth(y, 9, 2, 1)}
          , {id: "thx", name: "Thanksgiving", icon: "🦃", date: HolNth(y, 11, 5, 4)}
          , {id: "xmas", name: "Christmas", icon: "🎄", date: y "1225"}]
}
HolidayOff(h) {
    try return IniRead(INI_FILE, "holidays", SubStr(h.date, 1, 4) "_" h.id, "") = "1"
    return false
}

; call card: lines like "🦃 Thanksgiving Thu: shipper/receiver may be closed" (pickup / delivery on the day or the day after)
HolidayCardLines(d) {
    found := Map(), order := []
    for r in [["shipper", d.pickup], ["receiver", d.drop]] {
        info := ""
        try info := ApptInfo(r[2].when, r[2].city)
        if !IsObject(info)
            continue
        for h in HolidayList(Integer(SubStr(info.date, 1, 4))) {
            after := (info.date = SubStr(DateAdd(h.date, 1, "Days"), 1, 8))
            if !(info.date = h.date || after) || HolidayOff(h)
                continue
            if !found.Has(h.id) {
                found[h.id] := {h: h, after: after, roles: r[1]}
                order.Push(h.id)
            } else
                found[h.id].roles .= "/" r[1]
        }
    }
    out := []
    for id in order {
        f := found[id]
        out.Push(f.h.icon " " (f.after ? "Day after " f.h.name : f.h.name " " FormatTime(f.h.date "000000", "ddd")) ": " f.roles " may be closed")
    }
    return out
}

; the next holiday that is at most 3 workdays away (today counts), not switched off, or ""
HolidayNext() {
    today := FormatTime(A_Now, "yyyyMMdd"), yr := Integer(SubStr(today, 1, 4))
    for y in [yr, yr + 1]
        for h in HolidayList(y) {
            if (h.date <= today || HolidayOff(h))
                continue
            n := DateDiff(h.date, today, "Days")
            if (n > 6)
                continue
            cnt := 0
            Loop n
                if !(FormatTime(DateAdd(today, A_Index - 1, "Days"), "WDay") = 1 || FormatTime(DateAdd(today, A_Index - 1, "Days"), "WDay") = 7)
                    cnt += 1
            if (cnt <= 3)
                return h
        }
    return ""
}

; Once per workday. Waits while a call card / box / MsgBox / recap card is open.
HolidayCheck(retry := false) {
    try {
        toured := IniRead(INI_FILE, "runtime", "toured", 0)
        if (toured != 1 || TOUR.on || A_WDay = 1 || A_WDay = 7)
            return
        today := FormatTime(A_Now, "yyyyMMdd")
        if (IniRead(INI_FILE, "runtime", "holiday_day", "") = today)
            return
        h := HolidayNext()
        if !IsObject(h)
            return
        if !retry
            HOL.tries := 0
        if (MODAL_N > 0 || IsObject(RECAP.wgui) || IsObject(RECAP.dgui) || WinExist("ahk_class #32770 ahk_pid " ProcessExist())) {
            if (HOL.tries < 6) {
                HOL.tries += 1
                SetTimer(() => HolidayCheck(true), -30000)
            }
            return
        }
        IniWrite(today, INI_FILE, "runtime", "holiday_day")
        HolidayCard(h)
    }
}

HolidayCard(h) {
    HolClose()
    W := 340, X := 16, H := 118
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")   ; never takes focus
    HOL.gui := g, HOL.key := SubStr(h.date, 1, 4) "_" h.id, HOL.name := h.name, HOL.on := false, HOL.left := 20000
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h4 Background" UI_ACCENT)
    g.SetFont("s8 w700 c" UI_ACCENT, "Segoe UI")
    g.AddText("x" X " y12 w200", h.icon "  HOLIDAY HEADS-UP")
    g.SetFont("s9 w400 c" UI_TEXT, "Segoe UI")
    g.AddText("x" X " y34 w" (W - 2 * X) " h44", h.name " is " FormatTime(h.date "000000", "ddd MMM d") " · shippers and receivers may be closed, check appointments.")
    g.SetFont("s9 w600 c" UI_DIM, "Segoe UI")
    HOL.chkCtl := g.AddText("x" X " y84 w" (W - 2 * X) " h24 +0x200 +0x100", "☐ Don't show again for " h.name)
    HOL.chk := HOL.chkCtl.Hwnd
    g.SetFont("s10 w700 c" UI_DIM, "Segoe UI")
    HOL.x := g.AddText("x" (W - 32) " y6 w26 h24 Center +0x200 +0x100", "✕").Hwnd
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &bt)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96), pad := Round(16 * A_ScreenDPI / 96)
    g.Show("NA x" (r - sw - pad) " y" (bt - sh - pad) " w" W " h" H)
    try {
        HotIf(RecapCardUp)                               ; one Esc handler (RecapEscape) closes whichever card is up
        Hotkey("~Escape", (*) => RecapEscape(), "On")
    }
    HotIf()
    SetTimer(HolTick, 250)
    Log("holiday: card shown (" h.id ")")
}
HolClose() {
    SetTimer(HolTick, 0)
    if IsObject(HOL.gui)
        try HOL.gui.Destroy()
    HOL.gui := ""
}
HolToggle() {
    HOL.on := !HOL.on
    try {
        if HOL.on
            IniWrite(1, INI_FILE, "holidays", HOL.key)
        else
            IniDelete(INI_FILE, "holidays", HOL.key)
        HOL.chkCtl.Value := (HOL.on ? "☑" : "☐") " Don't show again for " HOL.name
    }
}
HolClick(wParam, lParam, msg, hwnd) {
    try {
        if !IsObject(HOL.gui)
            return
        if (DllCall("GetAncestor", "Ptr", hwnd, "UInt", 2, "Ptr") != HOL.gui.Hwnd)
            return
        if (hwnd = HOL.x)
            SetTimer(HolClose, -10)
        else if (hwnd = HOL.chk)
            SetTimer(HolToggle, -10)
    }
}
; closes after 20 s; stands still while the mouse is over the card
HolTick() {
    try {
        if !WinExist("ahk_id " HOL.gui.Hwnd)
            return HolClose()
        MouseGetPos(, , &win)
        if (win = HOL.gui.Hwnd)
            return
    } catch
        return HolClose()
    HOL.left -= 250
    if (HOL.left <= 0)
        HolClose()
}

; Rough seconds each action saves you compared to doing it by hand.
SAVE_SECONDS := Map("reply", 20, "pod", 45, "confirm", 30, "noanswer", 30, "update", 30, "driver", 30
                  , "detention", 180, "podreq", 30, "eta", 30, "layover", 150, "lumper", 60, "snooze", 10, "gm", 2, "ty", 2, "updt", 3, "gtg", 2, "mt", 1, "custom", 5)

; Adds saved seconds (today / week / all time) and one action to today's bar.
; Kind of action, for the day-by-day graph
STAT_CAT := Map("reply", "rep", "confirm", "rep", "noanswer", "rep", "pod", "pod"
              , "update", "req", "driver", "req", "podreq", "req", "eta", "req", "detention", "req", "layover", "req", "lumper", "req"
              , "snooze", "snz", "gm", "typ", "ty", "typ", "updt", "typ", "gtg", "typ", "mt", "typ", "custom", "typ")

TimeSaved(secs, key := "") {
    try {
        if STAT_CAT.Has(key) {                        ; per kind per day, and per hour (for the graphs)
            ck := FormatTime(, "yyyyMMdd") "_" STAT_CAT[key]
            IniWrite(Number(IniRead(INI_FILE, "daily", ck, 0)) + 1, INI_FILE, "daily", ck)
        }
        hk := FormatTime(, "yyyyMMddHH")
        IniWrite(Number(IniRead(INI_FILE, "hours", hk, 0)) + 1, INI_FILE, "hours", hk)
    }
    PeriodAdd("saved", secs)
    try DayAdd("s", secs)                            ; per day, for the week / month charts
    STATS["saved"] := StatGet("saved") + secs
    try IniWrite(STATS["saved"], INI_FILE, "stats", "saved")
    try AchCheck()
    today := FormatTime(, "yyyyMMdd")
    n := Number(IniRead(INI_FILE, "daily", today, 0)) + 1
    IniWrite(n, INI_FILE, "daily", today)
    if (n > StatGet("bestday")) {
        STATS["bestday"] := n
        try IniWrite(n, INI_FILE, "stats", "bestday")
        try IniWrite(today, INI_FILE, "stats", "bestdayDate")
    }
    if (n = 1)                                        ; [daily] is pruned once a day by DayAdd/DailyPrune
        try for line in StrSplit(IniRead(INI_FILE, "hours"), "`n", "`r")
            if (p := InStr(line, "=")) && DateDiff(today, SubStr(line, 1, 8), "Days") > 28   ; 4 weeks (busiest-hours map)
                IniDelete(INI_FILE, "hours", SubStr(line, 1, p - 1))
}

; Line chart picture (Windows' own GDI+ drawing, nothing to install).
; series: [[values, "RRGGBB"], ...] - each line is scaled to its own highest
; value, so different units (minutes, dollars, counts) fit on one chart.
LineChart(wLog, hLog, series) {
    static token := 0
    if !token {
        DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
        si := Buffer(24, 0), NumPut("UInt", 1, si)
        DllCall("gdiplus\GdiplusStartup", "Ptr*", &token, "Ptr", si, "Ptr", 0)
    }
    k := A_ScreenDPI / 96, w := Round(wLog * k), h := Round(hLog * k), pad := Round(8 * k)
    bmp := 0, gfx := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &gfx)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gfx, "Int", 4)                      ; smooth lines
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", gfx, "UInt", 0xFF000000 | Integer("0x" UI_BG))
    pen := 0                                                                          ; faint grid
    DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000 | Integer("0x" UI_PANEL), "Float", 1.0 * k, "Int", 2, "Ptr*", &pen)
    Loop 3 {
        gy := pad + (h - 2 * pad) * (A_Index - 1) / 2
        DllCall("gdiplus\GdipDrawLine", "Ptr", gfx, "Ptr", pen, "Float", pad, "Float", gy, "Float", w - pad, "Float", gy)
    }
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    for idx, sr in series {
        vals := sr[1], top := 0
        for v in vals
            top := Max(top, v)
        if (top <= 0)
            continue
        n := vals.Length, pts := Buffer(8 * n)
        span := (h - 2 * pad) * (1 - 0.12 * (idx - 1))       ; each line a bit lower: lines with the same shape stay visible
        for i, v in vals {
            NumPut("Float", pad + (w - 2 * pad) * (i - 1) / (n - 1), pts, (i - 1) * 8)
            NumPut("Float", h - pad - span * v / top, pts, (i - 1) * 8 + 4)
        }
        col := 0xFF000000 | Integer("0x" sr[2]), pen := 0, brush := 0
        DllCall("gdiplus\GdipCreatePen1", "UInt", col, "Float", 2.2 * k, "Int", 2, "Ptr*", &pen)
        DllCall("gdiplus\GdipDrawLines", "Ptr", gfx, "Ptr", pen, "Ptr", pts, "Int", n)
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", col, "Ptr*", &brush)            ; a dot on every week
        Loop n {
            lx := NumGet(pts, (A_Index - 1) * 8, "Float"), ly := NumGet(pts, (A_Index - 1) * 8 + 4, "Float")
            r := (A_Index = n ? 3.5 : 1.8) * k
            DllCall("gdiplus\GdipFillEllipse", "Ptr", gfx, "Ptr", brush, "Float", lx - r, "Float", ly - r, "Float", 2 * r, "Float", 2 * r)
        }
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
        DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    }
    hbm := 0
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", bmp, "Ptr*", &hbm, "UInt", 0xFF000000 | Integer("0x" UI_BG))
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gfx)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bmp)
    if !hbm
        throw Error("chart")
    return hbm
}

; Starts Windows' GDI+ once (shared by the bar chart and the heat map).
GdipInit() {
    static token := 0
    if !token {
        DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
        si := Buffer(24, 0), NumPut("UInt", 1, si)
        DllCall("gdiplus\GdiplusStartup", "Ptr*", &token, "Ptr", si, "Ptr", 0)
    }
}

; Bar chart picture: one series, bars in the accent color. Bar number `hi`
; (today) is solid, the others are about 55% see-through. Scaled to the highest
; value (all zero = a flat baseline). No text is drawn here (labels are controls).
BarChart(wLog, hLog, vals, hi, bgCol := "") {
    GdipInit()
    if (bgCol = "")
        bgCol := UI_PANEL
    k := A_ScreenDPI / 96, w := Round(wLog * k), h := Round(hLog * k), gap := 2 * k
    bmp := 0, gfx := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &gfx)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gfx, "Int", 4)
    al := false
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", gfx, "UInt", 0xFF000000 | Integer("0x" bgCol))
    top := 0
    for v in vals
        top := Max(top, v)
    n := vals.Length, bw := (w - gap * (n - 1)) / n, base := h - 1.5 * k
    pen := 0                                                                          ; baseline
    DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000 | Integer("0x" Mix(UI_DIM, bgCol, 0.35)), "Float", 1.0 * k, "Int", 2, "Ptr*", &pen)
    DllCall("gdiplus\GdipDrawLine", "Ptr", gfx, "Ptr", pen, "Float", 0, "Float", base, "Float", w, "Float", base)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    if (top > 0)
        for i, v in vals {
            bh := (base - 1) * v / top
            if (bh < 1)
                continue
            x := (i - 1) * (bw + gap), y := base - bh, r := Min(3 * k, bw / 2, bh)
            alpha := (i = hi) ? 0xFF : 0x8C
            brush := 0, path := 0
            DllCall("gdiplus\GdipCreateSolidFill", "UInt", (alpha << 24) | Integer("0x" UI_ACCENT), "Ptr*", &brush)
            DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
            DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y, "Float", 2 * r, "Float", 2 * r, "Float", 180, "Float", 90)
            DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + bw - 2 * r, "Float", y, "Float", 2 * r, "Float", 2 * r, "Float", 270, "Float", 90)
            DllCall("gdiplus\GdipAddPathLine", "Ptr", path, "Float", x + bw, "Float", y + r, "Float", x + bw, "Float", base)
            DllCall("gdiplus\GdipAddPathLine", "Ptr", path, "Float", x + bw, "Float", base, "Float", x, "Float", base)
            DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)
            DllCall("gdiplus\GdipFillPath", "Ptr", gfx, "Ptr", brush, "Ptr", path)
            DllCall("gdiplus\GdipDeletePath", "Ptr", path)
            DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
        }
    hbm := GdipHBitmap(bmp, w, h, bgCol, al)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gfx)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bmp)
    if !hbm
        throw Error("chart")
    return hbm
}

; Heat map picture: grid = 5 rows (Mon-Fri) x 12 columns (07:00-18:00) of counts.
; Cells are the accent color, from about 12% (nothing) to 100% (the busiest hour).
HeatMap(wLog, hLog, grid, bgCol := "") {
    GdipInit()
    if (bgCol = "")
        bgCol := UI_PANEL
    k := A_ScreenDPI / 96, w := Round(wLog * k), h := Round(hLog * k), gap := 2 * k
    bmp := 0, gfx := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &gfx)
    al := false
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", gfx, "UInt", 0xFF000000 | Integer("0x" bgCol))
    top := 0
    for row in grid
        for v in row
            top := Max(top, v)
    cw := (w - gap * 11) / 12, ch := (h - gap * 4) / 5
    for r, row in grid
        for c, v in row {
            alpha := Round(255 * (0.12 + 0.88 * (top > 0 ? v / top : 0)))
            brush := 0
            DllCall("gdiplus\GdipCreateSolidFill", "UInt", (alpha << 24) | Integer("0x" UI_ACCENT), "Ptr*", &brush)
            DllCall("gdiplus\GdipFillRectangle", "Ptr", gfx, "Ptr", brush, "Float", (c - 1) * (cw + gap), "Float", (r - 1) * (ch + gap), "Float", cw, "Float", ch)
            DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
        }
    hbm := GdipHBitmap(bmp, w, h, bgCol, al)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gfx)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bmp)
    if !hbm
        throw Error("chart")
    return hbm
}

; ---- Home tile charts (GDI+): each returns an HBITMAP filled with `bg` so it blends into the tile ----

; Bitmap + graphics (antialiased) cleared to bg. Pair with GdipFinish.
GdipCanvas(wLog, hLog, bg) {
    GdipInit()
    k := A_ScreenDPI / 96, w := Max(2, Round(wLog * k)), h := Max(2, Round(hLog * k))
    bmp := 0, gfx := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &gfx)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gfx, "Int", 4)
    al := false
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", gfx, "UInt", 0xFF000000 | Integer("0x" bg))
    return {bmp: bmp, gfx: gfx, w: w, h: h, k: k, alpha: al}
}

; Turns the canvas into an HBITMAP and disposes it.
GdipFinish(cv, bg) {
    hbm := GdipHBitmap(cv.bmp, cv.w, cv.h, bg, cv.alpha)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", cv.gfx)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", cv.bmp)
    if !hbm
        throw Error("chart")
    return hbm
}

; GDI+ bitmap (32-bit premultiplied) -> HBITMAP.
; Opaque (alpha = false): flattened onto `bg`, as before.
; alpha = true: a 32-bit top-down DIB section that keeps per-pixel alpha. What GDI itself
; leaves on a blurred glass window for a filled panel is alpha 0 with the panel RGB, so
; every pixel becomes (chart premultiplied RGB + panel RGB * (1 - alpha)), alpha kept:
; empty pixels = alpha 0 + panel colour (identical to the GDI tile fill), solid pixels = chart colour.
GdipHBitmap(bmp, w, h, bg, alpha) {
    hbm := 0
    if alpha {
        try hbm := GdipAlphaDib(bmp, w, h, Integer("0x" bg))
        if hbm
            return hbm
    }
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", bmp, "Ptr*", &hbm, "UInt", 0xFF000000 | Integer("0x" bg))
    return hbm
}

GdipAlphaDib(bmp, w, h, pc) {
    rc := Buffer(16, 0), bd := Buffer(32, 0), bits := 0, hbm := 0
    NumPut("Int", w, "Int", h, rc, 8)
    if DllCall("gdiplus\GdipBitmapLockBits", "Ptr", bmp, "Ptr", rc, "UInt", 1, "Int", 0x26200A, "Ptr", bd)
        return 0
    try {
        bi := Buffer(40, 0)
        NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)
        hbm := DllCall("gdi32\CreateDIBSection", "Ptr", 0, "Ptr", bi, "UInt", 0, "Ptr*", &bits, "Ptr", 0, "UInt", 0, "Ptr")
        if (hbm && bits) {
            stride := NumGet(bd, 8, "Int"), scan0 := NumGet(bd, 16, "Ptr")
            pr := (pc >> 16) & 255, pg := (pc >> 8) & 255, pb := pc & 255
            Loop w                                                   ; first row = panel colour, alpha 0
                NumPut("UInt", pc, bits, (A_Index - 1) * 4)
            Loop h - 1
                DllCall("ntdll\RtlMoveMemory", "Ptr", bits + A_Index * w * 4, "Ptr", bits, "UPtr", w * 4)
            Loop h {
                so := scan0 + (A_Index - 1) * stride, dst := bits + (A_Index - 1) * w * 4, x := 0
                while (x < w) {
                    if (x + 1 < w && NumGet(so, x * 4, "Int64") = 0) {   ; two empty pixels: nothing to do
                        x += 2
                        continue
                    }
                    u := NumGet(so, x * 4, "UInt")
                    if (u != 0) {
                        a := u >> 24
                        if (a = 255)
                            NumPut("UInt", u, dst, x * 4)
                        else {
                            ia := 255 - a
                            r := Min(255, ((u >> 16) & 255) + (pr * ia + 127) // 255)
                            gg := Min(255, ((u >> 8) & 255) + (pg * ia + 127) // 255)
                            b := Min(255, (u & 255) + (pb * ia + 127) // 255)
                            NumPut("UInt", (a << 24) | (r << 16) | (gg << 8) | b, dst, x * 4)
                        }
                    }
                    x += 1
                }
            }
        }
    }
    DllCall("gdiplus\GdipBitmapUnlockBits", "Ptr", bmp, "Ptr", bd)
    return hbm
}

; Smooth line with a gradient fill under it (shared by Sparkline and AreaChart).
CurveChart(wLog, hLog, vals, bg, lineW, padX, dot) {
    cv := GdipCanvas(wLog, hLog, bg), k := cv.k, w := cv.w, h := cv.h, gfx := cv.gfx
    if (vals.Length < 2)
        vals := [vals.Length ? vals[1] : 0, vals.Length ? vals[1] : 0]
    n := vals.Length, top := 0
    for v in vals
        top := Max(top, v)
    px := padX * k, padT := (dot ? 7 : 3) * k, base := h - (dot ? 5 : 3) * k
    pts := Buffer(8 * n), minY := base
    for i, v in vals {
        py := (top > 0) ? base - (base - padT) * v / top : base
        NumPut("Float", px + (w - 2 * px) * (i - 1) / (n - 1), "Float", py, pts, (i - 1) * 8)
        minY := Min(minY, py)
    }
    xf := NumGet(pts, 0, "Float"), xl := NumGet(pts, (n - 1) * 8, "Float"), yl := NumGet(pts, (n - 1) * 8 + 4, "Float")
    acc := Integer("0x" UI_ACCENT)
    if (top > 0) {                                                  ; gradient under the curve
        fp := 0, lb := 0, rc := Buffer(16)
        NumPut("Float", 0, "Float", minY, "Float", w, "Float", Max(1, base - minY), rc)
        DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &fp)
        DllCall("gdiplus\GdipAddPathCurve2", "Ptr", fp, "Ptr", pts, "Int", n, "Float", 0.5)
        DllCall("gdiplus\GdipAddPathLine", "Ptr", fp, "Float", xl, "Float", yl, "Float", xl, "Float", base)
        DllCall("gdiplus\GdipAddPathLine", "Ptr", fp, "Float", xl, "Float", base, "Float", xf, "Float", base)
        DllCall("gdiplus\GdipClosePathFigure", "Ptr", fp)
        DllCall("gdiplus\GdipCreateLineBrushFromRect", "Ptr", rc, "UInt", (110 << 24) | acc, "UInt", acc, "Int", 1, "Int", 3, "Ptr*", &lb)
        DllCall("gdiplus\GdipFillPath", "Ptr", gfx, "Ptr", lb, "Ptr", fp)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", lb)
        DllCall("gdiplus\GdipDeletePath", "Ptr", fp)
    }
    lp := 0, pen := 0
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &lp)
    DllCall("gdiplus\GdipAddPathCurve2", "Ptr", lp, "Ptr", pts, "Int", n, "Float", 0.5)
    DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000 | acc, "Float", lineW * k, "Int", 2, "Ptr*", &pen)
    DllCall("gdiplus\GdipSetPenStartCap", "Ptr", pen, "Int", 2)
    DllCall("gdiplus\GdipSetPenEndCap", "Ptr", pen, "Int", 2)
    DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
    DllCall("gdiplus\GdipDrawPath", "Ptr", gfx, "Ptr", pen, "Ptr", lp)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    DllCall("gdiplus\GdipDeletePath", "Ptr", lp)
    if dot {                                                        ; last point: accent dot with a ring of bg
        for r in [[5.5, bg], [3.5, UI_ACCENT]] {
            br := 0, rr := r[1] * k, clr := (cv.alpha && A_Index = 1)       ; glass: the ring "erases" to transparent
            DllCall("gdiplus\GdipCreateSolidFill", "UInt", clr ? 0 : 0xFF000000 | Integer("0x" r[2]), "Ptr*", &br)
            if clr
                DllCall("gdiplus\GdipSetCompositingMode", "Ptr", gfx, "Int", 1)
            DllCall("gdiplus\GdipFillEllipse", "Ptr", gfx, "Ptr", br, "Float", xl - rr, "Float", yl - rr, "Float", 2 * rr, "Float", 2 * rr)
            if clr
                DllCall("gdiplus\GdipSetCompositingMode", "Ptr", gfx, "Int", 0)
            DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
        }
    }
    return GdipFinish(cv, bg)
}

Sparkline(w, h, vals, bg) => CurveChart(w, h, vals, bg, 2, 3, false)
AreaChart(w, h, vals, bg) => CurveChart(w, h, vals, bg, 2.5, 6, true)

; ---- Dashboard tiles with chosen metrics: one shared routine (TileChartBmp), a small branch per chart type ----

; Value text of a metric: money as $, time saved as "1 h 20 min", the rest as a thousands number.
TileFmt(metric, v) {
    if (SubStr(metric, 1, 4) = "cum:")
        metric := SubStr(metric, 5)
    if (metric = "x:reach")
        return Round(v) "%"
    if (metric = "x:savedby")
        return SavedText(v)
    if (SubStr(metric, 1, 2) = "c:") {
        if (SubStr(metric, 3) = "money")
            return "$" Money(v)
        if (SubStr(metric, 3) = "s")
            return SavedText(v)
    }
    return Thou(v)
}

; Unit of a metric: "s" seconds (time saved), "$" money, "n" a plain count.
TileUnit(metric) {
    if (SubStr(metric, 1, 4) = "cum:")
        metric := SubStr(metric, 5)
    if (metric = "x:reach")
        return "%"
    if (metric = "x:savedby")
        return "s"
    k :=(SubStr(metric, 1, 2) = "c:") ? SubStr(metric, 3) : ""
    return (k = "s") ? "s" : (k = "money") ? "$" : "n"
}

; Draws a tile (name + chart) from its saved chart type / metrics / range / colours.
TileChartDraw(g, list, x, y, w, h, c, id) {
    mets := TileMetrics(id), rng := TileRange(id), typ := TileType(id)
    if (mets.Length && (typ = "pace" || typ = "reach" || typ = "wow"))
        return TileSpecialDraw(g, list, x, y, w, h, c, id, typ, mets, rng)
    if !mets.Length {
        TileLabel(g, list, x, y, w, c)
        TileSub(g, list, x + 10, y + 40, w - 20, "Pick a metric (•••)")
        return
    }
    if (id = "tpl_wkdet" || id = "tpl_latewd" || mets[1] = "x:wdavg" || mets[1] = "x:savedby")
        return TileOwnDraw(g, list, x, y, w, h, c, id, typ, mets, rng)
    n := (rng = "all") ? 35 : (rng = "m") ? Integer(A_DD) : Integer(rng)
    ser := [], cols := [], names := [], tot := [], curTot := 0, prevTot := 0
    for i, m in mets {
        isCum := (SubStr(m, 1, 4) = "cum:"), bm := isCum ? SubStr(m, 5) : m
        both := TileMetricSeries(bm, n * 2, c.daily)   ; previous period, then this period
        cur := [], s := 0, days := 0
        for j, v in both {
            if (j > n) {
                s += v, days += (m != "x:reach" || ReachDay(c.daily, FormatTime(DateAdd(A_Now, j - n * 2, "Days"), "yyyyMMdd")) >= 0) ? 1 : 0
                cur.Push(isCum ? s : v)                ; running total restarts at the start of this period
            } else
                prevTot += v
        }
        if (m = "x:reach")                             ; a rate: the "total" is the average of the days that had calls
            s := days ? s / days : 0
        ser.Push(cur), tot.Push(s), curTot += s
        cols.Push(TileColor(id, m, i))
        names.Push(StrReplace(TileMetricName(m), "&&", "&"))
    }
    if (n = 1 && (typ = "line" || typ = "multi" || typ = "area" || typ = "heat" || typ = "total"))
        typ := "num"                                   ; one day: a line / heatmap has nothing to show
    if (typ = "pie" || typ = "stack")                  ; shares / stacks of mixed units (min, $, counts) mean nothing
        for m in mets
            if (TileUnit(m) != TileUnit(mets[1]))
                typ := (typ = "pie") ? "bar" : "col"
    nm := ""
    if (id = "tpl_cumdet" && mets[1] = "cum:c:money")  ; the total goes in the title
        nm := "Detention $ this month · $" Money(tot[1])
    TileLabel(g, list, x, y, w, c, nm)
    cw := w - 20, ch := h - 38
    TilePic(g, list, x + 10, y + 30, cw, ch, () => TileChartBmp(cw, ch, typ, ser, cols, names, tot, n, mets, curTot, prevTot))
}

; Tiles whose points are not days: x:savedby (one bar per hotkey), x:wdavg (Mon-Fri average), tpl_latewd
; (first metric summed per weekday, bars) and tpl_wkdet (first metric per calendar week, columns).
TileOwnDraw(g, list, x, y, w, h, c, id, typ, mets, rng) {
    m1 := mets[1], col := TileColor(id, m1, 1), cw := w - 20, ch := h - 38
    n := (rng = "all") ? 35 : (rng = "m") ? Integer(A_DD) : Integer(rng)
    ser := [], names := [], tot := [], mt := [], cols := [], ex := "", sum := 0
    if (m1 = "x:savedby") {
        for r in SavedByData(rng, c.daily)
            ser.Push([r.v]), names.Push(TileMetricName("k:" r.key)), tot.Push(r.v), mt.Push(m1), cols.Push(col), sum += r.v
        typ := "bar", n := 1
    } else if (m1 = "x:wdavg" || id = "tpl_wkdet") {
        if (m1 = "x:wdavg")
            vals := WeekdayStats("c:all", 28, c.daily, true), xl := ["Mon", "Tue", "Wed", "Thu", "Fri"], nm1 := "Actions per day (4-week average)"
        else
            wk := WeekSums(m1, c.daily), vals := wk.vals, xl := wk.xl, nm1 := TileMetricName(m1) " per week"
        for v in vals
            sum += v
        if (typ != "col" && typ != "line" && typ != "area")
            typ := (m1 = "x:wdavg") ? "line" : "col"
        ser := [vals], names := [nm1], tot := [sum], mt := [m1], cols := [col], n := 5, ex := {xl: xl}
    } else {                                           ; tpl_latewd
        vals := WeekdayStats(m1, n, c.daily, false)
        for i, v in vals
            ser.Push([v]), names.Push(["Mon", "Tue", "Wed", "Thu", "Fri"][i]), tot.Push(v), mt.Push(m1), cols.Push(col), sum += v
        typ := "bar", n := 1
    }
    TileLabel(g, list, x, y, w, c)
    if (sum <= 0 || !ser.Length) {                     ; nothing yet: the plain "no data yet" line (never a divide by zero)
        TileSub(g, list, x + 10, y + 40, w - 20, "No data yet")
        return
    }
    TilePic(g, list, x + 10, y + 30, cw, ch, () => TileChartBmp(cw, ch, typ, ser, cols, names, tot, n, mt, 0, 0, ex))
}

; Chart types with their own data: "pace" (today by hour vs a usual same weekday), "wow" (this week vs
; last week, Mon-Fri, first chosen metric) and "reach" (answered / reached calls, big % + sparkline).
TileSpecialDraw(g, list, x, y, w, h, c, id, typ, mets, rng) {
    m1 := mets[1], base := (SubStr(m1, 1, 4) = "cum:") ? SubStr(m1, 5) : m1
    col := TileColor(id, m1, 1), dim := UI_DIM, nm := "", ex := {}
    cw := w - 20, ch := h - 38
    if (typ = "pace") {
        p := PaceData(), nm := "Pace (all actions) vs a usual " FormatTime(, "dddd")     ; always all actions: the metric pick is ignored
        ser := [p.cur, p.avg], cols := [col, dim]
        sub := (p.samples = 0) ? "" : (p.diff = 0) ? " · right on pace" : " · " (p.diff > 0 ? "+" : "-") Abs(p.diff) (p.diff > 0 ? " ahead" : " behind")
        names := ["Today" sub, p.samples ? "Usual " FormatTime(, "dddd") " (avg of " p.samples ")" : "Usual day (no history yet)"]
        xl := []
        Loop 15 {                                      ; point i = total by the END of hour 5+i, so labelled 6+i ("7a" = 6:00-6:59)
            hh := 6 + A_Index
            xl.Push((hh > 12 ? hh - 12 : hh) (hh >= 12 ? "p" : "a"))
        }
        ex := {xl: xl, len: [p.len, p.samples ? 15 : 0], dash: [false, true]}
        tot := [0, 0], n := 15, mt := ["c:all", "c:all"]
    } else if (typ = "wow") {
        sinceMon := Mod(Integer(A_WDay) + 5, 7)        ; Monday = 0 ... Sunday = 6
        sr := TileMetricSeries(base, 42, c.daily), a := [], b := [], sa := 0, sb := 0
        Loop 5 {
            k := A_Index - 1
            if (sinceMon - k >= 0) {                   ; this week's days up to today (weekend: all five)
                v := sr[42 - (sinceMon - k)]
                a.Push(v), sa += v
            }
            v2 := sr[42 - (sinceMon + 7 - k)]
            b.Push(v2), sb += v2
        }
        if (id = "tpl_vsbest" || id = "tpl_sb_best") { ; compare with the best of the last 4 full weeks instead of just last week
            b := [], sb := -1
            Loop 4 {
                wk := A_Index, row := [], rs := 0
                Loop 5 {
                    v3 := sr[42 - (sinceMon + 7 * wk - (A_Index - 1))]
                    row.Push(v3), rs += v3
                }
                if (rs > sb)
                    sb := rs, b := row
            }
        }
        if (m1 != base) {                              ; running total of the week
            r := 0
            for i, v in a
                r += v, a[i] := r
            r := 0
            for i, v in b
                r += v, b[i] := r
            sa := a.Length ? a[a.Length] : 0, sb := b[b.Length]
        }
        nm := "This week vs last week"
        ser := [a, b], cols := [col, dim], tot := [sa, sb], n := 5, mt := [m1, m1]
        names := ["This week · " TileFmt(m1, sa), "Last week · " TileFmt(m1, sb)]
        if (id = "tpl_vsbest" || id = "tpl_sb_best")
            nm := "", names[2] := "Best of last 4 weeks · " TileFmt(m1, sb)
        ex := {xl: ["Mon", "Tue", "Wed", "Thu", "Fri"], len: [a.Length, 5], dash: [false, true]}
        while (a.Length < 5)
            a.Push(0)
    } else {                                           ; reach
        n := (rng = "30") ? 30 : (rng = "all") ? 35 : 7
        vals := []
        Loop n
            vals.Push(ReachDay(c.daily, FormatTime(DateAdd(A_Now, A_Index - n, "Days"), "yyyyMMdd")))
        t0 := FormatTime(, "yyyyMMdd"), ok := IniNum(c.daily, t0 "_k_confirm"), na := IniNum(c.daily, t0 "_k_noanswer")
        ex := {reach: vals, txt: vals[n] < 0 ? "—" : vals[n] "%"
            , sub: (ok + na > 0) ? ok " of " (ok + na) " calls reached today" : "no calls yet today", days: n}
        ser := [vals], cols := [col], names := ["Reach rate"], tot := [0], mt := ["x:reach"]
        nm := "Reach rate today"
    }
    TileLabel(g, list, x, y, w, c, nm)
    TilePic(g, list, x + 10, y + 30, cw, ch, () => TileChartBmp(cw, ch, typ, ser, cols, names, tot, n, mt, 0, 0, ex))
}

; Today's actions per hour (from [hours], cumulative) vs the average of the same weekday in the last 4 weeks.
; Plotted for hours 6..20 (15 points; earlier hours are inside the first point). Returns {cur, avg, len, samples, diff}.
PaceData() {
    hrs := IniSection("hours"), nowH := Integer(FormatTime(, "H")), t0 := FormatTime(, "yyyyMMdd")
    cur := [], avg := [], samples := 0
    Loop 24
        cur.Push(IniNum(hrs, t0 Format("{:02}", A_Index - 1))), avg.Push(0)
    Loop 4 {
        d := FormatTime(DateAdd(A_Now, -7 * A_Index, "Days"), "yyyyMMdd"), row := [], got := false
        Loop 24 {
            v := IniNum(hrs, d Format("{:02}", A_Index - 1))
            row.Push(v), got := got || v > 0
        }
        if !got                                        ; a day off / no data: not part of the average
            continue
        samples++
        Loop 24
            avg[A_Index] += row[A_Index]
    }
    cc := [], ac := [], rc := 0, ra := 0
    Loop 24 {
        rc += cur[A_Index], ra += samples ? avg[A_Index] / samples : 0
        cc.Push(rc), ac.Push(Round(ra))
    }
    pc := [], pa := []
    Loop 15 {
        hr := 5 + A_Index                              ; point = cumulative up to the end of this hour
        pc.Push(cc[hr + 1]), pa.Push(ac[hr + 1])
    }
    ; "ahead / behind" is measured at the end of the last FULL hour (index nowH = hours 0..nowH-1), so it never dips early in an hour
    diff := (nowH >= 1) ? cc[nowH] - ac[nowH] : 0
    return {cur: pc, avg: pa, len: (nowH < 6) ? 1 : Min(15, nowH - 5), samples: samples, diff: diff}
}

; Text with GDI+ (logical pixels). al: 0 left, 1 centre, 2 right. Vertically centred in the box.
GdipTxt(tx, s, x, y, w, h, col, size := 10.5, bold := false, al := 0) {
    font := 0, br := 0, rc := Buffer(16)
    rgb := RegExMatch(col, "^[0-9A-Fa-f]{6}$") ? Integer("0x" col) : 0xF2F2F2     ; parse before creating anything
    DllCall("gdiplus\GdipCreateFont", "Ptr", tx.ff, "Float", size, "Int", bold ? 1 : 0, "Int", 2, "Ptr*", &font)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF000000 | rgb, "Ptr*", &br)
    NumPut("Float", x, "Float", y, "Float", w, "Float", h, rc)
    DllCall("gdiplus\GdipDrawString", "Ptr", tx.gfx, "WStr", s, "Int", -1, "Ptr", font, "Ptr", rc, "Ptr", tx.sf[al + 1], "Ptr", br)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    DllCall("gdiplus\GdipDeleteFont", "Ptr", font)
}

; Filled rectangle (shape "r") or ellipse ("e"); argb = full 0xAARRGGBB.
GdipShape(gfx, argb, x, y, w, h, shape := "r") {
    br := 0
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", &br)
    if (shape = "e")
        DllCall("gdiplus\GdipFillEllipse", "Ptr", gfx, "Ptr", br, "Float", x, "Float", y, "Float", w, "Float", h)
    else
        DllCall("gdiplus\GdipFillRectangle", "Ptr", gfx, "Ptr", br, "Float", x, "Float", y, "Float", w, "Float", h)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

; Straight line.
GdipSeg(gfx, argb, pw, x1, y1, x2, y2) {
    pen := 0
    DllCall("gdiplus\GdipCreatePen1", "UInt", argb, "Float", pw, "Int", 2, "Ptr*", &pen)
    DllCall("gdiplus\GdipDrawLine", "Ptr", gfx, "Ptr", pen, "Float", x1, "Float", y1, "Float", x2, "Float", y2)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}

; The chart bitmap of a metric tile (wl x hl logical px). ser = one value array per metric (oldest -> newest).
TileChartBmp(wl, hl, typ, ser, cols, names, tot, n, mets, curTot, prevTot, ex := "") {
    bg := UI_PANEL, dimC := UI_DIM, txtC := UI_TEXT, w := wl, h := hl, m := ser.Length
    cv := GdipCanvas(wl, hl, bg), gfx := cv.gfx
    tx := {gfx: gfx, ff: 0, sf: []}, err := ""
    try {
        DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", gfx, "Float", cv.k, "Float", cv.k, "Int", 0)
        DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", gfx, "Int", 4)
        ff := 0
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI", "Ptr", 0, "Ptr*", &ff)
        tx.ff := ff
        Loop 3 {                                       ; left / centre / right, no wrap, "…" when too long
            sf := 0
            DllCall("gdiplus\GdipCreateStringFormat", "Int", 0x1000, "Int", 0, "Ptr*", &sf)
            DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", sf, "Int", A_Index - 1)
            DllCall("gdiplus\GdipSetStringFormatLineAlign", "Ptr", sf, "Int", 1)
            DllCall("gdiplus\GdipSetStringFormatTrimming", "Ptr", sf, "Int", 3)
            tx.sf.Push(sf)
        }
        top := 0
        for s in ser
            for v in s
                top := Max(top, v)
        mixed := false                                 ; metrics with different units (count / time / $)
        for mt in mets
            if (TileUnit(mt) != TileUnit(mets[1]))
                mixed := true
        if (typ = "stack") {                           ; stacked columns: the tallest stack sets the scale
            top := 0
            Loop n {
                j := A_Index, st := 0
                for s in ser
                    st += s[j]
                top := Max(top, st)
            }
        }
        hasEx := IsObject(ex)
        f0 := (v) => TileFmt(mets[1], v)               ; only used when not mixed
        argb := (hex, a := 255) => (a << 24) | Integer("0x" hex)
        pser := ser, ptop := top, smax := []           ; pser/ptop = what the line/column charts plot
        if mixed {                                     ; each series scaled to its own max, max shown in the legend
            pser := []
            for s in ser {
                mx1 := 0
                for v in s
                    mx1 := Max(mx1, v)
                smax.Push(mx1), np := []
                for v in s
                    np.Push(mx1 > 0 ? v / mx1 : 0)
                pser.Push(np)
            }
            ptop := 1
        }

        if (typ = "num") {
            yy := 0
            if !mixed {
                big := f0(curTot)
                sz := Max(14, Min(h * 0.4, 40, (w - 2) / Max(3, StrLen(big)) / 0.58))
                GdipTxt(tx, big, 0, 0, w, sz * 1.35, txtC, sz, true)
                diff := curTot - prevTot, yy := sz * 1.35 + 1
                pn := (n = 1) ? "yesterday" : "previous " n " days"
                sub := (diff = 0) ? "same as " pn : (diff > 0 ? "+" : "−") f0(Abs(diff)) " vs " pn
                GdipTxt(tx, sub, 0, yy, w, 15, diff > 0 ? UI_GOOD : dimC, 10)
                yy += 20
            }
            if (m > 1)
                for i, nm in names {
                    if (yy + 15 > h)
                        break
                    GdipShape(gfx, argb(cols[i]), 0, yy + 4, 8, 8)
                    GdipTxt(tx, TileFmt(mets[i], tot[i]), w * 0.55, yy, w * 0.45, 15, txtC, 10, true, 2)
                    GdipTxt(tx, nm, 12, yy, w * 0.55 - 14, 15, dimC, 10)
                    yy += 15
                }
        } else if (typ = "reach") {                    ; big % today + sparkline of the daily %
            vals := ex.reach, nv := vals.Length, side := (w >= h * 1.5)
            sz := Max(14, Min(h * (side ? 0.55 : 0.34), 40))
            bw2 := side ? w * 0.42 : w
            GdipTxt(tx, ex.txt, 0, side ? (h - sz * 1.35) / 2 - 8 : 0, bw2, sz * 1.35, txtC, sz, true)
            GdipTxt(tx, ex.sub, 0, side ? (h - sz * 1.35) / 2 + sz * 1.35 - 8 : sz * 1.35, bw2, 15, dimC, 9.5)
            sx := side ? w * 0.45 : 0, sy := side ? 6 : sz * 1.35 + 20, sw2 := w - sx - 6, sh2 := h - sy - 16
            if (sh2 >= 12 && sw2 >= 30 && nv >= 2) {
                GdipSeg(gfx, argb(dimC, 55), 1, sx, sy, sx + sw2, sy)
                GdipSeg(gfx, argb(dimC, 55), 1, sx, sy + sh2, sx + sw2, sy + sh2)
                GdipTxt(tx, ex.HasProp("l0") ? ex.l0 : TileDayLbl(1, nv), sx, sy + sh2 + 1, 60, 14, dimC, 9, false, 0)
                GdipTxt(tx, ex.HasProp("l1") ? ex.l1 : "Today", sx + sw2 - 60, sy + sh2 + 1, 60, 14, dimC, 9, false, 2)
                prevX := "", prevY := ""
                for i, v in vals {                     ; days without calls leave a gap
                    px := sx + (i - 1) * sw2 / (nv - 1)
                    if (v < 0) {
                        prevX := ""
                        continue
                    }
                    py := sy + sh2 - sh2 * v / 100
                    if (prevX != "")
                        GdipSeg(gfx, argb(cols[1]), 2, prevX, prevY, px, py)
                    GdipShape(gfx, argb(cols[1]), px - 2.5, py - 2.5, 5, 5, "e")
                    prevX := px, prevY := py
                }
            }
        } else if (top <= 0 && (typ = "pace" || typ = "wow" || typ = "stack")) {
            GdipTxt(tx, "No data yet", 0, 0, w, h, dimC, 10.5, false, 1)
        } else if (typ = "total") {                    ; big total + a small area of the running total
            cum := [], rsum := 0, isc := (SubStr(mets[1], 1, 4) = "cum:")
            for v in ser[1]
                rsum := isc ? v : rsum + v, cum.Push(rsum)
            big := f0(tot[1])
            sz := Max(14, Min(h * 0.36, 34, (w - 2) / Max(3, StrLen(big)) / 0.58))
            GdipTxt(tx, big, 0, 0, w, sz * 1.35, txtC, sz, true)
            ay0 := sz * 1.35 + 4, ay1 := h - 2, mx := cum.Length ? cum[cum.Length] : 0
            if (mx <= 0 || n < 2 || ay1 - ay0 < 12)
                GdipTxt(tx, mx <= 0 ? "No data yet" : "last " n " days", 0, ay0, w, 15, dimC, 10)
            else {
                pts := Buffer(8 * (n + 2))
                Loop n
                    NumPut("Float", (A_Index - 1) * (w - 2) / (n - 1) + 1, "Float", ay1 - (ay1 - ay0) * cum[A_Index] / mx, pts, (A_Index - 1) * 8)
                NumPut("Float", w - 1, "Float", ay1, "Float", 1, "Float", ay1, pts, n * 8)
                br := 0, pen := 0
                DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb(cols[1], 85), "Ptr*", &br)
                DllCall("gdiplus\GdipFillPolygon2", "Ptr", gfx, "Ptr", br, "Ptr", pts, "Int", n + 2)
                DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
                DllCall("gdiplus\GdipCreatePen1", "UInt", argb(cols[1]), "Float", 2, "Int", 2, "Ptr*", &pen)
                DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
                DllCall("gdiplus\GdipDrawLines", "Ptr", gfx, "Ptr", pen, "Ptr", pts, "Int", n)
                DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
            }
        } else if (typ = "heat") {
            lw := Min(64, w * 0.3), gx := lw + 4, gw := w - gx, gh := h - 16, cwd := gw / n
            mr := Min(m, Max(1, Floor(gh / 12))), rowH := gh / mr          ; rows that fit (>= 12 high)
            for i, s in ser {
                if (i > mr)
                    break
                rmx := 0
                for v in s
                    rmx := Max(rmx, v)
                GdipTxt(tx, names[i], 0, (i - 1) * rowH, lw, rowH, dimC, 10)
                for j, v in s
                    GdipShape(gfx, argb(cols[i], v > 0 ? Round(50 + 205 * v / rmx) : 22), gx + (j - 1) * cwd + 0.5, (i - 1) * rowH + 0.5, Max(1, cwd - 1), Max(1, rowH - 1))
            }
            GdipTxt(tx, (m > mr) ? "+" (m - mr) " more" : "darker = more", 0, h - 14, lw + 4, 14, dimC, 9)
            step := Max(1, Ceil(34 / cwd))
            Loop n
                if (Mod(n - A_Index, step) = 0)
                    GdipTxt(tx, (hasEx && ex.HasProp("xl")) ? ex.xl[A_Index] : TileDayLbl(A_Index, n), gx + (A_Index - 0.5) * cwd - 20, h - 14, 40, 14, dimC, 9, false, 1)
        } else if (typ = "bar") {
            vw := 0, umx := Map()                                      ; umx: biggest bar per unit, so a time bar doesn't flatten counts
            for i, t in tot {
                u := TileUnit(mets[i]), umx[u] := Max(umx.Get(u, 0), t)
                vw := Max(vw, StrLen(TileFmt(mets[i], t)) * 6.4 + 4)
            }
            fit := Max(1, Floor(h / 16)), cut := (m > fit)            ; rows that fit; the last row says "+N more"
            if (cut && fit > 1)
                fit -= 1
            mr := Min(m, fit), rowH := h / (mr + (cut ? 1 : 0)), bh := Max(2, Min(22, rowH - 6))
            lw := Min(Max(40, w * 0.32), 110), bx := lw + 4, bmw := Max(4, w - bx - vw - 4)
            if cut
                GdipTxt(tx, "+" (m - mr) " more", 0, mr * rowH, w, rowH, dimC, 10)
            for i, t in tot {
                if (i > mr)
                    break
                ry := (i - 1) * rowH, bw := (umx[TileUnit(mets[i])] > 0) ? Max(2, bmw * t / umx[TileUnit(mets[i])]) : 2
                GdipTxt(tx, names[i], 0, ry, lw, rowH, dimC, 10)
                GdipShape(gfx, argb(cols[i]), bx, ry + (rowH - bh) / 2, bw, bh)
                GdipTxt(tx, TileFmt(mets[i], t), bx + bw + 4, ry, vw, rowH, txtC, 10, true)
            }
        } else if (typ = "pie") {
            dd := Min(h - 4, w * 0.55), ox := 2, oy := (h - dd) / 2, total := 0
            for t in tot
                total += t
            if (total <= 0) {
                GdipShape(gfx, argb(dimC, 60), ox, oy, dd, dd, "e")
                GdipShape(gfx, argb(bg), ox + dd * 0.3, oy + dd * 0.3, dd * 0.4, dd * 0.4, "e")
                GdipTxt(tx, "no data yet", dd + 12, 0, w - dd - 14, h, dimC, 10)
            } else {
                ang := -90
                for i, t in tot {
                    sw := 360 * t / total, br := 0
                    if (sw <= 0)
                        continue
                    DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb(cols[i]), "Ptr*", &br)
                    DllCall("gdiplus\GdipFillPie", "Ptr", gfx, "Ptr", br, "Float", ox, "Float", oy, "Float", dd, "Float", dd, "Float", ang, "Float", sw)
                    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
                    ang += sw
                }
                GdipShape(gfx, argb(bg), ox + dd * 0.3, oy + dd * 0.3, dd * 0.4, dd * 0.4, "e")    ; donut hole
                ang := -90
                if (dd >= 80)
                    for i, t in tot {
                        sw := 360 * t / total
                        if (sw >= 36) {                ; % on the slice, dark or light text for contrast
                            a := (ang + sw / 2) * 3.14159265 / 180, rr := dd * 0.5 * 0.65
                            cr := Integer("0x" SubStr(cols[i], 1, 2)), cg := Integer("0x" SubStr(cols[i], 3, 2)), cb := Integer("0x" SubStr(cols[i], 5, 2))
                            GdipTxt(tx, Round(100 * t / total) "%", ox + dd / 2 + Cos(a) * rr - 18, oy + dd / 2 + Sin(a) * rr - 8, 36, 16
                                , (0.299 * cr + 0.587 * cg + 0.114 * cb > 150) ? "1F1F24" : "FFFFFF", 9.5, true, 1)
                        }
                        ang += sw
                    }
                tt := TileFmt(mets[1], total)              ; total: in the hole if it fits, and the legend's first row
                if (StrLen(tt) * 6 <= dd * 0.4)
                    GdipTxt(tx, tt, ox + dd * 0.3, oy + dd * 0.3, dd * 0.4, dd * 0.4, txtC, 9.5, true, 1)
                lx := dd + 12, fit := Max(1, Floor(h / 15)), ly := (h - Min(m + 1, fit) * 15) / 2
                GdipTxt(tx, "Total " tt, lx, ly, w - lx, 15, dimC, 10, true)
                for i, t in tot {
                    if (i + 1 > fit)
                        break
                    GdipShape(gfx, argb(cols[i]), lx, ly + i * 15 + 4, 8, 8)
                    GdipTxt(tx, Round(100 * t / total) "% " names[i] " · " TileFmt(mets[i], t), lx + 12, ly + i * 15, w - lx - 12, 15, txtC, 10)
                }
            }
        } else {                                       ; line / multi / area / col: shared axes
            yl := mixed ? "max" : f0(top), lm := Max(16, StrLen(yl) * 6.2 + 6)
            lgN := [], lgX := [], lgR := [], lx := 0, lr := 0       ; legend: square + name, wraps to more rows (all names show)
            for i, nm in names {
                if mixed                               ; each series has its own scale: show its max
                    nm .= " · max " TileFmt(mets[i], smax[i])
                tw := StrLen(nm) * 5.8 + 4
                if (lx > 0 && lx + 11 + tw > w && lr < 2)
                    lx := 0, lr++
                lgN.Push(nm), lgX.Push(lx), lgR.Push(lr)
                lx += 11 + tw + 8
            }
            px0 := lm + 8, px1 := w - 14, py0 := 24 + lr * 15, py1 := h - 16
            for i, nm in lgN {
                GdipShape(gfx, argb(cols[i]), lgX[i], 4 + lgR[i] * 15, 8, 8)
                GdipTxt(tx, nm, lgX[i] + 11, lgR[i] * 15, w - lgX[i] - 11, 15, dimC, 10)
            }
            for gy in [py0, (py0 + py1) / 2, py1]
                GdipSeg(gfx, argb(dimC, 55), 1, lm, gy, w - 4, gy)
            GdipTxt(tx, yl, 0, py0 - 8, lm - 3, 16, dimC, 9.5, false, 2)
            GdipTxt(tx, "0", 0, py1 - 8, lm - 3, 16, dimC, 9.5, false, 2)
            isCol := (typ = "col" || typ = "stack")
            pitch := isCol ? (px1 - px0) / n : (px1 - px0) / Max(1, n - 1)
            step := Max(1, Ceil(34 / pitch))
            Loop n {                                   ; x labels, thinned back from today
                if (Mod(n - A_Index, step) != 0)
                    continue
                xj := isCol ? px0 + (A_Index - 0.5) * pitch : px0 + (A_Index - 1) * pitch
                GdipTxt(tx, (hasEx && ex.HasProp("xl")) ? ex.xl[A_Index] : TileDayLbl(A_Index, n), xj - 20, py1 + 1, 40, 14, dimC, 9.5, false, 1)
            }
            if (typ = "stack") {
                bw := Min(pitch * 0.7, 44)
                Loop n {
                    j := A_Index, yb := py1, st := 0
                    for i, s in ser {
                        v := s[j], st += v
                        if (v <= 0)
                            continue
                        sh := Max(1, (py1 - py0) * v / ptop), bxx := px0 + (j - 1) * pitch + (pitch - bw) / 2
                        GdipShape(gfx, argb(cols[i]), bxx, yb - sh, bw, sh)
                        yb -= sh
                    }
                    ft := Thou(st)
                    if (st > 0 && pitch >= StrLen(ft) * 6 + 2 && yb - 13 >= 12)
                        GdipTxt(tx, ft, px0 + (j - 1) * pitch, yb - 14, pitch, 14, txtC, 9.5, false, 1)
                }
            } else if isCol {
                bw := Min(pitch * 0.8 / m, 44), gwid := bw * m
                Loop n {
                    j := A_Index
                    for i, s in ser {
                        v := s[j]
                        if (v <= 0)
                            continue
                        bh := Max(1.5, (py1 - py0) * pser[i][j] / ptop), bxx := px0 + (j - 1) * pitch + (pitch - gwid) / 2 + (i - 1) * bw
                        GdipShape(gfx, argb(cols[i]), bxx, py1 - bh, Max(1, bw - (m > 1 ? 1 : 0)), bh)
                        fv := TileFmt(mets[i], v), av := (m = 1) ? pitch : bw
                        if (av >= StrLen(fv) * 6 + 2 && py1 - bh - 13 >= 12)
                            GdipTxt(tx, fv, bxx + bw / 2 - av / 2, py1 - bh - 14, av, 14, txtC, 9.5, false, 1)
                    }
                }
            } else {
                for i, s in pser {
                    ln := (hasEx && ex.HasProp("len")) ? Min(n, ex.len[i]) : n     ; points to draw (today so far, ...)
                    if (ln < 1)
                        continue
                    pts := Buffer(8 * (n + 2))
                    Loop ln
                        NumPut("Float", px0 + (A_Index - 1) * pitch, "Float", (ptop > 0) ? py1 - (py1 - py0) * s[A_Index] / ptop : py1, pts, (A_Index - 1) * 8)
                    if (typ = "area" && ln = n) {
                        NumPut("Float", px0 + (n - 1) * pitch, "Float", py1, "Float", px0, "Float", py1, pts, n * 8)
                        br := 0
                        DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb(cols[i], 85), "Ptr*", &br)
                        DllCall("gdiplus\GdipFillPolygon2", "Ptr", gfx, "Ptr", br, "Ptr", pts, "Int", n + 2)
                        DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
                    }
                    pen := 0
                    DllCall("gdiplus\GdipCreatePen1", "UInt", argb(cols[i]), "Float", 2, "Int", 2, "Ptr*", &pen)
                    DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
                    if (hasEx && ex.HasProp("dash") && ex.dash[i])
                        DllCall("gdiplus\GdipSetPenDashStyle", "Ptr", pen, "Int", 1)     ; dashed = the comparison line
                    if (ln >= 2)
                        DllCall("gdiplus\GdipDrawLines", "Ptr", gfx, "Ptr", pen, "Ptr", pts, "Int", ln)
                    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
                    if (n <= 14 || (hasEx && n > 14 && !(ex.HasProp("dash") && ex.dash[i])))     ; short series: a dot per point; "now" dot on long ones
                        Loop (n <= 14 ? ln : 1) {
                            dj := (n <= 14) ? A_Index : ln
                            GdipShape(gfx, argb(cols[i]), NumGet(pts, (dj - 1) * 8, "Float") - 2.5, NumGet(pts, (dj - 1) * 8 + 4, "Float") - 2.5, 5, 5, "e")
                        }
                }
            }
        }
    } catch as e
        err := e
    for sf in tx.sf
        DllCall("gdiplus\GdipDeleteStringFormat", "Ptr", sf)
    if tx.ff
        DllCall("gdiplus\GdipDeleteFontFamily", "Ptr", tx.ff)
    if err {
        DllCall("gdiplus\GdipDeleteGraphics", "Ptr", cv.gfx)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", cv.bmp)
        throw err
    }
    return GdipFinish(cv, bg)
}

; Day label of position i in n days ending today: weekday for a week or less, else M/d.
TileDayLbl(i, n) {
    if (i = n)
        return "Today"
    return FormatTime(DateAdd(A_Now, i - n, "Days"), n <= 7 ? "ddd" : "M/d")
}

; Bars with rounded tops and a vertical gradient. Bar `hi` is solid, the rest ~60%.
; All zero = thin baseline bars.
GradBars(wLog, hLog, vals, hi, bg) {
    cv := GdipCanvas(wLog, hLog, bg), k := cv.k, w := cv.w, h := cv.h, gfx := cv.gfx
    n := vals.Length, gap := 3 * k, bw := (w - gap * (n - 1)) / n, base := h - 1 * k, top := 0
    for v in vals
        top := Max(top, v)
    c1 := Integer("0x" Mix(UI_ACCENT, "FFFFFF", 0.35)), c2 := Integer("0x" Mix(UI_ACCENT, "000000", 0.3))
    for i, v in vals {
        bh := (top > 0) ? Max(2 * k, (base - 1) * v / top) : 2 * k
        x := (i - 1) * (bw + gap), y := base - bh, r := Min(5 * k, bw / 2, bh)
        a := (i = hi) ? 0xFF : 0x99
        path := 0, br := 0, rc := Buffer(16)
        NumPut("Float", x, "Float", y, "Float", bw, "Float", Max(1, bh), rc)
        DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
        DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y, "Float", 2 * r, "Float", 2 * r, "Float", 180, "Float", 90)
        DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + bw - 2 * r, "Float", y, "Float", 2 * r, "Float", 2 * r, "Float", 270, "Float", 90)
        DllCall("gdiplus\GdipAddPathLine", "Ptr", path, "Float", x + bw, "Float", y + r, "Float", x + bw, "Float", base)
        DllCall("gdiplus\GdipAddPathLine", "Ptr", path, "Float", x + bw, "Float", base, "Float", x, "Float", base)
        DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)
        DllCall("gdiplus\GdipCreateLineBrushFromRect", "Ptr", rc, "UInt", (a << 24) | c1, "UInt", (a << 24) | c2, "Int", 1, "Int", 3, "Ptr*", &br)
        DllCall("gdiplus\GdipFillPath", "Ptr", gfx, "Ptr", br, "Ptr", path)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
        DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    }
    return GdipFinish(cv, bg)
}

; Progress ring: track circle + accent arc from 12 o'clock clockwise (green at 100%).
Ring(size, frac, bg) {
    cv := GdipCanvas(size, size, bg), k := cv.k, w := cv.w, gfx := cv.gfx
    pw := 5 * k, d := w - pw - 2, pen := 0
    DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000 | Integer("0x" Mix(UI_DIM, bg, 0.25)), "Float", pw, "Int", 2, "Ptr*", &pen)
    DllCall("gdiplus\GdipDrawEllipse", "Ptr", gfx, "Ptr", pen, "Float", pw / 2 + 1, "Float", pw / 2 + 1, "Float", d, "Float", d)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    if (frac > 0) {
        DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000 | Integer("0x" (frac >= 1 ? UI_GOOD : UI_ACCENT)), "Float", pw, "Int", 2, "Ptr*", &pen)
        DllCall("gdiplus\GdipSetPenStartCap", "Ptr", pen, "Int", 2)
        DllCall("gdiplus\GdipSetPenEndCap", "Ptr", pen, "Int", 2)
        DllCall("gdiplus\GdipDrawArc", "Ptr", gfx, "Ptr", pen, "Float", pw / 2 + 1, "Float", pw / 2 + 1, "Float", d, "Float", d, "Float", -90, "Float", 360 * Min(1, frac))
        DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    }
    return GdipFinish(cv, bg)
}

; Counts per hour of the last 28 days (this PC's local time): rows Mon-Fri,
; columns 07:00-18:00. Returns {grid, total}.
HourGrid() {
    grid := []
    Loop 5 {
        row := []
        Loop 12
            row.Push(0)
        grid.Push(row)
    }
    total := 0, today := FormatTime(, "yyyyMMdd")
    for key, val in IniSection("hours") {
        if (StrLen(key) != 10 || !IsInteger(key) || !IsNumber(val))
            continue
        d := SubStr(key, 1, 8), hr := Integer(SubStr(key, 9, 2))
        age := DateDiff(today, d, "Days")
        if (age < 0 || age > 27 || hr < 7 || hr > 18)
            continue
        wd := Integer(FormatTime(d, "WDay"))            ; 1 = Sunday ... 7 = Saturday
        if (wd < 2 || wd > 6)
            continue
        grid[wd - 1][hr - 6] += Number(val)
        total += Number(val)
    }
    return {grid: grid, total: total}
}

; The locked achievement you are closest to (secret ones are left out).
; Returns {name, cur, n, frac, d}, or "" if there is none.
NextAchievement() {
    secret := Map()
    for grp in ACH_GROUPS
        if grp.secret
            for id in grp.ids
                secret[id] := true
    best := "", bestFrac := -1
    for d in ACH_DEFS {
        if (UNLOCKED.Has(d.id) || secret.Has(d.id))
            continue
        cur := Min(StatGet(d.stat), d.n), frac := cur / d.n
        if (frac < 1 && frac > bestFrac)
            best := {name: d.name, cur: cur, n: d.n, frac: frac, d: d}, bestFrac := frac
    }
    return best
}

; A whole settings-file section as a Map (one file read instead of many).
IniSection(sec) {
    m := Map()
    try for line in StrSplit(IniRead(INI_FILE, sec), "`n", "`r")
        if (p := InStr(line, "="))
            m[SubStr(line, 1, p - 1)] := SubStr(line, p + 1)
    return m
}
IniNum(m, key) => (m.Has(key) && IsNumber(m[key])) ? Number(m[key]) : 0

; "1 h 20 min" / "25 min" / "40 s"
SavedText(secs) {
    if (secs < 60)
        return Round(secs) " s"
    m := Round(secs / 60)
    return (m >= 60 ? m // 60 " h " : "") (Mod(m, 60) || m < 60 ? Mod(m, 60) " min" : "")
}

; Sets a stat to at least this value.
StatAtLeast(key, value) {
    if (StatGet(key) < value) {
        STATS[key] := value
        try IniWrite(value, INI_FILE, "stats", key)
        AchCheck()
    }
}

AchCheck() {
    for d in ACH_DEFS {
        if (UNLOCKED.Has(d.id) || StatGet(d.stat) < d.n)
            continue
        when := FormatTime(, "yyyy-MM-dd")
        UNLOCKED[d.id] := when
        try IniWrite(when, INI_FILE, "achievements", d.id)
        secret := false
        for grp in ACH_GROUPS
            if (grp.secret && grp.ids[1] = d.id)
                secret := true
        if (CFG["popups"] = "On" && CFG["workmode"] != "On")
            Toast(d, secret)
        if (d.id = "pod500")                 ; golden truck from now on
            TK.party := -1
    }
}

; Called at the start of every hotkey: totals, days, streaks, time of day, speed.
RecordUse() {
    static recent := []
    now := A_TickCount
    today := FormatTime(, "yyyyMMdd")
    STATS["total"] := StatGet("total") + 1
    try IniWrite(STATS["total"], INI_FILE, "stats", "total")
    last := IniRead(INI_FILE, "stats", "lastDay", "")
    if (last != today) {
        Stat("days")
        streak := (last != "" && NextWorkday(last, today)) ? StatGet("streak") + 1 : 1
        STATS["streak"] := streak
        try IniWrite(streak, INI_FILE, "stats", "streak")
        try IniWrite(today, INI_FILE, "stats", "lastDay")
        try IniWrite(0, INI_FILE, "stats", "dayCount")
        StatAtLeast("beststreak", streak)
    }
    dc := Integer(IniRead(INI_FILE, "stats", "dayCount", 0)) + 1
    try IniWrite(dc, INI_FILE, "stats", "dayCount")
    StatAtLeast("daymax", dc)
    hour := Integer(A_Hour)
    if (hour < 7)
        StatAtLeast("dawn", 1)
    if (hour >= 21)
        StatAtLeast("night", 1)
    if PartyNow()
        StatAtLeast("tgif", 1)
    recent.Push(now)
    while (recent.Length && now - recent[1] > 120000)
        recent.RemoveAt(1)
    if (recent.Length >= 5)
        StatAtLeast("pedal", 1)
}

; True if no weekday was skipped between the two dates (weekends don't break a streak).
NextWorkday(last, today) {
    d := last
    Loop 7 {
        d := FormatTime(DateAdd(d, 1, "Days"), "yyyyMMdd")
        if (d = today)
            return true
        wd := Integer(FormatTime(d, "WDay"))          ; 1 = Sunday, 7 = Saturday
        if (wd != 1 && wd != 7)
            return false
    }
    return false
}

PlayHorn() {
    if (CFG["sound"] = "On" && CFG["workmode"] != "On")
        try SoundPlay(SPRITE_DIR "\horn.wav")
}

; ---- unlock pop-up ----
TST := {gui: "", queue: [], t0: 0, busy: false}

Toast(d, secret := false) {
    TST.queue.Push({d: d, secret: secret})
    if !TST.busy
        ToastNext()
}

ToastNext() {
    if !TST.queue.Length {
        TST.busy := false
        return
    }
    TST.busy := true
    item := TST.queue.RemoveAt(1)
    d := item.d
    icon := "🏆"
    for grp in ACH_GROUPS
        for id in grp.ids
            if (id = d.id)
                icon := grp.icon
    W := 380, H := 78
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 +E0x20")
    g.BackColor := UI_BG
    g.MarginX := 0
    g.MarginY := 0
    g.AddText("x0 y0 w5 h" H " Background" UI_GOLD "")
    g.SetFont("s24 w400 c" UI_GOLD "", "Segoe UI Emoji")
    g.AddText("x18 y14 w48 h48 Center +0x200", icon)
    g.SetFont("s8 w700 c" UI_ACCENT, "Segoe UI")
    g.AddText("x76 y12 w" (W - 90), item.secret ? "SECRET ACHIEVEMENT" : "ACHIEVEMENT UNLOCKED")
    g.SetFont("s12 w700 c" UI_TEXT, "Segoe UI")
    g.AddText("x76 y28 w" (W - 90) " +0xC +0x80", d.name)
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x76 y52 w" (W - 90) " +0xC +0x80", d.desc)
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b)
    sw := Round(W * A_ScreenDPI / 96)
    WinSetTransparent(0, g.Hwnd)
    g.Show("NA x" (l + (r - l - sw) // 2) " y" (t + 230) " w" W " h" H)
    TST.gui := g
    TST.t0 := A_TickCount
    PlayHorn()
    SetTimer(ToastTick, 20)
}

ToastTick() {                         ; timer: a slip here can't freeze the window
    try ToastTickBody()
    catch
        SetTimer(ToastTick, 0)
}

ToastTickBody() {
    if !IsObject(TST.gui) {
        SetTimer(ToastTick, 0)
        return
    }
    t := A_TickCount - TST.t0
    if (t < 250)
        a := Round(240 * t / 250)
    else if (t < 3200)
        a := 240
    else
        a := Round(240 * (1 - (t - 3200) / 400))
    if (a <= 0) {
        SetTimer(ToastTick, 0)
        TST.gui.Destroy()
        TST.gui := ""
        ToastNext()
        return
    }
    try WinSetTransparent(a, TST.gui.Hwnd)
}


; Tray icon: right-click menu, double-click opens the menu.
TrayInit() {
    A_IconTip := "Haulkey"
    tm := A_TrayMenu
    tm.Delete()
    tm.Add("Open menu", (*) => ShowMenu())
    tm.Add("Pause hotkeys", TogglePause)
    tm.Add()
    tm.Add("Glass: switch to Simple", GlassToSimple)   ; way out if glass ever acts up
    tm.Add("Reload", (*) => Reload())
    tm.Add("Exit", (*) => ExitApp())
    tm.Default := "Open menu"
    tm.ClickCount := 2
}


; =====================================================================
;  DETENTION CARD
;  Appointment on top, the two times, then the math like a receipt.
;  Free time is always FREE_HOURS; the rate starts at $50 and can be
;  changed here for this one request. Enter = next / done, Esc = cancel.
;  Returns {arr, dep, late, rate} or "".
; =====================================================================
DetentionCard(where, appt, place, sides := "") {
    res := {ok: false, arr: "", dep: "", late: false, rate: RATE, where: where, appt: appt, place: place}
    win := {e: ApptEndMinutes(appt), s: -1}                ; the appointment window (start / end, minutes)
    try win.s := ToMinutes(RegExReplace(appt, "\s*-.*$"))
    W := 520, X := 26, TW := W - 2 * X, RX := X + TW
    g := Gui("+AlwaysOnTop -Caption +ToolWindow")
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)
    g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
    whereCtl := g.AddText("x" X " y20 w" (TW - 190), "DETENTION  ·  " where)
    if IsObject(sides) {                                   ; shipper / receiver switch (click, or Ctrl+Tab)
        g.SetFont("s8 w700", "Segoe UI")
        sw1 := g.AddText("x" (RX - 184) " y14 w90 h24 Center +0x200", "SHIPPER")
        sw2 := g.AddText("x" (RX - 90) " y14 w90 h24 Center +0x200", "RECEIVER")
        sw1.OnEvent("Click", (*) => SetSide("SHIPPER"))
        sw2.OnEvent("Click", (*) => SetSide("RECEIVER"))
    }
    g.SetFont("s18 w700 c" UI_TEXT, "Segoe UI")
    apptCtl := g.AddText("x" X " y38 w" TW " +0xC", "Appointment   " appt)
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    yt := ApptYourTime(appt, place)
    placeCtl := g.AddText("x" X " y72 w" TW " +0xC", place (yt != "" ? "      " yt : ""))

    edits := [], notes := []
    for i, lbl in ["ARRIVED", "LEFT"] {
        ex := X + (i - 1) * (TW // 2 + 6), ew := TW // 2 - 6
        g.SetFont("s9 w700 c" UI_DIM, "Segoe UI")
        g.AddText("x" ex " y102 w" ew, lbl)
        g.SetFont("s16 w400 c" UI_TEXT, "Segoe UI")
        e := g.AddEdit("x" ex " y120 w" ew " r1 -E0x200 Background" UI_PANEL)
        e.OnEvent("Change", Update)
        edits.Push(e)
        g.SetFont("s9 w400 c" UI_BAD "", "Segoe UI")
        notes.Push(g.AddText("x" ex " y162 w" ew " h16 +0xC", ""))
    }

    ; the receipt
    g.AddText("x" X " y188 w" TW " h1 Background" UI_PANEL)
    g.SetFont("s11 w400 c" UI_TEXT, "Segoe UI")
    g.AddText("x" X " y202 w200", "On site")
    onSite := g.AddText("x" (RX - 220) " y202 w220 Right", "")
    g.SetFont("s11 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y234 w200", "Free time")
    g.AddText("x" (RX - 220) " y234 w220 Right", "−  " HrsMin(FREE_HOURS * 60))
    g.AddText("x" X " y268 w" TW " h1 Background" UI_PANEL)
    g.SetFont("s11 w700 c" UI_TEXT, "Segoe UI")
    g.AddText("x" X " y282 w120", "Billable")
    g.SetFont("s11 w400 c" UI_TEXT, "Segoe UI")
    billTxt := g.AddText("x" (RX - 330) " y282 w240 Right", "")
    g.AddText("x" (RX - 88) " y282 w14 Right", "$")
    rateEdit := g.AddEdit("x" (RX - 72) " y278 w40 r1 Center -E0x200 Background" UI_PANEL, RATE)
    g.SetFont("s11 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" (RX - 30) " y282 w30", "/hr")
    g.SetFont("s22 w800 c" UI_GOLD "", "Segoe UI")
    total := g.AddText("x" X " y312 w" TW " h40 Right +0xC", "")
    rateEdit.OnEvent("Change", Update)

    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    bw := (TW - 12) // 2
    ok := g.AddText("x" X " y366 w" bw " h38 Center +0x200 Background" UI_ACCENT, "Next   (Enter)")
    ok.OnEvent("Click", Enter)
    g.SetFont("s10 w600 c" UI_DIM, "Segoe UI")
    g.AddText("x" (X + bw + 12) " y366 w" bw " h38 Center +0x200 Background" UI_PANEL, "Cancel   (Esc)").OnEvent("Click", Close)
    g.AddButton("x-200 y-200 w10 h10 Default").OnEvent("Click", Enter)
    g.OnEvent("Escape", Close)
    g.OnEvent("Close", Close)
    H := 428
    dh := g.Hwnd
    if IsObject(sides) {
        SideLook()
        HotIfWinActive("ahk_id " g.Hwnd)
        Hotkey("^Tab", (*) => SetSide(res.where = "SHIPPER" ? "RECEIVER" : "SHIPPER"), "On")
        HotIfWinActive()
    }
    Update()

    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    g.Show("x" (l + (r - l - sw) // 2) " y" (t + (b - t - sh) // 2) " w" W " h" H)
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    edits[1].Focus()
    ModalWait(dh)
    if IsObject(sides) {                                   ; the Ctrl+Tab switch was only for this card
        HotIfWinActive("ahk_id " dh)
        try Hotkey("^Tab", "Off")
        HotIfWinActive()
    }
    return res.ok ? res : ""

    ; Flip between billing the shipper (pickup) and the receiver (delivery).
    SetSide(side) {
        if !IsObject(sides) || side = res.where
            return
        sd := sides[side]
        res.where := side, res.appt := sd.appt, res.place := sd.place
        win.e := ApptEndMinutes(sd.appt), win.s := -1
        try win.s := ToMinutes(RegExReplace(sd.appt, "\s*-.*$"))
        try {
            whereCtl.Value := "DETENTION  ·  " side
            apptCtl.Value := "Appointment   " sd.appt
            yt2 := ApptYourTime(sd.appt, sd.place)
            placeCtl.Value := sd.place (yt2 != "" ? "      " yt2 : "")
        }
        SideLook()
        Update()
    }
    SideLook() {
        try {
            for pair in [[sw1, "SHIPPER"], [sw2, "RECEIVER"]] {
                on := (res.where = pair[2])
                pair[1].Opt("Background" (on ? UI_ACCENT : UI_PANEL) " c" (on ? "FFFFFF" : UI_DIM))
                pair[1].Redraw()
            }
        }
    }

    Minutes(txt) {
        try return ToMinutes(txt)
        return -1
    }
    Num(ctl, def) {
        v := Trim(StrReplace(ctl.Value, ",", "."))
        return (IsNumber(v) && v >= 0) ? Number(v) : def
    }
    Clock(m) => Format("{:02}:{:02}", Mod(m // 60, 24), Mod(m, 60))
    ; Late = arrived after the window closed. Overnight windows (14:00 - 01:00)
    ; are only late between the end and the next start.
    IsLate(a) {
        if (a < 0 || win.e < 0)
            return false
        if (win.s >= 0 && win.e < win.s)
            return a > win.e && a < win.s
        return a > win.e
    }
    Update(*) {
        a := Minutes(edits[1].Value), d := Minutes(edits[2].Value)
        res.rate := Num(rateEdit, RATE)
        late := IsLate(a)
        try {
            notes[1].Value := late ? "Late · window ended " Clock(win.e) : ""
            notes[2].Value := ""
            if (a < 0 || d < 0 || late) {
                onSite.Value := "", billTxt.Value := ""
                total.Opt(late ? "c" UI_BAD "" : "c" UI_GOLD "")
                total.Value := late ? "No detention" : ""
            } else {
                mins := d - a
                if (mins <= 0)
                    mins += 1440
                early := (win.s >= 0) ? win.s - a : 0          ; clock starts at the appointment, not an early arrival
                if (early < -720)
                    early += 1440
                else if (early > 720)
                    early -= 1440
                bill := Max(0, mins - Max(0, early) - FREE_HOURS * 60)
                if (early > 0)
                    notes[1].Value := "Early " HrsMin(early) " · not billed (clock starts " Clock(win.s) ")"
                onSite.Value := HrsMin(mins)
                billTxt.Value := HrsMin(bill) "   ×"
                total.Opt("c" UI_GOLD "")
                total.Value := "$" Money(Round(bill * res.rate / 60, 2))
            }
            ok.Value := (a >= 0 && d >= 0 && !late) ? "Done   (Enter)" : "Next   (Enter)"
        }
    }
    Enter(*) {
        a := Minutes(edits[1].Value)
        if (a < 0)
            return Warn(1, "Can't read this time")
        if IsLate(a) {
            res.ok := true, res.late := true, res.arr := Trim(edits[1].Value)
            return g.Destroy()
        }
        if (Minutes(edits[2].Value) < 0) {
            if (edits[2].Value != "")
                return Warn(2, "Can't read this time")
            return edits[2].Focus()
        }
        res.ok := true, res.arr := Trim(edits[1].Value), res.dep := Trim(edits[2].Value)
        g.Destroy()
    }
    Warn(i, msg) {
        try {
            notes[i].Value := msg
            edits[i].Focus()
        }
    }
    Close(*) {
        g.Destroy()
    }
}

; =====================================================================
;  YOUR OWN SHORTCUTS
;  A typed word (like "eta") or Ctrl+Alt+letter that types your text.
;  Saved in front_hotkeys.ini [custom]. In the text, {greeting} becomes
;  Good morning/afternoon/evening and {load} the load # you copied.
; =====================================================================
CUSTOM := Map()                                       ; trigger -> text
CUSTOM_IF := (*) => FrontWindow()
TAKEN_WORDS := ["gm", "ty", "updt", "gtg", "mt"]

CustomLoad() {
    for trig, txt in CUSTOM                           ; switch the old ones off first
        CustomRegister(trig, txt, false)
    CUSTOM.Clear()
    try for line in StrSplit(IniRead(INI_FILE, "custom"), "`n", "`r")
        if (p := InStr(line, "="))
            CUSTOM[SubStr(line, 1, p - 1)] := StrReplace(SubStr(line, p + 1), "\n", "`n")
    for trig, txt in CUSTOM
        try CustomRegister(trig, txt, true)
}

CustomRegister(trig, txt, on) {
    if (SubStr(trig, 1, 2) = "^!") {
        HotIf(CUSTOM_IF)
        if on
            Hotkey(trig, CustomKeyFn(txt), "On")
        else
            try Hotkey(trig, "Off")
        HotIf()
    } else {
        HotIf(TypedWordsOK)                           ; Front only, or everywhere (Settings)
        if on
            Hotstring(":B0:" trig, CustomWordFn(trig, txt), "On")
        else
            try Hotstring(":B0:" trig, , "Off")
        HotIf()
    }
}

CustomKeyFn(txt) => (*) => Guarded(() => CustomType(txt))
CustomWordFn(trig, txt) => (*) => CustomWord(trig, txt)

CustomType(txt) {
    CheckPlace()
    SendText(CustomFill(txt))
    Stat("custom")
}

CustomWord(trig, txt) {
    Send("{BS " (StrLen(trig) + 1) "}")
    SendText(CustomFill(txt) A_EndChar)
    Stat("custom")
}

CustomFill(txt) {
    if InStr(txt, "{greeting}")
        txt := StrReplace(txt, "{greeting}", TimeGreeting())
    if RegExMatch(txt, "\{(load|driver|carrier|customer|pickup|delivery)\}") {
        info := ""
        try info := ParseLoad(LoadText())
        for ph, field in Map("{load}", "load", "{driver}", "driver", "{carrier}", "name"
                           , "{customer}", "ordFull", "{pickup}", "origin", "{delivery}", "dest")
            txt := StrReplace(txt, ph, IsObject(info) ? info.%field% : "")
    }
    return txt
}

; "^!q" -> "Ctrl  Alt  Q"
CustomLabel(trig) => (SubStr(trig, 1, 2) = "^!") ? "Ctrl  Alt  " StrUpper(SubStr(trig, 3)) : trig

CustomEditor() {
    W := 460, X := 24, TW := W - 2 * X
    st := {mode: "word", edit: ""}      ; edit = trigger being edited ("" = adding a new one)
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +Owner" (IsObject(MNU.gui) ? MNU.gui.Hwnd : ""))
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)
    g.SetFont("s13 w600 c" UI_TEXT, "Segoe UI")
    g.AddText("x" X " y18 w" TW, "Your shortcuts")
    y := 54
    if !CUSTOM.Count {
        g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
        g.AddText("x" X " y" y " w" TW, "None yet. Add one below.")
        y += 26
    }
    for trig, txt in CUSTOM {
        g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
        g.AddText("x" X " y" y " w120 h24 Center +0x200 Background" UI_PANEL, CustomLabel(trig))
        g.SetFont("s9 w400 c" UI_TEXT, "Segoe UI")
        g.AddText("x" (X + 130) " y" (y + 4) " w" (TW - 200) " +0xC", StrReplace(txt, "`n", " ⏎ "))
        g.SetFont("s9 w700 c" UI_DIM, "Segoe UI")
        g.AddText("x" (X + TW - 60) " y" y " w28 h24 Center +0x200 Background" UI_PANEL, "✎").OnEvent("Click", EditFn(trig, txt))
        g.AddText("x" (X + TW - 28) " y" y " w28 h24 Center +0x200 Background" UI_PANEL, "✕").OnEvent("Click", DelFn(trig))
        y += 30
    }
    y += 8
    g.AddText("x" X " y" y " w" TW " h1 Background" UI_PANEL)
    y += 14
    g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
    addHead := g.AddText("x" X " y" y " w200", "ADD ONE")
    y += 22
    g.SetFont("s9 w600", "Segoe UI")
    bWord := g.AddText("x" X " y" y " w" (TW // 2 - 4) " h28 Center +0x200", "Typed word")
    bKey := g.AddText("x" (X + TW // 2 + 4) " y" y " w" (TW // 2 - 4) " h28 Center +0x200", "Ctrl + Alt + key")
    bWord.OnEvent("Click", (*) => SetMode("word"))
    bKey.OnEvent("Click", (*) => SetMode("key"))
    y += 38
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    hint := g.AddText("x" X " y" y " w" TW, "")
    g.SetFont("s12 w400 c" UI_TEXT, "Segoe UI")
    trigEdit := g.AddEdit("x" X " y" (y + 20) " w160 r1 -E0x200 Background" UI_PANEL)
    y += 62
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y" y " w" TW, "Text it types.  Fill-ins: {greeting} {load} {driver} {carrier} {customer} {pickup} {delivery}")
    g.SetFont("s10 w400 c" UI_TEXT, "Segoe UI")
    txtEdit := g.AddEdit("x" X " y" (y + 20) " w" TW " r3 -E0x200 Background" UI_PANEL)
    y += 92
    g.SetFont("s9 w400 c" UI_WARN "", "Segoe UI")
    note := g.AddText("x" X " y" y " w" TW " h18", "")
    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    bw := (TW - 12) // 2
    addBtn := g.AddText("x" X " y" (y + 24) " w" bw " h36 Center +0x200 Background" UI_ACCENT, "Add")
    addBtn.OnEvent("Click", Add)
    g.SetFont("s10 w600 c" UI_DIM, "Segoe UI")
    g.AddText("x" (X + bw + 12) " y" (y + 24) " w" bw " h36 Center +0x200 Background" UI_PANEL, "Close").OnEvent("Click", Done)
    g.OnEvent("Escape", Done)
    H := y + 80
    SetMode("word")
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b, true)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    g.Show("x" (l + (r - l - sw) // 2) " y" (t + (b - t - sh) // 2) " w" W " h" H)
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    trigEdit.Focus()
    return

    SetMode(m) {
        st.mode := m
        for pair in [[bWord, "word"], [bKey, "key"]] {
            on := (pair[2] = m)
            pair[1].Opt(on ? "Background" UI_ACCENT " cFFFFFF" : "Background" UI_PANEL " c" UI_DIM)
            pair[1].Redraw()
        }
        hint.Value := (m = "word") ? "Word you type, then Space or Enter   (e.g.  eta)" : "One letter or number   (e.g.  Q  =  Ctrl+Alt+Q)"
        trigEdit.Value := ""
    }
    EditFn(trig, txt) => (*) => Edit(trig, txt)
    Edit(trig, txt) {                                     ; load one into the add fields; saving replaces it
        isKey := (SubStr(trig, 1, 2) = "^!")
        SetMode(isKey ? "key" : "word")
        st.edit := trig
        trigEdit.Value := isKey ? StrUpper(SubStr(trig, 3)) : trig
        txtEdit.Value := StrReplace(txt, "`n", "`r`n")
        addHead.Value := "EDIT"
        addBtn.Value := "Save"
        Warn("")
        trigEdit.Focus()
    }
    DelFn(trig) => (*) => Del(trig)
    Del(trig) {
        try IniDelete(INI_FILE, "custom", trig)
        CustomLoad()
        Reopen()
    }
    Add(*) {
        key := Trim(trigEdit.Value), txt := RTrim(txtEdit.Value, " `r`n")
        txt := StrReplace(txt, "`r`n", "`n")
        if (st.mode = "key") {
            key := StrLower(key)
            if !RegExMatch(key, "^[a-z0-9]$")
                return Warn("Use one letter or number")
            key := "^!" key
            if (who := KeyInUse(key)) && !(key = st.edit && who = "one of your shortcuts")
                return Warn(KeyText(key) " is already used for: " who)
        } else {
            if !RegExMatch(key, "^[A-Za-z0-9]{2,15}$")
                return Warn("Use 2-15 letters or numbers, no spaces")
            for taken in TAKEN_WORDS
                if (taken = key)
                    return Warn(key " is already a shortcut")
        }
        if (txt = "")
            return Warn("Type the text it should type")
        for have, _ in CUSTOM                            ; words are not case-sensitive (hotstring + INI key): "ETA" = "eta"
            if (have = key && have != st.edit)
                return Warn("That shortcut already exists. Delete it first")
        if (st.edit != "")                               ; editing: drop the old entry (the trigger may have changed)
            try IniDelete(INI_FILE, "custom", st.edit)
        try IniWrite(StrReplace(txt, "`n", "\n"), INI_FILE, "custom", key)
        CustomLoad()
        Reopen()
    }
    Warn(msg) {
        note.Value := msg
    }
    Reopen() {
        g.Destroy()
        CustomEditor()
    }
    Done(*) {
        g.Destroy()
        if IsObject(MNU.gui) {                        ; refresh the shortcut list
            MNU.tab := "short"
            ShowMenu(true)
        }
    }
}

; =====================================================================
;  READING THE OPEN EMAIL
;  If the clipboard isn't a load summary, the script reads the text of
;  the conversation that's open in Front instead (via Windows
;  accessibility, nothing is clicked).
; =====================================================================
LoadText() {
    clip := ""
    try clip := A_Clipboard
    if RegExMatch(clip, "i)Carrier\s*Contact|Ordered\s*By|Primary\s*Contact|Driver\s*Information|Load\s*Details")
        return clip
    screen := ScreenText()
    Log("  clipboard isn't a load summary, read " StrLen(screen) " characters from the open email")
    return screen != "" ? screen : clip
}

; For the smart reply: names of text, links, buttons, list items, images and documents in the
; right part of the Edge window (Front's conversation pane, not the inbox list on the left).
; Attachment chips are buttons/links, so ScreenText never saw them. Returns
; Map("text", all names one per line, "files", [file names], "items", count).
ConvText(maxItems := 2000) {
    static uia := 0
    res := Map("text", "", "files", [], "items", 0)
    seen := Map()
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        hwnd := (IsSet(EDGE_WIN) && EDGE_WIN) ? EDGE_WIN : WinExist("A")
        WinGetPos(&wx, , &ww, , hwnd)
        minX := wx + ww * 0.4                                             ; right ~60% only
        root := 0, orc := 0, arr := 0, count := 0
        conds := []                                                       ; every condition we create, freed in finally
        try {
            ComCall(6, uia, "ptr", hwnd, "ptr*", &root)                   ; ElementFromHandle
            for ctl in [50020, 50005, 50000, 50007, 50030] {              ; Text, Link, Button, ListItem, Document
                typ := Buffer(24, 0), c := 0
                NumPut("ushort", 3, typ, 0), NumPut("int", ctl, typ, 8)
                ComCall(23, uia, "int", 30003, "ptr", typ, "ptr*", &c)    ; ControlType = ctl
                conds.Push(c)
                if (A_Index = 1) {
                    orc := c
                } else {
                    nc := 0
                    ComCall(28, uia, "ptr", orc, "ptr", c, "ptr*", &nc)   ; CreateOrCondition
                    conds.Push(nc)
                    orc := nc
                }
            }
            n := 0
            ComCall(6, root, "int", 4, "ptr", orc, "ptr*", &arr)          ; ONE FindAll
            ComCall(3, arr, "int*", &n)
            Loop n {
                if (count >= maxItems)
                    break
                e := 0
                ComCall(4, arr, "int", A_Index - 1, "ptr*", &e)
                try {
                    off := 0, rc := Buffer(16, 0), b := 0
                    ComCall(43, e, "ptr", rc)                             ; BoundingRectangle first: cheap
                    cx := (NumGet(rc, 0, "int") + NumGet(rc, 8, "int")) / 2
                    if (cx >= minX) {                                     ; left-side items never get their Name read
                        ComCall(38, e, "int*", &off)                      ; IsOffscreen
                        if !off {
                            ComCall(23, e, "ptr*", &b)
                            if b {
                                t := Trim(StrGet(b))
                                DllCall("OleAut32\SysFreeString", "ptr", b)
                                if (t != "" && !seen.Has(t)) {
                                    seen[t] := 1
                                    count += 1
                                    res["text"] .= t "`n"
                                    if RegExMatch(t, "i)([^\\/\r\n]+?\.(?:pdf|jpe?g|png|heic|tiff?))(?![A-Za-z])", &m)
                                        && !RegExMatch(m[1], "i)^\s*image\d+\.(png|jpe?g|gif)$")   ; signature logos
                                        res["files"].Push(Trim(m[1]))
                                }
                            }
                        }
                    }
                }
                ObjRelease(e)
            }
            res["items"] := count
        } finally {
            if arr
                ObjRelease(arr)
            for c in conds
                if c
                    ObjRelease(c)
            if root
                ObjRelease(root)
        }
    }
    return res
}

; All text in Front's open conversation ("Viewer"), one piece per line.
ScreenText(maxItems := 600) {
    static uia := 0
    out := ""
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        hwnd := (IsSet(EDGE_WIN) && EDGE_WIN) ? EDGE_WIN : WinExist("A")
        root := 0, viewer := 0
        ComCall(6, uia, "ptr", hwnd, "ptr*", &root)                       ; ElementFromHandle
        name := Buffer(24, 0), bstr := DllCall("OleAut32\SysAllocString", "str", "Viewer", "ptr")
        NumPut("ushort", 8, name, 0), NumPut("ptr", bstr, name, 8)          ; VT_BSTR "Viewer"
        cond := 0
        ComCall(23, uia, "int", 30005, "ptr", name, "ptr*", &cond)          ; Name = "Viewer"
        ComCall(5, root, "int", 4, "ptr", cond, "ptr*", &viewer)            ; FindFirst
        DllCall("OleAut32\SysFreeString", "ptr", bstr)
        ObjRelease(cond)
        base := viewer ? viewer : root
        typ := Buffer(24, 0)
        NumPut("ushort", 3, typ, 0), NumPut("int", 50020, typ, 8)           ; Text elements
        ComCall(23, uia, "int", 30003, "ptr", typ, "ptr*", &cond)
        arr := 0, n := 0
        ComCall(6, base, "int", 4, "ptr", cond, "ptr*", &arr)               ; FindAll
        ComCall(3, arr, "int*", &n)
        Loop Min(n, maxItems) {
            e := 0, b := 0
            ComCall(4, arr, "int", A_Index - 1, "ptr*", &e)
            try {
                ComCall(23, e, "ptr*", &b)
                if b {
                    t := Trim(StrGet(b))
                    DllCall("OleAut32\SysFreeString", "ptr", b)
                    if (t != "")
                        out .= t "`n"
                }
            }
            ObjRelease(e)
        }
        ObjRelease(arr), ObjRelease(cond)
        if viewer
            ObjRelease(viewer)
        ObjRelease(root)
    }
    return out
}

; =====================================================================
;  REPLY PICKER  (Ctrl+Alt+X): a grid of buttons for every reply and request
;  1-8 or click = pick. Type to filter. Enter = the suggested one. Esc closes.
;  4 = Requests: a small menu opens to the right (1-4 pick inside it, Esc / Left = back).
; =====================================================================
; [id, name, icon, what it runs]   1-4 = "PICK ONE" (4 = the Requests menu), 5-8 = "FOR THE CUSTOMER"
PICKER_BTNS := [["reply", "Received", "✔", PodReply], ["confirm", "Call card", "📇", ConfirmedInfo], ["noanswer", "Unreachable", "📵", Unreachable], ["requests", "Requests ▸", "📨", ""]
              , ["detention", "Detention", "⏱", Detention], ["layover", "Layover", "🌙", Layover], ["forward", "Forward POD", "📤", PodForward], ["lumper", "Lumper", "📦", LumperRequest]]
PICKER_SUBS := [["update", "Update request", UpdateRequest], ["driver", "Driver details", DriverDetails], ["podreq", "POD request", PodRequest], ["eta", "ETA request", EtaRequest]]

ReplyPicker() {
    at := WinExist("A")                               ; the window you were in: the picker opens on its screen
    ; items: 1-8 buttons, 9-12 the Requests items, 13+ your own shortcuts (chips)
    items := []
    for bi, b in PICKER_BTNS {
        kind := b[1] = "requests" ? "menu" : "btn"
        keys := kind = "menu" ? "4 choices" : BINDS_DEF.Has(b[1]) ? KeyStr(b[1]) : "picker only"
        items.Push({id: b[1], kind: kind, num: bi, name: b[2], icon: b[3], keys: keys, fn: b[4], parent: 0, ctls: [], roles: [], bx: 0, by: 0})
    }
    for si, sb in PICKER_SUBS
        items.Push({id: sb[1], kind: "sub", num: si, name: sb[2], icon: "", keys: KeyStr(sb[1]), fn: sb[3], parent: 4, ctls: [], roles: [], bx: 0, by: 0})
    nChip := 0
    for trig, txt in CUSTOM {
        if (nChip >= 12)
            break
        nChip++
        items.Push({id: "c_" RegExReplace(StrReplace(StrReplace(StrReplace(StrReplace(trig, "^", "C"), "!", "A"), "+", "S"), "#", "W"), "\W", "_"), kind: "chip", num: 0
            , name: StrReplace(SubStr(txt, 1, 40), "`n", " ") (StrLen(txt) > 40 ? "…" : ""), icon: "", keys: CustomLabel(trig), fn: CustomRunFn(txt), parent: 0, ctls: [], roles: [], bx: 0, by: 0})
    }
    sug := PickerSuggest(items)                       ; {idx, why} or {idx: 0}; a Requests item lights up button 4
    bucket := A_Hour < 11 ? "am" : A_Hour <= 14 ? "mid" : "pm"
    last := ""
    try last := IniRead(INI_FILE, "picker", "last", "")
    lastSub := false
    for sb in PICKER_SUBS
        if (sb[1] = last)
            lastSub := true
    cnt := []                                         ; how often you picked each one at this time of day
    for i, it in items {
        c := 0
        try c := Integer(IniRead(INI_FILE, "picker", it.id "_" bucket, 0))
        cnt.Push(c)
    }
    W := 520, X := 16, colW := 236, bw := 114, bh := 64, gp := 8, by0 := 58
    colX := [X, X + colW + 16]
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h4 Background" UI_ACCENT)
    g.SetFont("s11 w700 c" UI_ACCENT, "Segoe UI")
    hdr := g.AddText("x" X " y10 w200 h22 +0x200 +0x80", "Pick one")
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" (X + 200) " y10 w" (W - 2 * X - 200 - 26) " h22 Right +0x200 +0x80", sug.idx ? "suggested: " sug.why : "")
    g.SetFont("s11 w700 c" UI_DIM, "Segoe UI")
    xb := g.AddText("x" (W - X - 20) " y10 w22 h22 Center +0x200", "✕")       ; close button
    xb.OnEvent("Click", (*) => (state.closed := true))
    g.SetFont("s8 w700 c" UI_DIM, "Segoe UI")
    g.AddText("x" colX[1] " y38 w" colW, "PICK ONE")
    g.AddText("x" colX[2] " y38 w" colW, "FOR THE CUSTOMER")
    HW := Map()                                       ; control handle -> item index (for hover)
    subMap := Map()                                       ; same for the Requests menu rows
    Loop 8 {
        bn := A_Index
        it := items[bn]
        colN := bn <= 4 ? 1 : 2, colK := Mod(bn - 1, 2), rowN := Mod(bn - 1, 4) // 2
        it.bx := colX[colN] + colK * (bw + gp), it.by := by0 + rowN * (bh + gp)
        star := (it.id = last || (it.kind = "menu" && lastSub)) ? "★" : ""
        AddPart(bn, "num", "s8 w700", " " bn, it.bx, it.by, 24, 26)
        AddPart(bn, "icon", "s13 w400", it.icon, it.bx + 24, it.by, bw - 48, 26, "Segoe UI Emoji")
        AddPart(bn, "star", "s9 w700", star, it.bx + bw - 24, it.by, 24, 26)
        AddPart(bn, "name", "s10 w600", it.name, it.bx, it.by + 26, bw, 20)
        AddPart(bn, "keys", "s8 w400", it.keys, it.bx, it.by + 46, bw, 18)
    }
    bd := []                                          ; the accent frame around the suggested button
    Loop 4
        bd.Push(g.AddText("x0 y0 w2 h2 Hidden Background" UI_ACCENT))
    y := by0 + 2 * bh + gp
    if (items.Length > 12) {                          ; YOURS: your own shortcuts as chips
        g.SetFont("s8 w700 c" UI_DIM, "Segoe UI")
        g.AddText("x" X " y" (y + 10) " w200", "YOURS")
        cx := X, cy := y + 28
        Loop items.Length - 12 {
            ci := 12 + A_Index
            it := items[ci]
            g.SetFont("s9 w400 c" UI_TEXT, "Segoe UI")
            ctxt := (it.id = last ? "★ " : "") it.name
            cw := Min(W - 2 * X, 22 + StrLen(ctxt) * 7)
            if (cx > X && cx + cw > W - X)
                cx := X, cy += 30
            ctl := g.AddText("x" cx " y" cy " w" cw " h24 Center +0x200 +0x80 Background" UI_PANEL, ctxt)
            ctl.OnEvent("Click", ClickFn(ci))
            HW[ctl.Hwnd] := ci
            it.ctls.Push(ctl), it.roles.Push("name")
            cx += cw + 6
        }
        y := cy + 24
    }
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y" (y + 12) " w" (W - 2 * X) " Center", "type to filter  ·  1-8 picks  ·  Enter = suggested  ·  Esc closes")
    H := y + 36
    PickerArea(at, &al, &at2, &ar, &ab)
    state := {cur: sug.idx, pick: 0, filter: "", closed: false, sub: "", subSel: 0, subOff: false, lastC: -1, away: 0, byMouse: false, ml: al, mr: ar, mt: at2, mb: ab}
    PaintAll()
    Rounded(g.Hwnd)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    g.Show("NA x" (al + (ar - al - sw) // 2) " y" (at2 + (ab - at2 - sh) // 2) " w" W " h" H)
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    KeyWait("Ctrl", "T1"), KeyWait("Alt", "T1")
    Loop {
        ih := InputHook("L1 T15", "{Esc}{Enter}{Up}{Down}{Left}{Right}{Backspace}")
        ih.Start()
        while ih.InProgress && state.pick = 0 && !state.closed {
            Sleep(20)
            HoverTick()
        }
        ih.Stop()
        if (state.pick || state.closed)
            break
        if (ih.EndReason = "Timeout")
            break
        k := ih.EndKey
        if (k = "Up" || k = "Down") {
            Nav(k = "Down" ? 1 : -1)
            continue
        }
        if (k = "Left") {                                ; back out of the Requests menu
            if IsObject(state.sub) {
                CloseSub()
                state.subOff := true
            }
            continue
        }
        if (k = "Right") {
            if (!IsObject(state.sub) && Owner(state.cur) = 4)
                OpenSub(true)
            continue
        }
        if (k = "Enter") {
            if (IsObject(state.sub) && state.subSel) {
                state.pick := 8 + state.subSel
                break
            }
            if !state.cur
                break
            if (items[state.cur].kind = "menu") {
                OpenSub(true)
                continue
            }
            state.pick := state.cur
            break
        }
        if (k = "Esc") {
            if (IsObject(state.sub) || state.filter = "")   ; Esc closes everything (Requests menu included)
                break
            state.filter := ""                           ; next Esc only clears the filter
            Refilter()
            continue
        }
        if (k = "Backspace") {
            state.filter := SubStr(state.filter, 1, -1)
            Refilter()
            continue
        }
        ch := ih.Input
        if RegExMatch(ch, "^\d$") {                      ; fixed numbers: always the same button, filter or not
            n := Integer(ch)
            if IsObject(state.sub) {                     ; inside Requests: 1-4 pick an item
                if (n >= 1 && n <= 4) {
                    state.pick := 8 + n
                    break
                }
                continue
            }
            if (n = 4) {
                if (Owner(state.cur) != 4)
                    state.cur := 4
                OpenSub(true)
                continue
            }
            if (n >= 1 && n <= 8) {
                state.pick := n
                break
            }
            continue
        }
        if (ch != "" && Ord(ch) >= 32 && StrLen(state.filter) < 20) {
            state.filter .= ch
            Refilter()
        }
    }
    CloseSub()
    try g.Destroy()
    if state.pick {
        try Stat("picker")
        try {
            id := items[state.pick].id
            n := Integer(IniRead(INI_FILE, "picker", id "_" bucket, 0))
            IniWrite(n + 1, INI_FILE, "picker", id "_" bucket)
            IniWrite(id, INI_FILE, "picker", "last")
        }
        Guarded(items[state.pick].fn)
    }
    return

    KeyStr(id) => StrReplace(KeyText(BINDS.Has(id) ? BINDS[id] : BINDS_DEF[id][1]), "  ", "+")
    ClickFn(i) => (*) => ClickItem(i)
    SubClickFn(i) => (*) => (state.pick := i)
    Owner(i) => (i && items[i].parent) ? items[i].parent : i            ; a Requests item belongs to button 4
    RoleColor(role, dim := false) => dim ? UI_BAR : role = "num" ? UI_ACCENT : role = "star" ? UI_GOLD : role = "keys" ? UI_DIM : UI_TEXT

    ; one piece of a button (all pieces share the button colour, so it looks like one block)
    AddPart(idx, role, font, txt, x, y, w, h, face := "Segoe UI") {
        local ctl
        g.SetFont(font " c" RoleColor(role), face)
        ctl := g.AddText("x" x " y" y " w" w " h" h " " (role = "num" ? "" : "Center ") "+0x200 +0x80 Background" UI_PANEL, txt)
        ctl.OnEvent("Click", ClickFn(idx))
        HW[ctl.Hwnd] := idx
        items[idx].ctls.Push(ctl), items[idx].roles.Push(role)
    }

    ClickItem(i) {
        if (items[i].kind = "menu") {
            if (Owner(state.cur) != 4)
                state.cur := i
            OpenSub(true)
            PaintAll()
        } else
            state.pick := i
    }

    ; does button/chip i fit the typed filter? (button 4 also fits when one of its items does)
    Matches(i) {
        local it, s
        if (state.filter = "")
            return true
        it := items[i]
        if InStr(it.name, state.filter)
            return true
        if (it.kind = "menu")
            for s in [9, 10, 11, 12]
                if InStr(items[s].name, state.filter)
                    return true
        return false
    }

    ; the item Enter picks: no filter = the suggestion, else the best visible match (your habits break ties)
    BestMatch() {
        local best, i, it
        if (state.filter = "")
            return sug.idx
        best := 0
        for i, it in items {
            if !InStr(it.name, state.filter)
                continue
            if (!best || cnt[i] > cnt[best])
                best := i
        }
        return best
    }

    Refilter() {
        state.cur := BestMatch()
        hdr.Text := state.filter = "" ? "Pick one" : "Filter: " state.filter
        if (IsObject(state.sub) && state.cur && items[state.cur].kind = "sub")
            state.subSel := items[state.cur].num
        PaintAll()
    }

    ; colours: highlighted button, dimmed non-matches, the frame round the suggestion
    PaintAll() {
        local i, it, k, ctl, bg, dim, sb, x, y, b
        for i, it in items {
            if (it.kind = "sub")
                continue
            bg := (state.cur && Owner(state.cur) = i) ? UI_HOVER : UI_PANEL
            dim := !Matches(i)
            for k, ctl in it.ctls {
                ctl.Opt("Background" bg " c" RoleColor(it.roles[k], dim))
                ctl.Redraw()
            }
        }
        sb := (sug.idx && state.filter = "") ? Owner(sug.idx) : 0
        if sb {
            x := items[sb].bx, y := items[sb].by
            bd[1].Move(x - 2, y - 2, bw + 4, 2)
            bd[2].Move(x - 2, y + bh, bw + 4, 2)
            bd[3].Move(x - 2, y - 2, 2, bh + 4)
            bd[4].Move(x + bw, y - 2, 2, bh + 4)
            for b in bd
                b.Visible := true
        } else
            for b in bd
                b.Visible := false
        PaintSub()
    }

    PaintSub() {
        local s, it, k, ctl, bg, dim
        if !IsObject(state.sub)
            return
        for s in [9, 10, 11, 12] {
            it := items[s]
            bg := state.subSel = it.num ? UI_HOVER : UI_PANEL
            dim := state.filter != "" && !InStr(it.name, state.filter)
            for k, ctl in it.ctls {
                ctl.Opt("Background" bg " c" RoleColor(it.roles[k], dim))
                ctl.Redraw()
            }
        }
    }

    ; Requests menu: opens to the right of the picker (left if there is no room)
    OpenSub(kb) {
        local SW, rh, SHt, sg, s, it, y, nc, na, kc, ctl, role, gx, gy, gw, gh, dpi, sx, sy, cy, ssw, ssh
        if IsObject(state.sub)
            return
        SW := 250, rh := 30, SHt := 32 + 4 * rh + 24
        sg := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 +Owner" g.Hwnd)
        sg.BackColor := UI_BG
        sg.MarginX := 0, sg.MarginY := 0
        sg.AddText("x0 y0 w" SW " h4 Background" UI_ACCENT)
        sg.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
        sg.AddText("x10 y10 w" (SW - 44), "REQUESTS")
        sg.SetFont("s11 w700 c" UI_DIM, "Segoe UI")
        sg.AddText("x" (SW - 30) " y6 w22 h22 Center +0x200", "✕").OnEvent("Click", (*) => (state.closed := true))   ; close button
        for s in [9, 10, 11, 12] {
            it := items[s]
            it.ctls := [], it.roles := []
            y := 32 + (it.num - 1) * rh
            sg.SetFont("s10 w700 c" UI_ACCENT, "Segoe UI")
            nc := sg.AddText("x10 y" y " w26 h" (rh - 4) " Center +0x200 Background" UI_PANEL, it.num)
            sg.SetFont("s10 w400 c" UI_TEXT, "Segoe UI")
            na := sg.AddText("x36 y" y " w" (SW - 146) " h" (rh - 4) " +0x200 +0x80 Background" UI_PANEL, (it.id = last ? "★ " : "  ") it.name)
            sg.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
            kc := sg.AddText("x" (SW - 110) " y" y " w100 h" (rh - 4) " Right +0x200 +0x80 Background" UI_PANEL, it.keys "  ")
            for ctl, role in Map(nc, "num", na, "name", kc, "keys") {
                ctl.OnEvent("Click", SubClickFn(s))
                subMap[ctl.Hwnd] := s
                it.ctls.Push(ctl), it.roles.Push(role)
            }
        }
        sg.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
        sg.AddText("x10 y" (32 + 4 * rh + 4) " w" (SW - 20) " Center", "1-4 picks  ·  ← back  ·  Esc closes")
        WinGetPos(&gx, &gy, &gw, &gh, "ahk_id " g.Hwnd)   ; screen pixels
        dpi := A_ScreenDPI / 96
        ssw := Round(SW * dpi), ssh := Round(SHt * dpi)
        sx := gx + Round((items[4].bx + bw) * dpi)         ; left edge = right edge of button 4 (overlaps the customer column)
        sy := gy + Round(items[4].by * dpi)                ; top = top of button 4
        if (sx + ssw > state.mr)                           ; no room on the right: flip to the left of button 4
            sx := gx + Round(items[4].bx * dpi) - ssw
        sx := Max(state.ml, Min(sx, state.mr - ssw))
        sy := Max(state.mt, Min(sy, state.mb - ssh))
        Rounded(sg.Hwnd)
        sg.Show("NA x" sx " y" sy " w" SW " h" SHt)
        GlassPopup(sg)
        state.sub := sg
        state.byMouse := !kb, state.away := 0
        state.subSel := kb ? ((state.cur && items[state.cur].kind = "sub") ? items[state.cur].num : 1) : 0
        PaintSub()
    }

    CloseSub() {
        if IsObject(state.sub) {
            try state.sub.Destroy()
            state.sub := ""
            state.subSel := 0
            subMap.Clear()
        }
    }

    ; Up/Down: through the Requests items if that menu is open, else through the buttons and chips
    Nav(d) {
        local nav, i, it, pos, p
        if IsObject(state.sub) {
            state.subSel := state.subSel = 0 ? (d > 0 ? 1 : 4) : Mod(state.subSel - 1 + d + 4, 4) + 1
            PaintSub()
            return
        }
        nav := []
        for i, it in items
            if (it.kind != "sub" && Matches(i))
                nav.Push(i)
        if !nav.Length
            return
        pos := 0
        for p, i in nav
            if (i = Owner(state.cur))
                pos := p
        pos := pos = 0 ? (d > 0 ? 1 : nav.Length) : Mod(pos - 1 + d + nav.Length, nav.Length) + 1
        state.cur := nav[pos]
        PaintAll()
    }

    ; mouse: hover highlights; hovering button 4 opens Requests (right next to it); it closes when the mouse stays away ~400 ms
    HoverTick() {
        local mw, mc, i
        mw := 0, mc := 0
        try MouseGetPos(, , &mw, &mc, 2)
        if (IsObject(state.sub) && state.byMouse) {      ; Requests stays open while the mouse is on button 4 or on it
            if (mw = state.sub.Hwnd || (HW.Has(mc) && items[HW[mc]].kind = "menu"))
                state.away := 0
            else if !state.away
                state.away := A_TickCount
            else if (A_TickCount - state.away > 400 || GetKeyState("LButton")) {   ; away ~400 ms, or a click elsewhere
                state.away := 0
                state.subOff := false
                CloseSub()
                state.lastC := -1                                  ; re-light the button under the mouse
            }
        }
        if (mc = state.lastC)
            return
        state.lastC := mc
        if HW.Has(mc) {
            i := HW[mc]
            if (IsObject(state.sub) && items[i].kind != "menu")
                return                                   ; the menu overlaps the customer column: crossing it doesn't close it
            if (Owner(state.cur) != i) {
                state.cur := i
                PaintAll()
            }
            if (items[i].kind = "menu") {
                if (!IsObject(state.sub) && !state.subOff)
                    OpenSub(false)
            } else
                state.subOff := false
        } else if subMap.Has(mc) {
            state.subSel := items[subMap[mc]].num
            PaintSub()
        }
    }
}

; Work area of the screen the window is on; no window (or it is minimised) = the screen the mouse is on.
PickerArea(hwnd, &l, &t, &r, &b) {
    cx := "", cy := ""
    if hwnd {
        try {
            if (WinGetMinMax("ahk_id " hwnd) != -1) {
                WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
                cx := wx + ww // 2, cy := wy + wh // 2
            }
        }
    }
    n := cx = "" ? 0 : PickerMonitor(cx, cy)
    if !n
        n := PickerMonitor(CursorX(), CursorY())
    if !n
        n := MonitorGetPrimary()
    MonitorGetWorkArea(n, &l, &t, &r, &b)
}

PickerMonitor(x, y) {
    Loop MonitorGetCount() {
        MonitorGet(A_Index, &ml, &mt, &mr, &mb)
        if (x >= ml && x < mr && y >= mt && y < mb)
            return A_Index
    }
    return 0
}

; Looks at the open email (UIA, nothing is clicked, bounded read) and guesses which item
; fits. Returns {idx: item index or 0, why: short reason}. Any failure = no suggestion.
PickerSuggest(items) {
    txt := ""
    try txt := ScreenText(250)
    if (txt = "")
        return {idx: 0, why: ""}
    podWhy := PodEvidence(txt)
    rules := [["i)\blumper\b", "lumper", "lumper mentioned"]
            , podWhy != "" ? ["i)[\s\S]", "reply", podWhy] : ["i)(*FAIL)", "reply", ""]
            , ["i)\bdetention\b|\bwaiting\b|wait\s+time", "detention", "detention / waiting"]
            , ["i)\bETA\b|where\s+is|\bstatus\b", "eta", "asking for ETA / status"]
            , ["i)\bupdate\b", "update", "update mentioned"]]
    score := Map()
    why := Map()
    for r in rules
        if RegExMatch(txt, r[1], &m) {
            score[r[2]] := (score.Has(r[2]) ? score[r[2]] : 0) + 1
            why[r[2]] := r[3]
        }
    best := 0, bestScore := 0
    for r in rules                                   ; rule order breaks ties
        for i, it in items
            if (it.id = r[2] && score.Has(r[2]) && score[r[2]] > bestScore)
                best := i, bestScore := score[r[2]]
    return best ? {idx: best, why: why[items[best].id]} : {idx: 0, why: ""}
}

CustomRunFn(txt) => () => CustomType(txt)

; =====================================================================
;  QUICK TOUR  (first start, or Menu > Settings > Show the tour)
; =====================================================================
; Built when shown, so it lists your own keys and settings (not the defaults).
TourPages() {
    k := (id) => StrReplace(KeyText(BINDS.Has(id) ? BINDS[id] : BINDS_DEF[id][1]), "  ", "+")
    b := CFG.Has("browser") ? CFG["browser"] : "Edge"
    where := b = "Both" ? "Edge or Chrome" : b
    secs := CFG.Has("snooze") ? CFG["snooze"] : "1.2"
    return [["Welcome to Haulkey", "Haulkey drafts routine Front emails for you. It types the email; you check it and press Send.`n`n"
                . "It only works while Front is the active window in " where ". Click inside the email first, then press the key.`n`n(Change the browser in Menu > Settings.)"]
          , ["Copy the load summary first", "Keys marked 📋 in the menu need the load summary. Select it in our system, press Ctrl+C, then press the key.`n`n"
                . "Without a copied summary, Haulkey reads the open email instead, which can miss details."]
          , ["Nothing is sent without you", k("forward") "   fills in the customer emails. You press Send.`n`n"
                . k("sendsnooze") "   shows who the email goes to first. Enter sends, Esc cancels. Then pick a snooze time (it goes after " secs " s).`n`n"
                . k("snooze") "   snoozes without sending anything."]
          , ["If something goes wrong", k("stop") "   stops whatever is running`n" k("off") "   turns Haulkey off`n`n"
                . "Text lands in the wrong place? Menu > Settings > Speed > Slow.`n`n"
                . "Can't remember a key? " k("picker") " lists every reply, and " k("menu") " opens the menu."]]
}

; ---- the tour: a dim layer over the open menu, a spotlight, an arrow and a text bubble ----
; Helper windows are owned by the menu window (they follow it and die with it). Everything is
; in real screen pixels; k = A_ScreenDPI / 96 turns the menu's layout units into pixels.
TOUR := {on: false, i: 0, steps: [], mh: 0, rect: "", tab0: "", dim: "", blk: "", ring: "", arrow: "", bub: "", mock: "", hk: false, work: false}

ShowTour(page := 1) => TourStart()        ; the old entry points (first start, Settings) land here

TourStart() {
    if TOUR.on
        TourEnd(false)
    work := (CFG["workmode"] = "On")
    if !IsObject(MNU.gui) {                              ; the tour needs the menu: open it on Home
        if !work
            MNU.tab := "home"
        ShowMenu()
    }
    if !IsObject(MNU.gui)
        return
    try WinActivate("ahk_id " MNU.gui.Hwnd)
    pages := TourPages()                                 ; the old texts, with the user's own keys
    steps := [{id: "welcome", title: "Welcome to Haulkey"
        , text: "Hi, I'm Haulkey! Let's take a quick lap around the menu. It takes about a minute.`n`n" pages[1][2]}]
    if !work {
        if MNU.tileRects.Length
            steps.Push({id: "tiles", title: "Your trackers live here"
                , text: "Every card is a tracker: PODs, replies, detention and more. They fill up by themselves while you work. Look at you go."})
        if IsObject(MNU.tourMore)
            steps.Push({id: "more", title: "The ••• button"
                , text: "Click ••• on any tile (or right-click it) to pick the chart type, what it shows, the range, the colours and the size. Make it yours."})
        if IsObject(MNU.tourTpl)
            steps.Push({id: "tpl", title: "Templates"
                , text: "Can't be bothered to arrange tiles? Pick a ready-made layout. 'My layout' brings yours back whenever you want."})
        if !MNU.max
            steps.Push({id: "grip", title: "Stretch me"
                , text: "Grab this ◢ corner and drag to make the menu as big (or as small) as you like. I remember the size."})
    }
    steps.Push({id: "keys", title: "Your main hotkeys"
        , text: "Here's your list. After the tour, click a key to change it.`n`n" pages[3][2]})
    steps.Push({id: "tray", title: "I live here"
        , text: "Close the menu and I keep working down here in the tray. Right-click me for the options (double-click opens the menu)."})
    steps.Push({id: "copy", title: "What to copy"
        , text: "This is what Haulkey reads. Copy all of it and the 📋 keys do the rest.`n`nDrag from the load number down to Booked Equipment, then Ctrl+C."})
    steps.Push({id: "done", title: "That's it!"
        , text: "You're all set. Keys marked 📋 need the load summary copied first (Ctrl+C), then press the key.`n`n" pages[4][2]})
    TOUR.steps := steps
    if !TOUR.hk {                                        ; Esc / Enter / arrows, only while the tour is up
        TOUR.hk := true
        HotIf(TourKeysOn)
        for key in ["Esc", "Enter", "NumpadEnter", "Right", "Left"]
            try Hotkey(key, TourKey.Bind(key), "On")
        HotIf()
    }
    TOUR.on := true, TOUR.work := work, TOUR.mh := 0, TOUR.i := 1, TOUR.tab0 := MNU.tab
    TourMake()
    TourGo(1)
    SetTimer(TourTick, 100)
}

TourKeysOn(*) {
    if !TOUR.on || !IsObject(MNU.gui) || HkOpen()          ; a Haulkey menu is open: its keys win
        return false
    return WinActive("ahk_id " MNU.gui.Hwnd) || (IsObject(TOUR.bub) && WinActive("ahk_id " TOUR.bub.Hwnd))
}

TourKey(key, *) {
    if !TOUR.on
        return
    if (key = "Esc")
        TourEnd(true)
    else if (key = "Left") {
        if (TOUR.i > 1)
            TourGo(TOUR.i - 1)
    } else
        TourGo(TOUR.i + 1)
}

TourEnd(mark := true) {
    TOUR.on := false
    SetTimer(TourTick, 0)
    for w in [TOUR.dim, TOUR.blk, TOUR.ring, TOUR.arrow, TOUR.bub, TOUR.mock]
        if IsObject(w)
            try w.Destroy()
    TOUR.dim := "", TOUR.blk := "", TOUR.ring := "", TOUR.arrow := "", TOUR.bub := "", TOUR.mock := ""
    if IsObject(MNU.gui) && TOUR.tab0 != "" && MNU.tab != TOUR.tab0       ; back to the tab the tour started from
        try MenuShowTab(TOUR.tab0)
    if mark
        try IniWrite(1, INI_FILE, "runtime", "toured")
}

; The menu moved or was resized: follow it. The menu closed: the tour closes too.
TourTick() {
    if !TOUR.on {
        SetTimer(TourTick, 0)
        return
    }
    if !IsObject(MNU.gui) || !WinExist("ahk_id " MNU.gui.Hwnd)
        return TourEnd(true)
    DetectHiddenWindows(true)
    try {
        hw := MNU.gui.Hwnd
        WinGetPos(&x, &y, &w, &h, "ahk_id " hw)
        if (hw != TOUR.mh || x "," y "," w "," h != TOUR.rect)
            TourLayout(false)
        else if GLW.Has(hw)                              ; the glass picture is topmost too: stay above it
            TourRaise()
    }
}

; (Re)creates the helper windows (first time, or when the menu window was rebuilt).
TourMake() {
    for w in [TOUR.dim, TOUR.blk, TOUR.ring, TOUR.arrow, TOUR.bub, TOUR.mock]
        if IsObject(w)
            try w.Destroy()
    TOUR.bub := "", TOUR.mock := ""
    mh := MNU.gui.Hwnd
    TOUR.mh := mh
    TOUR.dim := TourWin(mh, "000000")
    WinSetTransparent(150, "ahk_id " TOUR.dim.Hwnd)      ; the dimming (no blur)
    TOUR.blk := TourWin(mh, "000000")
    WinSetTransparent(1, "ahk_id " TOUR.blk.Hwnd)        ; invisible, but eats clicks over the spotlight
    TOUR.ring := TourWin(mh, UI_ACCENT)
    TOUR.arrow := TourWin(mh, UI_ACCENT)
    for w in [TOUR.blk, TOUR.ring, TOUR.arrow]
        TourShow(w, false)
}

TourWin(owner, col) {
    w := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 +Owner" owner)   ; E0x08000000: never takes focus
    w.BackColor := col
    w.Show("NA x0 y0 w1 h1")
    return w
}

TourShow(w, on) {
    if IsObject(w)
        try DllCall("ShowWindow", "Ptr", w.Hwnd, "Int", on ? 8 : 0)           ; 8 = show without activating
}

TourRaise() {                                            ; z-order: dim, click blocker, ring, arrow, bubble
    for w in [TOUR.dim, TOUR.blk, TOUR.ring, TOUR.arrow, TOUR.mock, TOUR.bub]
        if IsObject(w)
            try DllCall("SetWindowPos", "Ptr", w.Hwnd, "Ptr", -1, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x13)
}

TourGo(n) {
    if !TOUR.on
        return
    if (n < 1 || n > TOUR.steps.Length)
        return TourEnd(true)
    TOUR.i := n
    if IsObject(MNU.gui) {
        try {
            if (TOUR.steps[n].id = "keys")
                MenuShowTab("short")                     ; the Shortcuts tab
            else if !TOUR.work && MNU.tab != "home"
                MenuShowTab("home")
        }
        try MenuScroll(0, true)                          ; back to the top so the tiles are in view
    }
    try
        TourLayout(true)
    catch as err {                                       ; a bad step closes the tour quietly
        Log("tour error: " err.Message " (line " err.Line ")")
        TourEnd(false)                                    ; not marked as seen: it tries again next start
    }
}

TourNext(d) => (*) => SetTimer(() => TourGo(TOUR.i + d), -1)
TourClose(*) => SetTimer(() => TourEnd(true), -1)

; Everything on screen for the current step. newBubble false = only reposition (the menu moved).
TourRgn(hwnd, rgn) {                                     ; the window owns the region when this works; otherwise free it
    if !rgn
        return false
    if DllCall("SetWindowRgn", "Ptr", hwnd, "Ptr", rgn, "Int", 1)
        return true
    DllCall("DeleteObject", "Ptr", rgn)
    return false
}

TourLayout(newBubble := true) {
    old := A_DetectHiddenWindows
    DetectHiddenWindows(true)                            ; the helper windows are often hidden
    try
        TourLayoutBody(newBubble)
    finally
        DetectHiddenWindows(old)                         ; (the first-start call runs in the startup thread: put it back)
}

TourLayoutBody(newBubble) {
    if !TOUR.on
        return
    if !IsObject(MNU.gui)
        return TourEnd(true)
    k := A_ScreenDPI / 96
    if (MNU.gui.Hwnd != TOUR.mh) {                       ; menu rebuilt: its helper windows went with it
        TourMake()
        newBubble := true
    }
    mh := MNU.gui.Hwnd
    WinGetPos(&mx, &my, &mw, &mhh, "ahk_id " mh)
    TOUR.rect := mx "," my "," mw "," mhh
    M := [mx, my, mx + mw, my + mhh]
    step := TOUR.steps[TOUR.i]
    sp := ""
    try sp := TourTarget(step.id, k, M)

    ; the dim layer: the menu's shape minus the spotlight hole
    WinMove(mx, my, mw, mhh, "ahk_id " TOUR.dim.Hwnd)
    rad := Round(16 * k), hr := Round(20 * k)
    rgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", mw + 1, "Int", mhh + 1, "Int", rad, "Int", rad, "Ptr")
    if IsObject(sp) {
        hole := DllCall("CreateRoundRectRgn", "Int", sp[1] - mx, "Int", sp[2] - my, "Int", sp[3] - mx + 1, "Int", sp[4] - my + 1, "Int", hr, "Int", hr, "Ptr")
        DllCall("CombineRgn", "Ptr", rgn, "Ptr", rgn, "Ptr", hole, "Int", 4)      ; 4 = RGN_DIFF
        DllCall("DeleteObject", "Ptr", hole)
    }
    TourRgn(TOUR.dim.Hwnd, rgn)
    TourShow(TOUR.dim, true)

    ; the spotlight outline + the click blocker over the hole
    if IsObject(sp) {
        t3 := Round(3 * k)
        rw := sp[3] - sp[1] + 2 * t3, rh := sp[4] - sp[2] + 2 * t3
        WinMove(sp[1] - t3, sp[2] - t3, rw, rh, "ahk_id " TOUR.ring.Hwnd)
        outer := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", rw + 1, "Int", rh + 1, "Int", hr + 2 * t3, "Int", hr + 2 * t3, "Ptr")
        inner := DllCall("CreateRoundRectRgn", "Int", t3, "Int", t3, "Int", rw - t3 + 1, "Int", rh - t3 + 1, "Int", hr, "Int", hr, "Ptr")
        DllCall("CombineRgn", "Ptr", outer, "Ptr", outer, "Ptr", inner, "Int", 4)
        DllCall("DeleteObject", "Ptr", inner)
        TourRgn(TOUR.ring.Hwnd, outer)
        WinMove(sp[1], sp[2], sp[3] - sp[1], sp[4] - sp[2], "ahk_id " TOUR.blk.Hwnd)
        TourShow(TOUR.ring, true), TourShow(TOUR.blk, true)
    } else
        TourShow(TOUR.ring, false), TourShow(TOUR.blk, false)

    ; the bubble
    if newBubble || !IsObject(TOUR.bub) {
        if IsObject(TOUR.bub)
            try TOUR.bub.Destroy()
        TOUR.bub := TourBubble(step)
    }
    WinGetPos(, , &bw, &bh, "ahk_id " TOUR.bub.Hwnd)
    TourScreen(mh, &sl, &st, &sr, &sb)
    B := [sl, st, sr, sb], T := "", skew := 0, force := "", mk := "", mode := ""
    if (step.id = "copy") {                              ; the drawn load panel, with the bubble under it
        if newBubble || !IsObject(TOUR.mock) {
            if IsObject(TOUR.mock)
                try TOUR.mock.Destroy()
            ms := Min(1, ((sb - st) - bh - Round(80 * k)) / (618 * k), ((sr - sl) - Round(40 * k)) / (970 * k))
            TOUR.mock := TourMock(mh, k, Max(0.6, ms))
        }
        WinGetPos(, , &cw, &ch, "ahk_id " TOUR.mock.Hwnd)
        cx0 := Max(sl + Round(10 * k), Min(sr - cw - Round(10 * k), mx + (mw - cw) // 2))
        cy0 := Max(st + Round(10 * k), st + ((sb - st) - (ch + bh + Round(30 * k))) // 2)
        mode := "d"                                      ; bubble under the picture
        if (ch + bh + Round(40 * k) > sb - st) {         ; no room to stack: beside it, then (last resort) over its top
            cy0 := st + Max(Round(10 * k), ((sb - st) - ch) // 2)
            if (cw + bw + Round(60 * k) <= sr - sl)
                mode := "r", cx0 := sl + Round(10 * k)   ; picture at the left, bubble to its right
            else
                mode := "o"                              ; overlap: the bubble covers the header, never the copy range's bottom
        }
        WinMove(cx0, cy0, , , "ahk_id " TOUR.mock.Hwnd)
        TourShow(TOUR.mock, true)
        mk := [cx0, cy0, cx0 + cw, cy0 + ch]
    } else if IsObject(TOUR.mock) {                      ; moved on to another step: the picture goes
        try TOUR.mock.Destroy()
        TOUR.mock := ""
    }
    if (mode = "o")                                      ; (pl is set below)
        T := ""
    else if IsObject(mk)
        T := mk, force := mode
    else if (step.id = "tray") {                              ; bottom-right of the main screen, pointing down-right
        MonitorGetWorkArea(MonitorGetPrimary(), &wl, &wt, &wr, &wb)
        MonitorGet(MonitorGetPrimary(), &pl, &pt, &pr, &pb)
        tx := pr - Round(110 * k), ty := (wb < pb) ? wb - Round(4 * k) : pb - Round(52 * k)
        T := [tx, ty, tx, ty], B := [wl, wt, wr, wb], skew := Round(40 * k), force := "u"
    } else if IsObject(sp)
        T := sp
    if (mode = "o")
        pl := {x: Max(sl, Min(sr - bw, mk[1] + (mk[3] - mk[1] - bw) // 2)), y: Max(st, Min(sb - bh, mk[2] + Round(10 * k))), arrow: ""}
    else if IsObject(T)
        pl := TourPlace(T, bw, bh, B, k, skew, force)
    else                                               ; no target: centred on the menu
        pl := {x: Max(sl, Min(sr - bw, mx + (mw - bw) // 2)), y: Max(st, Min(sb - bh, my + (mhh - bh) // 2)), arrow: ""}
    WinMove(pl.x, pl.y, , , "ahk_id " TOUR.bub.Hwnd)
    brg := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", bw + 1, "Int", bh + 1, "Int", Round(16 * k), "Int", Round(16 * k), "Ptr")
    TourRgn(TOUR.bub.Hwnd, brg)
    TourShow(TOUR.bub, true)

    ; the arrow: a triangle window
    if IsObject(pl.arrow) {
        a := pl.arrow
        ax := Min(a[1], a[3], a[5]), ay := Min(a[2], a[4], a[6])
        aw := Max(a[1], a[3], a[5]) - ax + 1, ah := Max(a[2], a[4], a[6]) - ay + 1
        WinMove(ax, ay, aw, ah, "ahk_id " TOUR.arrow.Hwnd)
        pts := Buffer(24, 0)
        Loop 3 {
            NumPut("Int", a[A_Index * 2 - 1] - ax, pts, (A_Index - 1) * 8)
            NumPut("Int", a[A_Index * 2] - ay, pts, (A_Index - 1) * 8 + 4)
        }
        TourRgn(TOUR.arrow.Hwnd, DllCall("CreatePolygonRgn", "Ptr", pts, "Int", 3, "Int", 1, "Ptr"))
        TourShow(TOUR.arrow, true)
    } else
        TourShow(TOUR.arrow, false)
    TourRaise()
}

; Builds the bubble window (hidden, auto-sized); the caller places it.
TourBubble(step) {
    BW := 380, n := TOUR.steps.Length, last := (TOUR.i = n)
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 +Owner" TOUR.mh)
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" BW " h5 Background" UI_ACCENT)
    g.SetFont("s8 w700 c" UI_DIM, "Segoe UI")
    g.AddText("x20 y16 w200", "STEP " TOUR.i " OF " n)
    g.SetFont("s11 w400 c" UI_DIM, "Segoe UI Symbol")
    g.AddText("x" (BW - 44) " y8 w34 h28 Center +0x200 +0x100 Background" UI_BG, "✕").OnEvent("Click", TourClose)
    g.SetFont("s14 w700 c" UI_TEXT, "Segoe UI")
    g.AddText("x20 y38 w" (BW - 40), step.title)
    g.SetFont("s10 w400 c" UI_TEXT, "Segoe UI")
    g.AddText("x20 y+8 w" (BW - 40), step.text)
    g.SetFont("s10 w600 c" UI_DIM, "Segoe UI")
    g.AddText("x20 y+16 w110 h34 Center +0x200 +0x100 Background" UI_PANEL, TOUR.i = 1 ? "Skip" : "Back").OnEvent("Click", TOUR.i = 1 ? TourClose : TourNext(-1))
    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    g.AddText("x+12 yp w" (BW - 40 - 122) " h34 Center +0x200 +0x100 Background" UI_ACCENT, last ? "Done" : "Next   →").OnEvent("Click", last ? TourClose : TourNext(1))
    g.AddText("x0 y+16 w1 h1")                           ; bottom space
    g.Show("Hide AutoSize")
    return g
}

; ---- the "what to copy" picture: a Front-like load panel drawn from plain controls (placeholders only) ----
; Units are 970 x 618 at scale 1; k = DPI factor, s = fit-to-screen factor. Light colours on purpose (any theme).
TOUR_MOCK_YS := 1                                        ; vertical stretch of the picture (set by TourMock)
TourMockTxt(g, k, s, x, y, w, h, txt, sz, wt, col, bg, opt := "") {
    fs := Max(6, Round(sz * s))
    g.SetFont("s" fs " w" wt " c" col, "Segoe UI")
    lines := 1
    if (txt != "")
        StrReplace(txt, "`n", "`n", , &lines), lines += 1
    hh := Max(Round(h * k * s * TOUR_MOCK_YS), Round(fs * A_ScreenDPI / 72 * 1.3) * (InStr(opt, "-0x200") ? lines : 1) + 2)   ; never shorter than its text
    if (txt = "")
        hh := Round(h * k * s * TOUR_MOCK_YS)
    return g.AddText("x" Round(x * k * s) " y" Round(y * k * s * TOUR_MOCK_YS) " w" Round(w * k * s) " h" hh " +0x200 " opt " Background" bg, txt)
}

TourMockBadge(g, k, s, n, x, y, bg) {                    ; the numbered callout mark
    g.SetFont("s" Max(8, Round(16 * s)) " w700 c" UI_ACCENT, "Segoe UI Symbol")
    g.AddText("x" Round(x * k * s) " y" Round(y * k * s * TOUR_MOCK_YS) " w" Round(26 * k * s) " h" Round(28 * k * s * TOUR_MOCK_YS) " +0x200 Center Background" bg, Chr(0x245F + n))
}

TourMockRow(g, k, s, y, items, bg, cw := 147) {          ; label over value, 5 columns of 149
    for i, it in items {
        x := 24 + (i - 1) * 149, v := it[2]
        StrReplace(v, "`n", "`n", , &nl)
        TourMockTxt(g, k, s, x, y, cw, 17, it[1], 7, 400, "6B7280", bg)
        if (it[1] = "Status")
            TourMockTxt(g, k, s, x, y + 18, 78, 18, v, 8, 700, "92400E", "FDE68A", "Center")
        else
            TourMockTxt(g, k, s, x, y + 17, cw, (nl + 1) * 15 + 3, v, 9, 600, "111827", bg, nl ? "-0x200" : "")
    }
}

TourMock(owner, k, s) {
    global TOUR_MOCK_YS
    fsL := Max(6, Round(7 * s)), fsV := Max(6, Round(9 * s))      ; small scales: stretch the rows so label + value lines never overlap
    TOUR_MOCK_YS := Max(1, ((fsL + 2 * fsV) * A_ScreenDPI / 72 * 1.3 + 4) * 1.1 / (52 * k * s))
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 -DPIScale +Border +Owner" owner)
    g.BackColor := "FFFFFF"
    g.MarginX := 0, g.MarginY := 0
    tn := "EAF1FD", gn := "DCE5F5"                       ; selection tint (on white / on grey)
    TourMockTxt(g, k, s, 14, 14, 766, 590, "", 9, 400, "111827", tn)
    TourMockTxt(g, k, s, 24, 22, 210, 44, "LOAD123", 22, 700, "111827", tn)
    TourMockTxt(g, k, s, 626, 32, 144, 26, "EDIT IN OPTIMIZER", 8, 700, "FFFFFF", "2563EB", "Center")
    TourMockTxt(g, k, s, 24, 74, 746, 20, "  Load Summary", 9, 700, "111827", gn)
    TourMockTxt(g, k, s, 24, 94, 746, 158, "", 9, 400, "111827", gn)
    TourMockRow(g, k, s, 98, [["Origin", "CITY A, ST`n12/1 | 08:00 - 11:00 EST"], ["Last Update", "MacroPoint`n12/01/26 at 14:16"]
        , ["Tracking Type", "MP ELD"], ["Special Services", "Temp Req: 34° - 34°"], ["Commodity", "Frozen Food"]], gn)
    TourMockRow(g, k, s, 150, [["Destination", "CITY B, ST`n12/2 | 23:50 EST"], ["Status", "Picked Up"]
        , ["Stops", "2 Stops"], ["Total Miles", "1,000"], ["Total Weight", "40,000"]], gn)
    TourMockRow(g, k, s, 202, [["Carrier", "Sample Carrier LLC`nL000000"], ["Booked By", "BrokerRep`nrep@broker.example.com"]
        , ["Booked Empty City/State", "CITY C, ST"]], gn)
    TourMockTxt(g, k, s, 24, 256, 746, 20, "  Account Summary", 9, 700, "111827", gn)
    TourMockRow(g, k, s, 280, [["Client", "Sample Client"], ["Owned By", "owner@broker.example.com"]
        , ["Ordered By", "orders@broker.example.com"], ["Primary Contact", "Sample Contact"]], tn)
    for i, nm in ["Stop Information", "Load Story", "Carrier Information", "Updates"]
        TourMockTxt(g, k, s, 24 + (i - 1) * 150, 324, i = 3 ? 126 : 150, 26, nm, 9, i = 3 ? 700 : 400, i = 3 ? "1D4ED8" : "4B5563", tn, "Center")
    TourMockTxt(g, k, s, 24, 352, 746, 1, "", 6, 400, "111827", "C9D3E3")
    TourMockTxt(g, k, s, 324, 350, 150, 3, "", 6, 400, "111827", "1D4ED8")
    TourMockBadge(g, k, s, 1, 448, 324, tn)
    TourMockTxt(g, k, s, 24, 358, 746, 18, "Driver Information", 9, 700, "111827", tn)
    TourMockRow(g, k, s, 378, [["Driver 1 Name", "DRIVER ONE"], ["Driver 1 Phone", "(555) 010-0100"], ["Driver 2 Name", "No Driver Name"]
        , ["Driver 2 Phone", "000-000-0000"], ["Pro Number", "PRO000"]], tn)
    TourMockTxt(g, k, s, 24, 418, 746, 18, "Equipment Information", 9, 700, "111827", tn)
    TourMockRow(g, k, s, 438, [["Tractor", "101"], ["Trailer", "R202"], ["Equipment", "Reefer 53'"]], tn)
    TourMockTxt(g, k, s, 24, 478, 746, 18, "Carrier Information", 9, 700, "111827", tn)
    TourMockRow(g, k, s, 498, [["Carrier Contact", "dispatch@carrier.example.com"]], tn, 400)
    TourMockTxt(g, k, s, 24, 538, 746, 18, "Booking Information", 9, 700, "111827", tn)
    TourMockRow(g, k, s, 558, [["Booked With", "BrokerRep"], ["Booked Empty City/State", "CITY C, ST"], ["Booked Miles to Pickup", "180"]
        , ["Booked Date/Time", "11/30/26 00:00 EST"], ["Booked Equipment", "Reefer 53'"]], tn)
    TourMockBadge(g, k, s, 2, 236, 30, tn)
    TourMockBadge(g, k, s, 3, 738, 566, tn)
    for r in [[14, 14, 766, 3], [14, 601, 766, 3], [14, 14, 3, 590], [777, 14, 3, 590]]      ; the selection outline
        TourMockTxt(g, k, s, r[1], r[2], r[3], r[4], "", 6, 400, "111827", UI_ACCENT)
    for c in [[2, 22, "Drag from the load number…"], [1, 322, "Open the Carrier Information tab"], [3, 556, "…down to Booked Equipment, then Ctrl+C"]] {
        TourMockTxt(g, k, s, 780, c[2] + 12, 10, 3, "", 6, 400, "111827", UI_ACCENT)
        TourMockBadge(g, k, s, c[1], 792, c[2], "FFFFFF")
        TourMockTxt(g, k, s, 820, c[2], 142, 54, c[3], 9, 700, "111827", "FFFFFF", "-0x200")
    }
    g.Show("Hide w" Round(970 * k * s) " h" Round(618 * k * s * TOUR_MOCK_YS))
    return g
}

; The spotlight rectangle [l, t, r, b] (screen pixels) for a step, or "" for none.
TourTarget(id, k, M) {
    vp := TourRectOf(MNU.vp), rect := ""
    switch id {
        case "tiles":                                    ; the first row of tiles
            WinGetPos(&cx, &cy, , , "ahk_id " MNU.cg.Hwnd)
            y0 := MNU.tileRects[1].y, l := 99999, t := 99999, r := -99999, b := -99999
            for rc in MNU.tileRects
                if (rc.y = y0)
                    l := Min(l, rc.x), r := Max(r, rc.x + rc.w), t := Min(t, rc.y), b := Max(b, rc.y + rc.h)
            rect := TourClip([cx + Round(l * k), cy + Round(t * k), cx + Round(r * k), cy + Round(b * k)], vp)
        case "more":
            rect := TourClip(TourRectOf(MNU.tourMore), vp)
        case "tpl":
            rect := TourClip(TourRectOf(MNU.tourTpl), vp)
        case "grip":
            rect := TourRectOf(MNU.grip)
        case "keys":                                     ; the top of the shortcut list
            lx := MNU.side ? TourRectOf(MNU.tabBtns["short"])[3] + Round(12 * k) : vp[1] + Round(10 * k)
            rect := TourClip([lx, vp[2], vp[3] - Round(8 * k), Min(vp[4], vp[2] + Round(150 * k))], vp)
        default:
            return ""
    }
    if !IsObject(rect)
        return ""
    pad := Round(6 * k)
    return TourClip([rect[1] - pad, rect[2] - pad, rect[3] + pad, rect[4] + pad], M)
}

TourRectOf(ctl) {
    rc := Buffer(16, 0)
    DllCall("GetWindowRect", "Ptr", ctl.Hwnd, "Ptr", rc)
    return [NumGet(rc, 0, "Int"), NumGet(rc, 4, "Int"), NumGet(rc, 8, "Int"), NumGet(rc, 12, "Int")]
}

TourClip(a, c) {                                         ; where two rectangles overlap, or ""
    l := Max(a[1], c[1]), t := Max(a[2], c[2]), r := Min(a[3], c[3]), b := Min(a[4], c[4])
    return (r > l && b > t) ? [l, t, r, b] : ""
}

TourScreen(hwnd, &l, &t, &r, &b) {                       ; work area of the screen the menu is on
    hMon := DllCall("MonitorFromWindow", "Ptr", hwnd, "UInt", 2, "Ptr")
    mi := Buffer(40, 0)
    NumPut("UInt", 40, mi)
    if (hMon && DllCall("GetMonitorInfo", "Ptr", hMon, "Ptr", mi)) {
        l := NumGet(mi, 20, "Int"), t := NumGet(mi, 24, "Int"), r := NumGet(mi, 28, "Int"), b := NumGet(mi, 32, "Int")
        return
    }
    MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
}

; Puts a bubble (bw x bh) next to the target T inside the bounds B: below, above, right, then left.
; Returns {x, y, arrow} - arrow = the triangle's 3 points [x1,y1,x2,y2,x3,y3], tip at the target.
; skew moves the arrow's base away from the tip (a slanted arrow).
TourPlace(T, bw, bh, B, k, skew := 0, force := "") {
    m := Round(10 * k), AL := Round(18 * k), gap := Round(4 * k), hw := Round(11 * k), cm := Round(26 * k)
    cx := (T[1] + T[3]) // 2, cy := (T[2] + T[4]) // 2
    side := "", x := 0, y := 0
    for s in (force != "" ? [force] : ["d", "u", "r", "l"]) {
        if (s = "d")
            x := cx - bw // 2, y := T[4] + gap + AL, ok := (y + bh <= B[4] - m)
        else if (s = "u")
            x := cx - bw // 2, y := T[2] - gap - AL - bh, ok := (y >= B[2] + m)
        else if (s = "r")
            x := T[3] + gap + AL, y := cy - bh // 2, ok := (x + bw <= B[3] - m)
        else
            x := T[1] - gap - AL - bw, y := cy - bh // 2, ok := (x >= B[1] + m)
        if ok {
            side := s
            break
        }
    }
    if (side = "")                                       ; nothing fits: below, squeezed on screen, no arrow
        x := cx - bw // 2, y := T[4] + gap + AL
    x := Max(B[1] + m, Min(B[3] - m - bw, x)), y := Max(B[2] + m, Min(B[4] - m - bh, y))
    arrow := ""
    if (side = "d" || side = "u") {
        bx := Max(x + cm, Min(x + bw - cm, cx - skew)), tx := Max(T[1], Min(T[3], cx))
        arrow := (side = "d") ? [bx - hw, y + 1, bx + hw, y + 1, tx, T[4] + gap] : [bx - hw, y + bh - 1, bx + hw, y + bh - 1, tx, T[2] - gap]
    } else if (side = "r" || side = "l") {
        by := Max(y + cm, Min(y + bh - cm, cy)), ty := Max(T[2], Min(T[4], cy))
        arrow := (side = "r") ? [x + 1, by - hw, x + 1, by + hw, T[3] + gap, ty] : [x + bw - 1, by - hw, x + bw - 1, by + hw, T[1] - gap, ty]
    }
    return {x: x, y: y, arrow: arrow}
}

; =====================================================================
;  SHARE WITH A COWORKER  (Menu > Settings > Export / Import)
;  Settings, changed keys, your shortcuts and the snooze menu go into one
;  file. Stats and achievements stay yours.
; =====================================================================
SHARE_SECTIONS := ["settings", "keys", "custom", "snooze", "texts"]

ExportSettings() {
    f := FileSelect("S16", A_Desktop "\front_hotkeys_settings.ini", "Save settings for a coworker", "Settings (*.ini)")
    if (f = "")
        return
    if !RegExMatch(f, "i)\.ini$")
        f .= ".ini"
    try FileDelete(f)
    for sec in SHARE_SECTIONS
        try {
            body := IniRead(INI_FILE, sec)
            if (body != "")
                IniWrite(body, f, sec)
        }
    try TrayTip("Saved to " f, "Settings exported", "Iconi Mute")
}

ImportSettings() {
    f := FileSelect(1, A_Desktop, "Pick the settings file from your coworker", "Settings (*.ini)")
    if (f = "")
        return
    got := 0
    for sec in SHARE_SECTIONS
        try {
            body := IniRead(f, sec)
            try IniDelete(INI_FILE, sec)
            IniWrite(body, INI_FILE, sec)
            got++
        }
    if !got
        return Popup("Nothing imported", "That file doesn't look like Haulkey settings.")
    try LoadSettings()
    try SnoozeLoad()
    try CustomLoad()
    try BindsLoad()
    ShowMenu()
}

; =====================================================================
;  SELF-CHECK  (on startup; fixes what it can, tells you the rest)
; =====================================================================
SelfCheck() {
    issues := []
    try {                                             ; can we save settings here?
        IniWrite(A_Now, INI_FILE, "runtime", "check")
        if (IniRead(INI_FILE, "runtime", "check", "") != A_Now)
            throw Error()
    } catch
        issues.Push("Can't save settings in this folder. Move the script to Documents.")
    try {                                             ; pictures still in place?
        if !FileExist(Spr("warehouse"))
            SpritesInit()
    }
    b := CFG["browser"]
    if !((b != "Chrome" && ProcessExist("msedge.exe")) || (b != "Edge" && ProcessExist("chrome.exe")))
        issues.Push((b = "Both" ? "Edge / Chrome" : b) " isn't open yet. Hotkeys start working once Front is open.")
    for id, keys in BINDS
        if (keys = "")
            issues.Push("A hotkey was missing and has been reset.")
    Log("self-check: " (issues.Length ? issues.Length " issue(s)" : "all good"))
    if issues.Length {
        msg := ""
        for m in issues
            msg .= "• " m "`n"
        try TrayTip(RTrim(msg, "`n"), "Haulkey", "Iconi Mute")
    }
}

; =====================================================================
;  CALL CARD  (Ctrl+Alt+C on a booked-load email)
;  Shows the stops, requirements and notes from the email, and the info
;  the carrier entered in the portal. Fill in what's missing on the call,
;  pick Empty / On site, then Compose writes the confirmation reply.
; =====================================================================
; Value on the line after a label ("-" or nothing = "")
Field(raw, label) {
    v := Trim(Grab(raw, "i)\b" label "\s*[\r\n]+[ \t]*([^\t\r\n]+)"))
    return (Placeholder(v) || IsFieldLabel(v)) ? "" : v
}

; An empty box makes the next line (the next label) look like the value,
; e.g. Special Services empty -> "Commodity". Such a value is not data.
IsFieldLabel(v) => RegExMatch(Trim(v), "i)^(Special\s*(Requirements|Services|Instructions)|Load\s*Notes|Notes|Comments|Commodity"
    . "|Weight|Equipment|Tracking\s*Type|Loaded\s*Miles|Total\s*Miles|Miles\s*to\s*Pick\s*-?up|Booked\s*(Price|Date\s*/\s*Time|With|Empty\s*City.*)"
    . "|Carrier(\s*Name)?|Driver\s*(Information|[12]\s*(Name|Phone(\s*Number)?))|Tractor\s*Number|Trailer\s*Number|Phone\s*Number"
    . "|Empty\s*(City.*|Date\s*/\s*Time)|Load\s*ID|Ordered\s*By|Primary\s*Contact|Carrier\s*Contact|Stop\s*Information|Load\s*Story)\s*:?\s*\*?$")

; The TMS shows grey filler text in empty boxes ("No Tractor Number",
; "Driver 1 Phone", "No Equipment"). That isn't real data: treat it as empty.
Placeholder(v) {
    v := Trim(v)
    return v = "" || v = "-" || v = "--"
        || RegExMatch(v, "i)^(N/?A|none|null|unknown|tbd|not\s+(provided|assigned|set|available))$")
        || RegExMatch(v, "i)^no(\s+[a-z#]+){1,3}$")                                         ; No Tractor Number
        || RegExMatch(v, "i)^(driver|tractor|trailer|truck|phone|empty|email|contact)\b[\w\s#/,]*\b(name|phone|number|city|date|time|st|email|#)\s*$")   ; Driver 1 Phone
}

; City + date/time lines after "Origin" / "Destination"
Stop(raw, label) {
    if RegExMatch(raw, "i)\b" label "\s*[\r\n]+[ \t]*([^\t\r\n]+)\s*[\r\n]+[ \t]*([^\t\r\n]+)", &m)
        return {city: Trim(m[1]), when: ApptOrder(Trim(RegExReplace(m[2], "\s*\|\s*", "  ·  "))), addr: Field(raw, label "\s*Address")}
    return {city: "", when: "", addr: ""}
}

; The summary can list the window latest-first ("18:00 - 07:00"): show it
; earliest-first ("07:00 - 18:00"), so "your time" uses the opening time.
; Same start and end ("13:00 - 13:00") is a set appointment: show "13:00".
ApptOrder(when) {
    if !RegExMatch(when, "(\d{1,2}):(\d{2})(\s*-\s*)(\d{1,2}):(\d{2})", &m)
        return when
    a := m[1] * 60 + m[2], b := m[4] * 60 + m[5]
    if (a = b)
        mid := m[1] ":" m[2]
    else if (a < b)
        return when
    else
        mid := m[4] ":" m[5] m[3] m[1] ":" m[2]
    return SubStr(when, 1, m.Pos - 1) mid SubStr(when, m.Pos + m.Len)
}

; Same person? Compares names loosely: same first or last name (one typo
; allowed), or one name inside the other ("Sam Lee" / "Samuel Lee").
SameName(a, b) {
    a := Trim(RegExReplace(StrLower(a), "[^a-z ]")), b := Trim(RegExReplace(StrLower(b), "[^a-z ]"))
    if (a = "" || b = "")
        return false
    if (a = b || (Min(StrLen(a), StrLen(b)) >= 4 && (InStr(a, b) || InStr(b, a))))
        return true
    for wa in StrSplit(a, " ")
        for wb in StrSplit(b, " ")
            if (StrLen(wa) >= 3 && StrLen(wb) >= 3)
                && (wa = wb || (StrLen(wa) >= 5 && Typos(wa, wb) <= 1) || InStr(wa, wb) = 1 || InStr(wb, wa) = 1)
                return true
    return false
}

; How many letters differ between two words (edit distance).
Typos(s, t) {
    m := StrLen(s), n := StrLen(t), prev := []
    Loop n + 1
        prev.Push(A_Index - 1)
    Loop m {
        i := A_Index, cur := [i]
        Loop n {
            j := A_Index
            cost := SubStr(s, i, 1) = SubStr(t, j, 1) ? 0 : 1
            cur.Push(Min(prev[j + 1] + 1, cur[j] + 1, prev[j] + cost))
        }
        prev := cur
    }
    return prev[n + 1]
}

; First word of a name ("" if there is none)
FirstName(full) {
    parts := StrSplit(Trim(full), " ")
    return parts.Length ? StrTitle(parts[1]) : ""
}

; 15550100100 -> (555) 010-0100
NicePhone(p) {
    d := RegExReplace(p, "\D")
    if (StrLen(d) = 11 && SubStr(d, 1, 1) = "1")
        d := SubStr(d, 2)
    return StrLen(d) = 10 ? "(" SubStr(d, 1, 3) ") " SubStr(d, 4, 3) "-" SubStr(d, 7) : p
}

CallData(raw) {
    info := ParseLoad(raw)
    ; "Carrier Name" in booked-load emails, plain "Carrier" (name, then L-number) in the load page copy
    d := {load: Field(raw, "Load\s*ID") || info.load, carrier: Field(raw, "Carrier\s*Name") || Field(raw, "Carrier"), carrierId: info.carrierId
        , price: Field(raw, "Booked\s*Price"), pickup: Stop(raw, "Origin"), drop: Stop(raw, "Destination")
        , equipment: Field(raw, "Equipment"), weight: Field(raw, "Weight"), commodity: Field(raw, "Commodity")
        , miles: Field(raw, "Loaded\s*Miles") || Field(raw, "Total\s*Miles"), req: Field(raw, "Special\s*Requirements"), services: Field(raw, "Special\s*Services")
        , notes: Field(raw, "(?:Load\s*Notes|Notes|Special\s*Instructions|Comments)")
        , contact: info.carrierFull
        , driver: Field(raw, "Driver\s*(?:1\s*)?Name"), phone: NicePhone(Field(raw, "Driver\s*1\s*Phone(?:\s*Number)?") || Field(raw, "Driver\s*Information[\s\S]*?Phone\s*Number") || Field(raw, "Phone\s*Number"))
        , driver2: Field(raw, "Driver\s*2\s*Name"), phone2: NicePhone(Field(raw, "Driver\s*2\s*Phone(?:\s*Number)?"))
        , truck: Field(raw, "Tractor\s*Number"), trailer: Field(raw, "Trailer\s*Number")
        , emptyCity: Field(raw, "Empty\s*City\s*[,/]?\s*St(?:ate)?"), emptyTime: Field(raw, "Empty\s*Date/Time") || Field(raw, "Booked\s*Date\s*/\s*Time")   ; load page: Booked Date/Time = when the driver is empty
        , dhMiles: RegExReplace(Field(raw, "Miles\s*to\s*Pick\s*-?up"), "[^\d.]")      ; "Booked Miles to Pickup"
        , status: RegExMatch(raw, "i)Checked[\s-]*In|At\s*Pick\s*up|Arrived") ? "on site" : RegExMatch(raw, "i)\bBooked\b") ? "empty" : ""}
    if (d.services = "Weight")                      ; empty cell swallowed the next label
        d.services := ""
    if RegExMatch(d.miles, "^[\d,.]+$")             ; "1,054" (Total Miles) -> "1,054 mi"
        d.miles .= " mi"
    ; an empty cell in the email makes the next line look like the value: drop those
    if (RegExMatch(d.driver, "^[\d\s()+\-.]{7,}$") || RegExMatch(d.driver, "i)^(phone|tractor|trailer|empty|email)"))
        d.driver := ""
    if !RegExMatch(RegExReplace(d.phone, "\D"), "^\d{10,11}$") || !RegExMatch(d.phone, "[1-9]")   ; 000-000-0000 = blank
        d.phone := ""
    if (RegExMatch(d.driver2, "^[\d\s()+\-.]{7,}$") || RegExMatch(d.driver2, "i)^(phone|tractor|trailer|empty|email)"))
        d.driver2 := ""
    if !RegExMatch(RegExReplace(d.phone2, "\D"), "^\d{10,11}$") || !RegExMatch(d.phone2, "[1-9]")   ; 000-000-0000 = blank
        d.phone2 := ""
    ; team load: "Team" in services / equipment / requirements, or a second driver listed
    d.team := d.driver2 != "" || d.phone2 != "" || RegExMatch(d.services " " d.equipment " " d.req, "i)\bteams?\b")
    for f in ["truck", "trailer"]
        if RegExMatch(d.%f%, "i)^(trailer|empty|driver|phone)")
            d.%f% := ""
    if RegExMatch(d.emptyCity, "i)^empty")
        d.emptyCity := ""
    d.eta := ""
    d.cemail := info.email
    d.cphone := NicePhone(Grab(raw, "i)Carrier\s*Contact[\s\S]*?(\(?\d{3}\)?[\s.\-]*\d{3}[\s.\-]*\d{4})"))
    if !RegExMatch(RegExReplace(d.cphone, "\D"), "^\d{10,11}$") || !RegExMatch(d.cphone, "[1-9]")
        d.cphone := ""
    if (d.load != "")                               ; typed on this load before? bring it back
        for f in ["driver", "phone", "driver2", "phone2", "truck", "trailer", "emptyCity", "emptyTime", "eta", "dhMiles", "cphone", "cemail"]
            try if ((v := IniRead(INI_FILE, "call_" d.load, f, "")) != "" && !Placeholder(v))
                d.%f% := v
    try if ((t := IniRead(INI_FILE, "call_" d.load, "team", "")) != "")       ; you switched team on/off for this load
        d.team := (t = "1")
    return d
}

CallFlow(raw) {
    d := CallData(raw)
    Log("  call card: load " d.load ", driver '" d.driver "', contact '" d.contact "'")
    res := CallCard(d)
    if !IsObject(res)
        return
    BackToFront()
    TruckStart("Replying: thank you for confirming...", 2)
    OpenReply(KEY_REPLY)
    TruckStep("Typing reply...")
    StartOfBody()
    ; Hello Alex (driver = carrier contact) or Hello team (different people)
    first := res.you ? FirstName(d.contact) : ""
    txt := CustomFill(GetText(res.you ? "confirm_you" : "confirm"))
    txt := StrReplace(StrReplace(StrReplace(txt, "{details}", ""), "{state}", res.state), "{name}", first)
    if res.team                                       ; team: "once the drivers are empty"
        txt := StrReplace(StrReplace(txt, "the driver is", "the drivers are"), "The driver is", "The drivers are")
    TypeLines(RTrim(txt, "`n"))
    Stat("confirm")
    A_Clipboard := CallNote(d, res)                  ; ready to paste into our system
    TruckDone("Reply ready - note for our system copied")
    try TrayTip(A_Clipboard, "Copied - paste it into our system", "Iconi Mute")
}

; Note for our system (full sentences; anything not filled in is left out):
; The empty time decides (CardState): "Now" or a time already passed = driver is empty, else booked.
;   Booked, pickup today:      Driver will be empty in Plainfield, IN on Nov 12 at 00:00. ETA to pickup: 09:30.
;   Empty, pickup today:       Driver is empty and rolling to the pickup. ETA: 09:30.
;   Empty, pickup NOT today:   Driver is empty in Plainfield, IN, scheduled for pickup on Dec 8 at 08:00.
;   Booked, pickup NOT today:  Driver will be empty in Plainfield, IN on Dec 7 at 18:00, scheduled for pickup on Dec 8 at 08:00.
;       (pickup time = the ETA if filled, else the appointment's earliest time; team: "Drivers are")
;               Truck #45, trailer #5321.
;               Driver is aware of the special requirements and the load notes.
CallNote(d, c) {
    sentences := []
    cph := c.HasProp("cphone") ? c.cphone : d.HasProp("cphone") ? d.cphone : ""
    cem := c.HasProp("cemail") ? c.cemail : d.HasProp("cemail") ? d.cemail : ""
    if (cph != "" && cem != "")
        sentences.Push("Confirmed with the carrier at " cph " / " cem ".")
    else if (cph != "" || cem != "")
        sentences.Push("Confirmed with the carrier at " (cph != "" ? cph : cem) ".")
    team := c.HasProp("team") ? c.team : d.team
    Dr := team ? "Drivers" : "Driver", verb := team ? "are" : "is"
    pk := ""                                          ; pickup NOT today (pickup's zone): "Dec 8 at 08:00"
    try {
        pu := ApptInfo(d.pickup.when, d.pickup.city)
        if IsObject(pu) {
            t := CardTime(c.eta)                      ; the driver's ETA, else the appointment's earliest time
            pd := (t.mins >= 0 && t.date != "") ? t.date : pu.date
            if (pd != SubStr(ZoneNow(pu.zone), 1, 8)) {
                hm := t.mins >= 0 ? Format("{:02}:{:02}", t.mins // 60, Mod(t.mins, 60))
                    : FormatTime(DateAdd(pu.open, ZoneOffset(pu.zone), "Minutes"), "HH:mm")
                pk := FormatTime(pd "000000", "MMM d") " at " hm
            }
        }
    }
    inCity := c.emptyCity != "" ? " in " c.emptyCity : ""
    if (c.state = "on site") {                        ; driver is empty
        if (pk != "")
            sentences.Push(Dr " " verb " empty" inCity ", scheduled for pickup on " pk ".")
        else {
            sentences.Push(Dr " " verb " empty and rolling to the pickup.")
            if (c.eta != "")
                sentences.Push("ETA: " c.eta ".")
        }
    } else {
        when := ""
        et := CardTime(c.emptyTime)                          ; "12/07/2026 18:00 CT" -> on Dec 7 at 18:00 (no zone label)
        if (et.mins >= 0 && et.date != "")
            when := " on " FormatTime(et.date "000000", "MMM d") " at " Format("{:02}:{:02}", et.mins // 60, Mod(et.mins, 60))
        else if (et.mins >= 0 && !RegExMatch(c.emptyTime, "[A-Za-z]{3}"))
            when := " at " Format("{:02}:{:02}", et.mins // 60, Mod(et.mins, 60))
        else if RegExMatch(c.emptyTime, "^(.*?)\s+(\d{1,2}:\d{2}.*)$", &m) && Trim(m[1]) != ""
            when := " on " Trim(m[1]) " at " m[2]            ; "Nov 12 00:00" -> on Nov 12 at 00:00
        else if (c.emptyTime != "")
            when := (RegExMatch(c.emptyTime, "^\d{1,2}:\d{2}") ? " at " : " on ") c.emptyTime
        if (pk != "")
            sentences.Push(Dr " will be empty" inCity when ", scheduled for pickup on " pk ".")
        else {
            if (c.emptyCity != "" || when != "")
                sentences.Push(Dr " will be empty" inCity when ".")
            if (c.eta != "")
                sentences.Push("ETA to pickup: " c.eta ".")
        }
    }
    line := ""
    for x in sentences
        line .= (line = "" ? "" : " ") x
    if team {                                         ; team: who's driving
        names := []
        for p in [[c.HasProp("driver") ? c.driver : d.driver, c.HasProp("phone") ? c.phone : d.phone]
                , [c.HasProp("driver2") ? c.driver2 : d.driver2, c.HasProp("phone2") ? c.phone2 : d.phone2]]
            if (p[1] != "" || p[2] != "")
                names.Push(Trim(p[1] " " p[2]))                 ; Chris Driver (555) 010-0100
        if names.Length
            line .= (line = "" ? "" : "`r`n") "Team: " (names.Length = 2 ? names[1] " and " names[2] : names[1]) "."
        else
            line .= (line = "" ? "" : "`r`n") "Team load."
    }
    equip := (c.truck != "" ? "Truck #" c.truck : "") (c.truck != "" && c.trailer != "" ? ", trailer #" c.trailer
           : c.trailer != "" ? "Trailer #" c.trailer : "")
    if (equip != "")
        line .= (line = "" ? "" : "`r`n") equip "."
    aware := []
    for pair in [[d.req, "the special requirements"], [d.services, "the special services"], [d.notes, "the load notes"]]
        if (pair[1] != "")
            aware.Push(pair[2])
    if aware.Length {
        list := ""
        for i, a in aware
            list .= (i = 1 ? "" : i = aware.Length ? " and " : ", ") a
        line .= (line = "" ? "" : "`r`n") Dr " " verb " aware of " list "."
    }
    return line
}

; The card. Returns {state, you, details, driver, phone, truck, trailer, emptyCity, emptyTime} or "".
; ---- call card weather: Open-Meteo forecast + NWS alerts ----
; Async (WinHttp + SetTimer), never blocks the card. Only "CITY, ST" and coordinates leave the PC.
; Any failure = no chip (one line in the log). Cached per city for the session.
WX_GEO := Map(), WX_FC := Map(), WX_AL := Map()       ; per city: lat/lon, forecast json, alert

WxStateName(ab) {
    static m := Map()
    if !m.Count
        for p in StrSplit("AL=Alabama,AK=Alaska,AZ=Arizona,AR=Arkansas,CA=California,CO=Colorado,CT=Connecticut,DE=Delaware,DC=District of Columbia,FL=Florida,GA=Georgia,HI=Hawaii,ID=Idaho,IL=Illinois,IN=Indiana,IA=Iowa,KS=Kansas,KY=Kentucky,LA=Louisiana,ME=Maine,MD=Maryland,MA=Massachusetts,MI=Michigan,MN=Minnesota,MS=Mississippi,MO=Missouri,MT=Montana,NE=Nebraska,NV=Nevada,NH=New Hampshire,NJ=New Jersey,NM=New Mexico,NY=New York,NC=North Carolina,ND=North Dakota,OH=Ohio,OK=Oklahoma,OR=Oregon,PA=Pennsylvania,RI=Rhode Island,SC=South Carolina,SD=South Dakota,TN=Tennessee,TX=Texas,UT=Utah,VT=Vermont,VA=Virginia,WA=Washington,WV=West Virginia,WI=Wisconsin,WY=Wyoming", ",")
            m[SubStr(p, 1, 2)] := SubStr(p, 4)
    ab := StrUpper(ab)
    return m.Has(ab) ? m[ab] : ""
}

; async GET; returns the request or ""
WxReq(url) {
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open("GET", url, true)
        req.SetTimeouts(3000, 3000, 4000, 4000)
        req.SetRequestHeader("User-Agent", "Haulkey")
        req.Send()
        return req
    }
    return ""
}

; 1 = answered, 0 = still waiting, -1 = failed
WxDone(req) {
    try return req.WaitForResponse(0) ? 1 : 0
    return -1
}

; geocoding answer -> {lat, lon} of the result whose state matches, or ""
WxParseGeo(txt, stAb) {
    full := WxStateName(stAb)
    if (full = "")
        return ""
    for chunk in StrSplit(txt, '{"id":') {
        if !RegExMatch(chunk, '"latitude":(-?[\d.]+)', &a) || !RegExMatch(chunk, '"longitude":(-?[\d.]+)', &b)
            continue
        if RegExMatch(chunk, '"admin1":"([^"]*)"', &m) && StrLower(m[1]) = StrLower(full)
            return {lat: Round(a[1] + 0, 4), lon: Round(b[1] + 0, 4)}
    }
    return ""
}

; NWS answer -> the worst Severe/Extreme or "...Warning" event name, or ""
WxParseAlert(txt) {
    best := "", bestRank := 0
    for chunk in StrSplit(txt, '"properties"') {
        if !RegExMatch(chunk, '"event":\s*"([^"]+)"', &e)
            continue
        sev := RegExMatch(chunk, '"severity":\s*"(\w+)"', &s) ? s[1] : ""
        if !(sev = "Severe" || sev = "Extreme" || RegExMatch(e[1], "i)warning$"))
            continue
        rank := (sev = "Extreme" ? 3 : sev = "Severe" ? 2 : 1)
        if (rank > bestRank)
            best := e[1], bestRank := rank
    }
    return best
}

; one hourly value (by position) or ""
WxNum(json, name, idx) {
    if !RegExMatch(json, '"' name '":\[([^\]]*)\]', &m)
        return ""
    a := StrSplit(m[1], ",")
    v := idx <= a.Length ? Trim(a[idx]) : ""
    return IsNumber(v) ? v + 0 : ""
}

; forecast json + local hour ("2026-12-05T08:00") + alert -> {items, alert, label, temp} or "" (nothing to warn about)
WxCompute(json, tgt, label, alert) {
    idx := 0
    if RegExMatch(json, '"hourly":\{"time":\[([^\]]*)\]', &m)
        for i, t in StrSplit(m[1], ",")
            if (Trim(t, '"') = tgt) {
                idx := i
                break
            }
    items := [], tempTxt := ""
    if idx {
        code := WxNum(json, "weather_code", idx), temp := WxNum(json, "temperature_2m", idx)
        pre := WxNum(json, "precipitation", idx), snow := WxNum(json, "snowfall", idx), gust := WxNum(json, "wind_gusts_10m", idx)
        if (temp != "")
            tempTxt := Round(temp) "°F"
        isSnow := (snow != "" && snow > 0) || (code != "" && (code = 71 || code = 73 || code = 75 || code = 77 || code = 85 || code = 86))
        if (code != "" && code >= 95 && code <= 99)
            items.Push("⛈ Thunderstorms")
        if (code != "" && (code = 56 || code = 57))
            items.Push("🧊 Freezing drizzle")
        else if (code != "" && (code = 66 || code = 67))
            items.Push("🧊 Freezing rain")
        if isSnow
            items.Push((code = 75 || code = 86 || (snow != "" && snow >= 0.5)) ? "❄ Heavy snow" : "❄ Snow")
        else if ((code != "" && (code = 65 || code = 82)) || (pre != "" && pre >= 0.3))
            items.Push("🌧 Heavy rain")
        if (gust != "" && gust >= 40)
            items.Push("💨 Gusts " Round(gust) " mph")
        if (temp != "" && temp <= 10)
            items.Push("🥶 Extreme cold")
        else if (temp != "" && temp >= 100)
            items.Push("🔥 Extreme heat")
    }
    if (items.Length = 0 && alert = "")
        return ""
    while (items.Length > 2)
        items.Pop()
    return {items: items, alert: alert, label: label, temp: tempTxt}
}

; paints a result on a card chip; safe if the card was closed meanwhile
WxShow(ctl, hwnd, kind, res) {
    try {
        if !WinExist("ahk_id " hwnd)
            return
        txt := ""
        if (res.alert != "")
            txt := "⚠ " res.alert
        else
            for it in res.items
                txt .= (txt != "" ? " + " : "") it
        txt .= " at " kind " · " res.label (res.temp != "" ? " · " res.temp : "")
        w := Min(390, StrLen(txt) * 7 + 18)
        ctl.Opt("Background" (res.alert != "" ? "B3261E" : "2F6FB0"))
        ctl.Move(616 - w, , w)
        ctl.Value := txt
        ctl.Visible := true
        ctl.Redraw()
    }
}

; starts the weather lookup for one stop; calls cb(res) when there is something to show
WeatherFetch(pl, cb) {
    try {
        city := Trim(RegExReplace(pl.city, "\s+", " "))
        if !RegExMatch(city, "i)^([^,]+),\s*([A-Z]{2})$", &cm)
            return
        info := ApptInfo(pl.when, city)
        if !IsObject(info)
            return
        mins := DateDiff(info.open, A_NowUTC, "Minutes")
        if (mins > 7 * 1440 - 120 || mins < -360)
            return                                        ; beyond the 7-day forecast, or long past
        loc := DateAdd(info.open, ZoneOffset(info.zone), "Minutes")
        tgt := SubStr(loc, 1, 4) "-" SubStr(loc, 5, 2) "-" SubStr(loc, 7, 2) "T" SubStr(loc, 9, 2) ":00"
        label := FormatTime(loc, "ddd HH:mm")
        useAl := (mins <= 48 * 60)                        ; alerts describe now: only for near appointments
        ck := StrUpper(city), stAb := cm[2]
        nm := StrReplace(StrReplace(RegExReplace(cm[1], "[^A-Za-z .'-]", ""), " ", "%20"), "'", "%27")
        job := {t0: A_TickCount, tAll: A_TickCount, req: "", stage: ""}
        Next()
        if (job.stage != "done")
            SetTimer(Poll, 200)
    } catch as e {
        Log("weather: " e.Message)
        return
    }

    Go(stage, url) {
        job.stage := stage, job.t0 := A_TickCount
        job.req := WxReq(url)
        if !IsObject(job.req)
            Got(stage, false, "")
    }
    Next() {
        g := WX_GEO.Has(ck) ? WX_GEO[ck] : ""
        if !(IsObject(g) && (g.ok || A_TickCount - g.t < 600000))
            return Go("geo", "https://geocoding-api.open-meteo.com/v1/search?name=" nm "&count=10&language=en&format=json&countryCode=US")
        if !g.ok
            return Fin(false)
        f := WX_FC.Has(ck) ? WX_FC[ck] : ""
        if !(IsObject(f) && A_TickCount - f.t < (f.ok ? 10800000 : 600000))
            return Go("fc", "https://api.open-meteo.com/v1/forecast?latitude=" g.lat "&longitude=" g.lon
                . "&hourly=weather_code,temperature_2m,precipitation,snowfall,wind_gusts_10m&temperature_unit=fahrenheit&wind_speed_unit=mph&precipitation_unit=inch&timezone=auto&forecast_days=7")
        if !f.ok
            return Fin(false)
        if useAl {
            a := WX_AL.Has(ck) ? WX_AL[ck] : ""
            if !(IsObject(a) && A_TickCount - a.t < 1800000)
                return Go("al", "https://api.weather.gov/alerts/active?point=" g.lat "," g.lon)
        }
        Fin(true)
    }
    Got(stage, ok, txt) {
        job.req := ""
        if (stage = "geo") {
            r := ok ? WxParseGeo(txt, stAb) : ""
            WX_GEO[ck] := IsObject(r) ? {ok: true, t: A_TickCount, lat: r.lat, lon: r.lon} : {ok: false, t: A_TickCount}
            ok := IsObject(r)
        } else if (stage = "fc") {
            ok := ok && InStr(txt, '"hourly"')
            WX_FC[ck] := {ok: ok, t: A_TickCount, json: ok ? txt : ""}
        } else
            WX_AL[ck] := {ok: ok, t: A_TickCount, ev: ok ? WxParseAlert(txt) : ""}
        if !ok
            Log("weather: " stage " failed for " city)
        Next()
    }
    Fin(ok) {
        SetTimer(Poll, 0)
        job.stage := "done"
        if !ok
            return
        al := (useAl && WX_AL.Has(ck)) ? WX_AL[ck].ev : ""
        res := WxCompute(WX_FC[ck].json, tgt, label, al)
        if IsObject(res)
            try cb(res)
    }
    Poll() {
        try {
            if (A_TickCount - job.tAll > 10000) {          ; whole chain capped at 10 s
                SetTimer(Poll, 0)
                job.stage := "done"
                return
            }
            if (A_TickCount - job.t0 > 6000 || !IsObject(job.req))
                return Got(job.stage, false, "")
            d := WxDone(job.req)
            if (d = 0)
                return
            if (d = 1 && job.req.Status = 200)
                return Got(job.stage, true, job.req.ResponseText)
            Got(job.stage, false, "")
        } catch as e {
            SetTimer(Poll, 0)
            Log("weather: " e.Message)
        }
    }
}

; ---- call card auto miles + route line: OSRM public server, async like the weather ----
; Only the two cities' coordinates leave the PC (geocoded by Open-Meteo, cached in WX_GEO).
; Any failure = nothing changes (one line in the log). Cached per city pair for the session.
ROUTE_CACHE := Map()          ; "FROM|TO" -> {ok, t, mi, mins, pts}
RT_H := 104                   ; route picture height (logical px)

; Google polyline (precision 5) -> [[lat, lon], ...]
RtDecode(s) {
    pts := [], i := 1, n := StrLen(s), lat := 0, lon := 0
    while (i <= n) {
        for k in [1, 2] {
            sh := 0, res := 0
            Loop {
                if (i > n)
                    return pts
                b := Ord(SubStr(s, i, 1)) - 63, i++
                res |= (b & 0x1F) << sh
                sh += 5
                if (b < 0x20)
                    break
            }
            v := (res & 1) ? ~(res >> 1) : (res >> 1)
            if (k = 1)
                lat += v
            else
                lon += v
        }
        pts.Push([lat / 100000, lon / 100000])
    }
    return pts
}

; "CITY, ST" x2 -> cb(res) with {mi, mins, pts}, or cb("") when it failed. Returns the job (job.dead := true cancels), or "".
RouteFetch(from, to, cb) {
    try {
        c1 := Trim(RegExReplace(from, "\s+", " ")), c2 := Trim(RegExReplace(to, "\s+", " "))
        if !RegExMatch(c1, "i)^([^,]+),\s*([A-Z]{2})$", &m1) || !RegExMatch(c2, "i)^([^,]+),\s*([A-Z]{2})$", &m2)
            return ""
        cks := [StrUpper(c1), StrUpper(c2)], sts := [m1[2], m2[2]], nms := []
        for mm in [m1, m2]
            nms.Push(StrReplace(StrReplace(RegExReplace(mm[1], "[^A-Za-z .'-]", ""), " ", "%20"), "'", "%27"))
        rk := cks[1] "|" cks[2]
        if ROUTE_CACHE.Has(rk) {
            hit := ROUTE_CACHE[rk]
            if (hit.ok || A_TickCount - hit.t < 600000) {
                cb(hit.ok ? hit : "")
                return ""
            }
        }
        job := {t0: A_TickCount, tAll: A_TickCount, req: "", stage: "", dead: false}
        Next()
        if (job.stage != "done")
            SetTimer(Poll, 200)
        return job
    } catch as er {
        Log("route: " er.Message)
        return ""
    }

    Go(stage, url) {
        job.stage := stage, job.t0 := A_TickCount
        job.req := WxReq(url)
        if !IsObject(job.req)
            Got(stage, false, "")
    }
    Next() {
        loop 2 {
            gi := A_Index
            ga := WX_GEO.Has(cks[gi]) ? WX_GEO[cks[gi]] : ""
            if !(IsObject(ga) && (ga.ok || A_TickCount - ga.t < 600000))
                return Go("geo" gi, "https://geocoding-api.open-meteo.com/v1/search?name=" nms[gi] "&count=10&language=en&format=json&countryCode=US")
            if !ga.ok
                return Fin("", "geocode")
        }
        gb := WX_GEO[cks[1]], gc := WX_GEO[cks[2]]
        ; router.project-osrm.org is a public demo server (light use only): if routing stops working, suspect it first
        Go("route", "https://router.project-osrm.org/route/v1/driving/" gb.lon "," gb.lat ";" gc.lon "," gc.lat "?overview=simplified&geometries=polyline")
    }
    Got(stage, ok, txt) {
        job.req := ""
        if (SubStr(stage, 1, 3) = "geo") {
            gi2 := SubStr(stage, 4) + 0
            gr := ok ? WxParseGeo(txt, sts[gi2]) : ""
            WX_GEO[cks[gi2]] := IsObject(gr) ? {ok: true, t: A_TickCount, lat: gr.lat, lon: gr.lon} : {ok: false, t: A_TickCount}
            return IsObject(gr) ? Next() : Fin("", "geocode")
        }
        rres := ""
        if (ok && InStr(txt, '"code":"Ok"') && RegExMatch(txt, '"geometry":"((?:[^"\\]|\\.)*)"', &gm) && RegExMatch(txt, '"duration":([\d.]+),"distance":([\d.]+)', &dm)) {
            rpts := RtDecode(StrReplace(gm[1], "\\", "\"))
            if (rpts.Length >= 2)
                rres := {ok: true, t: A_TickCount, mi: Round(dm[2] / 1609.344), mins: Round(dm[1] / 60), pts: rpts}
        }
        Fin(rres, "route")
    }
    Fin(rres, why) {
        SetTimer(Poll, 0)
        job.stage := "done"
        if job.dead
            return
        ROUTE_CACHE[rk] := IsObject(rres) ? rres : {ok: false, t: A_TickCount}
        if !IsObject(rres)
            Log("  call card route: " why " failed (" cks[1] " -> " cks[2] ")")
        try cb(rres)
    }
    Poll() {
        try {
            if job.dead {
                SetTimer(Poll, 0)
                return
            }
            if (A_TickCount - job.tAll > 8000)               ; whole chain capped at 8 s
                return Fin("", "timeout")
            if (A_TickCount - job.t0 > 5000 || !IsObject(job.req))
                return Got(job.stage, false, "")
            pd := WxDone(job.req)
            if (pd = 0)
                return
            if (pd = 1 && job.req.Status = 200)
                return Got(job.stage, true, job.req.ResponseText)
            Got(job.stage, false, "")
        } catch as pe {
            SetTimer(Poll, 0)
            Log("route: " pe.Message)
        }
    }
}

; The route picture (wl x hl logical px) as an HBITMAP: the line, a start and an end dot, two city labels, "≈ mi · h:mm".
RouteBmp(wl, hl, pts, fromTxt, toTxt, sumTxt) {
    bg := UI_PANEL
    cv := GdipCanvas(wl, hl, bg), gfx := cv.gfx
    tx := {gfx: gfx, ff: 0, sf: []}, err := ""
    try {
        DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", gfx, "Float", cv.k, "Float", cv.k, "Int", 0)
        DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", gfx, "Int", 4)
        ff := 0
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI", "Ptr", 0, "Ptr*", &ff)
        tx.ff := ff
        Loop 3 {                                       ; left / centre / right, no wrap, "…" when too long
            sf := 0
            DllCall("gdiplus\GdipCreateStringFormat", "Int", 0x1000, "Int", 0, "Ptr*", &sf)
            DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", sf, "Int", A_Index - 1)
            DllCall("gdiplus\GdipSetStringFormatLineAlign", "Ptr", sf, "Int", 1)
            DllCall("gdiplus\GdipSetStringFormatTrimming", "Ptr", sf, "Int", 3)
            tx.sf.Push(sf)
        }
        argb := (hex, a := 255) => (a << 24) | Integer("0x" hex)
        pad := 12, topB := 20, botB := 20
        ; labels: start (left), end (right), summary (bottom centre)
        GdipShape(gfx, argb(UI_GOOD), pad, 7, 7, 7, "e")
        GdipTxt(tx, fromTxt, pad + 12, 3, wl / 2 - pad - 18, 15, UI_TEXT, 11, true)
        GdipShape(gfx, argb(UI_GOLD), wl - pad - 7, 7, 7, 7, "e")
        GdipTxt(tx, toTxt, wl / 2 + 6, 3, wl / 2 - pad - 18, 15, UI_TEXT, 11, true, 2)
        GdipTxt(tx, sumTxt, 0, hl - botB + 2, wl, 16, UI_DIM, 11, true, 1)
        ; the line: project lon by cos(lat), fit with the right aspect, centred
        la0 := 999, la1 := -999
        for p in pts
            la0 := Min(la0, p[1]), la1 := Max(la1, p[1])
        cl := Cos((la0 + la1) / 2 * 0.0174533)
        x0 := 1e9, x1 := -1e9, y0 := 1e9, y1 := -1e9
        for p in pts
            x0 := Min(x0, p[2] * cl), x1 := Max(x1, p[2] * cl), y0 := Min(y0, -p[1]), y1 := Max(y1, -p[1])
        aw := wl - 2 * pad - 8, ah := hl - topB - botB - 8
        sc := Min(aw / Max(x1 - x0, 1e-6), ah / Max(y1 - y0, 1e-6))
        ox := (wl - (x1 - x0) * sc) / 2, oy := topB + 4 + (ah - (y1 - y0) * sc) / 2
        buf := Buffer(8 * pts.Length)
        for i, p in pts
            NumPut("Float", ox + (p[2] * cl - x0) * sc, "Float", oy + (-p[1] - y0) * sc, buf, (i - 1) * 8)
        pen := 0
        DllCall("gdiplus\GdipCreatePen1", "UInt", argb(UI_ACCENT), "Float", 3, "Int", 2, "Ptr*", &pen)
        DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
        DllCall("gdiplus\GdipSetPenStartCap", "Ptr", pen, "Int", 2)
        DllCall("gdiplus\GdipSetPenEndCap", "Ptr", pen, "Int", 2)
        DllCall("gdiplus\GdipDrawLines", "Ptr", gfx, "Ptr", pen, "Ptr", buf, "Int", pts.Length)
        DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
        sx := NumGet(buf, 0, "Float"), sy := NumGet(buf, 4, "Float")
        ex := NumGet(buf, (pts.Length - 1) * 8, "Float"), ey := NumGet(buf, (pts.Length - 1) * 8 + 4, "Float")
        for dt in [[sx, sy, UI_GOOD], [ex, ey, UI_GOLD]] {      ; dot with a ring in the panel colour
            GdipShape(gfx, argb(bg), dt[1] - 6.5, dt[2] - 6.5, 13, 13, "e")
            GdipShape(gfx, argb(dt[3]), dt[1] - 4.5, dt[2] - 4.5, 9, 9, "e")
        }
    } catch as e
        err := e
    for sf in tx.sf
        DllCall("gdiplus\GdipDeleteStringFormat", "Ptr", sf)
    if tx.ff
        DllCall("gdiplus\GdipDeleteFontFamily", "Ptr", tx.ff)
    if err {
        DllCall("gdiplus\GdipDeleteGraphics", "Ptr", cv.gfx)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", cv.bmp)
        throw err
    }
    return GdipFinish(cv, bg)
}

CallCard(d) {
    st := {ok: false, state: d.status, team: d.team, reopen: false, details: false, eta: "", autoEta: "", inAuto: false
          , autoMi: "", inMi: false, rtKey: "", rtJob: "", rtPic: "", rtOn: false
          , origCity: Trim(d.HasProp("emptyCity") ? d.emptyCity : ""), origMiles: Trim(d.HasProp("dhMiles") ? d.dhMiles : "")}
    st.you := SameName(d.driver, d.contact) || (d.team && SameName(d.driver2, d.contact))
    W := 640, X := 24, TW := W - 2 * X, half := (TW - 16) // 2
    g := Gui("+AlwaysOnTop -MinimizeBox", "Call card  ·  Load " d.load)
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    topBar := g.AddText("x0 y0 w" W " h4 Background" UI_ACCENT)
    ; header: load + route, then the pickup appointment (delivery details are not shown)
    g.SetFont("s14 w700 c" UI_TEXT, "Segoe UI")
    g.AddText("x" X " y14 w200 +0xC", "Load " d.load)      ; narrow: the weather chips (top right) never overlap it
    for i, s in [["Pickup", d.pickup], ["Delivery", d.drop]] {
        g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
        g.AddText("x" X " y" (44 + (i - 1) * 20) " w66", s[1])
        g.SetFont("s9 w400 c" UI_TEXT, "Segoe UI")
        wd := ""                                            ; weekday of the appointment date: "Mon ", "Tue "...
        try {
            ct := CardTime(s[2].when)
            if (ct.date != "" && !RegExMatch(s[2].when, "i)\b(mon|tue|wed|thu|fri|sat|sun)(?:day|sday|nesday|rsday|urday|s|rs)?\b"))     ; already has a day name: no prefix
                wd := ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][Integer(FormatTime(ct.date, "WDay"))] " "
        }
        g.AddText("x" (X + 70) " y" (44 + (i - 1) * 20) " w" (TW - 70) " +0xC", (s[2].city != "" ? s[2].city : "—") "     " (s[2].when != "" ? wd s[2].when : "—"))
    }
    ; weather chips (top right, hidden until the forecast / alert arrives and is worth showing)
    g.SetFont("s8 w700 cFFFFFF", "Segoe UI")
    wxP := g.AddText("x" (X + TW - 200) " y6 w200 h18 Center +0x200 +0x80 Hidden Background2F6FB0", "")
    wxD := g.AddText("x" (X + TW - 200) " y26 w200 h18 Center +0x200 +0x80 Hidden Background2F6FB0", "")
    y := 90
    ; reminder chips: equipment, services, requirements, notes (only what's there)
    g.SetFont("s9 w600 cFFFFFF", "Segoe UI")
    chipX := X, chipN := 0, longs := []
    for i, v in [d.equipment, d.services, d.req, d.notes] {
        v := Trim(RegExReplace(v, "\s+", " "))
        if (v = "")
            continue
        if (i = 4 && StrLen(v) > 40)
            v := SubStr(v, 1, 40) "…"
        if (StrLen(v) > 45) {                         ; too long for a chip: its own wrapped line below
            longs.Push([["", "Services", "Requirements"][i], v])
            continue
        }
        cw := Min(TW, StrLen(v) * 7 + 16)
        if (chipX > X && chipX + cw > X + TW)
            chipX := X, y += 24
        g.AddText("x" chipX " y" y " w" cw " h20 Center +0x200 +0x80 Background" UI_ACCENT, v)
        chipX += cw + 6, chipN++
    }
    if chipN
        y += 28
    try for hl in HolidayCardLines(d)                 ; holiday today / yesterday at pickup or delivery
        longs.Push(["", hl])
    for lg in longs {                                 ; long services / requirements: full text, 2 lines
        g.SetFont("s9 w600 c" UI_GOLD, "Segoe UI")
        g.AddText("x" X " y" y " w" TW " h32", (lg[1] != "" ? lg[1] ": " : "") lg[2])
        y += 34
    }
    g.AddText("x" X " y" y " w" TW " h1 Background" UI_PANEL)
    y += 10
    edits := Map()
    ; carrier on Highway, carrier contact, driver + phone
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y" (y + 3) " w56", "Carrier")
    g.SetFont("s10 w700 c" UI_TEXT, "Segoe UI")
    g.AddText("x" (X + 60) " y" (y + 2) " w" (TW - 60 - 166) " h20 +0xC", (d.carrier != "" ? d.carrier : "—") (d.carrierId != "" ? "  ·  " d.carrierId : ""))
    g.SetFont("s9 w600 c" UI_TEXT, "Segoe UI")
    g.AddText("x" (X + TW - 160) " y" y " w70 h24 Center +0x200 Background" UI_PANEL, "Copy L#").OnEvent("Click", CopyLNum)
    g.AddText("x" (X + TW - 84) " y" y " w84 h24 Center +0x200 Background" UI_PANEL, "Highway ↗").OnEvent("Click", OpenHighway)
    y += 32
    bw2 := (TW - 90 - 12) // 2                            ; same x / widths as the driver + phone boxes below
    for j, f in [["cphone", "Carrier phone (who you called)"], ["cemail", "Carrier email"]] {
        cx := X + (j - 1) * (bw2 + 12)
        g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
        g.AddText("x" cx " y" y " w" bw2, f[2])
        v := d.HasProp(f[1]) ? d.%f[1]% : ""
        g.SetFont("s11 w400 c" UI_TEXT, "Segoe UI")
        e := g.AddEdit("x" cx " y" (y + 16) " w" bw2 " r1 -E0x200 Background" (v = "" ? "" UI_TODO "" : UI_PANEL), v)
        e.OnEvent("Change", Tint)
        edits[f[1]] := e
    }
    y += 50
    for r in (d.team ? [["driver", "Driver 1", "phone", "Phone 1"], ["driver2", "Driver 2", "phone2", "Phone 2"]] : [["driver", "Driver", "phone", "Phone"]]) {
        for j in [1, 3] {
            cx := X + (j - 1) // 2 * (bw2 + 12)
            g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
            g.AddText("x" cx " y" y " w" bw2, r[j + 1])
            v := d.HasProp(r[j]) ? d.%r[j]% : ""
            g.SetFont("s11 w400 c" UI_TEXT, "Segoe UI")
            e := g.AddEdit("x" cx " y" (y + 16) " w" bw2 " r1 -E0x200 Background" (v = "" ? "" UI_TODO "" : UI_PANEL), v)
            e.OnEvent("Change", Tint)
            edits[r[j]] := e
        }
        if (r[1] = "driver") {                            ; team switch: adds Driver 2 + Phone 2
            g.SetFont("s9 w600 c" UI_TEXT, "Segoe UI")
            g.AddText("x" (X + TW - 78) " y" (y + 16) " w78 h26 Center +0x200 Background" UI_PANEL, d.team ? "☑ Team" : "☐ Team").OnEvent("Click", TeamSwitch)
        }
        y += 50
    }
    ; 2 · ASK: empty truck info and ETA; empty boxes are yours to fill (orange tint)
    g.AddText("x" X " y" y " w" TW " h1 Background" UI_PANEL)
    y += 10
    fields := [["truck", "Truck #"], ["trailer", "Trailer #"], ["emptyCity", "Empty city, ST"]
             , ["emptyTime", "Empty time"], ["eta", "ETA (pickup)"], ["dhMiles", "Miles to pickup"]]
    for i, f in fields {
        col := Mod(i - 1, 2), row := (i - 1) // 2
        cx := X + col * (half + 16), ey := y + row * 54
        g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
        isDay := (f[1] = "emptyTime" || f[1] = "eta")
        fLbl := g.AddText("x" cx " y" ey " w" (f[1] = "dhMiles" ? half - 115 : f[1] = "emptyTime" ? 82 : f[1] = "eta" ? 66 : half), f[2])
        if (f[1] = "dhMiles")
            milesLbl := fLbl                              ; shows "≈ auto" while the miles are our estimate
        if isDay {                                        ; day buttons: set the date, keep the time
            g.SetFont("s8 w700 c" UI_ACCENT, "Segoe UI")
            if (f[1] = "emptyTime")                       ; "Now" link: current CT time
                g.AddText("x" (cx + 84) " y" ey " w32", "Now").OnEvent("Click", NowClick)
            else                                          ; "Calc ETA": empty time + miles at 50 mph
                g.AddText("x" (cx + 68) " y" ey " w52", "Calc ETA").OnEvent("Click", CalcEta)
            dx := cx + half - 164
            for lbl in [["Today", 40], ["Tomorrow", 58], ["Pickup day", 66]] {
                g.AddText("x" dx " y" ey " w" lbl[2], lbl[1]).OnEvent("Click", DayClick.Bind(f[1], lbl[1]))
                dx += lbl[2]
            }
            g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
        }
        v := d.HasProp(f[1]) ? d.%f[1]% : ""
        g.SetFont("s11 w400 c" UI_TEXT, "Segoe UI")
        e := g.AddEdit("x" cx " y" (ey + 16) " w" half " r1 -E0x200 Background" (v = "" ? "" UI_TODO "" : UI_PANEL), v)
        e.OnEvent("Change", Tint)
        if (f[1] = "emptyTime" || f[1] = "eta" || f[1] = "dhMiles" || f[1] = "emptyCity")
            e.OnEvent("Change", RuleCheck)                ; the 50 mi / hour check updates as you type
        if (f[1] = "emptyCity")
            e.OnEvent("Change", CityChanged)              ; new city: the old miles no longer apply
        if (f[1] = "emptyCity")
            e.OnEvent("Change", RouteSoon)                ; new city: auto miles + route line after you stop typing
        if (f[1] = "dhMiles")
            e.OnEvent("Change", MilesTyped)               ; typing over an estimate makes the miles yours
        if (f[1] = "eta")
            e.OnEvent("LoseFocus", EtaPlus)              ; "+2" -> now + 2 hours
        edits[f[1]] := e
        if (f[1] = "dhMiles") {                           ; Google Maps: empty city -> pickup
            g.SetFont("s8 w700 c" UI_ACCENT, "Segoe UI")
            g.AddText("x" (cx + half - 110) " y" ey " w110 Right", "Open map  ↗").OnEvent("Click", OpenMap)
        }
    }
    y += ((fields.Length + 1) // 2) * 54 + 2
    routeY := y                                           ; the route picture goes here when it arrives (everything below moves down)
    ; one result line: 50 mph check + pickup window check
    g.SetFont("s9 w600 c" UI_DIM, "Segoe UI")
    rule := g.AddText("x" X " y" y " w" (TW - 120) " h34", "")      ; wraps, up to 2 lines
    g.SetFont("s8 w700 c" UI_ACCENT, "Segoe UI")
    useEta := g.AddText("x" (X + TW - 110) " y" y " w110 h18 Right Hidden", "Use earliest")
    useEta.OnEvent("Click", UseRuleEta)
    y += 40
    ; status, then reply + copy note
    g.AddText("x" X " y" y " w" TW " h1 Background" UI_PANEL)
    y += 10
    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    g.AddText("x" X " y" y " w" TW " h34 Center +0x200 Background" UI_ACCENT, "Reply + copy note   (Enter)").OnEvent("Click", Compose)
    y += 42
    g.SetFont("s9 w400 c" UI_WARN "", "Segoe UI")
    note := g.AddText("x" X " y" y " w" TW " h18", "")
    y += 24
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y" y " w" TW, "Enter = reply + copy note  ·  Esc close  ·  Empty time Now / passed = on site")
    g.AddButton("x-200 y-200 w10 h10 Default").OnEvent("Click", Compose)
    g.OnEvent("Escape", (*) => (Grabbed(), g.Destroy()))
    g.OnEvent("Close", (*) => (Grabbed(), g.Destroy()))
    H := y + 36
    RuleCheck()
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", g.Hwnd, "UInt", 20, "Int*", 1, "UInt", 4)   ; dark title bar
    FrontScreen(&l, &t, &r, &b)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    x0 := Max(l, Min(r - sw, l + (r - l - sw) // 2)), y0 := Max(t, Min(b - sh, t + (b - t - sh) // 2))
    dh := g.Hwnd
    g.Show("x" x0 " y" y0 " w" W " h" H)
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    if (CFG["weather"] = "On") {                         ; weather chips: async, fills in when it arrives
        try WeatherFetch(d.pickup, WxShow.Bind(wxP, dh, "pickup"))
        try WeatherFetch(d.drop, WxShow.Bind(wxD, dh, "delivery"))
    }
    if (CFG["automiles"] = "On")                         ; auto miles + route line: background, fills in when it arrives
        SetTimer(RouteGo, -300)
    focusEdit := edits["eta"]                            ; first empty box, in call order
    for k in ["driver", "phone", "truck", "trailer", "emptyCity", "emptyTime", "eta"]
        if (Trim(edits[k].Value) = "") {
            focusEdit := edits[k]
            break
        }
    focusEdit.Focus()
    ModalWait(dh)
    if st.reopen {                                    ; team switched: same card with the other layout
        for f in ["driver", "phone", "driver2", "phone2", "truck", "trailer", "emptyCity", "emptyTime", "eta", "dhMiles", "cphone", "cemail"]
            if st.HasProp(f)
                d.%f% := st.%f%
        d.team := !d.team, d.status := st.state
        try IniWrite(d.team ? "1" : "0", INI_FILE, "call_" d.load, "team")
        return CallCard(d)
    }
    return st.ok ? st : ""

    TeamSwitch(*) {
        Grabbed()
        st.reopen := true
        g.Destroy()
    }

    Tint(ctl, *) {
        ctl.Opt("Background" (Trim(ctl.Value) = "" ? "" UI_TODO "" : UI_PANEL))
        ctl.Redraw()
    }
    ; Today / Tomorrow / Pickup day: rewrite the box as "MM/dd HH:mm" with that date and the box's time
    DayClick(field, kind, *) {
        info := ""
        try info := ApptInfo(d.pickup.when, d.pickup.city)
        pz := IsObject(info) ? info.zone : PlaceZone(d.pickup.city)
        if (pz = "")
            pz := "CT"
        if (kind = "Pickup day") {
            if !IsObject(info)
                return ShowNote("No pickup date on this load", UI_WARN)
            day := info.date
        } else {
            day := SubStr(ZoneNow(pz), 1, 8)
            if (kind = "Tomorrow")
                day := SubStr(DateAdd(day, 1, "Days"), 1, 8)
        }
        box := edits[field]
        c := CardTime(box.Value)
        if (field = "eta")
            st.autoEta := ""                              ; now the user's value, not our estimate
        dt := FormatTime(day "000000", "MM/dd/yyyy")      ; with the year: "Tomorrow" on Dec 31 is next year
        if (c.mins < 0) {                                 ; no time yet: write the date, you type the time
            box.Value := dt " "
            Tint(box)
            box.Focus()
            Send("{End}")
            return ShowNote("Now type the time", UI_WARN)
        }
        box.Value := dt " " Format("{:02}:{:02}", c.mins // 60, Mod(c.mins, 60))
        Tint(box)
        RuleCheck()
    }
    ; "Now" link: the empty time = the current time (CT) in the card's date format
    NowClick(*) {
        box := edits["emptyTime"]
        box.Value := NowStamp()
        Tint(box)
        RuleCheck()
    }
    ; "Calc ETA": empty time (or now) + miles at 50 mph (+ solo breaks) -> the ETA box
    CalcEta(*) {
        eTxt := Trim(edits["emptyTime"].Value)
        if (eTxt = "")
            eTxt := "now"
        tc := ""
        try tc := TripCheck(d, edits["emptyCity"].Value, eTxt, "", edits["dhMiles"].Value, st.team)
        eArg := IsObject(tc) && tc.eLocal != "" ? tc.eLocal : eTxt
        chk := DeadheadCheck(edits["dhMiles"].Value, eArg, "", st.team)
        if (chk.eta = "") {                              ; no miles / no empty time / over a day: show the check text
            rule.Value := chk.text
            return
        }
        st.autoEta := ""                                  ; now the user's value, not our estimate
        box := edits["eta"]
        box.Value := chk.eta
        Tint(box)
        RuleCheck()
    }
    ; Google Maps in your browser: empty city -> pickup (address if we have it).
    OpenMap(*) {
        from := Trim(edits["emptyCity"].Value)
        if (from = "")
            return ShowNote("Type the empty city first", UI_WARN)
        pu := d.pickup.addr != "" ? d.pickup.addr ", " d.pickup.city : d.pickup.city
        if (pu = "")
            return ShowNote("No pickup city on this load", UI_WARN)
        if SameCity(from, d.pickup.city) {              ; no route to draw: already there = 0 miles
            if (Trim(edits["dhMiles"].Value) = "") {
                edits["dhMiles"].Value := "0"
                Tint(edits["dhMiles"])
            }
            ShowNote("Same city as the pickup: no map needed, no drive time", UI_GOOD)
            Log("  call card map: same city, 0 miles")
            RuleCheck()
            return
        }
        url := "https://www.google.com/maps/dir/?api=1&travelmode=driving&origin=" UrlEnc(from) "&destination=" UrlEnc(pu)
        Log("  call card map: empty -> pickup")
        ; a Google Maps tab that's already open shows the OLD route: remember its title and skip it
        st.mapOld := ""
        try {
            if (hw := MapsWindow())
                st.mapOld := WinGetTitle("ahk_id " hw)
        }
        st.cardHw := g.Hwnd                             ; g.Hwnd throws once the card is closed: keep the number
        Run(url)
        note.Value := ""
        edits["dhMiles"].Focus()
        st.mapTicks := 0
        SetTimer(MapPoll, 500)                          ; read the miles back from the Google Maps tab
    }
    MapsWindow() => WinExist("Google Maps ahk_exe chrome.exe") || WinExist("Google Maps ahk_exe msedge.exe")
    ; Every 500 ms for up to 15 s: the first (fastest) route's miles from the Google Maps tab.
    MapPoll() {
        st.mapTicks += 1                                ; first, so the 15 s limit always counts
        if (!WinExist("ahk_id " st.cardHw) || st.mapTicks > 30) {
            SetTimer(MapPoll, 0)                        ; card closed meanwhile, or gave up
            if (st.mapTicks > 30 && WinExist("ahk_id " st.cardHw)) {
                try ShowNote("Couldn't read the miles - type them in", UI_WARN)
                Log("  call card map: couldn't read the miles")
            }
            return
        }
        root := 0, items := [], n := ""
        try {
            hw := MapsWindow()
            if (hw && WinGetTitle("ahk_id " hw) != st.mapOld) {
                static uia := 0
                if !uia
                    uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
                ComCall(6, uia, "ptr", hw, "ptr*", &root)
                for typ in [50020, 50000, 50007, 50026]
                    for it in UiaList(uia, root, typ)
                        items.Push(it)
                best := ""
                for it in items
                    if (RegExMatch(it.name, "i)\b(\d{1,3}(?:,\d{3})*|\d+)(?:\.\d+)?\s*(?:mi|miles)\b", &mm) && (!IsObject(best) || it.t < best.t))
                        best := it, n := StrReplace(mm[1], ",")
            }
        }                                               ; a failed read just waits for the next tick
        if root
            try ObjRelease(root)
        for it in items
            try ObjRelease(it.el)
        if (n = "")
            return
        SetTimer(MapPoll, 0)
        try {
            edits["dhMiles"].Value := n
            Tint(edits["dhMiles"])
            ShowNote("Miles from Google Maps: " n, UI_GOOD)
            Log("  call card map: read " n " miles from Google Maps")
            RuleCheck()
            WinActivate("ahk_id " st.cardHw)
        }
    }
    ; Empty city and miles belong together: a new city makes the old miles wrong.
    CityChanged(*) {
        city := Trim(edits["emptyCity"].Value), mi := Trim(edits["dhMiles"].Value)
        if (city != Trim(st.origCity) && ((mi = st.origMiles && st.origMiles != "") || (st.autoMi != "" && mi = st.autoMi))) {
            edits["dhMiles"].Value := ""
            MilesAuto(false)
            Tint(edits["dhMiles"])
            if (st.autoEta != "" && Trim(edits["eta"].Value) = st.autoEta) {
                edits["eta"].Value := ""
                st.autoEta := ""
                Tint(edits["eta"])
            }
            ShowNote(CFG["automiles"] = "On" ? "Empty city changed - working out the new miles" : "Empty city changed - open the map for the new miles", UI_WARN)
        } else if (city = Trim(st.origCity) && mi = "" && st.origMiles != "") {
            edits["dhMiles"].Value := st.origMiles
            Tint(edits["dhMiles"])
        }
        RuleCheck()
    }
    ; ---- auto miles + route line ----
    ; New empty city: the old route is gone at once, the new one is looked up after you stop typing.
    RouteSoon(*) {
        if (CFG["automiles"] != "On")
            return
        if (st.rtJob != "")
            try st.rtJob.dead := true
        st.rtJob := "", st.rtKey := ""
        RouteShow()
        SetTimer(RouteGo, -800)
    }
    ; Marks the miles box as our estimate (italic accent + "≈ auto" on the label) or as yours again.
    MilesAuto(on, val := "") {
        try {
            edits["dhMiles"].SetFont(on ? "norm s11 italic c" UI_ACCENT : "norm s11 c" UI_TEXT, "Segoe UI")
            edits["dhMiles"].Redraw()
            milesLbl.Value := on ? "Miles to pickup  ≈ auto" : "Miles to pickup"
        }
        st.autoMi := on ? val : ""
    }
    MilesTyped(*) {
        if (st.inMi || st.autoMi = "")
            return
        if (Trim(edits["dhMiles"].Value) != st.autoMi)
            MilesAuto(false)
    }
    RouteSetMiles(n) {
        st.inMi := true
        try {
            edits["dhMiles"].Value := n
            Tint(edits["dhMiles"])
            MilesAuto(true, String(n))
        }
        st.inMi := false
        RuleCheck()                                       ; the ETA estimate follows the miles
    }
    RouteGo() {
        if (CFG["automiles"] != "On" || !WinExist("ahk_id " dh))
            return
        try {
            rtFrom := Trim(edits["emptyCity"].Value), rtTo := Trim(d.pickup.city), rtMi := Trim(edits["dhMiles"].Value)
            if (st.rtJob != "")
                try st.rtJob.dead := true
            st.rtJob := ""
            if !(rtMi = "" || (st.autoMi != "" && rtMi = st.autoMi))
                return                                    ; the miles are yours: leave them alone
            if (rtFrom = "" || rtTo = "")
                return RouteShow()
            if SameCity(rtFrom, rtTo) {                   ; already there: 0 miles, no map
                RouteShow()
                if (rtMi = "") {
                    RouteSetMiles(0)
                    ShowNote("Same city as the pickup: 0 miles", UI_GOOD)
                }
                return
            }
            if !(RegExMatch(rtFrom, "i)^[^,]+,\s*[A-Z]{2}$") && RegExMatch(rtTo, "i)^[^,]+,\s*[A-Z]{2}$"))
                return RouteShow()
            st.rtKey := StrUpper(rtFrom) "|" StrUpper(rtTo)
            st.rtJob := RouteFetch(rtFrom, rtTo, RouteArrived.Bind(st.rtKey, rtFrom, rtTo))
        } catch as rtErr
            Log("route: " rtErr.Message)
    }
    ; The answer: fill the miles (as an estimate) and draw the line. Ignored if the card closed,
    ; the city changed again, or you typed your own miles meanwhile.
    RouteArrived(key, rtF, rtT, res) {
        if (key != st.rtKey || !WinExist("ahk_id " dh) || !IsObject(res))
            return
        try {
            cur2 := Trim(edits["dhMiles"].Value)
            if !(cur2 = "" || (st.autoMi != "" && cur2 = st.autoMi))
                return
            RouteSetMiles(res.mi)
            RouteShow(res, rtF, rtT)
            Log("  call card route: " res.mi " mi, " res.mins " min")
        } catch as rtErr
            Log("route: " rtErr.Message)
    }
    ; Shows (or, with no result, hides) the route picture; the rows below move down / up and the card grows / shrinks.
    RouteShow(res := "", rtF := "", rtT := "") {
        try {
            if IsObject(res) {
                sumTxt := "≈ " res.mi " mi  ·  " (res.mins // 60) ":" Format("{:02}", Mod(res.mins, 60))
                hbm := RouteBmp(TW, RT_H, res.pts, "Empty: " rtF, "Pickup: " rtT, sumTxt)
                if !hbm
                    return
                if !IsObject(st.rtPic) {
                    RouteShift(true)
                    st.rtPic := g.AddPicture("x" X " y" routeY " w" TW " h" RT_H, "HBITMAP:" hbm)
                    st.rtOn := true
                } else {
                    if !st.rtOn {
                        RouteShift(true)
                        st.rtPic.Visible := true
                        st.rtOn := true
                    }
                    old := 0
                    try old := SendMessage(0x172, 0, hbm, st.rtPic.Hwnd)      ; STM_SETIMAGE: free the one it hands back
                    if (old && old != hbm)
                        DllCall("DeleteObject", "Ptr", old)
                    cur3 := 0
                    try cur3 := SendMessage(0x173, 0, 0, st.rtPic.Hwnd)       ; STM_GETIMAGE
                    if (cur3 != hbm)
                        DllCall("DeleteObject", "Ptr", hbm)
                }
            } else if st.rtOn {
                st.rtPic.Visible := false
                RouteShift(false)
                st.rtOn := false
            }
        } catch as rtErr
            Log("route: " rtErr.Message)
    }
    ; Moves every control from the route row down (or back up) and resizes the card to match.
    RouteShift(down) {
        topBar.GetPos(, , &bw)
        k2 := bw / W                                      ; GetPos / Move units per logical px (1 at 100%)
        dy := Round((RT_H + 8) * k2) * (down ? 1 : -1)
        lim := Round(routeY * k2) - 1
        for rtHw, rtCtl in g {
            if (IsObject(st.rtPic) && rtHw = st.rtPic.Hwnd)
                continue
            rtCtl.GetPos(, &cy)
            if (cy >= lim)
                rtCtl.Move(, cy + dy)
        }
        H += (RT_H + 8) * (down ? 1 : -1)
        g.Show("w" W " h" H " NA")
        try {                                             ; grown past the bottom of the screen: move it up (screen pixels)
            FrontScreen(&rl, &rt, &rr, &rb)
            WinGetPos(&rwx, &rwy, , &rwh, "ahk_id " dh)
            if (rwy + rwh > rb)
                WinMove(rwx, Max(rt, rb - rwh), , , "ahk_id " dh)
        }
        if THEME_GLASS
            try GlassApply(dh)                            ; the see-through picture follows the new size
    }

    ; Our rule: a driver covers 50 miles per hour. Miles / 50 = hours needed;
    ; that has to match the time between empty and the ETA, or we check why.
    RuleCheck(*) {
        tc := ""
        cur := Trim(edits["eta"].Value)
        isAuto := (st.autoEta != "" && cur = st.autoEta)       ; the ETA box still holds our estimate
        ; an estimate is re-worked from empty time + miles (as if the box were empty)
        try tc := TripCheck(d, edits["emptyCity"].Value, edits["emptyTime"].Value, isAuto ? "" : edits["eta"].Value
                          , edits["dhMiles"].Value, st.team)
        if (IsObject(tc) && !st.inAuto) {
            ; fill an empty box once; if you delete our estimate it stays empty
            if (tc.estEta != "" && ((cur = "" && st.autoEta = "") || isAuto) && tc.estEta != cur) {
                st.inAuto := true                               ; setting the box fires its Change event too
                st.autoEta := tc.estEta
                edits["eta"].Value := tc.estEta
                Tint(edits["eta"])
                try RuleCheck()
                st.inAuto := false
                return
            } else if (tc.estEta = "" && isAuto) {              ; the estimate no longer has a basis
                st.inAuto := true
                st.autoEta := ""
                edits["eta"].Value := ""
                Tint(edits["eta"])
                try RuleCheck()
                st.inAuto := false
                return
            }
        }
        ; 50 mph line: same dates and zone as the trip check when it could work them out
        eArg := IsObject(tc) && tc.eLocal != "" ? tc.eLocal : edits["emptyTime"].Value
        tArg := IsObject(tc) && tc.etaLocal != "" ? tc.etaLocal : edits["eta"].Value
        chk := DeadheadCheck(edits["dhMiles"].Value, eArg, tArg, st.team)
        try {
            ; one line: the arrival time, with a notice when something is wrong
            showEarliest := false
            st.ruleEta := ""
            miTxt := RegExReplace(edits["dhMiles"].Value, "[^\d.]")
            if (miTxt != "" && IsNumber(miTxt) && miTxt > 3000)  ; e.g. "205" + "700" typed onto it
                msg := "⚠ " Round(miTxt) " mi to pickup? Check the miles", col := UI_WARN
            else if (!IsObject(tc) || tc.arrTxt = "")
                msg := "Type the ETA, or the empty time + miles", col := UI_DIM
            else {
                base := "Arrives " tc.arrTxt (isAuto ? "  (estimate)" : "")
                if (!isAuto && chk.level = "bad") {
                    msg := "✗ " base "  ·  too soon for " tc.miles " mi, earliest " tc.soonestTxt, col := UI_BAD
                    if (tc.soonestHM != "")
                        st.ruleEta := tc.soonestHM, showEarliest := true
                } else if (tc.late > 0)
                    msg := "✗ " base "  ·  late, window closes " tc.closeTxt ", ask for " tc.askTxt, col := UI_BAD
                else if (!isAuto && chk.level = "warn")
                    msg := "⚠ " base "  ·  slow for " tc.miles " mi, ask why", col := UI_WARN
                else
                    msg := "✓ " base (tc.early >= 120 ? "  ·  " HrsMin(tc.early) " before the window opens" : ""), col := UI_GOOD
            }
            ; odd pickup date: a heads-up on its own line, the arrival result stays visible
            if (IsObject(tc) && (tc.puPast || tc.puFar)) {
                msg := "⚠ Pickup is on " tc.puDayTxt ", check the load`n" msg
                if (col = UI_GOOD || col = UI_DIM)
                    col := UI_WARN
            }
            rule.Opt("c" col)
            rule.Value := msg
            useEta.Visible := showEarliest
        } catch as err
            Log("  trip check: " err.Message)
    }
    ; "+2" in the ETA box -> now + 2 hours, in the pickup's time zone
    EtaPlus(ctl, *) {
        if !RegExMatch(ctl.Value, "^\s*\+\s*(\d+(?:\.\d+)?)\s*h?\s*$", &m)
            return
        zone := ""
        try {
            z := ApptInfo(d.pickup.when, d.pickup.city)
            if IsObject(z)
                zone := z.zone
        }
        if (zone = "")
            zone := PlaceZone(d.pickup.city)
        if (zone = "")
            zone := "CT"
        try {
            now := ZoneNow(zone), t := DateAdd(now, Round(m[1] * 60), "Minutes")
            ; past midnight: add the date, or it reads as earlier today
            ctl.Value := (SubStr(t, 1, 8) != SubStr(now, 1, 8) ? FormatTime(t, "MM/dd") " " : "") FormatTime(t, "HH:mm")
        } catch
            return
        Tint(ctl)
        RuleCheck()
    }
    CopyLNum(*) {
        if (d.carrierId = "")
            return ShowNote("No L# on this load", UI_WARN)
        A_Clipboard := d.carrierId
        ShowNote("L# copied", UI_GOOD)
    }
    OpenHighway(*) {
        if (d.carrier != "")
            A_Clipboard := d.carrier
        ; new tab in the same browser Front runs in (Edge), not the default browser
        exe := ""
        try exe := WinGetProcessPath("ahk_id " ((IsSet(EDGE_WIN) && EDGE_WIN && WinExist("ahk_id " EDGE_WIN)) ? EDGE_WIN : WinExist("ahk_exe msedge.exe")))
        if (exe = "" || !RegExMatch(exe, "i)\\(msedge|chrome|firefox|brave)\.exe$"))
            exe := "msedge.exe"
        try Run('"' exe '" "' HIGHWAY_URL '"')
        catch {
            try Run(HIGHWAY_URL)
            catch
                return ShowNote("Couldn't open Highway", UI_WARN)
        }
        ShowNote(d.carrier != "" ? "Carrier name copied - paste it into Highway's search" : "No carrier name on this load", d.carrier != "" ? UI_GOOD : UI_WARN)
    }
    ShowNote(txt, col) {
        note.Opt("c" col)
        note.Value := txt
        SetTimer(ClearNote, -2500)
    }
    UseRuleEta(*) {
        if (st.HasProp("ruleEta") && st.ruleEta != "") {
            edits["eta"].Value := st.ruleEta
            Tint(edits["eta"])
            RuleCheck()
        }
    }
    Grabbed() {
        try EtaPlus(edits["eta"])                     ; "+2" + Enter: convert it before saving
        for k, e in edits
            st.%k% := Trim(e.Value)
        st.state := CardState(st.emptyTime, st.emptyCity)   ; Now / time already passed = on site, later or blank = Booked
        if IsNowTxt(st.emptyTime)
            st.emptyTime := NowStamp()                ; "now" -> the real time, for the note and for Fill
        st.phone := NicePhone(st.phone)
        st.cphone := NicePhone(st.cphone)
        if st.HasProp("phone2")
            st.phone2 := NicePhone(st.phone2)
        SaveCall(d, st)                               ; never lose what was typed
    }
    Compose(*) {
        Grabbed()
        st.ok := true
        g.Destroy()
    }
    ClearNote() {
        try {                                         ; the card may be closed by now
            note.Opt("c" UI_WARN "")
            note.Value := ""
        }
    }
}

; Saves the call card: per load (so reopening the card keeps it) and as
; "the last call" for Fill our system (Ctrl+Alt+V).
SaveCall(d, c) {
    try {
        for f in ["driver", "phone", "driver2", "phone2", "truck", "trailer", "emptyCity", "emptyTime", "eta", "dhMiles", "cphone", "cemail"] {
            v := c.HasProp(f) ? c.%f% : d.HasProp(f) ? d.%f% : ""
            if (f = "emptyTime" && IsNowTxt(v))
                v := NowStamp()                          ; "now" becomes the real time when saved
            if (d.load != "")
                IniWrite(v, INI_FILE, "call_" d.load, f)
            IniWrite(v, INI_FILE, "lastcall", f)
        }
        if (d.load != "")
            IniWrite(A_Now, INI_FILE, "call_" d.load, "saved")
        IniWrite(d.load, INI_FILE, "lastcall", "load")
        IniWrite(c.HasProp("state") ? c.state : d.status, INI_FILE, "lastcall", "state")       ; "on site" = checked in, driver empty
        IniWrite(d.HasProp("equipment") ? d.equipment : "", INI_FILE, "lastcall", "equipment")
        IniWrite((c.HasProp("team") ? c.team : d.team) ? "1" : "0", INI_FILE, "lastcall", "team")
        IniWrite(StrReplace(CallNote(d, c), "`r`n", "\n"), INI_FILE, "lastcall", "note")
    }
}

; Removes call cards (call_<load> sections) not saved for over 30 days.
; Cards from before the "saved" stamp existed get one now: 30 more days.
PruneCalls() {
    n := 0, secs := ""
    try secs := IniRead(INI_FILE)                       ; no settings file yet (first start): nothing to do
    for sec in StrSplit(secs, "`n", "`r") {
        if (SubStr(sec, 1, 5) != "call_")
            continue
        try {                                           ; one bad entry mustn't stop the rest
            saved := IniRead(INI_FILE, sec, "saved", "")
            if (saved = "" || !IsTime(saved))           ; missing or garbled: 30 days from now
                IniWrite(A_Now, INI_FILE, sec, "saved")
            else if (DateDiff(A_Now, saved, "Days") > 30) {
                IniDelete(INI_FILE, sec)
                n++
            }
        }
    }
    if (n > 0)
        Log("pruned " n " old call card(s)")
}

; =====================================================================
;  FILL OUR SYSTEM  (Ctrl+Alt+V, works in any window)
;  Two paths, from the last call card:
;  Driver empty (card state "on site": empty time Now or already passed): goes straight to Updates (key 4), no Carrier
;     Information edit. Update Type = Status Update - Checked In,
;     ticks Driver Empty, Contact Method = Phone, Contact Person, empty date /
;     time / city, Additional Information = note.
;     Always ticks Same as Booked Information, waits for the form to autofill, then
;     checks driver, phone, tractor, trailer and equipment against the card and
;     fixes only the ones that differ (all of them if the tick didn't work).
;     Also ticks the "confirmed special services" box, and scrolls down to the
;     driver fields and Additional Information (offscreen boxes can't be found).
;  Otherwise (Carrier Information tab open): EDIT, Driver 1 Name / Phone,
;     Tractor and Trailer (each box found by its label); asks you, then SAVE.
;     Then key 4 (Updates), Update Type = Update Requested, Contact Method =
;     Phone, Contact Person = Dispatcher, Current Status, Additional
;     Information = the note.
;  The update itself is left for you to check and Save.
; =====================================================================
FillSystem() {
    c := Map()
    for f in ["load", "driver", "phone", "driver2", "phone2", "team", "truck", "trailer", "note", "state", "emptyCity", "emptyTime", "equipment"]
        c[f] := IniRead(INI_FILE, "lastcall", f, "")
    if (c["team"] != "1")
        c["driver2"] := "", c["phone2"] := ""
    if (c["driver"] c["phone"] c["truck"] c["trailer"] = "")
        return Popup("Nothing to fill", "Fill in a call card first (Ctrl+Alt+C on the booked email).")
    KeyWait("Ctrl", "T1"), KeyWait("Alt", "T1"), KeyWait("Shift", "T1"), KeyWait("v", "T1")
    if (RegExMatch(c["driver"], "^[\d\s()+\-.]{7,}$") && c["phone"] = "")   ; a phone number in the name: swap
        c["phone"] := c["driver"], c["driver"] := ""
    else if RegExMatch(c["driver"], "^[\d\s()+\-.]{7,}$")
        c["driver"] := ""
    Log("fill: card has driver " (c["driver"] != "" ? "yes" : "no") ", phone " (c["phone"] != "" ? "yes" : "no") ", truck " (c["truck"] != "" ? "yes" : "no") ", trailer " (c["trailer"] != "" ? "yes" : "no"))
    phone := RegExReplace(c["phone"], "\D")
    if (StrLen(phone) = 11 && SubStr(phone, 1, 1) = "1")
        phone := SubStr(phone, 2)
    if (StrLen(phone) = 10)
        phone := SubStr(phone, 1, 3) "-" SubStr(phone, 4, 3) "-" SubStr(phone, 7)    ; 000-000-0000 like the form
    phone2 := RegExReplace(c["phone2"], "\D")
    if (StrLen(phone2) = 11 && SubStr(phone2, 1, 1) = "1")
        phone2 := SubStr(phone2, 2)
    if (StrLen(phone2) = 10)
        phone2 := SubStr(phone2, 1, 3) "-" SubStr(phone2, 4, 3) "-" SubStr(phone2, 7)
    note := StrReplace(c["note"], "\n", " ")
    A_Clipboard := StrReplace(c["note"], "\n", "`r`n")
    Stat("fill")
    FillList().Length := 0                                     ; result card: one [field, ok] per step
    changed := []
    Log("== fill our system, load " c["load"])

    ; 1) Carrier Information tab: EDIT, then each box is found by its label
    ;    (the box is right under its label) and typed into
    empty := (c["state"] = "on site")                          ; checked in: nothing to save on Carrier Information
    if !empty {
        if !UiaClickWait("i)^\s*edit\s*$", [50000, 50005, 50020], "", 1500)
            return FillStop("Couldn't find EDIT under Driver Information. Open the Carrier Information tab first.")
        if !WaitBox("i)^Driver\s*1\s*Name\b", 3000)          ; the boxes are there: go (no fixed wait)
            Sleep(400)
        ; each box: wait for it, read it, skip if right, else type, read back, retry once
        bad := ""
        for sp in [["i)^Driver\s*1\s*Name\b", c["driver"], "text", "Driver 1 Name"], ["i)^Driver\s*1\s*Phone\b", phone, "phone", "Driver 1 Phone"]
                 , ["i)^Driver\s*2\s*Name\b", c["driver2"], "text", "Driver 2 Name"], ["i)^Driver\s*2\s*Phone\b", phone2, "phone", "Driver 2 Phone"]
                 , ["i)^Tractor\s*Number\b", c["truck"], "text", "Tractor Number"], ["i)^Trailer\s*Number\b", c["trailer"], "text", "Trailer Number"]]
            if !FormCheckFill(sp[1], sp[2], sp[3], sp[4], false, changed) {
                if InStr(sp[4], "Driver 2")              ; no Driver 2 box on this page: carry on, tell you at the end
                    missed2 := true
                else
                    bad .= (bad = "" ? "" : ", ") sp[4]
            }
        if (bad != "")
            return FillStop("Couldn't fill " bad ". Nothing saved.")
        page := WinExist("A")
        ans := MsgBox((IsSet(missed2) ? "Couldn't find the Driver 2 boxes - add driver 2 yourself.`n`n" : "") "Driver info is filled in. Check it on the page.`n`nYes = Save, then fill the update`nNo = stop here (nothing saved)"
            , "Fill our system - load " c["load"], "YesNo Iconi 0x40000")
        try WinActivate("ahk_id " page)
        Sleep(300)
        if (ans != "Yes")
            return FillStop("Stopped before saving. The note is copied.")
        if !UiaClickWait("i)^save$", [50000], "", 1500)
            return FillStop("Filled, but couldn't find SAVE. Press Save yourself.")
        Sleep(700)                                             ; let it save before switching tabs
    }
    pre := empty ? "" : "Saved. "

    ; 2) Updates (key 4). Two kinds:
    ;    driver is empty (card state "on site") -> Status Update - Checked In,
    ;        ticks Driver Empty and Same as Booked Information, Phone, empty date / time / city, driver info, additional information
    ;    otherwise -> Update Requested, Phone, Dispatcher, Current Status = Awaiting Response
    Send("4")
    if !WaitLabel("i)^Update\s*Type", 2500) {                ; tab didn't open yet: one more press
        Send("4")
        if !WaitLabel("i)^Update\s*Type", 3000)
            return FillStop(pre "Couldn't find Update Type on the Updates tab - the note is copied.")
    }
    sameBooked := false
    if empty {
        ; -1 = couldn't open / pick at all: stop. 0 = picked but the read-back disagrees: carry on, card says so
        if (FillDrop("i)^Update\s*Type", "i)Status\s*Update.*Checked\s*In|^Checked\s*In$", "Update Type") = -1)
            return FillStop(pre "Couldn't set Update Type to 'Status Update - Checked In' - the note is copied.")
        Sleep(600)                                             ; let Front re-render after the pick
        Sleep(800)                                             ; the checkboxes show up after the pick
        ; Driver Empty checkbox (shows up after the pick)
        FillCheck("i)^Drivers?['’]?s?\s*Empty$", "Driver Empty")
        Sleep(300)
        sameBooked := (FillCheck("i)Same\s*as\s*Booked", "Same as Booked Information") = 1)   ; always ticked: the form autofills, we check it below
        Sleep(300)                                             ; (not ticked for sure: every driver field is filled)
    } else {
        if (FillDrop("i)^Update\s*Type", "i)^Update\s*Requested$", "Update Type") = -1)
            return FillStop(pre "Couldn't set Update Type to 'Update Requested' - the note is copied.")
        Sleep(600)
    }

    ; 3) Contact Method = Phone (both kinds)
    FillDrop("i)^Contact\s*Method", "i)^Phone$", "Contact Method", "Phone")

    if empty {
        ; 4a) everything else: contact person, when / where empty, driver info
        when := EmptyWhen(c["emptyTime"])
        FormCheckFill("i)^Contact\s*Person", "Dispatcher", "text", "Contact Person", false, changed)
        FormCheckFill("i)^(Empty\s*)?Date\b", when.date, "date", "Empty Date", false, changed)
        FormCheckFill("i)^(Empty\s*)?Time\b", when.time, "time", "Empty Time", false, changed)
        ; Empty City is a type-ahead box: type it, wait, then pick the suggestion from the list
        if (c["emptyCity"] != "")
            FillCity("i)^Empty\s*(City|Location)", c["emptyCity"], "Empty City")
        ; "I have confirmed the special services" box under the empty date / time: always ticked
        FillCheck("i)confirm.*special\s*services|special\s*services.*confirm", "Confirmed special services", true)
        Sleep(300)
        ; Same as Booked autofilled driver, phone, tractor, trailer, equipment: give it time,
        ; then check each against the card and only fix the ones that differ
        ; (everything is filled when the Same as Booked tick didn't work)
        Sleep(1800)
        FormCheckFill("i)^Driver\s*1?\s*Name\b", c["driver"], "text", "Driver 1 Name", !sameBooked, changed)
        FormCheckFill("i)^Driver\s*1?\s*Phone\b", phone, "phone", "Driver 1 Phone", !sameBooked, changed)
        if (c["team"] = "1") {
            FormCheckFill("i)^Driver\s*2\s*Name\b", c["driver2"], "text", "Driver 2 Name", !sameBooked, changed)
            FormCheckFill("i)^Driver\s*2\s*Phone\b", phone2, "phone", "Driver 2 Phone", !sameBooked, changed)
        }
        FormCheckFill("i)^Tractor\s*Number\b", c["truck"], "text", "Tractor Number", !sameBooked, changed)
        FormCheckFill("i)^Trailer\s*Number\b", c["trailer"], "text", "Trailer Number", !sameBooked, changed)
        FormCheckFill("i)^Equipment", c["equipment"], "equip", "Equipment", !sameBooked, changed)
        chTxt := ""
        for nm in changed
            chTxt .= (chTxt = "" ? "" : ", ") nm
        Log("fill: fields changed after Same as Booked: " (chTxt = "" ? "none" : chTxt))
        ; (Flag Load: skipped on purpose)
    } else {
        FormCheckFill("i)^Contact\s*Person", "Dispatcher", "text", "Contact Person", false, changed)
        ; 4b) Current Status: No Answer -> Awaiting Response
        FillDrop("i)^Current\s*Status", "i)^Awaiting\s*Response$", "Current Status", "Awaiting")
    }
    ; Additional Information is at the bottom of the form (FormCheckFill scrolls to it first)
    FormCheckFill("i)^Additional\s*Information", note, "note", "Additional Information", false, changed)
    msg :=(empty ? "Driver empty update filled in." : "Update requested filled in.") " Check it and press Save."
    lst := ""
    for it in FillList()
        if !it[2]
            lst .= (lst = "" ? "" : ", ") it[1]
    if (lst != "")
        msg .= "`nFill yourself: " lst
    Log("fill: " msg)
    try TrayTip(msg, "Load " c["load"], (lst != "" ? "Iconw" : "Iconi") " Mute")
    FillCard(msg)
}

; ---------- fast + steady form filling ----------
; Waits only as long as the page needs: checks every ~0.1 s, goes the moment it's ready.
WaitLabel(rx, ms := 3000) => WaitUia(rx, [50020], ms)
WaitBox(rx, ms := 3000) => WaitUia(rx, [50020, 50004, 50003], ms)
WaitUia(rx, types, ms) {
    static uia := 0
    end := A_TickCount + ms
    Loop {
        try {
            if !uia
                uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
            root := 0, found := false
            ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
            for typ in types
                for it in UiaList(uia, root, typ) {
                    if (!found && RegExMatch(it.name, rx))
                        found := true
                    ObjRelease(it.el)
                }
            ObjRelease(root)
            if found
                return true
        }
        if (A_TickCount > end)
            return false
        Sleep(100)
    }
}
; Clicks something as soon as it shows up (dropdown options appear a moment after opening).
UiaClickWait(rx, types, where := "", ms := 2000) {
    end := A_TickCount + ms
    Loop {
        if UiaClick(rx, types, where)
            return true
        if (A_TickCount > end)
            return false
        Sleep(100)
    }
}

; Fills several boxes from ONE look at the page (looking once per box is what
; made it slow). Each box: cursor in it, checked, then typed - long text is
; pasted. A box it can't place goes the careful way (TypeUnder). Returns the
; labels it couldn't fill.
FormFillMany(fields) {
    static uia := 0
    todo := [], missed := []
    for f in fields
        if (f[2] != "")
            todo.Push(f)
    if !todo.Length
        return missed
    labels := [], boxes := []
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        root := 0
        ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
        for typ in [50020, 50026, 50025]                     ; labels
            for it in UiaList(uia, root, typ)
                labels.Push(it)
        for typ in [50004, 50003, 50030]                     ; boxes
            for it in UiaList(uia, root, typ)
                boxes.Push(it)
        ObjRelease(root)
    }
    k := A_ScreenDPI / 96
    for f in todo {
        t0 := A_TickCount                                    ; ms per box in the log: shows what's slow
        bx := FormFindBox(labels, boxes, f[1], k)
        if (IsObject(bx) && FormFillBox(bx, f[2])) {
            Log("fill: " f[1] " -> typed (fast, " (A_TickCount - t0) " ms)")
            continue
        }
        if !TypeUnder(f[1], f[2])                            ; fallback: look again, carefully
            missed.Push(f[1])
        Log("fill: " f[1] " -> careful way (" (A_TickCount - t0) " ms)")
    }
    for l in labels
        try ObjRelease(l.el)
    for b in boxes
        try ObjRelease(b.el)
    return missed
}
; The box for a label: one named like it, else the one right under the label.
FormFindBox(labels, boxes, rx, k) {
    for b in boxes
        if RegExMatch(b.name, rx)
            return b
    lab := ""
    for l in labels
        if RegExMatch(l.name, rx) {
            lab := l
            break
        }
    if !IsObject(lab)
        return ""
    best := "", gapBest := 99999
    for b in boxes {
        gap := b.t - lab.b
        if (gap >= -6 && gap < 120 * k && Abs(b.l - lab.l) < 80 * k && gap < gapBest)
            best := b, gapBest := gap
    }
    return best
}
; Puts the cursor in that box, makes sure it's really there, types / pastes.
; Focuses the box directly first and only clicks if that didn't work: a click
; can land on the browser's autofill list (it covers the boxes below the one you
; just typed in) and pick a saved name/phone instead.
FormFillBox(b, text) {
    try ComCall(3, b.el)                                     ; SetFocus
    ok := FormBoxFocused(b, 4)                               ; up to ~0.2 s
    if !ok {
        x := (b.l + b.r) // 2, y := (b.t + b.b) // 2
        mx := CursorX(), my := CursorY()
        DllCall("SetCursorPos", "Int", x, "Int", y), Sleep(20), Click()
        DllCall("SetCursorPos", "Int", mx, "Int", my)
        ok := FormBoxFocused(b, 6)                           ; up to ~0.3 s for the cursor to land
    }
    if !ok
        return false
    Send("^a")
    if (StrLen(text) > 20) {                                 ; long text: paste (typing it is slow)
        keep := ClipboardAll()
        A_Clipboard := text
        ClipWait(1)
        Send("^v")
        Sleep(120)
        A_Clipboard := keep
    } else
        SendText(text)
    Sleep(60)
    return true
}
; Is the cursor in box b? Checks every 50 ms, up to n times.
FormBoxFocused(b, n) {
    Loop n {
        Sleep(50)
        kf := 0
        try ComCall(26, b.el, "int*", &kf)                   ; HasKeyboardFocus
        fr := FocusedRect()
        if (kf || (IsObject(fr) && Abs(fr.l - b.l) < 4 && Abs(fr.t - b.t) < 4))
            return true
    }
    return false
}

; ---------- check a form box against the card, fix it only if it differs ----------
; Scrolls to the box, reads what the form shows (after Same as Booked autofilled it),
; and types (or picks, for kind "equip") the card value when it is non-blank and
; different. force = skip the check and fill. Field names (no values) go to changed.
; READ -> FILL -> CHECK for one text box (kinds: text, phone, date, time, note, equip):
; waits for the box, scrolls to it, reads it, skips if already right, else types it,
; reads it back and retries once (refocus, select all, retype, longer wait).
; Returns true when it is done (or there was nothing to type), false = fill it yourself.
FormCheckFill(rx, want, kind, label, force, changed) {
    if (Trim(want) = "")
        return true
    types := [50020, 50004, 50003, 50030]
    if !WaitBox(rx, 3000)                                    ; slow Front: give the box time to show up
        Sleep(400)
    UiaScrollTo(rx, types)
    rd := "unreadable", how := (kind = "equip" ? "picked" : "typed")
    if !force {
        cur := FormReadValue(rx)
        if cur.ok {
            rd := "read-ok"
            if FormSame(cur.v, want, kind)
                return FillDone(label, true, rd, "skipped")
        }                                                    ; unreadable: filling it is harmless
    }
    ok := false
    Loop 2 {
        if (A_Index = 2) {
            how := "retried"
            UiaScrollTo(rx, types)
            Sleep(900)
        }
        if (kind = "equip" ? !EquipPick(want) : FormFillMany([[rx, want]]).Length)
            continue
        Sleep(A_Index = 1 ? 400 : 1000)
        cur := FormReadValue(rx)
        if !cur.ok {                                         ; can't read it back: trust the typing
            rd := "unreadable", ok := true
            break
        }
        rd := "read-ok"
        if FormSame(cur.v, want, kind) {
            ok := true
            break
        }
    }
    if ok
        changed.Push(label)
    return FillDone(label, ok, rd, how)
}
; One step of the result card + the log (field name only, never the value).
FillDone(label, ok, rd, how) {
    FillList().Push([label, ok])
    Log("fill step: " label " | read " rd " | " how " | " (ok ? "ok" : "FAIL"))
    return ok
}
FillList() {
    static a := []
    return a
}
; Same-value test: phones by digits only (leading 1 dropped), dates / times normalized,
; else trimmed + case-insensitive. equip: either contains the other. city: starts with it.
FormSame(a, b, kind) {
    na := FormNorm(a, kind), nb := FormNorm(b, kind)
    if (kind = "equip")
        return na != "" && (InStr(na, nb) || InStr(nb, na))
    if (kind = "city")
        return nb != "" && InStr(na, nb) = 1
    if (kind = "note" && StrLen(nb) > 60)                    ; long note: the box may cut / reflow the end
        return SubStr(na, 1, 60) = SubStr(nb, 1, 60)
    return na = nb
}
FormNorm(s, kind) {
    s := Trim(s)
    if (kind = "phone") {
        d := RegExReplace(s, "\D")
        return (StrLen(d) = 11 && SubStr(d, 1, 1) = "1") ? SubStr(d, 2) : d
    }
    if (kind = "date" && RegExMatch(s, "(\d{4})-(\d{1,2})-(\d{1,2})", &m))   ; native date input: yyyy-mm-dd
        return (m[2] + 0) "/" (m[3] + 0) "/" m[1]
    if (kind = "date" && RegExMatch(s, "(\d{1,2})\D+(\d{1,2})\D+(\d{2,4})", &m))
        return (m[1] + 0) "/" (m[2] + 0) "/" (StrLen(m[3]) = 2 ? "20" m[3] : m[3])
    if (kind = "time" && RegExMatch(s, "i)(\d{1,2}):?(\d{2})\s*([ap])?", &m)) {
        h := m[1] + 0
        if (m[3] != "" && StrLower(m[3]) = "p" && h < 12)
            h += 12
        else if (m[3] != "" && StrLower(m[3]) = "a" && h = 12)
            h := 0
        return Format("{:02}{:02}", h, m[2])
    }
    return StrLower(RegExReplace(s, "\s+", " "))
}

; Dropdown: waits for its label, reads the shown value, skips if it already matches pickRx,
; else opens it, clicks the option (typeTxt: typed + Enter if the click fails), reads the
; shown text back, retries once. Returns 1 = ok, 0 = picked but the read-back disagrees,
; -1 = couldn't open / pick it at all.
FillDrop(labelRx, pickRx, label, typeTxt := "") {
    OPT := [50007, 50011, 50020, 50000, 50026]               ; list item / menu item / text / button / group
    if !WaitLabel(labelRx, 3000)
        Sleep(400)
    UiaScrollTo(labelRx, [50020])
    rd := "unreadable", how := "picked", ok := false, did := false
    cur := FormReadValue(labelRx)
    if cur.ok {
        rd := "read-ok"
        if RegExMatch(cur.v, pickRx) {
            FillDone(label, true, rd, "skipped")
            return 1
        }
    }
    Loop 2 {
        if (A_Index = 2) {
            how := "retried"
            UiaScrollTo(labelRx, [50020])
            Sleep(900)
        }
        if !UiaClickWait(labelRx, [50020], "below", 2500)
            continue
        Sleep(A_Index = 1 ? 500 : 900)                       ; let the list settle before picking
        picked := UiaClickWait(pickRx, OPT, "", A_Index = 1 ? 2500 : 3500)
        if (!picked && typeTxt != "") {
            SendText(typeTxt), Sleep(250), Send("{Enter}")
            picked := true
        }
        Sleep(600)
        if !picked
            continue
        did := true
        cur := FormReadValue(labelRx)
        if !cur.ok {                                         ; can't read it back: trust the pick
            rd := "unreadable", ok := true
            break
        }
        rd := "read-ok"
        if RegExMatch(cur.v, pickRx) {
            ok := true
            break
        }
    }
    FillDone(label, ok, rd, how)
    return ok ? 1 : (did ? 0 : -1)
}
; Type-ahead box (Empty City): types it, waits for the suggestions, clicks the one that starts
; with the city, reads the box back (should start with the city), retries once with a longer wait.
FillCity(rx, city, label) {
    cityPart := Trim(StrSplit(city, ",")[1])
    if (cityPart = "")
        return true
    types := [50020, 50004, 50003, 50030]
    if !WaitBox(rx, 3000)
        Sleep(400)
    UiaScrollTo(rx, types)
    rd := "unreadable", how := "typed", ok := false
    cur := FormReadValue(rx)
    if cur.ok {
        rd := "read-ok"
        if FormSame(cur.v, cityPart, "city")
            return FillDone(label, true, rd, "skipped")
    }
    cityRx := "i)^" RegExReplace(cityPart, "([\\.*?+\[\](){}|^$])", "\$1")
    Loop 2 {
        if (A_Index = 2) {
            how := "retried"
            UiaScrollTo(rx, types)
            Sleep(900)
        }
        if FormFillMany([[rx, city]]).Length                 ; select all + type replaces what was there
            continue
        Sleep(A_Index = 1 ? 3000 : 4500)                     ; suggestions take a few seconds
        ; only list / menu items: page text (stop address) can start with the same city
        picked := UiaClickWait(cityRx, [50007, 50011], "", A_Index = 1 ? 3000 : 4500)
        Sleep(600)
        if !picked
            continue
        cur := FormReadValue(rx)
        if !cur.ok {
            rd := "unreadable", ok := true
            break
        }
        rd := "read-ok"
        if FormSame(cur.v, cityPart, "city") {
            ok := true
            break
        }
    }
    return FillDone(label, ok, rd, how)
}
; Checkbox: waits for it, ticks only if off (UiaTick reads first), reads back, retries once.
; Returns 1 = on, 2 = clicked but can't read it, 0 / -1 = not found / still off.
FillCheck(rx, label, scroll := false) {
    if scroll {
        WaitUia(rx, [50002, 50013, 50020], 3000)
        UiaScrollTo(rx, [50002, 50013, 50020])
    }
    how := "ticked"
    tk := UiaTick(rx)
    if (tk = 2) {                                            ; clicked, state unsure: read it, never click blind twice
        Sleep(400)
        st := UiaReadTick(rx, 1000)
        if (st = 1)
            tk := 1
        else if (st = 0)
            how := "retried", tk := UiaTick(rx, 1500)
    } else if (tk != 1) {
        how := "retried"
        Sleep(700)
        if scroll
            UiaScrollTo(rx, [50002, 50013, 50020])
        tk := UiaTick(rx, 2500)
    }
    FillDone(tk = 2 ? label " (check it is ticked)" : label, tk = 1, tk = 2 ? "unreadable" : "read-ok", how)
    return tk
}

; ---------- result card: small, no focus steal, ✕ / Esc / ~15 s ----------
FILL_CARD := {gui: ""}
FillCardClose(*) {
    SetTimer(FillCardClose, 0)
    if IsObject(FILL_CARD.gui) {
        try FILL_CARD.gui.Destroy()
        FILL_CARD.gui := ""
    }
}
FillCard(msg := "") {
    static hk := false
    FillCardClose()
    items := FillList()
    if !items.Length
        return
    W := 340, nBad := 0
    for it in items
        if !it[2]
            nBad++
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")   ; no-activate: Front keeps the keyboard
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h5 Background" (nBad ? UI_WARN : UI_GOOD))
    g.SetFont("s10 w700 c" UI_TEXT, "Segoe UI")
    g.AddText("x18 y14 w" (W - 70), "Fill our system")
    g.SetFont("s11 w700 c" UI_DIM, "Segoe UI")
    g.AddText("x" (W - 40) " y10 w28 h28 Center +0x200", "✕").OnEvent("Click", FillCardClose)
    y := 44
    for it in items {
        g.SetFont("s9 w400 c" (it[2] ? UI_GOOD : UI_BAD), "Segoe UI")
        g.AddText("x18 y" y " w" (W - 36) " h20 +0x200", (it[2] ? "✔  " : "✖  ") it[1])
        y += 21
    }
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x18 y" (y + 6) " w" (W - 36), nBad ? "✖ = fill it yourself. Check the form, then Save." : "All filled. Check the form, then Save.")
    H := y + 34
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b)
    sh := Round(H * A_ScreenDPI / 96)
    g.Show("NA x" (l + 20) " y" (b - sh - 20) " w" W " h" H)
    FILL_CARD.gui := g
    if !hk {
        hk := true
        try {
            HotIf(RecapCardUp)                               ; the one shared ~Escape handler (RecapEscape)
            Hotkey("~Escape", (*) => RecapEscape(), "On")
        }
        HotIf()
    }
    SetTimer(FillCardClose, -15000)
}
; What the box under label rx shows now: {ok, v}. Reads the box's ValuePattern (10002);
; else the text shown inside it, or (dropdowns) the text right under the label.
FormReadValue(rx) {
    static uia := 0
    res := {ok: false, v: ""}
    labels := [], boxes := [], texts := []
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        root := 0
        ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
        for typ in [50020, 50026, 50025]
            for it in UiaList(uia, root, typ)
                labels.Push(it)
        for typ in [50004, 50003, 50030]
            for it in UiaList(uia, root, typ)
                boxes.Push(it)
        for it in UiaList(uia, root, 50020)
            texts.Push(it)
        ObjRelease(root)
    }
    k := A_ScreenDPI / 96
    bx := FormFindBox(labels, boxes, rx, k)
    if IsObject(bx) {
        try {
            pat := 0, bs := 0
            ComCall(16, bx.el, "int", 10002, "ptr*", &pat)   ; ValuePattern
            if pat {
                ComCall(4, pat, "ptr*", &bs)                 ; get_CurrentValue
                res.v := bs ? StrGet(bs) : ""
                if bs
                    DllCall("OleAut32\SysFreeString", "ptr", bs)
                ObjRelease(pat)
                res.ok := true
            }
        }
        if (!res.ok || Trim(res.v) = "")
            for t in texts
                if ((t.l + t.r) // 2 >= bx.l && (t.l + t.r) // 2 <= bx.r && (t.t + t.b) // 2 >= bx.t && (t.t + t.b) // 2 <= bx.b
                    && Trim(t.name) != "" && !RegExMatch(t.name, rx)) {
                    res.v := t.name, res.ok := true
                    break
                }
    } else {
        lab := ""
        for l in labels
            if RegExMatch(l.name, rx) {
                lab := l
                break
            }
        if IsObject(lab) {
            gapBest := 99999
            for t in texts {
                gap := t.t - lab.b
                if (gap >= -6 && gap < 120 * k && Abs(t.l - lab.l) < 80 * k && gap < gapBest && Trim(t.name) != "" && !RegExMatch(t.name, rx))
                    res.v := t.name, res.ok := true, gapBest := gap
            }
        }
    }
    for l in labels
        try ObjRelease(l.el)
    for b in boxes
        try ObjRelease(b.el)
    for t in texts
        try ObjRelease(t.el)
    Log("fill: read " (res.ok ? "ok" : "unreadable") " for " rx)
    return res
}
; Picks the equipment from the dropdown (typing doesn't work): open it, click the option.
EquipPick(eqText) {
    eqText := Trim(eqText)
    if !UiaClickWait("i)^Equipment", [50020], "below", 2500)
        return false
    Sleep(500)                                               ; let the list settle before picking
    eqWord := StrSplit(eqText, " ")[1]
    eqEsc := RegExReplace(eqText, "([\\.*?+\[\](){}|^$])", "\$1")
    wordEsc := RegExReplace(eqWord, "([\\.*?+\[\](){}|^$])", "\$1")
    ; only list / menu items: booked-equipment text elsewhere can match too
    ok := UiaClickWait("i)^" eqEsc "$", [50007, 50011], "", 1500) || UiaClickWait("i)^" wordEsc, [50007, 50011], "", 1000)
    Sleep(600)
    return ok
}

; ---------- scrolling the form (offscreen elements are invisible to the fill) ----------
; Brings the first element whose name matches rx into view (and a bit past it, so the box
; under a label is on screen too). Tries UIA ScrollIntoView / focus first, then the mouse
; wheel over the form (no clicks). Returns true when it is on screen afterwards.
UiaScrollTo(rx, types) {
    k := A_ScreenDPI / 96
    moved := false, nudged := false
    Loop 7 {
        st := UiaLocate(rx, types, &offEl, &bot)
        if (st = 0)
            return false
        if (st = 1) {
            ; visible: still too near the bottom edge for the box under it? nudge two notches
            wb := 0
            try {
                WinGetPos(, &wy, , &wh, "A")
                wb := wy + wh
            }
            if (!nudged && wb && bot > wb - Round(220 * k)) {
                nudged := true, moved := true
                UiaWheel(2)
                Sleep(500)
                continue
            }
            if moved
                Sleep(700)
            return true
        }
        moved := true
        if (A_Index = 1) {
            done := false
            pat := 0
            try {
                ComCall(16, offEl, "int", 10017, "ptr*", &pat)   ; ScrollItemPattern
                if pat {
                    ComCall(3, pat)                          ; ScrollIntoView
                    done := true
                }
            } catch {
            } finally {
                if pat
                    ObjRelease(pat)
            }
            if !done
                try ComCall(3, offEl)                        ; SetFocus scrolls a focusable box into view
            ObjRelease(offEl)
            Sleep(700)
            continue
        }
        ObjRelease(offEl)
        UiaWheel(3)
        Sleep(500)
    }
    Sleep(700)
    return false
}
; 0 = no element matches, 1 = one is on screen (bot = its bottom edge), 2 = only offscreen ones
; (offEl = the first of them, caller releases it).
UiaLocate(rx, types, &offEl, &bot) {
    static uia := 0
    offEl := 0, bot := 0, vis := false
    root := 0, cond := 0, arr := 0, e := 0, keep := false
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
        for typ in types {
            v := Buffer(24, 0), n := 0
            NumPut("ushort", 3, v, 0), NumPut("int", typ, v, 8)
            ComCall(23, uia, "int", 30003, "ptr", v, "ptr*", &cond)
            ComCall(6, root, "int", 4, "ptr", cond, "ptr*", &arr)
            ComCall(3, arr, "int*", &n)
            Loop Min(n, 800) {
                e := 0, b := 0, nm := "", off := 0, keep := false
                ComCall(4, arr, "int", A_Index - 1, "ptr*", &e)
                try {
                    ComCall(23, e, "ptr*", &b)
                    nm := b ? Trim(StrGet(b), " `t*") : ""
                    if b
                        DllCall("OleAut32\SysFreeString", "ptr", b)
                    ComCall(38, e, "int*", &off)             ; IsOffscreen
                }
                if (nm != "" && RegExMatch(nm, rx)) {
                    if !off {
                        if !vis {
                            r := Buffer(16, 0)
                            try ComCall(43, e, "ptr", r)
                            bot := NumGet(r, 12, "Int")
                        }
                        vis := true
                    } else if !offEl
                        offEl := e, keep := true
                }
                if !keep
                    ObjRelease(e)
                e := 0
            }
            ObjRelease(arr), ObjRelease(cond)
            arr := 0, cond := 0
            if vis
                break
        }
    } catch {
    } finally {
        if (e && !keep)
            ObjRelease(e)
        if arr
            ObjRelease(arr)
        if cond
            ObjRelease(cond)
        if root
            ObjRelease(root)
    }
    if vis {
        if offEl
            ObjRelease(offEl), offEl := 0
        return 1
    }
    return offEl ? 2 : 0
}
; Mouse wheel down over the form (no clicks): the mouse goes next to the Update Type label
; (plain text), else the right-middle of the window, then back where it was.
UiaWheel(n := 3) {
    static uia := 0
    x := 0, y := 0, lx := 0, ly := 0, root := 0
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
        for it in UiaList(uia, root, 50020) {
            if (!x && RegExMatch(it.name, "i)^Update\s*Type"))
                x := it.l + Round(60 * A_ScreenDPI / 96), y := (it.t + it.b) // 2
            if (it.name != "" && it.r - it.l < 400 * A_ScreenDPI / 96)   ; a short label: its column is the form's
                lx := it.l + Round(10 * A_ScreenDPI / 96), ly := (it.t + it.b) // 2
            ObjRelease(it.el)
        }
    } catch {
    } finally {
        if root
            ObjRelease(root)
    }
    if (!x && lx)                                            ; the form's left label column: blank, no controls
        x := lx, y := ly
    if !x {
        WinGetPos(&wx, &wy, &ww, &wh, "A")
        x := wx + ww * 3 // 4, y := wy + wh // 2
    }
    mx := CursorX(), my := CursorY()
    DllCall("SetCursorPos", "Int", x, "Int", y)
    Sleep(80)
    Send("{WheelDown " n "}")
    Sleep(150)
    DllCall("SetCursorPos", "Int", mx, "Int", my)
}

; ---------- 50 miles per hour check (call card) ----------
DH_MPH := 50            ; our rule: a driver covers 50 miles in 1 hour
DH_SLACK := 15          ; minutes of leeway before it counts as "doesn't add up"
DH_LONG := 120          ; ETA this many minutes later than needed: worth asking why

; Minutes of driving needed for mi miles at 50 mph, plus 10-hour breaks for a solo driver
DeadheadMins(mi, team) => Round(mi / DH_MPH * 60) + BreakMins(mi, team)

; Empty at emptyMins (minutes since midnight) + need minutes -> {hhmm: "HH:mm", days: whole days later}
SuggestEta(emptyMins, need) {
    sug := Mod(emptyMins + need, 1440)
    return {hhmm: Format("{:02}:{:02}", sug // 60, Mod(sug, 60)), days: (emptyMins + need) // 1440}
}

; Same city? Case, spaces and punctuation don't matter ("Springfield, IL" = "SPRINGFIELD IL")
SameCity(a, b) {
    a := StrLower(RegExReplace(a, "[^\w]")), b := StrLower(RegExReplace(b, "[^\w]"))
    return a != "" && a = b
}

; miles to pickup + empty time + ETA -> {level: ok/warn/bad/"", text, eta}
; (eta = what the ETA would be at 50 mph, offered when the ETA box is empty)
DeadheadCheck(milesTxt, emptyTxt, etaTxt, team := false) {
    mi := RegExReplace(milesTxt, "[^\d.]")
    if (mi = "" || !IsNumber(mi))                          ; 0 is valid (already at the pickup city)
        return {level: "", text: "Miles to pickup: Open map, then type the miles here → checked at " DH_MPH " mph", eta: ""}
    brk := team ? 0 : Max(0, Ceil(mi / DH_MPH / HOS_DRIVE) - 1)
    need := DeadheadMins(mi, team)
    e := CardTime(emptyTxt)
    needTxt := Round(mi) " mi ÷ " DH_MPH " = " HrsMin(need - brk * HOS_BREAK * 60) (brk ? " + " brk " × " HOS_BREAK " hr break" : "")
    if (mi + 0 = 0)
        needTxt := "0 mi (same city) = 0 min"
    if (e.mins < 0)
        return {level: "", text: needTxt " · type the empty time to check the ETA", eta: ""}
    t := CardTime(etaTxt)
    if (t.mins < 0) {                                      ; no ETA yet: suggest one
        s := SuggestEta(e.mins, need)
        etaS := s.hhmm (s.days ? " (+" s.days " day" (s.days > 1 ? "s" : "") ")" : "")
        return {level: "", text: needTxt " · ETA at " DH_MPH " mph: " etaS, eta: s.days ? "" : s.hhmm}
    }
    eDate := e.date != "" ? e.date : SubStr(ZoneNow("CT"), 1, 8)
    tDate := t.date != "" ? t.date : eDate
    have := DateDiff(tDate Format("{:02}{:02}00", t.mins // 60, Mod(t.mins, 60)), eDate Format("{:02}{:02}00", e.mins // 60, Mod(e.mins, 60)), "Minutes")
    if (have < 0 && t.date = "")                           ; ETA without a date, earlier on the clock: next day
        have += 1440
    if (have < need - DH_SLACK)
        return {level: "bad", text: "✗ Doesn't add up: " needTxt " needed, only " HrsMin(Max(0, have)) " from empty to ETA - check it", eta: ""}
    if (have > need + DH_LONG)
        return {level: "warn", text: "⚠ " needTxt " needed, but " HrsMin(have) " to the ETA - ask why", eta: ""}
    return {level: "ok", text: "✓ Matches: " needTxt ", " HrsMin(have) " from empty to ETA", eta: ""}
}

; ---------- Trip check (call card): pickup window + delivery appointment ----------
; Times are compared in UTC, so zones don't trip it up. The driver's ETA is in
; the pickup's local time; appointments in their own zone (EST/CST on the load
; page, else from the city); the empty time in its own zone, else the empty city's.
LOAD_MINS := 120        ; at the pickup this long before rolling (loading)
HOS_DRIVE := 11         ; solo driver: hours of driving...
HOS_BREAK := 10         ; ...then a break this long. Team loads drive straight through.

ZoneLabel(txt) => RegExMatch(txt, "i)\b([ECMP])[SD]?T\b", &m) ? StrUpper(m[1]) "T" : ""
LocalToUtc(date, mins, z) => DateAdd(DateAdd(date, mins, "Minutes"), -ZoneOffset(z), "Minutes")

; "13:00" / "Dec 1 13:00" (date only when it isn't refDate) for a UTC time, in zone z
LocalFmt(utc, z, refDate := "") {
    t := DateAdd(utc, ZoneOffset(z), "Minutes")
    return (refDate != "" && SubStr(t, 1, 8) != refDate ? FormatTime(t, "MMM d") " " : "") FormatTime(t, "HH:mm")
}

; "08:47" when it's today in zone z, else "Wed 12/3 08:47"
DayFmt(utc, z) {
    t := DateAdd(utc, ZoneOffset(z), "Minutes")
    return (SubStr(t, 1, 8) != SubStr(ZoneNow(z), 1, 8) ? FormatTime(t, "ddd M/d") " " : "") FormatTime(t, "HH:mm")
}

; Extra minutes for the 10-hour breaks a solo driver needs on a long drive (team: none)
BreakMins(mi, team) => team ? 0 : Max(0, Ceil(mi / DH_MPH / HOS_DRIVE) - 1) * HOS_BREAK * 60

; A UTC time rounded up to the next quarter hour, shown in zone z ("16:45", "Dec 2 00:15")
; dayFmt: show the weekday + date ("Wed 12/3 00:15") when it isn't today in zone z
QuarterUp(utc, z, refDate := "", dayFmt := false) {
    loc := DateAdd(utc, ZoneOffset(z), "Minutes")
    loc := DateAdd(loc, Mod(15 - Mod(Integer(SubStr(loc, 11, 2)), 15), 15), "Minutes")
    if dayFmt
        return (SubStr(loc, 1, 8) != SubStr(ZoneNow(z), 1, 8) ? FormatTime(loc, "ddd M/d") " " : "") FormatTime(loc, "HH:mm")
    return (refDate != "" && SubStr(loc, 1, 8) != refDate ? FormatTime(loc, "MMM d") " " : "") FormatTime(loc, "HH:mm")
}

; "11/30  ·  07:00 - 18:00 CST" at "SPRINGFIELD, IL" -> {zone, date (local), open, close (UTC)} or ""
ApptInfo(when, place) {
    c := CardTime(when)
    if (c.mins < 0)
        return ""
    z := ZoneLabel(when)
    if (z = "")
        z := PlaceZone(place)
    if (z = "")
        z := "CT"
    date := c.date != "" ? c.date : SubStr(ZoneNow(z), 1, 8)
    o := c.mins, cl := c.mins
    if RegExMatch(when, "(\d{1,2}):(\d{2})\s*-\s*(\d{1,2}):(\d{2})", &m)
        o := m[1] * 60 + m[2], cl := m[3] * 60 + m[4]
    if (cl < o)
        cl += 1440
    return {zone: z, date: date, open: LocalToUtc(date, o, z), close: LocalToUtc(date, cl, z)}
}

; Can the driver make the pickup window and the delivery appointment?
; -> {pu, puLevel, del, delLevel}  (level: ok / warn / bad / "")
TripCheck(d, emptyCity, emptyTxt, etaTxt, dhTxt, team) {
    ; eLocal / etaLocal: empty time and ETA in the pickup's zone with dates, for the 50 mph line
    res := {pu: "", puLevel: "", del: "", delLevel: "", eLocal: "", etaLocal: "", estEta: ""
        , arrTxt: "", late: 0, closeTxt: "", askTxt: "", soonestTxt: "", soonestHM: "", miles: ""
        , early: 0, puPast: false, puFar: false, puDayTxt: ""}
    pu := ApptInfo(d.pickup.when, d.pickup.city)
    if !IsObject(pu)
        return res
    ; odd dates: pickup on an earlier DAY (today's closed window still shows "late"), or far ahead
    res.puPast := pu.date < SubStr(ZoneNow(pu.zone), 1, 8)
    res.puFar := DateDiff(pu.open, A_NowUTC, "Minutes") > 7 * 1440
    res.puDayTxt := FormatTime(pu.date "000000", "ddd M/d")
    eUtc := ""                                          ; when the driver is empty
    e := CardTime(emptyTxt)
    if (e.mins >= 0) {
        ez := ZoneLabel(emptyTxt)
        if (ez = "" && IsNowTxt(emptyTxt))
            ez := "CT"                                  ; "now" is CT
        if (ez = "")
            ez := PlaceZone(emptyCity)
        if (ez = "")
            ez := pu.zone
        eUtc := LocalToUtc(e.date != "" ? e.date : SubStr(ZoneNow(ez), 1, 8), e.mins, ez)      ; no date: today
    }
    if (eUtc != "")
        res.eLocal := FormatTime(DateAdd(eUtc, ZoneOffset(pu.zone), "Minutes"), "MM/dd/yyyy HH:mm")
    arr := "", how := ""                                ; arrival at the pickup
    t := CardTime(etaTxt)
    if (t.mins >= 0) {                                  ; the driver's ETA (pickup local time)
        arr := LocalToUtc(t.date != "" ? t.date : pu.date, t.mins, pu.zone)   ; no date: the pickup day
        if (t.date = "" && eUtc != "" && DateDiff(arr, eUtc, "Minutes") < 0)
            arr := DateAdd(arr, 1, "Days")              ; earlier on the clock than empty: next day
        how := "ETA"
        res.etaLocal := FormatTime(DateAdd(arr, ZoneOffset(pu.zone), "Minutes"), "MM/dd/yyyy HH:mm")
    } else {                                            ; no ETA: empty time + miles at 50 mph
        mi := RegExReplace(dhTxt, "[^\d.]")
        if (eUtc != "" && mi != "" && IsNumber(mi))
        {
            arr := DateAdd(eUtc, Round(mi / DH_MPH * 60) + BreakMins(mi, team), "Minutes"), how := "at " DH_MPH " mph"
            loc := DateAdd(arr, ZoneOffset(pu.zone), "Minutes")
            res.estEta := (SubStr(loc, 1, 8) != pu.date ? FormatTime(loc, "MM/dd") " " : "") FormatTime(loc, "HH:mm")
        }
    }
    if (arr = "") {
        res.pu := "Pickup window: type the ETA (or the empty time + miles) to check it"
        return res
    }
    arrTxt := DayFmt(arr, pu.zone) " " pu.zone             ; (where it came from is said once, in the card)
    late := DateDiff(arr, pu.close, "Minutes"), early := DateDiff(pu.open, arr, "Minutes")
    res.arrTxt := arrTxt, res.late := late, res.closeTxt := DayFmt(pu.close, pu.zone), res.early := early
    res.askTxt := QuarterUp(arr, pu.zone, "", true) " " pu.zone
    mi0 := RegExReplace(dhTxt, "[^\d.]")
    if (mi0 != "" && IsNumber(mi0)) {
        res.miles := mi0
        if (eUtc != "") {
            sn := DateAdd(eUtc, Round(mi0 / DH_MPH * 60) + BreakMins(mi0, team), "Minutes")
            res.soonestTxt := DayFmt(sn, pu.zone) " " pu.zone
            res.soonestHM := FormatTime(DateAdd(sn, ZoneOffset(pu.zone), "Minutes"), "HH:mm")
        }
    }
    if (late > 0)
        res.pu := "✗ Late for pickup: arrives " arrTxt ", window closes " LocalFmt(pu.close, pu.zone, pu.date)
                . " - ask the shipper for " QuarterUp(arr, pu.zone, pu.date) " " pu.zone " or later", res.puLevel := "bad"
    else if (early > 0)
        res.pu := "✓ Pickup: arrives " arrTxt ", waits " HrsMin(early) " for the " LocalFmt(pu.open, pu.zone, pu.date) " opening", res.puLevel := "ok"
    else
        res.pu := "✓ Pickup: arrives " arrTxt ", inside the window", res.puLevel := "ok"

    del := ApptInfo(d.drop.when, d.drop.city)           ; delivery: load, then drive with breaks
    lm := RegExReplace(d.miles, "[^\d.]")
    if (!IsObject(del) || lm = "" || !IsNumber(lm) || lm <= 0)
        return res
    ; start loading at the latest of: arrival, the window opening, and the soonest
    ; the driver can really get there (an ETA that's too fast doesn't count)
    start := DateDiff(arr, pu.open, "Minutes") > 0 ? arr : pu.open
    mi := RegExReplace(dhTxt, "[^\d.]")
    if (eUtc != "" && mi != "" && IsNumber(mi)) {
        soonest := DateAdd(eUtc, Round(mi / DH_MPH * 60) + BreakMins(mi, team), "Minutes")
        if (DateDiff(soonest, start, "Minutes") > 0)
            start := soonest
    }
    driveM := Round(lm / DH_MPH * 60)
    breaks := team ? 0 : Max(0, Ceil(lm / DH_MPH / HOS_DRIVE) - 1)
    eta := DateAdd(start, LOAD_MINS + driveM + breaks * HOS_BREAK * 60, "Minutes")
    why := Round(lm) " mi = " HrsMin(driveM) " driving" (breaks ? " + " breaks " × " HOS_BREAK " hr break" : team ? " (team)" : "") " + " HrsMin(LOAD_MINS) " loading"
    etaTxt2 := LocalFmt(eta, del.zone, del.date) " " del.zone
    appt := LocalFmt(del.close, del.zone)
    spare := DateDiff(del.close, eta, "Minutes")
    if (spare >= 0) {
        res.del := "✓ Delivery: earliest " etaTxt2 ", appointment " appt " (" HrsMin(spare) " spare)  ·  " why
        res.delLevel := "ok"
    } else {
        res.del := "✗ Can't make delivery: earliest " etaTxt2 ", appointment " appt " - ask the receiver for " QuarterUp(eta, del.zone, del.date) " " del.zone " or later  ·  " why
        res.delLevel := "bad"
    }
    return res
}

; "Now" typed as a time: "now", "Now", "empty now", "now CT"
IsNowTxt(txt) => RegExMatch(txt, "i)^\s*(?:empty\s+)?now\b(?:\s+[ECMP][SD]?T)?\s*$")

; Card state from the empty time: "Now" or a time that has already passed = "on site"
; (driver is empty); a later time or no time = "empty" (booked, will be empty).
CardState(emptyTxt, emptyCity) {
    if IsNowTxt(emptyTxt)
        return "on site"
    e := CardTime(emptyTxt)
    if (e.mins < 0)
        return "empty"
    ez := ZoneLabel(emptyTxt)
    if (ez = "")
        ez := PlaceZone(emptyCity)
    if (ez = "")
        ez := "CT"
    nw := ZoneNow(ez)
    day := e.date != "" ? e.date : SubStr(nw, 1, 8)
    return DateDiff(day Format("{:02}{:02}00", e.mins // 60, Mod(e.mins, 60)), nw, "Minutes") <= 0 ? "on site" : "empty"
}

; The current time, CT, in the card's date format: "12/03/2026 14:35"
; The " CT" label keeps it unambiguous: every reader (CardState, TripCheck, Fill) sees CT, not the empty city's zone.
NowStamp() => FormatTime(ZoneNow("CT"), "MM/dd/yyyy HH:mm") " CT"

; "Nov 23 08:00", "11/23/26 0800", "8:00 PM" -> {date: "yyyyMMdd" or "", mins: minutes or -1}
CardTime(txt) {
    r := {date: "", mins: -1}
    if IsNowTxt(txt) {                                     ; "now", "empty now", "now CT": the current time, CT, today
        nw := ZoneNow("CT")
        return {date: SubStr(nw, 1, 8), mins: SubStr(nw, 9, 2) * 60 + SubStr(nw, 11, 2)}
    }
    if RegExMatch(txt, "i)(?<![/\d])\b(\d{1,2}):?(\d{2})\s*(am|pm)?\b(?!\s*/)", &m) && m[1] <= 24 && m[2] < 60 {
        h := Integer(m[1])
        if (m[3] != "")
            h := Mod(h, 12) + (m[3] = "pm" ? 12 : 0)
        r.mins := Mod(h, 24) * 60 + m[2]
    } else if RegExMatch(txt, "i)\b(\d{1,2})\s*(am|pm)\b", &m) && m[1] <= 12
        r.mins := (Mod(Integer(m[1]), 12) + (m[2] = "pm" ? 12 : 0)) * 60
    yr := SubStr(ZoneNow("CT"), 1, 4)
    mons := Map("jan", 1, "feb", 2, "mar", 3, "apr", 4, "may", 5, "jun", 6, "jul", 7, "aug", 8, "sep", 9, "oct", 10, "nov", 11, "dec", 12)
    try {
        noYear := false
        if RegExMatch(txt, "\b(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?", &m) {
            noYear := (m[3] = "")
            r.date := (m[3] != "" ? (StrLen(m[3]) = 2 ? "20" m[3] : m[3]) : yr) Format("{:02}{:02}", m[1], m[2])
        } else if RegExMatch(txt, "i)\b(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?\s+(\d{1,2})\b", &m) {
            noYear := true
            r.date := yr Format("{:02}{:02}", mons[StrLower(m[1])], m[2])
        }
        if (r.date != "" && !IsTime(r.date))
            r.date := ""
        else if (noYear && r.date != "" && DateDiff(SubStr(ZoneNow("CT"), 1, 8), r.date, "Days") > 60)     ; no year typed and the date is far behind us (late Dec -> a January pickup): next year
            r.date := (Integer(yr) + 1) SubStr(r.date, 5)
        else if (noYear && r.date != "" && DateDiff(r.date, SubStr(ZoneNow("CT"), 1, 8), "Days") > 300)   ; early Jan, "12/30" typed: last year, not next December
            r.date := (Integer(yr) - 1) SubStr(r.date, 5)
    }
    return r
}

; For web addresses: "Spring Hill, TN" -> "Spring%20Hill%2C%20TN"
UrlEnc(str) {
    out := "", buf := Buffer(StrPut(str, "UTF-8"))
    StrPut(str, buf, "UTF-8")
    Loop buf.Size - 1 {
        b := NumGet(buf, A_Index - 1, "UChar")
        out .= (b >= 0x30 && b <= 0x39) || (b >= 0x41 && b <= 0x5A) || (b >= 0x61 && b <= 0x7A) || b = 0x2D || b = 0x2E || b = 0x5F || b = 0x7E
            ? Chr(b) : Format("%{:02X}", b)
    }
    return out
}

; "Nov 23 08:00", "11/23 0800", "8:00" ... -> {date: "11/23/2026", time: "08:00"}.
; Nothing typed on the card: today, now (CT).
EmptyWhen(txt) {
    now := ZoneNow("CT"), d := FormatTime(now, "MM/dd/yyyy"), t := FormatTime(now, "HH:mm")
    if IsNowTxt(txt)                                     ; "now": today, current time (CT)
        return {date: d, time: t}
    if RegExMatch(txt, "(?<![/\d])\b(\d{1,2}):?(\d{2})\b(?!\s*/)", &m) && m[1] < 24 && m[2] < 60
        t := Format("{:02}:{:02}", m[1], m[2])
    mons := Map("jan", 1, "feb", 2, "mar", 3, "apr", 4, "may", 5, "jun", 6, "jul", 7, "aug", 8, "sep", 9, "oct", 10, "nov", 11, "dec", 12)
    if RegExMatch(txt, "\b(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?", &m)
        d := Format("{:02}/{:02}/{}", m[1], m[2], m[3] != "" ? (StrLen(m[3]) = 2 ? "20" m[3] : m[3]) : SubStr(now, 1, 4))
    else if RegExMatch(txt, "i)\b(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?\s+(\d{1,2})\b", &m)
        d := Format("{:02}/{:02}/{}", mons[StrLower(m[1])], m[2], SubStr(now, 1, 4))
    return {date: d, time: t}
}

; Clicks the box that comes right after the one under a label (the next field
; down), for boxes whose own label we don't know. True if it clicked one.
NextBoxBelow(labelRx) {
    static uia := 0
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        root := 0
        ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
        labels := UiaList(uia, root, 50020), boxes := []
        for typ in [50003, 50004]                            ; combo boxes / text boxes
            for it in UiaList(uia, root, typ)
                boxes.Push(it)
        ObjRelease(root)
        lab := ""
        for l in labels
            if (!IsObject(lab) && RegExMatch(l.name, labelRx))
                lab := l
        k := A_ScreenDPI / 96, best := ""
        if IsObject(lab)
            for bx in boxes                                  ; below the label's own box, same column, nearest
                if (bx.t > lab.b + 45 * k && Abs(bx.l - lab.l) < 200 * k && (!IsObject(best) || bx.t < best.t))
                    best := bx
        ok := false
        if IsObject(best) {
            x := (best.l + best.r) // 2, y := (best.t + best.b) // 2
            mx := CursorX(), my := CursorY()
            DllCall("SetCursorPos", "Int", x, "Int", y), Sleep(30), Click()
            DllCall("SetCursorPos", "Int", mx, "Int", my)
            Log("fill: clicked the box under " labelRx " at " x "," y)
            ok := true
        } else
            Log("fill: no box found under " labelRx)
        for l in labels
            try ObjRelease(l.el)
        for bx in boxes
            try ObjRelease(bx.el)
        return ok
    }
    return false
}

; Types into the text box that sits under a label, e.g. "Driver 1 Name".
; Finds the label, then the box straight below it, puts the cursor there
; and checks the cursor really is in that box before typing.
TypeUnder(labelRx, text) {
    static uia := 0
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        root := 0
        ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
        labels := [], boxes := []
        for typ in [50020, 50026, 50025]                     ; labels: text / group / custom
            for it in UiaList(uia, root, typ)
                labels.Push(it)
        for typ in [50004, 50003, 50030]                     ; boxes: edit / combo / document
            for it in UiaList(uia, root, typ)
                boxes.Push(it)
        ObjRelease(root)
        lab := ""
        for l in labels
            if RegExMatch(l.name, labelRx) {
                lab := l
                break
            }
        best := "", gapBest := 99999
        for bx in boxes                                      ; 1st choice: a box named after the label
            if RegExMatch(bx.name, labelRx) {
                best := bx
                break
            }
        if IsObject(lab) && !IsObject(best)
            for bx in boxes {
                gap := bx.t - lab.b                          ; box starts just under the label,
                lined := Abs(bx.l - lab.l) < 80 * A_ScreenDPI / 96   ; and lines up with its left edge
                if (gap >= -6 && gap < 120 * A_ScreenDPI / 96 && lined && gap < gapBest)
                    best := bx, gapBest := gap
            }
        ok := false
        if IsObject(best) {
            try ComCall(3, best.el)                          ; SetFocus
            Sleep(80)
            x := (best.l + best.r) // 2, y := (best.t + best.b) // 2
            mx := CursorX(), my := CursorY()
            DllCall("SetCursorPos", "Int", x, "Int", y), Sleep(30), Click()
            DllCall("SetCursorPos", "Int", mx, "Int", my)
            Sleep(120)
            ; is the cursor in THAT box now? (not just any box - that's how the phone
            ; number ended up in Driver 1 Name)
            kf := 0
            try ComCall(26, best.el, "int*", &kf)            ; HasKeyboardFocus on that very box
            fr := FocusedRect()
            ok := kf || (IsObject(fr) && Abs(fr.l - best.l) < 4 && Abs(fr.t - best.t) < 4)
            if !ok {                                         ; one more try: click it again
                DllCall("SetCursorPos", "Int", x, "Int", y), Sleep(60), Click()
                DllCall("SetCursorPos", "Int", mx, "Int", my)
                Sleep(200)
                try ComCall(26, best.el, "int*", &kf)
                fr := FocusedRect()
                ok := kf || (IsObject(fr) && Abs(fr.l - best.l) < 4 && Abs(fr.t - best.t) < 4)
            }
            f := FocusedInfo()
            if !ok
                Log("fill: after the click the cursor is in [" f.type "] " f.name)
            if ok {
                Send("^a")
                SendText(text)
                Sleep(120)
            }
        }
        for l in labels
            ObjRelease(l.el)
        for bx in boxes
            ObjRelease(bx.el)
        Log("fill: " labelRx (ok ? " -> typed" : IsObject(lab) ? (IsObject(best) ? " -> box found, cursor not in it" : " -> no box under the label (label at " lab.l "," lab.b ")") : " -> label not found"))
        if !IsObject(lab) && !IsObject(best) {               ; show what labels it did see
            seen := ""
            for l in labels
                if (StrLen(seen) < 300 && l.name != "")
                    seen .= l.name " | "
            Log("fill: labels seen: " seen)
        }
        return ok
    }
    return false
}

; Visible elements of one type: [{el, name, l, t, r, b}]
UiaList(uia, root, typ) {
    out := []
    v := Buffer(24, 0), cond := 0, arr := 0, n := 0
    NumPut("ushort", 3, v, 0), NumPut("int", typ, v, 8)
    ComCall(23, uia, "int", 30003, "ptr", v, "ptr*", &cond)
    ComCall(6, root, "int", 4, "ptr", cond, "ptr*", &arr)
    ComCall(3, arr, "int*", &n)
    Loop Min(n, 800) {
        e := 0, bs := 0, nm := "", off := 0
        ComCall(4, arr, "int", A_Index - 1, "ptr*", &e)
        try {
            ComCall(23, e, "ptr*", &bs)
            nm := bs ? Trim(StrGet(bs), " `t*") : ""
            if bs
                DllCall("OleAut32\SysFreeString", "ptr", bs)
            ComCall(38, e, "int*", &off)
        }
        rc := Buffer(16, 0)
        try ComCall(43, e, "ptr", rc)
        if off || NumGet(rc, 8, "Int") <= NumGet(rc, 0, "Int") {
            ObjRelease(e)
            continue
        }
        out.Push({el: e, name: nm, l: NumGet(rc, 0, "Int"), t: NumGet(rc, 4, "Int"), r: NumGet(rc, 8, "Int"), b: NumGet(rc, 12, "Int")})
    }
    ObjRelease(arr), ObjRelease(cond)
    return out
}

FillStop(msg) {
    Log("fill: " msg)
    try TrayTip(msg, "Fill our system", "Iconw Mute")
    if FillList().Length
        try FillCard(msg)                                      ; what was done before it stopped
}

; Finds the first visible element on the active window whose name matches
; (and is one of the given control types) and clicks it. where:
;   "" = its middle,  "below" = the box right under a label,
;   "below2" = the box under a label that has a hint line under it.
UiaClick(rx, types, where := "") {
    static uia := 0
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        root := 0
        ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
        hit := 0
        for typ in types {
            v := Buffer(24, 0), cond := 0, arr := 0, n := 0
            NumPut("ushort", 3, v, 0), NumPut("int", typ, v, 8)
            ComCall(23, uia, "int", 30003, "ptr", v, "ptr*", &cond)
            ComCall(6, root, "int", 4, "ptr", cond, "ptr*", &arr)
            ComCall(3, arr, "int*", &n)
            Loop Min(n, 600) {
                e := 0, b := 0, nm := "", off := 0
                ComCall(4, arr, "int", A_Index - 1, "ptr*", &e)
                try {
                    ComCall(23, e, "ptr*", &b)
                    nm := b ? Trim(StrGet(b), " `t*") : ""   ; "Contact Method *" -> "Contact Method"
                    if b
                        DllCall("OleAut32\SysFreeString", "ptr", b)
                    ComCall(38, e, "int*", &off)                ; IsOffscreen
                }
                if (!hit && !off && nm != "" && RegExMatch(nm, rx))
                    hit := e
                else
                    ObjRelease(e)
            }
            ObjRelease(arr), ObjRelease(cond)
            if hit
                break
        }
        ObjRelease(root)
        if !hit {
            Log("fill: not found " rx)
            return false
        }
        r := Buffer(16, 0)
        ComCall(43, hit, "ptr", r)                               ; BoundingRectangle
        L := NumGet(r, 0, "Int"), T := NumGet(r, 4, "Int"), Rr := NumGet(r, 8, "Int"), Bt := NumGet(r, 12, "Int")
        k := A_ScreenDPI / 96
        if (where = "below")
            x := L + Round(40 * k), y := Bt + Round(22 * k)
        else if (where = "below2")
            x := L + Round(40 * k), y := Bt + Round(42 * k)
        else {
            x := (L + Rr) // 2, y := (T + Bt) // 2
            try ComCall(3, hit)                                  ; SetFocus too
        }
        ObjRelease(hit)
        mx := CursorX(), my := CursorY()
        DllCall("SetCursorPos", "Int", x, "Int", y)             ; real screen pixels, any DPI
        Sleep(30)
        Click()
        DllCall("SetCursorPos", "Int", mx, "Int", my)
        Log("fill: clicked " rx " (" where ") at " x "," y)
        return true
    }
    return false
}

; Ticks a checkbox (or radio button) by its label. Waits up to ms for it to show up,
; reads its state first (already on = leave it), clicks it if off, then checks again.
; If no checkbox can be read, falls back to clicking its label text (a label toggles its box).
; Returns 1 = ticked for sure, 2 = clicked but couldn't confirm, 0 = not found, -1 = found but still off.
UiaTick(rx, ms := 2500) {
    static uia := 0
    end := A_TickCount + ms
    Loop {
        for typ in [50002, 50013, 0] {
            if (typ = 0) {                                       ; last resort, only once the time is up
                if (A_TickCount <= end)
                    continue
                typ := 50020
            }
            hit := 0
            try {
                if !uia
                    uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
                root := 0
                ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
                v := Buffer(24, 0), cond := 0, arr := 0, n := 0
                NumPut("ushort", 3, v, 0), NumPut("int", typ, v, 8)
                ComCall(23, uia, "int", 30003, "ptr", v, "ptr*", &cond)
                ComCall(6, root, "int", 4, "ptr", cond, "ptr*", &arr)
                ComCall(3, arr, "int*", &n)
                Loop Min(n, 600) {
                    e := 0, b := 0, nm := "", off := 0
                    ComCall(4, arr, "int", A_Index - 1, "ptr*", &e)
                    try {
                        ComCall(23, e, "ptr*", &b)
                        nm := b ? Trim(StrGet(b), " `t*") : ""
                        if b
                            DllCall("OleAut32\SysFreeString", "ptr", b)
                        ComCall(38, e, "int*", &off)             ; IsOffscreen
                    }
                    if (!hit && !off && nm != "" && RegExMatch(nm, rx))
                        hit := e
                    else
                        ObjRelease(e)
                }
                ObjRelease(arr), ObjRelease(cond), ObjRelease(root)
            }
            if !hit
                continue
            st := -1
            if (typ != 50020) {
                st := UiaToggleState(hit)
                if (st = 1) {
                    ObjRelease(hit)
                    Log("fill: already ticked " rx)
                    return 1
                }
            }
            try {
                r := Buffer(16, 0)
                ComCall(43, hit, "ptr", r)                       ; BoundingRectangle
                x := (NumGet(r, 0, "Int") + NumGet(r, 8, "Int")) // 2, y := (NumGet(r, 4, "Int") + NumGet(r, 12, "Int")) // 2
                mx := CursorX(), my := CursorY()
                DllCall("SetCursorPos", "Int", x, "Int", y)
                Sleep(30)
                Click()
                DllCall("SetCursorPos", "Int", mx, "Int", my)
            }
            Sleep(300)
            st2 := (typ != 50020) ? UiaToggleState(hit) : -1
            ObjRelease(hit)
            Log("fill: clicked tick " rx " (was " st ", now " st2 ")")
            if (typ = 50020)
                return 2                                         ; label clicked, state can't be read: unsure
            if (st2 = 1)
                return 1
            if (st2 = -1)
                return 2                                         ; clicked but state unreadable: unsure
            return -1
        }
        if (A_TickCount > end)
            return false
        Sleep(100)
    }
}
; Reads a checkbox's state by its label without clicking it (waits up to ms for it to show up).
; Returns 1 = on, 0 = off or not found, 2 = indeterminate, -1 = can't read.
UiaReadTick(rx, ms := 1500) {
    static uia := 0
    end := A_TickCount + ms
    Loop {
        for typ in [50002, 50013] {
            res := -1, found := false
            try {
                if !uia
                    uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
                root := 0
                ComCall(6, uia, "ptr", WinExist("A"), "ptr*", &root)
                v := Buffer(24, 0), cond := 0, arr := 0, n := 0
                NumPut("ushort", 3, v, 0), NumPut("int", typ, v, 8)
                ComCall(23, uia, "int", 30003, "ptr", v, "ptr*", &cond)
                ComCall(6, root, "int", 4, "ptr", cond, "ptr*", &arr)
                ComCall(3, arr, "int*", &n)
                Loop Min(n, 600) {
                    e := 0, b := 0, nm := "", off := 0
                    ComCall(4, arr, "int", A_Index - 1, "ptr*", &e)
                    try {
                        ComCall(23, e, "ptr*", &b)
                        nm := b ? Trim(StrGet(b), " `t*") : ""
                        if b
                            DllCall("OleAut32\SysFreeString", "ptr", b)
                        ComCall(38, e, "int*", &off)             ; IsOffscreen
                    }
                    if (!found && !off && nm != "" && RegExMatch(nm, rx))
                        found := true, res := UiaToggleState(e)
                    ObjRelease(e)
                }
                ObjRelease(arr), ObjRelease(cond), ObjRelease(root)
            }
            if found
                return res
        }
        if (A_TickCount > end)
            return false
        Sleep(100)
    }
}
; Toggle state of an element: 1 = on, 0 = off, 2 = indeterminate, -1 = can't read.
UiaToggleState(el) {
    st := -1
    try {
        pat := 0
        ComCall(16, el, "int", 10015, "ptr*", &pat)              ; GetCurrentPattern(TogglePattern)
        if pat {
            s := 0
            ComCall(4, pat, "int*", &s)                          ; get_CurrentToggleState
            ObjRelease(pat)
            st := s
        }
    }
    return st
}


; =====================================================================
;  US TIME ZONES
;  Clocks in the menu header, and appointments shown in your own time.
;  US daylight saving: 2nd Sunday of March to 1st Sunday of November.
; =====================================================================
US_ZONES := [["ET", -5], ["CT", -6], ["MT", -7], ["PT", -8], ["AZ", -7]]   ; standard offsets (AZ: no DST)
STATE_ZONE := Map()
for z, states in Map("ET", "ME NH VT MA RI CT NY NJ PA DE MD DC VA WV NC SC GA FL OH MI IN KY"
                   , "CT", "AL MS TN LA AR MO IA MN WI IL TX OK KS NE SD ND"
                   , "MT", "MT WY CO NM UT ID", "AZ", "AZ"
                   , "PT", "CA NV OR WA")
    for st in StrSplit(states, " ")
        STATE_ZONE[st] := z

; Is US daylight saving time on right now?
UsDst() {
    y := A_YYYY
    start := NthSunday(y, 3, 2), stop := NthSunday(y, 11, 1)
    now := A_NowUTC
    ; switch at 2 AM local: ~7:00 UTC in March, ~6:00 UTC in November (Eastern)
    return (now >= DateAdd(start, 7, "Hours") && now < DateAdd(stop, 6, "Hours"))
}

NthSunday(y, m, n) {
    d := y Format("{:02}", m) "01"
    wd := Integer(FormatTime(d, "WDay"))              ; 1 = Sunday
    first := DateAdd(d, Mod(8 - wd, 7), "Days")
    return DateAdd(first, (n - 1) * 7, "Days")
}

; Offset from UTC in minutes for "ET" / "CT" / "MT" / "PT" right now.
ZoneOffset(z) {
    for zz in US_ZONES
        if (zz[1] = z)
            return (zz[2] + ((UsDst() && z != "AZ") ? 1 : 0)) * 60     ; Arizona stays on MST
    return 0
}

ZoneNow(z) => DateAdd(A_NowUTC, ZoneOffset(z), "Minutes")

; "ET 01:23   CT 00:23   MT 23:23   PT 22:23"
UsClocks() {
    out := ""
    for z in ["PT", "MT", "CT", "ET"]                 ; west to east
        out .= (out = "" ? "" : "    ") z " " FormatTime(ZoneNow(z), "HH:mm")
    return out
}

; Cities in states that are split between two zones
CITY_ZONE := Map()
for z, cities in Map("CT", "CROWN POINT,IN|GARY,IN|HAMMOND,IN|MERRILLVILLE,IN|VALPARAISO,IN|MICHIGAN CITY,IN|EVANSVILLE,IN|PORTAGE,IN|LA PORTE,IN|SCHERERVILLE,IN|SCHERERVILLE,IN"
                   . "|BOWLING GREEN,KY|PADUCAH,KY|OWENSBORO,KY|HOPKINSVILLE,KY|HENDERSON,KY|MAYFIELD,KY"
                   . "|PENSACOLA,FL|PANAMA CITY,FL|FORT WALTON BEACH,FL|DESTIN,FL|CRESTVIEW,FL|MARIANNA,FL"
                   . "|IRON MOUNTAIN,MI|MENOMINEE,MI|ESCANABA,MI"
               , "ET", "KNOXVILLE,TN|CHATTANOOGA,TN|JOHNSON CITY,TN|KINGSPORT,TN|BRISTOL,TN|CLEVELAND,TN|MORRISTOWN,TN|OAK RIDGE,TN"
                   . "|LOUISVILLE,KY|LEXINGTON,KY"
               , "MT", "EL PASO,TX|RAPID CITY,SD|SCOTTSBLUFF,NE|GOODLAND,KS|DICKINSON,ND|ONTARIO,OR|ALLIANCE,NE|SIDNEY,NE|STURGIS,SD|SPEARFISH,SD"
               , "PT", "COEUR D'ALENE,ID|LEWISTON,ID|MOSCOW,ID|SANDPOINT,ID|POST FALLS,ID")
    for c in StrSplit(cities, "|")
        CITY_ZONE[c] := z

; Time zone of "CHICAGO, IL" -> "CT" ("" if unknown). Split-state cities first.
PlaceZone(place) {
    if !RegExMatch(StrUpper(place), "([A-Z .'\-]+?)\s*,\s*([A-Z]{2})\b", &m)
        return ""
    key := Trim(m[1]) "," m[2]
    return CITY_ZONE.Has(key) ? CITY_ZONE[key] : STATE_ZONE.Has(m[2]) ? STATE_ZONE[m[2]] : ""
}

; "14:00 - 15:00" at a place -> "CT  ·  22:00 your time" ("" if the zone is unknown)
ApptYourTime(appt, place) {
    z := PlaceZone(place)
    if (z = "")
        return ""
    try {
        m := ToMinutes(RegExReplace(appt, "\s*-.*$"))
        mine := DateDiff(A_Now, A_NowUTC, "Minutes")
        lt := Mod(m - ZoneOffset(z) + mine + 2880, 1440)
        return z "  ·  " Format("{:02}:{:02}", lt // 60, Mod(lt, 60)) " your time"
    }
    return z
}

; =====================================================================
;  REPLY TEXTS  (change them in Menu > Shortcuts: click the text)
;  Saved in front_hotkeys.ini [texts]. Each new line = Enter.
;  Fill-ins work too: {greeting} {load} {driver} {carrier} ...
; =====================================================================
TEXTS_DEF := Map("reply",       "Received,`n`nThank you for hauling!"
               , "replyupd",    "Received,`n`nThank you for the update!"
               , "confirm",     "Hello team,`n`nThank you for confirming the information.`n`nPlease let us know once the driver is {state}."
               , "confirm_you", "Hello {name},`n`nThank you for confirming the information.`n`nPlease let us know once you're {state}."
               , "noanswer",    "Hello team,`n`nI've tried to reach you but couldn't get a hold of anyone.`n`nPlease reach me on my direct phone number below in order to proceed with the shipment."
               , "podreq",      "Hello team,`n`nCould you please send us the POD for this load?"
               , "eta",         "Hello team,`n`nCould you please provide the driver's current location and ETA?"
               , "update_pu",   "Can we get an update on this pickup?"
               , "update_del",  "Can we get an update on this delivery?"
               , "update",      "Can we get an update here?"
               , "driver_intro", "Could you please provide the following details for this load:"
               , "driver_items", "👤 Driver Name`n📱 Driver's Phone`n🚛 Truck #`n🔗 Trailer #`n✅ Empty from Previous Load (Y/N)`n📍 Previous Delivery Location`n⏰ ETA"
               , "driver_end",  "Thank you for your help!"
               , "forward",     "Load successfully delivered. Please see the attached paperwork.")
; Hotkeys whose ✎ edits several texts at once
TEXT_GROUPS := Map("confirm", ["confirm", "confirm_you"], "update", ["update_pu", "update_del", "update"]
                 , "driver", ["driver_intro", "driver_items", "driver_end"])
TEXT_NAMES := Map("update_pu", "Update request  (load not picked up yet)", "update_del", "Update request  (in transit)"
               , "update", "Update request  (status unknown)", "driver_intro", "Driver details: first line"
               , "driver_items", "Driver details: the list (one item per line)", "driver_end", "Driver details: last line"
               , "forward", "Forward the POD: message", "eta", "ETA request",
                  "confirm", "Thank you for confirming  (driver and contact are different people)", "confirm_you", "Thank you for confirming  (the driver is the contact)")

GetText(id) {
    v := ""
    try v := IniRead(INI_FILE, "texts", id, "")
    return v != "" ? StrReplace(v, "\n", "`n") : TEXTS_DEF[id]
}

; Types a reply text: each line typed, Enter between lines.
TypeText(id, extra := "") {
    txt := CustomFill(GetText(id))
    if IsObject(extra)
        for k, v in extra
            txt := StrReplace(txt, k, v)
    TypeLines(txt)
}

TypeLines(txt) {
    lines := StrSplit(txt, "`n", "`r")
    for i, line in lines {
        if (line != "")
            SendText(line)
        if (i < lines.Length)
            Send("{Enter}")
    }
}

TextFn(id) => (*) => TextEditor(id)

TextEditor(id) {
    ids := TEXT_GROUPS.Has(id) ? TEXT_GROUPS[id] : [id]
    W := 480, X := 24, TW := W - 2 * X
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +Owner" (IsObject(MNU.gui) ? MNU.gui.Hwnd : ""))
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)
    g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
    g.AddText("x" X " y18 w" TW, "EDIT THE TEXT")
    y := 40, edits := Map()
    for one in ids {
        g.SetFont("s10 w600 c" UI_TEXT, "Segoe UI")
        g.AddText("x" X " y" y " w" TW, TEXT_NAMES.Has(one) ? TEXT_NAMES[one] : BINDS_DEF.Has(one) ? BINDS_DEF[one][3] : one)
        g.SetFont("s10 w400 c" UI_TEXT, "Segoe UI")
        rows := ids.Length > 2 ? 3 : 5
        edits[one] := g.AddEdit("x" X " y" (y + 22) " w" TW " r" rows " -E0x200 Background" UI_PANEL, GetText(one))
        y += 22 + (rows = 3 ? 70 : 110)
    }
    g.SetFont("s8 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y" y " w" TW, "Each new line = Enter.   Fill-ins: {greeting} {load} {driver} {carrier} {customer} {pickup} {delivery}" (id = "confirm" ? "   {state} = empty / on site   {name} = contact's first name" : ""))
    y += 34
    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    bw := (TW - 16) // 3
    g.AddText("x" X " y" y " w" bw " h34 Center +0x200 Background" UI_ACCENT, "Save").OnEvent("Click", Save)
    g.SetFont("s10 w600 c" UI_DIM, "Segoe UI")
    g.AddText("x" (X + bw + 8) " y" y " w" bw " h34 Center +0x200 Background" UI_PANEL, "Default").OnEvent("Click", Defaults)
    g.AddText("x" (X + 2 * (bw + 8)) " y" y " w" bw " h34 Center +0x200 Background" UI_PANEL, "Cancel").OnEvent("Click", (*) => g.Destroy())
    g.OnEvent("Escape", (*) => g.Destroy())
    H := y + 54
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b, true)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    g.Show("x" (l + (r - l - sw) // 2) " y" (t + (b - t - sh) // 2) " w" W " h" H)
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    return

    Defaults(*) {
        for one, e in edits
            e.Value := TEXTS_DEF[one]
    }
    Save(*) {
        for one, e in edits {
            v := RTrim(StrReplace(e.Value, "`r`n", "`n"), " `n")
            try {
                if (v = "" || v = TEXTS_DEF[one])
                    IniDelete(INI_FILE, "texts", one)
                else
                    IniWrite(StrReplace(v, "`n", "\n"), INI_FILE, "texts", one)
            }
        }
        g.Destroy()
    }
}

; =====================================================================
;  CHANGING THE HOTKEYS  (Menu > Shortcuts, click a key)
;  Saved in front_hotkeys.ini [keys]. Works only while Front is active.
; =====================================================================
BindsLoad() {
    for id, def in BINDS_DEF {
        everywhere := def.Length > 3 && def[4]          ; safety keys: work anywhere, even when paused
        HotIf(everywhere ? "" : CUSTOM_IF)
        opts := everywhere ? "On S" : "On T2"
        if BINDS.Has(id)
            try Hotkey(BINDS[id], "Off")
        keys := IniRead(INI_FILE, "keys", id, def[1])
        try {
            Hotkey(keys, def[2], opts)
            BINDS[id] := keys
        } catch {                                    ; broken entry: back to the default
            try Hotkey(def[1], def[2], opts)
            BINDS[id] := def[1]
        }
        HotIf()
    }
}

; "^!r" -> "Ctrl  Alt  R"
KeyText(keys) {
    out := ""
    while RegExMatch(keys, "^[\^!+#]", &m) {
        out .= Map("^", "Ctrl  ", "!", "Alt  ", "+", "Shift  ", "#", "Win  ")[m[0]]
        keys := SubStr(keys, 2)
    }
    return out (StrLen(keys) = 1 ? StrUpper(keys) : keys)
}

; Name of whatever already uses these keys ("" if free).
KeyInUse(keys, except := "") {
    for k in FIXED_KEYS
        if (k = keys)
            return "a safety key"
    for id, k in BINDS
        if (id != except && k = keys)
            return BINDS_DEF[id][3]
    if CUSTOM.Has(keys)
        return "one of your shortcuts"
    return ""
}

RebindFn(id) => (*) => RebindDialog(id)

RebindDialog(id) {
    W := 380, X := 24, TW := W - 2 * X
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +Owner" (IsObject(MNU.gui) ? MNU.gui.Hwnd : ""))
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)
    g.SetFont("s9 w700 c" UI_ACCENT, "Segoe UI")
    g.AddText("x" X " y18 w" TW, "CHANGE SHORTCUT")
    g.SetFont("s13 w600 c" UI_TEXT, "Segoe UI")
    g.AddText("x" X " y36 w" TW, BINDS_DEF[id][3])
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x" X " y68 w" TW, "Click the box and press the new keys (use Ctrl or Alt)")
    g.SetFont("s12 w400", "Segoe UI")
    hk := g.AddHotkey("x" X " y90 w" TW " h30", BINDS.Has(id) ? BINDS[id] : BINDS_DEF[id][1])
    g.SetFont("s9 w400 c" UI_WARN "", "Segoe UI")
    note := g.AddText("x" X " y128 w" TW " h18", "")
    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    bw := (TW - 16) // 3
    g.AddText("x" X " y152 w" bw " h34 Center +0x200 Background" UI_ACCENT, "Save").OnEvent("Click", Save)
    g.SetFont("s10 w600 c" UI_DIM, "Segoe UI")
    g.AddText("x" (X + bw + 8) " y152 w" bw " h34 Center +0x200 Background" UI_PANEL, "Default").OnEvent("Click", (*) => (hk.Value := BINDS_DEF[id][1]))
    g.AddText("x" (X + 2 * (bw + 8)) " y152 w" bw " h34 Center +0x200 Background" UI_PANEL, "Cancel").OnEvent("Click", (*) => g.Destroy())
    g.OnEvent("Escape", (*) => g.Destroy())
    H := 206
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b, true)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    g.Show("x" (l + (r - l - sw) // 2) " y" (t + (b - t - sh) // 2) " w" W " h" H)
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    hk.Focus()
    return

    Save(*) {
        keys := hk.Value
        if (keys = "")
            return note.Value := "Press the new keys first"
        if !RegExMatch(keys, "[\^!]")
            return note.Value := "Use Ctrl or Alt, so it doesn't type in your emails"
        if (who := KeyInUse(keys, id))
            return note.Value := KeyText(keys) " is already used for: " who
        try IniWrite(keys, INI_FILE, "keys", id)
        BindsLoad()
        g.Destroy()
        if IsObject(MNU.gui) {                        ; show the new keys
            MNU.tab := "short"
            ShowMenu(true)
        }
    }
}

; =====================================================================
;  SNOOZE MENU EDITOR
;  Put the options in the same order as YOUR Front snooze menu, tick 4.
;  The number of Down presses = the option's position in the list.
; =====================================================================
SnoozeLoad() {
    order := StrSplit(IniRead(INI_FILE, "snooze", "order", SNOOZE_DEFAULT[1]), "|")
    picks := StrSplit(IniRead(INI_FILE, "snooze", "picks", SNOOZE_DEFAULT[2]), "|")
    for p in picks                                    ; old 4 h tile -> Later today
        if (p = "4 hours")
            picks[A_Index] := "Later today"
    SnoozeApply(order, picks)
}

SnoozeApply(order, picks) {
    byName := Map()
    for o in SNOOZE_OPTIONS
        byName[o[1]] := o[2]
    tiles := [], downs := Map(), pos := 0
    for name in order {
        if !byName.Has(name)                          ; unknown / old option: not in Front's menu
            continue
        pos++
        for p in picks
            if (p = name && tiles.Length < SNOOZE_MAX) {
                k := String(tiles.Length + 1)
                tiles.Push([k, name, byName[name]])
                downs[k] := pos
            }
    }
    if (tiles.Length < 4)                             ; broken settings: keep what we had
        return false
    SNOOZE_TILES.Length := 0
    for t in tiles
        SNOOZE_TILES.Push(t)
    SNOOZE_PICKS.Clear()
    for k, v in downs
        SNOOZE_PICKS[k] := v
    return true
}

; Tile text: "2:15 PM", "Fri  9:00 AM" or the option's own text.
SnoozeWhen(v, long := false) {
    if !IsNumber(v)
        return v
    if v
        return FormatTime(DateAdd(A_Now, v, "Minutes"), "h:mm tt")
    return long ? "tomorrow 9:00 AM" : FormatTime(DateAdd(A_Now, 1, "Days"), "ddd") "  9:00 AM"
}

SnoozeEditor() {
    order := [], picked := Map()
    for n in StrSplit(IniRead(INI_FILE, "snooze", "order", SNOOZE_DEFAULT[1]), "|")
        order.Push(n)
    for n in StrSplit(IniRead(INI_FILE, "snooze", "picks", SNOOZE_DEFAULT[2]), "|")
        picked[n] := true
    W := 380
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +Owner" (IsObject(MNU.gui) ? MNU.gui.Hwnd : ""))
    g.BackColor := UI_BG
    g.MarginX := 0, g.MarginY := 0
    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)
    g.SetFont("s13 w600 c" UI_TEXT, "Segoe UI")
    g.AddText("x24 y18 w330", "Snooze menu")
    g.SetFont("s9 w400 c" UI_DIM, "Segoe UI")
    g.AddText("x24 y46 w330", "Same order as your Front snooze menu. Tick 4 to 6 for the card.")
    rows := []
    y := 74
    Loop order.Length {
        i := A_Index
        g.SetFont("s11 w700 c" UI_ACCENT, "Segoe UI Symbol")
        tick := g.AddText("x24 y" y " w30 h28 Center +0x200 Background" UI_PANEL)
        g.SetFont("s10 w400 c" UI_TEXT, "Segoe UI")
        name := g.AddText("x62 y" y " w200 h28 +0x200")
        g.SetFont("s9 w700 c" UI_DIM, "Segoe UI Symbol")
        up := g.AddText("x" (W - 92) " y" y " w32 h28 Center +0x200 Background" UI_PANEL, "▲")
        dn := g.AddText("x" (W - 56) " y" y " w32 h28 Center +0x200 Background" UI_PANEL, "▼")
        tick.OnEvent("Click", TickFn(i)), name.OnEvent("Click", TickFn(i))
        up.OnEvent("Click", MoveFn(i, -1)), dn.OnEvent("Click", MoveFn(i, 1))
        rows.Push({tick: tick, name: name})
        y += 32
    }
    g.SetFont("s9 w400 c" UI_WARN "", "Segoe UI")
    note := g.AddText("x24 y" (y + 4) " w330 h18", "")
    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    saveBtn := g.AddText("x24 y" (y + 28) " w160 h36 Center +0x200 Background" UI_ACCENT, "Save")
    saveBtn.OnEvent("Click", Save)
    g.SetFont("s10 w600 c" UI_DIM, "Segoe UI")
    cancelBtn := g.AddText("x196 y" (y + 28) " w160 h36 Center +0x200 Background" UI_PANEL, "Cancel")
    cancelBtn.OnEvent("Click", (*) => g.Destroy())
    g.OnEvent("Escape", (*) => g.Destroy())
    H := y + 84
    Refresh()
    Rounded(g.Hwnd)
    FrontScreen(&l, &t, &r, &b, true)
    sw := Round(W * A_ScreenDPI / 96), sh := Round(H * A_ScreenDPI / 96)
    g.Show("x" (l + (r - l - sw) // 2) " y" (t + (b - t - sh) // 2) " w" W " h" H)
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    return

    TickFn(i) => (*) => Toggle(i)
    MoveFn(i, d) => (*) => Swap(i, d)
    Toggle(i) {
        n := order[i]
        if picked.Has(n)
            picked.Delete(n)
        else
            picked[n] := true
        Refresh()
    }
    Swap(i, d) {
        j := i + d
        if (j < 1 || j > order.Length)
            return
        tmp := order[i], order[i] := order[j], order[j] := tmp
        Refresh()
    }
    Refresh() {
        k := 0
        for i, n in order {
            on := picked.Has(n)
            if on
                k++
            rows[i].tick.Value := on ? k : ""
            rows[i].name.Value := i ".  " n
            rows[i].name.Opt("c" (on ? UI_TEXT : UI_DIM))
            rows[i].name.Redraw()
        }
        note.Value := (picked.Count >= 4 && picked.Count <= SNOOZE_MAX) ? "" : "Tick 4 to " SNOOZE_MAX " (" picked.Count " ticked)"
    }
    Save(*) {
        if (picked.Count < 4 || picked.Count > SNOOZE_MAX)
            return
        o := "", p := ""
        for n in order {
            o .= (o = "" ? "" : "|") n
            if picked.Has(n)
                p .= (p = "" ? "" : "|") n
        }
        try IniWrite(o, INI_FILE, "snooze", "order")
        try IniWrite(p, INI_FILE, "snooze", "picks")
        SnoozeLoad()
        g.Destroy()
    }
}

; =====================================================================
;  POPUP WINDOWS (dark, rounded, open on the screen Front is on)
; =====================================================================

; Colors come from the theme (Menu > Settings > Look). Dark + orange by default.
THEMES := Map("Dark",  {BG: "1F1F24", PANEL: "2D2D34", TEXT: "F2F2F2", DIM: "A6A6B0", HOVER: "3A3A44", BAR: "5A5A68"
                      , GOLD: "FFD54A", GOOD: "6EE7A0", BAD: "FF6B6B", WARN: "FFB347", TODO: "3A2A1E"}
            , "Light", {BG: "F5F5F7", PANEL: "E4E4E9", TEXT: "1F1F24", DIM: "6B6B76", HOVER: "D2D2D9", BAR: "B5B5BF"
                      , GOLD: "B7791F", GOOD: "1E8E4E", BAD: "C62828", WARN: "B45309", TODO: "FFE1C7"}
            , "Echo",  {BG: "F4F7FC", PANEL: "E1E8F5", TEXT: "0B1F4D", DIM: "5A6A8C", HOVER: "C9D6EE", BAR: "A9B8D6"
                      , GOLD: "B7791F", GOOD: "2E9E3E", BAD: "C62828", WARN: "B45309", TODO: "DDF2D8"}   ; Echo: blue-white; pick "Echo" as the color for Echo blue
            , "Echo dark", {BG: "0B1530", PANEL: "16244A", TEXT: "EAF0FF", DIM: "9AA8C8", HOVER: "203262", BAR: "34497A"
                      , GOLD: "FFD54A", GOOD: "6EE7A0", BAD: "FF6B6B", WARN: "FFB347", TODO: "2A2A40"}    ; Echo navy
            , "Glass", {BG: "17191F", PANEL: "262932", TEXT: "F2F3F7", DIM: "A9AEBB", HOVER: "323642", BAR: "4A4F5E"
                      , GOLD: "FFD27A", GOOD: "8FE3A8", BAD: "FF7B6B", WARN: "FFB86B", TODO: "3A2E24"}    ; smoky, see-through; tinted by your color
            , "Glass light", {BG: "EEF0F5", PANEL: "DDE1EA", TEXT: "1A1C22", DIM: "5F6573", HOVER: "CFD4DF", BAR: "AEB4C2"
                      , GOLD: "A86A12", GOOD: "1E8E4E", BAD: "C62828", WARN: "B45309", TODO: "F3E3D3"})   ; frosted white, see-through
ACCENTS := Map("Orange", "FF7A1A", "Blue", "3B82F6", "Green", "16A34A", "Purple", "8B5CF6", "Echo", "0030A2"
             , "Cyan", "06B6D4", "Teal", "14B8A6", "Rose", "F43F5E", "Magenta", "D946EF", "Ice", "38BDF8")   ; all colors work in every theme
ACCENT_LIST := ["Orange", "Blue", "Green", "Purple", "Echo", "Cyan", "Teal", "Rose", "Magenta", "Ice"]
FROSTS := Map()
; Mode + Style -> theme name (and back)
ThemeName(mode, style) => style = "Echo" ? (mode = "Dark" ? "Echo dark" : "Echo")
                        : style = "Glass" ? (mode = "Dark" ? "Glass" : "Glass light") : (mode = "Dark" ? "Dark" : "Light")
; =====================================================================
;  GLASS: only the background is see-through
;  Text, numbers, buttons, panels and the yard stay solid; letters get a soft
;  shadow so they're readable on any wallpaper. How it works: the real menu
;  stays where it is (almost invisible, but it gets every click and key) and a
;  picture of it is painted on top a few times a second, with the background
;  color made see-through. Windows' own drawing (GDI+), nothing to install.
; =====================================================================
GLASS_BG := Map("Smoky", 200, "Clear", 130, "Crystal", 60)   ; background strength (0 = invisible, 255 = solid)
GLASS_SHADOW := 1.7                                            ; letter shadow strength
GLW := Map()                                                   ; every glass window: hwnd -> its picture state
GLASS_FAILED := false                                          ; this PC can't do it: old fade everywhere (real GDI+ failures only)
GLASS_SRC := {file: "", bmp: 0}                                ; the background picture, decoded once

; Old style (whole window faded): only used if the picture method can't work on this PC.
GlassAlpha() => CFG["clarity"] = "Crystal" ? 180 : CFG["clarity"] = "Clear" ? 200 : CFG["clarity"] = "Simple" ? 232 : 226
GlassApply(hwnd) {
    if GlassStart(hwnd)
        return
    try WinSetTransparent(GlassAlpha(), "ahk_id " hwnd)
}

; Tray menu: glass back to the plain fade, menu rebuilt (works even if the menu misbehaves).
GlassToSimple(*) {
    SaveSetting("clarity", "Simple")
    SaveSetting("wall", "Off")                            ; the way out must be the plain fade (picture off too)
    for hw in [GLW*]
        GlassStop(hw)
    GlassSrcFree()
    if IsObject(MNU.gui)
        SetTimer(() => ShowMenu(true), -30)
}

; For pop-up windows (call card, detention, editors...): glass like the menu,
; and movable - drag it by any empty spot.
POPDRAG := Map()
GlassPopup(g) {
    try POPDRAG[g.Hwnd] := true
    if THEME_GLASS
        try GlassApply(g.Hwnd)
}
PopupDrag(hwnd) {
    for h in [POPDRAG*]                                   ; forget closed ones
        if !WinExist("ahk_id " h)
            POPDRAG.Delete(h)
    if THEME_GLASS && GLW.Has(hwnd)
        return GlassDrag(hwnd)                            ; window + its glass picture together
    PostMessage(0xA1, 2, , , "ahk_id " hwnd)              ; plain window: Windows moves it
}

; Background picture changed: every open glass window starts or stops its picture.
GlassRefreshAll() {
    hws := Map()
    for hw in [GLW*]
        hws[hw] := true
    for hw in [POPDRAG*]
        hws[hw] := true
    if IsObject(MNU.gui)
        try hws[MNU.gui.Hwnd] := true
    GlassSrcFree()                                        ; picture/theme changed: decode afresh (kept across menu rebuilds)
    for hw in [hws*] {
        if !WinExist("ahk_id " hw)
            continue
        GlassStop(hw)
        GlassApply(hw)
    }
}

GlassStart(hwnd) {
    global GLASS_FAILED
    static token := 0
    ; Simple: plain fade, unless a background picture is on (then the same light picture path, no extra blur)
    if GLASS_FAILED || (CFG["clarity"] = "Simple" && !(CFG["wall"] = "On" && CFG["wallfile"] != "" && FileExist(CFG["wallfile"])))
        return false
    try {
        if !token {
            DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
            si := Buffer(24, 0), NumPut("UInt", 1, si)
            DllCall("gdiplus\GdiplusStartup", "Ptr*", &token, "Ptr", si, "Ptr", 0)
        }
        if GLW.Has(hwnd)
            GlassStop(hwnd)
        ; the painted picture: on top of the window, clicks go straight through it
        ov := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x80000 +E0x20 +E0x08000000 +Owner" hwnd)
        ov.Show("NA x0 y0 w1 h1")
        G := {ov: ov, ovH: ov.Hwnd, win: hwnd, offX: 0, offY: 0, moving: false, w: 0, h: 0, fw: 0, fh: 0, busy: false, first: true, wallKey: "", wallBmp: 0, bkKey: "", mis: 0, stopReq: false, still: 0, glowKey: "", glowBmp: []
            , full: true, bands: [], look: "", lx: "", ly: "", glowT: 0, idle: 0, path: 0
            , menu: IsObject(MNU.gui) && hwnd = MNU.gui.Hwnd}
        G.tick := GlassTick.Bind(hwnd)
        GLW[hwnd] := G
        if !GlassFrame(G)                      ; couldn't take a picture of the window: old style
            throw Error("no picture")
        WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
        WinGetPos(&px, &py, &pw, &ph, "ahk_id " ov.Hwnd)
        if (px < wx - 2 || py < wy - 2 || px + pw > wx + ww + 2 || py + ph > wy + wh + 2 || pw < ww - 32 || ph < wh - 32)
            throw Error("picture not lined up")   ; safety: never hide the real window behind a wrong picture
        WinSetTransparent(1, "ahk_id " hwnd)  ; the real window: invisible but still clickable
        SetTimer(G.tick, 90)
        return true
    } catch as e {
        if (e.Message != "picture not lined up")   ; a bad spot is not a broken PC: only real GDI+ trouble is permanent
            GLASS_FAILED := true
        GlassStop(hwnd)
        return false
    }
}

GlassStop(hwnd) {
    if !GLW.Has(hwnd)
        return
    G := GLW[hwnd]
    GLW.Delete(hwnd)
    try SetTimer(G.tick, 0)
    if G.busy                                             ; mid-picture: it cleans up itself when done
        G.stopReq := true
    else
        GlassRelease(G)
    try G.ov.Destroy()
    try if WinExist("ahk_id " hwnd)                       ; the real window becomes visible again
        WinSetTransparent(THEME_GLASS ? GlassAlpha() : "Off", "ahk_id " hwnd)
}

; While you drag a window: show it plain, the picture comes back where you drop it.
GlassPause(hwnd) {
    if !GLW.Has(hwnd)
        return
    G := GLW[hwnd]
    try SetTimer(G.tick, 0)
    try WinSetTransparent("Off", "ahk_id " hwnd)
    try G.ov.Hide()
}
GlassResume(hwnd) {
    if !GLW.Has(hwnd)
        return
    G := GLW[hwnd]
    G.full := true                                        ; repaint at the new spot
    try {
        GlassFrame(G)
        G.ov.Show("NA")
        WinSetTransparent(1, "ahk_id " hwnd)
        SetTimer(G.tick, 90)
    }
}

; Picture drifted off its window: start it again (at most 3 times a minute per window,
; after that this window uses the plain fade - never a permanent switch-off).
GlassRestart(hwnd) {
    static stamps := Map()
    now := A_TickCount, keep := []
    for t in (stamps.Has(hwnd) ? stamps[hwnd] : [])
        if (now - t < 60000)
            keep.Push(t)
    stamps[hwnd] := keep
    for h in [stamps*]                                    ; forget closed windows
        if !WinExist("ahk_id " h)
            stamps.Delete(h)
    GlassStop(hwnd)
    if (keep.Length >= 3) {
        try WinSetTransparent(GlassAlpha(), "ahk_id " hwnd)
        return
    }
    keep.Push(now)
    GlassApply(hwnd)
}

GlassTick(hwnd) {
    global GLASS_FAILED
    if !GLW.Has(hwnd) || !WinExist("ahk_id " hwnd) {   ; the window closed
        GlassStop(hwnd)
        SetTimer(, 0)
        return
    }
    G := GLW[hwnd]
    if (G.moving && !GetKeyState("LButton", "P"))        ; drag ended without the usual message: carry on
        G.moving := false, G.full := true
    if G.busy || G.moving                                 ; being dragged: the picture follows on its own
        return
    try {
        if !DllCall("IsWindowVisible", "Ptr", hwnd) || WinGetMinMax("ahk_id " hwnd) = -1 {
            if DllCall("IsWindowVisible", "Ptr", G.ovH)      ; window hidden: its picture too
                G.ov.Hide()
            return
        }
        if !DllCall("MonitorFromWindow", "Ptr", hwnd, "UInt", 0, "Ptr") {   ; completely off every screen: no pictures
            SetTimer(G.tick, 250)
            return
        }
        if !DllCall("IsWindowVisible", "Ptr", G.ovH)
            G.ov.Show("NA")
        act := WinActive("ahk_id " hwnd)
        WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
        mx := CursorX(), my := CursorY()
        over := (mx >= wx && mx < wx + ww && my >= wy && my < wy + wh)
        ; busy = something may change: mouse over it, recent changes, menu animations, party.
        ; Nothing changed for ~10 frames and the mouse is away: look only every 200 ms (instantly fast again on any change)
        busy := over || G.still < 10 || (G.menu && (MNU.fades.Count || MNU.tlOn || MNU.party))
        SetTimer(G.tick, busy ? (G.menu ? 70 : 90) : (!act && !over) ? 400 : 200)   ; animations stay smooth even when the menu isn't active
        GlassFrame(G)
        if !GLW.Has(hwnd) || GLW[hwnd] != G               ; closed or replaced meanwhile: stale tick, quit quietly
            return
        ; safety: the picture must sit right on the window, or the real buttons are somewhere else
        WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
        WinGetPos(&px, &py, &pw, &ph, "ahk_id " G.ovH)
        if (px < wx - 2 || py < wy - 2 || px + pw > wx + ww + 2 || py + ph > wy + wh + 2 || pw < ww - 32 || ph < wh - 32) {
            G.mis++                                       ; off by a bit (window moved meanwhile): repaint; if it stays off, restart
            if (G.mis < 3) {
                G.full := true
                return
            }
            G.mis := 0
            GlassRestart(hwnd)
            return
        }
        G.mis := 0
    } catch {
        if !GLW.Has(hwnd) || GLW[hwnd] != G || !WinExist("ahk_id " hwnd)   ; closed or replaced: not a glass problem
            return
        GLASS_FAILED := true
        GlassStop(hwnd)
        try WinSetTransparent(GlassAlpha(), "ahk_id " hwnd)
    }
}

; Two soft blobs of light in your color, slowly drifting (one cycle ~ a minute).
GLASS_GLOW := true
GlassGlow(G, w, h, a) {
    if !GLASS_GLOW || MNU.party
        return
    gr := G.gG
    blobs := [[0.50, 0.42, 0.30, 0.25, 47, 61, UI_ACCENT, 1.0], [0.48, 0.38, 0.62, 0.70, 71, 53, Mix(UI_ACCENT, "FFFFFF", 0.5), 0.5]]
    key := w "x" h "|" a "|" UI_ACCENT
    if (key != G.glowKey || G.glowBmp.Length != 2) {         ; each blob drawn once into its own small picture
        for gb in G.glowBmp
            if gb[1]
                try DllCall("gdiplus\GdipDisposeImage", "Ptr", gb[1])
        G.glowBmp := []
        for blob in blobs {
            rw := w * blob[1], rh := h * blob[2]
            bw := Ceil(rw * 2) + 2, bh := Ceil(rh * 2) + 2
            alpha := Round(Min(120, 46 + a / 3) * blob[8])
            bmp := 0, g2 := 0, path := 0, brush := 0
            DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", bw, "Int", bh, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &bmp)
            if bmp {
                DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &g2)
                DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
                DllCall("gdiplus\GdipAddPathEllipse", "Ptr", path, "Float", 1, "Float", 1, "Float", rw * 2, "Float", rh * 2)
                DllCall("gdiplus\GdipCreatePathGradientFromPath", "Ptr", path, "Ptr*", &brush)
                DllCall("gdiplus\GdipSetPathGradientCenterColor", "Ptr", brush, "UInt", (alpha << 24) | Integer("0x" blob[7]))
                DllCall("gdiplus\GdipSetPathGradientSurroundColorsWithCount", "Ptr", brush, "UInt*", Integer("0x" blob[7]), "Int*", 1)
                DllCall("gdiplus\GdipFillPath", "Ptr", g2, "Ptr", brush, "Ptr", path)
                DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
                DllCall("gdiplus\GdipDeletePath", "Ptr", path)
                DllCall("gdiplus\GdipDeleteGraphics", "Ptr", g2)
            }
            G.glowBmp.Push([bmp, bw, bh])
        }
        G.glowKey := key
    }
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", gr, "UInt", 0)
    t := A_TickCount / 1000
    for i, blob in blobs {
        gb := G.glowBmp[i]
        if !gb[1]
            continue
        cx := w * (blob[3] + 0.38 * Sin(t * 6.2832 / blob[5]))          ; drifts left/right
        cy := h * (blob[4] + 0.30 * Sin(t * 6.2832 / blob[6] + 1.3))    ; and up/down
        DllCall("gdiplus\GdipDrawImageRect", "Ptr", gr, "Ptr", gb[1], "Float", cx - w * blob[1] - 1, "Float", cy - h * blob[2] - 1
            , "Float", gb[2], "Float", gb[3])
    }
}

; Your background picture, cut to fill the window and softly blurred (made once per size).
; With fx/fy given (screen position of the window) it uses the desktop wallpaper
; instead, cropped to where the window is - never a capture of the screen, so no
; other windows can show up in it.
GlassWall(G, w, h, file := "", fx := "", fy := "") {
    if (file = "")
        file := CFG["wallfile"]
    key := file "|" w "x" h "|" fx "," fy
    if (G.HasProp("wallKey") && G.wallKey = key && G.wallBmp)
        return true
    try {
        if (G.HasProp("wallBmp") && G.wallBmp)
            DllCall("gdiplus\GdipDisposeImage", "Ptr", G.wallBmp)
        G.wallBmp := 0, G.wallKey := key
        if !FileExist(file)
            return false
        iw := 0, ih := 0
        src := GlassSrc(file)                                                 ; decoded once, shared (not freed here)
        if !src
            return false
        DllCall("gdiplus\GdipGetImageWidth", "Ptr", src, "UInt*", &iw)
        DllCall("gdiplus\GdipGetImageHeight", "Ptr", src, "UInt*", &ih)
        if (fx = "") {
            sc := Max(w / iw, h / ih), cw := w / sc, ch := h / sc              ; fill, cut the edges
            sx := (iw - cw) / 2, sy := (ih - ch) / 2
        } else {                                                              ; wallpaper: the part under the window
            hMon := DllCall("MonitorFromPoint", "Int64", (fy << 32) | (fx & 0xFFFFFFFF), "UInt", 2, "Ptr")
            mi := Buffer(40, 0), NumPut("UInt", 40, mi)
            if (!hMon || !DllCall("GetMonitorInfo", "Ptr", hMon, "Ptr", mi))
                return false
            mL := NumGet(mi, 4, "Int"), mT := NumGet(mi, 8, "Int")
            mW := NumGet(mi, 12, "Int") - mL, mH := NumGet(mi, 16, "Int") - mT
            sc := Max(mW / iw, mH / ih)                                       ; wallpaper "fill" on that screen
            sx := ((fx - mL) - (mW - iw * sc) / 2) / sc, sy := ((fy - mT) - (mH - ih * sc) / 2) / sc
            cw := w / sc, ch := h / sc
            sx := Max(0, Min(iw - cw, sx)), sy := Max(0, Min(ih - ch, sy))
        }
        sw := Max(1, w // 6), shh := Max(1, h // 6)                         ; small, then stretched back = soft blur
        small := 0, gs := 0, full := 0, gf := 0
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", sw, "Int", shh, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &small)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", small, "Ptr*", &gs)
        DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gs, "Int", 7)
        DllCall("gdiplus\GdipDrawImageRectRect", "Ptr", gs, "Ptr", src, "Float", 0, "Float", 0, "Float", sw, "Float", shh
            , "Float", sx, "Float", sy, "Float", cw, "Float", ch, "Int", 2, "Ptr", 0, "Ptr", 0, "Ptr", 0)
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &full)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", full, "Ptr*", &gf)
        DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gf, "Int", 6)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", gf, "Int", 4)
        DllCall("gdiplus\GdipDrawImageRectRectI", "Ptr", gf, "Ptr", small, "Int", 0, "Int", 0, "Int", w, "Int", h
            , "Int", 0, "Int", 0, "Int", sw, "Int", shh, "Int", 2, "Ptr", 0, "Ptr", 0, "Ptr", 0)
        DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gs), DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gf)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", small)
        G.wallBmp := full
        return true
    }
    return false
}

; Path of the desktop wallpaper image ("" if none), looked up once a minute.
GlassDesk() {
    static path := "", t := 0
    if (t && A_TickCount - t < 60000)
        return path
    t := A_TickCount, path := ""
    try {
        buf := Buffer(520 * 2, 0)
        if DllCall("user32\SystemParametersInfoW", "UInt", 0x73, "UInt", 520, "Ptr", buf, "UInt", 0)
            path := StrGet(buf, "UTF-16")
    }
    return path
}

GlassRelease(G) {
    GlassFree(G)
    try if (G.wallBmp)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", G.wallBmp)
    G.wallBmp := 0
}

GlassFree(G) {
    for k in ["gC", "gO", "gS", "gG", "gB"]
        if (G.HasProp(k) && G.%k%)
            try DllCall("gdiplus\GdipDeleteGraphics", "Ptr", G.%k%)
    for k in ["bmpCap", "bmpOut", "bmpC", "bmpS", "bmpG", "bmpB"]
        if (G.HasProp(k) && G.%k%)
            try DllCall("gdiplus\GdipDisposeImage", "Ptr", G.%k%)
    for k in ["iaKey", "iaShadow"]
        if (G.HasProp(k) && G.%k%)
            try DllCall("gdiplus\GdipDisposeImageAttributes", "Ptr", G.%k%)
    if (G.HasProp("path") && G.path)
        try DllCall("gdiplus\GdipDeletePath", "Ptr", G.path)
    G.path := 0
    for k in ["hdcCap", "hdcOut"]
        if (G.HasProp(k) && G.%k%)
            try DllCall("DeleteDC", "Ptr", G.%k%)
    for k in ["hbmCap", "hbmOut"]
        if (G.HasProp(k) && G.%k%)
            try DllCall("DeleteObject", "Ptr", G.%k%)
    for k in ["gC", "gO", "gS", "gG", "gB", "bmpCap", "bmpOut", "bmpC", "bmpS", "bmpG", "bmpB", "iaKey", "iaShadow", "hdcCap", "hdcOut", "hbmCap", "hbmOut"]
        G.%k% := 0
    G.bkKey := ""
    if (G.HasProp("glowBmp") && IsObject(G.glowBmp))
        for gb in G.glowBmp
            if gb[1]
                try DllCall("gdiplus\GdipDisposeImage", "Ptr", gb[1])
    G.glowBmp := [], G.glowKey := ""
    G.w := 0, G.h := 0, G.fw := 0, G.fh := 0
}

; A 32-bit picture in memory that both Windows drawing and GDI+ can use.
GlassDib(w, h, &hdc, &hbm, &bits) {
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)
    hdc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    bits := 0
    hbm := DllCall("CreateDIBSection", "Ptr", hdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits, "Ptr", 0, "UInt", 0, "Ptr")
    DllCall("SelectObject", "Ptr", hdc, "Ptr", hbm)
}

; Takes a picture of the window and paints it see-through on top. Returns false if
; Windows gave back an empty picture (then the old fade is used instead).
GlassFrame(G) {
    if G.busy                                             ; already painting this window
        return true
    G.busy := true
    wasCrit := A_IsCritical                               ; uninterruptible: a drag can't cut a picture in half
    Critical("On")
    try {
        m := G.win
        WinGetPos(&x, &y, &w, &h, "ahk_id " m)
        if (w < 10 || h < 10)
            return true
        ; windows with a title bar have an invisible border: paint only the visible part
        fx := x, fy := y, fw := w, fh := h, rc := Buffer(16, 0)
        if ((WinGetStyle("ahk_id " m) & 0xC00000) = 0xC00000      ; only windows with a title bar (call card)
            && !DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", m, "UInt", 9, "Ptr", rc, "UInt", 16)) {
            bx := NumGet(rc, 0, "Int"), by := NumGet(rc, 4, "Int")
            bw := NumGet(rc, 8, "Int") - bx, bh := NumGet(rc, 12, "Int") - by
            ; trust it only if it's the same window minus a thin border (screens with
            ; different scaling report other units: then paint the whole window)
            if (bw <= w && bh <= h && w - bw <= 30 && h - bh <= 30 && bx >= x && by >= y && bx - x <= 15 && by - y <= 15)
                fx := bx, fy := by, fw := bw, fh := bh
        }
        ox := fx - x, oy := fy - y
        G.offX := ox, G.offY := oy
        if (w != G.w || h != G.h || fw != G.fw || fh != G.fh) {   ; first time or resized: new buffers
            GlassFree(G)
            G.w := w, G.h := h, G.fw := fw, G.fh := fh
            GlassDib(w, h, &a, &b, &c), G.hdcCap := a, G.hbmCap := b, G.bitsCap := c
            GlassDib(fw, fh, &a, &b, &c), G.hdcOut := a, G.hbmOut := b, G.bitsOut := c
            gw := Max(1, fw // 4), gh := Max(1, fh // 4), bmp := 0
            DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", fw, "Int", fh, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &bmp), G.bmpB := bmp
            DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", w * 4, "Int", 0x22009, "Ptr", G.bitsCap, "Ptr*", &bmp), G.bmpCap := bmp
            DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", fw, "Int", fh, "Int", fw * 4, "Int", 0xE200B, "Ptr", G.bitsOut, "Ptr*", &bmp), G.bmpOut := bmp
            DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", fw, "Int", fh, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &bmp), G.bmpC := bmp
            DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", Max(1, fw // 2), "Int", Max(1, fh // 2), "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &bmp), G.bmpS := bmp
            DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", gw, "Int", gh, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &bmp), G.bmpG := bmp
            for pair in [["bmpC", "gC"], ["bmpOut", "gO"], ["bmpS", "gS"], ["bmpG", "gG"], ["bmpB", "gB"]] {
                gr := 0
                DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", G.%pair[1]%, "Ptr*", &gr)
                G.%pair[2]% := gr
            }
            DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", G.gS, "Int", 6)    ; soft shadow
            DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", G.gC, "Int", 5)    ; 1:1 copies: fastest mode
            DllCall("gdiplus\GdipSetCompositingQuality", "Ptr", G.gC, "Int", 1)
            DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", G.gO, "Int", 4)
            DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", G.gG, "Int", 4)
            DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", G.gB, "Int", 4)
            path := 0, d := Round(16 * A_ScreenDPI / 96)                       ; the rounded shape, made once per size
            DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
            DllCall("gdiplus\GdipAddPathArcI", "Ptr", path, "Int", 0, "Int", 0, "Int", d, "Int", d, "Float", 180, "Float", 90)
            DllCall("gdiplus\GdipAddPathArcI", "Ptr", path, "Int", fw - d - 1, "Int", 0, "Int", d, "Int", d, "Float", 270, "Float", 90)
            DllCall("gdiplus\GdipAddPathArcI", "Ptr", path, "Int", fw - d - 1, "Int", fh - d - 1, "Int", d, "Int", d, "Float", 0, "Float", 90)
            DllCall("gdiplus\GdipAddPathArcI", "Ptr", path, "Int", 0, "Int", fh - d - 1, "Int", d, "Int", d, "Float", 90, "Float", 90)
            DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)
            G.path := path, G.full := true, G.bands := [], G.glowT := 0
            ; background color -> see-through (a tiny range, for slightly off pixels)
            bg := Integer("0x" UI_BG), lo := 0xFF000000, hi := 0xFF000000
            for sh in [16, 8, 0]
                ch := (bg >> sh) & 0xFF, lo |= Max(0, ch - 2) << sh, hi |= Min(255, ch + 2) << sh
            ia := 0
            DllCall("gdiplus\GdipCreateImageAttributes", "Ptr*", &ia), G.iaKey := ia
            DllCall("gdiplus\GdipSetImageAttributesColorKeys", "Ptr", ia, "Int", 0, "Int", 1, "UInt", lo, "UInt", hi)
            ; shadow: every solid pixel -> background color, a bit stronger
            cm := Buffer(100, 0)
            NumPut("Float", GLASS_SHADOW, cm, (3 * 5 + 3) * 4)
            NumPut("Float", ((bg >> 16) & 0xFF) / 255, "Float", ((bg >> 8) & 0xFF) / 255, "Float", (bg & 0xFF) / 255, "Float", 0, "Float", 1, cm, 4 * 5 * 4)
            DllCall("gdiplus\GdipCreateImageAttributes", "Ptr*", &ia), G.iaShadow := ia
            DllCall("gdiplus\GdipSetImageAttributesColorMatrix", "Ptr", ia, "Int", 0, "Int", 1, "Ptr", cm, "Ptr", 0, "Int", 0)
        }
        ; 1) picture of the real window (with everything inside it)
        if !DllCall("PrintWindow", "Ptr", m, "Ptr", G.hdcCap, "UInt", 2)
            return false
        DllCall("GdiFlush")
        if G.first {                                       ; make sure Windows really gave us a picture
            G.first := false, seen := 0
            Loop 40 {
                px := NumGet(G.bitsCap, ((Mod(A_Index * 7919, h) * w) + Mod(A_Index * 104729, w)) * 4, "UInt") & 0xFFFFFF
                seen |= px
            }
            if !seen
                return false
        }
        ; 2) which strips changed? (fingerprint per 32-pixel strip: only those get redone)
        bandH := 32, nb := Ceil(h / bandH), spans := []
        if (G.bands.Length != nb) {
            G.bands := []
            Loop nb
                G.bands.Push(-1)
        }
        Loop nb {
            r0 := (A_Index - 1) * bandH, rows := Min(bandH, h - r0)
            c := DllCall("ntdll\RtlComputeCrc32", "UInt", 0, "Ptr", G.bitsCap + r0 * w * 4, "UInt", rows * w * 4, "UInt")
            if (c = G.bands[A_Index])
                continue
            G.bands[A_Index] := c
            y0 := Max(0, r0 - oy - 8), y1 := Min(fh, r0 + rows - oy + 8)   ; +8: the shadow spreads a little
            if (y1 <= y0)
                continue
            if (spans.Length && y0 <= spans[spans.Length][2])
                spans[spans.Length][2] := Max(spans[spans.Length][2], y1)
            else
                spans.Push([y0, y1])
        }
        look := CFG["clarity"] "|" CFG["wall"] "|" CFG["wallfile"]
        now := A_TickCount, glowDue := GLASS_GLOW && !MNU.party && now - G.glowT >= 350
        moved := fx != G.lx || fy != G.ly || look != G.look
        G.still := (spans.Length || moved || G.full) ? 0 : G.still + 1   ; frames in a row with nothing changed (slows the tick)
        if (!spans.Length && !moved && !glowDue && !G.full) {
            G.idle++
            return true
        }
        G.idle := spans.Length ? 0 : G.idle, G.lx := fx, G.ly := fy, G.look := look
        a := GLASS_BG.Has(CFG["clarity"]) ? GLASS_BG[CFG["clarity"]] : CFG["clarity"] = "Simple" ? 215 : 200
        ; 3) for the changed strips: the window without its background + soft shadow under letters
        for sp in spans {
            DllCall("gdiplus\GdipSetClipRectI", "Ptr", G.gC, "Int", 0, "Int", sp[1], "Int", fw, "Int", sp[2] - sp[1], "Int", 0)
            DllCall("gdiplus\GdipGraphicsClear", "Ptr", G.gC, "UInt", 0)
            DllCall("gdiplus\GdipDrawImageRectRectI", "Ptr", G.gC, "Ptr", G.bmpCap, "Int", 0, "Int", 0, "Int", fw, "Int", fh
                , "Int", ox, "Int", oy, "Int", fw, "Int", fh, "Int", 2, "Ptr", G.iaKey, "Ptr", 0, "Ptr", 0)
            DllCall("gdiplus\GdipResetClip", "Ptr", G.gC)
            s0 := Max(0, sp[1] // 2 - 1), s1 := Min(fh // 2 + 1, sp[2] // 2 + 2)
            DllCall("gdiplus\GdipSetClipRectI", "Ptr", G.gS, "Int", 0, "Int", s0, "Int", fw // 2 + 1, "Int", s1 - s0, "Int", 0)
            DllCall("gdiplus\GdipGraphicsClear", "Ptr", G.gS, "UInt", 0)
            DllCall("gdiplus\GdipDrawImageRectRectI", "Ptr", G.gS, "Ptr", G.bmpC, "Int", 0, "Int", 0, "Int", Max(1, fw // 2), "Int", Max(1, fh // 2)
                , "Int", 0, "Int", 0, "Int", fw, "Int", fh, "Int", 2, "Ptr", G.iaShadow, "Ptr", 0, "Ptr", 0)
            DllCall("gdiplus\GdipResetClip", "Ptr", G.gS)
        }
        ; 4) the glow: drawn small, a few times a second, stretched on the glass
        gw := Max(1, fw // 4), gh := Max(1, fh // 4)
        if glowDue {
            G.glowT := now
            DllCall("gdiplus\GdipGraphicsClear", "Ptr", G.gG, "UInt", 0)
            GlassGlow(G, gw, gh, a)
        }
        ; 5) put it together - the whole window if the glow/spot/settings changed, else only the changed strips
        ; the backdrop (picture + tint) is cached: rebuilt only when the spot, size or look changes
        bkKey := fx "," fy "|" fw "x" fh "|" look "|" a "|" UI_BG "|" GlassDesk()
        rebuilt := bkKey != G.bkKey
        if rebuilt {
            GlassBack(G, fw, fh, fx, fy, a)
            G.bkKey := bkKey
        }
        comp := (G.full || moved || glowDue || rebuilt) ? [[0, fh]] : spans
        G.full := false
        gO := G.gO
        for sp in comp {
            ry := sp[1], rh := sp[2] - sp[1]
            DllCall("gdiplus\GdipSetClipRectI", "Ptr", gO, "Int", 0, "Int", ry, "Int", fw, "Int", rh, "Int", 0)
            DllCall("gdiplus\GdipGraphicsClear", "Ptr", gO, "UInt", 0)
            DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gO, "Int", 5)
            DllCall("gdiplus\GdipDrawImageRectRectI", "Ptr", gO, "Ptr", G.bmpB, "Int", 0, "Int", 0, "Int", fw, "Int", fh
                , "Int", 0, "Int", 0, "Int", fw, "Int", fh, "Int", 2, "Ptr", 0, "Ptr", 0, "Ptr", 0)   ; the cached tinted glass
            DllCall("gdiplus\GdipSetClipPath", "Ptr", gO, "Ptr", G.path, "Int", 1)      ; glow: inside the rounded shape
            DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gO, "Int", 6)
            if (GLASS_GLOW && !MNU.party)
                DllCall("gdiplus\GdipDrawImageRectRectI", "Ptr", gO, "Ptr", G.bmpG, "Int", 0, "Int", 0, "Int", fw, "Int", fh
                    , "Int", 0, "Int", 0, "Int", gw, "Int", gh, "Int", 2, "Ptr", 0, "Ptr", 0, "Ptr", 0)
            DllCall("gdiplus\GdipSetClipRectI", "Ptr", gO, "Int", 0, "Int", ry, "Int", fw, "Int", rh, "Int", 0)
            if (a < 230)
                DllCall("gdiplus\GdipDrawImageRectRectI", "Ptr", gO, "Ptr", G.bmpS, "Int", 0, "Int", 0, "Int", fw, "Int", fh
                    , "Int", 0, "Int", 0, "Int", Max(1, fw // 2), "Int", Max(1, fh // 2), "Int", 2, "Ptr", 0, "Ptr", 0, "Ptr", 0)
            DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gO, "Int", 5)            ; the window itself: 1:1, fastest
            DllCall("gdiplus\GdipDrawImageRectRectI", "Ptr", gO, "Ptr", G.bmpC, "Int", 0, "Int", 0, "Int", fw, "Int", fh
                , "Int", 0, "Int", 0, "Int", fw, "Int", fh, "Int", 2, "Ptr", 0, "Ptr", 0, "Ptr", 0)
            DllCall("gdiplus\GdipResetClip", "Ptr", gO)
        }
        DllCall("gdiplus\GdipFlush", "Ptr", gO, "Int", 1)
        ; 6) show it, exactly over the window - unless the window moved while we painted (then repaint next time)
        WinGetPos(&x2, &y2, &w2, &h2, "ahk_id " m)
        if (x2 != x || y2 != y || w2 != w || h2 != h || G.moving) {
            G.full := true
            return true
        }
        pt := Buffer(8), NumPut("Int", fx, "Int", fy, pt)
        sz := Buffer(8), NumPut("Int", fw, "Int", fh, sz)
        src := Buffer(8, 0)
        DllCall("UpdateLayeredWindow", "Ptr", G.ovH, "Ptr", 0, "Ptr", pt, "Ptr", sz, "Ptr", G.hdcOut
            , "Ptr", src, "UInt", 0, "UInt*", 0x01FF0000, "UInt", 2)
        return true
    } finally {
        G.busy := false
        Critical(wasCrit ? "On" : "Off")
        if (G.HasProp("stopReq") && G.stopReq)         ; the window closed while painting
            GlassRelease(G)
    }
}

; The cached glass backdrop: your picture (or the desktop wallpaper) softly blurred
; plus the tint, in the rounded shape. Redone only when spot/size/look changes.
GlassBack(G, fw, fh, fx, fy, a) {
    gB := G.gB, br := 0, ia := 0
    wallOK := CFG["wall"] = "On" && CFG["wallfile"] != "" && GlassWall(G, fw, fh)
    if !wallOK                                             ; no picture picked: the desktop wallpaper under the window
        wallOK := GlassDesk() != "" && GlassWall(G, fw, fh, GlassDesk(), fx, fy)
    DllCall("gdiplus\GdipResetClip", "Ptr", gB)
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", gB, "UInt", 0)
    DllCall("gdiplus\GdipSetClipPath", "Ptr", gB, "Ptr", G.path, "Int", 1)      ; inside the rounded shape
    DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gB, "Int", 6)
    if (wallOK && G.wallBmp) {                             ; your picture, softly blurred
        cm := Buffer(100, 0)
        for i in [0, 6, 12, 24]
            NumPut("Float", 1, cm, i * 4)
        NumPut("Float", Min(255, a + 80) / 255, cm, 18 * 4)
        DllCall("gdiplus\GdipCreateImageAttributes", "Ptr*", &ia)
        DllCall("gdiplus\GdipSetImageAttributesColorMatrix", "Ptr", ia, "Int", 0, "Int", 1, "Ptr", cm, "Ptr", 0, "Int", 0)
        DllCall("gdiplus\GdipDrawImageRectRectI", "Ptr", gB, "Ptr", G.wallBmp, "Int", 0, "Int", 0, "Int", fw, "Int", fh
            , "Int", 0, "Int", 0, "Int", fw, "Int", fh, "Int", 2, "Ptr", ia, "Ptr", 0, "Ptr", 0)
        DllCall("gdiplus\GdipDisposeImageAttributes", "Ptr", ia)
    }
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", ((wallOK ? Round(a * 0.55) : a) << 24) | Integer("0x" UI_BG), "Ptr*", &br)
    DllCall("gdiplus\GdipFillPath", "Ptr", gB, "Ptr", br, "Ptr", G.path)        ; the tinted glass
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    DllCall("gdiplus\GdipResetClip", "Ptr", gB)
}

; The picture file decoded once (kept until the last glass window closes).
GlassSrc(file) {
    global GLASS_SRC
    if (GLASS_SRC.file = file && GLASS_SRC.bmp)
        return GLASS_SRC.bmp
    GlassSrcFree()
    src := 0
    DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", file, "Ptr*", &src)
    GLASS_SRC.file := file, GLASS_SRC.bmp := src
    return src
}
GlassSrcFree() {
    global GLASS_SRC
    if GLASS_SRC.bmp
        try DllCall("gdiplus\GdipDisposeImage", "Ptr", GLASS_SRC.bmp)
    GLASS_SRC.bmp := 0, GLASS_SRC.file := ""
}

; Frosted: keeps the frosted layer exactly behind the menu (moves, resizes,
; minimizes, full screen) - checked a few times a second.
BackdropSync() {
    try {
        bd := MNU.bd
        if !IsObject(bd) {
            SetTimer(BackdropSync, 0)
            return
        }
        if !IsObject(MNU.gui) {
            SetTimer(BackdropSync, 0)
            MNU.bd := ""
            bd.Destroy()
            return
        }
        m := MNU.gui.Hwnd
        if !DllCall("IsWindowVisible", "Ptr", m) || WinGetMinMax("ahk_id " m) = -1 {
            bd.Hide()
            return
        }
        WinGetPos(&x, &y, &w, &h, "ahk_id " m)
        WinGetPos(&bx, &by, &bw, &bh, "ahk_id " bd.Hwnd)
        if !DllCall("IsWindowVisible", "Ptr", bd.Hwnd)
            bd.Show("NA")
        if (x != bx || y != by || w != bw || h != bh)
            WinMove(x, y, w, h, "ahk_id " bd.Hwnd)
    }
}
UI_BG := "1F1F24", UI_PANEL := "2D2D34", UI_TEXT := "F2F2F2", UI_DIM := "A6A6B0", UI_ACCENT := "FF7A1A"
UI_HOVER := "3A3A44", UI_BAR := "5A5A68", UI_GOLD := "FFD54A", UI_GOOD := "6EE7A0", UI_BAD := "FF6B6B"
UI_WARN := "FFB347", UI_TODO := "3A2A1E", THEME_LIGHT := false, THEME_GLASS := false

; Blend two "RRGGBB" colors: amount of a (0..1) over b.
Mix(a, b, amount) {
    ca := Integer("0x" a), cb := Integer("0x" b), out := 0
    for sh in [16, 8, 0]
        out |= Round(((ca >> sh) & 0xFF) * amount + ((cb >> sh) & 0xFF) * (1 - amount)) << sh
    return Format("{:06X}", out)
}

ApplyTheme() {
    global UI_BG, UI_PANEL, UI_TEXT, UI_DIM, UI_HOVER, UI_BAR, UI_GOLD, UI_GOOD, UI_BAD, UI_WARN, UI_TODO, UI_ACCENT, THEME_LIGHT, THEME_GLASS
    t := THEMES.Has(CFG["theme"]) ? THEMES[CFG["theme"]] : THEMES["Dark"]
    UI_BG := t.BG, UI_PANEL := t.PANEL, UI_TEXT := t.TEXT, UI_DIM := t.DIM, UI_HOVER := t.HOVER, UI_BAR := t.BAR
    UI_GOLD := t.GOLD, UI_GOOD := t.GOOD, UI_BAD := t.BAD, UI_WARN := t.WARN, UI_TODO := t.TODO
    UI_ACCENT := t.HasProp("ACCENT") ? t.ACCENT                 ; a brand theme brings its own color
               : ACCENTS.Has(CFG["accent"]) ? ACCENTS[CFG["accent"]] : ACCENTS["Orange"]
    THEME_LIGHT := (CFG["theme"] = "Light" || CFG["theme"] = "Echo" || CFG["theme"] = "Glass light")
    THEME_GLASS := (CFG["theme"] = "Glass" || CFG["theme"] = "Glass light")
    CFG["mode"] := THEME_LIGHT ? "Light" : "Dark"     ; for the Mode / Style buttons
    CFG["style"] := THEME_GLASS ? "Glass" : InStr(CFG["theme"], "Echo") ? "Echo" : "Classic"
    if THEME_GLASS {                                  ; glass: panels and buttons take a tint of your color
        k := THEME_LIGHT ? 0.6 : 1                    ; frosted white needs a lighter tint
        UI_PANEL := Mix(UI_ACCENT, t.BG, 0.20 * k), UI_HOVER := Mix(UI_ACCENT, t.BG, 0.34 * k)
        UI_BAR := Mix(UI_ACCENT, t.BG, 0.50 * k), UI_TODO := Mix(UI_ACCENT, t.BG, 0.28 * k)
    }
}

; Shows a popup. With a prompt it has an input box and returns what you
; typed ("" if you cancel). Without a prompt it's just a message with OK.
; Enter = OK, Esc = cancel.
; confirm = true: buttons are Send / Cancel (returns "ok" only for Send)
Popup(title, info := "", prompt := "", confirm := false) {
    res := {ok: false, value: ""}
    W := 440
    g := Gui("+AlwaysOnTop -Caption +ToolWindow")
    g.BackColor := UI_BG
    g.MarginX := 0
    g.MarginY := 0

    g.AddText("x0 y0 w" W " h5 Background" UI_ACCENT)                ; orange strip on top
    g.SetFont("s14 w600 c" UI_TEXT, "Segoe UI")
    g.AddText("x26 y22 w" (W - 52), title)

    if (info != "") {
        g.SetFont("s10 w400 c" UI_TEXT, "Consolas")                   ; lines up the columns
        padded := "`n" RegExReplace(info, "m)^", "   ") "`n"
        g.AddText("x26 y+14 w" (W - 52) " Background" UI_PANEL, padded)
    }

    if (prompt != "") {
        g.SetFont("s10 w400 c" UI_DIM, "Segoe UI")
        g.AddText("x26 y+16 w" (W - 52), prompt)
        g.SetFont("s16 w400 c" UI_TEXT, "Segoe UI")
        edit := g.AddEdit("x26 y+6 w" (W - 52) " r1 -E0x200 Background" UI_PANEL)
    }

    g.SetFont("s10 w600 cFFFFFF", "Segoe UI")
    btnW := (prompt != "" || confirm) ? (W - 52 - 12) // 2 : W - 52
    ok := g.AddText("x26 y+20 w" btnW " h38 Center +0x200 Background" UI_ACCENT, confirm ? "Send   (Enter)" : "OK   (Enter)")
    ok.OnEvent("Click", Submit)
    if (prompt != "" || confirm) {
        g.SetFont("s10 w600 c" UI_DIM, "Segoe UI")
        cancel := g.AddText("x+12 w" btnW " h38 Center +0x200 Background" UI_PANEL, "Cancel   (Esc)")
        cancel.OnEvent("Click", Close)
    }
    g.AddText("x0 y+0 w1 h24")                                      ; bottom space
    g.AddButton("x-200 y-200 w10 h10 Default").OnEvent("Click", Submit)   ; makes Enter work
    g.OnEvent("Escape", Close)
    g.OnEvent("Close", Close)

    ; Center on the screen Front is on
    Rounded(g.Hwnd)
    g.Show("Hide AutoSize")
    g.GetPos(, , &gw, &gh)
    FrontScreen(&l, &t, &r, &b)
    g.Show("x" (l + (r - l - gw) // 2) " y" (t + (b - t - gh) // 2))
    GlassPopup(g)                                        ; glass theme: see-through like the menu
    if (prompt != "")
        edit.Focus()
    hwnd := g.Hwnd
    ModalWait(hwnd)
    return res.ok ? res.value : ""

    Submit(*) {
        res.ok := true
        res.value := (prompt != "") ? Trim(edit.Value) : "ok"
        g.Destroy()
    }
    Close(*) {
        g.Destroy()
    }
}

; Rounded corners (Windows 11) and a dark frame.
Rounded(hwnd) {
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hwnd, "UInt", 33, "Int*", 2, "UInt", 4)
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hwnd, "UInt", 20, "Int*", 1, "UInt", 4)
}

; Work area of the screen the Front window is on (falls back to the main one).
FrontScreen(&l, &t, &r, &b, useActive := false) {
    hwnd := (EDGE_WIN && !useActive) ? EDGE_WIN : WinExist("A")
    hMon := DllCall("MonitorFromWindow", "Ptr", hwnd, "UInt", 2, "Ptr")   ; 2 = nearest screen
    mi := Buffer(40, 0)
    NumPut("UInt", 40, mi)
    if (hMon && DllCall("GetMonitorInfo", "Ptr", hMon, "Ptr", mi)) {
        l := NumGet(mi, 20, "Int"), t := NumGet(mi, 24, "Int")
        r := NumGet(mi, 28, "Int"), b := NumGet(mi, 32, "Int")
        return
    }
    MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
}


; =====================================================================
;  SHARED HELPERS
; =====================================================================

; Pauses. (Before anything is pasted or typed, CheckPlace makes sure the
; cursor is somewhere sensible; see PLACEMENT CHECK.)
Short() => Sleep(Round(WAIT_SHORT * 1000))
Load()  => Sleep(Round(WAIT_LOAD * 1000))

EDGE_WIN := 0
BackToFront() {
    if (EDGE_WIN && WinExist("ahk_id " EDGE_WIN) && !WinActive("ahk_id " EDGE_WIN)) {
        WinActivate("ahk_id " EDGE_WIN)
        WinWaitActive("ahk_id " EDGE_WIN, , 1)
    }
}

; Puts the cursor at the very start of the email body before typing, so
; nothing (like a stray space) ends up in front of the text.
StartOfBody() {
    CheckPlace()
    Send("^{Home}")
    Short()
}

; First capture group of a regex, or "" if no match
Grab(text, pattern) => RegExMatch(text, pattern, &m) ? m[1] : ""

; The email inside one contact block (e.g. "Primary Contact"): looks only at the next few
; non-empty lines and stops at the next block label, so an empty block returns "" instead
; of the next email on the page (the carrier's).
SectionEmail(raw, labelRx) {
    if !RegExMatch(raw, "i)(?:^|[\r\n])[ \t]*" labelRx "[ \t]*:?[ \t]*(?=[\r\n]|$)", &m)
        return ""
    rest := SubStr(raw, m.Pos + m.Len)
    stop := "i)^\s*(Ordered\s*By|Primary\s*Contact|Booked\s*By|Carrier\s*(Contact|Information|Id)?|Driver|Dispatch|Shipper|Consignee|Stops?|Pick\s*up|Delivery|Billing|Bill\s*To|Customer|Booking\s*Information|Equipment|Rate|Notes?)\s*:?\s*$"
    n := 0
    for line in StrSplit(rest, "`n", "`r") {
        if (Trim(line) = "")
            continue
        if RegExMatch(line, stop)
            break
        if RegExMatch(line, "i)\b" EMAIL "\b", &e)
            return e[1]
        if (++n >= 4)
            break
    }
    return ""
}

; "City, ST" in capitals, found on the line after a label (Origin / Destination)
City(raw, label) => StrUpper(Trim(Grab(raw, "i)" label "\s*[\r\n]+\s*([A-Z\s]+,\s*[A-Z]{2})")))

; Pull every field we need out of the copied load summary
ParseLoad(raw) {
    return {
        load:      Grab(raw, "^\s*(\d{6,9})") || Grab(raw, "(\d{6,9})"),
        origin:    City(raw, "Origin"),
        dest:      City(raw, "Destination"),
        name:      StrTitle(Trim(Grab(raw, "i)Carrier\s*Contact\s*[\r\n]+\s*([A-Za-z]+)"))),
        email:     Grab(raw, "i)Carrier\s*Contact[\s\S]*?\b" EMAIL "\b"),
        rep:       Grab(raw, "i)Booked\s*By[\s\S]*?\b" EMAIL "\b"),
        ordFull:   StrTitle(Trim(Grab(raw, "i)Ordered\s*By\s*[\r\n]+\s*([^\r\n@]+)"))),
        ordEmail:  SectionEmail(raw, "Ordered\s*By"),       ; only inside its own block: an empty block
        primEmail: SectionEmail(raw, "Primary\s*Contact"),  ; must never grab the carrier's / our email further down
        carrierFull: StrTitle(Trim(Grab(raw, "i)Carrier\s*Contact\s*[\r\n]+\s*([^\r\n@]+)")
                                || Grab(raw, "i)User\s*Name\s*[\r\n]+\s*([^\r\n@\t]+)"))),   ; EchoDrive email: Booked By > User Name
        carrierId: Grab(raw, "i)Carrier\s*Id\s*[\r\n]+\s*(L\d+)") || Grab(raw, "\((L\d{4,})\)")
                || Grab(raw, "i)\bCarrier\s*[\r\n]+[^\r\n]+[\r\n]+\s*(L\d{4,})\b"),          ; load page: Carrier / name / L123456
        mc:        Grab(raw, "i)\bMC\s*[#:]?\s*(\d{4,8})\b"),
        driver:    StrTitle(Trim(Grab(raw, "i)Driver(?:'s)?\s*(?:1\s*)?(?:Name)?\s*[:\r\n]+\s*([A-Za-z][A-Za-z'\-]+(?: [A-Za-z][A-Za-z'\-]+)?)")))
    }
}

; Customer addresses: Ordered By + Primary Contact (no blanks, no duplicates)
CustomerEmails(info) {
    list := []
    for addr in [info.ordEmail, info.primEmail] {
        if (addr = "")
            continue
        if (info.HasProp("email") && addr = info.email) || (info.HasProp("rep") && addr = info.rep)
            continue                                  ; never the carrier's or our own address
        dup := false
        for x in list
            if (x = addr)
                dup := true
        if !dup
            list.Push(addr)
    }
    return list
}

; "123456 // CITY, ST - CITY, ST"  (head defaults to the load number)
BuildSubject(info, head := "") {
    if (head = "")
        head := info.load
    route := (info.origin != "" && info.dest != "") ? info.origin " - " info.dest : ""
    return (head != "" && route != "") ? head " // " route : head . route
}

TimeGreeting() {
    h := CtHour()                                     ; the people you write to are on US time
    return h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : "Good evening"
}

Greeting(name) => TimeGreeting() ", " (name != "" ? name : "Team") ","

; Paste via clipboard. Skips empty text.
PasteText(text, thenEnter := false) {
    if (text = "")
        return
    CheckPlace()
    A_Clipboard := text
    Sleep(80)                   ; clipboard needs a moment, not a full pause
    Send("^v")
    Short()
    if thenEnter {
        Send("{Enter}")
        Short()
    }
}

; Opens the reply / reply all / forward box - or uses the one that's already
; open (you clicked Reply all yourself: then no key is pressed, so no stray "a"
; or "r" lands in the text). If no box shows up, no email is open: it stops
; before typing, because in Front single letters are shortcuts (E archives,
; T tags, S snoozes...).
OpenReply(key, reuse := true) {
    if (reuse && DraftOpen() && TypingSpotOK()) {     ; you're already in a reply box
        Log("  a reply box is already open and focused: typing into it")
        return
    }
    if !reuse && DraftOpen()                          ; forward: leave the reply box first
        Send("{Esc}"), Short()
    Send(key)
    Load()
    if WaitDraft()
        return
    Log("  no reply box opened (no email open?) - focus: " FocusTypeName() " -> stopped, nothing typed")
    throw Error("NO_EMAIL")
}
; Waits up to ~2 s for a reply / new message box to show up with the cursor in it.
WaitDraft() {
    Loop 20 {
        if DraftOpen() && TypingSpotOK()
            return true
        Sleep(100)
    }
    return false
}

; Is the cursor somewhere you can type? False when it's on the email list, the
; page itself, a button or a link - there, letters would be Front shortcuts.
; (Settings -> Placement check Off skips this, like before.)
TypingSpotOK() {
    if (CFG["placement"] = "Off")
        return true
    t := FocusType()
    if !t
        return true                                   ; can't tell: don't block you
    return !(t = 50030 || t = 50007 || t = 50008 || t = 50029 || t = 50024 || t = 50023 || t = 50000
          || t = 50005 || t = 50011 || t = 50009 || t = 50019 || t = 50018 || t = 50032 || t = 50033)
}
FocusType() {
    static uia := 0
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        el := 0, ct := 0
        ComCall(8, uia, "ptr*", &el)                  ; focused element
        if !el
            return 0
        ComCall(21, el, "int*", &ct)                  ; its control type
        ObjRelease(el)
        return ct
    }
    return 0
}
FocusTypeName() {
    t := FocusType()
    names := Map(50030, "page", 50007, "list item", 50008, "list", 50029, "data item", 50024, "tree item", 50023, "tree"
               , 50000, "button", 50005, "link", 50011, "menu item", 50009, "menu", 50019, "tab", 50018, "tab list"
               , 50032, "window", 50033, "pane", 50004, "text box", 50026, "group", 50003, "combo box")
    return names.Has(t) ? names[t] : (t ? "type " t : "unknown")
}

; Opens a new Front draft and fills To, CC, Subject and a bold greeting
OpenDraft(toList, cc, subject, name, greet := true) {   ; greet false = no bold greeting line (body starts empty)
    BackToFront()               ; e.g. right after the detention popups close
    Send("{Esc}")
    Short()
    Send("n")                   ; Front: new message
    Load()
    if !WaitDraft() {           ; no new message box: stop before pasting anything
        Log("  new message box didn't open -> stopped")
        throw Error("NO_EMAIL")
    }
    TruckStep("Adding recipients...")

    for addr in toList
        PasteText(addr, true)
    TruckStep("Filling CC...")

    Send("^+c")                 ; Front: show + focus CC
    Short()
    PasteText(cc, true)
    TruckStep("Writing subject...")

    Send("{Tab}")               ; -> Subject
    Short()
    PasteText(subject)
    TruckStep("Typing greeting...")

    Send("{Tab}")               ; -> Body
    Short()
    StartOfBody()

    if greet {
        Send("^b")              ; bold on
        Short()
        SendText(Greeting(name))
        Short()
        Send("^b")              ; bold off
        Short()
        Send("{Enter}{Enter}")
        Short()
    }
    TruckStep()                 ; 5th step: draft is set up
}

; Wraps text in a yellow highlight (HTML)
Hl(s) => '<span style="background-color:#ffff00">' s '</span>'

; Puts HTML on the clipboard so Ctrl+V pastes it formatted
SetHtmlClipboard(frag) {
    pre  := "<html><body><!--StartFragment-->"
    post := "<!--EndFragment--></body></html>"
    startFrag := 105 + StrPut(pre, "UTF-8") - 1          ; header is always 105 bytes
    endFrag   := startFrag + StrPut(frag, "UTF-8") - 1
    endHtml   := endFrag + StrPut(post, "UTF-8") - 1
    hdr := Format("Version:0.9`r`nStartHTML:{:010d}`r`nEndHTML:{:010d}`r`nStartFragment:{:010d}`r`nEndFragment:{:010d}`r`n"
                , 105, endHtml, startFrag, endFrag)
    data := hdr pre frag post

    size := StrPut(data, "UTF-8")
    hMem := DllCall("GlobalAlloc", "UInt", 0x42, "UPtr", size, "Ptr")
    pMem := DllCall("GlobalLock", "Ptr", hMem, "Ptr")
    StrPut(data, pMem, "UTF-8")
    DllCall("GlobalUnlock", "Ptr", hMem)

    fmt := DllCall("RegisterClipboardFormat", "Str", "HTML Format", "UInt")
    DllCall("OpenClipboard", "Ptr", A_ScriptHwnd)
    DllCall("EmptyClipboard")
    DllCall("SetClipboardData", "UInt", fmt, "Ptr", hMem)
    DllCall("CloseClipboard")
}

; "• item" lines, using Shift+Enter so Front keeps them as one tight block
TypeBullets(items) {
    for i, line in items {
        if (i > 1)
            Send("+{Enter}")
        SendText("• " line)
    }
}

; End of an appointment window in minutes after midnight, or -1 if unclear.
;   "8:00 AM - 10:00 AM" -> 600    "1:00 - 3:00 PM" -> 900    "14:00" -> 840
ApptEndMinutes(appt) {
    times := []
    pos := 1
    while (pos := RegExMatch(appt, "i)(\d{1,2}):(\d{2})\s*(AM|PM)?", &m, pos)) {
        times.Push(m)
        pos += m.Len
    }
    if (times.Length = 0)
        return -1
    last := times[times.Length]
    h := Integer(last[1]), mm := Integer(last[2])
    ampm := last[3]
    if (ampm = "" && RegExMatch(appt, "i)(AM|PM)", &any))   ; "1:00 - 3:00 PM"
        ampm := any[1]
    if (ampm = "PM" && h < 12)
        h += 12
    if (ampm = "AM" && h = 12)
        h := 0
    return h * 60 + mm
}

; "1900" -> 1140, "800" -> 480, "0230" -> 150  (throws if no digits)
ToMinutes(t) {
    s := RegExReplace(t, "\D")
    if (s = "")
        throw Error("Invalid time")
    n := StrLen(s)
    h := Integer(n > 2 ? SubStr(s, 1, n - 2) : s)
    m := Integer(n > 2 ? SubStr(s, -2) : 0)
    if (InStr(t, "p") && h < 12)          ; "2:30 PM", "2pm"
        h += 12
    else if (InStr(t, "a") && h = 12)     ; "12:15 AM"
        h := 0
    return h * 60 + m
}

; "1900" -> "19:00", "800" -> "08:00", "2:30 PM" -> "14:30"  (else left as typed)
PadTime(t) {
    try {
        m := ToMinutes(t)
        return Format("{:02}:{:02}", Mod(m // 60, 24), Mod(m, 60))
    }
    return t
}

; =====================================================================
;  PIXEL-ART SPRITES
;  The pictures live inside this script (as text) and are written to a
;  temp folder when it starts, so there's still only one file to copy.
; =====================================================================

SPRITE_DIR := A_Temp "\front_hotkeys_sprites"
SPRITE_DATA := Map()

Spr(name) => SPRITE_DIR "\" name ((THEME_GLASS && !THEME_LIGHT && SPRITE_DATA.Has(name "__glass")) ? "__glass"
                                  : (THEME_LIGHT && SPRITE_DATA.Has(name "__light")) ? "__light" : "") ".png"

; Changes a picture control to another sprite at the given size.
SetPic(ctl, name, w, h) {
    try ctl.Value := "*w" Round(w * A_ScreenDPI / 96) " *h" Round(h * A_ScreenDPI / 96) " " Spr(name)
}

SpritesInit() {
    DirCreate(SPRITE_DIR)
    for name, b64 in SPRITE_DATA {
        size := 0
        DllCall("Crypt32\CryptStringToBinary", "Str", b64, "UInt", 0, "UInt", 1, "Ptr", 0, "UInt*", &size, "Ptr", 0, "Ptr", 0)
        path := InStr(name, ".") ? SPRITE_DIR "\" name : SPRITE_DIR "\" name ".png"
        try if (FileExist(path) && FileGetSize(path) = size)
            continue                                  ; already there from last time: faster start
        buf := Buffer(size)
        DllCall("Crypt32\CryptStringToBinary", "Str", b64, "UInt", 0, "UInt", 1, "Ptr", buf, "UInt*", &size, "Ptr", 0, "Ptr", 0)
        try {
            f := FileOpen(path, "w", "CP0")             ; plain bytes
            f.RawWrite(buf, size)
            f.Close()
        }
    }
}

SPRITE_DATA["truck_l"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACPklEQVR42u3dMUvcYBgH8JycFHRqqVCweMsNBevagiIIIrg5OhRu6ocQRQiC6OI3aD9AdRaE0ql00MFJsMNNouDmVKHYodv5LqLxksub3O835cDLxTd/nuch5mKj1WonZdjYSHvb29tppvfu7x8kxGHEEiBACBDV1KziQbfbU85cibrdCxUILQwBQoAQIBAgBIik/teBjt68yOWDf1p7FQgECAEi8hkor7knNP91x+qrQAgQCBDRzUDh3HP05ezZH7D8+b1VVoFAgBAgop6B+pl7vv+4/+vW0uL8wH6BV3szzuKgrRyqQGhhCBBD/b2wcO5BBQIBQoCo8wxUxNwTXn9avv6b6b3Hl7fO4oA1VCC0MASIGrSz84/TUR3QU2ag09NjZy7xfCC0MAQIkho9I7Gfa0KoQAgQAgRlzkAnN3962x9ejltlFQgECAEiuhno3be53ovfq7+iOrjJybfOkAqEAIEAIUAIEAIEAkQ+mp/W//VebFoPVCAECAFiCO8HCu/jSQq4Nyiz1xPOkAqEAIEAUcgM1Ol07l+F2w/Y2kqtGioQAoQA4XthSbnPp0EFQoAQIHiGxuzsglVABUKAECCGTfPq6vLRH7q7e/z/UYyOjmX64Lz2WcSxVUUMa6gCoYUhQFRUo9VqZ+qLabobbK9l6pd57bOIY6v63FPWGqpAaGEIEHWegcK++JCwXz5lBupnn0UcWxVnoBjWUAVCC0OAcB3IdSDXgUALQ4Co/gzkfiD3A7kfCC0MAaLG/gM7T78v7RZHWAAAAABJRU5ErkJggg=="
SPRITE_DATA["truck_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACJ0lEQVR42u3dQStsYRgH8DMixerKQhEWc8uCjQVFSkn5AmyU1f0Gd3O7SmcjNj6A4gP4BkpWVmNjwdJKlFKsKKHubjoL0zHXmTPvOfP7rY5mvDO9/j3P0+sYlVrtIiIMa2urTT1/czOuX29vx215z11+bAgQAkQxdSe/qFZH7QgqEAKEACFAIEAIEAJEVP5zIIrreKg3k3VW7l9VILQwBAgzEEFbONxp6Sz1lXlIBUILQ4AwAxGi44Or///eX5Op85AKhBaGAFGGGWhgb8qO5Ozx92Vur3Vyela/Xl5aaGp+ajQPqUBoYQgQzoEokmbnIRUILQwBoswzUO32xY7k7GfUnnufs5qHVCC0MASIgqokPyPR5wO11/T0bFtmIBUIAUKAiPwujKi8f/euAiFACBCYgTrF+dNz/XrmR78KhBaGAIEZKDjDwyOfP/DxENT7nDiaV4HQwhAgBAgBAgFCgIicA1F+63/fVSC0MAQIMxBRnvf0hLCOCoQAIUCYgcjD/uB4bq+1tRWnPmdDBUILQ4Ao2Qx0fX1jR1CBECAEiE5QmZtbtAuoQAgQAkSn6b67u/30gbe39P+b0dPTl/qcrNYpopD3MKs1VSC0MASIgqqMjVVT+2Ic7yau/6T2y6zWKdPcE8IetmJNFQgtDAGibDNQsi82kuyXjfr3d9Yp+gwU2h62Yk0VCC0MAcI5kHMg50CghSFAFHMGcj+Q+4HcD4QWhgDRIf4BRTu+gC9abC0AAAAASUVORK5CYII="
SPRITE_DATA["truck_l_gold"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACO0lEQVR42u3cMUvcYBgH8Jy9Q7BToUJB4QalFHQrKFgEoRT8Bh0KN5V+BUtFCFfEfoj6AfQDyIE4iYvgVqiL4FChnTopFDu4ne8iZ7zEvMn9flMCd0l88+d5H15zabTbs0kZ1tfT/vbmZprpu7tfnyTEYcwQIEAIENXUrOJFL7yecedKdHxypgJhCkOAECAECAQIASKp/zpQ78V4Lic+NPYqEAgQAkTkPVBefU9oeXvL6KtACBAIENH1QGHf0/v+48EnWP04b5RVIBAgBIioe6Bh+p79g9v/br17u/x4f8H0J3fxsZ2sqUCYwhAgRvp3YWHfgwoEAoQAUeceqIi+J1x/Wv39L9N3/5zuuosqEAKEAEFWjZ+Lc1Fd0H16oPO9l+5c4v1AmMIQIEhq9I7EYdaEUIEQIAQIyuyBjv9e9rcXnj01yioQCBACRHQ90KudN/2d0/dHUV3c1NS0O6QCIUAgQAgQAoQAgQCRj+aHL//7OxvGAxUIAUKAGMHngcLneJICng3K7PmkO6QCIUAgQBTSA3U6ndu9cPsO3W5q1FCBECAECL8LS8p9Pw0qEAKEAMEDNJaWVowCKhAChAAxapoXF78Gfuj6+mrgZ1qtiUwnzuuYRVxbVcQwhioQpjAEiIpqtNuzmebFNP0WbH/ONF/mdcwirq3qfU9ZY6gCYQpDgKhzDxTOi3cJ58v79EDDHLOIa6tiDxTDGKpAmMIQIKwDWQeyDgSmMASI6vdAngfyPJDngTCFIUDU2A2Rwb0olPbWegAAAABJRU5ErkJggg=="
SPRITE_DATA["truck_r_gold"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACMElEQVR42u3bMUsbYRgH8IsogroIhVgUFBTs0K2QQREKIvgJXAQn8TOIotwi9SsodulS2k8gSKdOFbo5iOCmoDjooiAquIUbDGf0cnnv8vtNJ7l7E17/PM/D5VL592MyIgwLG09Nnb++HtePt7bitnzmLv82BAgBopi6k3/UvozbkbY6UYHQwkCAECAECAECASLK4z4QxbU/1JvJOvMX9yoQWhgChBmIoM18/9bSWeo185AKhBaGAGEGIkT7e0dvv3b5c+o8pAKhhSFAlGIGGlmxI3k7283trQ7+/K0fz83ONDU/NZqHVCC0MAQI94EokmbnIRUILQwBoswz0OXxbzuSs+pA1JZnn7Oah1QgtDAEiDLMQNWBGztSMvPJ77Bec8HP5uYwFQgtDAHCd2FEgf/uXQVCgBAgMAN1isPr2/pxbbBfBUILQ4DADBSc4eGRl194ugrqc376Na0CoYUhQAgQAgQChAARuQ9E+S2uPapAaGEIEGYgojyf6QlhHRUIAUKAMAORh50PY7m91+ZmnHrOkgqEFoYAUbIZ6PD/qR1pq48qEFoYCBD5qExNfbULqEAIEAJEp+k+Pz978YWHh7vUi3t6+lLPyWqdIgp5D7NaUwVCC0OAKKjK6OhEal+M4+3E8Wpqv8xqnTLNPSHsYSvWVIHQwhAgyjYDJftiI8l+2ah/v2edos9Aoe1hK9ZUgdDCECDcB3IfyH0g0MIQIIo5A3keyPNAngdCC0OA6BDPktq9tCUHC30AAAAASUVORK5CYII="
SPRITE_DATA["trucker_l"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA+UlEQVR42mOUl1dhwAZ2SLAzkAI8XvwkqIaJgY5g+FrGuFBNAc4xE+SmiqG44m80zqgCWOp+siB4SGF9sDcGq4aqvkVk+2E0zqiTz3CVjdy/38HZ2yblkRR/R5+OxtlAxFm0NhtW8bSkMKzi9sVLRuuzAYizhVLY2x27nr2Fs92khAmqWcrAMxpnNIyzB2sa4JwHvavJjidcauKf/RyNMyq3QZDLNFz5bDQYB2/ZGM3wheoWIJeTo3FGnXyGzDnkP4cqhj7eWDCaz+gUZ6TGh6z/hNFgHOA4e/fwEkmaSVU/GmfUqc+irJRI0oDcX7aW/keS+tE4owoAALl3QjjIMsT4AAAAAElFTkSuQmCC"
SPRITE_DATA["trucker_r"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA6ElEQVR42mOUl1dhIAR2SLAzkAI8XvzEKs7EQEcwfC1jxBVnpMYTLnDq/dfROKMuYMEl0cz8naDmtqI4rOL2xUuwWjEaZ7SNM1LjyStvEoLDKjRaNg5A2YgMDvbGYBWfNW8VVvGlV3+NxtkAxFk0wxc4201KGKuaXc/eElQT/+znaJzRMM4WSrGTHTe41CgUh47G2QDXZ6QC5PbIaJxRP58hl4fUAksZeEbjjIb5DDl8Zf0nUMeGjQWjcTbAZeNjpDggNV5H44y2cfbu4SWCmolRMxpntK3PrKX/EdRw9CkTSepH44zqAABkJTfpeVUVgQAAAABJRU5ErkJggg=="
SPRITE_DATA["robber_l"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA7klEQVR42mOUl1dhwAakpRUYSAFPnz4gqIaJgY5g+FrGgiuerl49R5JB2tpGBONvNM6oH2fLimyQeDYkGWRfvGQ0n9EHMHJz88I5z58/hbMlJaVJMkhERHw0zugUZ8j12cHeGLLzVq2PGFY1zVtejcYZDeMMuU46deoQQc0d4UqjwTgA9Rmp8YQMLt19A2frKYvA2clZAnD23GkfRuNsNJ+NthspALjy2Wh9Rr84+/DhHUmaN17/h8R+NZrPBlE+4+bmwdrvvnXrClY1o3FG2/rMysqF7DggNf5G44z6fWpS+8hv3rwkSe9onFEFAAC3/UGnDQc8TwAAAABJRU5ErkJggg=="
SPRITE_DATA["robber_l_2"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA5UlEQVR42mOUl1dhwAakpRUYSAFPnz4gqIaJgY5g+FrGgiuerl49R5JB2tpGBONvNM6oH2fLimyQeDYkGWRfvGQ0n9EHMHJz88I5z58/hbMlJaVJMkhERHw0zugUZ8j12cHeGLLzVq2PGFY1zVtejcYZDeMMuU46deoQQc0d4UqjwTgA9Rmp8YQMLt19A2frKYvA2clZAnD23GkfRuNsNJ+NthspALjy2Wh9Rr84+/DhHUmaN17/h8R+NZrPRi0btYyIfIY8fqGmpgNn37p1ZTQYB2mcvXnzEisbF+Dm5hkNRvpbBgCfX0AT93VBkwAAAABJRU5ErkJggg=="
SPRITE_DATA["robber_r"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAABBUlEQVR42mOUl1dhIASkpRUYSAFPnz7AKs7EQEcwfC1jISaerl49R5Kh2tpGWONvNM5oG2fIYX1xbh7ZFtgXj8YZlQEjMWXjmzcvSTL0+fOncLakpPRonNEwn9X6iGFV1LwFwT7YG0PQ0He7+uBsERHx0Tijcj6bk21FkoaKlfcIqjEzs8NaF47GGfXzWXKWAJw9d9oHOPvS3TckGXrq1CGs8TcaZ9SPM+R4QgZ6yiJw9rIzn0bz2QDHWfOWVwTrM1Lz2cgLxoHLZ8jxRwn48OHdaJwNQP8MGXz9+gXOVlPTwdqHQ1Yzms8Gpn9GTDyRGsejcUbbOMPVj0bub5HaBx+NM6oAAHdhVpSRIU4zAAAAAElFTkSuQmCC"
SPRITE_DATA["robber_r_2"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA8ElEQVR42mOUl1dhIASkpRUYSAFPnz7AKs7EQEcwfC1jISaerl49R5Kh2tpGWONvNM5oG2fIYX1xbh7ZFtgXj8YZlQEjMWXjmzcvSTL0+fOncLakpPRonNEwn9X6iGFV1LwFwT7YG0PQ0He7+uBsERHx0Tijcj6bk21FkoaKlfcIqjEzs8NaF47GGfXzWXKWAJw9d9oHOPvS3TckGXrq1CGs8TcaZ9SPM+R4QgZ6yiJw9rIzn0bz2QDHWfOWVwTrM1Lz2cgLxoHLZ8jxRwn48OHdaJyNWjZqGRF9alKBmprO6NjVIOpTU9K/Hu2fUR0AAKElRGDrwyosAAAAAElFTkSuQmCC"
SPRITE_DATA["tree"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABmElEQVR42u2bMW7CQBBFIaKFuAkdskTSEpQLJBfIMdJRcJb0HIMLkCtElERCXIAoElWKdGYLRsxoPcrYflOtrGXx0/6vmVnb/bJ86HnG8+rl4vWPt43r/970WhqANS36OR4rl5PzeDatxvvPr8vzhTnS9f37gR0DrBMek3KRxkua+So/J2tqciBSBCy6x6QcpQlNjrL6SgrJb0gRsCAx8PBMXXOseRIpAhY9j3n3V9bcZf1t2r8hRcCie0wTx92xGhf3Re03J62fXk/je/2DFAEL57HHxdNVHWv84+03qyeRImDR+7H/8klOfkvHSBGwKB6zekmTrzQ1nqb20/hfWhMpAhYxj2n8k1NPanxlrUuRImBNPfOw5iKP2s8anCsC1oZ+zMNX7BhgXX/PI3JI7zQiRcCi57G66recmjPnHpAiYNE9lj7PLZa2M0DpPN2j70KKgLX525bb16Frz8a3LYB13WNSzO9+q/FkPLo6f709sWOAAQYYYIABBhhggAEGGGCAAQYYYIABBhhggAEGGGCAAQYYYM2PP+zWqRK6hJEJAAAAAElFTkSuQmCC"
SPRITE_DATA["tree_2"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABnUlEQVR42u2bMW7CMBSGQ9W1NEvZUCToWnGD9gIcg52zsPcYuQBcATG2UtQLBCExdegWPPDEe4qNntPvTVbkGH/y/+s9m3hUVa/FveL98+Pq891qG/23HoqBBmC5xSiWx6r19NJ+m3XtZv99vb/QR3rebH5YMcD+hcekXKTxkqa/ys/BmFIORIqA5eQxKUdpQpOjrL6SIvQbUgTMSTxaX7B6JlYfa55EioB5z2Op91fW3GV9FykClpPHNNF+tV27nJfRJyqNHz5HioB5rBWfl083tZvCM9aQ5iDNGSkC5n0/5sFX1pwWtpEiYF48ZvWSJr9p6jpNvafxvzQmUgTMYx7T+KdPPanxlWYcjSeRImAezzzCcw5rLkpR+1kj/BYEKQKW634sha9YMcA4u/cb0neMSBEw73ksVv3Wp+bsMwekCJh3jx3r00Xfa9sZoHSenmLfhRQBG/LdlvD/6xR7Nut9FqQI2JDvj4WxePnt2tPJ+Gb/+nBmxQADDDDAAAMMMMAAAwwwwAADDDDAAAMMMMAAAwwwwAADDDDA8o8/oHmhTKTlHCEAAAAASUVORK5CYII="
SPRITE_DATA["tree_m"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABuUlEQVR42u2aMUoDQRSGN5LKKheQBbUTBS+gF/AYdhY5i72HsPACegAhWCuEdNpEvYBdfIF55H/MbpgZvlcty8xmPvb/+d9OZtL3p92YdfVwnbz/cvs86u8edI0WYLXVNGdyPz/6vz4/3lwv3z6S4+19Ze7yfsUbA6z2mig5ZrPI84/kSeMlz3vKeCUDkSJgpeeY1+MpeaXUVqY5XlLy08s6pAhYTb1i1Etu7+f4Ssmx6BqQImAlemwrHwRNK17K6SelHnLeJTMNKQJWosfW7+vkoNnJzBkzTK9oa/H4mvzdaK4iRcBK2fO4uLvcqemxy/pWWYM33t5HioCVkmOepqO632cp60GKgJXeK/r9YcwDOc+M+tyOQYqAlb6vmNO/KXOHyk9vPFIErMT/oO2+4tjfVDnP9O6zrwhYa2epxvZbNAORImA1naXKybR9Fuc8AGstx5SMivZ4OWtAioDV6jGbD9FMi/pK8Yyd+/30ixQBa+rcfSeczR3q+82W4iWkCFjLHvPq5uxw55jV58/mevE15Y0BBhhggAEGGGCAAQYYYIABBhhggAEGGGCAAQYYYIABBhhggNVffxz4sWbpwKrXAAAAAElFTkSuQmCC"
SPRITE_DATA["tree_2_m"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABv0lEQVR42u2aMU7DQBBFNygVVS6ALAEd4gpwAY5Bn7PQcwgKLgAHQIqoQYrSQRPgAnRmLHmUv9qVmbXeVKvNbuKn/K8/tnfRdeepdl3dX4/OP98+panqKM20AGutlrkbuvXJ3/jytB9vX99H19t5Ze/2bsc/BticauHlmM0izz+SJ42XPO8p63MzECkCFjHHvB5PySulBpnmeEnJTyXrkCJg0XvFXC+5vZ/jKyXHSvyMFAGL4rFBPgiaVrxU0k9KPeQ6Hcw0pAhYFI/t3/ajH6zOVv14uKZOr2hr8/Ay+rsluYoUAYvYK3r69ub/q6znbQ7beaQIWBSPef6xeo3mMeV6kCJgEXPM85XXTyoeKPnOXJ/bNUgRsOjPFXP1bdcre2vlp7ceKQKWAr6Dtvc2JfdItXpLJQPtvH3GiBQBa/Us1ZR+K3kGgxQBi36WqiTTpizejwE2txxTMiq3xyu5BqQIWLNnqUw+5GZarq8Uz9i9X48/SBGw5nvFlHlOt9b9my3FS0gRsDl7zKubi+ODa3Yf3/1487nkHwMMMMAAAwwwwAADDDDAAAMMMMAAAwwwwAADDDDAAAMMMMAAa79+AaU3rkq2hr5oAAAAAElFTkSuQmCC"
SPRITE_DATA["warehouse"] := "iVBORw0KGgoAAAANSUhEUgAAALAAAAB4CAIAAADdbu/QAAAB/klEQVR42u3cMU5qQRSA4YMx1oSKjsZd0BlqC+IKiLGjMdgZN2C0oTOGFRCWYCWshcpQW9nacUe5XGbu93Uv0Ucy/jlMvEc6g8FllGg4vKr1/1+vP4o8t7MAQSAIKunkeIeo+37Q5nuGCYEgEAS53iFyuR+Ues8wIRAEguAU7xBtux/keM8wIRAEguDYdwj3gzLuGSYEgkAQHPIO4X7QnnuGCYEgEARV7xCj0bVTwIRAEAiCf/0eYjq9dyItNJ+/mhB4y0AQpDr//Y/tdrv3G54v3p1aRh6+b00IvGUgCGq/Q/T7/f3f8eXQclLpZ2pCIAgEgSAQBIJAEMTxfw9RxUvv0amZEAgCQUDyPgQmBIJAEPCXfYjF4u0gLzyZ3CV9/Wq1zPqgx+ObpK9v6pxNCASBIBAEgkAQCII4oX2IpnS7PT8tEwJBIAjsQyS/1m6X9x+VNrVrkvq6JgSCQBDU9vkQ0cznFkTLPqchfD4E3jIQBIU9y0jd0QvPMuIYu5AmBIJAENiHiCKfZZgQCAJBYB+CyGgfwoRAEAiC0vYhomXPMnLZ/zAhEASCwLMMTAgEgSAQBIJAEAiCsA8RbXyWYR8CbxkIAvsQzdhsPsM+hAmBIBAEgkAQCAJBEHYqw7MMEwJBIAjsQ4S/ywj7ECAIBMEendnsySlgQiAIBEGqH4HHXYvckeKfAAAAAElFTkSuQmCC"
SPRITE_DATA["warehouse_lit"] := "iVBORw0KGgoAAAANSUhEUgAAALAAAAB4CAIAAADdbu/QAAAB/klEQVR42u3cMU4CQRSA4Ycx1oSKjsZb0BkaE2NBPIItjWJnvIDBhtYjECoTOyvhLFSG2srWjh1lWWb2+zoTlGT985iwDzqDwXmUaDi8qPXvr1YfRV63kwBBIAgq6eR4hqj7fNDmc4YJgSAQBLmeIXI5H5R6zjAhEASC4BjPEG07H+R4zjAhEASC4NBnCOeDMs4ZJgSCQBDs8wzhfNCec4YJgSAQBFXPEKPRtauACYEgEAT/eh9iMrlzRVpoPn8xIfCSgSBIdfr7h81ms/MXns9eXbWMPHzfmhB4yUAQ1H6G6Pf7u3/jy0XLSaX/qQmBIBAEgkAQCAJBEId/H6KKWe/RVTMhEASCgOR9CEwIBIEg4C/7EPeXb3t54tn7VdLjl8tF1hd6PL5JenxT19mEQBAIAkEgCASBIIgj2odoSrfb898yIRAEgsA+RPJzbbd5f6i0qV2T1Oc1IRAEgqC274eIZr63IFr2PQ3h+yHwkoEgKO2znYk7euFeRhxiF9KEQBAIAvsQUeS9DBMCQSAI7EMQGe1DmBAIAkFQ2j5EtOxeRi77HyYEgkAQuJeBCYEgEASCQBAIAkEQ9iGijfcy7EPgJQNBYB+iGev1Z9iHMCEQBIJAEAgCQSAIwk5luJdhQiAIBIF9iPC5jLAPAYJAEOzQmU6fXAVMCASBIEj1A6B7XlcwwvqhAAAAAElFTkSuQmCC"
SPRITE_DATA["box"] := "iVBORw0KGgoAAAANSUhEUgAAABQAAAAQCAIAAACZeshMAAAARUlEQVR42mOcU+XCAAM6ajJwtpyZB5z96NQOOPvKrSdwNhMDBWDgNLMg+5MYgKx+qPoZlwRy3A4+Z1PmZ+S0OnScTZFmAH9WDVJlHos7AAAAAElFTkSuQmCC"
SPRITE_DATA["smoke"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAAYCAIAAAAd2sgZAAAAg0lEQVR42mOUl1dhwAaWLl2BVTw6OoKBXMDEQEcwfC1jRI4z5Hi6du0GVg1aWhpY44+YOB6NM+rE2ZEjZwjGEy6AHH/ExPFonFEFsOAK6ytXrsDZOjo6WNUQo3e0bKRt2Vhd3UB2/OFS09raMBpnNIwzZODvH4JVfOPGNSSpGc1nVAcAQyQvjgKlAw8AAAAASUVORK5CYII="
SPRITE_DATA["pee_a_1"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAACyklEQVR42u2cPUhcQRSFxyBaaHRDSBBlWVG7YH4aQQTtJEXAzkYhIGITiIJdBIv0hiRVChvFVFaCiNgpiH1CSsVFFEHiD0pgiYjd2xFmfHf2vXF39DvV+Li7vD2c+3Fn3rpVuVyH8qne2T7j9Y3RdRWyHimEcRgXgKqSMC43ni2uO9uidf73jrneUmO7nv+2R+JoVYRx3hlnm8UkLJPUi3iqvWclzIAkDuMwLmzG2WY0iSQzmivXbCoX70gcxmFcEKr2way0alznRBJHq2Icum2O832+5jq7ub72Ls/vSBzGYVzYjJPodPs0WmfaM6nfnO399eu6zpbPSRytinHoBuNefngTyxEJv3zzzpWJvnlH4jAO41TQ53Hl4lSS+U5fnykYR6tiHFLVriyTzGuSPaZk7ynhb7nmRxKHcRgX3hwn4UUSvki45rovJnG0KsYhVcIzB9dZzMfe01U8V6VVMQ4lPY/zwTUSR6sijCvn/zlUsiSz22pTrdN7vj0skDhaFePu+RyX1v4xyZ7X9R4+115G664ndSXfs85EG+9IHK2KcWEzTv9+WWbc7Rmo7fscvs/dpgvax9HYtD4zbKz/9GW+5GyROFoV4+7/bys1vnvs9cwurWcIdf+Po/XK949OvNvch3G0KsY9VMbZ9OpZcc+Yfd4QW7/855/XDzn0osZ4fWxk0Hi9b3KBxNGqGPeAfnckRM01a88ZTorLtYO/0Xp3ZtHMRHURrX+qehJHq2IcjKsI6eduOr90rvU3PzW+1lbTr9W8PyiQOFoV42CcF+1uDcfWtHYvmOc4EkerYhyMq3CW6fySvHaq+0fsvGaTvaaexNGqGAfjEnFNwjLJHJcdmE3l3vaWJkgcrYpxMC5I6fzKDnwlcbQqxsE4L0oyu9l0nP/ltZ7E0aoYB+PuWj0tV8U/juL3qptabl7b6lvM3wcmcbQqxgWha+ktAXG59GhAAAAAAElFTkSuQmCC"
SPRITE_DATA["pee_a_1_m"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC6klEQVR42u2bv2sUQRzFJ/EkIIiHaSQhnKidCLYimE6CBPwDDLFJkUI8Mb2NYBdQSwmCEBuFkIBFSBdBAhZCDJaGO44cYjDmhyJnIXa73w0z2e9cZpe9u8+r5obv7C6P73u8md3rq1QumU7GjblR6/z7qdVM79tvAMRBXAegVOSHq1RH4vGVC9G4vrFprZfzmrX1Zw06DqlCXHejrwg5TmYxl3+pPFF4mcv7NPWaDEjHIVWII8e1s8fU5DUNEpnO4WWa/OjKenQcUoU4PK4dP/LNa4m9p8PXNDnO9xnoOKQKcXjckflI4SkaLzvOfla1h60aa6aj45AqxOFxh7H7ddc6X75YdtRsBs+G64ufrPf1zZV0HFKFOMM7B2PMmfHTqZ6Sp7dqnsFVL+fpOKQKceS4ozzF13fyhOZ56DikCnF4XDv5yNeDjnNNX5+VNXQcUoU4PC6r/aNmbaj86Kqn45AqxBnO44z7vWrWnhgqV8p53qsiVYgjxxUxA/qeu3Eeh1Qhrrdy3PK5Aa+Ljn1rZZrp8gT/c0CqENedOc7X11xrP/78HY0ftUpBMprvHjPUd3x0HFKFuO7xuMcn/qQufvJw0jo/OjOfeguZj3wzna+vaTxLrt17d0DHIVWI69HzOJev3br/PP5x8myQ/WC5Wg7yLZsL0sv2zAEdh1QhzvTmedzq7IR1/sXLN9b511/+ZvrQ45dPpdY0vu9H4/XtEh2HVCGOHJfAHfMrGtdm39qLmjvR8ObQoBjH53F3my06DkAcxBXC414NyfcM8Xil+cPhZYOpNTIDJs/p6DikCiCu87+Pk75WW5tIrT9/bZ6OQ6oA4jLxOJnFXPCtqa1Ne/mXyweL5n10HMRBnOnodw4jt58GuUFj6UGQ60jvuze1wDsHpApxIJO9qvSsUD5Ix0EcgLi8PW6n/jl1saYmFOReVfPtCB2HVCEOHPa468P/4h/bc9YFHwTXVx01CQyLtVv9dBxSBRCXJ/4DOY4JW7SFlG4AAAAASUVORK5CYII="
SPRITE_DATA["pee_a_2"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAACzklEQVR42u2cT0gVURTGR3noQq0XYYTyeFHtImoViKA7cSG4c5MQhLT0Be0KWrQ3qlULN4WuXAkS0c5A3CsuFR+SBNHzPRThYUS7eSe4tznXmTvOTL9vdbycGe77+M7HuX+crmr1dpAWxhbHjeNf59aDvKE7ABAHcTlAV1IeV61VOvHdm2Fc394z51tybOP1twcojlKFOODd42y9mMbLNPkqPxXvvKgeEMVBHMQVx+NsPZoGmh7N1ddsSNPvUBzEQVwuUHJ9wNWzkspx7RNRHKUKceBffZzv/TXX3s31Wd/7dygO4iCuOB6nQXO3GcblW+XEJ2p7vxyXaK0dozhKFeJA6fLUQKR3+PAsV9jmoPE7FEepQhz7cVpPyQJs/ivjVkAfR6lCHAhKrl6m6e8068o4/VcW+k0UB3EQl78+TuMXcfxF42ua96S5JkVxEAdxQWHOHOQ5g2sv5mPt6Yo0/xcCxUEcxBVzP86Hr6E4ShVAXNbvjlwUNL3b5+u9Tu+c/N5GcZQqxBW8j0tq/Rhnzes6h1e9v8L4wZW+c89ZeqLN71AcpQpx+fY4eYe2XHM7A7Xd5/C97/ayLX6O8Kb1hVlj/vPXH8+tLRRHqUJc8b+tJO8P+9izS+oMoe+sEcaf3s07+d3GNzyOUoU4vh/3N+4NdtaMlWuXIvPXdk69/siHd3qM408ezxjHx58toThKFeL+0++O5AUfhsQ5w1En/HL4M4z3F1bMnhichPFy0I/iKFWIw+MyAbnvJv1L+trE0FXjs7acCZHz6LCN4ihViMPjvGB/czYy58bIkrmPQ3GUKsThcRn3MulfmmdfjLyP7NdssOf0ozhKFeLwuFi+pvEyTR9XmV5MZG4Hq09RHKUKcXhcLiH9qzL9BsVRqhCHx3lBnN7NhkZ9y2s+iqNUIQ6PSxujw787f/yIXqtuCN3ct+UPm+8DozhKFeJygT9knvvxuG3hegAAAABJRU5ErkJggg=="
SPRITE_DATA["pee_a_2_m"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC6klEQVR42u2av2sUQRTHJ/FESHUkjSSEE2Mngq0IpgsShPwBCaZJYRE80d5GsAuopQRBSBoFiWAR0l0gBCyEJFga7jg8xGB+GEXOQux23+pM9g03e9m7+7xqbnhzu3x578N3dqavVLpkOi1uLI5b59fnKm17h35DIBzCdUAU8vZCpfJoPL5yMRrXdnat+XJes7b2tE7F0aoI1zvRd1o+TnoxF79UTBQsc7FPk+/rAak4WhXh8HHaPabGr2ki4ekcLNP4R43Xo+JoVYSDcVoe+fq1xN7TwTWNj2uFp1QcwiEcjPvPHymYomFZK/tZ1R62bFI9HRVHqyIcjDPGmMNPh9b54ljRkbMb3BturXywPrcVX0nF0aoIB+NO4ppm/rRCMlf6UDlPxdGqCAfjTuKX5EXeGKd5HyqOVkU4GKflmms/q2FQK//py1mZQ8XRqggH40LyReZr1obyj658Ko5WRTjDHWDjPmPNmomhfKWcl2esVBytinD4uLx4wCzOQKg4WhXhusfHrZ4/5/WnN780M/V07Qzux9GqCNedPs6Xa6617w9+RuOHzUIQj+a7xwx1p4+Ko1URrnsY9+jMr9TFj+/fts6PP1hKfYT0R76ezpdrGmbJtUfvjqk4WhXhevR7nItrk3efxT/ODgbZDxbLxSB32VwhWXZkjqk4WhXhTG9+j6sszFjnn794ZZ1f/vg705e+dXkgNaf+9Xs03torUHG0KsLh4xIxbX5E4+rCa3tSYz8aTgwPiXH8PW620aTiCIRDuFww7uWwPGeIx2uNbw6WDaXmSA+Y/E5HxdGqBMJ1/v04ybXq5kxq/oVrS1QcrUogXCaMk17MFb451c07XvxycTBv7KPiEA7hTEefOYxOPQnygPrbe0H+R7Jvfu4NZw60KsIRmexVJbNCcZCKQzgC4drNuP3adupiTU6okHtVzd0RKo5WRTjiX8ZdH/kT/9hbtC7YEFpfdeQkYkSs/dxPxdGqBMK1M/4CJZQGPyyRZx8AAAAASUVORK5CYII="
SPRITE_DATA["pee_b_1"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC50lEQVR42u2cT0hUURjFryG60GwiSlEeExVton8bJYTcSYvA3WwShIg2QQbtWrRob5RrN8a4sVUgES0CAxFdFm0Cw2FIEsmUIhiKaHfnC+7t3TvvXWeu/s7q8/LN483hnMN373tOW7F4RoXE1ZkR4/rbW4sqZhxSAOIgLgK0Zcm44mRSr8+f0nXl/Sdzv6XHtl55WkVxWBVAXPCMs81iLlnm0u+Up+KarTADojiIg7i4M842o7nAZUbzzTUbmpV3KA7iIC4KtIfIrLx6fOdEFIdVIQ78b44Lfb7mO7v5fnYvz+9QHMRBXNwZ54KdtR1dF04Xcr852/XlusTuwncUh1UhDvyTcRfuXE7NEZf8Cp13vpkYOu9QHMRBnIr6PK5ZOZVlvpP1riLjsCrEAdXum2Uu85rLHtNl7+mSv82aH1EcxEFcfHOcS15kyReXXPPdF6M4rApxQDXwzMF3Fgux9/QFz1WxKsSBrOdxIXINxWFVAHHN/D+HVobL7Paqr9Prmte+1FAcVoW4fT7H5bV/zLLn9b2HR52/dT14tKvhe5aZaMs7FIdVIS7ujJPvlxUm/Z6B2t7nCH3u9rAmvo7IpsWpcWP/g8fPGtYWisOqELf/f1vpyPXDQc/s8nqG0PVrW9cvp+965d3SZzIOq0LcQc04Gy4er+8ZkxM9qf0LH34G/ZI3znUY12/fLBnXR+6XURxWhbgD9LsjMWK2Xzxn+FYvX2981fX61HNzJqofup5T3SgOq0IcGdcSkOduMr9kro32HzN+1tYzKnomNmooDqtCHBkXBCvzg7ruTc7qerP6UddDpbJ5jkNxWBXiyLgWwfryuCW/VkXXamoOTpfepM5rNth7ulEcVoU4Mi7TjHbySrnh68gcTMZmcrm36ot7KA6rQhwZlwly72mb0UJA5lcy9gTFYVWII+OCIMvsZsN25V3QfhSHVSGOjNtrDA/8qf+xlb5XXRK6uWTrHzC/D4zisCrERYG/pdQJOWrHGzYAAAAASUVORK5CYII="
SPRITE_DATA["pee_b_1_m"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC/UlEQVR42u2bP2gUQRjFJ8mJIIiHKZSE40IUGxGsFBEMWIhIwC6NEhtrT7QXJGAXUEsJgpA0Z6NgIXYRLJJCiEkaIcHj8FCDMTGKnIXY7X4bZrLf3M0e9+f3qrnhm93l8b3Hm9m9vmLxuOlkXJgZs86/vTmf6X37DYA4iOsA5Nr54YqlQjw+NRqNK8vr1no5r1lbeVSl45AqxHU3+tohx8ks5vIvlScKL3N5n6ZekwHpOKQKceS4RvaYmrymQSLTObxMkx9dWY+OQ6oQh8c14ke+eS2x93T4mibH+T4DHYdUIQ6P2zMfKTxF42XN7GdVe9iSsWY6Og6pQhwetxtba1vW+fyxvKNmPXg2XHrx3npf31xJxyFViDO8czDGHBo/mOoprfRWzTO46uU8HYdUIY4ct5en+PpOK6F5HjoOqUIcHtdIPvL1oGau6euzsoaOQ6oQh8dltX/UrA2VH131dBxShTjDeZxxv1fN2hND5Uo5z3tVpApx5Lh2zIC+526cxyFViOutHPf66H6vi17+Us8007US/M8BqUJcd+Y4X19zrV388Tsa36vngmQ03z1mqO/46DikCnHd43FTA39SFz+4M2mdH7s7m3oLmY98M52vr2k8S67dfrVDxyFViOvR8ziXr1259Tj+se9wkP1gvpQP8i2bC9LLts0OHYdUIc705nnc/PR16/yTp2Xr/Nzq30wfevzkgdSa6ref0XhpI0fHIVWII8clcM38isafpp/bi2qb0fDS0KAYx+dxN2p1Og5AHMS1hcc9G5LvGeLxm9p3h5cNptbIDJg8p6PjkCqAuM7/Pk762kL5TDQ+UjgRjb9WP0bjsxOLdBxSBRCXicfJLOaCb81C+aLDv+xe5vLBkXOzdBxShThgQr1zKFx9GOQG1Ze3g1xHet/U/RXeOSBViAOZ7FWlZ4XyQQ1kpjNmhY5DqhAHmvK4zcqH1MWamlCQe1XNtyN0HFKFOLDb484P/4t/bMxYF7wTXJ921CQwLNZ+7qfjkCqAuFbiPwefDlPzCwXdAAAAAElFTkSuQmCC"
SPRITE_DATA["pee_b_2"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC6UlEQVR42u2cP2gUQRTGN3KYIlFPxD8kLCcqNiJaRYJgumAhpLvGgCBiaQQ7Cwv7iKZOo1warQJBxEKIEMSUio2g5DgMihgTFOFQxG7uCfPcmdudze76+6qX4e0w9/G9jzezkx1oNI5FeeHc/IR1/PmV5ahs2BEBiIO4EmAgK49rzMS9+OQRE7dfv7fnKznaePteB8VRqhAHgnuc1ou5eJlLvpOfijm3qwdEcRAHcdXxOK1Hc4FLj+braxry9DsUB3EQVwrUfB/w9ayscnz7RBRHqUIc+FcfF/p8zbd383029PkdioM4iKuOx7lg892mietH65kvVJtfjktsLX1DcZQqxIHangu7Er0jhGf5QluDi9+hOEoV4jiPc/WUIkDzXxlvRfRxlCrEgajm62Uu/Z3LvjJN/1WEfhPFQRzEla+Pc/GLNP7i4msu8+S5J0VxEAdxUWXeOcj3DL69WIi9py/y/F8IFAdxEFfN87gQvobiKFUAcUW/O7JdcOndnhwa9Jrz/McuiqNUIa7ifVxW+8c0e17fNdwe/GXisb1Dfa9ZeqLmdyiOUoW4cnucvENbn/F7B6rd5wh97narK36O8Kbl2Wlr/s07D/rWFoqjVCGu+t9WkveHQ5zZZfUOYejnhokfz13z8ruVD3gcpQpxfD/ub5za39szxgd2J+YvvfkR9EdePLHTOn71ctM6PnGjheIoVYj7T787UhbcHxHvGb72wqfrX0y8NvvI7onRdxMvRMMojlKFODyuEJDnbtK/pK9NjuyzPqvlTIqcS+tdFEepQhweFwQvH46Z+GB83MSfOm9NfKbZsvdxKI5ShTg8riBYezGt+NeqyFpN9MG55rPEfk2DnjOM4ihViMPjUvVoh8dbfc8jfTCems9kbZ3F6yiOUoU4PC4V5N5T69FCQPpXPHUXxVGqEIfHBUGa3k3DRvtV0HwUR6lCHB6XN86O/u798Tl5r7oidHNayx+13wdGcZQqxJUCfwAhRQPI0ILLnAAAAABJRU5ErkJggg=="
SPRITE_DATA["pee_b_2_m"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC/UlEQVR42u2aP2gUQRjFJ8mJYHWYQkk4TlRsgmCliGAghYgIdjYGbaw9Mb0ggXQBtZQgCLE5GwMWYhfBIimEaNIEDB6HhxqMiVHkLILd7rc6k/2Gnb3cn99XzQ3f3C6P9x5vdqavXD5uOq3Oz4xa51/fnG/ZO/QbCuAArgOq0G4vVK6U4vHJo9G49n7N2i/nNWtrD+owDqkCXO9U317lOJnFXP6l8kThZS7v0/T7ZkAYh1QBjhyn3WNq8pqmEpnO4WWa/KjJejAOqQIcHqf1I9+8lth7OnxNk+Oy+CmMAziAw+P+y0cKT9F4WZb9rGoPWzGpmQ7GIVWAw+OMMWbzw6Z1vnis6OhZC54Nl56/tT43S66EcUgV4PC43XxNM79XJT1X5lA5D+OQKsDhcbv5l/SLdvM4zfvAOKQKcHic1tdc+1mNB2X5T1+flT0wDqkCHB4X0l9kv2ZtqPzo6odxSBXgDHeAjfuMNW9PDJUr5bw8Y4VxSBXgyHHtkgHzOAOBcUgV4Lonx708vN/rTy9+buaa6VpZ3I9DqgDXnTnO19dcaxe//4rGd5uFIBnNd48Z6k4fjEOqANc9Hjc58Dt18dSd69b50YnZ1EfIfOSb6Xx9TeNZcu3Wi20Yh1QBrke/x7l87dKth/GPfQeD7AeLlWKQu2yukl62ZbZhHFIFONOb3+Pmp8et848eV63zT1f+5PrSl0cOpPbUv/6IxkvrBRiHVAGOHJeoa+ZnNP44/cze1NiIhheGBsU4/h53o9GEcRTAAVxbeNyTIXnOEI9fNb45vGwwtUdmwOR3OhiHVCmA6/z7cdLXFqqno/Gh0olo/KW+Go3PXF2EcUiVArhcPE5mMVf59ixUxxz+Zfcylw8eOTsL45AqwFEm1JlD6cr9IA+oz90O8j/S+ybvLXPmgFQBjsplryo9K5QPakpmOmOWYRxSBTgqk8dt1N6lLtb0hCq5V9XcHYFxSBXgqH897tzwTvxjfca64I3A+pSjJ1HDYu2nfhiHVCmAa2X9BfOWCzeK8xbiAAAAAElFTkSuQmCC"
SPRITE_DATA["piggy2"] := "iVBORw0KGgoAAAANSUhEUgAAAFgAAAA4CAIAAAD2A6g5AAABmklEQVR42u2bsUpDMRSGUxF3sU4OrSBu9gHqIAgi+AJuFmcFuzhc6Fjo4OITCC6Cq4LgInQUnHQQRPSCCIK+g25NhBNyorm0ge+f0ts06f04+TnJPbfWaCyZGK2Z+qjd39wW+/Suz4PjDM3XqF1eLYt9mltP4rzub1NpyiBAAELQdBWDnl6c2Q83D2Kf1aPCtjdKsc+CmbFjHtr+neNB0HeICEAAIolq/8kjfnmBRh6/SCXXO2L9gogABCD+7hFeX2gt2vb969g9ItYv3PsiIgABCHmv4a4T796hW8h7gdk58fr78G7sN+b+Z9/exD1PISIAAQg5j/i+vA33ev6Qr6+vTFTuoNHb44uRzlaJCEAAQvaIk/aO+MVusRf2iAzl5hTkESwNQFSQR5Sftt2cz9ojiAhAACJ8HtHZP4g6g8jRF4yiRoOIAAQg4p5raGqlcpF77uB7xkFEAAIQaZ595uIXGl8gIgABiGprqDR+oanL1ih2LmqoWBqAMBNbi63Z/8f6EREBCEDkkUfEruFU719VPRcRAQhAiPoBKlNnA6lP5rMAAAAASUVORK5CYII="
SPRITE_DATA["piggy2_b"] := "iVBORw0KGgoAAAANSUhEUgAAAFgAAAA4CAIAAAD2A6g5AAABkUlEQVR42u2bMUsDMRTH0yLuUp0cWkHc9APoIAgi+AW6tXRWsIvDgaPg4OInEFwEVwXBRegodNKhIKIHIgj6HXRrIryQF3vHNfD7T+k1zfV+vPx5L8nVms1lE6NNMz9uH++0xT5Hd1fBcQbme9zOb1fEPq3dZ/G+7m+LUt0gQAACEIAABCAiNVPGoBfXl/bD/ZPYZ+M0s+3tXOyzaGbtmIe2f/fsJJibEBGAAEQhqk1Sa/zxAo08flGUXO+I9QsiAhCA+L9HeH1hbcm2H98q94hYv3Cfi4gABCDkWsOdJ97aoZ/JtcBcQ7z+MRhW/mDuf/bVJu6aKxEBCEDIecTPzUO418unfH1rdapyB43eR69G2n8hIgABCNkjztc74he9bC/sEQnKzSnII5gagCghj8i/bLu1kLRHEBGAAER4PaK7fxC1BpGiLxjFOS4iAhCAiNvX0JynTEXuuoNvj4OIAAQgitn7TMUvNL5ARAACEOWeodL4hebdDY1i78UZKqYGIMzUnsXW1P+xfkREAAIQlegXopxiogWQiyYAAAAASUVORK5CYII="
SPRITE_DATA["coin_a"] := "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAIAAABvFaqvAAAAY0lEQVR42mOUl1dhgIFVzcwMpICw2r9wNhMDlcDgM4jx5CJ1OMfMWBkhI5OGYD+ZhVXzqbN3R0IYsaDwcITLxq2X4Gx/b70h4jUahRGO9DI0vUajMMIBcKWdERJGjKNlNkEAACKjFNCDeLunAAAAAElFTkSuQmCC"
SPRITE_DATA["coin_b"] := "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAIAAABvFaqvAAAAVklEQVR42mOUl1dhwAZWNTNjFQ+r/YtVnImBSmDwGcSIHEbI4WJmrIxVw6mzd7GG1zAOIxZiFG3cegnOlpTgHmnpaNQgKqUjf289rHltJJZHo2U2VgAAunETCFL7suYAAAAASUVORK5CYII="
SPRITE_DATA["bill_a"] := "iVBORw0KGgoAAAANSUhEUgAAACAAAAAQCAIAAAD4YuoOAAAATElEQVR42mOM35/FQEvAxEBjMPQtYEHmnD/zFs42NBGGs/evuYZVs2OIFkG9o3FAWhwghx1ymOICuMJ9NB+QHwe44oMBR/iOlkVUAQBKNxFtWqpdNgAAAABJRU5ErkJggg=="
SPRITE_DATA["bill_b"] := "iVBORw0KGgoAAAANSUhEUgAAACAAAAAQCAIAAAD4YuoOAAAAWElEQVR42mOUl1dhgAGHBW4M1AAHEnbB2UwMNAZD3wLG+P1ZWCXOn3kLZ3948BKrGgEFcTjb0ER4mAYRzS1gwRXuyGG6H0ccIKvBpXc0Dgjng9GyaMAtAADD9BdsjCnqxgAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_0"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABTklEQVR42u2bsQ6CMBRFwfgFrg4w+BGEwcmB2URHZj6J2dXExYXZidHExdGF1W9www42tNDSgudNNYGWG+/Je32UMIo2gYlYr+Pe9zbNy8gzLIIZBWJ8jeWYbOjOqcsSNkOML8zIPF1Vl857y/LUjosi77w+y/Y/11XhB5shxiUzKpyo8HC8X4VfeSdX4vy6/GAzxIwQobifGZJPZPEuDu14VZ57zyPyI6vfsBliXOYZ3XxiI1TyDzZDzNjMqOzpbXOSJNt2XNc3rXXF58dmiPGxb2aKDTFETvhnEDNVZkzVY1H8+LJRPo3UadgMMS57AGm6M77vtx3sZxCDGMQgZjq1mdirlfUDfOibydal14yYub2fsV2PwQxiXDITWDgHMCSfqHCCzRDjCzM+nDfTPa+JzRDjCzO2zzUHhr4RwGaI8fGdpszHfD+Dzf5EzAfh3Xkp9DENOgAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_1"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABPUlEQVR42u2boQ6CUBSGwfkEVgIEH4IRTAZmdLOaeaSbrW5msonoZjFaDBafwQYE7+DA5XKR76S7wQW+7f93zs49+GG49kxEEESd975eTyPfsPD+KIBxNZY2vSF9ptRLyAwYVzyj03SeXxr3KnUq11l2bLw/Tfc/39vGP8gMGAvh62qzNj6R+kHqq7p/2uQfZAaMbc/0ySfS+GSHcr1SZ1H+0fkHmQEzZm02RD7pk3/q36PzDzIDxkaeSZLt6LkljjfluiiunXMOMgPGxb5ZH5/sbu/qgtAnyAwY1z1jqh4Lo3vlDfUwUqchM2DmUpuZCmozYIABBpjp1Gb1Xq2u1+xC30z3XnrNwMzlfMZUPYZngGEOgDkAYKbpGRfmzaTzmsgMGFc8M/Rcs2foHwFkBoyLZ5o6HfP/DDKbCcwXXHB9LgkNnIgAAAAASUVORK5CYII="
SPRITE_DATA["clock_2"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABO0lEQVR42u2bMQ6CMBSGwbi6ujDg4GDiBQiDkwOziaszR/EIzK4mxpHZiWO4sHoGN9KBhhZKecr3JkKA9gv/n7avr2EcbwMXEUWb3u/W9dtJHxbBHwUwUmPp0xu237T1EjIDRopndJouy0fnu0Vxa67z/NL5fJadWts18Q8yA8ZDhLq5mYlPbP1g6yvVPybjDzIDxrdnhownY4eJf5AZMFPOzcYYT4aMP2p/dP5BZsD48IzJmn5sn3zyc3u7xd1qrYXMgJGYN3MVSXJovV9VL/4MMD/pGVfzsdV111zvn+ve3lD7g8yAmTIHkKZHset+23wAMgMGGGCAkTc3U3O1unyAhLyZrl1yzcCwP8P+DDDUAVAHgGfm4BkJ9Wa29ZrIDBgpnhm7rjlwdEYAmQEjcU9Tp2POzyCzmcB8AaZhcun6O2HfAAAAAElFTkSuQmCC"
SPRITE_DATA["clock_3"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABN0lEQVR42u2brw6CUBSHwVmtGggYDG4WIiOYDBSLm9XMo/gIZKPBmRzZxGNYqD6DjRHuHffK5XqF76Q7xr9v/H47Z+ce/DBceSYiCJZfX1tVLyPvMPEGFMC4GlOb3tC9p66XkBkwrnhGpumiuLVem+eXep1lp9bz0/QgfK6Kf5AZMBbCl9VmKj7R9YOur5r+Uck/yAwY257pkk/6DhX/IDNgflmb9ZFPuuSf5vvI/IPMgLGRZ5Jk52xu0c05yAwYF/tmpiKOt8LjZfnkywDzl54xVY/Nzut6vbnP6/UjWgjPf2dH4fFrtEdmwFCbUZvhGWCAAWbwtVmzVyvrNbvQN5M9l14zMOzPsD8DDHMAzAHgmTF4xoV5M915TWQGjCue6Xuu2TP0jwAyA8bFPU2Zjvl/BpmNBOYDhPhxGcL4xwgAAAAASUVORK5CYII="
SPRITE_DATA["clock_4"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABPklEQVR42u2bPQ6CQBBGwdjaWNhQYGFh4gUIhZUFtYmtNUfxCNS2JsaS2opj2NB6BjuyBRt2YVlHeVNtCD/7he9lJsMQxvEmcBFRtO59bV2/nOxhFvxRIEZqzH2yYXtPW5awGWKkMKPzdFneO68timuzzvNz5/lZdmx9rgk/2AwxHiLU1WYmnNjyYMuVyo9J/sFmiPHNzJB8MnaY8IPNEPPN2myMfDIk/6j70fGDzRDjI8+k6UFsbrHNOdgMMRL7Zq4iSfatx6vqyZtBzE8y46oeW1y2zXr3WPVmQ90PNkPMFGuzd35q1sviRm2GGGqzjlA5UfnRnYPNECOFGbVXq+s1j90307Fh8lx6zYjh+wzfZxDDHABzADAzBWYkzJvZzmtiM8RIYWbsuebA0T8C2AwxEvtmOh/z/ww2m4iYD0Nieho6GSi3AAAAAElFTkSuQmCC"
SPRITE_DATA["clock_5"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABRUlEQVR42u2bPQ6CQBBGwdjaWNhQYGFh4gUIhZUFtYmtNUfxCNS2JsaS2opj2NB6BjuyBRt2YXdZ8E21IfzsF76XmQxDGMe7wERE0bb3tXX9MbKHRTCjQIyvsXTJhu49dVnCZojxhRmZp8vy2XltUdybdZ5fO8/PsnPrc1X4wWaIcRChrDZT4USXB12uRH5U8g82Q4xrZobkE9uhwg82Q8yYtZmNfDIk/4j7kfGDzRDjIs+k6cnb3KKbc7AZYnzsm5mKJDm2Hq+qN28GMZNkxlQ9trrtm/XhtenNhrgfbIaYOddm3/zSrNfFg9oMZqjNOkLkxAY/2AwxrpkRe7WyXrOpOk2XH5Xn0mtGjC95Rqx/xuqhqXzfxGaIYQ6AOQDETJMZH+bNdOc1sRlifGHG9lxzYOgfAWyGGB/7ZjIf8/8MNvsTMT+TOnvLp3YzLgAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_6"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABQ0lEQVR42u2bPQ6CQBBGwdjaWNhQYGFh4gUIhZUFtYmtNUfxCNS2JsaS2opj2NB6BjuyBRt2YYER3lQbw8++8H2ZcRj8MNx5LiIItq3PLcuPkz0svAkFMFJjOaQ3bK9p6yVkBowUz+g0nefPxnOz7F6t0/TaeHySnGvva+IfZAbMAOHrajMTn9j6wdZXqn9M8g8yA2Zoz3TJJ32HiX+QGTBj1mZ95JMu+Ufdj84/yAyYIfJMHJ/E5hbbnIPMgJHYN3MVUXSs/b0o3jwZYP7SM67qsdVtX60Pr01rb6j7QWbATLk2+6aXar3OHtRmeAYYYICZWW2m9mp1vWYJfTPdfek1AyPl/4xa/4zVQzN5v4nMgBnTM7qco/MPcwDIjNkZT9S8me28JjIDRopn+p5r9hx9I4DMgJH4TlOnY76fQWYzgfkBU6x2TMDTZKYAAAAASUVORK5CYII="
SPRITE_DATA["clock_7"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABQUlEQVR42u2brQ7CMBRGO4LFIDATQyBIeIFlAoWYJsGi9yg8wjSWhCCnUTwGZpZnwC0Va9ZubenGuapZ9tMv+07uzd1dlCQbYSPieN372rp+W9nDTEwoEBNqzH2yYXpPU5awGWJCYUbl6aq6d15bltdmXRTnzvPz/Nj6XB1+sBliPESkqs10ODHlwZQrmR+d/IPNEOObmSH5xHXo8IPNEPPL2sxFPhmSf+T9qPjBZojxkWey7BBsbjHNOdgMMSH2zWxFmu5bj79eT94MYkbJjK16bHHZNuvdY9WbDXk/2AwxU67NPsWpWS/LG7UZzFCbeeIEmyEmFGbkXq2q16xTp8mcCAd9M9Vz6TUjZqzfZ1znFr7PIIY5AOYAYGZazIQwb2Y6r4nNEBMKM67nmoWlfwSwGWJC7JupfMz/M9jsT8R8Ab0qfBvpR8kSAAAAAElFTkSuQmCC"
SPRITE_DATA["clock_8"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABQElEQVR42u2brQ7CMBRGN8ITIDATm8DxAssECjFNAhK9R5rGkhASzDRqkoQXwMzyDLimYs1atnZlnKsq9tMv+07uzd1tGMerYIiIouTre5vmNcgeZsGEAjG+xtwlG6bPNGUJmyHGF2ZUnq6qS+e9ZXkS66I4dl6f57vW9+rwg80Q4yBCVW2mw4kpD6Zcyfzo5B9shhjXzPTJJ7ZDhx9shpgxazMb+aRP/pH3o+IHmyHGRZ7Jsq23ucU052AzxPjYN7MRaboR67q+82UQ85PM9KnH3sVerOPkKdbr67L1eh1O5P1gM8RMoTaTOVmUZ2ozbEZtNjIn2AwxvjAj92pVvWa5Ljo8bs440akP6TUjhv8z/J9BDHMAzAHAzD8w48O8mem8JjZDjC/M2J5rDgY6I4DNEONj30zlY87PYLM/EfMBa5p7cBKOA8YAAAAASUVORK5CYII="
SPRITE_DATA["clock_9"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABL0lEQVR42u2bMQ6CQBBFwXgGGwoo7LwAobCyoLawtOZI1B7AmNhQW1GaeAEb7kFHtmDDLrDrCG+qLcDdF//PTGaHMI73wRwRRcnod5vmO8sZNsGCAhipsfXpDdvftPUSMgNGimd0mq6q++C7ZXnr1kVxHXw+z8+9+5r4B5kB4yFCXW1m4hNbP9j6SvWPSf5BZsD49syUfOI6TPyDzID5ZW3mIp9MyT/qeXT+QWbA+MgzWXYSm1tscw4yA0Zi38xFpOmxW9f1i38GmL/0jFoXXd7P0RvEyadbHx673mdMfKKeB5kBQ21GbQYMMMAAs9TaTO3V6nrNEvpmun3pNQPD/Qz3M8AwB8AcAJ5Zg2ckzJvZzmsiM2CkeMb1XHMw0zcCyAwYiXeaOh3z/QwyWwlMC2yHcm7ZtbvNAAAAAElFTkSuQmCC"
SPRITE_DATA["clock_10"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABNklEQVR42u2bPQ6CQBBGwXgCCxsKKOy8AbUFtYmtNUeitjUxltRW9F7AhtYz2JEt2OyOwDLom4oQfvZLvpeZzM7GabqLxogkyb5+t21fo6xhFf1QIEZrrEOyIf2mlCVshhgtzNg8Xdc357tVdemuy/LsfL4ojr3/9eEHmyEmQMS22syHEykPUq5MfnzyDzZDTGhmhuSTqcOHH2yGmDlrsynyyZD8Y67Hxg82Q0yIPJPnB1FueZen3vub6jp7zsFmiNHYN7OxYbIUkh9shhgtzEjrMZMTk580e3bX+/vW+Z2meTjXg80Qs6TaTENQmyEGMYhBzHJqM7NXa+s1a+ib2f5Lrxkx7M+wP4MY5gCYA4CZf2BGw7yZdF4TmyFGCzNTzzVHI50RwGaI0binafMx52ew2Z+I+QDku3kYxU1sjgAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_11"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABOUlEQVR42u2bIQ7CMBSGO8IJsBObwHEBMoFCTJNg0TvSNJYEPY2a5wKYWc6Aaypo2i5tacf3VMW29kv+P++1fSuqait8RFnWs9+dppeXNazEggKYVGMd0xuu33T1EjIDJhXP6DQ9DHfju31/leOuuxifb9vT13lt/IPMgIkQha42s/GJqx9cfaX6xyb/IDNgYnvGNZ+8u7Mcb/pb0IXa+AeZAfPL2swmn6g+CeEfdV51PTr/IDNgYuSZpjnO3qvoInT+wTPA5HRuZhOh8w8yAyZFz/ja31f1U453+4Px+XF8GNeDzIBZWm0WOqjNgAEGGGDyqc3Us1rdWbOvOk14urcRnDUDk+n9TAr1GJ4Bhj4A+gCAydMzKfSbufZrIjNgUvFM6L5m4ekfAWQGTIp3mjod8/8MMvsTmA8WNX0do98ljgAAAABJRU5ErkJggg=="
SPRITE_DATA["truck_l_n"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACP0lEQVR42u3cQUsUYRgH8Fmxiy5hopcOnUSlzJsFihBE0M1jh2BPfgIPEUGy7CUR9BPYB/ADBIV4khDrGqRgB6N7EOZFD97W97LouDM778z+fqdZ2J0d3/nzPA/j7NTqI5NJETbXV9vbK29aqT67+2U7IQ4DlgABQoAop8EyHvTExANnrkDHx79VILQwBAgBQoBAgBAgkupfB/o+dSeTL96z9ioQCBACROQzUFZzT2jx4werrwIhQCBARDcDhXPP560ft/6Cl8szVlkFAgFCgIh6Bupm7tnZvfrv1ovniz37A0Y3HjuLvbb0SQVCC0OA6OvfhYVzDyoQCBACRJVnoDzmnvD609zRearPHvw5cxZ7rKYCoYUhQFSgnf18+iiqA7rJDHTya9+ZSzwfCC0MAYKkQs9I7OaaECoQAoQAQZEz0Le//9vbT+4NW2UVCAQIASK6GWh6e6H94vDV16gObvbhfWdIBUKAQIAQIAQIAQIBIhuDr99dtF+8tx6oQAgQAkQf3g8U3seT5HBvUGpj486QCoQAgQCRywzUaDSuXoXbHbRaTauGCoQAIUD4XVhS7PNpUIEQIAQIbqE2P//MKqACIUAIEH03A9VHJq99092h02vf8++snuqLs9pnHsdWFjGsoQqEFoYAUbUZqFNfbDbXgu23qfplVvvM49jKPvcUtYYqEFoYAkSVZ6CwL3YS9subzEDd7DOPYyvjDBTDGqpAaGEIEK4DuQ7kOhBoYQgQ7gdK3A/kfiDQwhAg4nUJPwK84MqyWDUAAAAASUVORK5CYII="
SPRITE_DATA["truck_r_n"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACKUlEQVR42u3csUpbURgH8JtSFytFxcmhLWhtKbWbgoogiPQRHIROfQKFIh1C6KIIdS+0D+AbCOLUKTo41EVwkm5CBalZtOAW7pBwm/bm5tyT32+6kngSjn++7+Pkmkq9fpIQhuW3qx09f3en2rxe//CpJ+/5gT8bAoQAUU4P0z9MTj6xI6hACBAChACBACFACBBJ/OdAlNfxi4Fc1pk5u1WB0MIQIMxABG3x21ZXZ6m/mYdUILQwBAgzECHa/3r67/PQ+9eZ85AKhBaGABHDDDT6edqOFOzXxo/CXuvg8HvzemV5saP5qd08pAKhhSFAOAeiTDqdh1QgtDAEiJhnoPrPhh0p2POkN/c+5zUPqUBoYQgQJVVJf0ei7wfqracTcz2ZgVQgBAgBIvFZGEm8//euAiFACBCYgfrF0dVN83p25JEKhBaGAIEZKDhvXo23fuDPZVDv8+XeggqEFoYAIUAIEAgQAkTiHIj4rX28U4HQwhAgzEAkRd7TE8I6KhAChABhBqIIX8aeFfZa1Wot8znvVCC0MASIyGag8/MLO4IKhAAhQPSDyvz8kl1ABUKAECD6bgYaGp5q+cDjwd+Zv3zdGMp8Tl7rlFHIe5jXmioQWhgCRAwzULu+WKttp643M/tlXuvENPeEsIfdWFMFQgtDgIhtBkr3xXbS/bJd//6fdco+A4W2h91YUwVCC0OAcA7kHMg5EGhhCBDuB0rcD+R+IBAgBIhw3QM/0bu38UAmQgAAAABJRU5ErkJggg=="
SPRITE_DATA["truck_l_gold_n"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACOklEQVR42u3csUocURQG4NlgmmQRA0kjdgYVFZsQA4oQECFvkCKwVcgDpFARlGUbQ4oU1voA5gkEsRIbg52gFnmAVAGNNrGwW2+z6Lgzzp3Z76tmYHdmvPNz7uE6O7X6wEhShB/f19rbXxdbqb67t1FLiMMTQ4AAIUCUU18ZL3r6zbA7V6DDo98qEKYwBAgBQoBAgBAgkuqvA/0afZrJifeNvQoEAoQAEXkPlFXfE5rbWjf6KhACBAJEdD1Q2PfsbB4/+AQfPk8aZRUIBAgBIuoeqJu+Z3fv9r9bC/Nzj/cXDH1xFx/b0ZIKhCkMAaKnfxcW9j2oQCBACBBV7oHy6HvC9ae3Z/9TfffP6U93UQVCgBAgSKt28m4iqgu6Tw90cfDanUu8HwhTGAIESYXekdjNmhAqEAKEAEGRPdDh38v29vSL50ZZBQIBQoCIrgca255t75x+PIjq4qbGB90hFQgBAgFCgBAgBAgEiGz0fVq5bu+sGg9UIAQIAaIHnwcKn+NJcng2KLWXr9whFQgBAgEilx6o0Wjc7oXbHbRaTaOGCoQAIUD4XVhS7PtpUIEQIAQIHqA2M/PeKKACIUAIED3XA9UHRu78UP+zf3d+5vyqnurEWR0zj2srixjGUAXCFIYAUbUeqNO82Gx+C7aXU82XWR0zj2sre99T1BiqQJjCECCq3AOF82In4Xx5nx6om2PmcW1l7IFiGEMVCFMYAoR1IOtA1oHAFIYA4XmgxPNAngcCUxgCRLxuAJV0utkwKApkAAAAAElFTkSuQmCC"
SPRITE_DATA["truck_r_gold_n"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACNElEQVR42u3dMUtbURgG4KvUpYaiIEjFQSjUIqWL6GARBBH8D0Kn0rFDhyIdQuhSceiu6NJF9BcI4tSpipuDgm4upUNF2i5V6hbukHATe3Nz7vF5pitJTsLx5fs+Tq7Y8+3LeEIY5t/+a+v5n1er9et37z925TP3+rUhQAgQ5fQg/cP05BM70lVnKhBaGAgQAoQAIUAgQCRFnANRXofjfbmsM3X6VwVCC0OAMAMRtNnNTx2dpVqZh1QgtDAECDMQIdrdOL77PPT6eeY8pAKhhSFARDEDjb6xI0W7WC/srfb2v9avF+Zn25qfms1DKhBaGAKEcyDKpN15SAVCC0OAiHkG+n6yY0cKNlxJunLvc17zkAqEFoYAEcMMNFy5tCORWUx9h7XYygu22pvDVCC0MAQI34WRBP537yoQAoQAgRnovjj4+bt+PT3YrwKhhSFAYAYKzouJkcYP3PwI6nM+236pAqGFIUAIEAIEAoQAkTgHIn5LH65VILQwBAgzEEmR9/SEsI4KhAAhQJiBKMLa0Fhh71Wt1jKf80oFQgtDgIhsBjo4OrcjXfVYBUILAwGiGD0zM3N2ARUIAUKAuHczUGXgacMHHj38lfniqz/Z/+ghr3XKKOQ9zGtNFQgtDAEihhmoWV+s1VZS18uZ/TKvdWKae0LYw06sqQKhhSFAxDYDpftiM+l+2ax//886ZZ+BQtvDTqypAqGFIUA4B3IO5BwItDAECPcDJe4Hcj8QCBACRLhuAc9tuw3CEXPmAAAAAElFTkSuQmCC"
SPRITE_DATA["trucker_l_n"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA+UlEQVR42mPkEVBjwAZOq7MykAJMb/4mqIaJgY5g+FrGuFBNAc4xE+SmiqG44m80zqgCWLJfsSF4rxBhfWVOFFYNVX2LiDF2NM5omM9wlY1yXG/g7G2T8kiKv03XRuNsIOIszwp7uKclhWEV10lZNlqfDUCcbdHE3u7Y9ewtnO0mJUxQzaSPfKNxRsM4e7CmAc550Lua7HjCpcbn+u/ROKNyGwS5TMOVz0aDcfCWjXn8n6huAXI5ORpn1MlnyJxD/nOoYuiFRUWj+YxOcUZqfBjE9Y0G4wDH2buHl0jSTKr60TijTn0WZaVEkgbk/rKf1h+S1I/GGVUAAEPzQh7fIYGbAAAAAElFTkSuQmCC"
SPRITE_DATA["trucker_r_n"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA5UlEQVR42mPkEVBjIAROq7MykAJMb/7GKs7EQEcwfC1jxBVnpMYTLnDq/dfROKMuYMEl0cz8naDmtqI4rOI6KcuQeGyjcUanOCM1nrzyJiHxREbLxgEoG5HBlTlRWMVnzVuFVXzSsT+jcTYAcZbH/wnOdpMSxqpm17O3BNX4XP89Gmc0jLMtmqxkxw0uNQrFoaNxNsD1GakAuT0yGmfUz2fI5SG1wKSPfKNxRqf6zCCujyoWXFhUNBpnA1w2IscBqfE6Gme0jbN3Dy8R1EyMmtE4o23Z6Kf1h6CGTddYSFI/GmdUBwBSBTiZhN6RDwAAAABJRU5ErkJggg=="
SPRITE_DATA["robber_l_n"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA6UlEQVR42mPkEVBjwAb0tOQYSAGXrj0iqIaJgY5g+FrGgiuerl49R5JBetpGBONvNM6oAhiR89mVOVFkG6STsmw0n9Epzri5eeGc58+fwtmSktKkGcQqORpnQyCfIeetCdEiWNUULH0zGmc0jDM7KwM4+9SpQwQ1d4QrjQbjALRBSI0nlLbiXUQe0lNG5LPkLAE4e+60D6NxNprPRtv6FABc+Wy0PqNfnH348I4kzfNOIHFOvBnNZ4Mon/34w4e1333r1hWsakbjjLb1mZWVC9lxQGr8jcYZ9fvUpPaR//9+TpLe0TijCgAALn1HZXQkM7kAAAAASUVORK5CYII="
SPRITE_DATA["robber_l_2_n"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA3ElEQVR42mPkEVBjwAb0tOQYSAGXrj0iqIaJgY5g+FrGgiuerl49R5JBetpGBONvNM6oAhiR89mVOVFkG6STsmw0n9Epzri5eeGc58+fwtmSktKkGcQqORpnQyCfIeetCdEiWNUULH0zGmc0jDM7KwM4+9SpQwQ1d4QrjQbjALRBSI0nlLbiXUQe0lNG5LPkLAE4e+60D6NxNprPRtv6FABc+Wy0PqNfnH348I4kzfNOIHFOvBnNZ6OWjVpGRH2Ga0zk1q0rWNX8+MM3GowDHGf/fz+nej96NM6oDgBhiTthdCvkSQAAAABJRU5ErkJggg=="
SPRITE_DATA["robber_r_n"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAABBklEQVR42mPkEVBjIAT0tOQYSAGXrj3CKs7EQEcwfC1jISaerl49R5KhetpGWONvNM6oAhiJyWdX5kSRbYFOyrLROBuAOPv/+zlJhj5//hTOlpSUHo0zGpaNE6JFsCoqWEpannu3qw+RKFglR+OMyvlsTrYVSRoqVt4jqMbMzA7OPnTswmic0TCfJWcJwNlzp31AtCPuviHJ0FOnDsHZdlZ2o3FGwzhDjieUdqAyosxcdubTaD4b4DgrWPqGYH1Gaj4becE4cPkMOf5wAQ4WwoZ++PBuNM4GoE+NGk+I8lBNTQdrfxlZzWg+G5j+GTHxRGocj8YZbeMMVz8aub9Fah98NM6oAgBIakt0ZisCPAAAAABJRU5ErkJggg=="
SPRITE_DATA["robber_r_2_n"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA80lEQVR42mPkEVBjIAT0tOQYSAGXrj3CKs7EQEcwfC1jISaerl49R5KhetpGWONvNM6oAhiJyWdX5kSRbYFOyrLROBuAOPv/+zlJhj5//hTOlpSUHo0zGpaNE6JFsCoqWEpannu3qw+RKFglR+OMyvlsTrYVSRoqVt4jqMbMzA7OPnTswmic0TCfJWcJwNlzp31AtCPuviHJ0FOnDsHZdlZ2o3FGwzhDjieUdqAyosxcdubTaD4b4DgrWPqGYH1Gaj4becE4cPkMOf5wAQ4WwoZ++PBuNM5GLRu1jIhxEFKBmprO6NjVIOpTU9K/Hu2fUR0AAKcAQOAPreohAAAAAElFTkSuQmCC"
SPRITE_DATA["tree_n"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABnUlEQVR42u2bsUrDUBSGU3GrSCYXKYUobgp2d/ENHDr1EfoOGXwTBycHH0JwdOncgoN7F0Gc3MIdesg53Bw8Sb5/uoTbNB/5f865N8nkpLwqPPXwcnfw+OvyzfV/j4qBCrC+aZKTsUV93ozn11Uz/tzsDs6X5kjHPx6/uGOAjSJjUi3SZEkzX6P0nJoaiBUBi54xqUZppKlR1lxJkvKGFQELomOPzHQ1x1onsSJg0euY9/rKWrusv03Xb1gRsOgZ02i/3Tfj8qLs/OKk86fHU+2ev7EiYOEydrO+bfWxJj/eebNmEisCFn099l85yalv6RgrAhYlY9YsaeqVpsfT9H6a/EvnxIqARaxjmvzk9JOaXFn7UqwIWF/3PKy1yKP3s4p9RcCGsB7zyBV3DLCxv+cRWdI7jVgRsOh1rKv+LafnzLkGrAhY9Iylz3MXtW0PUNpP91h3YUXAhvxtS7Wauq7Z+LYFsLFnTNL95W8znp2dts5/ev/hjgEGGGCAAQYYYIABBhhggAEGGGCAAQYYYIABBhhggAEGGGCA9V9/nRKnw2LmCuAAAAAASUVORK5CYII="
SPRITE_DATA["tree_2_n"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABoUlEQVR42u2boW4CQRCGj6YO0pyqIaTJ0eBq6jG8AaKq74LgTSqqEDxEk8qaakgq6jEkTRXuMoIJM7ndZvb6jdpc9pb9sv+fmV1uB6N6Vv1VLDfzs8+3T2/Jf+uq6mkAVloMUnnscTVu23cPTdv++tyf7a/10Z5/rL9ZMcD+hce0XGTxkqW/JeSYWg5EioCV5DEtR1nCkqO8vtJC+g0pAhYkrr0veD2Tqo83TyJFwKLnsdz7K2/u8r6LFAEryWOWOOwObbue1sknqo0vnyNFwCLWis3z8KJ2c3jGG9octDkjRcCi78ci+Mqb02QbKQIWxWNeL1nym6Wus9R7Fv9rYyJFwCLmMYt/utSTFl9ZxrF4EikCFvHMQ55zeHNRjtrPG/JbEKQIWKn7sRy+YsUA4+w+bmjfMSJFwKLnsVT1W5eas8sckCJg0T22fz2KnOY7A9TO03Psu5AiYH2+2yL/v86xZ/PeZ0GKgPX5/piMxf1v257c3lzs//L+w4oBBhhggAEGGGCAAQYYYIABBhhggAEGGGCAAQYYYIABBhhggJUfJ4mroF0SDg9FAAAAAElFTkSuQmCC"
SPRITE_DATA["tree_m_n"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABsUlEQVR42u2bsWrCUBSGo5TSwSF7B6FCtwp1LPQhOjj7AL6Dg+/SqUP7BF3cheKqQikuTlLo3i2cIYec05vYe5Pvn8LlmuQj/8859yb2Bvlt1qSeXh5Lx1+nq0av289aKsBSUy8kY5PFdXE8vLspjj83+8pxKW3OenngiQHWiYzJWqTlxCKZJSlL9rw1ECsCFnvGtB7Pkg1LxrRaZ5Gl1mFFwCLRhdfTIVmqq4fEioClmjG5vrJ42pKlkH7S1EMustKahhUBizFjp92pdFI+ypU5f8+Slp+Pt3Xpdb11FSsCFst6bDy/r/R005K5tdyDNl+OY0XAYqljmqe9vj+nLPeDFQGLvVfU+0NfBkLO6c25nIMVAYt9XzGkf7P8tq76qc3HioDF+H5M7is2vaYKOac2zr4iYKm+H/uvvHlrIFYELKXvPEJq2jnFdx6Ata2OWWqUt8cLuQesCFgbvgmWNa2uPQlvZrR1F1YErCv/balr/Sa1f/7hiQHW6Yxpmj1cVc75On4Xx+/bS54YYIABBhhggAEGGGCAAQYYYIABBhhggAEGGGCAAQYYYIABBlj6+gUrbbNBMmhW7AAAAABJRU5ErkJggg=="
SPRITE_DATA["tree_2_m_n"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABtUlEQVR42u2bsUoDQRCGNyLBwuJ6CyGCnY1lwIewSJ03SeG7WKUwT5DGPiC2GghikyoI9umOEW642exenNt8Uy2bTXIf+//8s3fJ4LK6Dbnrcf7QOP8yeQ3HqrNQaAHWtxrEeux+dlWPr+9G9Xjzvm6dl6WtWT19s2OAnYTHZBZpPrGU9JIsi/dSMhApAubRY1qPZ/GGxWNa1lkqNuuQImBO6rxrL+XqIdkxwPrqMXm+smja4qWUftLUQ85Ca6YhRcC8eGz3uWt8obqp6vHfNYd7SfPP22LV+L0puYoUAfPYK2r61ub/q6TnZQ7LeaQImBePaf6RevXmMcv1IEXAPOaY5iutn7R4IOUzY30u1yBFwLzfV4zVt1xveW+u/NTWI0XAgsPnY/Jsk3JGytVbWjJQzst7jEgRMO851oU3cp27OI8BVsJvqVIy7ZjF8zHASssxS0bF9ngp14AUASvhd/faM6iUexKxntHOXUgRsNL+29JFP6l5bP38y44BdtIe02o6vmhd87X9qcfLjyE7BhhggAEGGGCAAQYYYIABBhhggAEGGGCAAQYYYIABBhhggAHW/9oDviWwRbPkdbMAAAAASUVORK5CYII="
SPRITE_DATA["warehouse_n"] := "iVBORw0KGgoAAAANSUhEUgAAALAAAAB4CAIAAADdbu/QAAACAUlEQVR42u3cIU4rURSA4VNCUIimqitgHYgqREXDChqCRhTXkAocIUET0hWQCgQaQbqWUaQahcV1LnQ6vXe+z70EXpPLn9Mb5tDeaf8sSjS+OG/0/397/yjy3I4CBIEgqKWX4x2i6ftBl+8ZJgSCQBDkeofI5X5Q6j3DhEAQCIJDvEN07X6Q4z3DhEAQCIJ93yHcD8q4Z5gQCAJBsMs7hPtBd+4ZJgSCQBDUvUOMRmOngAmBIBAE//o9xGJ+40Q6aHH/ZELgLQNBkOr49z+qqtr6DQ8nL04tI7ffVyYE3jIQBI3fIYbD4fbv+HJoOan1MzUhEASCQBAIAkEgCGL/v4eo43Ewd2omBIJAEJC8D4EJgSAQBPxlH2K5fN7JC0+n10lfv1q9Zn3Qk8ll0te3dc4mBIJAEAgCQSAIBEEc0D5EW/r9gZ+WCYEgEAT2IZJfa7PJ+49K29o1SX1dEwJBIAga+3yIaOdzC6Jjn9MQPh8CbxkIgsKeZaTu6IVnGbGPXUgTAkEgCOxDRJHPMkwIBIEgsA9BZLQPYUIgCARBafsQ0bFnGbnsf5gQCAJB4FkGJgSCQBAIAkEgCARB2IeILj7LsA+BtwwEgX2IdqzXn2EfwoRAEAgCQSAIBIEgCDuV4VmGCYEgEAT2IcLfZYR9CBAEgmCL3mx25xQwIRAEgiDVD0elXKsNB7zqAAAAAElFTkSuQmCC"
SPRITE_DATA["warehouse_lit_n"] := "iVBORw0KGgoAAAANSUhEUgAAALAAAAB4CAIAAADdbu/QAAACAUlEQVR42u3cMU4CQRSA4YcxVhaEihN4DgsajaEgHsEDmIgdMRR2hsQDeARDYYy2FoazUBlqK1u73VGWZXa+rzNBSdY/jwn7oHfcP4kuGp+fNvr3X94+OnndDgIEgSCopZfjGaLp80HJ5wwTAkEgCHI9Q+RyPujqOcOEQBAIgn08Q5R2PsjxnGFCIAgEwa7PEM4H3ThnmBAIAkGwzTOE80E55wwTAkEgCOqeIUajsauACYEgEAT/eh9iPrt2RQo0v380IfCSgSBIdfj7h/V6XfkLD0dPrlpGbr+vTAi8ZCAIGj9DDIfD6t/4ctFyUut/akIgCASBIBAEgkAQxO7fh6hjMZi5aiYEgkAQkLwPgQmBIBAE/GUf4ubsdStPvHi/SHr8cvmc9YWeTC6THt/WdTYhEASCQBAIAkEgCGKP9iHa0u8P/LdMCASBILAPkfxcm03eHypta9ck9XlNCASBIGjs+yGine8tiMK+pyF8PwReMhAEXftsZ+KOXriXEbvYhTQhEASCwD5EdPJehgmBIBAE9iGIjPYhTAgEgSDo2j5EFHYvI5f9DxMCQSAI3MvAhEAQCAJBIAgEgSAI+xBR4r0M+xB4yUAQ2Idox2r1GfYhTAgEgSAQBIJAEAiCsFMZ7mWYEAgCQWAfInwuI+xDgCAQBBV60+mdq4AJgSAQBKl+AGZZXXeuOIhoAAAAAElFTkSuQmCC"
SPRITE_DATA["box_n"] := "iVBORw0KGgoAAAANSUhEUgAAABQAAAAQCAIAAACZeshMAAAARUlEQVR42mOcU+XCAAM6ajJwtpyZB5z96NQOOPvKrSdwNhMDBWDgNLMg+5MYgKx+qPoZlwRy3A4+Z1PmZ+S0OnScTZFmAH9WDVJlHos7AAAAAElFTkSuQmCC"
SPRITE_DATA["smoke_n"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAAYCAIAAAAd2sgZAAAAg0lEQVR42mPkEVBjwAZ2bFmGVdzDJ4qBXMDEQEcwfC1jRI4z5Hi6du0GVg1aWhpY44+YOB6NM+rE2ZEjZwjGEy6AHH/ExPFonFEFsOAK6ytXrsDZOjo6WNUQo3e0bKRt2djXVUd2/OFSU1TWNBpnNIwzZJAUF4RVfN6idSSpGc1nVAcAZSMvDi5yKxgAAAAASUVORK5CYII="
SPRITE_DATA["pee_a_1_n"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAACzElEQVR42u2cMUgcQRSG13A2as4TwUJRQSXiEcMlEMGAjYWVBCxiYcAiBBvBwlIhhb0WQiCFTYTYWAQkpLAN2AgiURSLiAa00RiTEBC1sNsbYcZ94+54N973V3PL7LL387+PN7N7V1aVeRS41MBij/b451ffAp/1IEAYh3EeqCwO4569awjHzZ0t4Xh/Y1c73zTHdHxt6oDEUaoI45wzztSLSVgmmS+Res1i6AFJHMZhnN+MM/VoEkl6NFuumVQo3pE4jMM4L5Rywayk5tj2iSSOUsU4dFMf53p/zbZ3sz33LvfvSBzGYZzfjJPo9MdpOM60ZhK/OdP11eOqdj/9J3GUKsaha4x7Mvo0kiMSfrnmnS0TXfOOxGEcxgVe78cVilNx+rvr9wzjKFWMQ0HKlmWSfk2yxpSsPSX8LVT/SOIwDuP86+MkvIjDFwnXbNfFJI5SxTgU3OKZg20v5mLtaSueq1KqGIfi7se54BqJo1QRxhXydw7FLEnvttpebnXN5zsXJI5Sxbh73scltX6Ms+a1vYf3defhuKum8tb3rDLRxDsSR6li3P35Tb5pn852nZvUO3e2+26bc0Pa4xMz85HnLm2lSBylinEl+t9KLa8rne7ZJfUMoaniOBx/nR2z4h2Mo1QxrnQZZ1JvW37N2FiXjpz/ceXM6Zcce6Hn1MibQe3xx28XSBylinFB6fzviI/60qE8Z/idHy4f/grHe9OLeiZW/w3Hs3/SJI5SxTgYVxRS991Ufqlc66uv1Z5rmtNXn5/Tv31B4ihVjINxTvRvayhyzsPsgr6PI3GUKsbBuCJnmcovybmT3R8i+zWTzHPSJI5SxTgYF4trEpZJ+rjc8Fwi97Y+P07iKFWMg3FeSuVXbniGxFGqGAfjnChO72bSyf53p/NJHKWKcTDurvUye5n/cBS9Vv2pfP2cYX4uG2jfByZxlCrGeaErbyb+nbWZ1VwAAAAASUVORK5CYII="
SPRITE_DATA["pee_a_1_m_n"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC4UlEQVR42u2bv0scQRzFR7mI4I8caKVFwECCh4FDsBFsLUIQLNIYuDQWAcMV9wdcYZHOFFcGSRHIFQoqYpXCRkihIP4IJ4HkiAlaKJ5GuUqLdLujzGRn7maXPe/zqrnhO7fL473Hd2Z3WzqTT0QjY3JxTDm//HIj1Ou2CgBxENcAaIlzxg3n+73xo2cD3vhwvxw4L0NXsz17hOKwKsSRcZH2YrqcMoGcZTJMss+2B0RxWBXiyLha9pgm2WSScbpezwQmvR6Kw6oQ1xBIxOEmXGWZqz0sisOqEEfGiTrP10wyxSTL6tnPGu1h80LZ06E4rApxZNxdXPy8UM4nHyc1NWXnveHuyrbyurZ9JYrDqhAnOI8TQgy86gjMlCiz1eQedPXyPIrDqhBHH/e/TLHNnShhcj8oDqtCHBlXS39km0H1/Kdtzso1KA6rQhwZF9b+0WStq/5RV4/isCrECc7jhP65atiZ6KqvlOd5ropVIY4+Lo49oO25G+dxWBXimquP23r6wOpPR75fh9rTRQm+c8CqEHc/+zjbXNOt3TyveuOZkzYnPZrtHtPVe3woDqtC3P3p4yZSN4GL3+Uyyvmh6aKo9ZzO1TMB28zSnbuhOKwKcc11HqfLtefZgvSr18l+cDifdPIumw7lz1XpVxXFYVWIa9LzuG/zU8r5Dx8XlPOFrzeh3vTr0fbAmj8nl954/UcbisOqEEcfdwvZh35G/JpbVBcdV7zheF+PPx70z+NeHFyjOABxEBeLjFsblJ8z+Jn15fhMnWV9wTVyD2h7TofisCqAuLi/Hyfn2lVpKrC+K1VEcVgVQFwoGSf3YjrY1lyV3ljlly4H45Z9KA7iIK7xMq7wt9sbpzPvnVygK5WzrC8GZt/b6SUUh1UhDoSyV935lHOegygO4gDERZ1xlcO9wMUmNa4g93cm746gOKwKceBuxt36tuF0Xrngt7QkramRkU7549VSAsVhVQBxUeIfrDoHNl5Bz/kAAAAASUVORK5CYII="
SPRITE_DATA["pee_a_2_n"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAACzUlEQVR42u2cP0gcQRjF13A2/rmcCBaKBkwweCgcAQMKNimsJJBCCwMWQSwtUiqksNdCCFjYKGhjERCxsBVshCCJGFJEVNDGP1FDIMQU6fbGMON+k91Zd9ffq+aWb5e5x/seb2b/VNQU2ry48Gq5V3v8w8CGlzY88ADEQVwKUBGVxz171+SPH3W2+uODz3vaelON6fjHySMUR6tCHHDucaYsJvEySb0E6jXvKgOiOIiDuOx4nCmjSSDJaLa+ZkKcfofiIA7iUoGc7Qm2nhVVjW1ORHG0KsSB23Kc6/012+xme67r/TsUB3EQlx2Pk+Di24U/LjwuRD5R0/XV4yr2Fn+iOFoV4kCu9XV1oHe48CxbmOYg8TsUR6tCHPtxUk9JAkz+e3PO5DhaFeKAl7P1Mkm+k6wrw+SvJORNFAdxEJe+HCfxizD+IvE1yXXiXJOiOIiDOC8z9xzU+wy2WczF2tMWcb4LgeIgDuKyuR/nwtdQHK0KIC7pz47cFSTZbetppdU1u75eozhaFeIynuOiWj+GWfPazuF9w29//Lyu+r/nrHqiye9QHK0Kcdl8X1WyxozKs0z1tvtuO3ND2uPj0wuB567s5lAcrQpx9/TbSurzwy727KK6h9BSdeqP12bGrPwOj6NVIY7vx/2LF0/Ka8bmhnxg/fzmL6d/cqxH71Ojbwa1xztGllAcrQpx3v387khasNqu3Gf4Xh6uH5/54/2pZb0nPrzyxzOXeRRHq0IcHpcIqPtuqn+pvtbXWK8911TT11iu6f9yjeJoVYjD45zgx+5QYE1tcUmf41AcrQpxeFzCvUz1L8m5E92zgXnNBHNNHsXRqhCHx4XyNYmXSXJcaXgukrltL7xFcbQqxOFxqYTqX6XhaRRHq0IcHucEYbKbCecHn5zWozhaFeLwuLjxsvin/OMkeK16qPz9kqG+VPS0zwOjOFoV4lKBvwua+WyCMd5IAAAAAElFTkSuQmCC"
SPRITE_DATA["pee_a_2_m_n"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC40lEQVR42u2bsUscQRjFx6CSQuNBUmkhKCR4RDiENIG0KUSEFDYW2lgEEizuD7giRbpYXCliEcgVEZIQUqWwESwMSKJyIuihCbEwxJjIVVrY7X7KjDuTnV33zt+r5oZvbo/He49vZudaOnJ3VaPhycIj7fz7saXUfsMNBSAO4hoALVnLuKFSTzDuHewLxnvrtch5CVPN6oufKA6rQhwZl2ovZsopG8gsk7DJvjg9IIrDqhBHxtnuMW2yySbjTL2eDVx7PRSHVSGuIdB6VQ/2lWW+9rAoDqtCHBmnYp6v2WSKTZbF2c9a7WFLKrKnQ3FYFeLIOKWUOto50s7n+nOGmpr33vDbh1Xtc+P0lSgOq0IcGXdZrtnMXxVk5so+VM6jOKwKcWTcZfkl8yJrGWfze1AcVoU4Ms4210z7WZsMivOdrjkra1AcVoU4Ms5nvsh6m7W++kdTPYrDqhCnuB+nzO9Yk85EX32lnJfvWFEcVoU4+ris9IBJvANBcVgV4pqnj/tyr83pSx9snSTa06UJ7sdhVYhrzj7ONddMa1f+1IPxs4N2Lz2a6x7T150+FIdVIa55+rjR/Gnk4pfFCe38/amK+t9zOl/vBFwzy3TuhuKwKsRdr/M4U64NT5fFpzte9oNDpZyXu2wm1N7Uxac6isOqEHdNz+M25sa187Pzb7Xz5eXTRH/05MObkTU/Dv4F48XtdhSHVSGOPu4cprvCjNh9taAv2j8Mho+7b4fjgfA8bmTzBMUBiIO4TGTcpwH5niHMrM/7v/VZ1h1dI3tA13M6FIdVAcRl/X6czLXj6nhkfWe+guKwKoC4RDJO9mImuNYcV5865ZcpB7OWfSgO4iCu8TKu/PdWMC5MzHh5QGe+6Fhficy+51PvUBxWhTiQyF716+ui9xxEcRAHIC7tjDvcW4tcbFPjC7K/s7k7guKwKsSBixl37r8Nv+a0C76LJQVDjUQhH44/VltRHFYFEJcmzgAy9QQ6NNYjpAAAAABJRU5ErkJggg=="
SPRITE_DATA["pee_b_1_n"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC6klEQVR42u2cQUhUQRjHn7FdMteNQMFQQaVoyVglOwRePOhFBA96MPAQ0iXw0LFDh+55WPDmRcG9eAhCBDt0CbokIiqKUqJGQWhpRRDZodu8EWZ6M/veuDvu73/6dvjeY/bP//vzffPebtXlzPXAJQbnupXrL4beBD7jQgAgDuI8QFUcj+t8ek3Eze0tIt5b21Hm63J068vPPqE4ShVAnHOP0/ViJl5mkm8C+Z7l0AOiOIiDOL89TtejmcCkR7P1NR1K5XcoDuIgzgukXHhWUjm2fSKKo1QhDvyvj3N9vmbbu9lee5bndygO4iDOb48zwfGHYxFnWjOJb053f3ldxs7sLxRHqUIcOOVxtx91RPqIiX+59jtbT3TtdygO4iAu8Po8rlQ+Fae/O71nPI5ShTgQpGy9zKRfM5kxTWZPE/8tVf+I4iAO4vzr40z8Io6/mPia7VyM4ihViANBEc8cbHsxF7OnLXiuSqlCHIh7HufC11AcpQogrpS/cyhnmPRu725ctLpn19YJiqNUIe6c93FJzY9xZl7bPUzW/RHx3SvVRe9Z9kSd36E4ShXizs9v8nXndLZzblLv3Nmeu61PjSjXn0zMRF77ciOF4ihViKvQ/1ZquV/t9MwuqWcITZcORbyQH7fyOzyOUoW4yvU4HXrawpmxsS4dmT/99rfTLzl+T+1TDx8MK9dvjRVQHKUKcUHl/O+Ij5i/KT1nOArDV5+/inj3+ZzaE2t/iDj/PY3iKFWIw+PKAvK5m+xfsq/1NlxVXqvL6W0Ic/o3T1AcpQpxeJwTvF+8I+L6xnC+/vJxW8RtfQV1H4fiKFWIw+PKBD83RjT+tSRlLUX6YH74dWS/poM+J43iKFWIw+Ni9Wg12ULR95F9MDc6lcjeVmYeozhKFeLwuFiQZ09dj+YCsn/lRidQHKUKcXicE8Tp3XT4trfqNB/FUaoQh8edNQayf8MPB9Gz6r709XOa/Fw2UL4PjOIoVYjzAv8Ad3kGePttjCQAAAAASUVORK5CYII="
SPRITE_DATA["pee_b_1_m_n"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC80lEQVR42u2bz0tUURTHr6ESaDhQECghmBQOCSK1Edq0KIgQWrhJsE27wIV/wEAF7XLhMqRFkAtdJNFGF26CFhWiNijGOGiSkOIPhFnpot17Z+Te3r0z9z3eOJ/v6s7lvB98Od8v55z7pqE1c0PVMh7P3NXufxz6EutzLygAcRBXA2hIs8f15zqCdWdvV7De+lmM3JcwxSy+/EPGIVWIw+MSrcVMPmUD6WUSNt7nWgOScUgV4vC4SnpMG2+y8ThTrWcDm1qPjEOqEFcTaEzDS/jyMl89LBmHVCEOj1NVztdsPMXGy6rpZ6162JzS1nRkHFKFODzuLI42jrT7mesZQ0zRe224PLuofa5rXUnGIVWIU8zjlFJdwy2RnpKkt9q8gyle7pNxSBXiqOP+5ymuvpMkbN6HjEOqEIfHVVIfuXpQNfd09VkZQ8YhVYjD4+LqH22u9VU/muLJOKQKcYp5nDKfq8btib7qSrnPuSpShTjquDTWgK5zN+ZxSBXi6quO+36zyemmd9ZPYq3pkgT/c0CqEHc+6zhXXzNd++2wFKyf7zZ7qdFce0xf3/GRcUgV4s5PHTeYPY28+PXYiHb/1rMpVemczteZgKtnmeZuZBxShbj6mseZfO3h6IT4dcVLP9ify3j5ls2E4oeS+FUi45AqxNXpPC4/+US7//bdtHZ/4utprC/9dOBiZMz27nGwXig0k3FIFeKo48ow2hZ6xOabGX3QzkGwvN9+OVz3hPO4R2snZByAOIhLhcd97pHnDKFnze/s672sPTpG1oCuczoyDqkCiEv793HS1wpzt4P11Wthj/x3+1ew7n7wg4xDqgDiYvE4WYuZ4BpTmLtn8C+9l5l88FJ2ioxDqhAHlK8zh76RcS8PWHo/5uU+0vtevcgrzhyQKsSBOHpV6Vm+fNAGsqZTKk/GIVWIA1V53MHWSuTFNjG+IHtVm29HyDikCnHgrMeV/bdhb1J7wW9xSZ8hpqznzYbrT6uNZBxSBRCXJP4B2v0Pm9shUz8AAAAASUVORK5CYII="
SPRITE_DATA["pee_b_2_n"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC6klEQVR42u2cP0hVURzHr/Fa0l5PAgPDBJPCR8EjykFwabAlggYdDBxCHB0aGxrac3jQ5pLQWxyCiCAHF8ElidAwihQtCsRKLYLIhrZzT3F+3XO891zvvX6+0+8dfvdw3pfv78vvnPunqaVyJkgL16f7jeOPBueCvOFQACAO4nKApqQ87sKdkyruPN+l4vWlVWO+lCONv7j7EcVRqhAHvHuc1IvZeJlNvg30OferB0RxEAdxxfE4qUezgU2P5uprEtL0OxQHcRCXC5RcL3D1rKRyXPtEFEepQhz4Xx/n+3zNtXdzvdb3+R2KgziIK47H2WB7ZVvFldOVxBcqza+P61h9+APFUaoQB0pdN5ojvcOHZ7lCWoON36E4ShXiOI+z9ZQsQPLfv9dMH0epQhwISq5eZtPf2ewr4/RfWeg3URzEQVz++jgbv4jjLza+ZjNPmntSFAdxEBcU5p6Dfp/BtRfzsfd0RZrvQqA4iIO4Yp7H+fA1FEepAojL+rMj+wWb3u352cNOc156s4viKFWIK3gfl9T+Mc6e13UN99t+qbi3tXnPa9Y9UfI7FEepQlwx31e12WMm5VlSvuu526vJYeP47YmpyGsfL5dQHKUKcQf020r688M+zuySuodw6shnFT+tjzv5HR5HqUIc34/7F5e7wz1jR1s5Mv/B/E+vf3K8z+xTYzeHjOPnRhsojlKFuOBgfnckL3jSo91n2ArDmU9fVLx2b9rsice+qbi+U0ZxlCrE4XGZgH7upvuX7msD7ceN10o5A+1hztXXuyiOUoU4PM4L3j27qOITHeH+euPDWxV3X2mY+zgUR6lCHB6XEXxfHhb8a0HLWoj0wfrQbGS/JkHOKaM4ShXi8LhYPdrRamPP8+g+WBuZTGRtL6duoThKFeLwuFjQ955Sj+YDun/VRiZQHKUKcXicF8Tp3SR8XV/0mo/iKFWIw+PSxrXq7/DHZvRe9b3292tCfq0aGJ8HRnGUKsTlAn8AE+0BR31RO/4AAAAASUVORK5CYII="
SPRITE_DATA["pee_b_2_m_n"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC9ElEQVR42u2bz0tUURzFr2HSImmgIFAi0DAcCkRqI7hxURARuHDjQjftAhf+AQMVtKuFy5AWQS5yoYgbXbQJWlRI6aAo45BKQkYmwax00e6978S9vu/r3Te+GT9ndedy73uPwzmH7/0xTedzXabeMDjdb+2fGXpfs284YwDEQVwdoClrGddbaA/aV292BO2tlXJkv4RrzNKT7ygOq0IcGVfTWsyVUxrILJPQZF+SGhDFYVWII+O0a0xNNmkyzlXraRC31kNxWBXi6gLNJ/ViX1nmaw2L4rAqxJFxJuH+miZTNFmWZD2rWsMWTGRNh+KwKsSRccYYc7B5YO3PdeYcY8rea8Ovs0vW9yapK1EcVoU4Mu64XNP0nxRk5so6VPajOKwKcWTccfkl8yJrGaf5HhSHVSGOjNPmmms9q8mgJM+Mm7NyDIrDqhBHxvnMFzleM9dX/egaj+KwKsQZ7scZ9xlr2pnoq66U/fKMFcVhVYijjstKDZjGGQiKw6oQ1zh13KfrZ2M99Pb6Yao1XS3B/TisCnGNWcfFzTXX3I+/K0H70V6Llxot7hrT150+FIdVIa5x6rgH+aPIyc/GR6z9Nx5Omf/dp/N1JhA3s1z7bigOq0Lc6dqPc+XavbEJ8euSl/VgbyHn5S6bC+U3FfGrguKwKsSd0v244uSwtf/lq7fW/okPR6l+9GjfucgxO3t/gva7UguKw6oQRx1XhbELYUZ8ez5tH7S7HzTvtF0M293hftz9tUMUByAO4jKRcfPd8pwhzKzF3V/2LGuLHiNrwLj7dCgOqwKIy/r9OJlrpYVbQfvylXCN/GNnI2hfu/sZxWFVAHGpZJysxVyIO6a0MODIL3uWuXKwNT+F4rAqxAHj68yhZ+SFlxd8eT3u5Tky+54+LhrOHLAqxIE01qoys3zloAaypjOmiOKwKsSBRBm3v7UcOVkzxhfkWlVzdwTFYVWIA/9mXNV/G35OWidsiyk9jjFVa9582J5bbUZxWBVAXC3xF2G4DJ9AViQJAAAAAElFTkSuQmCC"
SPRITE_DATA["party_a_n"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAACACAIAAADS5vE8AAAECUlEQVR42u2dO2gUURSGz4o2cSNxUQgWNi6J+OpUSAhRRBSL2ClBhGC0UUghKBoSWZLCF1raRGXBKoVgCEqCBA1LELVREDS4FoqC1QpG02hhN3MCO87Mztyd1/dVs8udmXvv/Jzzc+6d3Vy+rUOyxFJPp2ub1spi8sa1UHQfV3c19PuuEgAEBAgIEkkuCx7Ii+8x4Yf233E/99nZTqO+x7QfIgIBAgIEBAllNVMQLl58j1P7IH6ICASkMEBAAHgg+U8tJ01rYbqWw1oYkMIAAQFIJGthOgebyLVieI3MhO8xvRYWh2dBBAIEBAgIJOt1oOF+9WE8EYOfGjxnf6gMhX597W+aueY19VGPZUiIQEAKAwQEEK4HWuodtY5vVnvV93ab1vlxZllEBltmbQ9EBAJAQICAINEeSPueC8X5ut8npSYERCBAQICAQNgPJP5rP04eSH+va0K3b1yxjs9fHPPVh7nZSZ4cEQgQECAgpgCkmXUgv77HRE2oWNxsHRcGBqzjWrlct/1AYcI6LtfO1G8zW7DbHKrVbVP4ftK+V/uD+m0y0J+RLW+IQEAKAwQEmfBAK2s/Esr+oYmQBuCU1zVOed33vRx8hon+BPE9K0PEMVdf5bc/1SoRCEhhgIBAMrcW9rpzTSg3rgxelkbXwj5/esGTi5Bq9QsRCEhhgIBAslAHCsv3aHruXWX2iUCAgAAQEMTOA2nfM3P3XcM3OHx6B7NMBAJAQICAINYeKIjveTpXsY4PHuhp2gAKt3byFJvN0cdEICCFAQKCTP8+kPY9QAQCQECAgCDNHsiE79H1p92Lf3yd+/LrMk+xyeSIQEAKAwQEKUhn7/duj1WHvHggL++F+X6H3ABefncnCFGNkffCgBQGCAjwQNH4Id6NF96NB1IYAAICicn/xite/fhtHe9ZvzZxkxKHGlJSxkUEAgQECAiS6oG2TnZbHz4cX4hV53Zt2xTJfdPke4KMq3DqiX3u/SNEICCFAQIC6kAgJmozfW/td86l/7qY3EvkyTM5+B4iEJDCAAFBGjzQieG/1odR5iPwmpGunfQ9+ubqY/T1y+3qP8Ii8j1EIEBAgIAgi3UgvY9HDOwN8s2GjRL1mpF+t0s8/O+prp2Ua0QgAAQECAhiSm5m5rmvE8bGSpF3enr6IU9OeC8MSGGAgAAkY/uBdA4GIhAgIEBAAA2Q6+raxywAEQgQECAgyJwHyrd1uDZa1/LLtc3P5byvG4d1TRN9SwpxmEMiEJDCAAFB2jyQU14sla6p40u+8mVY1zTRt6T7nqjmkAgEpDBAQJBmD6TzohM6X3rxQEGuaaJvSfRAcZhDIhCQwgABAXUg6kDUgQBIYYCAgP1Awn4g9gMBkMIAAUF8+QfDTY4f2qnVeQAAAABJRU5ErkJggg=="
SPRITE_DATA["party_b_n"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAACACAIAAADS5vE8AAAD70lEQVR42u3dP4gUZxjH8XcTbfQUXSJYpTq0UEsTMIgGEUNSpBQR4fCSFAoWQiQKhuNEEIMp0yhyYGWRQiRyh4jKIaK2QnJ4AZUUqS7gqU0ELQJzI+xkd272nT+7n2/17vDezvu+8+N5fjzve7OtkXWbAuLw+S9zXfvcPrK50XP8wGMGAYGA0Exaw+aBFnd29xxrZudCTN8Tww8t3hvtPq/P5kUgSGEgIOA/VvA9/9+/iB+KPq8efE9W/375IREIBAQCAg+EEN6v5dgLAwgIBIQw8HthMWoMoYF7YaGHPbIYvsdeGKQwEBAQqqkDnTqQ+nCmthNO+5sy97zGV80seaAY80r5mzL9qAgEAgIBYRg90OKu00n7p/ldqeup3Hy3vn7o2vjRpQ+zxwbmoV57kp7LMREIUhgICOizB0r7nu9H73a8XueaEEQgEBAICMF5oFCs9pPlgdLX0zWhn8//mLSPn5jMNYZbM1c9OREIBAQCsgQIZdaB8vqeGDWh0dGPk/ZY+2LSnlr4tmP/sZn2Up99Cx37tP8+lLQXNl7p3GdsbKnP1FTnew3BeB6+PCsCQQoDASEMQx2oSO0n6/rFr1phuXWgZ3/e9+QK0os3ymJ+/rkIBCkMBISh2wt7tHllX248O36ycg/UPnwjaS9c/pIaeCBIYSAg8EBRfE8W2+f+VQfigSCFAQSEUIfzQGnfM33p8bJv8MU3W62yCAQQEAgItfZARXzPzVuzSXvvnp2lTaB9YZunWDZf/yYCQQoDAWGo3w+U9j0QgQACAgFhkD1QDN+Trj/lPRv04K/XnmLJtEQgSGEgIAxAOvv90y21GlAvHij2meis9+X4P7LgTDSkMBAQgr2wOBSpCfWLrPcEhhq/s0cEghQGAgKq90AP/3mVtD9Zv7o8D9HD+45Djd8hVJXvKbJuIhCkMBAQGkrr7dPvkg9/7L9XKw80/uGGjtevX/+18oUb1H2xXn6jw14YpDAQEII6UK2IUQfKIq/vKXNseT3Ne/PqoY8IBCkMBIRB8EAHT71JPpxu+GRieIt+eZeqzhjl9TQiEKQwEBCGsQ6U3sMKEc4G5eajDZX7mDK9S1W1oiLnskUgSGEgIDSU1vT0nVx/MDk5Ufmg63AeKPi9MBEIUhgICMF5oOpyMEQgEBAICFgGrR07dlsFiEAgIBAQhs4Djazb1LXT2lUvu/Z58Xok14379Z0xxtYU6rCGIhCkMBAQBs0DZeXFiYlzqfYPufJlv74zxtia7nuqWkMRCFIYCAiD7IHSeTGLdL7sxQMV+c4YY2uiB6rDGopAkMJAQFAHUgdSBwKkMBAQnAcKzgM5DwRIYSAg1Jd3jRSfNFKY0R8AAAAASUVORK5CYII="
SPRITE_DATA["party_a_r_n"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAACACAIAAADS5vE8AAAD+ElEQVR42u2dP2gTURzHfym61FRqcBAFFYyNiP8WBVtClSIFXZwUESVYXRQ6KFUpGIIVFEVHQdQSyCCOzSAWESnBITo46FKMizgIQgSjXVRwu7zAnXeX+9N3L5/P9HJ5eXf38uX3+/J775JUenBIwqb1OuvaZ2CkIUmjlc+531dtUXqJPgFAQICAIJGkwvJAXnxPFH7o4H13z/HqfC5S39PLfogIBAgIEBAklBVJvGgvvsepfxA/BEQgQECAgAAPJP+p5Zi0FqbWclgLIwIBAgIEBMJamPhfI4vC90S9FuZljSwpvieK74IIBAgIEBAIa2G2zH2cVF5Nhj6+6m/iXPOam7jQflGbTMa3PX1CeTFDBAJSGCAgwAMZwkT/fNsD8d2KiEhr9JrVvtMYVY63+wwszBCBgBQGCAjwQGAUqu+Zyi7YHg9SEyICASkMEBAklFS9/o5Z0ISx8eO++t+7XbTaFy9fF7faj5MHUo/7rQkRgYAUBggIxIA60I1Pe6x2ebxp+4FC5mG7T/OcbZ9MoWC1m+WyfZ+vp9p91lXszzWf6dnrkYhrP2HVhIhAQAoDBAQmeCCnvN7RxyGvq/6g2nfMdRzVZzj5jyDX03EuDz7Dyff4JazrkUD7fsIZx0tNiAgEpDBAQCAGrIVlsxuZkWVk05b90u1aWP7xzVCuYe/ibyIQkMIAAYGwJxp0Jizfo/I2t9KXHyICASkMEBDggUBHnj/60L0fOrvD1Q8RgYAUBggITPBAmbs7mZGYaV56H9u5XrysWe1DY3lf/snJDxGBgBQGCAioA0GS8OuHiEBACgMEBCZ7oPqXJWYkZrZK9/t1dPBDRCAghQECAuG5MF94+T2eIHj5nR7d7tHLc2FReCAiECAgQECAB+LZeNHw2XjdfA8RCBAQICAQ9gNJXHWd5SLp9/Xm+y+rvW/NKiIQkMIAAQG4eKDMmWft3D97WOL6nWXdiPO+dm1fb//G329azcm2pyNEICCFAQICYz2QF98TNeqeHnlyxWpWdx8x3nsRgQABASAg6N1n4zv2Miv/HdaUii//VD26oWtvZ+oaXxBOTv8hAgEpDBAQ4IES4J+as+Kv5qSOIxWt9vToMA4RCBAQICDAA5npmXTjwdrNsZ2rWCy59jlNBAJSGCAgMMwDNRqfmREgAgECAgQEvUBqePgAswBEIEBAgICg5zxQenDI9o3V/T9dP/xjKe3aJ6xxkojOcxjWmEQgIIUBAgITPJBTXiyVbintq675MqxxTPI9OsxhFGMSgYAUBggITPNAal50Qs2XTvk7yDhJ90C6zWEUYxKBgBQGCAioA1EHog4EQAoDBATsBxL2A7EfCAABAQICffkHQNODvkgIEmUAAAAASUVORK5CYII="
SPRITE_DATA["party_b_r_n"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAACACAIAAADS5vE8AAAD10lEQVR42u3dT4hNYRjH8XfEhiHuShYsjD8JO4ppQtKUsrKQpCZ/NpQFkcg0sSBiaeNPU7OynAWRJE0Ww8KCzWRWslDqKoMNYnfnqHu797j3PXPuOZ/v6r3nvue95779ep5fz/uec3p6l64N3cyu21NN+zw/sS4gDvNMAQgIBITupCeGB5p52de0z+L+6ai+J4Yfmhlofu7iiSkRCCAgEBDyz/wsfU+j/u34odi04nsa9S+DHxKBQEAgIJTdA2VJspZjLUwEAgGBgIBQkrWw0MIaWQzf0+1rYTFqbyIQCAgEhKAOVDe/ZrnmdXThk1kPFON/JfxNV655XTiY+HBFBIIUBgICDxSR8fenEp9OFWbixo+enP0wkd//NbPjUq19Y3pH4njC2724IgJBCgMBgQdCoUj6nrN9L+oeb6cmJAJBCgMBoUvpmZx8YxZywu7BA6n637o+XGufPnc5NKv9NPJAyeNpa0IiEKQwEBBCAepAW3sv1trV5WN1Txh6Uqm1Rwer9ftU7sz2qR6v26cyNDT7W6Oj9ft8Olza6wmRaz+dqgmJQJDCQEAIBagD9fWtTHVy7FxeNlat3hb+tw50/OGfjnigtDUhEQhSGAgIZfRAZaZy5FGtXb2/d8490MC9qx25hi1TP0UgSGEgIPBACHmuA71etyDq9bTih0QgSGEgIAT3hSGHPL777r/PfX1sY1M/JAJBCgMBoQgeqHJzkxnJmOqZt5n91tNnE7X2nt0DqfxTIz8kAkEKAwFBHQjdRFo/JAJBCgMBocgeaPLjDzOSMWtS9o+xB6gdPyQCQQoDASHYEx2KeJ9XK8/7CRnuiY69D1oEAgGBgBCsheWKuXoWUWzfE3Jw/5cIBAICAYEHasGLZFgX+ceLRPY9ydpPjGf/zNW8vfryvdbeumyRCAQpDAQEpPBAyXdEjA6OhaKvf3XK96StJ23esKL+F78/52re1j/oF4EghYGAUAoP1OjdWK14prTnhgxrLTG8Tt7qQCIQCAgEBGS3HyhL3xMi7N2J4VeK5HsOXfglAkEKAwGhFB4oD+9GzbKO0s74Ma4zuacnD+OIQCAgEBCCe+PRQfbt2z/n1zA8PCICQQoDASGUrQ40Pf3BjEAEAgGBgFAGerZv32kWIAKBgEBAKJ0H6l26tu4XSxZ+a3ry1x+9Tft0apxuJM9z2KkxRSBIYSAgFMEDNcqLIyPXEu3zTfNlp8Ypku/JwxzGGFMEghQGAkLRPFAyLzYimS8b5e92xul2D5S3OYwxpggEKQwEBHUgdSB1IEAKAwHBfqBgP5D9QAABgYCQX/4C356RV5QqgycAAAAASUVORK5CYII="
SPRITE_DATA["crowd_0_n"] := "iVBORw0KGgoAAAANSUhEUgAAAoAAAABYCAIAAADqXdEfAAAFDUlEQVR42u3dsYolRRQG4DOyrrKssGikpu4mgokIvoCBmU/gA5gbCQYLRuY+gE+wmcG+gDBsMmCk6WrkhuIamV1K3GKqqTp1u25/X3S5DD19e/rMoeq/VX11/8GjIOKjN987vb75+/cl3i998c6Hp9dP/vxlufdLq1z/8n3UkTpSR1u95l8GAGjAAKABAwA5ri4pAz5CbnQ0R8jP1JE6UkfHzI+NgAFAAwYADRgAiINkwCvmTzN9/cGnF39Tfv/bz7FaThY7y73UkTpSR/vPj42AAUADBgANGACIC8iAj5A/HSFbCtlYXELupY5QR3HWnNgIGADCFDQAaMAAQKyZAc/MpUL+RFxm7hUd+ZY6Qh2NzYmNgAEgTEEDABowAMTlZsCj1ld9+/5nMWvdoVyK2HG+tfX+f/z8qTpCHQ2so5nrho2AASBMQQOABgwAxD4y4D2v65VLEfItdYQ6WmTdsBEwAIQpaADQgAGAOF8GLPeFWCrHUkeoo/3nwUbAABCmoAFAAwYAYm4GLPeF2GWO9c2vP55ef/fwy1vfV0eoo/aa+uTtj0+vr188e+X7MSgPNgIGgDAFDQAaMACQ406c6fm+jHX3p69Or//5/Idb32fdv0tP7gu011SZ+2Y8P9gIGADCFDQAaMAAQORnwD25b/l+9vNK+b8j574z8+/ymC1/i3P9XcocK6wDdp/Hcb9T0lILte9P1PrXqO9LGQEDQJiCBgANGAAIzwMOOVaMyiZbfn7FjLklu2r5jFuvbc91K/et3ZpXtfz81vNk3Tx49d8Vg/Z/HlUXGfs/GwEDQJiCBgANGACIueuAa/a8Pric9z9yHtySNfZkmefKgWZmtzM/Y09eNSrfOsJe4j33j/Pc//lvfe5vj1G578u//jACBoAwBQ0AGjAAEDvIgGPQPHg593394tmtv2trTtySB9Ry4lEZRkYWcrQcqye7jYn5ejSs052ZUW1dH1zb/7b8jLXPkvF9iz3cPz3fJ8io61H3+d7Ov+c6tzz3uly/29Jr3rj37iv71Oa+VryuHd8IGADCFDQAaMAAQJwvA35Zmcsu3cTtOXHLcUq1+foy9+3Jt3rWX45aXzsqC4nkvaBbfn7Pa23PtRd0eV/NzKt61hO3nOcqeW1MzKT3vGfyEdbBj9oXvdanWnLfnuMbAQNAmIIGAA0YAIj8DLhnXru2zmmUUTlBuZ44FtmDNCbmQDFxfW0kZ9U9GdjWTLSmdr+NyqtqefCo8yzfb8mns6/nzOx/lfv8XEatO8+orxj0DODafs5GwAAQpqABAA0YAPbt6v6DRzEiQ2rJgFuOX5t/H3Vu5bquaFh/XDu32n7UGVlIyzFn5kPZ++WumG/NvJ9b1gT3nGdZC1vXKLdcz9q+7j21M+oZySve27Xfu3Wtbfa1bbkftq6DL/+f99yfW3vZ1r5Wq1MjYAAIU9AAoAEDAJGfAUfHvHZ0zI9vPf7Wcxu1n2d07N+bfZwVZWROo67nqGx1Zl416jxr64y3nn8t/x51HUbl9BnHzM5Ts49f+77LqONn37cZGfCo4xsBA0CYggYADRgACHtBjzi3m4P9UTNy5Yy8LWMf11H+k1MOyn6y95XNrrvrjmd7Z+yv+/j50yWuYfZ9nn38jOucUV+rKHulETAAhCloANCAAYAcV6/ffctVAAAjYADQgAEADRgANGAAQAMGAA0YANCAAUADBgAN2CUAAA0YADRgACDHvwnKHord5WHVAAAAAElFTkSuQmCC"
SPRITE_DATA["crowd_1_n"] := "iVBORw0KGgoAAAANSUhEUgAAAoAAAABYCAIAAADqXdEfAAAE1klEQVR42u3dv6oeRRgH4N8R/0CIIqTSRgghF2BvL2JhZW3jFehlJFdgY21lEcTe3guQg5AmqdKICOnsjhPIemYzO/vN7D5PdbKc7Fn2vN95mfntzF7d/fBhWO/uxw9uvv772fUUx0v3Pv3q5usXv/883fHSLPe/PK7O1bk65y23AAA0YADQgAGAPq7OnAGfIZc6mzPkc+pcnatzI2AAQAMGAA0YAMiBM+AZ86093f/i28MX8Z+//JDZcrgMvL5Tnavz2evcCBgA0IABQAMGgMiAc6Z8N4PlW2fIriJ7y965mjrnDHU+e05sBAwAGjAAaMAAQE6SAe+Z70a+RY6fq6lzjlrn2SgnNgIGgJiCBgA0YACIDDgXXtf7yZffZ688TO5FBs7P1DlnrvOl40+fPJpi3bARMADEFDQAaMAAQObMgEde1yv3IifIz9Q5cuIMuW7YCBgAYgoaADRgACDzZMByX8hFczJ1jjx4/DzYCBgAYgoaADRgACBjZ8By3+P59ZsPbr7+/Me/bj1OLpqTqXPkwZkqDzYCBoCYggYADRgA6OPtTPJ+X/bXO/eVMbfft4dfP3bf4H+M/P5gI2AAiCloANCAAYCMlwG3zI+Xx2vWacmD0y1HTEUGnAkz5qNm0vJyn9kZa+BS11/TX/bMfY2AASCmoAFAAwYAcr73Ab+4/i2vW+P4x0/fvfZ4dtwX+kgZTDbKIHvfw0tl1aNdTxb2xV36XJTHL3Wd7J+nHun6t9r/uewpS96785H3AQNATEEDABowAMQ64PRaH3zvwWe5Ld+qWR+89H+3yk62ylNjf+nme1vzO23JbntcT0tdLT0DUZP7HilHzIHWzY/wbMEI92fP3Lf08p/n//3jWbrmvkbAABBT0ACgAQMAudw64FfmxHP72qmsnWevOGf5/eXxmvcHL+UBa9cQL60b3nOd6Ajn7JGz9sjRe5+/x5rpWa5ztJrsfc6W38uev/etflaPe1tj7fr1mueB1j4PUSqfQ6rJfVt6pREwAMQUNABowABA+mfANXPZWTnH3XLOLMzL16zxWruP9NrsoSVjyI7504w561aZeo+Mbe311Kxr3KqWWj4jNVquc8+cdYTPzggZ8CzXv1XN17xfYM/nmWp+lhEwAMQUNABowABA5tkLuoe1e3su5VUt+4VuldVl8j2cM9h7i5fWKLdkt+X3t1zPUs5a1uHaZwuWst6Wei7PubS/un3Lt/2MbFWf6fzO6XRYv7vV39Iy9y1z2ZfXz984012bBxsBA0BMQQMAGjAAxF7Qb7oXdDqsG1ubmY28/nKrd8Rmx/1mW/bT3jNnykb73LY8f9C7nsvzvHK8Yn/1Eeq8Zs/22dcot9znlnvbo25b/uaX3792vW/Lnhb2ggaAmIIGADRgAIi9oLfOcVtygqU1XmvzgxHy41woB+2drW51/h6ZaMt59syrtvr89rjOpXXGLb/rkeu89zMZPe5nzTMBI9dtj17Tu5cZAQNATEEDgAYMAOR8e0G3zO/XfP/aPKPHGrgenj55NMV1LuVMR1LmqeW+tSPrfZ1b1ecsdV6uo53x8z5L3RoBAwAaMABowADAjat33n3fXQAAI2AA0IABAA0YADRgAEADBgANGADQgAFAAwYADdgtAAANGAA0YACgj38Bxwu5yFp1A7kAAAAASUVORK5CYII="
SPRITE_DATA["crowd_2_n"] := "iVBORw0KGgoAAAANSUhEUgAAAoAAAABYCAIAAADqXdEfAAAEv0lEQVR42u3dsY7dRBQG4H9RIFIUJCSqVEggUqShgIdIycvQACWk4WUo8xBLkSYFCKRUVOlQpO0okBZHWmttzRzfsf191eoqsby+sz6a+X3GV48/eRrqPX726Pbnf16/28XnU59+++Xtz29//WN3n0/t5fpPPzcOjcMjjUP+84FLAAAKMAAowABAjSsZcIbMz3Kh3Ots5H/GoXEoPzYDBgAFGABQgAEgMuDIcbfNz7b0+XdfH34M/PXLb9lbzpeG3M44NA5HGIfyYzNgAFCAAUABBgAiA84Y+W4Gy8/OkI1FtpeqPlHj0Dg8an5sBgwAKMAAoAADADlMBrxlvhv5GTlOb6hxyGj5cTrlxGbAAIACDAAKMABEBpyj9/V+9v1X2apvUq5GBsjnjENGzonX3offvHh1yL5hM2AAUIABQAEGAHKSDHjkvl65GkCGyYmz875hM2AAUIABQAEGAHLgDFjuCxB5cM6VB5sBA4ACDAAKMACQg2XAcl9G8/Lhz7c/P7/54d7PgciDzYABIJagAQAFGACG8yAHfb8vrHW23FfmzR5VvD/47fWf/x/nmy/u/PzhoydmwAAQS9AAgAIMADlZBnzz7u/ctVY+/Tyvn3TJg5f0gVXkwUfKzKbnnAWZ6MgZ5JbfywjXLTLv6FM/73e35P6/tr5smfuaAQNALEEDgAIMAGTsvaCX5L5L1tD3uC/0aLnLknwonfLCLc9/hOOMfN16ZdVnzoD3mK1WP99QcR0utf/ze88hzWipXy110wwYAGIJGgAUYAAg4/UBz/b75v617/c+v86d/Vgj9AdPc4sl7wm+VJ/oksymV6655e/e65h76d9tOc+132/1eMgO+90vlfuOMD7PlvsuqU29/u9clmwGDACxBA0ACjAAkG37gFt6p3ppyYPXvj/49x9f3ns+T396vurfp1OfaEWOtWW2uvacs5M9k7fMufc+JkfL+/f+vY9wD5nmu2vvny334SV1Ybqfczo959QrMzYDBoBYggYABRgAyLYZcEWOmwutv2+ZE6QgvxktE604z71kwCPkc1mQq00tydIqnhu41PgZ7W/nUll1xfFbxlj1swtz9/lezzPJgAEglqABAAUYAHK+vaBTsF90rzX3ab67JCdIp4xkbT9cy16pOWiPbMsxW/bBrsjSlny/LeNn2k+59pmGud/rzGNyy/x4L+c5tz9zizcvXnU5Tsv+zy31paWueR8wAMQSNAAowABAzr0XdK/jT48zt1/0pX7fXvujVuwJnOL8aeQ+4F7Xs1demwV9kC3HXDIOs7IHdK5/dM7a3uUU9/5WPN9QcZ5LrvPaPZbnnqFJQ/5acR+u6M2tPr4ZMADEEjQAKMAAQPa5F3RFdpuGfDqder+qf8fR9uJOcca8lz1mW7LVufys4n2lFc9JVGTVa59vuNRzD6ON7errWf23sJf755YZsxkwAMQSNAAowABAxt4Leknm2mLt+vuSdzqOYJq33VyP1T+dDfeVnes3PZKKfcgrxmH1efbaB7jXvsQpzpUrzrPiemble3YxAwYABRgAUIABYFhXH370sasAAGbAAKAAAwAKMAAowACAAgwACjAAoAADgAIMAAqwSwAACjAAKMAAQI1/AWhNr71OU46rAAAAAElFTkSuQmCC"
SPRITE_DATA["crowd_3_n"] := "iVBORw0KGgoAAAANSUhEUgAAAoAAAABYCAIAAADqXdEfAAAErklEQVR42u3dsY7dRBQG4H8RCVKACIkqTZKKIkUkipS8AK9AQ0MDXZTHiOhIQ5OGV8gLUKZAokgNNFQ0SEGCNHSbWQlrbTzHHt/7fdXVzWbW1/b6aPzfM7744KNPwnge3v/z8vXPv9w+xPutLz//+PL18xd/HO791lH2v/PEebL0ffb1jl0AAAowACjAAECNCxlwTiLHzU652rk5er7oPHGeyI/NgAFAAQYAFGAAiAw4ctwcLMfd0ldf3Dv5c+D7H37NKeaIzhPnSeTHZsAAoAADAAowAEQGHPlujpXjnkP2Ftmh88R5klPLj82AAQAFGAAUYAAgMuDU575ZmO9GPke2ywWdJ4yWH6dTTmwGDAAowACgAAMAOdsMuFf/2bdf38hW/btyOyAHz4mXXicfP3ujb9gMGAAUYABQgAGAyIBzwL5e+S4QObG+YTNgAFCAAUABBgAiA47cFyDy4NPOg82AAUABBgAFGADImWfAcl+O4uanP16+/uenz659f7TxIfJgM2AAiFvQAIACDAAH9m4835fIMntuT/VnkftySs75+cFmwACgAAOAAgwA5Awz4DX399v3n79IaR/wqTq3LHPO9rTvzxknC/PmFOTZa7YTqs3pA354Xx8wAKAAA4ACDABkh7Wg//7r98vX7926c+37a8Z59OD9HHld6BH6X5dmhFtmltWZ69LPm+K8ufo4brk9xPrPGWv957Z2TJlTm8yAASBuQQMACjAA5LyfB7w0910zztGfEzxa7pud8sKKbavOcSv24V5ZtQw4w6y7PvIxmsp9v3n627X/t/3uzgi5bwbIg82AASBuQQOAAgwA5PhrQffqx2rHefmq/ZfXeZsH3FmUH0xlGC9fvR3zuyd3c11O3I4zNWY7Tk4oHzrV9YfX9CXP+fmlOe7Uz1f0T295rEcec69t6/V9kTm/a+l1aU7uO3UtvXod/u+faa/n7XX+0YMMtc7zmrpmBgwAcQsaABRgACDb9gGvua+9pgerQrudbe57NW9Yps1LlmYh1WNWr43cqw91r+fvjrYW9Aj9yr32YUXf815jVmxb9WfvNf6cPHjNNartCV5zHV76naFevb+9+ozNgAEgbkEDgAIMAKS+D3jpfe1eaz5v6Wrf2P/PHh4/e5MjPKdzTU6zVzbZqz+yV39tirPepdn/VD7X67sIZMj+8va4r3kWbzo9r3dpjjv1HPc11+FeuexetcwMGADiFjQAKMAAQOr7gHv1Nk3dT1/aj9VrnBSs57nmOZRTn2XqeZkj5IJT47fPPN6yZ3fLPs5e/ZQVGW2v8SvWAW7HXPps7COuBV3dOzv1u+bktXMy2l7XtzX9uyOsP1FdO8yAASBuQQOAAgwAxFrQ2TlvWJrjjqAid+y1dmt1bl2RifZa83Zprr/leVi9nSMf6yMe93b8JN3/NivWz684byuuw1tmzGbAABC3oAFAAQYAcpy1oEe+vz+ais848jrVmbHe7Gjb1kvFcbmaz427nRX7s2LMCtV/jxXrKm85vhkwAKAAA4ACDAB0d3Hj5of2AgCYAQOAAgwAKMAAoAADAAowACjAAIACDAAKMAAowHYBACjAAKAAAwA1/gUA4WOErGso6AAAAABJRU5ErkJggg=="
SPRITE_DATA["lamp_pink_n"] := "iVBORw0KGgoAAAANSUhEUgAAABAAAAA4CAIAAAB7bu9tAAAAWUlEQVR42mP877+YgRTAxEAioL0GFhTehhjsqgKWDB0/ILl1CMUDI4+AGpzj5+WAVdGmbQcGsx9GNYxqGNUwqmFUw6gGrPW0npYcQUXIagZ7W+PBg3tDMR4AArAMKMVT1UAAAAAASUVORK5CYII="
SPRITE_DATA["lamp_green_n"] := "iVBORw0KGgoAAAANSUhEUgAAABAAAAA4CAIAAAB7bu9tAAAAW0lEQVR42mP0/d/BQApgYiAR0F4DCzJnE0M5VkV+DJ1Dxg/Ibh1C8cDII6CG8IOXA1ZFm7YdGMx+GNUwqmFUw6iGUQ2jGrDW03pacgQVIasZ7G2NBw/uDcV4AADGlQvuXqWilwAAAABJRU5ErkJggg=="
SPRITE_DATA["lamp_blue_n"] := "iVBORw0KGgoAAAANSUhEUgAAABAAAAA4CAIAAAB7bu9tAAAAWUlEQVR42mP0XfafgRTAxEAioL0GFmTOpkjsivyWDx0/ILt1CMUDI4+AGsIPXg5YFW3admAw+2FUw6iGUQ2jGkY1jGrAWk/rackRVISsZrC3NR48uDcU4wEAGFQMKtpN3qEAAAAASUVORK5CYII="
SPRITE_DATA["lamp_yellow_n"] := "iVBORw0KGgoAAAANSUhEUgAAABAAAAA4CAIAAAB7bu9tAAAAWUlEQVR42mP8f9WLgRTAxEAioL0GFhSe1lbsqq55Dx0/ILl1CMUDI4+AGpzj5+WAVdGmbQcGsx9GNYxqGNUwqmFUw6gGrPW0npYcQUXIagZ7W+PBg3tDMR4AfE8MgnVwYHQAAAAASUVORK5CYII="
SPRITE_DATA["forklift2_r"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAADvElEQVR42u2dX0hTcRTHf1YSpCFFRmi0USaSUUIR1FxIUA8RQhAUBfUQIbRSEQMjQiECSbJ6KMoo6MEQEjIhiQKz1UqkbBmLEWYj0iT7I5k+ZFFvv93oN+7d3XbvHX0+T2d3x3vP7pdzDr/f2Z0ZLleB+F/x+aqlHQz2SzsQ8Ds25hkC0goEQzBAMEAwBAMEg3+ZFe8feDybHPthAoFuMgwQDBCMHhaTSGSIu0aGAYIhGKRlD9MyPByx/QPk57vJMEAwQDB6WMrpPDYo7VVFebr+A+ERaZefLEAtMgzBAMHAth5mpG8l4p8sHgYeO0okr2cDGUZJBAQDG3qYdu01EE7kPMKyNVnLooXq3tYetd+O/lb6fH5+S9rdh9VxPvAHpP2tskL3WkIUkGGUREAwsKGHafvNk0s+Xf+1u05IOzNnvi03pW7md2k3/spW+ryqmpT2inNZSp/iNW5ph55FTF+LDKMkAoKB/XuJQ6/fSHtp4TKlz9O249JeX3He9ht0dUl0P3N584jS5+ep/OiLzReUPtvLt0i7urbe9LXIMEoiIBjY08O67mie39LYhyoPSPtu203bb8qX4Slp9/YFbffxCuZhlERAMEh2D8vK0t/7mpyM7pW1hn4IvX3F+vsjccUwPv5JGY/2uvFS2p4rrJp1eXcI5mGUREAwcOg6LLJnSv2GvymGv9rd3TpH91olJetEMn6zw8pZF/MwSiIgGJjvYdeqB5Vv7G6KzmauH9GujaL+By+XWBZorF5Y3JGt+d3evqRf18pZF/MwSiIgGJhfh8XuW2pCNww8v7W4ITmRvm9RH+9QxxnpKtQ9ZdNtwTwMKImAYGncw4z0rVg+E+/u6V5gbmswKYFOeMdivFOs9jcQmxBblUc/jH4UVs26jDxntoAMoyQCgoGyh8Xbt5xG7+lQ0s9p5azLyOyNDKMkAoKB+b1E7fFYhK+Mxbl+io+i/bmmY0gEK2ddRmZvZBglERAMJBl5eeb7Vqp7iZG+lUgMF1+eEar/41xVUyMctZfYU0uGURIBwUCxDsvM1P/OekNDowGfOmn3h6eTHqiVMfibd6obvsbO2auew23TvugU+j5ipX5AntlkGCUREAx09hL3ndU+t6v+LntPzyNpl5WVKn3+Pk8ipDYGny++aF5Evkp7tXueLf5kGCUREAzMP+Mcq2dYSapjyCk7qjy+Mc7zpMKfDKMkAoKBJMPlUq9XpqenTJ/UyP6kEZwQAxkGCIZgkH7rMG0PMNJLUtEznBADGQYIhmDgWP4A2jlnfDchJx8AAAAASUVORK5CYII="
SPRITE_DATA["forklift2_l"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAADu0lEQVR42u2dT0gUURzHn6UEaUZEERlp4MESaisoYtXMgxfDEBIiicDILqInZUMiOxSSBGYZVNTNKAqKPXSwMPMfIRYmGMtiskh6McqwOrQF3d7M4T1mZndm3NXP5/Sb9Tczb/bL7/dl3tsZM/LzC0WqEgyWyTgQOCDjnp4usVpZIwDBAMEAwRAMEAwQLM3JXA0XGQxWpOzYRkb6qTBaIiAY4GFaYrEZKgwQDBAMD0t75uZiyz6GvLwCKoyWCAgGeJhrhNumZby3aLtl/mRkXsbVVwupMEAwBINl9rChkdGUGlyoNeTbuez4VjL5VBgtERAMvPWwM8NbZVx6Ur1DbvddGR8tCypzKm4Z9zSb959Q5uzalmF5LiHqfbv3mowkcxzh2z0ZFUZLBAQDZ3OJobU/ZXxH9Cpzig8WmLamlTmfmn/JuOqJ9bkaRJOnF6/zm/iPbzIef3zJ8jhHLvRQYYBgCAYp5GEPdxpzZaE5dU5NdaWMo3NRZc7f63nGRnM04XP5iR3fmol+psIAwRAMlpcM83s6Unk9LJn3dJh/B2jnd4lXjhmeWnmqRsa3u+8r83un/ng6HiqMlggIBu6shw09E76tmZUkcWHZ2TkyXlz86mjfy2/mTR5mfN7YdF5YzR+az0uFAYIhGKTWetiQyPFtzayhLvELCwQOyXhiYswyP1b3W/2HwU5Nvjq9+AUeBgiGYJAO62F+rpk5RedbWq/ykWu1r5Wfn+40vs9HLfNUGC0REAzEylsPa6l6ablvca3aA6aeap7r2tHgzqC/3LNMedtnPX6dn1FhtERAMFDfh+1uG3XluS631sx0LM2+spFV7GjfDb0TrnyhS6ULjvJ1XmWOzTlUGC0REAycrYc5fa7LvTWzxHl3YyotBNB5lc7PqDBaIiAYWHuYW891ubVmlgxF57ZY5kQeLHj6RdsZgx0/o8JoiYBgYO1hma2G4ey5KUxziUZcP2v01o5/6nsvXU6uMOYSn4f7ZDz1PuabZ+jy3fIzp2PQ+RZzibREQDBQW1VjcJ2xFTe9+G+sTViuM4XVGcfNG2HdqbtlNDjerck5rPz0QyTu6CLb2zts5IQSPr4XYzCTlbWeCqMlAoKBg/uwj7HvMt5XsMnyQF7nmznbZee9uurf0A8MDMu4vLwkieOLZRkDFUZLBAQDw8M2ll9U/qHM4YE8yR/od/2CdZ7hJ8mMgQqjJQKCgVA+H7aSiMcTf5bZPHeXamOgwmiJgGCw8v+Ps9kD7HiJW77l9RioMFoiIBhI/gN4XSgakR1HpwAAAABJRU5ErkJggg=="
SPRITE_DATA["horn.wav"] := "UklGRjoSAABXQVZFZm10IBAAAAABAAEAESsAABErAAABAAgAZGF0YRYSAACAgICAgIGBgYGBgoKCgICAfHx8fHt7e3t7eoCAgICAgIaGhoeHh4CAgICAgICAgIB2dnWAgICAgICAgICAgIBzgICAgICAgICAgICAj4+PgICAgICAgICAbm1tbW1tbICAgICAgJSUlZWVlZWWlpaAgGhoaGhoZ2dnZ2dmZmaAmZqampqam5ubm5uAgICAgGJiYmJiYWFhgICAgICAgKCgoKChgICAgICAgICAgIBcXICAgICAgICAgICAgFlZgICAgICAgICAgICpqampqYCAgICAgIBUVFRTU1NTU1OAgICAra2tra2tra2tra2AgFNTU1NTU1NTU1NTU4CAra2tra2tra2tra2AgICAgFNTU1NTU1OAgICAgICAgICtra2tgICAgICAgICAgICAgICAgICAgICAgICAgFNTgICAgICAgICAgK2tra2trYCAgICAgIBTU1NTU1NTU1OAgICtra2tra2tra2tra2tU1NTU1NTU1NTU1NTgICAgK2tra2tra2trYCAgICAgFNTU1NTU4CAgICAgICAgICtra2AgICAgICAgICAgICtgICAgICAgICAgICAU1NTU4CAgICAgICAgK2tra2tra2AgICAgFNTU1NTU1NTU1OAgICtra2tra2tra2tra2AU1NTU1NTU1NTU1NTgICAgK2tra2tra2tgICAgICAgIBTU1NTU4CAgICAgICAgICArYCAgICAgICAgICAgICtgICAgICAgICAgIBTU1NTU4CAgICAgICAra2tra2tra2AgICAU1NTU1NTU1NTU1NTgK2tra2tra2tra2trYCAgFNTU1NTU1NTU1OAgICAgK2tra2tra2AgICAgICAgIBTU1NTgICAgICAgICAgICArYCAgICAgICAgICAgK2trYCAgICAgICAgIBTU1NTU4CAgICAgICtra2tra2tra2AgICAU1NTU1NTU1NTU1NTra2tra2tra2tra2trYCAgFNTU1NTU1NTU4CAgICAgICtra2tra2AgICAgICAgIBTU1OAgICAgICAgICAgICAgICAgICAgICAgICAra2trYCAgICAgICAgFNTU1NTU1OAgICAgK2tra2tra2tra2tgIBTU1NTU1NTU1NTU1OAra2tra2tra2tra2tgICAgFNTU1NTU1NTgICAgICAgICtra2trYCAgICAgICAgICAU1OAgICAgICAgICAgIBTU4CAgICAgICAgICAra2trYCAgICAgICAU1NTU1NTU1OAgICAgK2tra2tra2tra2tgFNTU1NTU1NTU1NTU1OAgK2tra2tra2tra2AgICAgIBTU1NTU1NTgICAgICAgICtra2tgICAgICAgICAgICAU4CAgICAgICAgICAgFNTU4CAgICAgICAgICtra2tra2AgICAgIBTU1NTU1NTU1NTgICAra2tra2tra2tra2tU1NTU1NTU1NTU1NTU4CAgK2tra2tra2tra2AgICAgIBTU1NTU1OAgICAgICAgICAra2tgICAgICAgICAgICArYCAgICAgICAgICAgFNTU4CAgICAgICAgK2tra2tra2AgICAgIBTU1NTU1NTU1NTgICtra2tra2tra2tra2tgFNTU1NTU1NTU1NTgICAgICtra2tra2trYCAgICAgIBTU1NTU4CAgICAgICAgICAra2AgICAgICAgICAgICtrYCAgICAgICAgICAU1NTU1OAgICAgICAra2tra2tra2AgICAgFNTU1NTU1NTU1NTgICtra2tra2tra2tra2AgFNTU1NTU1NTU1NTgICAgICtra2tra2tgICAgICAgICAU1NTU4CAgICAgICAgICArYCAgICAgICAgICAgICtrYCAgICAgICAgIBTU1NTU1OAgICAgICAra2tra2tra2tgICAU1NTU1NTU1NTU1NTU62tra2tra2tra2trYCAgFNTU1NTU1NTU1OAgICAgICtra2tra2AgICAgICAgICAU1NTgICAgICAgICAgICAU4CAgICAgICAgICAgK2tra2AgICAgICAgFNTU1NTU1OAgICAgICtra2tra2tra2tgICAU1NTU1NTU1NTU1NTgK2tra2tra2tra2trYCAgIBTU1NTU1NTU4CAgICAgICAra2tra2AgICAgICAgICAU1OAgICAgICAgICAgICAU4CAgICAgICAgICAra2tra2AgICAgICAgFNTU1NTU1NTgICAgK2tra2tra2tra2trYBTU1NTU1NTU1NTU1OAgK2tra2tra2tra2tgICAgIBTU1NTU1NTgICAgICAgICAra2trYCAgICAgICAgICAgICAgICAgICAgICAgIBTU1OAgICAgICAgICAra2tra2AgICAgICAU1NTU1NTU1NTgICAgK2tra2tra2tra2trVNTU1NTU1NTU1NTU1OAgICtra2tra2tra2AgICAgICAU1NTU1NTgICAgICAgICAra2tgICAgICAgICAgICAgICAgICAgICAgICAgFNTU1OAgICAgICAgICtra2tra2tgICAgIBTU1NTU1NTU1NTU4CAra2tra2tra2tra2tgFNTU1NTU1NTU1NTU4CAgICtra2tra2trYCAgICAgICAU1NTU1OAgICAgICAgICAgK2tgICAgICAgICAgICArYCAgICAgICAgICAgFNTU1OAgICAgICAgK2tra2tra2tgICAgIBTU1NTU1NTU1NTU4Ctra2tra2tra2tra2tgIBTU1NTU1NTU1NTgICAgICtra2tra2trYCAgICAgICAU1NTU4CAgICAgICAgICAgK2AgICAgICAgICAgICtra2AgICAgICAgICAU1NTU1NTgICAgICAra2tra2tra2tgICAgFNTU1NTU1NTU1NTU62tra2tra2tra2tra2AgIBTU1NTU1NTU1OAgICAgICAra2tra2tgICAgICAgICAgFNTU4CAgICAgICAgICAgICAgICAgICAgICAgICtra2AgICAgICAgIBTU1NTU1NTgICAgICAra2tra2tra2trYCAU1NTU1NTU1NTU1NTU4Ctra2tra2tra2trYCAgIBTU1NTU1NTU1OAgICAgICAra2tra2AgICAgICAgICAgFNTgICAgICAgICAgICAU1OAgICAgICAgICAgK2tra2tgICAgICAgFNTU1NTU1NTgICAgICtra2tra2tra2trYBTU1NTU1NTU1NTU1NTgICtra2tra2tra2trYCAgICAU1NTU1NTU4CAgICAgICAgK2tra2AgICAgICAgICAgFOAgICAgICAgICAgICAU1OAgICAgICAgICAra2tra2tgICAgICAgFNTU1NTU1NTU4CAgK2tra2tra2tra2tra1TU1NTU1NTU1NTU1OAgICtra2tra2tra2tgICAgICAU1NTU1NTgICAgICAgICAgK2trYCAgICAgICAgICAgK2AgICAgICAgICAgIBTU1OAgICAgICAgICtra2tra2tgICAgICAU1NTU1NTU1NTU4CAgK2tra2tra2tra2trYBTU1NTU1NTU1NTU1OAgICAra2tra2tra2AgICAgICAU1NTU1NTgICAgICAgICAgK2tgICAgICAgICAgICAgK2AgICAgICAgICAgFNTU1NTgICAgICAgICtra2tra2trYCAgIBTU1NTU1NTU1NTU4CAra2tra2tra2tra2tgIBTU1NTU1NTU1NTU4CAgICAra2tra2trYCAgICAgICAgFNTU1OAgICAgICAgICAgICAgICAgICAgICAgICAra2AgICAgICAgICAgFNTU1NTgICAgICAgK2tra2tra2trYCAgIBTU1NTU1NTU1NTU1Otra2tra2tra2tra2tgICAU1NTU1NTU1NTgICAgICAra2tra2trYCAgICAgICAgFNTU4CAgICAgICAgICAgICAgICAgICAgICAgICtra2tgICAgICAgICAU1NTU1NTU4CAgICAra2tra2tra2trYCAgFNTU1NTU1NTU1NTU4Ctra2tra2tra2tra2AgICAU1NTU1NTU1OAgICAgICAgK2tra2tgICAgICAgICAgIBTgICAgICAgICAgICAgFOAgICAgICAgICAgICtra2tgICAgICAgIBTU1NTU1NTU4CAgICAra2tra2tra2tra2AU1NTU1NTU1NTU1NTU4CAra2tra2tra2trYCAgICAU1NTU1NTU1OAgICAgICAgK2tra2AgICAgICAgICAgIBTgICAgICAgICAgICAU1NTgICAgICAgICAgK2tra2trYCAgICAgFNTU1NTU1NTU4CAgICtra2tra2tra2tra1TU1NTU1NTU1NTU1NTgICAra2tra2tra2tgICAgICAgFNTU1NTU4CAgICAgICAgK2tra2AgICAgICAgICAgICAgICAgICAgICAgICAU1NTgICAgICAgICAra2tra2trYCAgICAgFNTU1NTU1NTU1OAgK2tra2tra2tra2tra1TU1NTU1NTU1NTU1OAgICAra2tra2tra2tgICAgICAgFNTU1NTgICAgICAgICAgICtrYCAgICAgICAgICAgK2tgICAgICAgICAgIBTU1NTgICAgICAgICtra2tra2trYCAgICAU1NTU1NTU1NTU1OAra2tra2tra2tra2trYCAU1NTU1NTU1NTU1OAgICAgK2tra2tra2AgICAgICAgFNTU1NTgICAgICAgICAgICtgICAgICAgICAgICAgK2tgICAgICAgICAgFNTU1NTU4CAgICAgICtra2tra2tra2AgIBTU1NTU1NTU1NTU1OAra2tra2tra2tra2tgICAU1NTU1NTU1NTU4CAgICAgK2tra2trYCAgICAgICAgIBTU1OAgICAgICAgICAgIBTgICAgICAgICAgICAra2tgICAgICAgICAU1NTU1NTU4CAgICAgK2tra2tra2tra2AgFNTU1NTU1NTU1NTU1OAra2tra2tra2tra2tgICAgFNTU1NTU1NTgICAgICAgK2tra2trYCAgICAgICAgIBTU4CAgICAgICAgICAgIBTgICAgICAgICAgICtra2trYCAgICAgICAU1NTU1NTU1OAgICAra2tra2tra2tra2AgFNTU1NTU1NTU1NTU4CAra2tra2tra2tra2AgICAgFNTU1NTU1OAgICAgICAgICtra2tgICAgICAgICAgIBTgICAgICAgICAgICAgFNTgICAgICAgICAgK2tra2trYCAgICAgIBTU1NTU1NTU1OAgICAq6urq6urq6urq6urVFRVVVVVVVVVVVVVVYCAqqqpqampqampqYCAgICAgFdXV1dXV1eAgICAgICAgICnp6eAgICAgICAgICAgICAgICAgICAgICAgICAWlpaWoCAgICAgICAgKWlpKSkpICAgICAgFtbW1tbXFxcXFyAgICjo6Ojo6OioqKioqKAXV1dXV1dXV1eXl5egICAgKGhoaGhoaGggICAgICAgIBfX19fX4CAgICAgICAgICfn4CAgICAgICAgICAgICegICAgICAgICAgICAYmJiYoCAgICAgICAnJycnJycnJyAgICAgGRkZGRkZGRkZGRkgJqampqampqampqampqAZmZmZmZmZmZmZmaAgICAgJiYmJiYmJiYgICAgICAgIBoaGhogICAgICAgICAgICAloCAgICAgICAgICAgJWVlYCAgICAgICAgIBra2tra4CAgICAgICUlJOTk5OTk5OAgICAbGxsbG1tbW1tbW1tkpKSkpKSkZGRkZGRkYCAgG5ubm5ub29vb4CAgICAgICQkJCQj4+AgICAgICAgIBwcHCAgICAgICAgICAgICAgICAgICAgICAgICAgI2NjYCAgICAgICAgHNzc3Nzc3OAgICAgICLi4uLi4uLi4qKgIB1dXV1dXV1dXV1dXZ2iYmJiYmJiYmJiYmJgICAgHd3d3d3d3d3d4CAgICAgICHh4eHh4CAgICAgICAgICAeXmAgICAgICAgICAgIB6gICAgICAgICAgICAhISEhICAgICAgICAfHx8fHx8fHyAgICAgIOCgoKCgoKCgoKCgH19fX1+fn5+fn5+fn6AgIGBgYCAgICAgICAgICAgH9/"
SPRITE_DATA["truck_l__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACRUlEQVR42u3cv0sbYRgH8DfFzamlri4qCLabWLAIogTq5ODgEMhi/4gqCMGpi/+Bq0MHJykURBfpUHEMKKiLuHc6dejQ7bzBYM7kcj/y+UwXicn53pfneTjfpBZFDyEP+/sH8XGjsZbqd9vty0AxvLEECBACRDmNlPGkJyfHXbkcXV/fqkBoYQgQAoQAgQAhQITq3we6XZrtzztvbFp9FQgBAgEiL7Vu9gP1be7pYPzkPNXzHx/vXbngf2FoYQgQhAzuAyXnnl977Ve/wZevH6yyCgQChABR6Bmol7nn6Pg0Pq4vLwzsD3i3+9FVHLTVnyoQWhgCxFB/Liw596ACgQAhQFR5Bspi7knef0q7N+jPnb1Bg1ZTgdDCECAq0M4uPs0U6oS6mYHsiQ72RKOFgQARqvUdib3cE0IFQoAQIMhzBjr7G8XHc29HrbIKBAKEAFG4GWj6x+f4weX670KdXL2+8uzPDw8PXDkVCAFCgCwBAoQAIUAIEKQz0tj6Fz/Yth6oQAgQAsQQ7gdK7uMJGewNSu39mCukAiFAIEBkMgM1m82nR8njDnZ2WlYNFQgBQoDwubCQ7/fToAIhQAgQvEJtfn7RKqACIUAIEEM3A0XRw4tPmpqaePE5V1c3qd64X6+ZxbmVRRHWUAVCC0OAqNoM1KkvtlrfE8ffUvXLfr1mFudW9rknrzVUgdDCECCqPAMl+2InyX7ZzQzUy2tmcW5lnIGKsIYqEFoYAoT7QO4DuQ8EWhgChP1AwX4g+4FAC0OAKK7/J8bZsdaZZFcAAAAASUVORK5CYII="
SPRITE_DATA["truck_l_gold__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACQUlEQVR42u3cPUscURQG4LvBylQB7cRGBEGLgGJACUhkQWsLi4VtIv4FPyCwWPkftLWIYC9IbIKNaCcoiCB2qVINNhZ24xQu7rg7zsc+TzUj4+545+Xcw/Xu1qLoMeTh4OAoPm40VlL97tXR10AxfDIECBACRDkNlPGmZ6fHPLkcnV/eqUCYwhAgBAgBAgFCgAjVXwd6+DHTm3f+uWX0VSAECASIvNQ62Q/Us76njdHTi1TXD96veHLB/8IwhSFAEDJYB0r2Pcf7V+9+g6W1KaOsAoEAIUAUugfqpu85+fM3Pq4vfv+4v2Bk3VP8aJcbKhCmMASIvv5cWLLvQQUCAUKAqHIPlEXfk1x/Srs36N/NoaeoAiFACBCkVbv+NlmoG+qkB7InOtgTjSkMBIhQre9I7GZNCBUIAUKAIM8e6Px/FB/PfvlslFUgECAEiML1QBO/5+OTm9WzQt1cvb786s/P9gY9ORUIAUKADAEChAAhQAgQpDPQ2H6KT34ZD1QgBAgBog/3AyX38YQM9galNjTsCalACBAIEJn0QM1m8+UsedzGzk7LqKECIUAIED4XFvL9fhpUIAQIAYJ3qM3NLRgFVCAECAGi73qgKHp886Lx8bE3r7m9Tbc206vXzOLeyqIIY6gCYQpDgKhaD9RuXmy1dhPHm6nmy169Zhb3Vva+J68xVIEwhSFAVLkHSs6L7STny056oG5eM4t7K2MPVIQxVIEwhSFAWAeyDmQdCExhCBD2AwX7gewHAlMYAkRxPQNKd9QytEhFMwAAAABJRU5ErkJggg=="
SPRITE_DATA["trucker_l__light"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA7klEQVR42mP8+vU7AzbwyMmEgRQgt+8MQTVMDHQEw9cyxoVqCnCOmSA3VQzFFX+jcUadOMOVz15v78QqXtW3iKChs3dfHY2zAYgzU1VpOHvbpDyS4m80zgYmzlpDjbGKpyWFYRUX9Swfrc8GIM5Ou2Bvd+x69hbOdpMSJqim+tr90TijHWDBVW+RGk/IapDj3nTPmdE4o3KcIZdpD3pXjwbjEIgzXPmGGHFi1JiOxhlN4+yQ/xyqGLqz3Xk0n9EpzkiND/fKvaPBOMBx9u7hJSK0OBOhfjSf0bKtH2WlRJIG5P5yqqs2SepH44wqAAA5oVSBCzrqlQAAAABJRU5ErkJggg=="
SPRITE_DATA["trucker_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA6klEQVR42mP8+vU7AyHwyMmEgRQgt+8MVnEmBjqC4WsZI644IzWecIFT77+Oxhl1AQsuiWZmwvmvrSgOq7ioZzkiz43mM7rFGanx5JU3Cc4+fbt8tGwcgLIRGbze3olVfNa8VVjFq1efHY2zAYizVi1FONtNShirml3P3hJUY7rnzGic0TDOTruYkB03uNQoFIeOxtkA12ekAuT2yGicUT/OkPMKLkCqGtPR+oxu9Zl75V6qWLCz3Xk0zga4bESOA1LjdTTOaBtn7x5ewiHjTIQa7OpH44z6ZWOqqzZBDbN3XyVJ/Wg+ozoAAFu3UJdcwchAAAAAAElFTkSuQmCC"
SPRITE_DATA["robber_l__light"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA70lEQVR42mP8+vU7Azbg6urLQArYvXszQTVMDHQEw9cyRuQ4Q46nq1fPkWSQtrYRwfgbjTPqx9nr7Z1kGyTqWT6az+gUZ9zcvHDO8+dP4WxJSWmSDHr16tVonA2BfIact5aXOWNVE9m1dzTOaBhnoaHxcPapU4cIau4IVxoNRvpbxkJqPCGDS3ffwNl6yiJwdnKWAJw9d9qH0TgbzWcjPp9RohlXPhutz+gXZx8+vCNJc/vai6PBOEjz2cOH97H2u+XlFbGqGY0z2tZnVlYucM6tW1dIigPk+CNG72icUb9PTWofWUxMjCS9o3FGFQAAebhdW2BHy58AAAAASUVORK5CYII="
SPRITE_DATA["robber_l_2__light"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA20lEQVR42mP8+vU7Azbg6urLQArYvXszQTVMDHQEw9cyRuQ4Q46nq1fPkWSQtrYRwfgbjTPqx9nr7Z1kGyTqWT6az+gUZ9zcvHDO8+dP4WxJSWmSDHr16tVonA2BfIact5aXOWNVE9m1dzTOaBhnoaHxcPapU4cIau4IVxoNRvpbxkJqPCGDS3ffwNl6yiJwdnKWAJw9d9qH0TgbzWcjPp9RohlXPhutz+gXZx8+vCNJc/vai6PBOGrZqGUk1mcMOMaubt26glXNw4f3R4NxgMtGMTGx0WAc/JYBAFz7TkVvfY/wAAAAAElFTkSuQmCC"
SPRITE_DATA["robber_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA/ElEQVR42mP8+vU7AyHg6urLQArYvXszVnEmBjqC4WsZI644Q46nq1fPkWSotrYR1vgbjTOqABZi8srr7Z2jwTgE8hkyEBMTI8nQ58+fwtmSktKjcUbDfLa8zBmrolevXpGU597t6sOqdzTOqJPP5mRbkaShYuU9gmrMzOzg7NWrF47GGQ3zWXKWAJw9d9oHOPvS3TckGXrq1CE4OzQ0fjTOaBhnyPGEDPSUReDsZWc+jeazAY6zyK69BOszUvPZaLtx4NuNyEBeXpGgGjU1ndH+2QD0z3DFE674ICYuR+OMtvmMmHgiNY5H44y2cYarH43c3yK1Dz4aZ1QBAOH+VwK3JWz1AAAAAElFTkSuQmCC"
SPRITE_DATA["robber_r_2__light"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA7UlEQVR42mP8+vU7AyHg6urLQArYvXszVnEmBjqC4WsZI644Q46nq1fPkWSotrYR1vgbjTOqABZi8srr7Z2jwTgE8hkyEBMTI8nQ58+fwtmSktKjcUbDfLa8zBmrolevXpGU597t6sOqdzTOqJPP5mRbkaShYuU9gmrMzOzg7NWrF47GGQ3zWXKWAJw9d9oHOPvS3TckGXrq1CE4OzQ0fjTOaBhnyPGEDPSUReDsZWc+jeazAY6zyK69BOszUvPZaLtx4NuNyEBeXpGgGjU1ndH+2ahlo5YR0acmFeDKW6NxNvBlI6n969H+GdUBAJn/T0tjwy+/AAAAAElFTkSuQmCC"
SPRITE_DATA["tree__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABo0lEQVR42u2bsWrCUBSGVZwlk1sR6uRgoaMunfUNfAIFnfsQnTu0z9DFyb5BoUtBnBV8Axfp6hbukEPOIbl4knxnuoSbmI/8P/+58aZ9vf63YtbqZ5N5/GP6HvV3O62aFmBVq3YRj80+5+l4MH5Mx+fDKXO+NEc6/r3c8cQAa4THpCzSeEkzX1PhNTUZiBQB8+4xKaM0pckoq6+kkvyGFAFzUt0YnilrjjUnkSJg3nMs9vrKml3Wc8P1G1IEzHuOafS93/6l42SYlLLuCs+9HC+Z1w+PI0XAvOfY0/o5V8fhcams82NUeA9IETDvOXYvn1i9FN5nOEaKgHnxmNVLmrzS9HjW3k/yv3RNpAiYxxzT+KdIP6nxlbUvRYqAVfW9ojWLYvR+1uK9ImB1WI/F8BVPDLCm7/PwXNKeRqQImPccK6t/K9JzFrkHpAhYlfYES+s0a59Z1n9umv34SBGwOnzbMnmdRl2z8W0LYE33mFSLl1E6fuj3cue/ff3yxAADDDDAAAMMMMAAAwwwwAADDDDAAAMMMMAAAwwwwAADDDDAql83TjTFTh+oGbkAAAAASUVORK5CYII="
SPRITE_DATA["tree_2__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABnElEQVR42u2bMW4CMRBFl4g62ipdhESqFCBRQpMabpATECmpOURqCnKG9MkNkFJTE4kb0CDadJYLRsxobTJe3lTWyuvdJ/+vGVt253A4VpeKl/XbyeeryTL5t26qlgZgpUUnlcemH7PQ7g36ob3b/J7sL/WRnn/Pv5gxwK7CY1Iu0nhJ018T8ZhSDkSKgJXkMSlHaUKTo6y+kiL2G1IEzEl0rS9YPZOqjzVPIkXAvOex3Osra+6yvosUASvJY5rYb/ehXT/UyX9UGj9+jhQB8+ix4evorHY1nsntMasPkSJg3tdj/+WTJjktbiNFwLx4zOolTb7S1HWaek/jf2lMpAiYxzym8U+TelLjK2tdihQBK2nPI97nsOaiHLWfNeKzIEgRsFLXYzl8xYwBxt6935DOMSJFwLznsVT1W5Oas8k/IEXASj2vqKnxUnlG6q85g48UAWvD3ZbxYpJ1zWa9z4IUAWvz/bE4np8eQ/v+7vZs//fPH2YMMMAAAwwwwAADDDDAAAMMMMAAAwwwwAADDDDAAAMMMMAAA6z8+APBTMA8/yFqOgAAAABJRU5ErkJggg=="
SPRITE_DATA["tree_m__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABr0lEQVR42u2bsUoDQRCGE8kD5A0ErQ1YCb5B7H2GBLTOQ1hb6BPYWpnaJnaCpLBKIKSzOgIhrd0xxQ034+7F3bvvr45lk+zH/T8zu3fp7/eHXpOaLu4rx5+uHxv93ZNeSwVYbuqHZGz8fFNen16cldeb5bp2XEqbM5+8cccA60TGZC3ScmKRzJKUJXveGogVAUs9Y1qPZ8mGJWNarbPIUuuwImCJaOD1dEiWYvWQWBGwXDMm91exshTST1qyJ9csaxpWBCzFjBWronLS8HyozPl7lrT8fL1+Vv6ut65iRcBS2Y+N7i5rPd20ZG4ta9Dmy3GsCFgqdUzztNf3x5RlPVgRsNR7Rb0/9GUg5Du9OZdzsCJgqZ8rhvRvls/Gqp/afKwIWIrPx7znik33lpYaKMc5VwQs1+dj/5U3bw3EioDl9J5HSE07pnjPA7C21TFLjfL2eCFrwIqAteGdYFnTYp1JeDOj7buwImBd+W9LrP2b1MfDgjsGWKczpml2e1U7Z/uzK69f3r+5Y4ABBhhggAEGGGCAAQYYYIABBhhggAEGGGCAAQYYYIABBhhg+esXrPDJ9F/9/IMAAAAASUVORK5CYII="
SPRITE_DATA["tree_2_m__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABtUlEQVR42u2bsU4CQRRFF+MH8AckUlubWJBQas83YGHNR1hYWegX0FJBbQMdibGgwsTYWRESYmu3eSb7whtmFt8O51WTYWD3ZO7NnZldWrvdT5G67ub3lf3P10/FseqsyLQAa1q1Qj1283JbtjuXF2X78/1jb78sbcxsOGXGADsJj8ks0nxiKeklWRbvxWQgUgTMo8e0NZ7FGxaPaVlnqdCsQ4qAOanzur2Uag3JjAHW1BzrPfaTeClVpqXavyFFwLzk2Ga9qfyg3W2X7b9jDs8WzT9vk2XldWNyFSkC5nGtqOlb6/+vkp6X55yyHykC5sVjmn+kXr15zHI/SBEwjzmm+UpbT1o8EPOboT6XY5AiYN7PFUP1LcdbvpsqP7XxSBGwwuHzMbm3idkjpVpbWjJQ9sszRqQImPccq8MbqfZd7McAy+FdqphMO2bxfAyw3HLMklGha7yYe0CKgOXw3r32DCrmTCLUM9q+CykCltt/W+pYT2oeWzzMmTHATtpjWo0GV3vHfH1vy/b4dcWMAQYYYIABBhhggAEGGGCAAQYYYIABBhhggAEGGGCAAQYYYIA1v34BXffJC2qOy78AAAAASUVORK5CYII="
SPRITE_DATA["warehouse__light"] := "iVBORw0KGgoAAAANSUhEUgAAALAAAAB4CAIAAADdbu/QAAAB/UlEQVR42u3cMU5qQRSA4YMx1oSKBVFbEDcgERMqG+yMGzAWViRiYAOGVRjWQmVoiImVrR13lMtl5n5f9xJ9JOOfw8R7pLPbfUWJxuO7Wv//+fylyHM7CxAEgqCSTo53iLrvB22+Z5gQCAJBkOsdIpf7Qan3DBMCQSAITvEO0bb7QY73DBMCQSAIjn2HcD8o455hQiAIBMEh7xDuB+25Z5gQCAJBUPUOMRhcOgVMCASBIPjX7yFms6UTaaHJ5NqEwFsGgiDV+e9/bDabvd/wdPHm1DJy/31jQuAtA0FQ+x2i3+/v/45Ph5aTSj9TEwJBIAgEgSAQBIIgjv97iCqeew9OzYRAEAgCkvchMCEQBIKAv+xDLBavB3nh0eg26etXq/esD3o4vEr6+qbO2YRAEAgCQSAIBIEgiBPah2hKt9vz0zIhEASCwD5E8mttt3n/UWlTuyapr2tCIAgEQW2fDxHNfG5BtOxzGsLnQ+AtA0FQ2LOM1B298CwjjrELaUIgCASBfYgo8lmGCYEgEAT2IYiM9iFMCASBIChtHyJa9iwjl/0PEwJBIAg8y8CEQBAIAkEgCASBIAj7ENHGZxn2IfCWgSCwD9GM9foj7EOYEAgCQSAIBIEgEARhpzI8yzAhEASCwD5E+LuMsA8BgkAQ7NGZTh+dAiYEgkAQpPoBSP5vBCyWncsAAAAASUVORK5CYII="
SPRITE_DATA["warehouse_lit__light"] := "iVBORw0KGgoAAAANSUhEUgAAALAAAAB4CAIAAADdbu/QAAAB/0lEQVR42u3csUpCURjA8c+IZnHygVyCaJBeIMjBqSHbohcIhyYHg15AnIJeIHwWp3CRoKm1zXvK6/Wc+/ttgSXc/nwevJ92ttuvKNFodFvr35/Pn4u8bicBgkAQVNLJ8QxR9/mgzecMEwJBIAhyPUPkcj4o9ZxhQiAIBMExniHadj7I8ZxhQiAIBMGhzxDOB2WcM0wIBIEg2OcZwvmgPecMEwJBIAiqniEGg0tXARMCQSAI/vU+xGz26oq00Hh8bULgJQNBkOr09w/r9XrnLzydvbhqGbn/vjEh8JKBIKj9DNHv93f/xqeLlpNK/1MTAkEgCASBIBAEgiAO/z5EFdPeg6tmQiAIBAHJ+xCYEAgCQcBf9iHuzt/28sTT94ukxy+Xi6wv9HB4lfT4pq6zCYEgEASCQBAIAkEQR7QP0ZRut+e/ZUIgCASBfYjk59ps8v5QaVO7JqnPa0IgCARBbd8PEc18b0G07HsawvdD4CUDQVDaZzsTd/TCvYw4xC6kCYEgEAT2IaLIexkmBIJAENiHIDLahzAhEASCoLR9iGjZvYxc9j9MCASBIHAvAxMCQSAIBIEgEASCIOxDRBvvZdiHwEsGgsA+RDNWq4+wD2FCIAgEgSAQBIJAEISdynAvw4RAEAgC+xDhcxlhHwIEgSDYoTOZPLoKmBAIAkGQ6gdnsm/QwMBjogAAAABJRU5ErkJggg=="
SPRITE_DATA["smoke__light"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAAYCAIAAAAd2sgZAAAAe0lEQVR42mP8+vU7AzZw/vxVrOKGhtoM5AImBjqC4WsZC654unbtBkHNyPFHTByPxhl14ozUeMKlhhi9o3FGnTjDFdZXrlyBs3V0dEiKJ2S9o3FGdcCIXJ8tXbqW7PjDpSY6Ong0zmgYZ8igsrIRq3h7ez1JakbzGdUBAP0iN96NG6oZAAAAAElFTkSuQmCC"
SPRITE_DATA["pee_a_1__light"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAACz0lEQVR42u2cP0iVURjGvytNBaZEDUUGhoNEkeQNdAk0DV2cFFqD/oAhiJBUc8QVbIgGSydXHZyU/jk4KJEEGrX1RwcXUXSwVrdzz/C93vP6fcf7He/vmQ6H93yc+/A8D+853703t7f3P/KJR4uPY+fHWt9EIaMqAhAHcQEglyTjut52m/Glq/VmvPb9d2y9VCPNzz2cRXFYFUCc94yTejGXLHOpd4H9zCz0gCgO4iAu7IyTejQXuPRo2lyTUK68Q3EQB3FB4ISPzEqrRtsnojisCnHgoD7O9/2atnfTrj3K+zsUB3EQF3Yf55IvKzPfzLjmck0q92722p1fO7HPt+dRHFaFOHBQH3etv6lkjtjzErT1PmDvYWlkEcVhVYgDYh9XrpzSZpm9z6PcM4qDOIgLI+O0ueDSr7mcMZOcPZP0mygOq0Jc5fZxLnmRJF9cck17LkZxWBXiQHSI96raXszH2VML3qtiVYgDSe/jfOQaisOqAOLK+TuHLMOld1tva1Y9s25+GcVhVYg75n1cWufHJGde7R6mmxrN+GbtqUPv2c5EKe9QHFaFuOPzm3zpnk57zk3rO3fae7fNuULs/LNXkyXXjn/8geKwKsRV6H8rtTxp9Xpnl9Y7hHzDBTOefT2gyjsyDqtCXOVmnIS7t4pnxovnqkvWj0x98fohX/TeiJ1/cK8vdv5s1zCKw6oQF1XO/46EiK+3i3dqnVHOjD9sbJnx39Gp2LXvhsbM+PnPPygOq0IcGZcJSPdudq51nj+jqrGzMv9pGcVhVYgj47zg5G6hZI19xpR6NBSHVSGOjMtilv07Paxaa/dlUr8mQarJozisCnFkXMJcc8kyCfbahZ7mVPb2/mU7isOqEEfGBQk7v+48/YzisCrEkXFekKR3k7C9tupQ1e5QTx+HVSGOjMsG7ndcMePrTisGi/WbE8IzJ2K/D4zisCrEBYF92RgcApfSj0YAAAAASUVORK5CYII="
SPRITE_DATA["pee_a_1_m__light"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAACzElEQVR42u2bP0gcQRjFR7FKc4LYpIgkdopgYQixEXIxQevY2klSiGAKj2Bt5CyDhflD2oABsVJMomCj4L+QBGMRYjBBi4h6Cndp0+19hJnszO3suqe/rxrGb2+Xx3uPN9+uNcXiH1XN9WhlULs/1TkZ631rFQVwAFcFVZNmj+t53husm9puBOu9L7uh+7JMPfMP52AcUgU4PC7RLGbyKZuSXibLxvtcMyCMQ6oAh8dVcsa08SYbjzNlPZuyyXowDqkCXFVUXRoewpeX+TrDwjikCnB4nIo4X/PlZVHOszbeJ59ZZjoYh1QBDo/7twrfC9r9+uZ6Q8+u92z4aXZLe1/XXAnjkCrAKeZxSqnbI52hnpKkt9o8g6lf7sM4pApw5Lj/eYqr7yRZNs8D45AqwOFxleQjVw+K8puuPit7YBxSBTg8Lq7zo821vvKjqR/GIVWAU8zjVLT3qnGfbW0yoNznvSpSBThyXBozoOvcjXkcUgW4y5Xjft7pcPrRa0sbsWa6JIv/c0CqAHcxc5yrr5muXTspBusHH3e8ZDTXM6av7/hgHFIFuIuT4wa6W0Mvfvq4X7vf2JNTlc7pfL0TcPUs09wNxiFVgLtcHmfytd6hZ8F6/du+Ou93FDYetzqxAuOQKsAxj1OH83nt/ovX09r90bebsT70SN+t0J5fv8+C9ZvlHRiHVAFOMY+TNdZyPVjfu9qgbzo41vas3y3P425+2IBxFMABXCo8TnqT9Kx3B0fafZsemQFd53QwDqlSAJf27+Okr105zYf2lzI5GIdUKYCLxeNkFjOVa0+X8DUb/zL5YNq8D8YBHMBVn8eNfv0RrO8/WfRyg1Im69ifc/I+GIdUAY7yeVZdGM9690EYB3AUwCXtccd7nw1/yVr06Puj5UGZ72ZgHFIFOMrZ4+R3v+3GS4bLPYevQm8w0F3uefl+G8YhVQrgkqy/wEsjVOJhia8AAAAASUVORK5CYII="
SPRITE_DATA["pee_a_2__light"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC0UlEQVR42u2cP0hVURzH74smg1KkhqKCxEFEKPIFuQSZhi5OCa6C6SBBBEk1RxjUEA1WTq06NCmVNjQIoQQpupl/BhcpbLDWtvMOcn+93+ne8+491893Ohx+53Lfl+/vy/ece98t7e//iWqFkYXR2PmJjpdRaDgSAYiDuABQSsvjel71mvH5tgtmvLXyPbZeqpHmZ4dnUBytCnHAu8dJWUzjZZp6DexrZpUBURzEQVxxPE7KaBpoMpqrr0mopd+hOIiDuCBw1HWBq2elVeOaE1EcrQpx4F85zvf5mmt2c13r+/wOxUEcxBUnx2n85du7r2Zc31SfyrmbvXZvfS/2+vY8iqNVIQ4c9Lir9zuqeoc9nxWke8jK71AcxEFc2DkuD74mQfLfWt4zioM4iAvD41x9QZPvNPvKJPkrD3kTxUEcxIWX4zR+kcRfNL6muU5WZ3AoDuIgLgr6uar9LNU1i/nYe7qilv+FQHEQB3HFPI/z4WsojlYFEJfl+3F5hia7bV9vd7rmuU9LKI5WhbiC57i09o9J9ryu9zB9qcWMrzQc++97tj1R8jsUR6tCXDH/r6rZY6blWVK967nb7ux47PzD52+rrn3zcRXF0aoQd0i/rWS/P+zjzC6tZwjl5jNmPPPijpPf4XG0KsTx/biDGLhW2TOePXW8av3TqS9ef+TjW5dj528P9sfOn+wZQ3G0KsRFh/O7I6Fg8UblTK07Kpnxh50fZrz5bCp27et7E2b8aG0DxdGqEIfH5QLSuZvta92nG51qbK8szy2hOFoV4vA4L6j7NV61xt5jShkNxdGqEIfH5dHLfp8Yc1pr5zIpr0mQasoojlaFODwuoa9pvEyCvfZzX3sq9/b+SSeKo1UhDo8LErZ/3Xwwj+JoVYjD47wgSXaT8HNrWVHVqagnx9GqEIfH5QNDXa1mfFG14m6lfndSuOZk7PvAKI5Whbgg8BdgtheTkPKBogAAAABJRU5ErkJggg=="
SPRITE_DATA["pee_a_2_m__light"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAACzUlEQVR42u2aPWgUQRTHJ2Jlk0CwsVASuwTBQhFsAl4ucqljaxe0ECEpPCS1yqUMKUwUW0FBUhn8BJsI5lSMxCvESBRTGLx8wCWt3d4rZrJv3Nm9vfP3qmHu7e3y5/9+vPnoajT2TbvF1aVr1vm752cz+4ZDhkA4hGuD6Mob40pzo9H4xKn+aLz+eS12XoYrZ/HKUxxHqSIcjMu0F3NxShOSZTI07EvSA+I4ShXhYJx2jalhk4Zxrl5PE769Ho6jVBGuLeJwq14cimWh1rA4jlJFOBhnEu6vhWJZkvWshn3ym109HY6jVBEOxhljzPa3bet8z8keR85a8N7w08IH63uT9JU4jlJFOBh3ENc0860KyVzZ08l5HEepIhyMO4hfkhd5Y5zme3AcpYpwME7LNdd6VsOgJP/py1mZg+MoVYSDcSH5IvM1z4bqH135OI5SRTjD/TiT7Iw17bWtpgeU8/KMFcdRqghHH5eXHjCNMxAcR6kiXOf0cT8unPH60+Ovq6n2dFkG9+MoVYTrzD7Ol2uuZ99tNaLx2MdakB7Nd40Z6k4fjqNUEa5z+rjx4mDsw7cnL1vnj5bK5l/36UKdCfgyy7XvhuMoVYT7vxjn4tro9ZlovPz1l2n1GYWGcW+nl3AcpYpw7MeZzcWKdX7+wSPr/NTj96l+9I1L52Jzfv7ejcYP39RwHKWKcIb9OBm3Bvqi8cixXnvSRt2aszzc3I87+7KK4wiEQ7hcME6ySTLr+cYf67wmR/aAvvt0OI5SJRAu7/fjJNeO7FRi8/e6yziOUiUQLhXGyV7MFb45Q4JrGn65OJg39uE4hEO49mPc1Jfv0fjizVdBXrDXXfDML3uxD8dRqghHhFyrPrtTCM5BHIdwBMJlzbj6+orjl4Iix56frB+U/d0THEepIhzhzTh57/e085GJZs7m/dgXjBebOfderOI4SpVAuCzjL0/cHbn/hoDiAAAAAElFTkSuQmCC"
SPRITE_DATA["pee_b_1__light"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC8klEQVR42u2cT0hUURTG30SrxD8RFRQmFAVRhkNNoJtA07BNq4K2RRkYQgQO5lpEQRfiQtM2bW3hSrGyRQtDlED7swgqNQhCEiMct+7unMW9zr2+d2fmOb9vdbic+7x+fOfjnPtmJrG1tR34xKO5x9r1kYbhIM44EACIg7gYIBHG41pHb6q4pva0ilc//dDmm3JM69NtUyiOUgUQ593jTL2YjZfZ5NtAPrMYekAUB3EQF2+PM/VoNrDp0Vx9zYRC+R2KgziIiwUO+vCsqHJc+0QUR6lCHNitj/N9v+bau7nuzef9HYqDOIiLdx9n4y9Lkx9VXHWmKpJ7N7l38/um9vlyHcVRqhAHduvjLrUnc/qIXDfBNd8H5Bk+9M+hOEoV4oCxjyuUT7l6mTxnPs+M4iAO4uLhca6+YNOv2cyYYWbPMP0miqNUIa50+zgbvwjjLza+5joXozhKFeJAsIf3qq69mI/Z0xW8V6VUIQ6EvY/z4WsojlIFEFfI7zkUM2x6t7XGK07PPPVuEcVRqhC3z/u4qObHMDOv6xleJc+r+Orhsj2fWXqiye9QHKUKcfvnO/mmezrXOTeqz9y53rutT/dp158Nvsy5d+zNFxRHqUJcif62Un1ng9c7u6jeIaTOnlTx1FCHk9/hcZQqxJWux5lw91p2Zqw+VpEzv39i3us/2XP7snb94b072vWjrWkUR6lCXFA6vzsSRyxcz96ptQQJFb/+/VfFKwMT2r3Pn46ouPvrTxRHqUIcHlcUMN27SV9rOXHEKUd6ZertIoqjVCEOj/OC/5/vq/h49TkV//n1TcyYL3L2aCiOUoU4PK6QOPSvT+tf5Rez/pUR+eWVeh+UfZmpXzPBlJNCcZQqxOFxIXu0QHiZ9C8bSB98f2s2krPN9DahOEoV4vC4UJCzZyaPf1f6142uWRRHqUIcHucFmcp05M/cWF22yGqyyKePo1QhDo8rDjxovqDiOqsdT7L56+OGZ45rPw+M4ihViIsFdgB3RyTIp7O55gAAAABJRU5ErkJggg=="
SPRITE_DATA["pee_b_1_m__light"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC4UlEQVR42u2bQUhVQRiFx3ArCiJBkJGBiBq0KCSXvSx0nVs3IrYIoRZKvHVFLaWFZbUNDKKVUqbgxiCtqEyhyDBJKMmkeLZ1N+83Zrwz78693affWQ3jf9+9HM45/PPfa0Wh8FeVMy7OXjLuj7TfTvS+BxSAOIgrA1RkOeM673Tp9ZHjDXq98n45cl/CVjPRP47isCrEkXGp9mK2nHKBzDIJl+zz7QFRHFaFODKulDOmSza5ZJyt13OBS6+H4rAqxJUFKrPwEKGyLNQZFsVhVYgj41TM+VqoLItznnXJPvnMsqdDcVgV4si4f7H5edO4X3OsxlKzHLw3fPvktfG+vn0lisOqEKeYxymlTg+2R2ZKmtnq8gy2ermP4rAqxNHH7ZYpvrmTJlyeB8VhVYgj40rpj3wzKM5v+uasrEFxWBXiyLikzo8u14bqH231KA6rQpxiHqfivVdN+mzr0gPKfd6rYlWIo4/LYg/oO3djHodVIW5/9XFfz5z0+tH66flEe7o0wf85YFWI25t9nG+u2a59+aug1xfeLAXp0XzPmKG+40NxWBXi9k4f19fREnnx9Ss9xv26ziFV6pwu1DsB38yyzd1QHFaFuP2VcbZc6xoY1uu5T9/U/35H4ZJxL27NojisCnHM49T6xE3j/t0HY8b9/KNXiT70YHdbZM3qj996/XBmCcVhVYhTzOMkrjUf1etzh2rNRWsbxpq5s8V53Knn8ygOQBzEZSLjZDbJzHq29tO471Ije0DfOR2Kw6oA4rL+fZzMtT8LvXp98HCjXn9f/ajXVa33URxWBRCXSMbJXswG35omkWsyv7ZEfVW1iszBreohFIdVIQ7Eyrj84he9Pn91KsgN8q05r3pbDsrsQ3FYFeJAUmfVpzdywXPQBbKnU2oBxWFViAOxMm5j5Z3lLzmHGnN9HOw8qz5GcVgV4oB3xsnvfk9YL7lcrFm/F3mDvo5izejkBxSHVQHEpYltbQIpLPMt29kAAAAASUVORK5CYII="
SPRITE_DATA["pee_b_2__light"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC8klEQVR42u2cO2gVQRSG94qVEhMRFSJRUBREBUWvYBrBaCQ2Vgq2io9CBBEMmlokAS3EImpsbGNhleAjFhaCGASfheAjCoIEJSK5tnZzD2HGe8bd2d3ZfH91GM5MJj//+Tkzu3drs7N/krxw6ulp6/hw9/UkNixIAMRBXASoZeVxfTcOmHjNlrUmnnr90ZrvynGNj58cQ3GUKsSB4B7n6sU0XqbJ10CuWVQPiOIgDuKq43GuHk0DTY/m62su5Ol3KA7iIC4KLPSd4OtZWeX49okojlKFOPCvPi70/Zpv7+Y7N/T9HYqDOIirTh+n8ZeX916YuGNdRyb3bnLuzIcZ6/pyHMVRqhAH5nrcrvPdLb1DjhcF1x6K8jsUB3EQF3cfVwZfc8Hlv3nuGcVBHMTF4XG+vqDp7zTnyjT9Vxn6TRQHcRAXXx+n8Ys0/qLxNc06Rd3BoTiIg7gk6ueq8lmqby8W4uzpizx/C4HiIA7iqnkfF8LXUBylCiCuyPfjygxN7/Zlzw6vNVc/nkRxlCrEVbyPy+r8mObM67uHu9s2mnjn0sX/vWfpiS6/Q3GUKsRV8/eqmjNmVp7lyve9d5seH7SOX7x6p+XcWw/fojhKFeLm6beV5PvDIe7ssnqGUF+/ysRj1854+R0eR6lCHN+Pm4sju5tnxq4VS1rmD40+C/pPXjq03Tp+4uhh6/jyvn4UR6lCXDI/vzsSC57vbd6p9SY1Ez/49sPEn6+MWufePDds4oF3n1AcpQpxeFwp4Lp3k77W27nMK0d6Zf3RJIqjVCEOjwuC32+OmXhl1wYTf//6Xpwxb7fs0VAcpQpxeFyRWPRr0OpfbZub/tUQ+W3tdh+UfZmrX3PBlVNHcZQqxOFxKXu0RHiZ9C8NpA8+OTiRyd7uX+5BcZQqxOFxqSDPno0c/670r/0XJlAcpQpxeFwQNNr7M1/z59QrRVaPIp8+jlKFODyuHDi+b5OJt6pmnG3mT4841hyxvg+M4ihViIsCfwH+1iBZLAeeGgAAAABJRU5ErkJggg=="
SPRITE_DATA["pee_b_2_m__light"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC4klEQVR42u2aPWhUQRSFJ2IbEhARBBUTENEIFopg6bqRpNbWRkIsRNDCIFuraCkW/reCglglmKhgE8HEiBoNKEZiMKDBGJSNrd3sFWby7jjzdt+u36mG2fv2PQ7nHO78tFWrv02z4fj4Cef81f1X6vYNawyAOIhrArQVLeP6rvXb8ZZdXXY892Y2c17CVzMyOIzisCrEkXF17cV8OaWBzDIJTfbF9IAoDqtCHBmnXWNqskmTcb5eT4PQXg/FYVWIawqsbdSLU2VZqjUsisOqEEfGmcj9tVRZFrOe1WSf/GZfT4fisCrEkXHGGLP8cdk539nd6amZTd4bvnow5XxvTF+J4rAqxJFxq+WaZr5RkJkrezo5j+KwKsSRcavll8yLomWc5ntQHFaFODJOm2u+9awmg2L+MzRnZQ2Kw6oQR8alzBdZr3k2Vf/oq0dxWBXiDPfjTNwZa95rW00PKOflGSuKw6oQRx9XlB4wjzMQFIdVIa51+rjPB/YE/enmJ5O59nT1BPfjsCrEtWYfF5prvmef/6ja8eGXM0l6tNA1Zqo7fSgOq0Jc6/RxA+WdmQ+fP33UOb++b8j86z5dqjOB0Mzy7buhOKwKcf9Xxvlyrf/kZTue+PDFNPqMQpNxzy6NozisCnHsx5nFkYvO+eu37zrnK/de5PrRZ47sy6yZ//bTju88nUFxWBXiDPtxEud2bLXj3o3r3EULS86aiYO1/bi9jyZRHIA4iCtExslskpk1uvDdOa+pkT1g6D4disOqAOKKfj9O5tqv6WN2vGHTNjv+Ov/ejtt7bqE4rAogLpeMk72YD6E120WuyfxaEfXtHSYzB1c6hlAcVoU4EJVxlXef7PjQ2cdJXlDpKQXV+3JQZh+Kw6oQB/Jaqz68UEqegxrIns6YaRSHVSEORGXc0txrzy8lRY27PgZ/r1XvozisCnEgOOPkvd/d3kdO1WoWb2a+YKBcq7kx9hbFYVUAcfXEH/yEI5Gqon78AAAAAElFTkSuQmCC"
SPRITE_DATA["piggy2__light"] := "iVBORw0KGgoAAAANSUhEUgAAAFgAAAA4CAIAAAD2A6g5AAABmklEQVR42mP8+vU7AykgU8sRzm5xD8eqpmbnSoLmTL+2H87mehCMVc03hbVY7UXWSy3AxDAKRgNiNCCwABZaGLpw0zIEZ99lrGqsVY2JMAmh5mhpO5wdj1Re4Cp3RlPEaECMBgRVACMl7QiUsoAYgKO8oBaIn9BOdnkxmiJGA2I0IMgvI3CWC3qKCPal+wNeRpBaXiD7azRFjAbEaEBg72tk4mi3o/QdCiqxiksLCmMVf3rwzIB7DNnNuPomyOMpoyliNCBGAwJ7O+L/5pOEVd15gV3cSXdQtR2IAY+v32PANrY6miJGA2I0ILCXEfOs4rBKJFZmEy4jhiBA7oOMtiNGs8ZoQNCgHfHgNYKtIDqky4jRFDEaEKMBQXg8Ij4nn6QxiKFYLjAQsUZjNEWMBsRoQJA2r0HMWqmhApDHHXDNcYymiNGAGA0I6sx9DpXygphyYTRFjAbEaEDQdg0VMeUFMeuyiQGk2jW6hmo0a4wGBMOgXYtNTP+f1PJoNEWMBsRoQAyNdgSpeZha+69obddoihgNiNGAwAoArXOBXOiInj8AAAAASUVORK5CYII="
SPRITE_DATA["piggy2_b__light"] := "iVBORw0KGgoAAAANSUhEUgAAAFgAAAA4CAIAAAD2A6g5AAABkUlEQVR42mP8+vU7AykgU8sRzm5xD8eqpmbnSoLmTL+2H87mehCMVc03hbVY7UXWSy3AxDAKRgNiNCBGA2I0IEYDYjQgSAQstDB04aZlCM6+y1jVWKsaE2ESQs3R0nY4Ox6pTYGrbTKaIkYDYjQgqAIYKelroJQFxAAc5QW1QPyEdrLLi9EUMRoQowFBfhmBs1zQU0SwL90f8DKC1PIC2V+jKWI0IEYDAntfIxNHux2l71BQiVVcWlAYq/jTg2cG3GPIbsbVN0Eecx1NEaMBMRoQ2NsR/zefJKzqzgvs4k66g6rtQAx4fP0eA7b5l9EUMRoQowGBvYyYZxWHVSKxMptwGTEEAXIfZLQdMZo1RgOCBu2IB68RbAXRIV1GjKaI0YAYDQjC4xHxOfkkjUEMxXKBgYh1XKMpYjQgRgOCtHkNYtZTDhWAPO6Aa45jNEWMBsRoQFBn7nOolBfElAujKWI0IEYDgrZrqIgpL4jZu0EMINWu0TVUo1ljNCAYBu1abGL6/6SWR6MpYjQgRgNiQAAAtpB4fCklxAQAAAAASUVORK5CYII="
SPRITE_DATA["coin_a__light"] := "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAIAAABvFaqvAAAAY0lEQVR42mP8+vU7AwxcWWvAQArQCb4AZzMxUAkMPoMYTy5Sh3PMjJURMjJpCPaTWVg1nzp7dySEEQsKD0e4bNx6Cc7299YbIl6jURjhSC9D02s0CiMcAFfaGSFhxDhaZhMEADg9Gc7z5/yPAAAAAElFTkSuQmCC"
SPRITE_DATA["coin_b__light"] := "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAIAAABvFaqvAAAAVklEQVR42mP8+vU7AzZwZa0BVnGd4AtYxZkYqAQGn0GMyGGEHC5mxspYNZw6exdreA3jMGIhRtHGrZfgbEkJ7pGWjkYNolI68vfWw5rXRmJ5NFpmYwUACD0ahRjtMVoAAAAASUVORK5CYII="
SPRITE_DATA["bill_b__light"] := "iVBORw0KGgoAAAANSUhEUgAAACAAAAAQCAIAAAD4YuoOAAAAWElEQVR42mP8+vU7AwxknSpmoAaYZtYLZzMx0BgMfQsY4/dnYZU4f+YtnP3hwUusagQUxOFsQxPhYRpENLeABVe4I4fpfhxxgKwGl97ROCCcD0bLogG3AADuFxxq4Z4uKAAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_0__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABPUlEQVR42u2bMQ6CMBSGwXgCL6DHIAxOkrC4mOjIzJE6u5q4uJCwOTGauHgKN+Lqhl0aCm2hyPemDhT6hf/Pax+PsK4/gY1Ikn3vuWV5s7KGRfBHAYyvEXb1jIk3XHsJmQHji2dUPimKa+tcIc7NOM+z1uvT9NDbP8gMmAFiaeITHT+cHrLWs1ZfyfeX/SOvR+UfZAbM0HnGJJ+o4p0fm/FKXHrfRyf/IDNgxswzXfOJi9DJP8gMmKE9o3Omd+2TKNo246q6d3quvH5kBsyYeca1N+SQfcKbAWaqnrG1H1tvnj9viJeVfRoyA2bMGkAc76yf+10H5xlggAEGmOnszeRaraoe4EPdTPVcas3A/Nv3Gdf7MTwDjC+9M7b6AEzySdc+GmQGDP1m9JsBQ19zQF8zMDPzDP/PILOZw3wBGsKOaUiRcB4AAAAASUVORK5CYII="
SPRITE_DATA["clock_1__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABKElEQVR42u2bMQ6CQBBFF+MJvIAeg1BYSUJMbExsrTnS1rYmNjYkdFaUJjZewcaO2NoBzQYWBljlTbXJsmF/8l9mMgxenn+URIThrvXZNL2K3GGm/igQ42p4tsx0YaNvlrAZYlxhxsRJklxqz2p9KtZxfKx9Por2rfnBZogZk5kmnNjyYMuVLT/YDDFDM9Mln9jGOz4U64U+i+QfbIaYAWJu2ugjn3TJP9X7mPjBZogZIs8EwWb03OL762KdZbfWOQebIWbMPNMHJ9v7q9yw5ASbIcZ1ZqTqseXqUbKhnyJ1GjZDzFRqM6mgNkMMYhCDmN+pzaq9WlOv2YW+mem99JoRM5XvM1L1GMwghjkA5gAQw7wZ82Yww1yzYq4Zm8GM4v8ZbIaYBvEFH9OTanrSA74AAAAASUVORK5CYII="
SPRITE_DATA["clock_2__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABIklEQVR42u2bMQ6CMBSGwbi6OHgGEy9AGJwkYXExcXXmKB6hs6uJMXEhYXPiNGzE1Y10oIHSFqp8b2qAhv7h//Ka10dY15/ARiTJcfDconhZWcMi+KNAjK8R6jJjwoZrlrAZYnxhRsVJnj865wpxa8ZZdul8Pk1Pg/nBZoiZkpk+nOjyoMuVLj/YDDFjM2OST1xHH36wGWJGiKXqhot8YpJ/5PWo+MFmiBkjz8TxYfLcUmXn1utrcdfKOdgMMVPmGdcRRfvW62X55ssg5ieZsbUfW123zXj33AxmQ14PNkPM3PdmtuoB2AwxiEEMYvzbm8m1WlWt2Ye6meq91JoRw/kM5zOIoQ+APgCYod+MfjNsBjMBfc3YDDFOmOH/GWw2czFfwUOKqn0FPZgAAAAASUVORK5CYII="
SPRITE_DATA["clock_3__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABIUlEQVR42u2bsQ6CMBRFwbi66i+YuDASBidJWFhMXJ35FD+B2dHBmJgYEjYmvsaNuLo1DG2gQKHieVNT2tAb7slr2odbVR9niAjDuPPcPH8OsoaFM6NAjK3h6jLThw3TLGEzxNjCjIqTLLs3zk3Tq2gnyblxfBQdO/ODzRAzJTNtONHlQZcrXX6wGWLGZqZPPjEdbfjBZogZIZaqBybySZ/8U1+Pih9shpgx8kwQHKzNLbo5B5shZso8Yzp8fy/tL8uCL4OYn2RmqP3Y6rIV7d1jLdovbyMd/05O0v6bF2MzxLA3Y28GM4hBDGJmvzern9WqzpptODdTvZezZsRwP8P9DGKoA6AOAGaoN6PeDJvBjENdMzZDjBFm+H8Gm/25mC9IW4dVULiv5AAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_4__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABKklEQVR42u2bMQ6CMBSGi3F1cfAMJl6AMDhJwuJi4urMUTwCs6uJMXEhYXPiNG7E1a3pYAMtLVT53tRACf3D/+W9tI+oad7CRaTp3vrZqno4WcNM/FEgJtSITJnpw4ZvlrAZYkJhRsdJWd5any2Kixzn+al1fpYdrPnBZogZk5kunJjyYMqVKT/YDDFDM9Mnn/iOLvxgM8QMEHPdDR/5pE/+Udej4webIWaIPJMku2Bzi2nOwWaIGTPP+I443n69XtdPvgxifpIZV/XY4ryW4819Zc2Guh5shpgp1mav/CjHy+JKbYYYarOWUDlR+dHNwWaICYUZda9Wt9fse99Mx0aX97LXjBjOZzifQQx9APQBwAz9ZvSbYTOYEfQ1YzPEeGGG/2ew2cTFfAAGxZBWDCc15QAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_5__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABMElEQVR42u2bvQrCMBRGU3F1cfAZBF+gdHCy0MVFcHXuo/gInV0FEVwK3Zz6NN2Kq1vJYGjSJmks506hPzQf/Q73cnsbte1H2Ig0PQ6+t6peVvawEDMKxIQakSkzY9hwzRI2Q0wozKg4KctH771FcevWeX7pvT7LToP5wWaImZIZHU5MeTDlypQfbIYY38yMySeuQ4cfbIYYD7FUnXCRT8bkH3k/Kn6wGWJ85JkkOQSbW0xzDjZDzJR5xnXE8f7n8bp+82YQ85fM2KrHVtdtt949N4PZkPeDzRAz59qsyc/del3cqc1ghtqsJ2ROXPCDzRDjmxm5V6vqNduq00z50XkuvWbEhJJn5Ppnqh6azvdNbIYY5gCYA0AM82bMm8EMc82CuWZsBjOC/2ewGWI04gsEkI+InXki5AAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_6__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABLUlEQVR42u2bMQ6CQBBFwdjaWHgGEy9AKKwkobExsbXmKB6B2tbEmNiQ0FlxGjpia0e2cAILLLvCm2oDbNgf/ssMw+JX1ccbIqLo2Hlunr8GWcPCm1AgxtXwdZnpw4ZplrAZYlxhRuIkyx6Nc9P0Vo+T5NJ4fRyfOvODzRBjk5k2nOjyoMuVLj/YDDFjM9Mnn5iONvxgM8SMEEvphIl80if/qOuR+MFmiBkjz4ThwdncoptzsBlibOYZ0xEE+5/Hi+LNk0HMXzIzVD22um7r8e656cyGuh5shpgp12Zlcq7H6/RObQYziEEMYmZWm6m9WqnX7ELfTLovvWbEuPI+o9Y/tnpobb5vYjPE2GRGyjkSP+wDwGbsnfHYb4bNEMO+ZmyGGKvM8P8MNpu5mC9exYcJy94fngAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_7__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABMUlEQVR42u2bsQrCMBRFU3F1cfAbBH+gdHCy0MVFcHXup/gJnV0FEVwK3Zz6Nd2Kq1vJYGjSJmks501BW8yl93Af6TNq24+wUWl6HHxvVb2s7GEhZlSICbUiU2bGsOGaJWyGmFCYUXFSlo/ee4vi1q3z/NJ7fZadBvODzRAzJTM6nJjyYMqVKT/YDDG+mRmTJ65Lhx9shhgPtVR94SJPxuSPvB8VP9gMMT5yJkkOwWaLaeZgM8RMmTOuK473Pz+v6zdPBjF/yYytfmx13Xbr3XMzmA15P9gMMXPuzZr83K3XxZ3eDGbozTxxgs0QEwoz8lmt6qxZp0+TOREOzs1Uv8tZM2JCyRm5/zHt02xli877TWyGGOYAmANADPNmzJvBDHPNgrlmbAYzgv/PYDPEaNQXM7SM3s+f0tgAAAAASUVORK5CYII="
SPRITE_DATA["clock_8__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABKklEQVR42u2bsQrCMBCGW/EJHFx19wVKBycLXVwEHZ37SJ1dBRG6FLo5OQq+h1txdQsZDE2aJq31u+mgCeSn/8cd6TWs63fQRSTJtvXeqio6OcMkGFEgZqgRmjJjw4ZrlrAZYobCjIqTsrw07s3zk8iz7Ni4Pk13rfnBZojpkxkdTkx5MOXKlB9shhjfzNjUE9ehww82Q4yHmKoeuKgnNvVHPo+KH2yGGB91Jo43g60tpjUHmyGmzzrjM6JoLfL7/cabQcxPMmPTj72yvcgXy6fIV9f51/U6nMjnwWaIGUNvJnMyy8/0ZtiM3qxnTrAZYobCjHxXq7prlvuiw6PwxolOf8hdM2L4PsP3GcQwB8AcAMwwb8a8GTaDmYC5ZmyGGCfM8P8MNvtzMR8u/ZGsRDEs1QAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_9__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABG0lEQVR42u2bMQ6CMBSGi/EMrrp7AcLgJAmLi4OjM0di9gDGxIWEzYnRxLMQV7emgw20paXi96YmtKF/+L+85vWRdN1bjBF5frBe2zT3UfawEDMKxMQaiSkzLmz4ZgmbISYWZnSc1PW1d21VXeS4LM+984viaM0PNkPMlMwM4cSUB1OuTPnBZogJzYxLPvEdQ/jBZogJEEvdAx/5xCX/qPvR8YPNEBMiz2TZPtrcYppzsBlipswzISNNd3Lctg++DGJ+khn1XHR62t+frDcvOd7eVl/nDOFE3Q82QwxnM85miEEMYhAz17OZWqvV1ZpjqJvp3kutGTHcz3A/gxj6AOgDgBn6zeg3w2YwI+hrxmaI8cIM/89gsz8X8wEv6oiqIbu7lwAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_10__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABI0lEQVR42u2bsQ6CMBRFwfgFDq66+wfMkrC4mLg680mdXU2MiQsJmxO7/+FGWN1IB19KgZai501ERXuSe/Ka8ozruonGqDQ99L63LB+jrGER/VABE2rFts4MccO1S8QMmFCckTwpipvxXqUu7XWen42fz7Jjb3+IGTBTOtPFE1sfbL2y9YeYAePbmSH9xHV18YeYAeOhltIbLvrJkP6jr0fyh5gB46PPJMneqre889PX11fqOnnPIWbATNlnpJLc0F3y6Q8xAyYUZ2z3Y7onuj+b7au93t3Xxu+pqqdxPcQMmDntzUIo9mbAAAMMMPPZm+lntdJZcwjnZtLvctYMDM9neD4DDHMAzAHgDPNmzJsRM5yJmGsmZsA4cYb/zxCzP4f5AKgej1TlbSMLAAAAAElFTkSuQmCC"
SPRITE_DATA["clock_11__light"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABJklEQVR42u2bMQrCMBSGU/EEXkB3LyAdnCx0cRFcnXukzq6Ci0uhm1N37+FWurqFLCFJm8S0fG8KNKH54f94L+lr1veD8BFFcR69tm1fXvawEgsKxKQamSszU9gIzRI2Q0wqzOg4aZqncW1d3+W4qm7G+WV5Gc0PNkPMP5mx4cSVB1euXPnBZoiJzYxrPvlWVzne1I+gG7XhB5shJkKsdQ9s8onKSQh+1Peq+9Hxg80QEyPP5Plp9FlFF6HzD8wgJsU8MyVC5x9shpgUmfF1vt/uPnK8PxyN87vubdwPNkPM0mqz0EFthhjEIAYx86nN1Lta3V2zrzpNePpuI7hrRsxMv8+kUI/BDGLoA6APADH0m9FvBjP0NQv6mrEZzAj+n8FmiLGIH9mJk1k5SfUsAAAAAElFTkSuQmCC"
SPRITE_DATA["forklift2_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAADuklEQVR42u2dXUgUURTHx+pFS0TCCIuQ1JCMEsog0PDFgsggSoqCXmIrojSkwJBoIQpJMnxYERd7MwSFvkAqQUyLRNOsMCTTlkgTrbRs9aGi3u5MdIf52N2ZkX6/p7Pj2Zmz8+ecw71ndo0Lh+eV/5VAoEHYAwP9wg4GA56NeZECCwoEQzBAMEAwBAMEg39ZYvUNPl+pZz9MMFhDhgGCAYLRw3QJhUa5a2QYIBiCwYLsYVra2u65/gEKC4vIMEAwQDB6WMx52xgv7I1ZqYb+L4fGhZ1xeB61yDAEAwQD13qYmb6l5z/nYJyfp2c9JdLy5EQyjJIICAYu9DDt2isihuIdW5PVr1whPd7VotrvJn7L+9/zO8JuP50h9XnU+UTY30qOG16rtWieDKMkAoKBCz1M22++dtUZ+m85eEnYw2NjrtyU8sXfhV35a5nU53VpWNjra5ZKfbI3pwl7sC9k+1pkGCUREAzc30scfTMi7LXr0qU+z5oueOoG3Vij7mdmVo9LfX5eXaW+KKyV+uzds0PYZ85etH0tMoySCAgG7vSw1vvt6guNfarEJ+yHTbeEXZx/wpWb8mVMnb519wy47kOGURIBwSD6PSw3d5uhT2/vU2FXNPcpRvuKxYEHlmKYmfkkjUd7XavktaQoTs268vcrzMMoiYBg4NF1WMJl+Z5hgt4bOqukh+cqRgyvlZOzNSoxOznrYh5GSQQEA/s9rLde/tzgoSp1NnPznDqbuVKs+pwM5jgWqF4vVJQVmt/t7Yn6dZ2cdTEPoyQCgoH9dZhe39JjsNnE971W+6MT6Yd6+fHb8jgTQvtMnHSXwjwMKImAYAu3h5npW3o+s+/bDC+Q2DgQlUBn86d0/pIt9zcRm14P+zgxqTg16zLzPbPJ2p1kGCUREAwkPcxq3/Ia3dcGo35OJ2ddZmZvZBglERAM7O8lao/rMdQwZXH9ZI2soym2Y4gEJ2ddZmZvZBglERAMBHGpqfb7Vqx7iZm+FUkMda+uK7L/41xaVqawlwiURAQD76/DhofVZ9b1nlH0+ysNT+T3lwu7f+hH1AN1MobO6gPyhq+xk47I53C7tS/uKsY+ygbDeGp9FWQYJREQDAz2EnOPaX5Lt0r+LHtHx2NhFxTkSX3+Ok8kxDiGnkCDpXBehKaFvSkt2RV/MoySCAgG9r/jrNcznCTWMSQVnJce327xPLHwJ8MoiYBgIIgLh+XrlczMdNsn1e5PRoIXYiDDAMEQDBZeD7PaS2LdM7wQAxkGCIZg4Cn+APmjdVnnApvpAAAAAElFTkSuQmCC"
SPRITE_DATA["forklift2_l__light"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAAD0klEQVR42u2cTUgUYRjHx/JilBqVREYYJVhCrZVFpSaBXuwDIUOSLspKYOhJ2ZDAiyFJB7eSUuoShlEgGARphKlEmIUFlvjFIukhKQkzDxV0e2cO79vM7M7O7urvd3p255mZd+bP8/yZ993ZuKWlZS1a8XqrROzxHBBxVVWFtlpZowGCAYIBgiEYIBggWIwTvxou0uutidqxtbe3UGG0REAwwMOUBALTVBggGCAYHhbz9PY+jfgYCgpOU2G0REAwwMMcY7IjQcT7MraZ5n8cmxPx7rJlKgwQDMEgwh72bWFx1d4IK76lyv9FhQGCIRhE3MMuDqaIOPecfIdE/10Rn8g7Ls05eXNSxJuyzkpzdm6NMz2XppW79uwVEmMJrj2TUWG0REAwsDeX6Fv7U8StWoc0J/NgmtEdpDmfapZEXPTI/FyVWnVYL17lN+mpqSIe7rxqepyk3EtUGCAYgkEUedj9HfpcmW9WnlN8plDE47Pj0pw/13U/0GrGgz6Xm1jxrenxKRFn5VJhgGAIBpH2sAc5X/UPQ3r4fVZf8Sk9XyyNjTmfG4/pOzeOSHOsnCtS9HR2ibiwVL/GW/52aX5WBRUGCIZgEAvrYQNPNNfWzHJCuLDs7KNB71ty+7mIfwzcEfHlaq9mNn9o5bzJyZupMFoiIBhEYD1sQFvv2ppZZVnwF+bxHBbxyMiQaf66xl3y71U79DcrNqRQYYBgCAYxsB7m5pqZXVS+pfIqN7lW8kLEb9v03zReaNbv58PaOSqMlggIBv8nzvi/9dH2fpivzif93/raomem+2aWyD1g9LHiPbDtlc4M+kubacqrHvPxq/yMCqMlAoKB/DlsT/1rzYn3upxaM1OxONNrISvT1r4bOkYcuaGLufO28lVeZYyNOVQYLREQDOyth9l9r8u5NbPgeXNjNCYEUHmVys+oMFoiIBiYe5hT73U5tWYWChkVW0xzxu7Nh/VGWxmDFT+jwmiJgGBg7mHxdbrh7G0xziXqcfmM3lub/sqfvVQ5iZo+l9jV3SPi0XcB1zxDle+Un9kdg8q3mEukJQKCgdyqWr2HxIcG45ahes10nalbnnHK+KFbdWq/iPqH/YqcI9Jv34/9tnWRDQ1NFnJ8QR8/HGMwMjExRYXREgHBwMZz2IfAgoj3p200PVC4841kV1r4X91m+W/o+/oGRZyfnxP88a0QhjFQYbREQDDQPSwp/4p0Q57NA4Ulv++l4xes8gw3CWUMVBgtERAMNOn7YSuJ9PTg32U2zt1F2xioMFoiIBisfA+z6yVO+Va4x0CF0RIBwUDwD972NXr8rUGPAAAAAElFTkSuQmCC"
SPRITE_DATA["forklift_empty_r"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAACvklEQVR42u2cT0gUURzHZ6O9qBEIXTRYKRFhIfYQQVggHT14jjp0iAiciL0EwhIuSCAsQZcOFR46bAgeFEGJghJpUUJkERaWWGUI9WIHwT+H9uLt7ZPeY97s7qxv2s/n9GPnOfNbP/z48oadiSUS/U674rppUReLG6IuFFas7fmCA5ECYQgDhAHCEAYIg3+5GPQPhobuWftlCoVvTBggDBBGhmnxvG3+a0wYIAxhEMkMk9nd9c79C/T29jFhgDBAGBkWOguZiqhvDPb4rt8s74l69FU/tpgwhAHC4NwyzCS3GlnPhAHCAGFkWFh7r81yI+dx2JMxYQgDhEFLM0zOm9V3ru/6m/cnRR2/3I0hJgxhgDCw4l7i9q8tUV8buK5csz7zUtS3n77FEBOGMEAYWJFhS5+l57ek+tnzJ6L+MjOHFSYMYYAwCD3DOju7fNccHx+JOl/66/jdV5z4vheoh4ODP8p+5OsyYYAwQBgZVg/ewxP1gZWcZr16eV++w/daqdQt539/ZwcThjBAGNQy7GO6ojzwIFf7XfunF/LeqLZ+7EOqZY3qsjA53yW9t/cnEwYIA4S16T5Mn1tqSrMGz29dzTan05336s/n1X16SwO+p8wtMmGAMEBYlDPMJLd0aw5/f/W9wKV8sSmNHt7d1xxJqtcb9OY4I0wYIAwQFuEMC5pbtrH2usSEAcIAYdxL1OaW/LmO8vR+wP1TMAYfX6m7ByYMEAYIa697iSa5pcuYZmWJSW6F3QMTBghDGNibYfG4/2/Ws9kpgzXjot4oV5veqA09MGGAMISBvfcSH72R36Wr/i378vIPUQ8P31GuOXueRgi3B9dlwgBhgLB2esZZlxmtJOweMpksEwYIQxjYTyyRUO9XqtWTuk9qcn/SBBt6YMIAYQiD6O3D5AwwyZIwMsOGHpgwQBjCwFpOAbo3sElbOK9eAAAAAElFTkSuQmCC"
SPRITE_DATA["forklift_empty_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAACuklEQVR42u2cMUgbURjHz+JioGM7iFOtIhRKBiMUKri4FDpJoNhRIiKikyBI4aC0FEKHDgfFI2NEkNKCIK2BIiooRiUIQjBVQqld7GCR6NCl27srfY+7S3LxHff7TZ+Xl7sv/vj4c49L2mq1ayOuWFZO1KXSgaht29K251sGRAqEIQwQBghDGCAM/qc96BsymRltP4xtv2PCAGGAMDJMSbV6yn+NCQOEIQwimWFuCoWVG/8Aw8NPmTBAGCCMDAudb/kOUT/s6/Rcf1j+Ker7z6+xxYQhDBAGN5ZhfnJLtf4KV0wYwgBh0OIMc997NUS5g3syJgxhgDBoaYa58+b35nvP9f3PXoq6cnaGISYMYYAw0GIv8fT4RNT3erula/aWXmCFCUMYIAy0y7DVz1+dP1z11HRG1GtLH0WdHpzAEBOGMEAYhJJhqdQjzzXF4rao55f3Da99xbT1JVAPFxe/pP24r8uEAcIAYWRYPSReyfcME6o3bGSlh6/mTzyvlUwOMGGAMEBYjDKsuCB/bnA06zzXvjjrfE/rddpZM2knW9aoKgsN467h/G7vLhMGCAOExfQ+TJVbKo6WfXzfq8tsTqc/FuTHP8n7TFRHfJz0CRMGCAOERTjD/OSWas3l94LnBW7nS01p9HLwXPHKA/l6H72RYYAwQFi0MyxobunGztsjJgwQBghjL1GZW+7jKsq584D3T8HoG7tTdw9MGCAMEBavvUQ/uaXKmGZliZ/cCrsHJgwQhjDQN8MqFeeZddUziqb5xvNEpjkn6oPyn6Y3qkMPTBggDGGg715iatz1W7pZ+bPs6+tboh4aeixd8895GiHkHnatHBMGCAOExeg7zqrMaCVh95DPf2DCAGEIA/1pq9Xk9ys9Pd11n9S9P9kIOvTAhAHCEAbRy7CgWRJ2ZujQAxMGCEMYaMVfzK64g85WofIAAAAASUVORK5CYII="
SPRITE_DATA["forklift_empty_l"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAACl0lEQVR42u2cMWgTYRiGr2IXU8cuRjiHUAqBcjgIcirBwVHoUChm6CC2S3EThCBmUYQgBDGL4qh0a+nQoS01SgMipYRAIBQNh5AsEYkILlnc/txwv/df7i65uzzP9HH9cv3Cy/u93M+1M7qe0aKKad4StWFcFXWlUtamlXMaIBggGCAYggGCAYLFnPPT8CVN83ZkZ6vVjnAYKxEQDMgwKZbVxmGAYIBgZFjs6XSsic+QTl/BYaxEQDAgwwJjt/BN1EuLl1z7G62uqO8+y+AwQDAEAzJsYqjklp9+HMZKBAQDMiysZ69Gy899tLE9k+EwViIgGJBh/8ubwe9foj7ZeuJ6n+sbFRwGCIZgQIZFApXcap99x2GAYAgGZFjk2N/aFvWd1WVRv371FocBgiEYkGGhk0rNibrf/+nps08/dm0ZNry++fCB5nZ+aP+9OAwQDMGADBsFw7gm6nr9q2u/lf/r/IPPJUm/c3t2hwwDBEMwIMP8IcstaVaNkecrh47X75WG7+t/eNTFYaxEQDBIYIZZewuuPdkV5wzQ8obz9cvrgczWzL9x7fm0X3e8bs8tWZ7hMFYiIBjEO8P+/DhQ6Mp6+uzF9/VgZrvZ89QvyypZnuEwViIgGCT/LPHLy2Ys5lR59uI5jJUICAbT+2794v15157Wu97EZ+AskZUICAZkmGpmyPqDyjOvM8hyi7NEViIgGCQnw05bA0/9xeILhZ7HI98/jBnszM5ewGGsREAwSEiGrZVV/q+u8zv01eqxqHO5Gz7ur01kBhzGSgQEg2GGFQrFyA5XrR4Ffk9ZZowTPzPgMFYiIBgIZnQ9k8gvNhiM/rfM9rO7qM2Aw1iJgGCQ/Hc67BmgkiVB5VbYM+AwViIgGAj+ASuBomAYbZhEAAAAAElFTkSuQmCC"
SPRITE_DATA["forklift_empty_l__light"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAACkElEQVR42u2cP0jjYBjGq7hYEB1OB3ubFgThiEIPBAsuujnIIch1LJGDHneT4CK4eAjFQVE4LI6VLuLgdNZBPQdRkXIgFP9RbnBxEqkdXNy+dshnvqRpm6S/3/QS38Q3PDzvQ0K0pVgsBdyKridErWnDok4k4oFmpTUACAYIBgiGYIBggGAep60ZblLXf7p2tlRqFYexEgHBgAyTUijc4zBAMEAwMszzZLN7DZ9hfHwSh7ESAcGADHOM23S7qD8N9Jr2/8s/iLo/VsJhgGAIBmRYw1DJLVn/Cw4DBEMwIMMa+OxVFfn2uj2T4TBWIiAYkGHv5U04FBL1RWbB9Dqd0W84DBAMwYAMcwUquXV/fSfqoSgOAwRDMCDD3MF+ZlfUEzNTol5fSxn2D8VxGCAYggEZ5hyRyIjtc6c3/oj66e9vUX//oQfM3h+q/N6urg84jJUICAZkmBRN+yzqXO7MtD+41Gd8XHbCcVLygx4cBgiGYECGVYUst2RZVU9+TR+I+nyz/E3j12T5e/3tuQccxkoEBAMfZliw8MX+yTHN+PjHWUdmu4ptmvYc7ecMj1fmlizPcBgrERAMvJ1hz/+zCl2Dls7tSOecmS36aKlfllWyPMNhrERAMPD/u8TTlStPzKny7MVzGCsREAya99v6gXi3aU9+67HhM/AukZUICAZkmGpmyPqdyjOrM8hyi3eJrERAMPBPhl3mXy31Ly4uK/TM275+LWao5ObmDoexEgHBwCcZFplV+L+6SeNv6A8PT0Q9NjZq//oq1GAGHMZKBASDcoal0ztNdcOyzPDKDDiMlQgIBoKWYrHkyxsLh+3/LXPluzu3zYDDWImAYOD/DLOaJU7lVq1nwGGsREAwELwBbdyi4xir10MAAAAASUVORK5CYII="
SPRITE_DATA["yard_1"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACO0lEQVR42u3cMUsbYRgH8EuJFNpJsSBYmiWDg10dFKEgQjbHDoVMfgMXUYRDCHXxG7SzaOeCUDoVF1c7dMgkBjrVSUHs4BbfJSSnd5e7y+83XSC5u7z353kfLu+l1mg0o3HY3Y37251OnOizJyffIorhhSFAgBAgyqle9i/QbL5zFXPW7V6qQJjCECAECAECAUKAiKp/H+h07mUqB/5l7FUgECAEiIL3QGn1PaHVr5+NvgqEAIEAUbgeKOx7Tr/8fvIBWpuLRlkFAgFCgCh0D/ScvufHz8dft9bXVnP7AjOH713FvG18V4EwhSFATPRzYWHfgwoEAoQAUeUeKIu+J7z/1Pp7l+iz/7YuXMW8eTYeUxgCRAV6oEHrnQet42mNstcjA6sCgQAhQPiPxCine0KoQAgQAgTj7IHOr2/620vTr42yCgQChABRuB5o4Xil/+LPx7NCndz8/FtXSAVCgECAECAECAECASId9U87//sv9owHKhAChAAxgeuBwnU8UQZrgxKbfeMKqUAIEAgQmfRA7Xb78VW4PcD+fmzUUIEQIAQIz4WNWTf4vz5UIAQIAYIR1ZaXPxgFVCAECAFi0tR7vauhb7q/vx36nqmpV4kOnNY+szi3sijCGKpAmMIQIEqq1mg0E82LcXwQbG8nmi/T2mcW51b2vmdcY6gCYQpDgKhyDxTOi4OE8+UoPdBz9pnFuZWxByrCGKpAmMIQINwHch/IfSAwhSFAlL8Hsh7IeiDrgTCFIUBU2ANgnrq9GlMEPQAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_1__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACRElEQVR42u3cMUsbYRgH8FPcnJS6ulTBoW7SwSKUSkCnDg4dAlnqN3BpC0Jw0aXkC7SjiIOjUCi6FBdxM4OQdPED6HS4dOh2vkMPczV3ubv8ftNdSO4u7/153ofjTSbi+CEahcPDk2S72dzK9Nlu9yaiHCYNAQKEAFFNU1X/AgsL8+5iwfr9WxUIUxgChAAhQCBACBBR/Z8D3b5bGc6ZP342+ioQAgQCRKl7oKH1PYG17/uPOxnXA6ECIUAgQOTVA4V9z49v3f8+wcb2K6OsAoEAIUCUugd6Tt/z8+xXst1YXyvsC8x+XXYXi/b+VAXCFIYAMda/Cwv7HlQgECAEiDr3QHn0PeHzp/nzq0yfvdu5dheL5rfxmMIQIGrQA6Wtd05bx7MxyFGPDKwKBAKEAOE/EqOCngmhAiFACBCMsge6vI+T7dcz00ZZBQIBQoAoXQ+0dPwm2bn5cFGqi2s0Nv/5eqfTcedUIAQIATIECBAChAAhQJDNVPPLn2Rn13igAiFACBBjuB4oXMcT5bA2KLMXc+6QCoQAgQCRSw/UarUe98LtFHt7baOGCoQAIUD4XdiI9YP/60MFQoAQIBjQxOrqW6OACoQAIUCMXQ8Uxw9Pvmlx8eWT7+n1fmc68bCOmce1VUUZxlAFwhSGAFG3HihtXmy3D4LtT5nmy2EdM49rq3rfM6oxVIEwhSFA1LkHCufFNOF8OUgP9Jxj5nFtVeyByjCGKhCmMAQIz4E8B/IcCExhCBDWA0XWA1kPBKYwBIjy+gvl1c1jC2OejgAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_2"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACLklEQVR42u3cvUrDUBgG4FQqiJuDOCh26egoKoIgiouDsz/Q6xAFCQXByQvwBgTdHFxEFxcVL8FJdBAHNxHq4BayFBtN2pP2eaYUmp+evHznI5y0UqvVo17Y34+T7cPDONO+Z2fnEWEYMgQIEAJEOVXL/gPq9Wl3scuenp5VIExhCBAChACBACFARP3/HOj+/iGXE19cXBp9FQgBAgEi6B4or74nbWNjPfrreiBUIAQIBIiieqB033P6PvbnE2yNfxhlFQgECAEi6B7oP33P1fVtsr22utS1H7DSfHMXu+xkWwXCFIYAMdjvhaX7HlQgECAEiH7ugYroe9LPn+bn5zLte3Mw4S5G3o3HFIYAQdYeqN1653breLY2Zzo4rDVAKhAIEAKE/0iMuvRMCBUIAUKAoJc90N3dY7K9sDBrlFUgECAEiOB6oImv3eTD28hRUBc3OTnlDqlACBAIEAKEACFAIEDko7qz9518OD42IKhACBACxOCtB0qv44kKWBuECgQChAARSg/UaDQy7dBsxkYNFQgBQoDwXlgUzv/1oQIhQAgQdKiyuLhsFFCBECAEiEFTfX19+fVLrdbnr98ZHh7NdOK8jlnEtZVFCGOoAmEKQ4AoqUqtVs80L8bxUWp7N9N8mdcxi7i2svc9vRpDFQhTGAJEP/dA6XmxnfR82UkP9J9jFnFtZeyBQhhDFQhTGAKE50CeA3kOBKYwBIjy90DWA1kPZD0QpjAEiD72AyNNxXvSQ78QAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_2__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACJ0lEQVR42u3cIU8CYRgH8NMZNBgMjmZRm9Hg3NycjqDBYlHZ+BzM4BiJBN3uTH4Cp8ViMBrc1GJzBoNjGAy22wUZnHDwHvx+6WDccbz33/M+u73HVKvVjkbh4uIq3i6VDlPt+/j4FBGGaUOAACFA5NNM3n/AysqSqzhkLy9vKhCmMAQIAUKAQIAQIKLxvw/09dU2aqhACBACxET0QFn0PQcH+0ZfBUKAQIAIrgdK9j2XHwv//oLjxU+jrAKBACFABN0D9dP3XN/cxdvF3a2h/YCd2rurOGTnJyoQpjAEiMl+LizZ96ACgQAhQIxzD5RF35O8/zQ/P5dq39uzgqsYeTYeUxgCBGl7oE7rnTut4zk+WuvhsNYAqUAgQAgQ/iMxGtI9IVQgBAgBglH2QPf3D/H2xsa6UVaBQIAQIILrgQrflfjF+2w9qJMrFvf+fL/ZbLpyKhAChAAZAgQIAUKAECBIZ6Z0+hO/aDQMCCoQAoQAMXnrgZLreKIM1gahAoEAIUCE0gOVy+VUO9RqVaOGCoQAIUB4LiwK5//6UIEQIAQIejS1ubltFFCBECAEiInrgVqtdtcPra4ud/3M8/Nrqi8e1DGzOLe8CGEMVSBMYQgQ49YDdZoXq9V6YruSar4c1DGzOLe89z2jGkMVCFMYAsQ490DJebGT5HzZSw/UzzGzOLc89kAhjKEKhCkMAcJ9IPeB3AcCUxgChPVAkfVA1gOBKQwBIly/PsLTtqe/uX4AAAAASUVORK5CYII="
SPRITE_DATA["yard_3"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACWklEQVR42u3dMUgbURgH8JcSl3ZxqJOlWdLBTXQTBKF0Ld0LoUO3DtWhILocgiA4qIObQ2ddpGvpUEqXQkuW0qFOoruTix3ckhuSmkvuJXfn7zddQu5yXv587+Plxas1Gs0wCZubSWd7ezvJ5ZjHxyeB8XrgEiBACBDlVK/qH9ZsPvXpRnJ2dq4CYQhDgBAgBAgECAEiVH8eaPrVp5ze+tfQe757/6Hn81+//wjmgVQgBAgBgrx6oPz6nq7D3wtD79tu/+z5/Pz8ok9UBUKAECAYqQdK9z1v3s4N/QYfj/7kftJ6HRUIAQIBIs8eaJS+5/OXb53tF8+Xo560eSAVCAECAWKSvwtL9z3jpNdRgRAgECDG3QPF6HvS809Xpy+DeSAVCAECASJ2D9RvvXP/dTyPwyTWAOl1VCAECASIKv+PxEHmhMwDqUAIEAgQReyBrv52vy+bfrZsHkgFAgFCgChcD9Re2+/2FnurhTq52dknPZ8/PNgN7hemAiFACBAIEAKEACFAkEn99ca/7qOZUMn7eqICIUAIEPxvPVB6HU+IsDYoq0fBfePdNx5DGAgQcXqgVqvVedAaYIetrcRVQwVCgBAg/C4s+C5MBQIBQoAondrS0oqrgAqEACFA3Df1y8uLO190c3N952umph5meuO8jhnj3MqiCNdQBcIQhgBRUrVGo5lpXEySndT2eqbxMq9jxji3svc9k7qGKhCGMASIKvdA6XGxn/R4OUgPNMoxY5xbGXugIlxDFQhDGAKEeSDzQOaBwBCGAFH+Hsh6IOuBrAfCEIYAUWG3XRbSF9ULa6gAAAAASUVORK5CYII="
SPRITE_DATA["yard_3__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACUklEQVR42u3dsUsbURwH8Gdxc3Goq1A0g3QR3QJCQTJ07hgIHbq51E2cgkNx08VBcBDB0dkhdCq4CRmUFqII/QtcgouDW3IFozlzL7m7fj7TJSR35+XL7/14efGmut2HMAmnp2e97Xr9Syb7vLr6Exivdy4BAoQAUUzTZf3DFhfnfbqR3Nz8VYEwhCFACBACBAKEABHKPw9U3b7L5MAbH9/+3oPDk2AeSAVCgBAgiN0DZdX3/NPHXK/0tusp39tuXz77/PLyqk9UBUKAECAYqQdK9j1fvy29+QDHR78zP2m9jgqEAIEAkWUPNErf0/r5q7ddW1+LetLmgVQgBAgEiEn+LizZ94yTXkcFQoBAgBh3DxSj70nOP138+BDMA6lACBAIELF7oEHrnQev43kfJrEGSK+jAiFAIECU+X8kDjMnZB5IBUKAQIDIYw903+l/XzZbWTMPpAKBACFA5K4Ham/u93uLve+5Orla7fOzz7da58H9wlQgBAgBAgFCgBAgBAhSma5vP/YfzYVS3tcTFQgBQoDgpfVAyXU8IcLaoLRmgvvGu288hjAQIOL0QI1Go/egMcQbdnaarhoqEAKEAOF3YcF3YSoQCBACROFMVaufXAVUIAQIAeK/64G63YdXX1SpLLz6mk7nNtWBs9pnjHMrijxcQxUIQxgCRNl6oEHjYrO5m9jeSjVeZrXPGOdW9L5nUtdQBcIQhgBR5h4oOS4Okhwvh+mBRtlnjHMrYg+Uh2uoAmEIQ4AwD2QeyDwQGMIQIKwHCtYDWQ8EhjAEiPx6AtRo4ZrhALT0AAAAAElFTkSuQmCC"
SPRITE_DATA["yard_4"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACUElEQVR42u3dT0obURwH8JcSNz1AcKEGSg4guBMEQcQDuKxkWShddFUouhkEwRu4z9I/BxBxIaWbguABpEhV8ARd1KLuhrdIamPmJTPj57OaBJ1MJl9+78fLm0yj3e6ESdjayvLtnZ2skH3u7x8ExuuNU4AAIUBUU7Oub6zTmfPpJnJ5+UsFwhCGACFACBAIEAJEqP880Ozsu4kf9KfPX/o+f/b9RzAPpAIhQAgQFNUDpeh7er3ei//34uK87/Pz8ws+URUIAUKAYKQeKO571veOX/wCRx/XCj9ovY4KhACBAFFkDzRK33Ny+i3fXl1ZSnrQ5oFUIAQIBIhJXhcW9z3jpNdRgRAgECDG3QOl6Hvi+afr65/BPJAKhACBAJG6Bxq03nmUdTxHh8E8kAoEAoQA4TcSQ7FzQuaBVCAECASIMvZAd3c3+fb09EwwD6QCgQAhQJRM4/HqQ/5gaeOqVD3Qw8Ofvs/f3t6E5+4X5jcSg3tlYAhDgECAECAECAGCWPP95t/az1WgAiFACBD8az1Q/B1WSLA2aFitViu4b7zvwjCEgQCRogfqdrv5g3h7kO3tzFlDBUKAECBcFxZ8F6YCgQAhQFROY3Fx2VlABUKAECBem+ag68xj9/e/n/2bqam3Q71wUftMcWxVUYZzqAJhCEOAqKhGu90ZalzMst1o++tQ42VR+0xxbFXveyZ1DlUgDGEIEHXugeJxcZB4vPyfHmiUfaY4tir2QGU4hyoQhjAECPNA5oHMA4EhDAGi+j2Q9UDWA1kPhCEMAaLGngCvmti9KVyR/AAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_4__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACQ0lEQVR42u3dsUojQRgH8PHIMwSLQwS1F64TBOEIwcrCMpLeN5CrgpUvIGIbLt2lsJIQrKwFCwtBBRELXyDYWNiFKYyaZCfZ3fv9qjXEzTr5883HZOIuDAavYR46ne7wuNHYzeScNze3gdn6YQgQIASIYqqU9Q9bXV3y7iZyf/+kAmEKQ4AQIAQIBAgBIpR/Hahe38nkhZvN5sS/e3zaDtaBVCAECAGC1D1QVn1PrN1uT7wf6Pr66sPH19d/eUdVIAQIAYKpeqC479k96U38At39euYXrddRgRAgECCy7IGm6Xv6F5fD49rvzaQXbR1IBUKAQICY5/fC4r5nlvQ6KhACBALErHugFH1PvP7U650F60AqEAIEAkTqHmjUfudp9vF0/wXrQCoQCBAChP+RGLJdE7IOpAIhQCBA5LEHenl5Hh4vLv4M1oFUIBAgBIi89UCXf5eHP2zuPebq4mq17Q8f7/fPg/uFqUAIEAIEAoQAIUAIEIyl0vjzFsp+X09UIAQIAYLP9gPF+3hCgr1B46pWq8F94903HlMYCBApeqD43qXfuY/p4WHLqKECIUAIEL4XFnwWpgKBACFAFM7CxsaWUUAFQoAQIP67HmgweP3ySWtrK18+5+7uYawXzuqcKa6tKPIwhioQpjAEiLL1QKPmxVbrKDo+GGu+zOqcKa6t6H3PvMZQBcIUhgBR5h4onhdHiefL7/RA05wzxbUVsQfKwxiqQJjCECCsA1kHsg4EpjAECPuBgv1A9gOBKQwBIr/eATd73+R8b+i2AAAAAElFTkSuQmCC"
SPRITE_DATA["yard_5"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACd0lEQVR42u3dv2vUYBgH8DdyXaqgm+AJuaEuCjqIS0EUf0AXUTepk/4VQgdjoeAf4Cg6ObkILgeiWBzFoaAuLid4gohgly51cAtBWtp4yV3e5POZckcuF5778rwPuVybpOlCmIWVlSzfXlvLQsxGL/ul9h9cG4e2OBBAgBAgotRTgunMPbu9NvZ5SAdCgBAgzEDd1V/6km+Phyd0IBAgBIgWzkCH75+q5p3/NLcoo9tbpfbv2tyjAyFACBBdmYEqm3sKHvWeq74OhACBANG4Gag499w59+K/3+Dp+xvRFWXwbH7PfUa3hEcHQoAQINoyA00y97x6/S7fvnr5vMrqQCBACBCtvSe6OPcQpv77sib8pkwHQoAQILoyA9Ux9xSvP20++NTKeaXu85nVPKQDIUAIEJFKTj+53qgTMgNNbprzkA6EACFABH8fKHTpmhA6EAKEAGEG+tfvD9/z7SNnj3WqoF8/r1d+zPTkBR0ISxgIEBXPQBuXjuYPzrz50aiT6/eP7/j8ePytsQVt8ryiAyFACBD4Xxlt455oLGEIEJSSLC/fzR98vPIrNOm7sEOPN3d8/ubgp09OB0KAECAlIFR1Hag4u4Qa7g0qPQOFgz4hHQgBAgGiDslw+LbUC1ZXM1VDB0KAECAECAECAUKAiE+yuHhRFdCBECAEiK7p7ed35tvbW3vuMzc3X+qNqzpmHecWiybUUAfCEoYAEakkTRdKrYtZ9rCwfa/UelnVMes4t9jnnlnVUAfCEoYA0eYZqLgu7qa4Xu5nBprkmHWcW4wzUBNqqANhCUOAcB3IdSDXgcAShgAR/wzkfiD3A7kfCEsYAkSL/QXEttayd+hWIQAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_5__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACdUlEQVR42u3dsWsTURwH8BfpVB3cBB0cQhYHHayDBVHUQJ0UiljI5ODmHyC6hILgHyCOOhUUEdwMFKXi4CAOLi4hg4OCm0vaxcHtPNQQr7lL3rv7fKZLudw9Xr783o/jJW2Nx3thEba2XmTHvd56SNnyaK3Q+bvtQaiLAwEECAEiSUumYD59z6T3pt4PqUAIEAKEHqi5jq0Ns+Ovg44KBAKEAFHDHujss41Sbnw7XI92Upbvt6eftNFpbN+jAiFACBBN6YHK6nvyHi49z457Yd0noQIhQCBARNED5fuem2de7vsGTz5cS25Sdu+NQpX7gVQgECAEiLh6oFn6nu3X77Lj7qVzZlYFAgFCgKjtnuh830OY+/fLYvhOmQqEACFANKUHqqLvyT9/en/jaS37larHs6h+SAVCgBAgEtU6+fhqVAPSA81unv2QCoQAIUAEvw8UmvRMCBUIAUKA0AP96cfHb9nx4dNHGzWhXz6/Lf2ax0+cV4GwhIEAUXIP9OnikezFqTffoxpct3vln3/f3n4V7YTG3K+oQAgQAgT+V0bd2BONJQwBgmI9UO/uz9+vLqcx6Ee3Vnxyf1lRgbCEIUCwz+dA+X08oYK9QUUdCgd9QioQAgQCRBVag8FOoTdsbvbNGioQAoQAIUAIEAgQAkR6WqurF8wCKhAChADRuB5oPN6belKn0556znA4KnTjsq5ZxdhSEcMcqkBYwhAg6tYDTVoX+/0HueM7hdbLsq5ZxdhS73sWNYcqEJYwBIg690D5dXGS/Hr5Pz3QLNesYmwp9kAxzKEKhCUMAcJzIM+BPAcCSxgChP1AwX4g+4HAEoYAEa9fH0bfs1V1598AAAAASUVORK5CYII="
SPRITE_DATA["yard_6"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACrklEQVR42u3bPWgTUQAH8DtJFQTBvWIC1kUQHDUiiKL4sbuIU0cVOopFjJWCOBVEcHHqIo4FbagogvixCy4uEewuCg7Wwe1yQ8/cJZfe1+83XUpzuT7+vPfn9SVst+eCIiwu9qLr5eVeQDXtMgQIEAKEACFAIEAIEAKEAIEAIUCUVyvrGz5f/5PLBz8z9mYgECAEiOKEac4D5dV7khx9vLuWgztYWB37vZ2Va2YgLGEgQAQ7vw8U7z1PL34b+wPm19u1H8RUXWfh+PB65dPY9yxbNzIDIUAIEHXoQJP0nlev30XX586ealTvuXxp2G9evEzoNyl6T5rOFP/cMvQhMxAChADRlPNASb2nCZL2ZhJ7TzB6/2Yw+Lp9T8q4V1RUHzIDIUAIEE3pQNPoPfH9p6qfDbpz80R0vXpo9FmrTudwPvtMZiAsYQgQZOpASeedk87xzKe563pzB/T+o4/DDhTkszdTtt5jBkKAECBqIPz58GBpH65se0Ib986M/d7zd98Ufn8zEJYwBAim24E+fPkRXXeP7K/ld+Yn6St5Kar3mIEQIASIGmjtu3IhevHreb9UDzc7e2Dbn29ufi9V/9jJPlSG3mMGQoAQIJr+vTD+30uq+L8tMxAChADRlA509fbf6MWTY9V46Bsn91TiOdc23tf+bzQDIUAIEHXYB4qf4wmmcDYIMxAIEAJESYT9/ttMb1ha6hk1zEAIEAKEACFAIEAIENUTdrunjQJmIAQIAaJpWmm+Z7619Xvk78zM7M30wXndcxrPVhVlGEMzEJYwBIiKCtvtuUzrYq/3IHZ9K9N6mdc9p/FsVe89RY2hGQhLGAJEnTtQfF1MEl8v03SgSe45jWerYgcqwxiagbCEIUDYB7IPZB8ILGEIENXvQM4DOQ/kPBCWMASIGvsHlMP9gO5VDxYAAAAASUVORK5CYII="
SPRITE_DATA["yard_6__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACuElEQVR42u3dvWtTURjH8RN1kEztXhSUIjg5dNCCIIjgyyhOGcUuIjqqIIQOIk52UEQQpy4WwUUbDIIgiKOToEVQ8A8QJVFB0S25Qq7Jzds99+bzne4tuS+cfnmeH08ObaXV+h7yYH39Uee4VjsdUEy2WQIQCAQCgUAggEAgEAgEAgEEAoEQLzuyXvD79r7xPHnuutVXgUAggEDIi8og+4HGlntS2H7+XSkXt3rvzdDXtlcOqEDQwgACIUx/DpTMPfdPfBr6AWc3d5d+EQfKOpcOdo9vvR76nrFlIxUIBAKBUIYMNEruaT5/2Tk+dvTwTOWeUye7+ebJ05R8M0DuGSQzJZ8bQx5SgUAgEAizsh8oLffMAmmzmdTcE/rPb6rVnb1zUsZZUV55SAUCgUAgzEoGmkTuSc6fir436NqFQ53jKz/777Vqt390TxI5JvOcSQWCFgYCAVmofL25K6oXijkDZd3jPMpsZprPUoGghYFACOZAuRPzTOj9/INsF2x0DxfOrPX9+OeNi92T+WyPWghrQQWCFgYCASHXOdCrt186x8v750IZZ0L/5JWcGCRXqUDQwkAgoHcG+vNxpXPy7WEjqgx0/PGenj9vNjdnNg/FkHtUIBAIBELwXRj+k0tGyUaxZR0VCAQCgVC2DFS7+qtzcrcYf5o43Dm3VP7fzLMlFQhaGEAgTGkOlPwOK0xgbxBUIIBAIBAiodJovMh0wepq3apBBQKBQCAQCAQCCAQCoXhUlpePWAWoQCAQCISZy0CtVv//57C4uLfvZ7a2PmR68LjuOYl3KwoxrKEKBC0MBELZMlBaX6zXbySOL2fql+O65yTerei5J681VIGghYFAKHMGSvbFNJL9cpAMNMo9J/FuRcxAMayhCgQtDASCOZA5kDkQoIWBQLAfKNgPZD8QoIWBQIiXv9ByDYIqCgTEAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_7"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACmklEQVR42u3csWoUURQG4DuSEDCVYECIsCnCIqyFlUKCIBjB1srC1tIHEIOwBAI+gKUvYGW7YARB0lhZGJStUhgQUlglIGthN46QJXudGWfuzvdVk7A7GW5+zjncvUnW662HJmxvD/Pr3d1hIE0XLAEChAAhQAgQCBAChAAhQCBACBDttRD7htGVpUp+8IeOLfRkcppfLy5eVIFAgBAgmpXNch6oqrlnmvvffya9iAcHn6JePxjcUIFAgBAgQjv3gYpzz+jV53+fbx5f79SC9vv9/Ho8HqtAIEAIEAnMQGXmnrfv/ny6de/u7c4u6CxzT+y+Ud3K7EupQGhhCBBdOQ80be4hlN43KjNXhYo+y4udh1QgtDAEiK7MQHXMPcX9pxTPBi3v7Z35/ZOtrSRmqeJ7Y89rq0BoYQgQicq+3Bq06oFSPx8dGvr8q8wM5LMwtDAEiGAfqHGp7wmFFp9DUoHQwhAgqHcG+vjjJL++eWnZKoe/91pmOX8Te0anjnuqQGhhCBDzPANde72Zf/H14X6rHm519eqZ33+wdtzI87zcty+lAiFACBD2gQgVnN2ZdgY59pxyHfdUgdDCECDmeQZ69OxX/sXzRB76zeHKf/tZxT2nJ5tV/b/spYpeU/c9VSC0MASIbuwDFc/xhBrOBkW7vOI3pAIhQCBA1CEbjd5HvWFnZ2jVUIEQIAQIAUKAQIAQINKTbWzcsQqoQAgQAkTXLBwdfTv3RZPJ6bmvif07o6ruWcezpaINa6gCoYUhQCQq6/XWo/ricPiicP00ql9Wdc86ni31uaepNVSB0MIQIOZ5Bir2xWmK/XKWGajMPet4thRnoDasoQqEFoYAYR/IPpB9INDCECDSn4GcB3IeyHkgtDAEiDn2G5B86VdhHQnqAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_7__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACh0lEQVR42u3bMWsUQRgG4Fljl0owrQjhDkFLUYgIojnQUiyEpDNW/gIthCOV/0HbFBb2B0YRxEJJKRgupLG1sFpSSeyWRbLkxr3N7tw+T7UX7jbL5OWbj7kvWZ4fhTbs7Lwrrjc3HwXSdM4SIEAIEAKEAIEAIUAIEAIEAoQA0V3nYz/w8+71+fzmrRe9WujBYLW4Pjg4VIFAgBAg2pXNMg80t76nwqWPe0kv4vHxn7hFz5ZUIBAgBIjQzXOgct8zefP9v3/B/afXerWgw+GwuJ5OpyoQCBACRAI9UJ2+5/2Hz8X16N7t3i7oLH1P7LlR0+qcS6lA2MIQIPoyD1TV9xBqnxvV6avCnL7Li+2HVCBsYQgQfemBmuh7yudPKc4GLe/unvjzfH09iV6q/NnYeW0VCFsYAkSish83r3bqgVKfjw4tff9VpwfyXRi2MAQIPVDQDyXaA5kHwhaGAEE4s3mgKt9+58X1jQvLVvmfPmOW+ZvYGZ0m7qkCYQtDgFjkHujK21vFi/3HXzr1cKPRgxN//vDyr1ae59nrPYlRgRAgBAjnQIT6sztVM8ixc8pN3FMFwhaGALHAso2NJ8WLl4dfQ5e+C9taWml9gdo6c1KBECAQIMKZnQOVe5fQwGxQtIsr/kIqEAIEAkQTssnkU9QHtrfHVg0VCAFCgBAgBAgECAEiPdna2h2rgAqEACFA9K4HyvOjU980GKye+p7Y/zOa1z2beLZUdGENVSBsYQgQi9YDVe2L4/Gr0vXzqP1yXvds4tlS73vaWkMVCFsYAsQi90DlfbFKeb+cpQeqc88mni3FHqgLa6gCYQtDgHAO5BzIORDYwhAgzAMF80DmgcAWhgDRXX8Bo3wH6rW7NusAAAAASUVORK5CYII="
SPRITE_DATA["yard_8"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACdUlEQVR42u3asWvUYBgH4ER6iw4tglOFOJyDiCiOBVEQV9G1k4iDuKggKHQwFgo66aDQwcE/QZwKUlCkU0EEOR10EewkSLsIcotb+g0973KXXJLmeaY0XJPw3Y/3ffkucZJ0oyosLaXZ8cpKGtFMBywBAoQAIUAIEAgQAkRTzFiCepp9eDI73nnUK/UzKhBaGAKEGWi4uStvCrr1R6v/H+G8Es4xo8xMg66jAqGFIUCQbwYqbu7Z9aJ31uqrQAgQCBC1m4HCuefajRNj3+DVy69WWQUCAUKAqPUMNMnc83b9Q3Z86eI5KzuG90++Z8eHZzvZ8e+dQef7w8+v7n3+/P2uCoQWhgBhBhpTOPcwuXCOmeZ5FQgtDAHCDFTN3BPuP22/vtzaL2OkfZ2CzqtAaGEIEC0Xn779pVYP1OYZ6PPqj6nd69TNRAVCC0OAiOwD1Ueb94TsA6GFgQDR7Blo+9vu72Vzx70fHXkfCAQIAaJ2M9Cnu8+yP848vVOrh5ufP7rn+avHflXyPM83/kb2gVQgBAgBwj4QkX0gXxsChADRTPHi4vXsj96Re1Gdfgs7tHmr8gWqas9JBUKAQICIprYPFM4uUQnvBuWegXw/KhACBAJEOeK1tXe5/mF5ObVqqEAIEAKEACFAIEAIEM0TLyxcsAqoQAgQAkTbzGxt/Rz6oX7/z9DPdDoHc924qGuW8WxNUYc1VIHQwhAgGipOkm6uvpimj4PjB7n6ZVHXLOPZmj73VLWGKhBaGALEfp6Bwr44SNgvR5mBJrlmGc/WxBmoDmuoAqGFIUDYB7IPZB8ItDAEiObPQN4H8j6Q94HQwhAg9rF/QOkHwUirUIwAAAAASUVORK5CYII="
SPRITE_DATA["yard_8__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAChklEQVR42u3dP2gTYRgH4O/8M6igInS3SARxUKSLAUWQDA4O4qCQxUEXHdRNOoUO4qaLLjoIUrCDCHYpiCAKuoi4qEMQ3QuiQuiggtv1wJT0kvuSu97zTNejzR1ffrzvy3cHTXq9lTAJ8/NP0uN2+2ygmjZZAgQIAUKAECAQIASIqthiCcrp6ML59PjtucdRf0cFQgtDgKihJO+zsObs10IufOXg++BZWP55KK8Yc48KhAAhQISa7AMVNfdk3f14ZHUG8j2oQAgQCBAlmYGyc8+FiweGvsDDB5+tsgoEAoQAUeoZaJS55/mL1+lx6+QxKzuE5cVt6fGeXVvT42fbf/c9//3n4PN/X+3se37q9IoKhBaGAGEGGlJ27mF02TlmnOdVILQwBAgz0GTmnuz+05ub07X9Mtazr1PU+SkVCC0MAaLekkNXP5Xqhuo8A2WfW8W2+fgvFQgtDAEi2AcqjzrvCdkHQgsDAaLaM9CP7urzst0N70cH7wOBACFAlG4G+nD9TvrD4dvXSnVzrdapvufP7F2eyP1cvv8u2AdSgdDCECDsAxHsA/naECAEiIrOQO3ZP6HwzYHInn4b341m95zuXZqJfLX941vERzMqEFoYAoR9oPD/ezwhwrtBee3w/ahACBAIEHEkS0svc/3B3FzHqqECIUAIEAKEAIEAIUBUT9JsnrAKqEAIEAJE7WagXm/w/85sNPYN/J1u90uuCxf1mTHurSrKsIYqEFoYAsRGm4HW6oudzq3M8Y1c/bKoz4xxb1Wfeya1hioQWhgCxEaegbJ9cS3ZfrmeGWiUz4xxb1WcgcqwhioQWhgChH0g+0D2gUALQ4DwPlDwPpD3gUALQ4Aor3+P3hclSILmOAAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_9"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACjElEQVR42u3bsWoUQRgH8F1JiGhlIRYRrgnXpLEQEyKCYHwI8RV8gGCaJRBIldewTyEBIwg2iVjYpLnaQEQwlUE4C7tlizuy6+3czuz9ftXmuNsbJn+++ZidyweDtawLu7tFeb2/X2Sk6ZYpQIAQIAQIAQIBQoAQIAQIBAgBIl5LTT9wdvallS8+Onqf3GSNx9fl9fLyHelRgRAgBIh05XXOA7XV90yzsfGk84k4P//W6P3r64+kRwVCgBAgsv7tA1X7nnc/7/33F7y6f5XcpAyHw/J6NBpJiQqEACFA9LwHmqXv+fDxc3n98sWzpCelTt/TdN8otK72pVQgBAgBYlHOA03rexZZdd9olr4qa+lZ3jz7IRUIAUKAWJQeKETfU91/6ups0N2Tk4mv/97eTqKXqn52nue1VSAECAEiUfnl5a+oBhTD+eiso+dfs/RAnoVhCUOAIJvbs7AQYtgTyiI+h6QCYQkDASLeHuj09Gt5vbn5uDeTVd1rqXP+pukZnRD3VIGwhCFAMLkHevBnp/zjx+2DqAa3uvpw4usXF9/951QgBAgBMgX06llYluBvwaadQW56TjnEPVUgLGEIEEzugV6//Vv+cXiYxqDfPF2JYBQrLb0n9D1VICxhCBDctA9UPceTBTgbhAoEAoQAEYn8+PhTow/s7RVmDRUIAUKAECAECAQIASI9+dbWc7OACoQAIUAsmqU6vzMfj69vfE/T3yi1dc8QY0tFDHOoAmEJQ4BIVD4YrDVaF4vioHK902i9bOueIcaWet/T1RyqQFjCECD63ANV18VpqutlnR5olnuGGFuKPVAMc6gCYQlDgLAPZB/IPhBYwhAg0u+BnAdyHsh5ICxhCBA99g8oUeqKUc6XUQAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_9__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACfklEQVR42u3bsWoUURQG4DtqoUgKC7EVwu4TWISAIJgtLF0rk86nSLmkSiF5i2BlbWAjCDYpfIIN9pGAFmFZG0m6YYoZsuPuZO6d+b5qsmQnw83PuYe7Z7P5fBHacHz8Ob/e23sXSNM9S4AAIUAIEAIEAoQAIUAIEAgQAkS8HtR9w9XVoreLNRhs5tfn5z+lRwVCgBAg0pUtMw/UdN+zsfGo9YW4vv5Xb+Gy+9KjAiFACBChe+dAxb7n0+WT//4D75/+SW5RhsNhfj2bzaREBUKAECA63gOt0vdMv37Pr0evXya9KMv0PXXPjZrW1rmUCoQAIUD0ZR6oqu/ps+K50Sp9VVjTZ3l32Q+pQAgQAkRfeqAm+p7i+VNbs0GPT09LX5/v7CTRSxXfe5fz2ioQAoQAkajs4uJ3VA8Uw3x0aOnzr1V6IJ+FYQtDgCDtHijmfii2GSA9ELYwBAhCK/NAVc7OfuTXW1svutMwFvqMZeZv6s7oNHFPFQhbGAIE5T3Qs7/7+Q+/Hh5G9XCj0ZvS16fTL/5zKhAChABZAqI7Bwo9+y5Y1Qxy3TnlJu6pAmELQ4CgVLa7+yH/4ejoY4jps7DxeFz6+tvnl/5zKhAChABZAsK6zoGKvUtoYDYIFQgECAEiEtnJybdabzg4mFg1VCAECAFCgBAgECAEiPRk29uvrAIqEAKEANG7Hmg+X9z6S4PB5q2/U/c7Suu6ZxPPlooY1lAFwhaGANG1HqhqX5xMDgvX+7X2y3Xds4lnS73vaWsNVSBsYQgQXe6BivtileJ+uUwPtMo9m3i2FHugGNZQBcIWhgDhHMg5kHMgsIUhQJgHCuaBzAOBLQwBIl43I7QJS31pTroAAAAASUVORK5CYII="
SPRITE_DATA["yard_10"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACIklEQVR42u3cO0vDUBgG4FTq4uhQBC8V6eofEARBxNHBUenu7CK6BEFwcXYvTl5GBxEnf4JrEfECTo4uOriFsxSNbdIkfZ4phTZNT16+83E4aa3ZbEXDcHAQJ8dHR3Gqz56fX0QUw5ghQIAQIMqpXvYf0GrNuYs563afVSBMYQgQAoQAgQAhQETVXweanV0waqhACBACxEj0QFn0PZ1Ox+irQAgQCBCF64HCvmfz9ObfX3C1s26UVSAQIASIQvdA/fQ9t3f3yfHa6nJuP2DyZNFdzNvGtQqEKQwBYqSfCwv7HlQgECAEiCr3QFn0PeH608vLY6rPfuw+uIt582w8pjAEiAr0QL32O/ezj+fq0sCqQCBACBD+IzHKaU0IFQgBQoBgmD3Q+/trcjw1NWOUVSAQIASIwvVA92fzyYvl7adCXdz0tP5JBUKAQIAQIAQIAQIBYkDqW/vfRgEVCAFCgBjp/UDhPp4og71BaTUaDXdIBUKAQIDIpAdqt9vJi/C4l8PD2KihAiFACBCeCxuybvB/fahACBACBH9UW1paMQqoQAgQAsSoqb+9/b5f5+vr89f3jI9PpPriQZ0zi2sriyKMoQqEKQwBoqRqzWYr1bwYx8fB8V6q+XJQ58zi2sre9wxrDFUgTGEIEFXugcJ5sZdwvvxLD9TPObO4tjL2QEUYQxUIUxgChHUg60DWgcAUhgBR/h7IfiD7gewHwhSGAFFhP/z0uIjyk62fAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_10__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACMUlEQVR42u3dIUsDYRgH8FP2CQzDICKo0S8gCIKMYTIYJ+tmi5iGySKL9uGaCwbDEJMfQYPgBBGDyTYsBtt4g8Od293ubr9fOmW7u73353kfjve2uX7/K5qGdrsz2K7V9mO99/HxKSIb5g0BAoQAkU+lvH+AtbVlVzFlvd6bCoQpDAFCgBAgECAEiKj494Gq1b2JHLherxt9FQgBAgEi0z3QpPqeUKvViv67HggVCAECASKpHijse/Yvuv8+QOewapRVIBAgBIhM90Dj9D23d/eD7crOVmofYOF8w1VM296NCoQpDAFipp8LC/seVCAQIASIIvdASfQ94f2nbvc61ns/jx5cxbR5Nh5TGAJEAXqgYeudx1nH07kysCoQCBAChO9IjFK6J4QKhAAhQDDNHujj432wvbi4ZJRVIBAgBIjM9UD3lyuDP7YOXjN1cpXK7q//bzabrpwKhAAhQIYAAUKAECAECOIp1U6+jQIqEAKEADHT64HCdTxRAmuD4iqXy66QCoQAgQCRSA8U/nbpKL9jenraMGqoQAgQAoTnwqasF3xfHyoQAoQAwYjmNje3jQIqEAKEADFzPVC///Xni9bXV/98zfPzS6wDT2qfSZxbXmRhDFUgTGEIEEXrgYbNi43GWbB9HGu+nNQ+kzi3vPc90xpDFQhTGAJEkXugcF4cJpwvR+mBxtlnEueWxx4oC2OoAmEKQ4BwH8h9IPeBwBSGAGE9UGQ9kPVAYApDgMiuHxJbzIrWKnvGAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_11"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACW0lEQVR42u3dMWgTURgH8BdJFxV1E6yYJZuDheJSEKTq7i4EnDs4CWIHz0JBEAdBZ/e6dC8VRFyUQh3cOkkruOniUge34w2JzSXvJXfn7zddQnJ3vfz53sfLS6/T6/XDPKyvF+X25maRZJ9bW28Ds3XKJUCAECCaqdvWP6zfv+LTzeTg4JsKhCEMAUKAECAQIASI0P55oPNPrqY58p/J37r24OHQ599//BTMA6lACBACBKl6oGR9T+RVd/K1O/v7e0OfX1pa9omqQAgQAgRT9UBx33P/+vbEB3jz+W7yk9brqEAIEAgQKXugafqend0P5fadWzeynrR5IBUIAQIBYp6/C4v7nlnS66hACBAIELPugXL0PfH806+nX4N5IBUIAQIBIncPNGq988h1POfCGGuAXgTzQCoQCBAChP+RGJLOCZkHUoEQIBAg6tgD/dz7Xm5fWL4UzAOpQCBACBB164G+rF4sH1x796NWJ7e4eHno869fPg/uF6YCIUAIEAgQAoQAIUBQSffe4+imFbdDK+/riQqEACFA8K/1QPE6npBhbVBVZ8OZ4L7x7huPIQwEiBw90GAwKB8MxnjDxkbhqqECIUAIEH4XFnwXpgKBACFANE5nZeWmq4AKhAAhQPxvukdHhye+6Pj494mvWVg4XenAqfaZ49yaog7XUAXCEIYA0VCdXq9faVwsimfR9qNK42WqfeY4t6b3PfO6hioQhjAEiDb3QPG4OEo8Xo7TA02zzxzn1sQeqA7XUAXCEIYAYR7IPJB5IDCEIUA0vweyHsh6IOuBMIQhQLTYX4Cq0HI4TGreAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_11__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACXElEQVR42u3dsWsTYRgH4LeSTRG3goOL7WyhOFgQRM3gJpSiEAi4+wdIp9CpSzcdnAShoIjg5hB0cXAohRY6FFqXDgU3l9DFodt5Q9PmmvuSu/N5pktI7q6XH+/38uVLb2YwOIlp2Nz8nG13Osul7HNvbz+YrCsuAQKEAFFPrab+YXNzt3y6iRweHqlAGMIQIAQIAQIBQoCI5s8D3fv4vJQDv4yVS7/3zdv3YR5IBUKAECBI3QOV1ffkvW59yrY7UWw90M7O9pnPLyws+kRVIAQIAYKxeqB83/Pi7pdLH+Dd1tPST1qvowIhQCBAlNkDjdP39L/9yLbbj+4nPWnzQCoQAgQCxDR/F5bveyZJr6MCIUAgQEy6B0rR9+Tnn34++xDmgVQgBAgEiNQ90LD1zkPX8VyPEdYAbYR5IBUIBAgBwv9IjFLnhMwDqUAIEAgQVeyB/mwfZ9s3Fm+GeSAVCAQIAaJqPdDuw9nswZ3vvyt1cu32kzOf7/e/hvuFqUAIEAIEAoQAIUAIEBTS6qz+/ffocTTyvp6oQAgQAgTnrQfKr+OJBGuDiroWV8N94903HkMYCBApeqBut5s96I7whrW1nquGCoQAIUD4XVj4LkwFAgFCgKidmaWlB64CKhAChADx3/VAg8HJhS+an7994WsODn4VOnBZ+0xxbnVRhWuoAmEIQ4BoWg80bFzs9dZz268KjZdl7TPFudW975nWNVSBMIQhQDS5B8qPi8Pkx8tReqBx9pni3OrYA1XhGqpAGMIQIMwDmQcyDwSGMAQI64HCeiDrgcAQhgBRXacNzuBFGuOlCAAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_12"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAClklEQVR42u3csWsTURwH8HfSWlAEF6eKcSgZLIJzRBCsoKNLF0dH/QPELqFQEGcFF3dxcTRgBUF0FqQOmRTayUUUCxoHt+OEhuZ5d9693OczXUtyOR5ffr8fL6/Ner2V0ISNjWF+vbU1DKTpiCVAgBAgBAgBAgFCgBAgBAgECAGivRZi3/Dh9q9KPvhpxxZ6MtnPrxcXj6lAIEAIEM3KZjkPVNXcM835R0eTXsSdnfdRr19dvaACgQAhQIR27gMV554n1z//8wfcetHr1IL2+/38ejweq0AgQAgQCcxAZeael6/e5NdXr1zq7ILOMvfE7hvVrcy+lAqEFoYA0ZXzQNPmHkLpfaMyc1Wo6Lu82HlIBUILQ4DoygxUx9xT3H9K8WzQ8e3tA3//Y20tiVmq+N7Y89oqEFoYAkSism8PzrTqgVI/Hx0a+v6rzAzkuzC0MASIYB+ocanvCYUWn0NSgdDCECCodwZ69/Frfj04d9Iqh7/3WmY5fxN7RqeOe6pAaGEIEPM8A51Yv5b/8P3ZqFUPt7x8+sDf3zj7pZHnefj2p8SoQAgQAoR9IEL5szvTziDHnlOu454qEFoYAsQ8z0A37/3Of3icyL8vfv7p1H/7rOKe052LSxXddami19R9TxUILQwBohv7QMVzPKGGs0GoQCBACBAtkY1Gr6PesLk5tGqoQAgQAoQAIUAgQAgQ6ckGg8tWARUIAUKA6JqFvb3dQ180mewf+prYvzOq6p51PFsq2rCGKhBaGAJEorJebyWqLw6H9wvXd6P6ZVX3rOPZUp97mlpDFQgtDAFinmegYl+cptgvZ5mBytyzjmdLcQZqwxqqQGhhCBD2gewD2QcCLQwBIv0ZyHkg54GcB0ILQ4CYY38A8gTr3E7voysAAAAASUVORK5CYII="
SPRITE_DATA["yard_12__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACgUlEQVR42u3bsWsTURwH8HfWTYT+BSqWRHByDgiCDbSjCA7tppv+A46hg4i7IIhjF0FwM2AEQXByFkxxcHYR5ehU6nYc0qN5Xq53L/f5TNeQXI7Hl9/78fJrlueHoQ37+2+K693du4E0nbMECBAChAAhQCBACBAChACBACFAdNf52A8cPb+2nG9ef9KrhR4MNorrg4PvKhAIEAJEu7JF5oGW1vdUWHv0LelFPD4+ilv0bE0FAgFCgAjdPAcq9z2vtn/89xc8eHe5Vws6HA6L6/l8rgKBACFAJNAD1el73n/4VFyPb9/s7YIu0vfEnhs1rc65lAqELQwBoi/zQFV9D6H2uVGdvios6be82H5IBcIWhgDRlx6oib6nfP6U4mzQhdnsxNfzzc0keqnyZ2PntVUgbGEIEInKfj+71KkHSn0+OrT0+1edHshvYdjCECD0QEE/lGgPZB4IWxgCBOHM5oGqfP76q7geXV+3yv/0GYvM38TO6DRxTxUIWxgCxCr3QBfvbRV//Hk97dTDjcfbJ75+58rPVp7n4csvEqMCIUAIEM6BCPVnd6pmkGPnlJu4pwqELQwBYoVlOzv3iz9e3JiFLv0WtvX2ausL1NaZkwqEAIEAEc7sHKjcu4QGZoNQgUCAECA6IptOP0Z9YG9vYtVQgRAgBAgBQoBAgBAg0pONRresAioQAoQA0bseKM8PT33TYLBx6nti/89oWfds4tlS0YU1VIGwhSFArFoPVLUvTiZPS9ePo/bLZd2ziWdLve9paw1VIGxhCBCr3AOV98Uq5f1ykR6ozj2beLYUe6AurKEKhC0MAcI5kHMg50BgC0OAMA8UzAOZBwJbGAJEd/0FTiEH+b3PAGUAAAAASUVORK5CYII="
SPRITE_DATA["yard_1_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACK0lEQVR42u3cMUsbYRgH8EtRhHZSOghK7ZDBQVcHRSiI4OZUF6GT38BFDIRbpC5+AKHO4gcQhOLkpIuDjplEQRB0siAquIUbDOfZy/ne5febTpK8Ca9/nufh9WLt+Pg0IgxLSz8zPb/RiNvXGxvxh3zmT35tCBACRDn1JX+o17/ZkYK1WhcqEFoYCBAChAAhQCBAREWfA1FeB8MDuayzcP2gAqGFIUCYgQja7M7vrs5Sb5mHVCC0MAQIMxAhOvhz/v7XrkykzkMqEFoYAkQVZqChrUk7UrTF/cLe6u/hUft6fm420/zUaR5SgdDCECCcA1EmWechFQgtDAGiyjPQ7eqZHSlaxu/G53Xvc17zkAqEFoYA4RyIEC0k/4b1lhfsZpvDVCC0MAQIMxBR4N97V4EQIAQIzEC94uTuvn09NfhFBUILQ4DADBSckZHR1x94vgnqc47vzahAaGEIEAKEAIEAIUBEzoGovuX1JxUILQwBwgxEVOQ9PSGsowIhQAgQZiCKsP31e2Hv1WzGqc/5pQKhhSFAVGwGamX8f32gAiFACBAlVZue/mEXUIEQIASIXtN3dXX56gOPj/9SX9zf/zn1OXmtU0Yh72Fea6pAaGEIECVVGxurp/bFON5MXK+l9su81qnS3BPCHnZjTRUILQwBomozULIvdpLsl5369/+sU/YZKLQ97MaaKhBaGAKEcyDnQM6BQAtDgCjnDOR+IPcDuR8ILQwBoke8AASFv3yc7KLMAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_1_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACH0lEQVR42u3cMS8DYRgH8CM2EzGLBImhNjGQJkKa1GQwNjH5BhYxSDcWH0Cio4jBKJEIi4lIDGxq8QGYGovBVh0057ie987vNx3at83rn+d58rrqu76+iwhDqTSV6PGHhyft61pt9U/ec79fGwKEAJFPA51fTEyM2pGMNZvPKhBaGAgQAoQAIUAgQERZnwORX8+LM6msM3p5qwKhhSFAmIEIWrmx09NZ6jvzkAqEFoYAYQYiRGcHDz9+bnWxFDsPqUBoYQgQRZiBhvem7UjWVk4ze6nzi6v2dWWpnGh+6jYPqUBoYQgQzoHIk6TzkAqEFoYAUeQZ6GXj3o5kLeFn49O69zmteUgFQgtDgHAORIiq659/w6p+5wlHyeYwFQgtDAHCDEQU+OfeVSAECAECM9B/cfPaal/PDg2qQGhhCBCYgYJTqSx/+f1GYO9z6nheBUILQ4AQIAQIBAgBInIORPHVtt5VILQwBAgzEFGW9/SEsI4KhAAhQJiByML+yFhmr7W9XY99zJoKhBaGAFGwGaiZ8P/1gQqEACFA5FTf3NyCXUAFQoAQIP7dDNRqvX35g8nJ8dgnPz4+xT4mrXXyKOQ9TGtNFQgtDAGiCDNQt75Yr+92XG/G9su01inS3BPCHvZiTRUILQwBomgzUGdf7KazX3br379ZJ+8zUGh72Is1VSC0MAQI50DOgZwDgRaGAOF+oMj9QO4HAgFCgAjXB/xxx7oR4b5XAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_2_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACIElEQVR42u3cMUsbYRgH8Esxi1uHksHSLBk7SpVAoVS6OLgZbAv5HFIhHEKk+BH6Bfohii4uiRT6BZzEDKWDmwh26BZvaDgP7873vfx+04mXN+H1z/M8vFxsTae/EsIwGOwWuv/gIJ1fj8fpk3zmZ/5sCBACRJxWsj/0eq/sSM0uLi5VILQwECAECAFCgECASOo+ByJe0+l5KetsbLxRgdDCECDMQARtZ2e70lnqIfOQCoQWhgBhBiJE3/88r3QeUoHQwhAgmjADvT/8bUdq9u1Tfe/14+Rsfv1h622h+WnRPKQCoYUhQDgHIiZF5yEVCC0MAaLJM9DpqGNHkrC/G1/Ws89lzUMqEFoYAoRzIEL08cX1/fXe6we84rrQHKYCoYUhQJiBSAL/3rsKhAAhQGAGWhaTyc/59ebmugqEFoYAgRkoOGtrL6P4nJ3bfRUILQwBQoAQIBAgBIjEORDN9/nLXxUILQwBwgxEUuczPSGsowIhQAgQZiDqcHx8VNt7jUZp7j3D4VAFQgtDgGjUDFT0//WBCoQAIUBEqtXvv7MLqEAIEALEslmZza7++4u7u5vcF7fbq7n3lLVOjELew7LWVIHQwhAgItXqdnu5fTFNv2au93P7ZVnrNGnuCWEPq1hTBUILQ4Bo2gyU7YuLZPvlov79mHVin4FC28Mq1lSB0MIQIJwDOQdyDgRaGAJEnDOQ54E8D+R5ILQwBIgl8Q/2/8NKtR3InAAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_2_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACI0lEQVR42u3cMS8DYRgH8CMWg8Eg3SxIDB0NIpEI6cBgsagm/RxiaBqDiI9gb0z6BYTFQiLxAbDYxNChEQaDrTpoznE9753fbzrSvm1e/zzPk9e1I9fXtxFhKJfnEz2+1TrtXddqW3/ynkf92RAgBIh8Guv/YXZ22o5k7P7+UQVCCwMBQoAQIAQIBIgo63Mg8qvbfU1lnYmJcRUILQwBwgxE0DY3N4Y6S31nHlKB0MIQIMxAhOjkefLHz61Gndh5SAVCC0OAKMIMtLr/ZEcydryT3WudnV/2ritry4nmp0HzkAqEFoYA4RyIPEk6D6lAaGEIEEWegS4aJTsShf3Z+LTufU5rHlKB0MIQIJwDEaLq1Of/sKrb5W88o5NoDlOB0MIQIMxARIF/7l0FQoAQIDAD/RdXVze968XFBRUILQwBAjNQcCqV9S9/3263g3qfpbddFQgtDAFCgBAgECAEiMg5EMVX23tXgdDCECDMQERZ3tMTwjoqEAKEAGEGIgtHRweZvVaj0Yx9TL1eV4HQwhAgCjUDJf2+PlCBECAEiJwaWVpasQuoQAgQAsS/m4FeXr7+/r25uZnYJ9/dPcQ+Jq118ijkPUxrTRUILQwBoggz0KC+2Gwe9l3vxvbLtNYp0twTwh4OY00VCC0MAaJoM1B/Xxykv18O6t+/WSfvM1BoeziMNVUgtDAECOdAzoGcA4EWhgDhfqDI/UDuBwIBQoAI1we9Zs3Z9AOwgQAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_3_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACX0lEQVR42u3dMUgbURgH8JeiS6cM3SK6RIqbKHRQpELpWrro0qVDtw7FoVAqyC2C4GIHNwc3V+laWpDiYKGYpXTQqdQ9S7vYoVu8IeESfS/exd9vSmLykpx/vu/j5eBqJyengeFaXV2Jss76eta5vbmZ3cp3ueffiQAhQFTTWP5OsznpiCRyfv5LBQIBQoAQIAQIBAgBIpRlH4h0jo6/dW6/fvO263N2P2xfe/36849RPmf78JkKhBaGAGEGIolW63uUdXZ/zEX/bPlZqp95SAVCC0OAMAPRr9nZ+a6PHx99if5eL1/NXPu1+6F4HlKB0MIQIMxAhCHvAw3q0+evndtPnywNND/1modUILQwBAgzEKGE+0Cx5iEVCC0MAcIMRLjFfaBY5z7HmodUILQwBAgzEKGE+0D7ez9z9x4M+PziOUwFQgtDgDADERLtA6XY+1GBECAECDMQYYT3gdpnV79z1aeXggqEFoYAgRlomB4vPgpF1wtrNCa6Pv6nZN+ltbajAqGFIUAIEAIEAoQAEaq9DzSq1/Ukrhfv/6lAaGEIEK4bT0h93fj8OT0h0rlBN1JXgdDCECCcD0R6jfbB0N5rYyPr41kPVSC0MAQIv4WhAoEAIUBUT21hYdlRQAVCgBAg7pqxi4vfXf9wefm38MXj4/cLnxNrnSoq8zGMtaYKhBaGAFFRtampZmFfzLKt3O13hf0y1jqjNPeU4RimWFMFQgtDgBi1GSjfF3vJ98te/fsm61R9BirbMUyxpgqEFoYAYR/IPpB9INDCECCqOQM5H8j5QM4HQgtDgLgj/gPqkdw8E9m2FwAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_3_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACVUlEQVR42u3dMWsTYRgH8LfiB+jgJhSKDSp0KJY6pBSFksHZMVAcBAcnN8lQMoljlzp1cClOfgJxkNJCBTGLdEil0E/QpXRxcEtvyHGJed/r3fn7TVeSvEmuf57n4c3BzR0f/wyUa3n5QZR19vc/j4673ec38l1u+XciQAgQ9XQ7+8fS0oIzksjp6bkKBAKEACFACBAIEAJEqMo+EOl8O/w+9jjr9autf16/3TuL8jmP3i2qQGhhCBBmIJIYDH7kPDLdDLT761H0z5adpSaZh1QgtDAECDMQk1pZWS3tvV68fDjDPHRSOA+pQGhhCBBmIELJ+0DT+vL1YHTc2dyYan7Km4dUILQwBAgzEKGC+0Cx5iEVCC0MAcIMRLjBfaBY1z7HmodUILQwBAgzEKGC+0Af904yf92Z8vnFc5gKhBaGAGEGIiTaB0qx96MCIUAIEGYgQoP3gS6G179zzbc2ggqEFoYAgRmoTE/WH4ei+4V1Os/Gv3jtQ6W+y+DNjgqEFoYAIUAIEAgQAkSo9z5QU+/rSVzd3h8VCC0MAcJ94wmp7xufvaYnRLo2aCbzKhBaGAKE64FI7+7Fp9Lea3u7P8Gz7qtAaGEIEH4LQwUCAUKAqJ+5dvups4AKhAAhQPx3M9Dl5dXYB1qte4UvHg5/Fz4n1jp1VOVzGGtNFQgtDAGiCTNQXl/s999njt8W9stY6zRp7qnCOUyxpgqEFoYA0bQZKNsX82T7ZV7/nmWdus9AVTuHKdZUgdDCECDsA9kHsg8EWhgChOuBguuBXA8EAoQAUV1/Aeoz35iYXEpoAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_4_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACVUlEQVR42u3dsUpbURgH8JOiiw8QBGMsJQ8gFDpYSgsiPoDo0icoDp0KpYLcRSh06lC6h471AUQURBwUSn0AcWgUfIIudugW7pBwEz0n3nv9/aarxJPk+uf7Pk4OpHF6+jswWRsb61HW2drK+tc7O9mDvJcn/p0IEAJENU3lf+h02u5IIhcXf1QgECAECAFCgECAECBCWfaBSOfo5Kx/vfn+w8DHfPv65c7rz88/i/I6e71LFQgtDAHCDEQS5+e/oqzT7Xajv7b8LDXKPKQCoYUhQJiBGNXi4vOBvz85Ooz+XGvf9+78t7vvVgvnIRUILQwBwgxEmPA+0Lj2D4771yvLr8aan4bNQyoQWhgChBmIUMJ9oFjzkAqEFoYAYQYiPOA+UKyzz7HmIRUILQwBwgxEKOE+UP4zrJEe/3O8OUwFQgtDgDADERLtA6XY+1GBECAECDMQocb7QDc3V/3r2dmWCoQWhgCBGWiiXr98EYq+L2xurlWJ93L846kKhBaGACFACBAIEAJEqPY+UF2/15O43n76pwKhhSFA+N54Qurvjc+f6QmRzgbdR7vdUoHQwhAgnAciuWazObHn2t7OVCC0MAQIn4WBCoQAIUDUU2Np6Y27gAqEACFAPDZT19eDz4jc3v4t/OPp6ZnCx8Rap4rKfA9jrakCoYUhQFRUY2GhU9gXs+xz7vpjYb+MtU6d5p4y3MMUa6pAaGEIEHWbgfJ9cZh8vxzWv++zTtVnoLLdwxRrqkBoYQgQ9oHsA9kHAi0MAaKaM5DzQM4DOQ+EFoYA8Uj8B4d22YwxBIAWAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_4_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACS0lEQVR42u3dMWsTYRgH8LdB/AghQwmCLThkKAgOFakgIXTq0DHgKuIXEIeS0W/gHuzWDo5BHKQ4VCjt3rqIQ75AcenQLdyQ43LmfS+X8/ebriR9k1z/fZ6HNwe3cX5+GahWr/ckyjrHx6ez4+HwcCWfpeXPiQAhQKynB9kftra6zkgiNze/VSAQIAQIAUKAQIAQIEJd9oFI5/uPn3OPs969ef3P6w8GB1He52TyRQVCC0OAMAORxNXVRc4j5Wag8Xgc/b1lZ6lF5iEVCC0MAcIMxKJ2dp5W9lqHnyZLzEODwnlIBUILQ4AwAxEq3gcq6+u3s9lx/9WLUvNT3jykAqGFIUCYgQg13AeKNQ+pQGhhCBBmIMIK94FiXfscax5SgdDCECDMQIQa7gOdvh2Ue/5JKDWHqUBoYQgQZiBCon2gFHs/KhAChABhBiI0eB9oOv0zO+50NlUgtDAECMxAldp7/iwU3S+s39+f/1/eelirz3L2+ZEKhBaGACFACBAIEAJEWO99oKbe15O4hh/uVCC0MAQI940npL5vfPaanhDp2qBldLubKhBaGAKE64FIrt1uV/ZaR0cjFQgtDAHCd2GgAiFACBDNtLG7+9JZQAVCgBAg/rsZ6Pb279wHtrcfF/7y9fWvwufEWmcd1fkcxlpTBUILQ4BowgyU1xdHo4+Z4/eF/TLWOk2ae+pwDlOsqQKhhSFANG0GyvbFPNl+mde/l1ln3Wegup3DFGuqQGhhCBD2gewD2QcCLQwBwvVAwfVArgcCAUKAqK973VjbmmDzz6AAAAAASUVORK5CYII="
SPRITE_DATA["yard_5_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACVUlEQVR42u3dsUsbURwH8JcSFxcLUgpGiENd1K10EUqlpdBF6NxOhf4RgqDnIBS6du/UqUOFLoI6lM4OHdrFJYLp3IK4uHQ7MuS4Ri/Je3efz3RE75GcX36/Hy8X0+p2H4S66H3tjPT7S5v9pF/v9naWH+/vZ1N5DncCCBACRJLaTZt7is5NfR5SgRAgBAiaNQONqvPiLD/uHy5LgAqEACFAmIEaoWju6b2+Kj136dNstK9rbne1knX+7v1UgdDCECDMQETtQ/vzWGep/5mHVCC0MAQIM1DaYt7juY03jw5ufO7H3Zel85AKhBaGAGEGInZHJ9/z4+fPHo80PxXNQyoQWhgChBkoTOWzXUxmHlKB0MIQIMxA9Zx7UvmcfFX3Plc1D6lAaGEIEIlqTfJ/JKay39O0GUgFQoAQIIJ9IMw9KhAChABhBpqy81/fKl+zu/KkUX/gP6e/8+O7DxdUILQwBAgSmIGaNq90OotDH7+M7Hn+eHpfBUILQ4AwA4Wb3Wfjs2AqEAgQAsQUtd6/WnUVIvGld2/o45dv50JM74WtHc+rQGhhCBDBPhBhgvf0xLBOCGYgtDAEiOS11tc3XAVyOzuZCoQWhgAhQCBACBACRLAPBCoQAoQAURPtfv9i6A+ur69KT56ZKf+u9arWSVHM17CqNVUgtDAEiFCD78oo6otZ9m7geKu0X1a1Tp3mnhiu4TjWVIHQwhAg6jYDDfbFIoP9sqh/32ad1Geg2K7hONZUgdDCECDsA9kHsg8EWhgCRPrfG+9+IPcDuR8ILQwBosb+AaXk0xjRnvFrAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_5_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACR0lEQVR42u3dMUsbYRgH8DfFycWCSKEdOoQsXW0HhVJRAroJDhUyFfQ7lAqSRegHKP0GQkWEjoJ0kA6dHFxcgkOHdnbRLh26HYH2uMZccu979/tNB5qX5PXP8zy83MXW7e2vUBez1+sj/f5d+zTpz3t4eJJd93pblbyHBwEECAEiSTNNm3vyXpv6PKQCIUAIEDRrBhrVk/VBdv3jtCMBKhAChABhBmqEvLln9qBd+Nq7vetoP9fS0XYp63x7/UkFQgtDgDADEbUPM8cTnaX+Zx5SgdDCECDMQGmL+YxnHG9efB5jHtosnIdUILQwBAgzELE7+/I1u+6uvRxpfsqbh1QgtDAECDNQqOTZLqYzD6lAaGEIEGages49qTwnX9a9z2XNQyoQWhgCRKJa0/yOxFTOe5o2A6lACBACRHAOhLlHBUKAECDMQBX7fnVe+ppPn71q1B/45uJndv1w8bEKhBaGAEECM1DT5pVud+PfP9iZi+p9Xq4+UoHQwhAgzEDhfvfZeBZMBQIBQoCocgb6uPvcLvylqj1ZSGJ3eu9+q0BoYQgQzoEI07ynJ4Z1QphXgdDCECBS11peXrELZPb3+yoQWhgChACBACFACBDBORCoQAgQAkTdvye602kXvngwKP5f62Wtk6KY97CsNVUgtDAEiDrMQHl9sd9/P3T9trBflrVOneaeGPZwEmuqQGhhCBB1m4GG+2Ke4X6Z17/HWSf1GSi2PZzEmioQWhgChHMg50DOgUALQ4BwP1BwP5D7gUCAECDi9Qecp92DN3F1KgAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_6_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACkklEQVR42u3dv2sTYRwH4DfSKgiCzhWSQZeCu0QEURR/7C7SqWMdOoqFGpGCY0AcpUP/AEHQQkUXUbsLDkUlgt2dHKyD2+UVPC6X3CV31+eZDpq8pNcP7/fD29O22u0zgXpaW+sl1xsbvZl8hiN+DAgQAoQAIUAgQAgQAoQAgQAhQFTXnFvQDJ9WfheyzrmnR+1AGGEIEIdBqy7PAw1Wt8Z+b6e/pPeU1IfsQBhhCBDBOdDMu05YPT+87u9mrtnUbhR7duP7+B0rtDP7kB0IIwwBQgcqofekdJpUI7zm1s3hmoOwdaj60Os375Lrq1cu5upPaX3IDoQRhgChA5Vw3pPWaaJu1OmczbX+y1e7ma/Xh+xAGGEIEDrQtMXnNHFf+aeX9EOuZ4CWvn5Jrh89+Rg8A1RcH7IDYYQhQOhAxUg7p5lE3XvPJJa3h7/DWh7lDdv5epgdCCMMAUIHymfv1Gau1+88vJxcX3vwNtfr98JmcPZjB0KAECAIFfu38XFfmZVRelUdO9CHzz+T6+7iSTsQRhgCBKE6vwuL+8c0+1DVes/CwumUr3yr1Oc8cfu6HQgjDAFCB5pSL5mkG1X5jMcOhACBADGbDnT3wrFafNAXO+/Hfm9dvsfng3qE5s79P3YgjDAECOdAlC5+pqcK69iBECAEiAZodbuX3AUS6+s9OxBGGAKEAIEAIUAIEME5ENiBECAEiIaY29//8d8vHBz8ynzz/PzxzNcUtU4dVfkeFrWmHQgjDAEiNOD/SEybi73e4+j6Xua8LGqdJvWeKtzDMta0A2GEIUA0rQPFczFNPC/T5vck69S9A1XtHpaxph0IIwwBwjmQcyDnQGCEIUDU/++FeR7I80CeB8IIQ4BosL9wvPVxCKN/OAAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_6_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACi0lEQVR42u3cv2sTYRgH8DcqFAXBDm4FBymCk4ODBARBAq0uguiSUXRx0FEcSsBBR4voIEinTqWjP6g4CdrRSdDiIPgHuDQ6KLhdTvC4XHOXvO/5+UzXkrxJrl+e5+HNSzu7uz8CaVpf38yu+/3LM3kP+/wZECAECAFCgECAECAECAECAUKAiNcBt6Adfj8+Ucs6+29+UoHQwhAg/gedVM4DHXr6Yc/PHd44Ze5paB5SgdDCECDMQLOfdcLtM6Prh9utn43GmYGeLX/d8/rXXh4rnYdUILQwBAgzUANzT8WZZhwXL4zWfP5iO+l5qOoM9PrN2+y6d/5sLfOQCoQWhgARnAeqf7+naO7JzUbD4c9K6+fnnqLHt/W7s7xJ5iEVCC0MAcIMVL+x9mkK5p5Q8D3X/bmD2fW9R++DM0D1zUMqEFoYAkTwXVho8tzPJHsz03yt1M9Bq0AIEAJEsA/UqM/za9WesDG6XLiyWvrwbxu3Rj/MV3uphbAazD0qEAKEABHsAzXsr3llRsaZq1Kcgd59/J5dd08eUYHQwhAgCPGcB8rPH9Och2Kbe3q95X/+/tWluEJz+OqSCoQWhgBhBprSXDLJbBTzHo8KhACBADGbGejJ9dPt/5RbqXzGo0m8y/7dXyoQWhgChH0gGpc/0xPDOioQAoQA0QKdbvecu0BmZWWgAqGFIUAIEAgQAoQAEewDgQqEACFAtP3/Ay0uHi998s7Ol9LH1LVOimK+h3WtqQKhhSFAtGEGKuqLg8GD3PWd0n5Z1zptmntiuIdNrKkCoYUhQLRtBsr3xSL5flnUvydZJ/UZKLZ72MSaKhBaGAKEfSD7QPaBQAtDgHAeKDgP5DwQCBACRLz+AGEbDVcgA/IcAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_7_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACXElEQVR42u3dsUocURQG4LthRYhVCiHdNrIETGGVYiUQCELewTZlHiBEkGkEH8IXsEorZK3srFJkm61SKARSpIoQNoF0w4BOdifOOHfmfl81sLMXnf0553C96mA02gp008FBll8fHWWtfA2PfAwIEAKEACFAIEAIEAKEAIEAIUDEa9inb2axuMmv19YeJ/VBnj1dr2WdN99+qUBoYQgQKRj06TzQbPa50v3b2zvmnnvOQyoQWhgCRLAPFK3xeJxfz+fzpD7gs5Mv///et8+XzkMqEFoYAkSKM1DVfZe2pDb3lPl0fpFf771+WWl+KpuHVCC0MASIVGagh5x7ivs35pt25yEVCC0MASL1GWiVnyvFNrtsTKfB2edm5iEVCC0MASIkeCa6bE8ohhmo6+ed2zoHrQIhQAgQwT5QcP7G3KMCIUAIEGag8M+9luKeUNkezCr3VL2/6pqpufzxM79+8WRDBUILQ4Agod+Nr+rdbjv7Lh+/bt79wp/vUT2fZ6e7KhBaGAKEGSjcPgNU9jeaV7mn6TVRgRAgBAhCCMP69jzWa7qn6TVDPXszCdv/8FsFQgtDgLAPRHjIMz0xrKMCIUAIED0wmExeeQrkDg8zFQgtDAFCgECAECAEiGAfCFQgBAgBoieG19dXd76wWNwsffMqv4dV1zpdFPMzrGtNFQgtDAEi9OB/ZZT1xSw7Lly/X9ov61qnT3NPDM+wiTVVILQwBIi+zUDFvlim2C/L+vd91un6DBTbM2xiTRUILQwBwj6QfSD7QKCFIUB0///GOw/kPJDzQGhhCBA99hcsbOTZHz3QTwAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_7_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACXUlEQVR42u3cv0sbYRgH8Peqm1MHV5eQULCjKCgFsUi7d6tz/4dOEnAR3J10dHAoroLapVvp2ClSKF07OKWdxG7HgR7JNT/uvXs/n+mQ5MVcvjzPw5s3yYbDv4FmOjv7lF/v7b2r5X945m1AgBAgBAgBAgFCgBAgBAgECAEiXottejHdbie/vr39kdQb+WtnbSrrrHz+pgKhhSFApCBr03mgh4f7ai8+WzD3TDgPqUBoYQgQwT5QtHq9Xn49GAySeoMvT77/93Pf7rwcOQ+pQGhhCBApzkBV913qktrcU+bq5kt+vfv6VaX5qWweUoHQwhAgUpmB5jn3FPdvzDf1zkMqEFoYAkTqM9A4nyvFNrssXV8/+fc/u2+CM0CTzUMqEFoYAkRI8Ex02Z5QDDNQ088713UOWgVCgBAgzEDNPg/UphkotrlHBUKAECBC4meii3NGcR4qmz/GeUzVx1ddMzVf74b59frzJRUILQwBgoS+G1/V8Yd69l0ufi4/+ffTyO7Pi/MtFQgtDAHCDBQenwEq+43mcR4z6zVRgRAgBAhCCNnR+1V3IVTfm5mn0/vfIabPwg46GyoQWhgCRLAPRJjjmZ4Y1lGBECAEiBbINje33QVy+/t9FQgtDAFCgECAECAEiGAfCFQgBAgBou2/kdjtdkY+eZzvYU1rnSaK+R5Oa00VCC0MAaINM1BZX+z3DwvXH0f2y2mt06a5J4Z7OIs1VSC0MASIts1Axb5Yptgvy/r3JOs0fQaK7R7OYk0VCC0MAcI+kH0g+0CghSFAOA8UnAdyHggECAEiXv8AFSsJRyNWIgoAAAAASUVORK5CYII="
SPRITE_DATA["yard_8_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACUElEQVR42u3dMWsTYRgH8DfSILg0CJ2ztIKIi2OlVCiuxb1LBweHLk4WC+11KNitS6HdhH4AxVUcxC8glE46VGhXaQe7xMHtekPOi/Xu8t7l95uOS/ISLn+e5+HtNen0+7OBZtrYSNLjnZ1kLO/hlo8BAUKAECAECAQIAaIppqpYdHrrQXp8uX1S6XNQgRAgBAhimYGy80p2jhllZspbh7/rPftQyjoX75dVILQwBAgzEFHbP3lU6Sw1yjykAqGFIUCYgYjR6vP7N37t21A8D6lAaGEIEJM+A33e/Z4e353upsc/L/POD4rPHww/v/jK/7LdxMdPX9Ljp0sL/zQ/5c1DKhBaGALEpM9A2TmmzvPUMw+pQGhhCBBmoOFG2tcp6Xxw73M085AKhBaGANFQnbK+I/H44Edtb/rhi74ZSAVCC0OAXAKCfSBzjwqEFoYAgfuBuHbx7frvXL25haACoYUhQGAfKM/a49tj+TDenc4MPf8rstB8fbmnAqGFIUCYgewDqUAgQAgQDZyBytrzODy6F+rbpwlj35uZZCuvf6tAaGEIEPaBCHXe0xPDOqGnAqGFIUA0Xmd+/omrQGpzM1GB0MIQIAQIBAgBQoAI9oFABUKAECBaYur8/GzoA4PBVeGLu907hc8pa50mivkalrWmCoQWhgARWvBbGXl9MUneZI7XC/tlWeu0ae6J4RpWsaYKhBaGANG2GSjbF/Nk+2Ve//6fdZo+A8V2DatYUwVCC0OAsA9kH8g+EGhhCBDN/9149wO5H8j9QGhhCBAt9gfS8gOQI7uRJQAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_8_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACT0lEQVR42u3cMUsbYRgH8De1HepgpeAHKCWCq+jQgKVQHDt1qJDFQT+AmzhIJnHsUr9AEdqhFNqxdKnQrl1KhyC6F4oKwcEW3M4bcpzRu+S93O83HUd8SS5/nufhvYuNXu88UE37+x+S43b75Ujewx1fAwKEACFACBAIEAJEVdwtY9En71eS4x+v3pX6GlQgBAgBghtolH0vLD3HDMrcE659L+zNr/lC1vy+80gFQgtDgAj2gYhZUXNPWmvraKB5SAVCC0OAMAMRo9W1uVvMQ79z5yEVCC0MAaLuM9Cfz/eT44cP7iXHnyYv+p7/e5p//v+3qb7nZ174LdtNfPl6kBwvP18aaH7KmodUILQwBIi6z0DpOWaY5xnOPKQCoYUhQJiB+rvOvk5R52dq/IWln9eJYR5SgdDCECBCzX8Xlr5vVbaJp2dmIBUILQwBcgkI9oHMPSoQWhgCBJ4H4spJ9+o+13RzKahAaGEIENgHyrK3vjCSL+PjccYnW9yLKjQ/N16rQGhhCBBmIPtAKhAIEAJEBWeg4vY8Zof3rt8ujH5vpsbaW/9UILQwBAj7QIRhPtMTwzphWgVCC0OAqLxGq/XMVSCxvd1RgdDCECAECAQIAUKACPaBQAVCgBAgxv3/RDebj3P/uNs9zH1NUetUUczXsKg1VSC0MASIcZiBsvpip7ObOt7M7ZdFrTNOc08M17CMNVUgtDAEiHGbgdJ9MUu6X2b179usU/UZKLZrWMaaKhBaGAKEfSD7QPaBQAtDgPA8UPA8kOeBQIAQIOJ1CS1/FbByfS49AAAAAElFTkSuQmCC"
SPRITE_DATA["yard_9_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACSUlEQVR42u3dsUocQRgH8DlRBFOlslCwkWtsUgQVQ0CQPIWv4ANIBNlG8E0s8wCaykZDijQ2V6XQyl6ES2EhLFtk8Q5nvJnx96sWXIdl/fN9H+OcDtbW1gNlOjpq2uuTk2YmzzDnx4AAIUAIEAIEAoQAIUAIEAgQAkS+5r2CZ+PxQ3u9sLBU3PNfX/+Kss7W1qYKhBaGAPEeDJwHenZz82eq+zc2PlUz97xmHlKB0MIQIIJ9oCoNh8P2ejQaFff8Z/cfo8xYffOQCoQWhgBhBgpJ911mpcS5p8/5z8v2+tve16nmp755SAVCC0OAMAPlNfd092/ew3yTeh5SgdDCECDMQGl/r5Tb7PLh4iLUePY51jykAqGFIUAEZ6JDjD2hHGagHM47z+octAqEACFABPtAwfkbc48KhAAhQJiBQrK9lu6eUN8ezCT3THv/tGuW6Orqd3u9vf1ZBUILQ4DAZ+Ozs7KyWsRzLj8eqkBoYQgQZqAQ96x0399onuSe1GuiAiFACBD1zEAHXxYzeIzFSPekXjOtH3/LCM3+938qEFoYAoR9IMJbnunJYR0VCAFCgKjAYGdn11ugdXzcqEBoYQgQAgQChAAhQAT7QKACIUAIEJWYv7u7/e8XxuOHF795ks9SxVqnRDm/w1hrqkBoYQgQoYL/ldHXF5vmtHN9+GK/jLVOTXNPDu8wxZoqEFoYAkRtM1C3L/bp9su+/v2adUqfgXJ7hynWVIHQwhAg7APZB7IPBFoYAkT5/zfeeSDngZwHQgtDgKjYEypl41Yk0fuYAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_9_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACWklEQVR42u3csUojQRgH8NnTRg4LC/EBJGlsLUQQDiQcV1upbyEWVpJS8DnEytwDnFfZWNwTRA6uv8JC9K4RLYRliyxJzKzOjr9ftUgyhPXP933MTlLc3/8LtNPZ2UV5vb+/8y6f4ZN/AwKEACFACBAIEAKEACFAIEAIEOmadwtedDqr5fXNze/Wff67uzjPNBcXF1QgtDAEiI+gcB7oxdPT43Q3rpjLZu6ZZR5SgdDCECCCfaAsdbvd8no4HLbu85//XXr1e3fD7dh5SAVCC0OACPaBQpP7LsnduJbsA1VnoB8/r8rr3vbWdPPQ8uh5SAVCC0OACPaBkpp7qvs3ddq4rxPLLPOQCoQWhgBhBor/XCm12eXz5eXIvz/0voZczgDNMg+pQGhhCBDBs7AQY08ohRkohedc73UOWgVCgBAgzEAf9zxQajNQanOPCoQAIUAEz8KizBnVeahu/pjkNdO+fto12+j6+ld5vbGxrgKhhSFA4Lvxyen1vo38+2AwSOpzrvw/UoHQwhAgzEAh7lnput9onuQ1Ta+JCoQAIUBkozjdW3MXEvH9z3KIvQ/UxLOwg4NDFQgtDAEi2AcivOGZnhTWUYEQIASIDBSbm1/cBUrHx30VCC0MAUKAQIAQIASIYB8IVCAECAEi999I7HRWx755ku9SxVqnjVK+h7HWVIHQwhAgcpiB6vpiv39SuT4a2y9jrZPT3JPCPWxiTRUILQwBIrcZqNoX61T7ZV3/nmWdts9Aqd3DJtZUgdDCECDsA9kHsg8EWhgChPNAwXkg54FAgBAg0vUMxpANcZ/TFWIAAAAASUVORK5CYII="
SPRITE_DATA["yard_10_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACG0lEQVR42u3cL0ssURgH4FnRYjQsgusqstUvIAiCyI0G0eInMFtEQaYIFrN9MWo0XC43mUwG62LwD5iMFg22ZYLLODo7njP7PGmE2bPL8cf7vhxnbVxf3ySEYWtrs9D9Bwdp//roKP2Vzzzm14YAIUDEaTz7Q6fTtiMV6/XuVSC0MBAgBAgBQoBAgEiqPgciXrOzC6Ws8/BwpwKhhSFAmIEIWrfbHeos9ZV5SAVCC0OAMAMRoo3Tv99+7cXOn9x5SAVCC0OAqMMMNHWyaEeqtn5Z2Vv9+3/Vv15bXS40Pw2ah1QgtDAECOdAxKToPKQCoYUhQNR5BnrZvbUjVSv43fiynn0uax5SgdDCECCcAxGi7N+wvnT/ebE5TAVCC0OAMAORBP69dxUIAUKAwAw0Kp6fH/vX09MtFQgtDAECM1BwZmZaUXzOq7N5FQgtDAFCgBAgECAEiMQ5EPW3vf+uAqGFIUCYgUiqfKYnhHXa7ZYKhBaGAGEGYuiazWZl73V4mKpAaGEIECM3A/UK/r8+UIEQIASISDWWllbsAioQAoQAMWrGn54+f0bk7e0198UTE5O595S1ToxC3sOy1lSB0MIQICLVmJvr5PbFND3OXO/l9suy1qnT3BPCHg5jTRUILQwBom4zULYvDpLtl4P690/WiX0GCm0Ph7GmCoQWhgDhHMg5kHMg0MIQIOKcgTwP5HkgzwOhhSFAjIgPbD+9o30x73AAAAAASUVORK5CYII="
SPRITE_DATA["yard_10_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACGUlEQVR42u3cIUsDYRgH8FPED2AYC2MIOjDoFxgIgoxhWljcJzBbxDAWLWb7cM0Fg2GIyWQyGDeLGEy2YTHYxoJjHt7O926/XzrxfDde/z7Pw8vNlcfHp4gw7O7uxLq/1+tPrlut5r+851W/NgQIASKb1qa/2N4u25GUjUavKhBaGAgQAoQAIUAgQERpnwORXfV6I5F1BoMbFQgtDAHCDETQut3uQmep38xDKhBaGAKEGYgQNS8Hf5iH6nPnIRUILQwBIg8z0MbFnh1JW+M2tZe6u3+YXNcO92PNT7PmIRUILQwBwjkQWRJ3HlKB0MIQIPI8A32cPNuRtMX8bHxSzz4nNQ+pQGhhCBDOgQhR/7ge7/7reHOYCoQWhgBhBiIK/HPvKhAChACBGWhZvL+/Ta6LxZIKhBaGAIEZKDi12tHPf+Wr60G9z4erTRUILQwBQoAQIBAgBIjIORD51zr7UoHQwhAgzEBEaT7TE8I65XJJBUILQ4AwA7FwhUIhtddqtzsqEFoYAsTSzUCjmP+vD1QgBAgBIqNWqtUDu4AKhAAhQCzdDDQef/74jUpla+4PD4cvc+9Jap0sCnkPk1pTBUILQ4DIwww0qy92OudT16dz+2VS6+Rp7glhDxexpgqEFoYAkbcZaLovzjLdL2f177+sk/UZKLQ9XMSaKhBaGAKEcyDnQM6BQAtDgPA8UOR5IM8DgQAhQITrGzKhx0rP0HduAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_11_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACX0lEQVR42u3dsUuUYRwH8OfiXAwqaAhUcrmtRRAbDFES95ZcmpobmoJI0NdBCMJB0Nk/wMVdCiQcLEQb2pwimwuixYa26x3ueO/0ec73ff18ptfzfO7u9cvv9+O5F97G4eFxYLAWF59GWWdpKWsfr61lV/JZbvh3IkAIENXUzP/Qat13RhI5Pf2mAoEAIUAIEAIEAoQAEcqyD0Q6+wef2scvXr7q+JytjXcXXv/2yoMo7/PX6lcVCC0MAcIMRBInJ0dR1tls7kR/b/lZqpd5SAVCC0OAMAPRq4mJyY6PH+x/iP5az6d2L/y32ytPCuchFQgtDAHCDEQY8D5Qv/bef2wfL8zP9DU/dZuHVCC0MAQIMxChhPtAseYhFQgtDAHCDES4wn2gWNc+x5qHVCC0MAQIMxChhPtA25//f4cVbvXy/PW+5jAVCC0MAcIMREi0D5Ri70cFQoAQIMxAhBrvA/08+tE+vjM5ogKhhSFAYAYaqNlHD0PR/cJGR8c6Pv67ZJ/ly+N7KhBaGAKEACFAIEAIEKHa+0B1va8ncT1781cFQgtDgHDfeELq+8bnr+kJka4Nupy7KhBaGAKE64FIbuz45sBea3k5U4HQwhAgfBcGKhAChABRT43p6TlnARUIAUKAuG6aZ2ffO/7i/PxP4R8PDQ0XPifWOlVU5nMYa00VCC0MAaKiGuPjrcK+mGVvc8evC/tlrHXqNPeU4RymWFMFQgtDgKjbDJTvi93k+2W3/n2Zdao+A5XtHKZYUwVCC0OAsA9kH8g+EGhhCBDVnIFcD+R6INcDoYUhQFwT/wCS0tqbozL1jQAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_11_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACU0lEQVR42u3dsUsbURwH8GdxE9pCB0FKFxU6OAiioEVaLBm6FRwsBIRCwcF/QBwko0u37p2EihTcpYNIKVpEO2uXDp27SBeHbvGGHJeY987L9fOZTpK8JOeX3+/Hy8ENHR+fBco1NfU0yjo7O5/bx83m8p18l3v+nQgQAsRgGs7+MTHxxBlJ5PLylwoEAoQAIUAIEAgQAkSoyj4Q6Rx+Pel4nLW+tnrr9ed330T5nN9WPqlAaGEIEGYgkjg/P815pLcZ6MPwXvTPlp2lupmHVCC0MAQIMxDdmp6eKe293s7u9zEPvS6ch1QgtDAECDMQoeR9oF4dfDlqHzdeLvY0P+XNQyoQWhgChBmIUMF9oFjzkAqEFoYAYQYi3OE+UKxrn2PNQyoQWhgChBmIUMF9oI/fb37DCve7ef77nuYwFQgtDAHCDERItA+UYu9HBUKAECDMQIQa7wP9Of3dPn44M6YCoYUhQGAGKtXzZ3Oh6H5hjcarzi9+96BS3+XH0qgKhBaGACFACBAIEAJEGOx9oLre15O4mpvXKhBaGAKE+8YTUt83PntNT4h0bVB/HqlAaGEIEK4HIrnHZyOlvdfWVksFQgtDgPBbGKhACBACRD0NLSy8cBZQgRAgBIj/bga6uvrb8YHJyfHCF19c/Cx8Tqx1BlGVz2GsNVUgtDAEiDrMQHl9sdXazhxvFPbLWOvUae6pwjlMsaYKhBaGAFG3GSjbF/Nk+2Ve/+5nnUGfgap2DlOsqQKhhSFA2AeyD2QfCLQwBAjXAwXXA7keCAQIAaK6/gHTr9y27GE0iAAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_12_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACWUlEQVR42u3dsWoUQRgH8Dm5GFCENNbXyBUGwfokEAiCvoCNj6APEAyEbQK+gGWeIQ9grAKpAyEWV4iC6a1SeBZ2y0Iy3q3Zzc7u/H7VQjaTZO/P931M5pLRZPIk0E97e0V5fXBQdPI93PMyIEAIEAKEAIEAIUAIEAIEAoQAka7xkH6YxeKqvF5be5DVC3n+7ncj6zz7dF8FQgtDgMjBaEjngS4uzmrdv7n53Nxzy3lIBUILQ4AI9oGSNZ1Oy+v5fJ7VC3z4+sf/z1hhsnQeUoHQwhAgcpyB6u67dCW3uSfm85eT8vrlzlat+Sk2D6lAaGEIELnMQHc591T3b8w33c5DKhBaGAJE7jPQKr9XSm12eXh8HJx9bmceUoHQwhAgQoZnomN7QinMQH0/79zVOWgVCAFCgAj2gYLzN+YeFQgBQoAwA4V/7rVU94RiezCr3FP3/rpr5ub066/yevZ0QwVCC0OAIKP3xtf1/sV6J1/36PvjyEe+JfV8Hr15pQKhhSFAmIHC9TNAsb/RvMo9ba+JCoQAIUAQQhg3t+ex3tA9ba8ZGtqbydfbD39UILQwBAj7QIS7PNOTwjoqEAKEADEAo9ls21OgtL9fqEBoYQgQAgQChAAhQAT7QKACIUAIEAMxvrz8eeMHFourpZ+8yvuwmlqnj1J+hk2tqQKhhSFAhAH8r4xYXyyKj5Xr3aX9sql1hjT3pPAM21hTBUILQ4AY2gxU7Ysx1X4Z69+3WafvM1Bqz7CNNVUgtDAECPtA9oHsA4EWhgDR//8b7zyQ80DOA6GFIUAM2F8Zk+Md3GVc0AAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_12_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACYUlEQVR42u3cv0sbYRgH8PdMtyJ06dxBkoJdOwUKQivqJhQc6lgKQv+BTpKx0DluHR1LV6E6CZ07CY1U2v/ARTuJbsdBPZJrftx7934+0xGSV3P58jwPr6/Jrq7+Bprp8PBLfr27+7qW32HJx4AAIUAIEAIEAoQAIUAIEAgQAkS8HrTpzXS7K/n1+fmvpD7Im+HTmazTef9TBUILQ4BIQdam80C3tzfV3nzWMfdMOQ+pQGhhCBDBPlC0er1efj0ajZL6gD9v/fnv174dPhk7D6lAaGEIECnOQFX3XeqS2txT5tvJaX69/vJFpfmpbB5SgdDCECBSmYEWOfcU92/MN/XOQyoQWhgCROoz0CR/V4ptdnl4fHzv49frG8EZoOnmIRUILQwBIiR4JrpsTyiGGajp553rOgetAiFACBBmoGafB2rTDBTb3KMCIUAIECHxM9HFOaM4D5XNH5M8p+rzq66Zmu9nl/l1f/WRCoQWhgBBQv8bX9XBu+e1/Nyvvx/f+/jRdlz3Z3lnUwVCC0OAMAOFf88AlX1H8yTPmfeaqEAIEAIEIYTs05tn7kKovjezSEfbFyGmv4Xt/XilAqGFIUAE+0CEBZ7piWEdFQgBQoBogazfX3MXyO3vD1QgtDAECAECAUKAECCCfSBQgRAgBIi2f0dit7sy9sWT/B/WrNZpopjv4azWVIHQwhAg2jADlfXFweBj4frD2H45q3XaNPfEcA/nsaYKhBaGANG2GajYF8sU+2VZ/55mnabPQLHdw3msqQKhhSFA2AeyD2QfCLQwBAjngYLzQM4DgQAhQMTrDj1gCW466XO3AAAAAElFTkSuQmCC"
SPRITE_DATA["truck_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACIklEQVR42u3cMUtbURgG4BPpEHSydBZBAw7pVjqkBIoloLNjwD/RpThItnbpDyg0o0OH7oXSLk4pgoNuiYt0rlPapUO3cAcvt2lvbs49eZ7pqslJOL5838fxmsZodBmIQ7u9N9fjz84+zq77/aOlvOc1vzYECAGinh5kv9jd3bIjqEAIEAKEAIEAIUAIECH9cyDq63b/SSnrbH29UIHQwhAgzEBErTt8vdBZ6m/mIRUILQwBwgxEjD69v/7n5x7stwvnIRUILQwBIoUZ6OHbx3akYj9eXlX2Wp+/nM+uey+6c81PefOQCoQWhgDhHIg6mXceUoHQwhAgUp6BRt9/2pGKtcJy7n0uax5SgdDCECBqqpH9jESfD7Rczeb6UmYgFQgBQoAI/hZGSPf/3lUgBAgBAjPQqvh2N51dP93cUIHQwhAgMANFp9c7vPf7w8je596HZyoQWhgChAAhQCBACBDBORDp65/8VoHQwhAgzECEKu/piWEdFQgBQoAwA1GFd4+2K3ut09NB4WOOVSC0MASIxGagyeTWjqACIUAIEKug0ek8twuoQAgQAsTKzUDT6a97f9Bq7RQ+eTy+KXxMWevUUcx7WNaaKhBaGAJECjNQXl8cDN5krl8V9suy1klp7olhDxexpgqEFoYAkdoMlO2LebL9Mq9//886dZ+BYtvDRaypAqGFIUA4B3IO5BwItDAECPcDBfcDuR8IBAgBIl5/AB8ixj3F2BGhAAAAAElFTkSuQmCC"
SPRITE_DATA["truck_r_gold__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACLElEQVR42u3bMUtbURgG4BvpposgiCAiiOjgpjgogiiBODsGnMTfIB0kW/0Lii5CEAvuhdIunSotOHQoBBdxcdIlujh0ixkM19Sbm3OPzzNdY3ISji/f93FyLf08mUkIw9zmZVfPr9fPW9fV6mZfPvOAPxsChABRTB/af1icn7IjffSgAqGFgQAhQAgQAgQCRJLPORDFdb22kMk6E99/qUBoYQgQZiCCtnL8qaez1GvmIRUILQwBwgxEiL4c/fnv11bW5lLnIRUILQwBIooZaHzHjuTt5jC3t/r67Ufrury+0tX81GkeUoHQwhAgnANRJN3OQyoQWhgCRMwz0O3fz3YkZ6NDSV/ufc5qHlKB0MIQIGKYgUaH7u1IZCrbz99hVV7zgtPu5jAVCC0MAcJ3YSSB/9+7CoQAIUBgBnovLu6arevF4UEVCC0MAQIzUHDK5Y0XHz8O7HPOni2rQGhhCBAChACBACFAJM6BiF/145MKhBaGAGEGIsnznp4Q1lGBECAECDMQeTgYmcztvfb2aqnP2VKB0MIQICKbgS5+X9mRvhpTgdDCQIDIR2lpadUuoAIhQAgQ724GajYfX/zF9PRU6osbjfRzo6zWKaKQ9zCrNVUgtDAEiBhmoE59sVbbb7veTe2XWa0T09wTwh72Yk0VCC0MASK2Gai9L3bS3i879e+3rFP0GSi0PezFmioQWhgChHMg50DOgUALQ4BwP1DifiD3A4EAIUCE6x8QhsYOeB5M7gAAAABJRU5ErkJggg=="
SPRITE_DATA["truck_l__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACVUlEQVR42u3cMUsbYRgH8DetTu1SsYiLInUQ1LUFRRBKwa2jQyFTP0RRxKhIu/QbtB+gmxQEoRQKpUM7dBLr4CTuLq2LFd3iOxhMzF3uvcvvN10guVze+/M8D5dLaiOj46EIWxvbze219dWOXvt5ZyeQhnuWAAFCgCingTIe9OTkmDNXoKOjYxUILQwBQoAQIBAgBIhQ/etA38YeZvLG3629CgQChACR+AyU1dwTW/j41uqrQAgQCBDJzUDx3LP3Yf/Ob7D0esYqq0AgQAgQSc9A3cw9X75ef7v14vlCzz7A0PtZZ7HXXu6qQGhhCBB9/buweO5BBQIBQoCo8gyUx9wTX39aPP7b0Wt/npw5iz1WU4HQwhAgKtDO/jybTuqA2pmBDvZ/O3PB/wOhhSFAECr0H4ndXBNCBUKAECAocgb6dfqvuf300QOrrAKBACFAJDcDTX2abz44XP6R1ME9mZhwhlQgBAgECAFCgBAgECCyMfBq5X/zwZr1QAVCgBAg+vB+oPg+npDDvUEdG37sDKlACBAIELnMQPV6/fpRvN3C5mbDqqECIUAIEH4XFor9fxpUIAQIAYI7qM3NLVoFVCAECAGi72agkdHxW590v3Z+63MuLgc7euOs9pnHsZVFCmuoAqGFIUCEin0X1qovNhrvou03Nz6/Vb/Map95HFvZ556i1lAFQgtDgAgVuw4U97y4L7YS98t2ZqBu9pnHsZVxBkphDVUgtDAEiCrPQO1cJwhtfG+S1T7zOLaqXgfKew1VILQwBAj3A7kfyP1AoIUhQJTGFdYKwY+UVT33AAAAAElFTkSuQmCC"
SPRITE_DATA["truck_l_gold__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACUklEQVR42u3cwUsUURwH8LdpENQlUESIRPYS2C0wUARBAv+DDsKeon+hKKTNkOp/sD8gj50EC4TosuBN0IsXT3bqUqcSve2+Q4s77ozzZvbzOc3C7szbN19+78fs7DSmpmdCGd693exur795nemzXz7eCqThhilAgBAgqmm8ioOef9R05krU2T9WgbCEIUAIEAIEAoQAEep/HWjv/p1cDvzd3KtAIEAIEIn3QHn1PbGlT+/NvgqEAIEAkVwPFPc9O1sHVz7A6rOHZlkFAgFCgEi6Bxqm79n91vt168nK0vV9g3vPncXrtv9CBcIShgAx0v8Li/seVCAQIASIOvdARfQ98fWn5ZPfmT7782jbWVSBECAECLJqHD6eS2pAg/RAp1/nnLng+UBYwhAgCDV6RuIw14RQgRAgBAjK7IE6v/50t+fv3jbLKhAIEAJEcj3Qg8+L3RdHT38kNbjm7KwzpAIhQCBACBAChACBAJGP8bVX/7ov1s0HKhAChAAxgvcDxffxhALuDcpsYtIZUoEQIBAgCumBWq1W71W83cfGRtusoQIhQAgQ/hcWyn0+DSoQAoQAwRU0FhaWzQIqEAKEADFyPdDU9Mylbxpr/L30PWfnNzMdOK99FjG2qkhhDlUgLGEIEKFmv4X1Wxfb7Q/R9sv/vr/fepnXPosYW9X7nrLmUAXCEoYAEWp2HShe8+J1sZ94vRykBxpmn0WMrYo9UApzqAJhCUOAqHMPNMh1gjDA7yZ57bOIsdX1OlDRc6gCYQlDgHA/kPuB3A8EljAEiMq4ACyLv4hxsLNqAAAAAElFTkSuQmCC"
SPRITE_DATA["trucker_l__glass"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA+ElEQVR42mMUl5RnwAYOyPEwkAIcHn0hqIaJgY5g+FrGuFBNAc4xE+SmiqG44m80zqgCWMo+/0fwPiPC+uTkRKwaqvoWjQbjAOczXGWjMONnOHvbpDyS4m/v/b+jcTYAcZZsiL2cTEsKwypunjt/NJ8NQJytVMDe7tj17C2c7SYlTFDN3F/so3FGwzh7sKYBznnQu5rseMKlJvzBl9E4o3IbBLlMw5XPRoNx8JaNyWw/qW4Bcjk5GmfUyWfInEP+c6hi6O3V2aP5jE5xRmp8qIZOHQ3GAY6zdw8vkaSZVPWjcUad+izKSokkDcj9ZWdFZpLUj8YZVQAAwZBFkfcOf9YAAAAASUVORK5CYII="
SPRITE_DATA["trucker_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA5UlEQVR42mMUl5RnIAQOyPEwkAIcHn3BKs7EQEcwfC1jxBVnpMYTLnDq/dfROKMuYMEl0cz8naDmtqI4rOLmufNH89kAxBmp8eSVNwmJxzsaZwNQNiKDk5MTsYrPmrcKq/jc819H42wA4iyZ7Sec7SYljFXNrmdvCaoJf/BlNM5oGGcrFXjIjhtcahSKQ0fjbIDrM1IBcntkNM6on8+Qy0Nqgbm/2EfjjIb5DDl8VUOnUseG1dmjcTbAZeNtpDggNV5H44y2cfbu4SWCmolRMxpntK3PnBWZCWrYe/8vSepH44zqAAAAbTheXXgJ+QAAAABJRU5ErkJggg=="
SPRITE_DATA["robber_l__glass"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA60lEQVR42mMUl5RnwAaUFVUZSAF3798mqIaJgY5g+FrGgiuerl49R5JB2tpGBONvNM6oH2fLimyQeDYkGWSeO380n9EHMHJz88I5z58/hbMlJaVJMoiHT2g0zugUZ8j12cnJiWTnrdYg7HFcve7paJzRMM6MDc3h7FOnDhHU3BGuNBqMA1CfkRpPyODS3Tdwtp6yCJydnCUAZ8+d9mE0zkbz2Wi7kQKAK5+N1mf0y2fI/bNbt64Q1MzMyj4ajIM0nyHHDa54JSb+RuOMOvnMysqF7DggNf5G44z6fWpS+8hfPr0jSe9onFEFAACeFzyoWU0IJAAAAABJRU5ErkJggg=="
SPRITE_DATA["robber_l_2__glass"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA3ElEQVR42mMUl5RnwAaUFVUZSAF3798mqIaJgY5g+FrGgiuerl49R5JB2tpGBONvNM6oH2fLimyQeDYkGWSeO380n9EHMHJz88I5z58/hbMlJaVJMoiHT2g0zugUZ8j12cnJiWTnrdYg7HFcve7paJzRMM6MDc3h7FOnDhHU3BGuNBqMA1CfkRpPyODS3Tdwtp6yCJydnCUAZ8+d9mE0zkbz2Wi7kQKAK5+N1mf0y2fI/bNbt64Q1MzMyj4ajKOWjVpGYj7DNSaCK8+N5rOBj7Mvn95RvR89GmdUBwCS7TaXsPjKiwAAAABJRU5ErkJggg=="
SPRITE_DATA["robber_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAABCElEQVR42mMUl5RnIASUFVUZSAF379/GKs7EQEcwfC1jISaerl49R5Kh2tpGWONvNM5oG2fIYX1xbh7ZFpjnjsYZlQEjMWXjl0/vSDL0+fOncLakpPRonNEwn7UGSWNVVL0OwT45OZGgoe929cHZPHxCo3FG5Xw2J9uKJA0VK+8RVGNmZgdnnz1/cjTOaJjPkrME4Oy50z7A2ZfuviHJ0FOnDmGNv9E4o36cIccTMtBTFoGzl535NJrPBjjOqtc9JVifkZrPRl4wDlw+Q44/SsCHD+9G42wA+mfI4O/vn3C2mpoO1j4csprRfDYw/TNi4onUOB6NM9rGGa5+NHJ/i9Q++GicUQUAAIfjVjr3GpnYAAAAAElFTkSuQmCC"
SPRITE_DATA["robber_r_2__glass"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAA0CAIAAABttA1UAAAA8klEQVR42mMUl5RnIASUFVUZSAF379/GKs7EQEcwfC1jISaerl49R5Kh2tpGWONvNM5oG2fIYX1xbh7ZFpjnjsYZlQEjMWXjl0/vSDL0+fOncLakpPRonNEwn7UGSWNVVL0OwT45OZGgoe929cHZPHxCo3FG5Xw2J9uKJA0VK+8RVGNmZgdnnz1/cjTOaJjPkrME4Oy50z7A2ZfuviHJ0FOnDmGNv9E4o36cIccTMtBTFoGzl535NJrPBjjOqtc9JVifkZrPRl4wDlw+Q44/SsCHD+9G42zUslHLiOhTkwrU1HRGx64GUZ+akv71aP+M6gAABixDzYFH2E8AAAAASUVORK5CYII="
SPRITE_DATA["tree__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABnUlEQVR42u2bMW7CQBBFcZQaWSlAKIqQkiIVkVJxAZQD5ABcIDWn4Bapoxwg4g4pUqUIEiUNghvQOVswYkbrEWP7/WplLcZP/l8zu7aL4Wjc89TL++zk8a/5yvV/r3otFWBNU5GTscfFfTUeT/7Hm5/1yfnSHOn473LNHQOsExmTapEmS5r5GqXn1NRArAhY9IxJNUojTY2y5kqSlDesCFgQXXtkpq451jqJFQGLXse811fW2mX9bbp+w4qARc+YRvu/fTUuH8raL046f3o81fZzhxUBC5exp7fnsz7W5Mc7b9ZMYkXAoq/HLpWTnPqWjrEiYFEyZs2Spl5pejxN76fJv3ROrAhYxDqmyU9OP6nJlbUvxYqANXXPw1qLPHo/q9hXBKwN6zGPXHHHAOv6ex6RJb3TiBUBi17H6urfcnrOnGvAioBFz1j6PLdc2PYApf10j3UXVgSszd+2DF9vXNdsfNsCWNczJml6W1Tju0H/7PyP7wN3DDDAAAMMMMAAAwwwwAADDDDAAAMMMMAAAwwwwAADDDDAAAOs+ToCtPunNPMkggwAAAAASUVORK5CYII="
SPRITE_DATA["tree_2__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABoUlEQVR42u2bMW4CMRBF2Sh1tEoBQlGEBEUq6lwgygE4QG6xp8gtUiMOgLgDBRUFK6WkQZsbpFtcMGJGa6Px8qayVl7jJ/+vGZt1MRpPBreKz5+Pi8/XX5vov/Uw6GkAllsUsTz2Vk3b9mR+bv/u6ov9pT7S8/13zYoBdhcek3KRxkua/poIx5RyIFIELCePSTlKE5ocZfWVFKHfkCJgTuLR+oLVM7H6WPMkUgTMex5Lvb+y5i7ru0gRsJw8ponm0LTtclZGn6g0fvgcKQLmsVYcLZ6vajeFZ6whzUGaM1IEzPt+zIOvrDktbCNFwLx4zOolTX7T1HWaek/jf2lMpAiYxzym8U+XelLjK804Gk8iRcA8nnmE5xzWXJSi9rNG+C0IUgQs1/1YCl+xYoBxdu83pO8YkSJg3vNYrPqtS83ZZQ5IETDvHjuuTmd9V7YzQOk8PcW+CykC1ue7LeH/1yn2bNb7LEgRsD7fHwvj/aVo26/Dp6v9l9s/VgwwwAADDDDAAAMMMMAAAwwwwAADDDDAAAMMMMAAAwwwwAADLP/4B2JWn6czFSqLAAAAAElFTkSuQmCC"
SPRITE_DATA["tree_m__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABsUlEQVR42u2bPWoCURSFR0kfO7ESTJEqAfcQsgLrbMDaVbiLLCCklmzAJiBWFhGCWGghkg3ETm8xl7nXN6Pvjd+phsebn485h3vf/DTanW5WpV7fX3LHJ29flZ63mdVUgKWmRkjGHke943b36bT9O18WjktpcxbjJXcMsJvImKxFWk4sklmSsmTPWwOxImCxZ0zr8SzZsGRMq3UWWWodVgQsEt15PR2SpbJ6SKwIWKoZk+sri6ctWQrpJ0095CjLrWlYEbAYM7b/2edOaj20lDnnZ0nLz+zzO/e83rqKFQGLZT32POwXerpqydxarkGbL8exImCx1DHN017fX1KW68GKgMXeK+r9oS8DIcf05lzOwYqAxf5cMaR/s+xbVv3U5mNFwGJ8PyafK1a9pgo5pjbOc0XAUn0/dq28eWsgVgQspe88QmraJcV3HoDVrY5ZapS3xwu5BqwIWKoZk/XBW9O8ubJkRu67+dhhRcBu7t+WstZvUpYsYUXA6pwxTYP+feGc1fbvuD1d/3PHAAMMMMAAAwwwwAADDDDAAAMMMMAAAwwwwAADDDDAAAMMMMDS1wEphbQpDsLb7wAAAABJRU5ErkJggg=="
SPRITE_DATA["tree_2_m__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEgAAABoCAIAAADdIyEmAAABt0lEQVR42u2bMU4CQRSGB2MPnaEigcKKwjsYT0DtLTiFt/AAhpp4ARoSY2UhiSEUWhjiBbRbnsm+7BtmFt+O36smwyy7X/b/87/Zhd7FcBRy1839de388vYxnKrOQqEFWNeqF+uxy/m4Go+mh/Hb86ZxXpa25uVuwx0D7F94TGaR5hNLSS/JsngvJQORImAePab1eBZvWDymZZ2lYrMOKQLmpM7b9lKuHpI7BlhXPSb3VxZNW7yU0k+aesh5aMw0pAiYF4/tX/e1Hwwmg2r8e83xXtL887RY1543JVeRImAee0VN39r8X5X0vMxhOY8UAfPiMc0/Uq/ePGa5HqQImMcc03yl9ZMWD6R8Z6zP5RqkCJj354qx+pbrLcfmyk9tPVIELDh8Pyb3Nil7pFy9pSUD5bx8xogUAfOeY214I9e+i/0YYCX8liol005ZvB8DrLQcs2RUbI+Xcg1IEbCuekzmQ2ymxfrK4hl57PvDJ1IErNj/trTRT2oes3gJKQJWsse0ml31G9dsP76q8Wr3zR0DDDDAAAMMMMAAAwwwwAADDDDAAAMMMMAAAwwwwAADDDDAAOt+/QB/8LEgaDFFeQAAAABJRU5ErkJggg=="
SPRITE_DATA["warehouse__glass"] := "iVBORw0KGgoAAAANSUhEUgAAALAAAAB4CAIAAADdbu/QAAAB/UlEQVR42u3cMUoDQRSA4RcR65DGtfIsYsDOIniCIF7ABBuxF8kFRHICSW8hNpKzpJLUVrZ22dFsNjP7fZ2gBtaft4P7kt7xyWmU6PzsotHf//7xVuR1OwgQBIKgll6OZ4imzwddPmeYEAgCQZDrGSKX80Gp5wwTAkEgCPbxDNG180GO5wwTAkEgCHZ9hnA+KOOcYUIgCATBNs8QzgfdOWeYEAgCQVD3DDEcXroKmBAIAkHwr/9DTG/vXJEOepo9mhC4ZSAIUh3+/mK1Wm2+3xy9uGoZmX5fmxC4ZSAIGj9DVFW1+Se+XLSc1PqbmhAIAkEgCASBIBAEsfv/Q9QxG9y7aiYEgkAQkLwPgQmBIBAE/GUfYj5/3soLj8c3Sd+/WLxmfaFHo6uk72/rOpsQCAJBIAgEgSAQBLFH+xBt6fcH/lomBIJAENiHSH6t9TrvN5W2tWuS+romBIJAEDT2+RDRzucWRMc+pyF8PgRuGQiCwp5lpO7ohWcZsYtdSBMCQSAI7ENEkc8yTAgEgSCwD0FktA9hQiAIBEFp+xDRsWcZuex/mBAIAkHgWQYmBIJAEAgCQSAIBEHYh4guPsuwD4FbBoLAPkQ7lsvPsA9hQiAIBIEgEASCQBCEncrwLMOEQBAIAvsQ4X0ZYR8CBIEg2KA3mTy4CpgQCAJBkOoHx39dBuYH2zgAAAAASUVORK5CYII="
SPRITE_DATA["warehouse_lit__glass"] := "iVBORw0KGgoAAAANSUhEUgAAALAAAAB4CAIAAADdbu/QAAAB/UlEQVR42u3cMUoDQRSA4RcR62BjrDyLGBBBLIJH8AZJsBF7kdzAI0gqQSzERnKWVJLaytYuO5rNZma+rxPUwPrzdnBf0js6PokSnZ2et/r73z/eirxuewGCQBA00svxDNH2+aDmc4YJgSAQBLmeIXI5H5R6zjAhEASCYBfPELWdD3I8Z5gQCAJBsO0zhPNBGecMEwJBIAg2eYZwPqjnnGFCIAgEQdMzxHB45SpgQiAIBMG//g8xHd+6IhV6nD2YELhlIAhS7f/+Yrlcrr/fHDy5ahmZft+YELhlIAhaP0MMBoP1P/HlouWk0d/UhEAQCAJBIAgEgSCI7f8foonZ4Z2rZkIgCAQByfsQmBAIAkHAX/YhxhcvG3nh2etl0vfP589ZX+jR6Drp+7u6ziYEgkAQCAJBIAgEQezQPkRX+v1Dfy0TAkEgCOxDJL/WapX3m0q72jVJfV0TAkEgCFr7fIjo5nMLorLPaQifD4FbBoKgtPd2Ju7ohWcZsY1dSBMCQSAI7ENEkc8yTAgEgSCwD0FktA9hQiAIBEFp+xBR2bOMXPY/TAgEgSDwLAMTAkEgCASBIBAEgiDsQ0SNzzLsQ+CWgSCwD9GNxeIz7EOYEAgCQSAIBIEgEARhpzI8yzAhEASCwD5EeF9G2IcAQSAI1uhNJveuAiYEgkAQpPoB5jNd0rXzGwQAAAAASUVORK5CYII="
SPRITE_DATA["smoke__glass"] := "iVBORw0KGgoAAAANSUhEUgAAACQAAAAYCAIAAAAd2sgZAAAAg0lEQVR42mMUl5RnwAbWrl6LVTw4NJiBXMDEQEcwfC1jRI4z5Hi6du0GVg1aWhpY44+YOB6NM+rE2ZEjZwjGEy6AHH/ExPFonFEFsOAK6ytXrsDZOjo6WNUQo3e0bKRt2djc2Ep2/OFSU1tfPRpnNIwzZBAeGolVfOXq5SSpGc1nVAcAj3YvQoIKkgcAAAAASUVORK5CYII="
SPRITE_DATA["pee_a_1__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAACzUlEQVR42u2cPUscURSGZ41ooQmrgh8JiVERK4OLoNgJhv0BAWMXMIKNaKeF/gNFCyVgYRDsgmJpsbhgm0ICSRVCjKYISvAjrE0CQbuZK8x1znXmunv1eau7y9lhfHnPw7l31k01NDV7NpVdexn6fu7NtueyyjyEcRjngFJxGNcx2eqvmzuD9cGXvdB6XY3u/a9zeySOVkUYZ51xullMwjJJvUTqNUthBiRxGIdxbjNON6NJJJnRTLmmU7F4R+IwDuOcULkNZiVVYzonkjhaFePQdXOc7fM109nN9LO3eX5H4jAO49xmnERn38/8dbotnfjN6a6vvq/qaPOExNGqGIeuMO7FWCaSIxJ+2eadKRNt847EYRzGeU6fxxWLU3HmO3V95ME4WhXjkFduyjLJvCbZY0r2nhL+Fmt+JHEYh3HuzXESXsThi4RrpvtiEkerYhzybvDMwXQWs7H3NBXPVWlVjENxz+NscI3E0aoI44r5fw6lLMnstvOs2uia/T/PSRytinF3fI5Lav8YZ89reg+zD1P+uqem6sb3rDJRxzsSR6tinNuMU79flp40ewaq+z6H7XO3qcJF8KIQsOnj0nBo/fTCGomjVTGO3x3RquFVrdUzu6SeIdSlCv56a3HCiHf5H/9JHK2KcfeUcTr1Pgn2jE/rH0XWb3z6Y/WPHMmE71tH374Ov//xVRJHq2LcPfrdERf14bnynOE0WOZ+Hfvr/fn1cCZW/PXX7/9VkjhaFeNgXElIPXdT+aVyLfu4LvSzupqsUjO0f07iaFWMg3FWdLg7HFnT2L0aPseROFoV42BcibNM5ZfkszN9y5Hzmk76mkoSR6tiHIyLxTUJyyRzXPvgSiL39m19jMTRqhgH45yUyq/2wXckjlbFOBhnRXFmN51ODj5brSdxtCrGwbjb1kDLg+DF7+i9al5Zd+nqlWuq3wcmcbQqxjmhS7SOAJLGdx2tAAAAAElFTkSuQmCC"
SPRITE_DATA["pee_a_1_m__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC1UlEQVR42u2bu0tcQRjFx0SsErJo4aOILyRVQLGwDRgsUgYlnSBaCDEWgfVPSCM2ShrRCHYqSGpRSBtBxaQK4voiYhJcJdHCQrTb+63M5M7szr3cdX+nmh2+++DwncOZmbsVtfWNqpTRM/9SO7/Svxrpcx8oAHEQVwKoSLLHPUu35MaNz4PxwfdM6LyEqebHeIaOQ6oQh8fFmsVMPmUD6WUSNt7nmgHpOKQKcXhcIWtMG2+y8ThT1rOBTdaj45AqxJUEKpPwEr68zNcalo5DqhCHx6ki99dsPMXGy4pZz1qtYdNKm+noOKQKcXjcXZzvnmvnU60pQ03Gezbc/rypfa5rrqTjkCrEKfbjlFK1r6tDPSVOb7V5B1O9nKfjkCrEkeP+5ymuvhMnbN6HjkOqEIfHFZKPXD2omHu6+qysoeOQKsThcVGtH22u9ZUfTfV0HFKFOMV+nDKfq0btib5ypZznXBWpQhw5LokZ0HXfjf04pApx5ZXjvjx95HTTF4cXkWa6OMH/HJAqxN3PHOfqa6Zr188uc+OxfzdeMprrGtPXd3x0HFKFuPuT47qbH4Ze/OF9v3a+692cKnSfzteZgKtnmfbd6DikCnHltR9n8rVXo5Pi12Mv68FUOuXlWzYTfi1ng7HK0nFIFeLKdD/u69SAdn7606J2fnbrMtKX7u14Elpz9Ptv8P4/b+g4pApx5Lg8DFZd5cb7E0v6ouMg+/Q01ATjpmA/7s3+BR0HIA7iEuFxC03ynCEYrxyf6r1MjE01MgO67tPRcUgVQFzSv4+TvnayMRBaX9c5R8chVQBxkXiczGImuNacbAw7+ZfJB5PmfXQcxEGcKukzh7a+j14esLP01st9pPeNDC0rzhyQKsSBKNaq0rN8+SAdB3EA4uL2uOzBt9CLbWp8Qa5Vbb4doeOQKsSBux6X99+GPzPaC9bEuN1Qkwdxz7W9azoOqQKIixO3FlMNW6GhzuUAAAAASUVORK5CYII="
SPRITE_DATA["pee_a_2__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC0UlEQVR42u2czUsVYRTG59ZFF31wVdA01D6QVoEiFO0E5f4BgrULNGgTtbNF/QdKLRLBRSG4E6NlC1Fw60IEXUVo2kISSY3rJkFqN3OCeZvzOvOOM+PvWZ07nHl578NzHs77cW+ppbXTSwvVmYHQ5/OPF7y84YIHIA7icoBSUh53Z/SWH3feDeLt9c3QfFOO6fmX8U0UR6lCHHDucaZeTONlmnwN5Jhn1QOiOIiDuOJ4nKlH00DTo9n6mglp+h2KgziIywXKti/YelZSObZ9IoqjVCEO/K+Pc72/Ztu72b7rev8OxUEcxBXH4zQ43Dj048rtSuITNY0vn0vsftpHcZQqxIFyy2BjpHe48CxbmOag8TsUR6lCHPtxWk/JAkz+K+Ndjz6OUoU44JVtvUzT32nWlXH6ryz0mygO4iAuf32cxi/i+IvG1zTjpLkmRXEQB3FeYc4c5DmDbS/mYu1pizR/C4HiIA7iirkf58LXUBylCiAu63dHzgqa3m2p47LVmH3fj1AcpQpxBe/jklo/xlnz2s5h7ErJj+81XDr1nKUnmvwOxVGqEJdvj5N3aCujdmegpvscrvfdXtb+BB9qgTctTwyH5r96O4PiKFWI4zf5Rsj7wy727JI6Q2gq1fz487sXVn63+O0ExVGqEMf/x/2D+9eDNWN789XI/I+rv5x+ySc94evWpyMPw+f/fBrFUaoQd07/dyQvmL0hzhkOgnB+56cfb72ZC/fEut9+/OG4HsVRqhCHx2UCct9N+pf0tWpbU+i7ppyqyHm0dYTiKFWIw+Oc4MfKcGTOtd7p8D4OxVGqEIfHZdzLpH9p3n39YCqyXzPBnFOP4ihViMPjYvmaxss0fVzX0PtE5vZ17hmKo1QhDo/LJaR/dQ1NojhKFeLwOCeI07uZsL+95jQfxVGqEIfHpY3+mxeDD3vRa9VFEXeb8sWY8j4wiqNUIS4X+AvrfPs4HrrAQwAAAABJRU5ErkJggg=="
SPRITE_DATA["pee_a_2_m__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC10lEQVR42u2bu0sdQRjFRw2pDF5IobGIL8QqYLBIG4hYWCekEyQWgo9CuP4JacRGsZFEIV0iiLUopE3ABE0VgtcXig+8itEihWh397thxp1xZ9e919+pxuHbvcvhnMM3DytqnzSoUkPXp07t/GLPUmLfUKkAxEFcCaAibRnXlm0ujBueBeOtX7nQeQlTze+xHIrDqhBHxiXai5lyygYyyyRssi9KD4jisCrEkXG2a0ybbLLJOFOvZwPXXg/FYVWIKwk8uKsf9pVlvtawKA6rQhwZpyLur9lkik2WRVnPWq1hsyq0p0NxWBXiyDillDpdP9XOZ1oyhpqc995wdeGH9nej9JUoDqtCHBl3U67ZzN8VZObKPlTOozisCnFk3E35JfMibRln8z0oDqtCHBlnm2um9axNBkV5p2vOyhoUh1UhjozzmS+y3uZZX/2jqR7FYVWIU9yPU+Yz1rgz0VdfKeflGSuKw6oQRx+Xlh4wjjMQFIdVIa58+rivT6udXvpy+zzWni5JcD8Oq0JcefZxrrlmevb7yUVhPPr3ykuP5rrG9HWnD8VhVYgrnz7uVVNV6MPvR3q08y+GZtVt9+l8nQm4ZpZp3w3FYVWIu1/7caZc6x6eEH898rIezGQzXu6ymXAwnw/GKo/isCrE3dP9uG+Tvdr56Zkv2vmPPy9i/ejXz2tCa3YOz4Lv371CcVgV4ujjivDu4b/CeHN8Tl+0F/Q+XfWPg3FjsB/3dvMcxQGIg7hUZNznRnnOEIwX9471WSbGphrZA7ru06E4rAogLu3342Su7a/0htbXdcyiOKwKIC6WjJO9mAmuNfsr/U75ZcrBtGUfioM4iFMlfebQ+mbKyw/8mRvw8h6ZfYN984ozB6wKcSCOtarMLF85iOIgDkBc0hmX31oLfdimxhfkWtXm7giKw6oQB/7PuKL/bTj6oH1gWYzbDTVFEO9c3rhEcVgVQFySuAbuFApSnYLhSQAAAABJRU5ErkJggg=="
SPRITE_DATA["pee_b_1__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC6ElEQVR42u2cz0tUURTH35jkopIpodFC7Qfmqh8i5KJNUMw6Am0XWNBGameL/oTEFoo7ZcBdGNGqhWS0cdEiolpVZFoQDZEZ46YganffCd7p3TvvXWdufr6rM48zl+uX7/lyzr3PKZS6eiOfKM+fT3y+ePlRFDJaIgBxEBcAClk8rn/8iIl7j8fx2quVxHwtR3v+emIFxVGqAOK8e5zWi9l4mU2+DeSazdADojiIg7iwPU7r0Wxg06O5+pqGRvkdioM4iAsCrT48K68c1z4RxVGqEAf+1cf5Pl9z7d1cv7uV53coDuIgLmyPs8HGuw0TF48Wc9+ctr58LlG9v47iKFWIA3953ImxgVQfsfEv337n6om+/Q7FQRzERUGfxzXKp7L0dzKuRngcpQpxIGp19TKbfs1mxrSZPW38t1H9I4qDOIgLr4+z8Yss/mLja65zMYqjVCEORHXcObj2Yj5mT1dwr0qpQhzIeh7nw9dQHKUKIK6R/+fQzLDp3Z707HZa8+yHTRRHqULcf97H5TU/Zpl5Xfdwe0/BxKf37qp7z9ITNb9DcZQqxIXtcfL9suK42x2o9j6H73O3m7Xf8Yda7E1Pp0cT82/dmUdxlCrE8bsjKkoX93k9s8vrDqGjUDPxw6kbTn639P4XiqNUIW6bepyGoYPxzNi9vz01/97z717/yKsDyXPrtSsjyfu/XkFxlCrEbaPfHQkRdw+Je4Zvcbj46auJVycXkj1x5w8Tz/1sQ3GUKsThcU0Bee4m/Uv6WvlAR+J3tZyyyLm0uoniKFWIw+O84MWDMyYudR8zcfXjGxOfvFBJ7uNQHKUKcXhck+Dzs1HFv5ZF1nKqD06NPE7t1zToOW0ojlKFODwuU4/WOVipex3pg33Ds7ns7e3CGIqjVCEOj8sEOXtqPZoPSP/qG55BcZQqxOFxXpCld9OwvvbSaz6Ko1QhDo/bapw7vCP+8CV9Vl0S8SktX6wp3wdGcZQqxAWBP7P4CFBUcHKTAAAAAElFTkSuQmCC"
SPRITE_DATA["pee_b_1_m__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC7klEQVR42u2cP0hVURzHjxlNhY8aXgmlKdYUFQ0NLmHh4BSitAnhKDkIrz2ClmgpWiIT3EyQN0uCi4MOxUsXjZ6aKJj4lNKhIWy79/fknO457517uc/3+U4/D+f+4cvv++V7zrnPhuylFlXL6B5/oB2fHvgU63NPKQBxEFcDaEizx13PtQV1y42wXl8sRo5LmOYsvyzScUgV4vC4RLOYyadsIL1Mwsb7XDMgHYdUIQ6Pq2SNaeNNNh5nyno2sMl6dBxShbiawOk0vIQvL/O1hqXjkCrE4XGqyv01G0+x8bJq1rNWa9ic0mY6Og6pQhwedxz73/e145n2jGFO0Xs2LOQ/a5/rmivpOKQKcYr9OKVUtvd8pKck6a0272CaL8fpOKQKceS4/3mKq+8kCZv3oeOQKsThcZXkI1cPquaerj4r59BxSBXi8Li41o821/rKj6b5dBxShTjFfpwyn6vG7Ym+cqUc51wVqUIcOS6NGdB13439OKQKcfWV42avnHW66b0fB7FmuiTB7xyQKsSdzBzn6mumaxf2DoP66e8jLxnNdY3p6zs+Og6pQtzJyXH3rzZGXvxiZEA7fvfJmKp0n87XmYCrZ5n23eg4pApx9bUfZ/K1nuHX4q9zXtaDmVzGy7dsJmxPlcJaleg4pApxdbofN//msXb83YeP2vHRL4exvnTf7abIORs/f4Xvv3lExyFViCPHlWHwzJ+gXns1qZ+0FWaf7uYLYd0a7sc9Wjug4wDEQVwqPG6iVZ4zhPX01q7ey0RtmiMzoOs+HR2HVAHEpf37OOlrhXxnUGcvXwvq7Y2VoL75cI6OQ6oA4mLxOJnFTHCdU8h3GfxrzvC/j/Q+ePHOGB2HVCEOKF9nDh39b7084NvkkJf7SO97/mxJceaAVCEOxLFWlZ7lywdtIDOdUkt0HFKFOFCVx5XWv0ZebDPHF+Ra1ebbEToOqUIcOO5xZb9t2HmvvWBG1LcMc8og7jmz+peOQ6oA4pLEP2x4Ek4SJd5CAAAAAElFTkSuQmCC"
SPRITE_DATA["pee_b_2__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC6klEQVR42u2cvWsUURTFZ3UxhUZWA64aYvwgWomKoIWNENlahCSdEAUb0S4W+RMULRLslIV0EhEri2DEJkUKEU0VxZhEEBcxRjaNgmj35gbmOu9l5k1mxt+p7g53Hm8P5x7u+9it1Pf1BlmhMXEh8vnU5edB0bAlABAHcQVAJS2POzZy2MS9x8N4aW4hMl/L0Z7P31lAcZQqxAHvHqf1YjZeZpNvAznmZvWAKA7iIK48Hqf1aDaw6dFcfU1Dln6H4iAO4gqBqusLrp6VVo5rn4jiKFWIA//q43zvr7n2bq7v+t6/Q3EQB3Hl8TgbrH5YNXHtSC31iWrjy+cSrScrKI5ShThQrV/aHesdPjzLFdocbPwOxVGqEMd+nK2n5AGa/8q4FdDHUaoQB4Kqq5fZ9Hc268ok/Vce+k0UB3EQV7w+zsYvkviLja/ZjJPlmhTFQRzEBaU5c5DnDK69mI+1pyuy/C0EioM4iCvnfpwPX0NxlCqAuLzfHdks2PRuLw/scBrz/PIaiqNUIa7kfVxa68cka17XOdzurJj4zK7tG56z9ETN71AcpQpxxfY4eYe2NuJ2Bqrd5/C973ar/Sf80A69aXZ8ODJ/9N4EiqNUIY7f5KuQ94d97NmldYbQVWmb+NnYTSe/m/74G8VRqhDH/8etw9nucM3Ys2dnbP7j1z+8fsmrp6LXrdeuDEbP/0YTxVGqEPef/u9IUfDooDhn+B6GU5+/mXjx7mS0J277aeKHvzpQHKUKcXhcLiD33aR/SV9r7O+KfFfLaYicocU1FEepQhwe5wVvnp4zcb3nqIlbn96Z+MTFZnQfh+IoVYjD43KCL6+GFf+aEVkzsT44Nvgitl/ToOd0oDhKFeLwuEQ92t7TzQ2PI32wb+BBKnN7P3kdxVGqEIfHJYJce2o9mg9I/+obuI/iKFWIw+O8IEnvpmFl6a3XfBRHqUIcHpc1+g9tDT98jV+rTov4pJYvxpT3gVEcpQpxhcBf6uYDBbPJYZAAAAAASUVORK5CYII="
SPRITE_DATA["pee_b_2_m__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAIAAACSfiL2AAAC8UlEQVR42u2cP0hVURzHjxlNiQ8arKA0o5rCoqGhJSwcnBoUNyEapYbgtUvQIi1FS1RCmwryZlFocdDBeOqS0VMTBYue4p+hIWy79/fiHO/vds993vf8fKefh3P/8OX7/fI759xnQ8u5VlNr6Pp43zo+0T9ZtXc4YQDEQVwNoCFrGXct3x7UrdfDenWhFDku4ZrzZaiE4rAqxJFxVe3FXDmlgcwyCU32JekBURxWhTgyTrvG1GSTJuNcvZ4GcXs9FIdVIa4mcPKoHuwry3ytYVEcVoU4Ms4k3F/TZIomy5KsZ1Vr2LyJ7OlQHFaFODLOGGO2v21bx3OXc445Je+9YbEwZ31ukr4SxWFViCPjDss1zfhRQWau7EPlOIrDqhBHxh2WXzIvspZxmvdBcVgV4sg4ba651rOaDEpyz7g5K+egOKwKcWScz3yR8zXX+uofXfNRHFaFOMP3ccZ9xpp2JvrqK+W4PGNFcVgV4ujjstIDpnEGguKwKsTVTx/36eLpWDe9+30v1Z6umuD7OKwKcfXZx8XNNde1s1v7Qf1s98BLjxZ3jenrmz4Uh1Uhrn76uHuXGiMvfvG03zp++/Gw+d99Ol9nAnEzy7XvhuKwKsQdr/04V651P3kl/mrysh7M5XNevmVzYXO8HNamjOKwKsQd0/24mdcPreNvP4xax99/3k/1pXtuNkfOWfuxE77/+gGKw6oQRx9XgUenfgf1yssx+6SNsPfpOn8mrNvC/bi+lT0UByAO4jKRcSNt8pwhrCc2ftmzTNSuObIHjLtPh+KwKoC4rH8fJ3OtWLgT1C0Xrgb15tpSUHc8mEZxWBVAXCoZJ3sxF+LOKRY6Hfk17fg/SPYcPHtrGMVhVYgDxteZw5XeN14e8HVswMt9ZPY9H1w0nDlgVYgDaaxVZWb5ykENZE9nzCKKw6oQBxJlXHl1PvJizRxfkGtVzbcjKA6rQhz4N+Mqftvw8531gilR33DMqYC459TyHxSHVQHEVRN/AURID0Wo6TBBAAAAAElFTkSuQmCC"
SPRITE_DATA["piggy2__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAFgAAAA4CAIAAAD2A6g5AAABl0lEQVR42u2bsUpDMRSGc0VcnEREi4OKo+gD6CZKH8HN0llB14Kj4ODiEwgugqtOBREcBSdFXEQLRSz4Bi66NUc4l5xoLm3g+6f0Nk24Hyc/J8lpMV2bczGqj9X67cP6ltrnoH0RHKf99dFv966X1D4zG0/qvPK3qTTiECAAoWi0ikHPLs/9h5tHtc/accu3Nztqn8Vi3I+57/s3To6CvkNEAAIQSVT8J4/45QUWlfhFKknviPULIgIQgPi7R5T6wsqCbz+8DdwjYv1CvhcRAQhA6HsNuU5K9w4iz5eanZhUn7/f3g/8xSx7E3meQkQAAhB6HvF9dRfu9dLTn68vD1XuYFH3+dVpZ6tEBCAAoXvE6eq2+kWztRP2iAwlcwryCJYGICrIIzqfvj0/lbVHEBGAAET4PKKxuxd1BpGjLzhDjQYRAQhAxN1rWGqlcpE8dyi74yAiAAGINHefufiFxReICEAAotoaKotfWOqyLYqdixoqlgYg3NDWYlv2/7F+REQAAhB55BGxazjV/6+qnouIAAQgVP0AyCdyh3wEA44AAAAASUVORK5CYII="
SPRITE_DATA["piggy2_b__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAFgAAAA4CAIAAAD2A6g5AAABjklEQVR42u2bv0oDQRCH90RsrEREg4UJlqIPoJ0oeQQ7g3UE0wYsBQsbn0CwEWy1CohgKVgpYiMaEDHgG9holx1hjp3VOy4L36/a3E32uI/ZH7N/LputLbgYNSdqw/ZBc0uN2e+dB/vpfX0M24OrJTVmbuNRfa78b1EacwgQgAAEIAABiEiNl9Hp6cWZ/3H9oMasHXV9e7Ovxixmk77Pjo9vHR8GaxMyAhCAKETZf+Yav7zAohy/KErSO2L9gowABCD+7hG5vrDS8O3718o9ItYv5HuREYAAhD7XkOMkd+4g6nyp+alp9fr7zV3lL2aZm8g1VzICEIDQ64jvy9tw1PNAv76+PFK1g0VvTy9O238hIwABCN0jTla31Rs73XbYIxKUrCmoIxgagCihjuh/+nZ9JmmPICMAAYjwekRrdy9qDSJFX3CGc1xkBCAAEbevYTlPmYrkukPeHgcZAQhAFLP3mYpfWHyBjAAEIMo9Q2XxC8u3GxbFPoszVAwNQLiRPYttmf/H+hEZAQhAVKIfs39sOQyh+FoAAAAASUVORK5CYII="
SPRITE_DATA["coin_a__glass"] := "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAIAAABvFaqvAAAAY0lEQVR42mMUl5RngIFNnRwMpAC/8h9wNhMDlcDgM4jx5CJ1OMfMWBkhI5OGYD+ZhVXzqbN3R0IYsaDwcITLxq2X4Gx/b70h4jUahRGO9DI0vUajMMIBcKWdERJGjKNlNkEAAJJGFKrIaY+pAAAAAElFTkSuQmCC"
SPRITE_DATA["coin_b__glass"] := "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAIAAABvFaqvAAAAVklEQVR42mMUl5RnwAY2dXJgFfcr/4FVnImBSmDwGcSIHEbI4WJmrIxVw6mzd7GG1zAOIxZiFG3cegnOlpTgHmnpaNQgKqUjf289rHltJJZHo2U2VgAAvdsSz4/b9lAAAAAASUVORK5CYII="
SPRITE_DATA["bill_b__glass"] := "iVBORw0KGgoAAAANSUhEUgAAACAAAAAQCAIAAAD4YuoOAAAAWElEQVR42mMUl5RngAGPZd4M1AA7orbC2UwMNAZD3wLG+P1ZWCXOn3kLZ3948BKrGgEFcTjb0ER4mAYRzS1gwRXuyGG6H0ccIKvBpXc0Dgjng9GyaMAtAAA+7hdGBLhgegAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_0__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABP0lEQVR42u2bMQ6CMBRAwXgCF+OExngHwuDkwGyiIzNHYnY1cXFhdmI0cTExxht4Bjfs0kBpCwXen2oi0Bf/y2/L158vAs9ErFebxte+Py8jc5h4AwpgXA1f1RkdN2y7RJoB44ozMk/y/FJ5bZadynGaJpXfj+N9Y39IM2BaiKmOJ3V8ON6vwqek0ivx/qI/4nxk/pBmwLRdZ3TqiSy+6aEcz7Jz4/vUqT+kGTBd1hnVemIj6tQf0gyYtp2ps6e37UkYbstxUdyUnivOnzQDpss6Y9sNMURP+GWA6aszptZjwfLxdyN7GlmnkWbAdHkGEEU74/t+28F+BhhggAGmP2sz8axWdh7gwrmZ7LmcNQMztPczttdjOAOMK70zpvoAdOqJah8NaQYM/Wb0mwFDX7NHXzMwI3OG/8+QZiOH+QFN+XZrutQ0/AAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_1__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABKElEQVR42u2bsQrCMBCGU/EJXMSpivgOpYOTQ3EUXJ37SJldBefOTh0FF0HE2cVncGu7hDbttY32uymQhuaH/+OO69WbznwlEcvFqvbZ5+shcoeR+qNAjKvh2TLThI22WcJmiHGFGRMnSXIuPav1MVvH8aH0+Sja1eYHmyGmT2aqcGLLgy1XtvxgM8R0zUyTfGIbn3ifrSf6JJJ/sBliOoixaaONfNIk/xTvY+IHmyGmizwThpvec0sQrLN1ml5q5xxshpg+80wbnGyv73zDkhNshhjXmZGqx/z5LWdD30XqNGyGmKHUZlJBbYYYxCAGMb9TmxV7taZeswt9M9N76TUjZijfZ6TqMZhBDHMAzAEghnkz5s1ghrlmxVwzNoMZxf8z2AwxFeILACR6JGeimhkAAAAASUVORK5CYII="
SPRITE_DATA["clock_2__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABKElEQVR42u2bMQrCMBSGW3F1VZxERBC8QOng5NBZcHXuUTxCZldBHDs79Q5FvIFncCsZGpq0SRr1e1NoG5qf/h9JXl7j2XwR2YjVct257/NVWRnDKPqhQEyoEZsy04cN1yxhM8SEwoyKk6K4tfYV4lK38/zU+nyWHTrzg80QMyQzOpyY8mDKlSk/2AwxvpnpM5+4Dh1+sBliPMRYdcPFfNJn/pHHo+IHmyHGBzM6e3rXnLzzY/N7xdVor4XNEDPkPOM6kmTXeL0sH3wZxHwlM7bWY5Pzpm5v79PObMjjwWaIGTIHkKb7YPf9pvkAbIYYxCAGMeGtzeRcrSofEELeTPVecs2I4XyG8xnEUAdAHQDMUG9GvRk2g5mIumZshhgnzPD/DDb7czEfdsJwBf/b8osAAAAASUVORK5CYII="
SPRITE_DATA["clock_3__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABJElEQVR42u2bMQ6CMBSGwbi6SpyMMSYmLoyEwcmBxcXE1blH8QjMjg7GiTA7cQdjvIFncCMMNFBKoeL3pqa0oX/4v7ymfbjebO60EcvFqvHc1/vZyhpGzoACMbaGq8qMDhumWcJmiLGFGRknaXqrnBvHl7wtxKlyfBQdGvODzRDTJzN1OFHlQZUrVX6wGWK6ZkYnn5iOOvxgM8R0EGPZAxP5RCf/FNcj4webIaaLPBOGO2tzi2rOwWaI6TPPmI4g2Jb2Z9mDL4OYn2Smrf3Y5LzO25v7NG8nvlc6/iOOpf1Xf4/NEMPejL0ZzCAGMYgZ/N6seFYrO2u24dxM9l7OmhHD/Qz3M4ihDoA6AJih3ox6M2wGMw51zdgMMUaY4f8ZbPbnYr4orG4POa0tUQAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_4__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABLElEQVR42u2bMQrCMBSGW3F1cVCcREQQvEDp4OTQWXB1zlE8QmZXQRw7O/UOIt7AM7iVDIY0TdNG+70ptCnNT/+P90he4+lsHjURy8Wq9rPP16ORNQyiPwrEhBqxLTMubPhmCZshJhRmdJzk+dX4rJTncizE0Tg/y/a1+cFmiOmSmSqc2PJgy5UtP9gMMW0z45JPfEcVfrAZYlqIoe6Gj3zikn/U9ej4wWaIaSPPpOku2Nxim3OwGWK6zDO+I0m2X68XxZ0vg5ifZKapemx0WpfjzW1Smw11PdgMMX2szd7iUI7H8kJthhhqM0OonKj86OZgM8SEwoy6V6vba/a9b6Zjo8p72WtGDOcznM8ghj4A+gBghn4z+s2wGcxE9DVjM8R4YYb/Z7BZz8V8AOcHdxDEPSTwAAAAAElFTkSuQmCC"
SPRITE_DATA["clock_5__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABMklEQVR42u2bPwrCMBSHU3F1cVCcREQQvEDp4OTQWXB17lE8QmdXQRw7d+odRLyBZ3ArGQxN2iSN5XtT6B+aH/19vMfrazRfLIWNWK82re99vZ9W9jASAwrEhBqRKTNd2HDNEjZDTCjMqDgpinvjvXl+rddZdm68Pk2PrfnBZojpkxkdTkx5MOXKlB9shhjfzHTJJ65Dhx9shhgPMVadcJFPuuQfeT8qfrAZYnzkmSQ5BJtbTHMONkNMn3nGdcTx/ufxqip5M4j5S2Zs1WOTy7Ze7x6z1mzI+8FmiBlybfbJTvV6mt+ozWCG2qwhZE5c8IPNEOObGblXq+o126rTTPnReS69ZsSEkmfk+qevHprO901shhjmAJgDQAzzZsybwQxzzYK5ZmwGM4L/Z7AZYjTiC1nKeNSX8rm8AAAAAElFTkSuQmCC"
SPRITE_DATA["clock_6__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABMElEQVR42u2bMQ6CQBBFwdjaWGisjDEmJl6AUFhZUJvYWnMUj0Bta2Isqam4gzHewDPYkS2cwALLrvCm2gAb9of/MsOw+PPF0msj1qtN7bmv97OVNYy8HgViXA1fl5kmbJhmCZshxhVmJE7S9F46N0muxTiOz6XXR9GxNj/YDDE2manCiS4Pulzp8oPNENM1M03yiemowg82Q0wHMZZOmMgnTfKPuh6JH2yGmC7yTBgenM0tujkHmyHGZp4xHUGw/3k8zzOeDGL+kpm26rHJZVuMd49ZbTbU9WAzxPS5NvvEp2I8TW7UZjCDGMQgZmC1mdqrlXrNLvTNpPvSa0aMK+8zav1jq4dW5fsmNkOMTWaknCPxwz4AbMbeGY/9ZtgMMexrxmaIscoM/89gs4GL+QIbIHNVGjN+WwAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_7__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABLUlEQVR42u2bMQrCMBSGW3F1cVCcREQQvEDp4OTQWXB17lE8QmdXQRw7d+odRLyBZ3ArGQxtkiZN6/em0DY0P/0/3iN5DeeLZdBGrFcb7bmv97OVNYyCAQVifI1QlRkTNmyzhM0Q4wszMk7y/F47N8uu1ThNz7XPJ8lRmx9shpgumWnCiSoPqlyp8oPNEOOaGZN8Yjua8IPNEOMgxrIbNvKJSf4R1yPjB5shxkWeieODt7lFNedgM8R0mWdsRxTtf14vy4Ivg5heMtNWPTa5bKvx7jHTZkNcDzZDzJBrs096qsbT7EZtBjPUZo44wWaI8YUZca9WttfcpE4TOQks7JvJ3steM2L6ej5jO7dwPoMY+gDoA4AZ+s3oN8NmMENfMzZDjCkz/D+Dzf5czBdg3nkRjblKlgAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_8__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABLElEQVR42u2bsQrCMBCGW/EJHBSnKuLkC5QOTg6dBR2d+0idXQURXJydOgqOIr6Bz+AWMhiaNE1a63fTQRPIT/+PO9JrOBpHQR0xm84r732+HrWcoRd0KBDT1ghNmbFhwzVL2AwxbWFGxcnlcizdm+d7kWfZrnR9mq4r84PNENMkMzqcmPJgypUpP9gMMb6ZsaknrkOHH2yGGA/RVz1wUU9s6o98HhU/2AwxPupMkqxaW1tMaw42Q0yTdcZnxPFS5EVx5c0g5ieZsenH3tlG5NHkLvLFafh1vQ4n8nmwGWK60JvJnAzyA70ZNqM3a5gTbIaYtjAj39Wq7prlvmh7O3vjRKc/5K4ZMXyf4fsMYpgDYA4AZpg3Y94Mm8FMwFwzNkOME2b4fwab/bmYDw9OeGb9nGNmAAAAAElFTkSuQmCC"
SPRITE_DATA["clock_9__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABHElEQVR42u2bMQ6CMBSGi/EMGic0xskLEAYnB2YHR2eOxOwBjIkLsxOjCaMxXsWt6WADpbRU/N7UhDbtH/4vr3k8ovkiFn3EerXpvPb1fvZyhokYUSAm1IhMmbFhwzVL2AwxoTCj46QsL41ri+Isx3l+apyfZYfO/GAzxAzJTBtOTHkw5cqUH2yGGN/M2OQT19GGH2yGGA8x1T1wkU9s8o96Hh0/2AwxPvJMmu6DzS2mOQebIWbIPOMzkmQnx1V1580g5ieZUe9Fx8et8wbxspbj7XX2dU4bTtTzYDPEcDfjboYYxCAGMWO9m6m1Wl2tOYS6mW5fas2I4fsM32cQQx8AfQAwQ78Z/WbYDGYEfc3YDDFOmOH/GWz252I+EDtvZGT/qfAAAAAASUVORK5CYII="
SPRITE_DATA["clock_10__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABJElEQVR42u2bMQ6CMBSGwXgCB40TGuPkDZgdmE1cnTkSs6uJcWR2Ync0xBt4BjfSwZdSSkvR701ERfsl/5fXlGe8WCZRH7VZbzvfW7+evaxhEv1QARNqxabO2Ljh2iViBkwozkielOVVe29RnJvrPD9pP59lh87+EDNghnSmjSemPph6ZeoPMQPGtzM2/cR1tfGHmAHjoabSGy76iU3/Udcj+UPMgPHRZ9J0b9Rb3vnx6+uz4jJ4zyFmwAzZZ6SS3FBd8ukPMQMmFGdM92OqJ6o/yerRXO9uc+33VNVdux5iBsyY9mYhFHszYIABBpjx7M3Us1rprDmEczPpdzlrBobnMzyfAYY5AOYAcIZ5M+bNiBnORMw1EzNgnDjD/2eI2Z/DfACIb3YOk4f6CQAAAABJRU5ErkJggg=="
SPRITE_DATA["clock_11__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAEQAAABECAIAAAC3cQTlAAABJ0lEQVR42u2bMQrCMBSGU/EELuJURZy8gHRwcugsuDrnSJldBefOTt0dpXgDz+BWsoQkbVLT8r0p0ITmh//jvaSv2XKVixCx3ew6r20+7yB7mIkJBWJSjcyXmT5sxGYJmyEmFWZMnFTVw7pWqVs7lvJqnV+W5878YDPE/JMZF058efDlypcfbIaYoZnxzSdfeWnHC3WPulEXfrAZYgaIuemBSz7ROYnBj/5efT8mfrAZYobIM0Vx6nxWMUXs/AMziEkxz/SJ2PkHmyEmRWZCne/z9asd7w9H6/y6flr3g80QM7XaLHZQmyEGMYhBzHhqM/2u1nTXHKpOE4G+2wjumhEz0u8zKdRjMIMY+gDoA0AM/Wb0m8EMfc2CvmZsBjOC/2ewGWIc4ge52noTpGujvwAAAABJRU5ErkJggg=="
SPRITE_DATA["forklift2_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAADu0lEQVR42u2dXUgUURTHr1kPkSIS5keRlhmSUUZtTxpKZBARBIHRQyARQZSfWfYQGr2IktVLhGE+FUZCFhRp+ZEViJZuhrEU6hplkpmS2YuJvd0d6C4zsx8zu/T7PZ2dPc6cnT/nHO49O2tEfGKy+F8pKymXttPZL+32zvaQjXmJgLACwRAMEAwQDMEAweBflpr9g925e0P2w7R3tpJhgGCAYPQwr7jdI9w1MgwQDMEgLHuYluHRj7Z/gNR1aWQYIBggGD0s6LRdHJP2lvQkXf9B17i08yqTUYsMQzBAMLCthxnpW/74B4q+vr6QEsnhcJBhlERAMLChh2nXXoMuf84jLFuT1SesUh5/0eyxRycWlT5TAw+k3XF6g9Lnefcraf8sPKF7LSGSyTBKIiAY2NDDtP1moLFY13/H4UvSXlgebctNqYj8Je3qhSilz/uiOWlvurZC6ZOxPUXaQ2/cPl+LDKMkAoKB/XuJIx+Gpb1+Y6rS53XTBWlvK7hq+w26tdazn5lWN670+VOz2vNiz3Wlz8EDedIuPlPp87XIMEoiIBjY08MeP+nwvNDYpwqPS7ut6b7tN+XHl9/S7ul12u7jEMzDKImAYBDoHrYyNlbXZ2p6WtoNA3O6+4rnWsdMxTAz810Zj/a6ZslqjrNs1pV9SDAPoyQCgkGIrsMmCubVb3TXevFXuyc0LtO9VmbmThGI3+ywctbFPIySCAgGvvewu2fV654jtZ7ZzJ1y7WzG43/yZqZlgXrrhRktQvO7vb0Bv66Vsy7mYZREQDDwfR3mvW+pGbpn4PmtNVWBifRzvfp4izrOiWcZuqesfSSYhwElERAsjHuYkb7lzWf201PdC0TfdgYk0NnsSS/vqHuVkdiE2Kc8+nXim7Bq1mXkObMoMoySCAgGyh5mtm+FGj2XhwJ+TitnXUZmb2QYJREQDHzfS9Qe94arYdLk+skc6cfifI7BH6ycdRmZvZFhlERAMJBEJCX53reC3UuM9C1/Yrjx7opQ/R/notJSEVJ7iW1FZBglERAMFOuwhUX976xXVVUb8KmQdr9rPuCBWhlDd12+uuFr7Jij6jncfu2Lh0LfR2zWDyg3igyjJAKCgc5eYn6N51nayAh1D+jqeintnJwspY/2PP4Q7BjKSszF89bteW56a0qsLf5kGCUREAx8f8bZW8+wkmDHEJNzXnl8l8nzBMOfDKMkAoKBJCI+MdnUGsgIRvYn/VmHWRkDGQYIhmAQfuswbQ8w0kuC0TNCIQYyDBAMwSBk+Quxi23Sb1+g4gAAAABJRU5ErkJggg=="
SPRITE_DATA["forklift2_l__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAADz0lEQVR42u2dTUgUYRjHZ9NuZYj0HalEYAmlBQWlpgl2MAohS4oOGnkKvaRtSGQHQxSpLIKKuoRhFBgeArcv04hQCxOsZVNTSYmMEuzjYFK3d+bwvs3M7uy4q7/f6ZnZZ2be2T/P8+ed11k9y1cmapFKbk6uiNPStoi44UK9Nl9ZoAGCAYIBgiEYIBggWJQTOx9uMjdnT8SO7cmzNiqMlggIBniYkuHhISoMEAwQDA+LegY/fpj1MaxLXk+F0RIBwQAPcwzfuRERb0pZZZrf5x8Xcd7ZRCoMEAzBYJY9rLu7O6IG5630unYtK74VSj4VRksEBIPwetjRF8tEnHlAfkBc4zUR78raKc3ZfXlAxAnp+6U5ySs8ptfStBLX5l59/lDOo7k2J6PCaImAYGDvWaI35oeIr2pN0pzUrUmGrQFpzrvynyLOv2t+rVKtLKw3r/KbmN9TIu5pPmN6nvTii1QYIBiCQQR52K21+rMy75g8p2BfnogDYwFpzp+61fpGeSDoa7mJFd8aCgxSYYBgCAYR5GG3M77oG116+G3sl4iLDhZIY2PO+5od+sE1vdIcK9eaLXzNLfpcrUi/xyuNN6gwQDAEgyheD+u8r7m2ZpYRwo0lxMeLeHLyq61jT7WNGDxM33+i7Lhm9vzQeF0qDBAMwSCy1sM6tUWurZmVHgn+xtLStom4t7fLNP9z8bT8g456Rb48PfUBFQYIhmAQDethbq6Z2UXlW0qvcpHzhY+l+w/X69/nnYpxKoyWCAgG/8dj/N36SH4/zPi79RX5D02PTS2Ue0D/PcV7XWtKnRn0p+umKc995uNX+RkVRksEBAP5PGxD1UvNife6nFozUzE1+shCVqqtYxc39TryhU5lTtjKV3mVMTbmUGG0REAwsLceZve9LufWzILnVUN/VAig8iqVn1FhtERAMDD3MKfe63JqzSwUUo4tNc3x35wI6xdtZQxW/IwKoyUCgoG5h8VW6oaz8ZJmeJaoxyWjem+tnZHPvVQ5cZr+LLGl1Sfi/tfDrnmGKt8pP7M7BpVv8SyRlggIBnKrOplj8J7pKj3uqtJM15la5Rl7jRutqks3iqijp1GRs126943f3t8WVlfXWsjxBn3+cIzByMzfhVQYLREQDGzMw94Ofxfx5iTz93bDnW/kUJ357+rGeOQ+1N7+QsTZ2RlBn98K4RgDFUZLBAQD3cOWZJ+WfpBl80RhyW9/6vgNqzzDTUIZAxVGSwQEA036fthcQjUHsoLx2V2kjYEKoyUCgsHc/z/ORg+w4iVO+Va4x0CF0RIBwUDwD6s0NHIphlTCAAAAAElFTkSuQmCC"
SPRITE_DATA["forklift_empty_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAACvElEQVR42u2cz0sUYRjHZ9MOHTyIiBrCUqIIQqwgnQoMQaF/wOgm4UVEFLG6hCsShEvQuRBPiuJBL4U/2hTxICK6CMJiaBohgomCdBKx2zsv+L7MO+7O+o77+Zwed15nnt0PD1/eYXciZRVRJ1/p7ekTdSq1LurkQtLanu84ECoQhjBAGCAMYYAwuEqh339oetZi7ZtJLswyYYAwQBgZpmVvb5dPjQkDhCEMQplhMju/ft74G6h6UM2EAcIAYWRY4MwN7Iv6Ue19z/Wb6QNRN/dHscWEIQwQBjeWYSa5lcl6JgwQBggjw4Lae22mMzmPw56MCUMYIAxymmFy3myMdHuub3gxKOqLe0UYYsIQBggDK+4l7m7viPphTZVyzdr4O1HXt33CEBOGMEAYWJFh32Z+uH9IdWdXu6jnxqewwoQhDBAGgWdYSXGx55rjkxNRD2/8c7zuK76Z3ffVw+npX2U/8nWZMEAYIIwMuw6HbefqA0sJzXr18vKRu57XisUeO7f9mR1MGMIAYeBm2MRr9b7nZcL9XvtY34F0xF3f8SWWs0Z1WVg37UjP7V1lwgBhgLA83Yfpc0vN1qTB77cq49np9M9n9evT6j4Pv9d5njLxlQkDhAHCwpxhJrmlW3P2e97zAkWjqaw0evb0SHNEnVUmvTnOcyYMEAYIC3GG+c0t21j5uMWEAcIAYdxL1OaW/LqO9PCRz/2TP2pflV67ByYMEAYIy697iSa5pcuYbGWJSW4F3QMTBghDGNibYReX3t9Zj8c/GKx5K+r19HnWG7WhByYMEIYwsPdeYuuQ+2zDgog6AxYXl0Xd2PhEuUY+TyYE3UNvDxMGCAOE5dNvnHWZkUuC7mFw4D0TBghDGNhPpKwi6msPZILJ/clM9mG57IEJA4QhDMK3D5MzwCRLgsgMG3pgwgBhCANr+Q9LNbbmQW/hJwAAAABJRU5ErkJggg=="
SPRITE_DATA["forklift_empty_l__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAACmElEQVR42u2cMWgTURjHL1ZHhyIlRAqhiFAIlNPBqUJKQOcOQbFTKXUq3cQuxYRiKYZgESeLo5JN18aoUTqUUuQIFEJL06RDKcQhkMFBit3e3XDPe5fcJZfL7zc9rl9evvDn//15j6ORaCyuBZXUTEqsdf2uWOdf57Rh5YoGCAYIBgiGYIBggGADztVh+JGpmYeB7e3r920cxkgEBAMyTEq9XsNhgGCAYGTYwHN8ctT3Hm5N3MZhjERAMCDDPKOYbYj11ORNx/pK9UysH7yI4zBAMAQDMqxvqORWN/U4jJEICAZkmF9nr0q1m320np3JcBgjERAMyLD/5c3In7ZY7xdWHfe5M7+JwwDBEAzIsECgklu1w2McBgiGYECGBY5i4ZN5Vns8K9Zv32zhMEAwBAMyzHdujI6Kdav129Vnn283LBlmPl9aXtSc7g+t34vDAMEQDMiwTtD1e2JtGHuO9efzf+3/8DMnqbcvT3zGYYBgCAZkWHfIckuaVT1kPV2yff4kZ76v//HZGQ5jJAKCQQgz7LyUcKxJpO0zQJvT7Z+PP/Wkt4O5d441P4qG7XNrbsnyDIcxEgHBYLAzrH36RaEq4eqz1z8Y3vR2v+mqXpZVsjzDYYxEQDAI/13ibv5gIPpUOXtxDmMkAoLB8L5bP7kw5lhTfd/sew/cJTISAcGADFPNDFm9V3nmtgdZbnGXyEgEBIPwZNivqrt3CzOZDYWalY7396MHKxf/ruEwRiIgGIQkwx69cv6/uiMR+xwql3fEOpmc7nh/FfzoAYcxEgHBwMywtezLwDZXLn/zfE9ZZvSSbnrAYYxEQDAQRKKxeCh/mOwMpIL17i5oPeAwRiIgGIT/nQ5rBqhkiVe55XcPOIyRCAgGgkspkacj35GjuAAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_1__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACUklEQVR42u3cMUsbYRgH8ItNJ7u0WMTFIGZwaFeHFEEogpujQyFTv0EXUcRoKXXxG7Rz6SaFQkEEQVxcdeiQyQ/QLu1Upd2Sd/DIpbm73F1+v+kCl7vLe3+e9+HyJrXZuUY0Dm/33/W2d/d2hnrvl+PjiGKYMgQIEAJEOdXL/gGazXl3MWfd7o0KhCkMAUKAECAQIASIqPrPgc7mH6Vy4nNjrwKBACFAFLwHSqvvCa18fG/0VSAECASIwvVAYd/z7cP1f59g/fUzo6wCgQAhQBS6Bxql7zk57X+7tfZyJbcP8OToubuYt42vKhCmMASIif5dWNj3oAKBACFAVLkHyqLvCZ8/rd78Guq9P95cuYt589t4TGEIEBXogeLWO8et41lPctRPBlYFAgFCgPAfiVFOz4RQgRAgBAjG2QNd/vzd215+PG2UVSAQIASIwvVAS59f9F5837wo1MUtLiy4QyoQAgQChAAhQAgQCBDpqL/avu292DUeqEAIEALEBK4HCtfxRBmsDRrazFN3SAVCgECAyKQHarfb/VfhdoyDg45RQwVCgBAg/C5szLrB//WhAiFACBAkVGu1Vo0CKhAChAAxcT3Q7Fxj4E4Pan8G7nP39+FQJ07rmFlcW1kUYQxVIExhCBBRxb4Li5sXO53DYHvr3v3j5su0jpnFtZW97xnXGKpAmMIQIKKKPQcK57xwXowTzpdJeqBRjpnFtZWxByrCGKpAmMIQIKrcAyV5ThAl+N4krWNmcW1VfQ6U9RiqQJjCECCsB7IeyHogMIUhQJTGPwf7vTBrwXlWAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_2__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACS0lEQVR42u3csUsbURwH8JeaQtcOElwUqWOhCB2CUChKlw7OWiF/h7RU05SCk39A/4GukqFLsUsXh4K4O3UTh66FKnY73tDDO71L3l0+n+kCl8vl3Zff+3F5l05vYSlMw8cPn7Lt9/vvSr13fHQUSMMDQ4AAIUA0U7fpX2BlZdFVnLDz818qEKYwBAgBQoBAgBAgQvvvA52dnlbywePxV6OvAiFAIEAk3QNV1ffENjdfh7uuB0IFQoBAgKirB4r7ni+Xj+/8Advzv42yCgQChACRdA90n77n2/GPbPvVxouJfYH10YWrOGGf36hAmMIQIGb7ubC470EFAgFCgGhzD1RH3xPff3q2ulrqvd/3eq5i8Gw8pjAECMr2QHnrnfPW8WxvPS1wWGuAVCAQIAQI/5EYJnRPCBUIAUKAYJo90MnJz2y7339ulFUgECAEiOR6oN6f3ezFxaODpE7uyfKyK6QCIUAgQAgQAoQAgQBRje7O26vsxeGhAUEFQoAQIGZvPVC8jifUsDYIFQgECAEilR5oMBiUesNoNDRqqEAIEAKE58JCOv/XhwqEACFAUFBnbe2lUUAFQoAQIGauB+otLN2601zn7637XN88LPXBVR2zjnNrihTGUAXCFIYAEVr2W1jevDgcHkTbu//dP2++rOqYdZxb0/ueaY2hCoQpDAEitOw+UDznxfNinni+LNID3eeYdZxbE3ugFMZQBcIUhgDR5h6oyH2CUOB3k6qOWce5tfU+UN1jqAJhCkOAsB7IeiDrgcAUhgDRGP8AcdfH2073iIMAAAAASUVORK5CYII="
SPRITE_DATA["yard_3__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACcklEQVR42u3dsWsTURwH8Betk4uDpe1iKdahW9GtUCiIQ/8BFyE49A9QRJBKaaxYCkXs4ubg3Km4OJQOpbgIliziYCcnR3cV3ZIbcvaSvJfcnZ/PlITk7nr58ns/3r30GlMzs2Ecnj970Xm8sfk0yjbfHRwERuuCU4AAIUBU00Rd/7D5+Wu+3UTOzr6pQBjCECAECAECAUKACPWfB5q++z7Srk8H/uSjx+s9Xz/+8DGYB1KBECAECGL1QPH6nq7Xn28O/Nl2+1PP1xcXb/lGVSAECAGCoXqgbN9zf21h4B28ffMl+kHrdVQgBAgEiJg90DB9z+HRSefxndvLSQ/aPJAKhACBADHO34Vl+55R0uuoQAgQCBCj7oFS9D3Z+afv+6vBPJAKhACBAJG6B8pb75y/judqGMcaIL2OCoQAgQBR5/+RWGROyDyQCoQAgQBRxh7ox9fu9bIrN5bNA6lAIEAIEKXrgdoP97q9xasHpTq463NzPV9/ubsd3C9MBUKAECAQIAQIAUKAoC8T99Z/dZ9Nhlre1xMVCAFCgOBf64Gy63hCgrVB/boc3DfefeMxhIEAkaYHajabnSfNAh/Y2mo5a6hACBAChN+FBdfCVCAQIASIymksLa04C6hACBACxH/XA03NzJ77pouNn+e+5/efS33tONY2UxxbVZThHKpAGMIQIELNroXljYut1k7m8ZOe788bL2NtM8WxVb3vGdc5VIEwhCFAhJrNA2XHvOy4mCc7XhbpgYbZZopjq2IPVIZzqAJhCEOAqHMPVGSeIBS4bhJrmymOra7zQKnPoQqEIQwBwnog64GsBwJDGAJEZfwFAXLUnRzEh0MAAAAASUVORK5CYII="
SPRITE_DATA["yard_4__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACZElEQVR42u3dzUobURgG4JNqbyEqFF3U0q3QnSAIpXgBLluyFLouQrGURqXQO3CfdQXpTsSFiBuh4LaoKMWF19Af7W44i4yJZk4yM32e1WSIk+Pk5TsfZyZJY2JqJozC5vrnbPvjpw+FHPPbzk5guB45BQgQAkQ1jdf1H5udnfbuJnJ29lMFwhSGACFACBAIEAJEqP860LOnz0c+6Hera133HxwdB+tAKhAChABBUT1Qir6n0+k8+G9PTr533T8398I7qgIhQAgQDNQDxX3P8tbug19g++1S4YPW66hACBAIEEX2QIP0PXv7h9n2q5cLSQdtHUgFQoBAgBjl58LivmeY9DoqEAIEAsSwe6AUfU+8/nR6/iNYB1KBECAQIFL3QHn3Ow9yH8/212AdSAUCAUKA8B2Jodg1IetAKhACBAJEGXug6+urbHty8kmwDqQCgQAhQJRM4/ZyJXuw8OayVD3Qzc2vrvvPLy5Cr98L8x2JwW9lYApDgECAECAECAGC2PjrtT+1X6tABUKAECC4636g+BpWSHBv0H01m83gd+NdC8MUBgJEih6o1WplD+LtPBsbbWcNFQgBQoDwubDgWpgKBAKEAFE5jfn5RWcBFQgBQoD473qgiamZnk8aa/zu+Zy/t4/v9cJFHTPF2KqiDOdQBcIUhgARanYtLG9ebLe/RNvvuz4/b74s6pgpxlb1vmdU51AFwhSGABFqtg4Uz3nxvJgnni/76YEGOWaKsVWxByrDOVSBMIUhQNS5B+pnnSD0cd2kqGOmGFtd14FSn0MVCFMYAoT7gdwP5H4gMIUhQFTGP1el2zDAyCbJAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_5__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACi0lEQVR42u3dMWsTYRgH8Pe0nXRwS6tDWsTFQQVxKYiiFt3UTbrVTyEUMVYKfgBHsR/AxTEiSsVRCgriIlIdlBQRdK6i23FIQnLmLrl77/ebLuFyOZ78ed6Hy6VNWvPtMA337m6k27fvrIU66z1dyLX/3OVPIRb7AggQAkQtzSjBZOaeQa+t+zykAyFACBBmoOY6cuVDuv2le0wHAgFCgIhwBmptnCrmnX9Vtyi91b1c+zdt7tGBECAEiKbMQIXNPRkPZh6rvg6EAIEAUbkZKDv3rJ558t9vsPn6Wu2KMrc5O3Sf3g3h0YEQIASIWGagceaeZ89fpdvLF8+qrA4EAoQAEe090dm5hzDx35dV4TdlOhAChADRlBmojLkne/1pd+1NlPNK2eczrXlIB0KAECBqKjnx6GqlTsgMNL5JzkM6EAKEABH8faDQpGtC6EAIEAKEGehfP7a/ptuHTh9uVEE/v39Z+DHbx8/pQFjCQIAoeAZ6e6GVPjj5YrdSJ3d0cbHv8x93dipb0CrPKzoQAoQAgf+VERv3RGMJQ4Agl2Rl5Wb64N2l76FK34UdfPiz7/PXF7755HQgBAgBUgJCUdeBsrNLKOHeoNwzUDjgE9KBECAQIMqQdLtbuV6wvt5RNXQgBAgBQoAQIBAgBIj6SZaWzqsCOhAChADRuBmoNd8eutP+ZG/oPr//zOZ646KOWca51UUVaqgDYQlDgAiR/TZ+0LrY6dzPbN/qu/+g9bKoY5ZxbnWfe6ZVQx0ISxgCRIjsOlB2zcuui4Nk18tRZqBxjlnGudVxBqpCDXUgLGEIEDHPQKNcJwgjfG9S1DHLOLdYrwOVXUMdCEsYAoT7gdwP5H4gsIQhQNTGX9Vf2PTuWVAGAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_6__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACwUlEQVR42u3dv2vUYBzH8UTrpuBmFbQWcXFy1ANFEfHXLoJjZ0FBxB8UzxZRuii4CMVdHAXtqQii+OMvcBGpLtJRdFSpWy7DxctdE5M8eb2n3HFJnj68+X4/PHlC4y1bp6IqmL9xMzmevX4tQjNZZwpAIBAIBAKBAAKBQCAQCAQQCARCfZkY9YRPF1YLufFDc68CAQQCgVAdcZ79QEXlnix234mDnNyVS+MnvcmFMyoQtDCAQKggA6Vzz4MTX8e+wczSVPAZKFfWOb+vf3z3QzDZSAUCgUAgRAE8C1tL7nnx8k1yfPTIgeAnLp17Tp3s55snTzPyzai5JyMzpe9bhzykAoFAIBDash8oK/e0gaz1nszcEw1fv1n59mVwTsqRmeqQh1QgEAgEQlsyUBm5J73+1PTnYrPn9ifHi9uHPwec3LazmHUmFQhaGAgEjJSBsvY7Z+3jmclz1aX2Tuj8vff9DBQVszZTt9yjAoFAIBACIP6xsKO2g6vbmtDrW8fGPvfglWeVX18FghYGAgHlZqB3H78nx509m4N8Z34teaUoqso9KhAIBAIhACY2nT6efPj5qFerwe2anh74/efl5Vrlj/+Zh+qQe1QgEAgEQtvfC8O/c0kTn22pQCAQCIS2ZKCzV38nH+7vbcagLx7e2IhxPn7+Nvi/UQUCgUAghLAOlN7HE5WwNwgqEEAgEAg1Ie71Xo10wtxc16xBBQKBQCAQCAQCCAQCoXnEnc4hswAVCAQCgeD/xg9gffxr6G/+rG4Y6cZFXbOMsTWFOsyhCgQtDARCFNi78Vl9sdu9nTq+PPD3Wf2yqGuWMbam556q5lAFghYGAiEKbB0o3fPSfTGLdL/Mk4HWcs0yxtbEDFSHOVSBoIWBQAg5A+VZJ4hyPDcp6ppljC3UdaCy51AFghYGAsF+IPuB7AcCtDAQCI3hL1MH/pXSweWaAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_7__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACoUlEQVR42u3bMWvUYBgH8DfWm9pFsJQu1iIegs4KFaFiBVcnB1c/goMoxbMiOPgR/AJOrgdWLIiLs6KcCOLq4GKnWuoWU7ijiUlM3uT3m67lLhfe/nmehzdvk6XlldCEx4+epK83Hz4IxOmYJUCAECAECAECAUKAECAECAQIAaK9jhf9wM6phUq++G3PFnou2Utf7x8MVCAQIASIZiV5zgNVNffMsv79V9SL+PXLx0LvP3P2vAoEAoQAEdq5D5Sde8bPP/zzF9y4c6FXCzocDtPXk8lEBQIBQoCIYAYqM/e8ev336db1a1d6u6B55p6i+0Z1K7MvpQKhhSFA9OU80Ky5h1B636jMXBUqepZXdB5SgdDCECD6MgPVMfdk959iPBs0v7099fe7GxtRzFKHPztQgdDCECD6IPl0qV3nc2M/Hx0aev5VZgbyLAwtDAEi2AdqXOx7QqHF55BUILQwBAjqnYHe/9xNX188MW+Vw+G9ljznb4qe0anjmioQWhgCRJdnoHMvLqc/fL71rl1zw+rq1N/fPP2jkft59sa+lAqEACFA2AciVHJ2Z1DJOeU6rqkCoYUhQHR5Brp9/3f6w2YkN/3y2+J/+67sntPdqwsSowIhQAgQHdwHyp7jCTWcDSrs5KK/kAqEAIEAUYdkPN4p9IGtrZFVQwVCgBAgBAgBAgFCgIhPsra2bhVQgRAgBIjezUBLyytHvmku2TvyPfsHxf7PqKpr1nFvsWjDGqpAaGEIEKFj/xs/qy+ORk8zr+9Nff+sflnVNeu4t9jnnqbWUAVCC0OACB3bB8r2vGxfnCXbL/PMQGWuWce9xTgDtWENVSC0MASILs9AefYJQo7nJlVds4576+o+UN1rqAKhhSFAOA/kPJDzQKCFIUBE4w+vF+rx35dt5QAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_8__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACjUlEQVR42u3dv2vUYBgH8Df+mBwUQc661CIdnCwuQkEQxMHRpUMnKU4uWnAQinhWCg5CXdykOPsPWJCi4FQE6VIdOrmIIoiCm4hu6TtcvNxdckkun8+UhjYX3vvyPA/v5WjSmZoOVXj4YC09vnd/JdBMBywBAoQAIUAIEAgQAkRTHLIE9dRZm0uPv67slPo7KhBaGAKEGai/kwsvC3rp91b/P+J5JZ5j8sxMWddRgdDCECAYbAYqbu7Z93T3vNVXgRAgECBqNwPFc8/1G2eHfoHnzz5aZRUIBAgBotYz0Chzz6utt+nxlcsXrewQttc/pcfHjx5Oj7//zDr/u//5jd7nLyxPq0BoYQgQZqAhxXMPo4vnmHGeV4HQwhAgzEDVzD3x/tOXF1db+2bk2tcp6LwKhBaGANFyyblbH2p1Q22egfY2Po/ttWaXTqlAaGEIEME+UH20eU/IPhBaGAgQzZ6Bfuztf152bNbz0cHzQCBACBC1m4F2lp+kP8yt367VzZ2Zmel5/trpb5Xcz+PXv4J9IBUIAUKAsA9EsA/kbUOAECCaKVlcXEp/2D1xJ9Tps7Aj725WvkBV7TmpQAgQCBBhbPtA8ewSSng2aOAZyPujAiFAIECUI9ncfDPQH6yudq0aKhAChAAhQAgQCBACRPMk8/OXrAIqEAKEANG6Gagz1f9/Zx5M+n+n+s/fwb5zVNQ1y7i3pqjDGqpAaGEIEGHCvhuf1Re73UfR8d2ev5/VL4u6Zhn31vS5p6o1VIHQwhAgwoTtA8U9L+6LWeJ+mWcGGuWaZdxbE2egOqyhCoQWhgAxyTNQnn2CkONzk6KuWca9Teo+UNlrqAKhhSFAeB7I80CeBwItDAGiMf4B5HEJ8wJRQu4AAAAASUVORK5CYII="
SPRITE_DATA["yard_9__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACm0lEQVR42u3bMWsUQRgG4FnjgaCNhRypQhCvSSEBixAQFOOPEP+GRVDEMyKkyt+wTyEBIwg2KYRgYXMiaRMErQQhhtgtG7gzu95Odmfveaq9Y29vmXv55mN2LuvPL4QmvHr5Oj9+/uJZIE2XDAEChAAhQAgQCBAChAAhQCBACBDtdbnqBz7v79fyxdvbb5MbrLnsOD8+Oe1JjwqEACFApCsrsx+orr5nktvLy40PxLevXyqdf/PWkvSoQAgQAkTo3jpQse958/36f3/Boxs/kxuUwWCQH49GIylRgRAgBIiO90DT9D3v3n/Mjx8+uJv0oJTpe6quG8XW1LqUCoQAIUDMyn6gSX3PLCuuG03TV4WanuVdZD+kAiFACBCz0gPF6HuK609N7Q26urs79v1fa2tJ9FJnP9tTgTCFIUDwb9nh4Y9W3VAb9keHhp5/TdMDeRaGKQwBgnBhz8JiaMOaUGjxPiQVCFMYCBDt7YH29j7lxysrdzozWMW1ljL7b6ru0YlxTRUIUxgCBON7oP7v9fzF0ZXNdvUci4vj+4CDA7+cCoQAIUCGgE49CwtJ/hesV8s+5RjXVIEwhSFAML4Hevz0T/5iayuNm35y/5pfTgVCgBAgQ0Bt60DFfTwhwt4gVCAQIASIlsh2dj5U+sDGxtCooQIhQAgQAoQAgQAhQKQnW129ZxRQgRAgBIiZ64H68wvnnjSXHZ97zslptf8o1XXNGPeWijaMoQqEKQwBInTsv/GT5sXhcLNwvD72/EnzZV3XjHFvqfc9TY2hCoQpDAEidGwdqDjnFefFSYrzZZkeaJprxri3FHugNoyhCoQpDAGiyz1QmXWCUOK5SV3XjHFvXV0Hij2GKhCmMAQI+4HsB7IfCExhCBDJ+AsqVOwk0ab/gwAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_10__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACQ0lEQVR42u3cMUsbYRgH8EurX6BDjCBq0OLkFxCEghRHh45K9s4uokhjROjSuXvoWEEKHYo4+RE6iRGkdHDqF7BFt+MdPEyavJe7y+83XeByubz353kfLu+lNjO7kIzD8dFJun344WCg9347O0sohheGAAFCgCinqbJ/geXleVcxZ73eLxUIUxgChAAhQCBACBBJ9e8DvV5aMWqoQAgQAsRE9EAx+p5ut2v0VSAECASIwvVAYd/z7vOP//6A0/ebRlkFAgFCgCh0DzRM33N+cZluv91Yz+0LvPq06irmbeu7CoQpDAFiop8LC/seVCAQIASIKvdAMfqe8P7T9c3VQO/9s/vTVcybZ+MxhSFAVKAHylrvPMw6ntOvBlYFAgFCgPAfiUlO94RQgRAgBAjG2QPd3f1OtxuNOaOsAoEAIUAUrge6/LKYvljfuS3UyS01m66QCoQAgQAhQAgQAgQCxGhMbe//NQqoQAgQAsRErwcK1/EkEdYGDaper7tCKhACBAJElB6o1WqlL8LtLJ1O26ihAiFACBCeCxuzXvB/fahACBACBH2qra29MQqoQAgQAsTE9UAzswvP7vSydv/sPv8epgf64FEdM8a5lUURxlAFwhSGAJFU7LewrHmx3f4YbO89uX/WfDmqY8Y4t7L3PeMaQxUIUxgCRFKx+0DhnBfOi1nC+bKfHmiYY8Y4tzL2QEUYQxUIUxgCRJV7oH7uEyR9/G4yqmPGOLeq3geKPYYqEKYwBAjrgawHsh4ITGEIEKXxCKRRuvu7+LuKAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_11__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACbElEQVR42u3dv2sTYRgH8DcaJ6W4hTpYit0bKC6FgvhjdxcC/g0ilBYxVipC6ebuH+BSXEVBxEUpxL2Tg9DNXaVuxzvk7CV53+Tu/Hymy5Fcrpcvz/vw5k2v01teCYvw/Nl+sf3k6W6SY749OgrM1wWXAAFCgGimblv/sLW16z7dTE5OvqtAGMIQIAQIAQIBQoAI7Z8H6u3307zz7+lf+ujxztj9Hz9/CeaBVCAECAGCVD1Qsr4n8qr7ZurXjkbHY/f3+xs+URUIAUKAYKYeKO57Ht6cfq3x66/3k5+0XkcFQoBAgEjZA83S97x7/6nYvndnK+tJmwdSgRAgECAW+buwuO+ZJ72OCoQAgQAx7x4oR98Tzz+d7o6CeSAVCAECASJ3D1S23rl0Hc9SqLAG6DCYB1KBQIAQIPyPxJB0Tsg8kAqEAIEAUcce6Ofxj2L76sa1YB5IBQIBQoCoWw/07XaveLD+4bRWJ3djdXXs/sODF8H9wlQgBAgBAgFCgBAgBAgm0n2wE9204m5o5X09UYEQIAQI/rUeKF7HEzKsDZrUlXA5uG+8+8ZjCAMBIkcPNBgMigeDCi/Y2xu6aqhACBAChN+FBd+FqUAgQAgQjdPZ3LzlKqACIUAIEP9dD9RbXjn3SRc7v859zp+zSxO9capj5ji3pqjDNVSBMIQhQISWfRdWNi4Ohy+j7e2xzy8bL1MdM8e5Nb3vWdQ1VIEwhCFAhJbNA8VjXjwulonHyyo90CzHzHFuTeyB6nANVSAMYQgQbe6BqswThArfm6Q6Zo5za+s8UO5rqAJhCEOAsB7IeiDrgcAQhgDRGH8BJQbS+HYTGvgAAAAASUVORK5CYII="
SPRITE_DATA["yard_12__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACoElEQVR42u3dv2vUYBgH8DfWm1RwkdLFWqQ36OJ8IChW0NHFxdG/QHAQRTwrgojg6uIuLo4WrFgQ/A90uCLo7CL+mGo5t5DCHU1MYvImn8+UlrtcePnyPA/vvaXJ4tJyaMKD+w/T67v37gTidMASIEAIEAKEAIEAIUAIEAIEAoQA0V4Hi75h+8a0kg9+0bOFXkh20uvd6UAFAgFCgGhWkuc8UFVzzzyrT5OoF/Hz9sdCrz+5eloFAgFCgAjt3AfKzj3PL3/95w+4/nq5Vws6HA7T68lkogKBACFARDADlZl73rx9n15fvHC2twuaZ+4pum9UtzL7UioQWhgCRF/OA82bewil943KzFWhou/yis5DKhBaGAJEX2agOuae7P5TjGeDDm1uzvz977W1KGapve8dqEBoYQgQfZD8eHy8VQ8U+/no0ND3X2VmIN+FoYUhQAT7QI2LfU8otPgckgqEFoYAQb0z0IdP39Pr0amjVjns3WvJc/6m6BmdOu6pAqGFIUB0eQY6cvVS+sPPlxvtmhtWVmb+/sqJb408z5N3vyRGBUKAECDsAxGqOLszqOScch33VIHQwhAgujwDXbv9J/3h2Zk4HvrVl2P/7bOye043zx+WGBUIAUKA6OA+UPYcT6jhbBAqEAgQAkRLJBsbW4XesL4+tmqoQAgQAoQAIUAgQAgQ8UlGo3NWARUIAUKA6N0MtLi0//91X0h29n3N7rTY3xlVdc86ni0WbVhDFQgtDAEidOxv4+f1xfH4Ueb61szXz+uXVd2zjmeLfe5pag1VILQwBIjQsX2gbM/L9sV5sv0yzwxU5p51PFuMM1Ab1lAFQgtDgOjyDJRnnyDk+N6kqnvW8Wxd3Qeqew1VILQwBAjngZwHch4ItDAEiGj8BRCu7Xa0myo9AAAAAElFTkSuQmCC"
SPRITE_DATA["yard_5_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACY0lEQVR42u3dMUsbYRgH8PeqnSuIxLaDirhoh0LpIpSWFmlH526CH0IQNaUECl27+wE6tGNL26F0LtjFxUWHFt06uInodtyQI0Yvyfve/X7TEXIvyfnneR7eXGLWujsT6uL462xfz59+eZj0+337ppMfb+1sjuQ13AogQAgQSRpv2txTdm7q85AKhAAhQNCsGahf918d5Md/vyxIgAqEACFAmIEaoWzuOV4763nu9O7taN9Xq/OwknVONvdUILQwBAgzEFH7MP5xoLPUVeYhFQgtDAHCDJS2mPd4bmLt8edrn7vbWe05D6lAaGEIEGYgYvftx6/8eOXFk77mp7J5SAVCC0OAMAOFkXy3i+HMQyoQWhgChBmonnNPKt+Tr+re56rmIRUILQwBIlHZMH8jMZX9nqbNQCoQAoQAEewDYe5RgRAgBAgz0Igd7f+sfM2ZxaeN+gP///0vP554dE8FQgtDgCCBGahp88r83FzXx08je51/nrdUILQwBAgzULjefTa+C6YCgQAhQIxQ9v71kqsQiU+HU10fP12/E2L6LOzB90kVCC0MASLYByIM8Z6eGNYJwQyEFoYAkbxsefmZq0Bue7utAqGFIUAIEAgQAoQAEewDgQqEACFA1P13oseys54nn1/0/l/rVa2TopivYVVrqkBoYQgQoQb3RJf1xXb7XeF4o+vzi/2yqnXqNPfEcA0HsaYKhBaGABFqsA9U7HnFvlim2C/L+vdN1kl9BortGg5iTRUILQwBom4z0FX2CULJ5yZVrdOEfaBhXsNBrKkCoYUhQLgfyP1A7gcCLQwBIhmXesTVSztacNQAAAAASUVORK5CYII="
SPRITE_DATA["yard_6_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACoklEQVR42u3cPWsUURjF8Tu+dApaGW1iEBs/gSwoiohvvQiWwV5BxBeMK0GUNArWkjadENCgYqOo+QQWEUSxSWmvErvdKzjMzu7M7p3Z37+6kDsPuzeH5xyeuUm2b/9sQDNZvP+gt757785EPsM2vwYQEAgIBAQCAggIBAQCAgEBBAQCQrrscATt4Mu1rUrqHH6c6UBgYSAgTANZU+4Dbd5YGfrZmaVLck9NeUgHAgsDASGYA00864SrR/vrJ+uFNduajWKenfs+fMYKs4V5SAcCCwMBQQaqIffkZJpcBthz4Xy/5mZYmao89Obt+9769KljpfJTXh7SgcDCQECQgWqY9+RlmigbzRw4WKr+i5frhfvlIR0ILAwEBBlo3MRzmjiv/JNLlkKpO0BXfvTnGYtPPwV3gKrLQzoQWBgICDJQNeTNaUah6blnFObX+u+w5gd5YK1cDtOBwMJAQJCByrGxd7nU/ncPz/TWx2+9KrV/IywHsx8dCAQEAgJCYn8bH+eVSTFIrmpiBvr4+Wdv3TmyRwcCCwMBASGdd2Fx/hhnHkot9xyam8v5ydekPufui2d1ILAwEBBkoDHlklGyUcozHh0IBAQQECaTga6f3NWID7r6+sPQzzblOz7/1gzRXL79WwcCCwMBwRwItRPf6Umhjg4EAgIBoQVknc4Jp4AeCwtdHQgsDAQEAgIICAQEAkIwBwJ0IBAQCAht//9A27NfhQ//2dpZuKeqOk0k5TOsqqYOBBYGAkJowZ3oPF/sdh9F65v/3R/7ZVV12pR7UjjDOmrqQGBhICCEFsyBYs+LfTGP2C/z/HuUOk3PQKmdYR01dSCwMBAQ2paBBpkThJz3JlXVmYY50DjPsI6aOhBYGAgI7gO5D+Q+EMDCQEBoDH8BOGH3r8pdB0UAAAAASUVORK5CYII="
SPRITE_DATA["yard_7_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACYklEQVR42u3csWoUQRgH8FmTVEljIZJGC/EIaG0RCUTEp7D1ESyCIfGCCD6EL2BlK5iAYJdamxNBbC1stIpH7JYtbnK3ye7t7M7vVy1kM+T2/nzfx9xcipubtwP99OrodXl98HK/k7/hmrcBAUKAECAECAQIAUKAECAQIASIdK0O6cWsFGfl9fR8Las38tOtjUbW2f35RwVCC0OAyEExpPNA3799rXX/nbv3zD1XnIdUILQwBIhgHyhZo9GovJ5MJlm9wR/efrn8jPXs/tx5SAVCC0OAyHEGqrvv0pXc5p6Yjyefy+snj3dqzU+xeUgFQgtDgMhlBlrm3FPdvzHfdDsPqUBoYQgQuc9Ai3yulNrssn58HJx9bmceUoHQwhAgQoZnomN7QinMQH0/79zVOWgVCAFCgAj2gYLzN+YeFQgBQoAwA4UL91qqe0KxPZhF7ql7f901c3P6+295/eD6ugqEFoYAQUbfja/r+aNu9l3e/7gx+wfTX0k9n613D1UgtDAECDNQmHUGaO3S97S9JioQAoQAQQhhtas9j76I7s1k7OmLfyoQWhgChH0gwjLP9KSwjgqEACFADECxvb3rKVA6PByrQGhhCBACBAKEACFABPtAoAIhQAgQQ/8/0SvF2dxfnp7P/x5WU+v0UcrPsKk1VSC0MASIMIAz0bG+OB6/qVzvzby/2i+bWmdIc08Kz7CNNVUgtDAEiDCAfaBqz6v2xZhqv4z176us0/cZKLVn2MaaKhBaGALE0GagRfYJQuRzk6bWyWEfaJnPsI01VSC0MAQI54GcB3IeCLQwBIje+A/uF+al/BZEywAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_8_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACX0lEQVR42u3csUocURQG4LuJ6QIRIahprBTShTSCIBjEwhewSSOSFxAsRIlZESGdNinSiJDOJqWFWFnZ2VjZmCYkTYiFlYrpxil23I3OzN6Z/b5qGNaLzP6cc7h7dxuDwyOBatpY30yuP35a7cr/8MTbgAAhQAgQAgQChABRFX1FLDq4+Sa5/r16UuhrUIEQIAQIYpmB0vNKeo7pZGbKWof7Dc3t57LOr71ZFQgtDAHCDETUvpy+LXSW6mQeUoHQwhAgzEDEaP7D6wf/7W5oPw+pQGhhCBC9PgMdb/1IrgdePEuu/1xk3b9qf3+n9f3xRd9le4iDw6PkemZ68r/mp6x5SAVCC0OA6PUZKD3HlHmfcuYhFQgtDAHCDNRaR/s6Od0Pzj5HMw+pQGhhCBAV1cjrNxLPdn6W9k+PLrwyA6lAaGEIkEdAsA9k7lGB0MIQIHAeiDt/z+4+5+ofnQwqEFoYAgT2gbIsvXvelTfj+/nLlvcvIwvNyeK2CoQWhgBhBrIPpAKBACFAVHAGymvP4+u3sVDePk3o+t5ML3u/cq0CoYUhQNgHIpR5pieGdUK/CoQWhgBReY2JiSlPgcTaWlMFQgtDgBAgECAECAEi2AcCFQgBQoCo++9EP220/y76zW3772rltU4VxfwM81pTBUILQ4AINTgTndUXm83Pqevllq9P98u81qnT3BPDMyxiTRUILQwBItRgHyjd89J9MUu6X2b178esU/UZKLZnWMSaKhBaGAJE3WagTvYJQsbnJnmt0wv7QGU+wyLWVIHQwhAgnAdyHsh5INDCECAq4x87LwXHXD6QUQAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_9_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACUUlEQVR42u3csUocQRgH8NmoVWxSiZWIeI2FCClECETEp/A1LESJnkggb5IyD6BWaSwCksLmRLD3BQQVLYRliyx6cdabmfv9qi3WYVn/fN/H3NxVM7NzgTwdHX6vr78d7I3kGT74NyBACBAChACBACFACBACBAKEAJGuSa/g2UR1V18/PE5l9/x/z8+jrLO8sqICoYUhQIyDynmgZ1eXF0Pdv7C4VMzc85Z5SAVCC0OACPaBitTr9errwWCQ3fP/vPkUZcZqm4dUILQwBAgzUOh032VUcpx72hyf/q6vNze+DDU/tc1DKhBaGAKEGSituae5fzMO803X85AKhBaGAGEG6vZzpdRml48nJ6HEs8+x5iEVCC0MASI4Ex1i7AmlMAOlcN55VOegVSAECAEi2AcKzt+Ye1QgBAgBwgwUOttrae4Jte3BvOaeYe8fds0cnZ39qa9XVz+rQGhhCBD4bnxyFubns3jOmdsdFQgtDAHCDBRif4dr6r/v6XpNVCAECAGinBloe33aW0jEr+s8nnNr914FQgtDgLAPRHjPMz0prKMCIUAIEAWo1ta+egvU9vf7KhBaGAKEAIEAIUAIEME+EKhACBACROm/Ez1R3b34xw+PL3+XKtY6OUr5HcZaUwVCC0OACAWciW7ri/3+j8b1zj/vb/bLWOuUNPek8A67WFMFQgtDgAgF7AM1e16zL7Zp9su2/v2WdXKfgVJ7h12sqQKhhSFAlDYDvWafILR8bhJrnXHYB3rPd9jFmioQWhgChPNAzgM5DwRaGAJENp4AGm/lOAatsr0AAAAASUVORK5CYII="
SPRITE_DATA["yard_12_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACX0lEQVR42u3cMU4UURgH8DcClZDYGGNFYdgCb7CJCcaY6AVsPIWJhZEASwgJnSfwDB4AqEi8gRZLNHoDeyRrN5mC5+7AzM6beb9fNQnDA2b/+b4vb99SPHq8Geino8Pj8nrvYLeT3+GelwEBQoAQIAQIBAgBQoAQIBAgBIh0rQ7pj1kprsrr69laVi/k5btZI+tsfSpUILQwBIgcFEM6D/Tj8lut+59sPTX33HEeUoHQwhAggn2gZI1Go/J6Op1m9QJ/fv379jNW2Jw7D6lAaGEIEDnOQHX3XbqS29wTc3p+UV6/fPGs1vwUm4dUILQwBIhcZqBlzj3V/RvzTbfzkAqEFoYAkfsMtMj7SqnNLvfPzoKzz+3MQyoQWhgCRMjwTHRsTyiFGajv5527OgetAiFACBDBPlBw/sbcowIhQAgQZqDw372W6p5QbA9mkXvq3l93zdx8/f6nvB5vP1CB0MIQIMjos/F1vX++3snP/fLrYeQrP5N6PhtvXqlAaGEIEGagcNMZoLVb39P2mqhACBACBCGE1a72PPoivjeTr7cf/6pAaGEIEPaBCMs805PCOioQAoQAMQDFeLzjKVDa35+oQGhhCBACBAKEACFABPtAoAIhQAgQQ/8/0SvF1dxvvp7N/xxWU+v0UcrPsKk1VSC0MASIMIAz0bG+OJmcVK4/3Hh/tV82tc6Q5p4UnmEba6pAaGEIEGEA+0DVnlftizHVfhnr33dZp+8zUGrPsI01VSC0MASIoc1Ai+wThMj7Jk2tk8M+0DKfYRtrqkBoYQgQzgM5D+Q8EGhhCBC98Q/bPuTp+L+BzQAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_5e"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACCElEQVR42u3dPytFYRwH8HN0pVBsCnWXuykGWUjJn5ndZPcCxOC4pbwAMy/AYlQiZZTB4B24ysZiYbDdzkAc95w8z/X5TIfcc06/8+33/DoeSev1RvIXdnay9vH+fpYQpx4lQIAQIAQIAQIBQoAQIAQIBAgBIly1oh8Y2p0o58rviq8DIUBKgAAR9gxU2tyTc1g7UX0dCAECASK4GSg/92zMnP76Asc3a6qsA4EAIUAEPQN1MvecX1y3j1eW5lVWBwIBQoDoqv1AX8096EAgQAgQ3TwDVTH35N8/vezdeyo6EAIEAkTV0smj1aBuyAykAyFAIEAkgf8urAreCelACBAIELHOQM+3j+3j4elRVdaBQIAQIIKbge4WR9pfTF0+BXVzY2Pjn36/1Xrw5HQgBAgBUgIECAFCgBAgKKa2vp37pxXLcdz05lyfJ6cDIUAIkBJQ2n6g/D6epIK9QUUNJgOekA6EAIEAUYX07Oyq0AeazUzV0IEQIAQIAUKAQIAQIOKTzs4uqAI6EAKEAPHf1H7yd+Zvb6/f/kxvb3+hC5d1ziruLRYh1FAHwhKGABGptF5vFFoXs+wgd7xVaL0s65xV3Fvsc89f1VAHwhKGANHNM1B+XfxKfr38yQzUyTmruLcYZ6AQaqgDYQlDgPAeyHsg74HAEoYAEf8MZD+Q/UD2A2EJQ4DoYh8mpbAyRKR7QwAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_5e__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACC0lEQVR42u3aIUsDYRgH8DuxabAJVlnVoAYHgqgLJgURhSWDzQ8gpmHyExg1DTQINoWhCAaDGMxiFWyWYTHY5gUPPb1z783fL93Gdnc89+d5H443brdfo25oNk86x/X6SkQ59SkBAoQAIUAIEAgQAoQAIUAgQAgQ4erP+ofp4/VcLrwVraq+DoQAgQDRLfF39gPlNfekuVk78iR0IAQIBIgohPdAyblnY+r0xxc4vF1WZR0IBAgBIugZ6DdzT+viunNcm59RWR0IBAgBoqf2A6XNPehAIEAIEL08AxUx9yTfP9kbpAMhQCBA/IF47GApqBsyA+lACBAIEP9xBjIP6UAIEAgQUeD7gdK83D11jocmRlRZBwIBQoAIbga6nxvufBi/fA7q5mq1xU+/b7XOPDkdCAFCgJQAAUKAECAECLLpr++8fXxaKMdN729OenI6EAKEACkBue0HSu7jiQrYG5TVYDTgCelACBAIEEWIz8+vMv1hd7ehauhACBAChAAhQCBACBDlE1ers6qADoQAIUD8uxmo3X798keVyuiXv3l4eMx04bzOWcS9lUUINdSBsIQhQPTaDJS2LjYae4nj7UzrZV7nLOLeyj73dKuGOhCWMASIXp6BkutimuR6+Z0Z6DfnLOLeyjgDhVBDHQhLGAKE90DeA3kPBJYwBAj7gSL7gewHAksYAkS43gF5sMHlk7cjygAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_5e__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACIklEQVR42u3dv0ojURQH4BmNlRZ2QRsJ9iqIjSD4Z7deeyvfwUIUMSqCD2CtD2BjKYgibCkLuw+w2Al29irahVsYktG5eGf8vmqUZHI58+Pcw2TQvDk2kX2Fg73DzvHO7nZGNQ0oAQKEACFACBAIEAKEACFAIEAIEOlqFH1D83CmnE9+VnwdCAFSAgSItGeg0uaewHHjTPV1IAQIBIjkZqBw7lmfO//wB5zerqqyDgQChACR9Az0mbnn8up35/jnyoLK6kAgQAgQtXoeqNvcgw4EAoQAUecZKMbcE95/etj+66roQAgQCBCx5VMnv5JakBlIB0KAQIDIEv8uLAb3hHQgBAgEiKrOQI9/7jvHo7PjqqwDgQAhQCQ3A/1bbnZ+mL5+SGpxk63Wu7//f3fnyulACBACpAQIEAKEACFAUExjbSv4pxU/qrHojaURV04HQoAQICWgtOeBwud4sgjPBhU1kg27QjoQAgQCRAz5xcVNoTfs77dVDR0IAUKAECAECAQIAaJ68vn5RVVAB0KAECC+3QzUHJvo+aLB/Knna15ehwp9cFnnjLG2qkihhjoQtjAEiKxmfyOx277Ybh8Fx5vvvr7bflnWOWOsrepzz1fVUAfCFoYAkdXsPlC454X7YjfhftnPDPSZc8ZYWxVnoBRqqANhC0OAqPMM1M99gqyP703KOmeMtdX1PlDsGupA2MIQIDwP5HkgzwOBLQwBojLeAGudsmyYoXUHAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_5e_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB4UlEQVR42u3dIUtDURgG4DPZECwKBsEJKzajWCaCKHa7ye4PEAfbNQz8F/4E7WIyGwx2gzMriGUG22Vh46K703OPz5Mu6g7j+PJ9H2cHVmu11gPV1Olk+XO/n/3Je5jzb0CAECAECAECAUKAECAECAQIASJedVuQhsXeRinrvJ0/qkBoYQgQ/0HNfSBzzzTzkAqEFoYAEZwDEaHjresfv/ayd1g4D6lAaGEIEGYgYndze5c/H+zvfGt+mjQPqUBoYQgQZiBSnodUILQwBAgzECGxO0DTzEMqEFoYAkRwJ5oE7kGrQAgQAkRwDoS5RwVCgBAgzEBU0uv9S/68tLmqAqGFIUBgBopOs7k29ufvkb3Ph70VFQgtDAFCgBAgECAEiOqpn2zP24VIXD1V430enX2qQGhhCBA+CyP85p2eGNYJYVkFQgtDgKi6Wru9axfIdbuZCoQWhgAhQCBACBACRHAOBCoQAoQAkYj6YPA89hfD4UfhixuNhcK/KWudKop5D8taUwVCC0OACAl8V8akvphlFyPPp4X9sqx1Upp7YtjDWaypAqGFIUCkNgON9sVJRvvlpP49zTpVn4Fi28NZrKkCoYUhQDgHcg7kHAi0MASI6n9vvPtA7gO5D4QWhgCRsC/RoK4GjGeePAAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_5e_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB10lEQVR42u3cMUoDQRQG4ImkVxARbCUnUAsDgigp7AQLhVSC3iFYhJSewBsEtBDsxcrCysI62FrbBBsLuyWFyyK70Znx+6qF6LCMP+89JoOt6fQjkKbx+LZ47veP/uQdFvwZECAECAFCgECAECAECAECAUKAiFfbFuRh++akkXWejq9VILQwBIj/oOU+kLmnzjykAqGFIUAE50BE6HTrrsaMdVg5D6lAaGEIEGYgYnf/8Fg89/Z3fjQ/lc1DKhBaGAKEGYic5yEVCC0MAcIMRMjsDlCdeUgFQgtDgAjuRJPBPWgVCAFCgAjOgTD3qEAIEAKEGYgkvT+/Fc9LG2sqEFoYAgRmoOj0egfff3C2GNV7vuytqkBoYQgQAoQAgQAhQKSnfXW+aReisZLEW/YvPlUgtDAECN+FEX7zTk8M64SwrAKhhSFApK7V7e7aBQrD4UgFQgtDgBAgECAECAEiOAcCFQgBQoDI/f9Edzrrlb88mbxW/kxT66Qo5j1sak0VCC0MASKHGaisL45GlzPPg8p+2dQ6Oc09MezhPNZUgdDCECBym4Fm+2KZ2X5Z1r/rrJP6DBTbHs5jTRUILQwBwjmQcyDnQKCFIUC4DxTcB3IfCAQIASJeX8Lrvr976swmAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_5e_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB8ElEQVR42u3cP0oDQRQH4FmNnYVgEbSR4AUEsQkI/sHe3so7WIjBGJGAt/AI2ouVtaA3sBLsLOxUtFu2cImaTZydfF+1SDKE8cd7j8mQrLmwFKins9N+/nx80vmXzzDl34AAIUAIEAIEAoQAIUAIEAgQAkS8GrYgDc3+SiXrPHfuVSC0MASISZC5D2TuGWYeUoHQwhAggnMgIrS/dvXn9170dwfOQyoQWhgChBmI2F3f3ObPO9vrv5qfyuYhFQgtDAHCDETK85AKhBaGAGEGIiR2B2iYeUgFQgtDgAjuRJPAPWgVCAFCgAjOgTD3qEAIEAKEGYhaerl7yp/nVhdVILQwBAjMQNFZbrW+/ftrZJ/zYaupAqGFIUAIEAIEAoQAUT+Ng81ZuxCJy8d6fM69o3cVCC0MAcJ3YYRx3umJYZ0Q5lUgtDAEiLrL2u0Nu0Cu2+2pQGhhCBACBAKEACFABOdAoAIhQAgQqf9O9HT2NvDNH58zA19T1Tp1FPMeVrWmCoQWhgARErgTXdYXe73zwvPht68v9suq1klp7olhD0expgqEFoYAERI4Byr2vGJfLFPsl2X9e5h16j4DxbaHo1hTBUILQ4BIbQb6yTlBKPnepKp1JuEcaJx7OIo1VSC0MAQI94HcB3IfCLQwBIja+AIyAbAT+dEPcQAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_6e"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACCElEQVR42u3bsUocQRgH8F25UxAE+wtuc5UgWJ8IQhD0BWwsLeMDhFyzCEKwF2zsxRfwIAQCgi8QsBe0F4UUMYXdsoWHt7qbm1l/v2pPvN1h9s83H+OYZlk/mYbhMC+uDw/zhDjNmAIECAFCgBAgECAECAFCgECAECDC1an6hd9f/tby4DNzrwKBACFATE86yXmguvqecVaOZ70JFQgBAgEiCWEfqNz3nG7fvPkBexeZWVaBQIAQIILugd7T9/z4eVlcb35eN7MqEAgQAkSrzgON63tQgUCAECDa3AM10feU95+cDVKBECAQIP6D9OFoKagB6YFUIAQIBIgk8L+FNcGekAqEAIEAEWsPdHV9X1wPlhfNsgoEAoQAEVwPtLCzVXx4PB8FNbhe79OLP7+7u/XmVCAECAEyBQgQAoQAIUBQTWf327/iw8lqHIPeX5vz5lQgBAgBMgXUdh6ofI4naeBsECoQCBACRCDS0ehXpS8cHORmDRUIAUKAECAECAQIASI+6WCwYRZQgRAgBIiPpjPJ/5k/Pf159Xe63flKD67rnk2MLRYhzKEKhCUMASJSaZb1K62Lef69dP210npZ1z2bGFvsfc+05lAFwhKGANHmHqi8Lo5TXi8n6YHec88mxhZjDxTCHKpAWMIQIOwD2QeyDwSWMASI+Hsg54GcB3IeCEsYAkSLPQN18LV+pZNHOQAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_6e__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACA0lEQVR42u3asUrDQBgH8ERdhT6BDiKCk4NTQRCkoLPg0lGcfAFxKg4i7oqLo4vgbKEIguAjCFIcfANRQhcFt5DBYKOJvdTfb0qlTY7Ln+8+zouTZBCNwsXFVXrdbm9G1NOEKUCAECAECAECAUKAECAECAQIASJcU0V/8HGyUM6TG4dmXwVCgECAGJV4mPNApfU9OSZ3H70JFQgBAgEiCmEfKNv3nG88//gB29ezZlkFAgFCgAi6B/pN39O7uUuvW2srZlYFAgFCgBir80B5fQ8qEAgQAsQ490BV9D3Z/Sdng1QgBAgEiD8Qvx7PBDUgPZAKhACBABEF/r+wKtgTUoEQIBAg6toD3T+8pNfNxYZZVoFAgBAgguuBprfW0w9vl92gBtdqbXz5917v2ptTgRAgBMgUIEAIEAKEAEExU+399/TD2VI9Bn26s+zNqUAIEAJkCijtPFD2HE9UwdkgVCAQIASIQMTd7m2hHxwcdMwaKhAChAAhQAgQCBACRP3EzeaqWUAFQoAQIP5dD5Qkg2+/ND8/9+13+v2nQg8u655VjK0uQphDFQhLGALEuPVAeetip3OUud4rtF6Wdc8qxlb3vmdUc6gCYQlDgBjnHii7LubJrpfD9EC/uWcVY6tjDxTCHKpAWMIQIOwD2QeyDwSWMAQI54Ei54GcBwJLGAJEuD4BKXXEGdj9YCgAAAAASUVORK5CYII="
SPRITE_DATA["yard_6e__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACHElEQVR42u3dTysEYRwH8Bl/bpSb9kKSi5PzliIp3oCLo1egHESyVkouri7u8gZsSSnlJbhI8g7EEXGb5mCya2fsM+PzOc1qd+bpmW+/59fs04pHa+NRL+zvHSTHO7vbEeXUZwoQIAQIAUKAQIAQIAQIAQIBQoAI10CnH7hf/8zlwmfmXgUCAUKA6J24nf1AefU9WaaOY3dCBUKAQICIQngOlO57Tpeffn2BtYtxs6wCgQAhQATdA3XT91xe3STHiwuzZlYFAgFCgKjUfqCsvgcVCAQIAaLKPVARfU/6+ZO9QSoQAgQCxB+IX47GghqQHkgFQoBAgIgC/y6sCJ4JqUAIEAgQZe2Bbu+ek+P69IhZVoFAgBAgguuBhleWkhev562gBjc5MfHt3x8eH905FQgBQoBMAQKEACFACBB0ZmB16z15cTJTjkFvzA+5cyoQAoQAmQJy2w+U3scTFbA3CBUIBAgBIhBxq3Xd0QeazYZZQwVCgBAgBAgBAgFCgCifuF6fMwuoQAgQAsS/64FGaz//X/f++O3H93x8DnZ04bzOWcTYyiKEOVSBsIQhQEQV+43ErHWx0ThMHW9++/6s9TKvcxYxtrL3Pb2aQxUISxgCRFSx50DpNS+9LmZJr5ft9EDdnLOIsZWxBwphDlUgLGEIEFXugdp5ThC18b1JXucsYmxVfQ5U9ByqQFjCECDsB7IfyH4gsIQhQJTGF/+Ft5LVP4f7AAAAAElFTkSuQmCC"
SPRITE_DATA["yard_6e_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB3UlEQVR42u3dMUoDQRQG4IkkCoJgHyGNleAFIoIggl7AxiPoAcRA2CbgBSw9gwcQK8ELCJaiYHorC2Nht6RwWTQbnRm/r1qIDsv4895jHEir11sPpGkwKMrn0aj4k3dY8GdAgBAgBAgBAgFCgBAgBAgECAEiXm1bkIf74/dG1tm8WFSB0MIQIP6DlvtA5p5Z5iEVCC0MASI4ByJClwfPP5+xQq92HlKB0MIQIMxAxO765rZ83tvd/tb8VDUPqUBoYQgQZiBynodUILQwBAgzECGzO0CzzEMqEFoYAkRwJ5oM7kGrQAgQAkRwDoS5RwVCgBAgzEAk6e7htXzub6yqQGhhCBCYgaLT7a5VfPIY1XuuHO6rQGhhCBAChACBACFApKd9srVkFyJx9ZTGex6dfahAaGEIEP4XRvjNOz0xrKMCIUAIEBlo9fs7doHScFioQGhhCBACBAKEACFABOdAoAIhQAgQmWiPxy9ffjCZvNX+cqezXPszTa2Topj3sKk1VSC0MASIkMF3ZVT1xaI4n3o+re2XTa2T09wTwx7OY00VCC0MASK3GWi6L1aZ7pdV/XuWdVKfgWLbw3msqQKhhSFAOAdyDuQcCLQwBIj0vzfefSD3gdwHQgtDgMjYJ28irrkBniRFAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_6e_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB10lEQVR42u3cMUoDQRQG4FlNK9hYW0gQrK0CgiAB0wmCzZZi5QXEIqT0ArGzTGkviJXgEQQJFt7AJtgo2C1buCyajc6O31ctYoZl/HnvMQ7JZrO3QDtNJtfFc54f/sk7LPkzIEAIEAKEAIEAIUAIEAIEAoQAEa+OLUjDx3izkXWWT59UILQwBIj/IHMfyNwzzzykAqGFIUAE50BE6Grw8uPPHo/Xa+chFQgtDAHCDETsbu/ui+f+3s635qeqeUgFQgtDgDADkfI8pAKhhSFAmIEIid0BmmceUoHQwhAggjvRJHAPWgVCgBAggnMgzD0qEAKEAGEGopUeHl+L597WqgqEFoYAgRkoOv3+4Muf3xzE9Z4rR/sqEFoYAoQAIUAgQAgQ7dO5PNm2C9FYa8Vb5ufvKhBaGAKE/4URfvNOTwzrqEAIEAJEArJeb9cuUBgORyoQWhgChACBACFACBDBORCoQAgQAkTq3xPd7W7Ufng6fa79nabWaaOY97CpNVUgtDAEiBRmoKq+OBpdlJ7PavtlU+ukNPfEsIeLWFMFQgtDgEhtBir3xSrlflnVv+dZp+0zUGx7uIg1VSC0MAQI50DOgZwDgRaGAOE+UHAfyH0gECAEiHh9Aj0wv9/kfvacAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_6e_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB6klEQVR42u3cwSpEURgH8HMZO8pOVtMkG48wpUiKF7DxFMpCZIyk7DyBZ/AAslIewUaJN7BHY3e7C7fB3BnnHL/f6pZxuh3/vu/rzEmxsNgOpOns9Lx8Pj45+pN3mPJnQIAQIAQIAQIBQoAQIAQIBAgBIl4tW5CHx71BI+ssXxYqEFoYAsR/ULgPZO4ZZR5SgdDCECCCcyAidLX98vsZK7SHzkMqEFoYAoQZiNjd3N6Vz5sbqz+an+rmIRUILQwBwgxEzvOQCoQWhgBhBiJkdgdolHlIBUILQ4AI7kSTwT1oFQgBQoAIzoEw96hACBAChBmIJN0/vJbP3ZV5FQgtDAECM1B0ljqdmp88RfWecztbKhBaGAKEACFAIEAIEOlp7a/P2oVIXD+n8Z67h+8qEFoYAoTvwgiTvNMTwzoqEAKEAJGBottdswuUer2+CoQWhgAhQCBACBACRHAOBCoQAoQAkfv/iZ4u3ob+8sdgZuhnmlonRTHvYVNrqkBoYQgQIYM70XV9sd+/qDwffPn5ar9sap2c5p4Y9nAca6pAaGEIECGDc6Bqz6v2xTrVflnXv0dZJ/UZKLY9HMeaKhBaGAJEbjPQd84JQs33Jk2t8x/OgSa5h+NYUwVCC0OAcB/IfSD3gUALQ4BIxidiSbDKFeH28gAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_7e"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACFklEQVR42u3awSsEURwH8BmtFCdFKWodHBRnipSScnVycHX0B4jUpJQ/wNE/4OS6JaXk4qw4OlDKwYkSB7c1BxvDjn1vfD6n2W135vX22+/9evvSen0s6YStrax5vbubJcSpyxQgQAgQAoQAgQAhQAgQAgQChAARrlrRLzSGetry4DNzrwKBACFAdE76nfNA7ep7Wlm6f/FLqEAIEAgQSQj7QPm+p3Fw+fP+Zm3SLKtAIEAIEEH3QL/pe45PPv7dWlyYM7MqEAgQAkSlzgO16ntQgUCAECCq3AOV0ffk95+cDVKBECAQIP5AejU9EdSA9EAqEAIEAkQS+H9hZbAnpAIhQCBAxNoDXTw+Na+n+vvMsgoEAoQAEVwPNH4423xxvXIe1OCGh0c+fX959KEj49k/ty+lAiFACBACBAKEACFARKu2uvnWfLEdyaCPbgb/7Fn5Paf12R6JUYEQIASICp4Hyp/jSUo4G1TYwKBfSAVCgECAKEPaaJwW+sLOTmbWUIEQIAQIAUKAQIAQIOKTzszMmwVUIAQIAeK/qd3d3X75odfX5y8/093dW+jB7bpnGWOLRQhzqAJhCUOAiFRar48VWhezbC93vVFovWzXPcsYW+x9T6fmUAXCEoYAUeUeKL8utpJfL7/TA/3mnmWMLcYeKIQ5VIGwhCFA2AeyD2QfCCxhCBDx90DOAzkP5DwQljAEiAp7B/5ztvmVms/nAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_7e__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACHElEQVR42u3asUsbURwH8DtxcyqYtQgSKNhRFFIEUQJ2LA4OGbWLf0EtFEKm/gVddHVwENeAKELpUjoKCqEgrh2cDpcO3Y4bPPSaXPLu8vlMl5DcPd59+b0fjxcnyWM0CcfHp+l1p7MdUU0zpgABQoAQIAQIBAgBQoAQIBAgBIhwzRb9w/3G8mievHtg9lUgBAgEiEmJX3IeaGR9T47Xl7+8CRUIAQIBIgphHyjb9/SPrv/7AVt7b82yCgQChAARdA80TN9zfvE9vW5vrplZFQgECAGiVueB8voeVCAQIASIOvdAZfQ92f0nZ4NUIAQIBIgxiG9Wl4IakB5IBUKAQICYxh5IP6QCIUAgQESBnwfK8/MhSa9XXs2ZZRUIBAgBIrge6M3Ju/TD7c6PoAbXbr9/8vsPC38mMp79Q/tSKhAChAAhQCBACBACRGXNdj7/TT98qcigz+4aY3tWds/p28dliVGBECAEiBqeB8qe44lKOBtU2HzDG1KBECAQIMoQ9/tXhf7Q63XNGioQAoQAIUAIEAgQAkT1xK3WullABUKAECCmrgdKksdnf9RsLj77m8Hgd6EHj+qeZYytKkKYQxUISxgCRN16oLx1sdv9mrn+VGi9HNU9yxhb1fueSc2hCoQlDAGizj1Qdl3Mk10vX9IDDXPPMsZWxR4ohDlUgbCEIUDYB7IPZB8ILGEIEM4DRc4DOQ8EljAEiHD9A9qAx53dQ9I1AAAAAElFTkSuQmCC"
SPRITE_DATA["yard_7e__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACMklEQVR42u3cPUscQRgH8F1fKm0Citj4gk1AawVFMIiQ1soirR/BQhTxVAQLP4JfIFXaAxEFSWMtaClpU9holYSkO7dw8U53vJnN71fdyd3uMPfnmYfZwXxkdDzrhoO9w9brnd3tjDT1mAIECAFCgBAgECAECAFCgECAECDi1dfpFy7GBiu58aW5V4FAgBAguidv5zxQVX1PmaUfD34JFQgBAgEii2EfqNj3NE+uX32Dz+szZlkFAgFCgIi6B3pL33N69vR0a2V50cyqQCBACBC1Og9U1vegAoEAIUDUuQcK0fcU95+cDVKBECAQIN5BfjM3HdWA9EAqEAIEAkQW+bOwEOwJqUAIEAgQqfZAV/ePrdezHwbMsgoEAoQAEV0P9PHrQuvN7dr3qAY3NTn57N9XJ352ZTzH5/alVCAECAFCgECAECAEiGT1fdn63Xqzk8igv90Nv9u9intOG58GJUYFQoAQIGp4Hqh4jicLcDaoY0PDfiEVCAECASKEvNm86OgL+/sNs4YKhAAhQAgQAgQChACRnnx+fsksoAIhQAgQ/10PNDI6/uKHevNfL37mz9/+jm5c1TVDjC0VMcyhCoQlDAEiq9n/SCxbFxuNo8LrzWc/X7ZeVnXNEGNLve/p1hyqQFjCECCymu0DFde84rpYprhettMDveWaIcaWYg8UwxyqQFjCECDq3AO1s0+QtfHcpKprhhhbXfeBQs+hCoQlDAHCeSDngZwHAksYAkQy/gGIF7kNyx+PLAAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_7e_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB5UlEQVR42u3dMUoDQRQG4IkkCFpZCHZpLCysLRIEQQTvYGvpAcRA2CaQQ3gBK1tBrOysPYCFAcHCSkGiYLekyLJoNmZ28n3VQswQxp/3HpOBNNrt7UA99XpZ/jwYZAv5DCv+DQgQAoQAIUAgQAgQAoQAgQAhQMSraQvScLO1Wsk6xy+fKhBaGALEMmi4D2TumWUeUoHQwhAggnMgYpyTLh///t7T3dJ5SAVCC0OAMAMRu9u7+/z56HD/V/NT0TykAqGFIUCYgUh5HlKB0MIQIMxAhMTuAM0yD6lAaGEIEMGdaBK4B60CIUAIEME5EOYeFQgBQoAwA1FLD2/v+fPexroKhBaGAIEZqNBZdzHnLtdPm9Nf+H6Nan92rroqEFoYAoQAIUAgQAgQ9dNc1JlHXRSezSyxk4svFQgtDAHCd2GE/7zTE8M6KhAChACRgEanc2AXyPX7mQqEFoYAIUAgQAgQAkRwDgQqEAKEAJGI5mj0PPWF8fij9M2t1lrp31S1Th3FvIdVrakCoYUhQIQEfiujqC9m2XDi+by0X1a1TkpzTwx7OI81VSC0MASI1Gagyb5YZLJfFvXvWdap+wwU2x7OY00VCC0MAcI5kHMg50CghSFA1P93490Hch/IfSC0MASIhP0AG0qyithxmZgAAAAASUVORK5CYII="
SPRITE_DATA["yard_7e_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB2klEQVR42u3cIUsEQRgG4Fm5ZjJYLXJgMIrhRJATwW7c7H8Qw3HRX2DSeMEgVkG02MRoOwTxD5gWi8G2XHBZ9Pa82bnnScvhDsf48n0f42BWFJ+BdhqNrsvnPD+ay3dY8mtAgBAgBAgBAgFCgBAgBAgECAEiXh1bkIb3/lYj66w9PKtAaGEIEIsgcx/I3DPNPKQCoYUhQATnQETo9uLlz+8e9jdr5yEVCC0MAcIMROzu7h/L54P93V/NT1XzkAqEFoYAYQYi5XlIBUILQ4AwAxESuwM0zTykAqGFIUAEd6JJ4B60CoQAIUAE50CYe1QgBAgBwgxEKz19FOXz9sqyCoQWhgCBGajS+fF8zl1u3lZ//Pwysv3ZuNpRgdDCECAECAECAUKAaJ/OvM482qLqbGaR5adfKhBaGAKEv4UR/vNOTwzrqEAIEAJEArJeb88uUBoMhioQWhgChACBACFACBDBORCoQAgQAkTq/ye6212vfXk8fq39mabWaaOY97CpNVUgtDAEiBRmoKq+OByeTTyf1PbLptZJae6JYQ9nsaYKhBaGAJHaDDTZF6tM9suq/j3NOm2fgWLbw1msqQKhhSFAOAdyDuQcCLQwBAj3gYL7QO4DgQAhQMTrG2uAw0eVqcJ/AAAAAElFTkSuQmCC"
SPRITE_DATA["yard_7e_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB8klEQVR42u3cMUoDQRQG4FmNlTYWIjbaWlhbRISIeApbj2AhijEigofwAla2ggiCnbUHEFsLG600aLdskSVqNsns5PuqhcQhjD/vPSZDssWllUA9nZ2e58/HJ0dj+QxT/g0IEAKEACFAIEAIEAKEAIEAIUDEq2EL0nC/PFfJOq2XdxUILQwBYhJk7gOZewaZh1QgtDAEiOAciAjdXD79f8baW+s7D6lAaGEIEGYgYnd795A/72xv/ml+KpuHVCC0MAQIMxApz0MqEFoYAoQZiJDYHaBB5iEVCC0MASK4E00C96BVIAQIASI4B8LcowIhQAgQZiBq6fHtI39en59VgdDCECAwA5Xa3xrPucv180LvF7qvUe3P6tWGCoQWhgAhQAgQCBACRP00xnXmURelZzMTbPfwSwVCC0OA8F0YYZR3emJYRwVCgBAgEpA1my27QK7d7qhAaGEIEAIEAoQAIUAE50CgAiFACBCp/070dPbZ94+73zN931PVOnUU8x5WtaYKhBaGABESuBNd1hc7nYvC80HP9xf7ZVXrpDT3xLCHw1hTBUILQ4AICZwDFXtesS+WKfbLsv49yDp1n4Fi28NhrKkCoYUhQKQ2A/3mnCCUfG9S1TqTcA40yj0cxpoqEFoYAoT7QO4DuQ8EWhgCRG38ABdZtJvy2xymAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_8e"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACH0lEQVR42u3asUsbURwH8LuSUKhLFqcU0kEHJ4ujIhRKV7GzS4eOQnUTsxyBgJsOdevQ/6Clk1CEgriKi3bo0qFOXZyEooNbckODPXNn3rt+PtMlJHePly+/9+PlpZ3OTDIJ3W42uO73s4Q4PTIFCBAChAAhQCBACBAChACBACFAhKtR9Aut1S8lPfrE7KtACBAIEEH3QOX1PUP7ZwtmXwVCgECACK4Hyvc9b97O3fsBHz98N8sqEAgQAkTQPdA4fc/Xw6PB9auXy2ZWBQIBQoCo1XmgUX0PKhAIEAJEnXugKvqe/P7T5ecVv4oKhACBAFG1dP7deVAD0gOpQAgQCBBJ4P+FVcGekAqEAIEAEWsPdPlj+H9Za9b5aBUIBAgBIrwe6HRzb/Di+e5GUINrt5/+9f3Xz35PZDzvj/9IjAqEACFACBAIEAKEABGrxtr2zfDVdByD/vTz4Qaa33NaX3osMSoQAoQAUcPzQPlzPEkFZ4OKmvL7qEAIEAgQ1UgPDr4V+kKvl5k1VCAECAFCgBAgECAEiPiki4svzAIqEAKEAPG/aVxc/LrzQ9fXV3d+ptl8UujBZd2zirHFIoQ5VIGwhCFARCrtdGYKrYtZtpO73iq0XpZ1zyrGFnvfM6k5VIGwhCFA1LkHyq+Lo+TXy3/pgca5ZxVji7EHCmEOVSAsYQgQ9oHsA9kHAksYAkT8PZDzQM4DOQ+EJQwBosZuATC0tQOfAezBAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_8e__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACFElEQVR42u3aIUgDURgH8DuxWSx2RRbEoME0EARZMIpxxaBFg9pkaRjEpsmiwWIUqyCCIJgMJg1DtFssw2KwzQseerpz787fL93Gdvd4+/O9j7cXt9uvUS8cH590ruv1hYhi6jMFCBAChAAhQCBACBAChACBACFAhKs/6xeqjceuPHh13OSrQAiQKUCA6Jn4O+eButX3pLneHvFLqEAIEAgQUQj7QMm+Z3Fp7McPODq8N8sqEAgQAkTQPdBv+p7zi6vOdW122syqQCBACBClOg+U1vegAoEAIUCUuQfKo+9J7j85G6QCIUAgQPyBeGLtLqgB6YFUIAQIBIj/2APph1QgBAgEiCjw80BpXlof/5cNVpyPVoFAgBAgwuuBbjf2Oi8md9eDGlytNvfp+/PDzz0Zz8rBjcSoQAgQAoQAgQAhQAgQRdVfb7x9vBoqxqBPn/5uoMk9p/3lKYlRgRAgBIgSngdKnuOJcjgblNWA30cFQoBAgMhHfHZ2mekLW1tNs4YKhAAhQAgQAgQChABRPHG1OmMWUIEQIASIf9cDtduvX36oUhn98jOt1kOmB3frnnmMrShCmEMVCEsYAkTZeqC0dbHZ3Elcb2ZaL7t1zzzGVvS+p1dzqAJhCUOAKHMPlFwX0yTXy+/0QL+5Zx5jK2IPFMIcqkBYwhAg7APZB7IPBJYwBAjngSLngZwHAksYAkS43gHftsYH4kjzJgAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_8e__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACNUlEQVR42u3cMUgbURgH8LuqUx26SOpkg3ToVOkoCJXSwbFLF5cO3bXgIBYxVQQHQRc3h84uHRVEWuheXKpDF0fBxaFbFd2SGwwmzb3mvevvN13kcvd4+fO9j7uHeW10LOuHtU/rzePllY8ZaXpgChAgBAgBQoBAgBAgBAgBAgFCgIjXYLdfePx2v6Rb/zD7KhACBAJE1D1QeX1Py87PF2ZfBUKAQICIrgcq9j3v3j/76xt83j01yyoQCBACRNQ9UC99z+HR9+bx61dTZlYFAgFCgKjUfqB2fQ8qEAgQAkSVe6AQfU/x+dP53oxfRQVCgECACC1/PncS1YD0QCoQAgQCRBb5u7AQPBNSgRAgECBS7YEuf7Xelz16an+0CgQChAARXw90/GG7+WFiaz6qwY3X63f+/c2Ti76MZ/Prb4lRgRAgBAgBAgFCgBAgUjU4u3TV+jSSxqC/nP27gRafOS1MD0uMCoQAIUBUcD9QcR9PFmBvULce+n1UIAQIBIgw8oODb119YXW1YdZQgRAgBAgBQoBAgBAg0pNPTr40C6hACBACxH/XA9VGx+49aSD/c+851zdDXd24rGuGGFsqYphDFQhLGAJEVrH/kdhuXWw0NgrHi3ee3269LOuaIcaWet/TrzlUgbCEIUBkFXsOVFzziutiO8X1spMeqJdrhhhbij1QDHOoAmEJQ4Cocg/UyXOCrIP3JmVdM8TYqvocKPQcqkBYwhAg7AeyH8h+ILCEIUAk4xZ1rLc9M22WSAAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_8e_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB5ElEQVR42u3doUpDURgH8DPZEEwr5hUNvsJkIIhV7BaD0WITB+OWgdFH8A2UVTH5AnaLwfUVLTPY5sIuF93mzjn7/dJF3VGOf77v4+zAaq3WTiBN3W4xee73i5X8DRv+DQgQAoQAIUAgQAgQAoQAgQAhQMSrbgvy0DwZLGSd0cOxCoQWhgCxDmruA5l75pmHVCC0MASI4ByICJ2d7/35tXdhUDkPqUBoYQgQZiBi9/j0PHk+Ouz8an4qm4dUILQwBAgzEDnPQyoQWhgChBmIkNkdoHnmIRUILQwBIrgTTQb3oFUgBAgBIjgHwtyjAiFACBBmIJI0ev15n6u52wkqEFoYAgRmoDIX+5sr+b33b9szv/4R2f68XN6qQGhhCBAChACBACFApKe+qjOPVJSdzayz0+svFQgtDAHCe2GE/7zTE8M6oakCoYUhQCSv1m4f2AUmer1CBUILQ4AQIBAgBAgBIjgHAhUIAUKAyER9OHyf+Y3x+LPyxY3GVuXPLGqdFMW8h4taUwVCC0OACBl8VkZZXyyKm6nnq8p+uah1cpp7YtjDZaypAqGFIUDkNgNN98Uy0/2yrH/Ps07qM1Bse7iMNVUgtDAECOdAzoGcA4EWhgCR/ufGuw/kPpD7QGhhCBAZ+wZ6ObAFli1btAAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_8e_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB3ElEQVR42u3cMUoDQRQG4InkAGk8gMgW9toEAoJ4AsttLPQAdpIipBJLq9wgpXgAsRKs7SyC6BFsgo2FXUzhsshuzMzk+6oFzRgmP+89JoOd+fwzkKbp9HbxXJYna3kPWz4GBAgBQoAQIBAgBAgBQoBAgBAg4tW1BXnoD99aWefpakcFQgtDgNgEHfeBzD1N5iEVCC0MASI4ByJCp2d7DWasl9p5SAVCC0OAMAMRu/uHx8Xz8dHgT/NT1TykAqGFIUCYgch5HlKB0MIQIMxAhMzuADWZh1QgtDAEiOBONBncg1aBECAEiOAcCHOPCoQAIUCYgUjSx+zne65eMQgqEFoYAgRmoCqT8/21/N279+3ff3AwiWp/ni9uVCC0MAQIAUKAQIAQINLTXdeZRyoqz2Y2WDn8UoHQwhAgfBdG+M87PTGsE3oqEFoYAkTyOv3+oV1gYTQaq0BoYQgQAgQChAAhQATnQKACIUAIELn/n+ii2K198Wz2Wvs7ba2Topj3sK01VSC0MASIHGagqr44Hl8vPV/W9su21slp7olhD1expgqEFoYAkdsMtNwXqyz3y6r+3WSd1Geg2PZwFWuqQGhhCBDOgZwDOQcCLQwBwn2g4D6Q+0AgQAgQ8foGQpbDeaRRkfIAAAAASUVORK5CYII="
SPRITE_DATA["yard_8e_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB9UlEQVR42u3csS5DURgH8FNqM3QRTCaDV2jShIjBC1gsBi8gMQhRFZEYPYLZYuwgJi9gtxiNFhPCVndwU/S2Pef095saaY/m+Of7vpx7oja/uBRI09npee/18cnRWL7DlD8DAoQAIUAIEAgQAoQAIUAgQAgQ8arbgjwsbHUrWef5elMFQgtDgJgENfeBzD2DzEMqEFoYAkRwDkSEdnZX/v3Zq9DtOw+pQGhhCBBmIGJ3e3ffe72x3vrT/FQ2D6lAaGEIEGYgcp6HVCC0MAQIMxAhsztAg8xDKhBaGAJEcCeaDO5Bq0AIEAJEcA6EuUcFQoAQIMxAJOnl8fs5V2O5FVQgtDAECMxAZfbXZsfye2+e5n78+Wtk+/Owd6kCoYUhQAgQAgQChACRnvq4zjxSUXY2M8m2D99VILQwBAjPwgijvNMTwzqhoQKhhSFAJK/WbK7aBXra7Y4KhBaGACFAIEAIEAJEcA4EKhAChACR+/+Jnq699f3wx+dM3/dUtU6KYt7DqtZUgdDCECBCBneiy/pip3NReH3w4/uL/bKqdXKae2LYw2GsqQKhhSFAhAzOgYo9r9gXyxT7ZVn/HmSd1Geg2PZwGGuqQGhhCBC5zUC/OScIJc9NqlpnEs6BRrmHw1hTBUILQ4BwH8h9IPeBQAtDgEjGF5oOshBB4XHIAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_9e"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACAElEQVR42u3bsUrDUBQG4EQqipuDOChk6SOIiiII4kOIr+ADFLuEguDka7g7iCCC4KLiYygogm4i1MEtZDDYaGJv4vdNqdgknPycewi3cZJ0o3Ho99Ps+OAgjWimCSVAgBAgBAgBAgFCgBAgBAgECAEiXJ2yX7i5ua3kwicnp6qvAyFAIECMSzzKfqCq5p4iKyvLnoQOhACBABGF8B4oP/ccP8/++AI7c6+qrAOBACFABD0D/WbuOb+4yo63tzZUVgcCAUKAaNV+oKK5Bx0IBAgBos0zUB1zT/79k71BOhACBALEH4gfH1+CuiEzkA6EAIEA8R9nIPOQDoQAgQARBb4fqMj19V12vLq6pMo6EAgQAkRwM9D8ey/78DR9GNTNLSwsfvn3h4d7T04HQoAQICVAgBAgBAgBgnI6u/sf2Yejo2bc9N76lCenAyFACJASUNl+oPw+nqiGvUHoQCBACBCBiM/OLkt9YTBIVQ0dCAFCgBAgBAgECAGieeK1tU1VQAdCgBAg/pvOKL8zHw7fvv2fycmZUheu6px13FtThFBDHQhLGAJEQ8VJ0i21LqbpYe64V2q9rOqcddxb0+eecdVQB8IShgDR5hkovy4Wya+Xo8xAvzlnHffWxBkohBrqQFjCECC8B/IeyHsgsIQhQDR/BrIfyH4g+4GwhCFAtNgn9JO4i7uY+lAAAAAASUVORK5CYII="
SPRITE_DATA["yard_9e__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB+ElEQVR42u3asUpCURgH8HvDoQaHhugBwjdoECEIwqG5KZx7B2kSJyfH3kCamhMkCFocegNpN4IaRGxoaLvcIdGb3jzXfr/pKno9HP985+PcE0+ns2gTer275LrRuIgoph1TgAAhQAgQAgQChAAhQAgQCBACRLhKWb8wmczMGioQAoQAUXTxMueB8u57yuU9/4QKhACBABGFsA+U7ntu3/Z//QOXBx9mWQUCAUKACLoHWqXvGTw8Jdf1sxMzqwKBACFAbNV5oHl9DyoQCBACxDb3QHn0Pen9J2eDVCAECASIPxCPx+9BDUgPpAIhQCBARIE/C8uDPSEVCAECAaKoPdBw+JxcV6vHZlkFAgFCgAiuBzr8bCYvXnc7QQ2uXj//8f3B4N4/pwIhQAiQKUCAECAECAGCbEqN66/kRbdbjEHfXHm+pgIhQCBArO88UPocT5TD2SBUIBAgBIhAxP3+Y6YvtNsts4YKhAAhQAgQAgQChABRPHGtdmoWUIEQIASIf9cDTaezhR+qVI4WfmY0esn0w+u6Zx5jK4oQ5lAFwhKGALFtPdC8dbHV6qSum5nWy3XdM4+xFb3v2dQcqkBYwhAgtrkHSq+L86TXy2V6oFXumcfYitgDhTCHKhCWMAQI+0D2gewDgSUMAcJ5oMh5IOeBwBKGABGubzw2xr+zb386AAAAAElFTkSuQmCC"
SPRITE_DATA["yard_9e__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACGklEQVR42u3cQSsEYRgH8BlWObg4aHPS5gNIOUgpkg8hX8NBJGulnHwNdwdtSSmXPSj5AHIlxVUhbtMcdrJrZ+w74/c7De3Ovj3773mfxpu4Pj0TDcPhwVFyvbe/G1FOI0qAACFACBACBAKEACFACBAIEAJEuGr9vuHu9jaXDz47O1d9HQgBAgFiWOJezgPlNfdkmZuf903oQAgQCBBRCM+B0nPP6fPkrz9gY+pVlXUgECAEiKBnoEHmnovL6+R6fW1ZZXUgECAEiEqdB8qae9CBQIAQIKo8AxUx96SfPzkbpAMhQCBA/IH48fElqAWZgXQgBAgEiP84A5mHdCAECASIKPDzQFk6nZvkenFxQZV1IBAgBIjgZqD623byw9P4cVCLm200uv7+/uHBN6cDIUAIkBIgQAgQAoQAQX9qmzsfyQ8nJ+VY9NbqhG9OB0KAECAlILfzQOlzPFEBZ4PQgUCAECACEbfbV329odVqqho6EAKEACFACBAIEAJE+cRLSyuqgA6EACFA/LsZqD498+OLRuP3H1/z+TXW1wfndc8i1lYWIdRQB8IWhgARVex/JGbti83mcep6u+vrs/bLvO5ZxNrKPvcMq4Y6ELYwBIioYs+B0nteel/Mkt4ve5mBBrlnEWsr4wwUQg11IGxhCBBVnoF6eU4Q9fB3k7zuWcTaqvocqOga6kDYwhAgnAdyHsh5ILCFIUCUxjcqW7qM997C+QAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_9e_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB00lEQVR42u3dMUoDQRQG4IkkCHZWFhHSeAQxISII4im8ggcIBsI2gdzE0gOIlU0iHsLCVPYixMJu2cIlSDY6M35ftaAOy+Tnvcc4kFavdxRI03hclM/TafEn77DjY0CAECAECAECAUKAECAECAQIASJebVuQh8XiqZF1+v0TFQgtDAHiP2i5D2Tu2WQeUoHQwhAggnMgInT7tt/IjFU3D6lAaGEIEGYgYnf/8Fg+X16c/Wh+qpuHVCC0MAQIMxA5z0MqEFoYAoQZiJDZHaBN5iEVCC0MASK4E00G96BVIAQIASI4B8LcowIhQAgQZiCSNJ8/l8+DwbEKhBaGAIEZKDrd7mES73nwMVKB0MIQIAQIAQIBQoBIT/v6dNcuROLuJY33vLr5VIHQwhAg/C+M8Jt3emJYRwVCgBAgMtAaDs/tAqXJpFCB0MIQIAQIBAgBQoAIzoFABUKAECAy0V4uX7/9wWr1vvaPO529tb/T1DopinkPm1pTBUILQ4AIGXxXRl1fLIpZ5Xm0tl82tU5Oc08Me7iNNVUgtDAEiNxmoGpfrFPtl3X9e5N1Up+BYtvDbaypAqGFIUA4B3IO5BwItDAEiPS/N959IPeB3AdCC0OAyNgX4/SxB4OTpEcAAAAASUVORK5CYII="
SPRITE_DATA["yard_9e_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB1klEQVR42u3cMUoDQRQG4FlJY5HCQjyA5AYpQkAQZAtrK0ntHYJFSOkJvEGwyl5ArGxSeIPgCSwsQtDCwm5J4bJoNjo7fl+1iBmW8ee9x2QwW6/fAu00m83L59Ho4k/eYc+fAQFCgBAgBAgECAFCgBAgECAEiHh1bEEaVqtmvtPsdvdVILQwBIj/IHMfyNyzzTykAqGFIUAE50BE6O7l4MefvQyvtfOQCoQWhgBhBiJ29w+P5XN+dvKt+alqHlKB0MIQIMxApDwPqUBoYQgQZiBCYneAtpmHVCC0MASI4E40CdyDVoEQIASI4BwIc48KhAAhQJiBaKXF4ql8Hgz6KhBaGAIEZqDo5Pn5lz8viiKq9zx6H6tAaGEIEAKEAIEAIUC0T+f2qm8XonHYirccXX+oQGhhCBC+CyP85p2eGNZRgRAgBIgEZMPhqV2gNJlMVSC0MAQIAQIBQoAQIIJzIFCBECAEiNT/T3Svd1z74eXyufZ3mlqnjWLew6bWVIHQwhAgUpiBqvridHqz8Tyu7ZdNrZPS3BPDHu5iTRUILQwBIrUZaLMvVtnsl1X9e5t12j4DxbaHu1hTBUILQ4BwDuQcyDkQaGEIEO4DBfeB3AcCAUKAiNcn6knCm0QJ5BsAAAAASUVORK5CYII="
SPRITE_DATA["yard_9e_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB40lEQVR42u3cMUoDQRQG4FmNnY1VsJLgASRgEQKCIp7Ca1gExRgRwZtYegCxskkhBG9g7wUEFe2WLVyiZBNnJt9XbRGHZfx57zEZUrQ3twJpurq8Lp/PL87+5R1W/BsQIAQIAUKAQIAQIAQIAQIBQoCIV8sW5OF5MmlknZ1uVwVCC0OAWAaF+0DmnlnmIRUILQwBIjgHIkK3rxuNzFh185AKhBaGAGEGInb3D4/l89Hh3p/mp7p5SAVCC0OAMAOR8zykAqGFIUCYgQiZ3QGaZR5SgdDCECCCO9FkcA9aBUKAECCCcyDMPSoQAoQAYQYiSePxU/nc6+2qQGhhCBCYgaKz3ekk8Z7tt4EKhBaGACFACBAIEAJEelonB+t2IRJ3L2m85/HphwqEFoYA4bswwiLv9MSwjgqEACFAZKDo9/ftAqXhcKQCoYUhQAgQCBAChAARnAOBCoQAIUDk/jvRq8X71D/+/Fqb+pmm1klRzHvY1JoqEFoYAkTI4E50XV8cjW4qz4MfP1/tl02tk9PcE8MezmNNFQgtDAEiZHAOVO151b5Yp9ov6/r3LOukPgPFtofzWFMFQgtDgMhtBvrNOUGo+d6kqXWW4RxokXs4jzVVILQwBAj3gdwHch8ItDAEiGR8A/4nsy6EuuzCAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_12e"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACHElEQVR42u3asUsbURwH8DtJFAShSydLz8FJEJxTCkIp1LFLl46O+gdIXQ5BkM4tdHGXLh0NlIIg+g8Izi00k4tUKGg6dDtuaDBncsl7189nuoTk7vHy5fd+vLw0y5aTadjdzYvr/f08IU4zpgABQoAQIAQIBAgBQoAQIBAgBIhwtap+4WLrbiwPPjL3KhAIEALE9KTDnAcaV98zyOrHWb+ECoQAgQCRhLAPVO57Djd+PPgBm8eZWVaBQIAQIILugUbpe75+Oy2uX754bmZVIBAgBIhGnQca1PegAoEAIUA0uQeqo+8p7z85G6QCIUAgQExA+uv906AGpAdSgRAgECCSwP8Lq4M9IRUIAQIBItYe6PzyurjurDwyyyoQCBACRHA90MKbV8WLm8/doAa3uPjkn++/Xrqayng+nN1KjAqEACFACBAIEAKEABGr1tt3f4oXn9biGPSX748n9qzyntP2szmJUYEQIASIBp4HKp/jSWo4G4QKBAKEABGItNs9qfSFvb3crKECIUAIEAKEAIEAIUDEJ+101s0CKhAChADxv2n1ej/v/VC///vez7Tb85UePK571jG2WIQwhyoQljAEiEilWbZcaV3M84PS9U6l9XJc96xjbLH3PdOaQxUISxgCRJN7oPK6OEh5vRymBxrlnnWMLcYeKIQ5VIGwhCFA2AeyD2QfCCxhCBDx90DOAzkP5DwQljAEiAb7C2AKuX6PGoiaAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_12e__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACEklEQVR42u3asSuEYRwH8PflVmWxoiRlMpiulNKVG6UsN8rCPyDTZZDspGS0KBldSSllMitJMVtEl4Wyvb2Di+Ne97yvz2d677p736fnvv2eX889cbP5GnXDwcFRcl2rzUfkU48pQIAQIAQIAQIBQoAQIAQIBAgBIlyldr/wvj3WmSf3b5h9FQgBAgGiW+LvnAfqWN/TQu/KjV9CBUKAQICIQtgHSvc9+9WHHz9g8WTILKtAIEAIEEH3QL/pe07PLpLrysyUmVWBQIAQIAp1HqhV34MKBAKEAFHkHiiLvie9/+RskAqEAIEA8Qfi563BoAakB1KBECAQIKLA/wvLgj0hFQgBAgEirz3Q5fVTcl0e7zfLKhAIEAJEcD1Q38Js8uLlsBHU4CqV6qfvzw0/dmU8y3tXEqMCIUAIEAIEAoQAIUDkVam29pa82J3Ix6CP7wf+7FnpPaedpUmJUYEQIASIAp4HSp/jiTI4G4QKBAKEABGIuNE4b+sL6+t1s4YKhAAhQAgQAgQChACRP3G5PG0WUIEQIASIf9cDNZuvX35odHTky8/c3t619eBO3TOLseVFCHOoAmEJQ4AoWg/Ual2s1zdT16ttrZedumcWY8t739OtOVSBsIQhQBS5B0qvi62k18vv9EC/uWcWY8tjDxTCHKpAWMIQIOwD2QeyDwSWMAQI54Ei54GcBwJLGAJEuD4AE4/IGcsyU0IAAAAASUVORK5CYII="
SPRITE_DATA["yard_12e__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAACMklEQVR42u3dP0scQRgH4F3/dAZswnGNeoQ0VqkPApEQMGUaG0s/QcBCEsSLIRBCIK2NvaSxzIEEhYAfwcYmqdMEtdNw6ZYtXO7O23VnNs9T7cnd7jD+eOdlbtC01V5M6vD+3YfsenvnbUKcpkwBAoQAIUAIEAgQAoQAIUAgQAgQ4ZoZ9wPnrwelPPjA3KtAIEAIEPVJRzkPVFbfU+Txl9RvQgVCgECASELYB8r3Pfsvf935ARvfFs2yCgQChAARdA80Sd9z9P1Hdv3i+VMzqwKBACFANOo8UFHfgwoEAoQA0eQeqIq+J7//5GyQCoQAgQBxD9KLTwtBDUgPpAIhQCBAJIF/F1YFe0IqEAIEAkSsPdDp2Z/surs8b5ZVIBAgBIjgeqAHa6vZi8uv/aAG96jTufXnr5Z+1zKez8dXEqMCIUAIEAIEAoQAIUDEamb9zU32Yu9JHIM+/Pnw3p6V33PaXJmTGBUIAUKAaOB5oPw5nqSCs0GoQCBACBCBSPv9k7E+sLvbM2uoQAgQAoQAIUAgQAgQ8Um73WdmARUIAUKA+O96oFZ7+P91n06vh77n72B2rAeXdc8qxhaLEOZQBcIShgCRNOxvJBati73ex9z11q3vL1ovy7pnFWOLve+paw5VICxhCBBJw/aB8mtefl0skl8vR+mBJrlnFWOLsQcKYQ5VICxhCBBN7oFG2SdIRvjepKx7VjG2pu4DVT2HKhCWMAQI54GcB3IeCCxhCBDR+Afpn7uS9eKq2AAAAABJRU5ErkJggg=="
SPRITE_DATA["yard_12e_r"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB4klEQVR42u3dMUoDQRQG4IkkCoJgY53GSvACEUEQQS9g4xH0AGIgbBPwApaewQOIleAFBEtRML2VhbGwW1K4LJqNmZl8X7UQM5Hx573HOJBWt7sZSFO/X5TPw2Exl99hyZ8BAUKAECAECAQIAUKAECAQIASIeLVtQR4eTz8bWWf7alkFQgtDgFgELfeBzD3TzEMqEFoYAkRwDkSEro9e/z5jhW7tPKQCoYUhQJiBiN3t3X35fLC/+6v5qWoeUoHQwhAgzEDkPA+pQGhhCBBmIEJmd4CmmYdUILQwBIjgTjQZ3INWgRAgBIjgHAhzjwqEACFAmIFI0sPTe/nc21pXgdDCECAwA1U621mZy+fevGxUvPIc1f6sHR+qQGhhCBAChACBACFApKc9rzOPVFSfzSyuk4svFQgtDAHC/8II/3mnJ4Z1VCAECAEiA61eb88uUBoMChUILQwBQoBAgBAgBIjgHAhUIAQIASIT7dHo7ccXxuOP2jd3Oqu1P9PUOimKeQ+bWlMFQgtDgAgZfFdGVV8sisuJ5/PaftnUOjnNPTHs4SzWVIHQwhAgcpuBJvtilcl+WdW/p1kn9Rkotj2cxZoqEFoYAoRzIOdAzoFAC0OASP97490Hch/IfSC0MASIjH0DCHGwztTVlD4AAAAASUVORK5CYII="
SPRITE_DATA["yard_12e_r__light"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB3UlEQVR42u3cMUoDQRQG4FlNK9hYW0gQrK0CgiCCdoJgs6VYeQGxCCm9QOwsU4qtIFaCRxAkCHoDm2CjYLekcFk0GzM7+b5qkWSUyc97j8lgNhp9BJppMLgunvP8cCZ/w4KPAQFCgBAgBAgECAFCgBAgECAEiHi1bEEavvrrtayzePqsAqGFIUDMg8x9IHPPJPOQCoQWhgARnAMRoav9tz+/97i/WjkPqUBoYQgQZiBid3f/UDzv7mz9an4qm4dUILQwBAgzECnPQyoQWhgChBmIkNgdoEnmIRUILQwBIrgTTQL3oFUgBAgBIjgHwtyjAiFACBBmIBrp8em9eO5sLKtAaGEIEJiBSl2ebM7k9968rvz489uDuPZn6WhPBUILQ4AQIAQIBAgBonlaszrzaIqys5l5lp9/qkBoYQgQvgsj/OednhjWUYEQIASIBGSdzrZdoNDt9lQgtDAECAECAUKAECCCcyBQgRAgBIjU/090u71W+ebh8KXyNXWt00Qx72Fda6pAaGEIECnMQGV9sde7GHs+q+yXda2T0twTwx5OY00VCC0MASK1GWi8L5YZ75dl/XuSdZo+A8W2h9NYUwVCC0OAcA7kHMg5EGhhCBDuAwX3gdwHAgFCgIjXN+69w24Tgh2oAAAAAElFTkSuQmCC"
SPRITE_DATA["yard_12e_r__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAMAAAABgCAIAAADEouq+AAAB70lEQVR42u3cMUoDQRQG4FmNnYKNiFUqG48QEBQR9AI2nkKwEMUYEcHOE3gGDyBWgkewEURvYK8Su2ULh6jZJLOT76sWTEaZ/Lz3mAwWyyvtQDNdnF+Wz6dnJxP5G2Z8DAgQAoQAIUAgQAgQAoQAgQAhQKSrZQvy8HzQr2Wd1etCBUILQ4CYBoX7QOaeYeYhFQgtDAEiOAciQTe7b/+fsUJ74DykAqGFIUCYgUjd3f1D+by9tf6n+Sk2D6lAaGEIEGYgcp6HVCC0MAQIMxAhsztAw8xDKhBaGAJEcCeaDO5Bq0AIEAJEcA6EuUcFQoAQIMxANNLj03v53FlbVIHQwhAgMANFHW7OT+T33r4uRX7yktT+LOztqEBoYQgQAoQAgQAhQDRPa1JnHk0RP5uZXvvHnyoQWhgChO/CCOO805PCOioQAoQAkYGi09mwC5S63Z4KhBaGACFAIEAIEAJEcA4EKhAChACR+/+Jni0+Br75qz838DV1rdNEKe9hXWuqQGhhCBAhgzvRsb7Y611Vno9+fH21X9a1Tk5zTwp7OIo1VSC0MASIkME5ULXnVftiTLVfxvr3MOs0fQZKbQ9HsaYKhBaGAJHbDPSbc4IQ+d6krnWm4RxonHs4ijVVILQwBAj3gdwHch8ItDAEiMb4BgSAst9jAJ5RAAAAAElFTkSuQmCC"
SPRITE_DATA["forklift_duck_l"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAAC5UlEQVR42u2cP2gTURzHX8UurY4uRrgMUYoBORwEiX+KQ3FR6FAQM3QQ7SJughDELIpQhCJmqThWulUUpFSpaWmhiEgotAT/lFNIlopUBJcsbi833OO9Sy65d9fPZ/px/PLyu3z5/b68y0sGHCcnbKVQuCBj1z0t40plRuxXDghAMEAwQDAEAwQDBEs4B/fDTRYKl6ytbX19mQ5jJAKCAR6mxPN26DBAMEAwPCzxNBpe7DVkMlk6jJEICAZ4WGS8Ln2T8amRo9r8zXpTxlcf5ugwQDAEg4R5mPcmEyo/e6Vh7Qdh4lvd5NNhjERAMEj2PszveTb4mX/vtVnvZh3Rtz0ZHcZIBASD/nlY5vJXGTcWj1t18yq/af35LeNP8/e165ydqtBhgGAIBin0MJVvecV/2tcWvXg+FBPf2vnynQ4DBEMw4EyHdSzNL8h47Nq4jJ89fU6HAYIhGOBhIjs3JPS/Te58/eHhQzLe2/sV6rUPPjR9Hta+fvvOTaF7fuh/XzoMEAzBgH1YJ7juGRnXah+1+cpnm6vTivzg9PwrPAwQDMGgXx4W9ny8SMgZRZVvmXwP12seTbwPvH59un1e/+XdJh3GSAQEgxTuw7y3J7Q5+Ymm4qCIG3z92K1IatsqzmpzVpZqgdf9vqXyMzqMkQgIBsn2sL8/3xlk5UO99vBcLZrazu+Gyld5lcrP6DBGIiAY6D3sx/ZKJG/gnLwYy41tPNlKhAAmey/2YYxEQDAI52FxeU8vGLlxRJtTf7Ebew08S2QkAoIB5xJNPUOVH5Wfha1B5Vs8S2QkAoJBsIfZ/D+8Kj7XW6Hyy+XHBjn3Ol6/FzX4GRwcosMYiYBgkJJ92OSMyf/qBp+hr1bXZDw6eq6L9UUsNdBhjERAMGh7WKlUtra4anU58jVVntFPuqmBDmMkAoKBZMBxcqm8sVar898y+5/d2VYDHcZIBASD9J/p8HuAiZdE5Vu9roEOYyQCgoHkP+O1u1vVnZ2+AAAAAElFTkSuQmCC"
SPRITE_DATA["forklift_duck_l__light"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAAC40lEQVR42u2cP2gTURzHr+LSgNhBHRqhQw0UBbkKEQSDXSpZOogUihnDFSGikyCI0EURgoNSoTQ4RrqIQ5faOLTVQVQkCJVgTImCXTqJJBm6uL3ccI9777zL/cnnM/1Ifnf5Xb78fl/e5eVGOp2eEVUsqyRi07wg4lKpaAwrRwxAMEAwQDAEAwQDBIs5R4fhIi3rTmRrq1Se0mGMREAwwMOktNt7dBggGCAYHhZ7arX10GuYnZ2jwxiJgGCAh/nGj+qoiM9Pjbvmf23si/hMoUeHAYIhGMTMw1KtvFZ+d3Ijsl+Eim/J8rt0GCAYgkHi12F2z4uCn9nXXv9FY3RgazI6jJEICAaD87B0vini3xuZSF28zG8y6bSIP689cD3P8dxNOgwQDMEggR4m863Uw0mFo/OhfCkqvrX3vSXi6RwdBgiGYMCejmiwufZaxFcXrol4+VnFMX+6SIcBgiEYDJOHde+33JNsz5rSJZu95PnY+edvRPzn3YqIb922DLf7hyqfOzZ2gg5jJAKCAeswKaZ5UcT1+kfXfNm9zZTsgJ2y5I1TdBggGILBgDxMd3+8EZM9ijLfUvsdLlgezb8V8afV/p7GG+X+fv2Xd/fpMEYiIBgkcB2Wal/3fnDBdH799KIvte0WVl1ztjfrjq/bfUvmZ3QYIxEQDOLtYX9/1RSyzmkde6xa96e23IFWvsyrZH5GhzESAcHA3cN+ftv25QMmzl4J5cI+PNmNhQAqay/WYYxEQDDQ87CwvCcIpoonXXMaLw5Cr4F7iYxEQDBgX6KqZ8jy/fIz3RpkvsW9REYiIBg4e1iUn8Mr40vjUCt/aemxQs49z+cPogY7zWaLDmMkAoJBQtZh2UWF5+qWnffQb229F/HMzGXv51chgBroMEYiIBj0PaxafTVUFyzzjLjUQIcxEgHBQDDS6fQSeWGZjPf/Mtvv3UWtBjqMkQgIBsn3MF0v8cu3gq6BDmMkAoKB4B+OirtFT8PlmAAAAABJRU5ErkJggg=="
SPRITE_DATA["forklift_duck_l__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAAC5klEQVR42u2cQUgUURjHZzOPHSRCrWCLEKQFmTp0KlIWsmsHSfQkUafwJnWRFEmkRYzoVESnwlsd21VrjQ4REYtgLIW6G7Qs6EHw4EHCbm/mMI/3Zndm5834+50ewzdvv/HP9/35Zp+b6uxOW6aSHciKtW1fFuv5hZx1VDlmAYIBggGCIRggGCBYzDl+FB4yOzBobG4rn/JUGC0REAzwMCmVyiYVBggGCIaHxZ6Nrd+R53DhfA8VRksEBAM8LDAK01Wx7us9rYxfK9fE+sajNBUGCIZgEDMPq+fP+YrvGqwY+4fQ8a1m4qkwWiIgGMR7DnN7ngl+5p691srN7GO1bCajwmiJgGDQOg87c9P5/unvhx6jHl7mN237e2L9fXFSuc+lsadUGCAYgkECPUzmW/WxA+W9oxGNajq+tflrgwoDBEMw4EyHcRQW3zmz2vAtsX7+7CUVBgiGYICHWV2v2y31/yY3vv/Jjg6x3t3d8XXvg3zV5WHO9fvjdy3V+0P351JhgGAIBsxhjWDbV8S6VPqmjJe+2/yck8R7h2feU2GAYAgGrfIwv+fjrZicUZT5ls73cGEzO7TseX0k55zXfztRo8JoiYBgkMA5rL6cUcZkhmqSgyK29/Wz9wLJbX30hTJmtVDyvO72LZmfUWG0REAwiLeH7f1Z0ojK+Lr3xJtSMLld2/YVL/MqmZ9RYbREQDBQe1j152ogH5C+eD2SB/s6vx4LAXRmL+YwWiIgGPjzsKi8Jwx675xSxpRfbUeeA+8SaYmAYMC5RF3PkMUH5Wd+c5D5Fu8SaYmAYODtYSb/Dq+MH2V/ZwunpuY0Yh42vH8YObj5d9hOhdESAcEgIXPY7Sfq39VtS3n7ULH4Raz7+682vL8OYeRAhdESAcHA8bCZ6cfGJlcsfgx8T5lntJJmcqDCaImAYCBIdXanE/lgshlIB/e7O9NyoMJoiYBgkPwzHW4P0PGSoHwr7ByoMFoiIBgI/gOywMAsS5wC3gAAAABJRU5ErkJggg=="
SPRITE_DATA["forklift_donut_l"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAADIUlEQVR42u2dP2gTURzHX8UuVgcHFyukQ5RCQIKDWKJSHDIoCA4FMYiDqItKF0EIpRFRhCIENYsiHUTppgh2iKJRLA0iEgqBELUcQrNUpCK4ZHF7d8M9373c36Sfz/S4/HJ96Zff+/CuuetQKpUWSSWXOyrH2ewBOa5UymKzskUAgQGBAYERGBAYEFifs3UzfMhc7lhi57a09JYOY0kEAgMcpsSyVukwIDAgMBzW96ytWbHPYXR0jA5jSQQCAxwWGC+L3+R4//hubf1KqyPHJ2+l6TAgMAIDHBYbXrzlp54OY0kEAgMcFtbea6Xl5zwisj0ZHcaSCAQGOOx/vun+/iXHnxdmtOeZuFShw4DACAwS5DBr+knPJx0rn+3rX4oXb622v9NhQGAEBjE7zI+rxPQhe1yua/3XL26rLjyX4/zpU3L84N4jOgwIjMAgqfswhZOUeKiZuTJhu00sR+azkZHtcryx8dPovbPvOg6H2ccvX70gdNcPnT+XDgMCIzCI0GEKJ504brutmd8rTK493ry/rK0Pw2fZ7EE5bjQ+aeutwl/3Fz7MKerdyzMvcBgQGIFBVA5z+unVYt3dK2Wzv4FZ1lez/VwIqLyldFWE3J5643r8zJz9ff1n1zp0GEsiEBhoHOb0VmCE7C1rcZ+2JjPl7gBRyLof33MxkLk1Cw+1Ne+rDdfjTm+pfEaHsSQCgYHtsPbOedcXqjfs5+TmZ/XPpXXWt8V8qJP+8+O1h6qM0Xt3PG0EM7cj60b1KlepfEaHsSQCgYHZ/WFOPwWFFy/6oX632RcBeNl7sQ9jSQQCg/jvcQ7bWyrGz+/S1rQer8c+B64lsiQCgYGZw1Re8bP3istVps5Q1QflM9M5qLzFtUSWRCAwMNuHJcFDKr60ukb1pdIdDzXXez5/GHNwMjy8jQ5jSQQCgwF5XuK5spfn6rp/h75W+yjHk5OHfZxfxDIHOowlEQgMbIcVi6XETq5WC34vqHJGlPiZAx3GkggEBpKhVCo9kB+s2+39XmbntbukzYEOY0kEAoPB/98rTgd4cUlQ3gp7DnQYSyIQGEj+AZ/i3Oj+3JS4AAAAAElFTkSuQmCC"
SPRITE_DATA["forklift_donut_l__light"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAADKElEQVR42u2cTWjTYBjHM/HgAuIG6sH1poWBIJ1QcWBhl3lQPIgUxB5LilC/LoKXwUAUoQz8BGkRT5VBEQ+i4OphfoBFRYowKJsbRWSXnWR0HXjx9iZCXpM3TZqm/f1OD+uT9En/PM+f912SoVarrfUqhpEXcSJxVMT5fFYbVHZogGCAYIBgCAYIBggWcXYOwkUaxtWera1UukeHMRIBwQAPk9JsrtFhgGCAYHhY5KlWX4Zew/T0GTqMkQgIBniYb/woD4v4yPgBx/zvjXURH8q06TBAMAQDPCw03PiWLH+LDgMEQzDAw0Jce3VEY7hrazI6jJEICAZ42P/8Jj42JuKv8zOO59mTukiHAYIhGPSQh+nFuueTbuUSkf5R3PjW2vKqiCdSdBggGIJBGB7WiVdp146b8d2ao/9FxdsW5l+I+OT5syJ+eL9kmz+RpcMAwRAMQl+HSTxJioucmcuTIr754FPX/CyZnPR8bPrRGxH//vBYxJeuGJrT/qGb7x0Z2UuHMRIBwcBvD5N40ulTprdVYtuayt6j1bdk+UH4WSJxTMT1+mfHfP3WQfu/yw54X5B8sJ8OAwRDMOiSh1n96dXrmq2vVLRtTeV/YLq+S209FwAy35J5VTe5nX4r4i9F857GCwXzfv1n19fpMEYiIBg4eJjVt3wjYN/Sm+e8H5yRrPliOV9qW8oUHXPeLdivWa2+JfMzOoyRCAgGpoctjz61/6RiGe9p5/fS/qpY3qs7qlZETFN77+3mz6qLrMNKx+4u1335QTdTG0r5Mq+S+RkdxkgEBAO158P+8SefcOOLnVCbW4qEAG7WXqzDGImAYBD+M85B+5aM8ew+x5zGk43Qa2AvkZEICAZqHibzlU7WXmF5lapnyPL98jPVGmS+xV4iIxEQDNTWYb3gQzK+Nf4o5c/O3nGRc8Pz+YOowcrKyiodxkgEBIM+eV9iMufivboF+3voFxc/inhq6oT387shgBroMEYiIBiYHlYuPx+oC5Z5RlRqoMMYiYBgIBhqtdp9eWHxuPdnma17d71WAx3GSAQEg/73MFUv8cu3gq6BDmMkAoKB4C/4T9ojT+0N+wAAAABJRU5ErkJggg=="
SPRITE_DATA["forklift_donut_l__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAADJElEQVR42u2dPWhTURiGT6yODkGkVoQoIhQCEh1EQSUloKCTQ7HYqYhOKi7+DcWWUpWEYlEnRTop2XRRaK0ai9AgKqFQCJHW1CEE6lDo4CCi27l3uMdzT+5v0ueZDumX25O+fN/DuU3TRHdPSsSVXF9OrjOZg3I9cb8gNiqbBBAYEBgQGIEBgQGBtTmbN8KLzPWdjO3e3r6fpsMYiUBggMOU1OvLdBgQGBAYDmt7lr5/i3wPe/fso8MYiUBggMN8Y2Z0Ra739+7U1i9UG3J94naKDgMCIzDAYZHhxlte6ukwRiIQGOCwoM5eC1Uv1xGhncnoMEYiEBjgsP/5puvXulx/Lg5rr3NgaJIOAwIjMIiRw5rXiy1fdEd+oK1/KG68tVxbosOAwAgMInaYF1eJq4et9WRZ6792cdtM8YV1Vhs4I9ePHjyhw4DACAzieg5TOEmJi5rhy0cst4n50Hy2LZmU67W1n0bPvTG9YnOY9filKxeE7v6h/fvSYUBgBAYhOkzhpNOnLLd9ye4WJvcexx7Oa+uD8Fkmc0iuK5VP2vrm0G/nL8wVFPXO5emXdBgQGIFBWA6z++nV67KzV/LC6HdgzUbd7DwXACpvKV0VInf6Zx0fP1ew3q///FqDDmMkAoGBxmF2b/lGwN5qzqa1Nel+ZweIwYzz47su+rK3xcHH2poPMxXHx+3eUvmMDmMkAoGB5bBacsrxC3N3rc/JPX5L/7m09vqamAp00+s/3rioShs9d+uzij97O7ZqVK9ylcpndBgjEQgMzP4+zO4nv3DjRS+UJxbbIgA3Zy/OYYxEIDCI/m+cg/aWit7z27U11aerke+Be4mMRCAwMHOYyitezl5RucrUGap6v3xmugeVt7iXyEgEAgOzc1gcPKTia9XsvYUjI/dc1Nxs+fpB7MHOn79b6DBGIhAYdMjnJZ7N6z9Xtyvh7KFS6aNcZ7NHW76+G4LYAx3GSAQCA8thY6Pjsd1cqfTO92uqnBEmXvZAhzESgcBAkujuSXXkC1Odgdxgv3cXtz3QYYxEIDDo/P+9YneAG5f45a2g90CHMRKBwEDyDzE/4XQ85YM2AAAAAElFTkSuQmCC"
SPRITE_DATA["forklift_cow_l"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAAC+0lEQVR42u2cMWgTURjHL2IXq6NLKsQhhEJQDgdBolIcXISCQ0F0cBCjgxQcCkIQsyhCEYqYpeKoFDooDg5VahQLIiKhEAhBSxCbpSKVhi5Z3F6ecK/vXu7eXS75/aaP9Mv1u/vzfX/eu7ukMpmsM6gUCmdF7LonRFypLDijyj4HEAwQDBAMwQDBAMESzv5ROMlC4dzA1ra2tkqHMRIBwQAPU9JqbdBhgGCAYHhY4tncbMVew8TEUTqMkQgIBnhYaLwufRfx8cm0Nn+90Rbx9P0sHQYIhmCAh8WGH98Kkk+HMRIBwQAPs7X2Wm8EOY4T2ZqMDmMkAoIBHraX33T//hHx16W72uOculGhwwDBEAyG3MO63V0Rj40dGNiL4se3Npo/6DBAMASDEfKwZrNplF8szsZyUVaWXor4/KWLIn7y+CkdBgiGYMBe4n/kcrm+fU7F+PhBEW9v/zb67r33bcnDep/fmr3u6PYP5f9LhwGCIRjY9bB6vRZ7EWH5lozrnhRxrfZFm9+6suv9h4/zinzv9PwrPAwQDMEgaesweS0VpVepUPmW0qsi5MHMO8/PL8/3ntd/MdemwxiJgGCwN6lOp6P1IRvek8+7Tr+/Wz934Y3++DPeHlBfVrzXdaQYzon9WtSmfFjR16/yMzqMkQgIBt7rsCjXSUHY+fnWj0safffQ83D2VHfObBnlq7xKjuUcOoyRCAgG3h4mr43k+2R+1kym+bb5/KieCAFUXqXyMzqMkQgIBqP1jvPktcPanMazrdhr8ONndBgjERAMBKl0Ou353rHp+8g23l9W3Q+7eex2KJ5h28+C1MBeIiMREAz06zCV35j6UJS/u/Gt0TXKL5cf+si50/fxbdSgurZ0GCMREAySvZd4dcHP7+p6P0NfrX4S8dTU6QDHd2KpgQ5jJAKCQc/DSqXywBZXra6GfkyVZ0RJkBroMEYiIBgIUplMdihPTL4/Z0pY+6I2aqDDGImAYDD8zyWqnk+J8n6ejRroMEYiIBgI/gFpJMqTi1oLVwAAAABJRU5ErkJggg=="
SPRITE_DATA["forklift_cow_l__light"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAAC80lEQVR42u2cPWgTYRjHL+rSgthBHaxbTSgU5CpEEAx0qZuDSEHMGK4UIjoVuhS6KEJwUBSkwTHSRRycbBzqx1CqSBAKIdUSHLp0kpJmkFK3Nze8r/e+l7vLXe73mx6uz12fuz/P8+e9j2Q6na4VVxynLGLbviLicrlkpZUTFiAYIBggGIIBggGCJZxTaThJx3kQ29qq1ad0GCMREAzwMCXt9i4dBggGCIaHJZ56/d3Aa5idvUmHMRIBwQAPC4yftRERX5684Jn/o7kn4kvFLh0GCIZggIcNDB3fUuUf0mGAYAgGeNgA11590RyJbE1GhzESAcEAD/uf32THx0X8bW3Z8zhnCgt0GCAYgsGQe1g2OyHinZ1fsb0oOr612+rVP12gwwDBEAyG3cNarZaIj4+PYntR1tfeivjGnVsifv6sKs2fLtFhgGAIBmm9l5jL5aQ+1w/5/DXf+869eC/iP59fivjefcfyun+o83/Hxs7SYYxEQDAIwMPisB4Kyrfc2PZVETcaW575ow8n5NtVO3yqKP5wng4DBEMwSNg6zL2WitKrVKh8S+VVUfJo7oOIv6723mm8W+m9r/96cY8OYyQCgoGBh6l8SMd7TP0pkznpu+jR9m3/Z1y05dsvzgdyQbeLq545H9cb0u1u31L5GR3GSAQEA7mHRblO6oeD33WNrCmjfU/XGsHUVtg3yld5lcrP6DBGIiAYyD3MvTZyPyfTWTOZ5ofN5pPtRAigs/ZiHcZIBASD9H7jPFk655nTfLU/8Bq4l8hIBAQDMw9zPwNzf3es2m5pvNMRh++XdTxDlR+Un5nWoPIt7iUyEgHBQO5hKr8x9aEofet7869R/srKY42cJd/HD6MG1bWlwxiJgGCQ7HuJ+XmN39WtyN+h39j4IuKZmev+j69DCDXQYYxEQDDoeVit9iZVJ6zyjKTUQIcxEgHBQJDpdLpDeWLu3xc2Jaj7omHUQIcxEgHBYPg9zNRLwn6eF1QNdBgjERAMBP8AnZDV45Xrg+wAAAAASUVORK5CYII="
SPRITE_DATA["forklift_cow_l__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAAC/klEQVR42u2cP2gTURzH76yODkWkNAihlIZCUKKDk0JLQAcnh6K4FTE4SMGh6CK2iCKGYhEni6NScNBJaPwXxUFEJBQCISW1FSlCHQoNOBTR7eUJ9/ru5e7d5ZLPZ3qkv7v+7r78fl9+988dGEw7nUp+PC/WudwxsZ67X3R6lT0OIBggGCAYggGCAYIlnL29cJD58dMdm9ubd0tUGC0REAzwMCVra6tUGCAYIBgelnga31Ziz2F4aIQKoyUCggEeFhql2XWxPjKa0sYv1zbE+tTNNBUGCIZggIfFhh/fChJPhdESAcEAD7M1ey3XguzHiWwmo8JoiYBggIft5jd9v7fF+sviDe1+jk7OU2GAYAgGXe5hfe6OWP/5u69jT4of31qtN6gwQDAEgx7ysHq9bhRfKEzFclJKi89bs9r5s2L98MECFQYIhmDAtcT/yGQybfucigP9/WK9tfXLaNtrS+uSh7V+vzJ1ydFdP5T/LxUGCIZgYNfDGivV2JMIy7dkcrnjYl2pfNbG/5zc8f7Dh6Ii3js8+4IKAwRDMEjaHCbPUlF6lQqVbym9KkLuTLz2/P1CsfW8/tPpDSqMlggIBrvjNptNrQ/Z8J7hkazT7nfrp8+81G6bnfD2gOozxXtdhwrhHNiPR9qQ9yV9/io/o8JoiYBg4D2HRTknBWH7+ysfUVmjbfc/qYST28lNo3iVV8lrOYYKoyUCgoG3h8mzkXyfzM/MZBpvm09z1UQIoPIqlZ9RYbREQDDorXecRy8e1MbUHm/GnoMfP6PCaImAYCBwU6mU53vHpu8j23h/WXU/7PLhq6F4hm0/C5ID1xJpiYBgoJ/DVH5j6kNRfnfja83s2cKZmbs+Yq63vX8bOajOLRVGSwQEg2RfSzx3L200F8qUyx/FemzsRNv7dwy/rRVWDlQYLREQDFoedmv2dscmVy6/DX2fKs+IkiA5UGG0REAwELgDg+muPDDVDOREeF3URg5UGC0REAy6/7lE1fMpUd7Ps5EDFUZLBAQDwT/0rNcK7WzooQAAAABJRU5ErkJggg=="
SPRITE_DATA["forklift_pineapple_l"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAAC3UlEQVR42u2cPWhTURTHX8UsbaUguFjhdQhSCMqjQ0HiR+ngKDgUxAwO4scgbqVCkMZBEYpQxIC0dFS6tXZwqFKjWBARCYVCEC2PQrO0lAbBJYvbzR3u5d2XvLyv/H7T6e3JzQl/zvlzX/Jen21nrbiSz18WseOMibhcnrd6lWMWIBggGCAYggGCAYIlnOO98CHz+cnY1ra5uUGHMRIBwQAP0+K6O3QYIBggGB6WePb23MhrGB4eocMYiYBggIcFxlrxt4jPj572zN+q1UV87WmWDgMEQzDAwyLDxLc6yafDGImAYBCehw3N5kTceLLddk5Szl5btU72sUI7k9FhjERAMGh5mOxDJn4mk0TfktH5TbNxKOIfy48997lwr0yHAYIhGHAtMRaY+NbOrz90GCAYggEeFjvWl1dEfPXGdRG/erlIhwGCIRjEyMPW+t+JP04OZUR82Gh6r79Wr1+Zif75VQMDgyI+Ojrw9drZT3XJw1rrDx7esbyuH8rvS4cBgiEYdNfDZH+SCWo9KhxnXMTV6nfPfLfwT/2PL3OafHV6bhUPAwRDMAjLw4zOWz7X44DOt7ReFSLPpj4q12/OtX6v/3a6TocxEgHBIIXnMPf9Wc+c3JTaA6yCo14/czeQ2rYLC545n9erynXZt3R+RocxEgHBINnnsL+7Hwyycr5ee+JNNZjaLu37ytd5lc7P6DBGIiAYpP/7sG8vknHvmsnZi3MYIxEQDHrr+zCZ0dunPHNqS/uR18C1REYiIBhwDjP1DF1+UH7mtwadb3EtkZEICAZqDzt3305c0T9r/s58pdJzg5xHbe/fjRpkMpl+OoyRCAgGKXlOx615k3uo1b+hr1S+inhi4mIH+1uR1ECHMRIBwaDlYcViKbbFVSobge+p84ww6aQGOoyRCAgGgj7bzqbygzWb7d/LLF+7i1sNdBgjERAM0v/MX9kDTLwkKN/qdg10GCMREAwE/wHZbt6LEfKFBwAAAABJRU5ErkJggg=="
SPRITE_DATA["forklift_pineapple_l__light"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAAC3UlEQVR42u2cPWgTYRjHUz+GBrRFrIN100BBkKsQoWBKl7p1ECkWM4YrQkQnwUXoogjBQVGQho6ROIiok41DrYKiIkEoBGtLcOhSEKrEDEVwe/IO93LvnZfcR36/6cmb5y7P8ed5/ryXSwZarXYqqth2UWLLOi1xsVhI9St7UoBggGCAYAgGCAYIFnP29cNF2va1yNZWLt+jwxiJgGCAh2lpNjfpMEAwQDA8LPbUai9Dr2F6eoYOYyQCggEeFhjfK4MSnxo76pr/tbEl8Yl8mw4DBEMwwMNCw8S3dPl/6DBAMASDSHnYxJM5id9frPrOicve679oDPZsT0aHMRIBwaDjYaoPmfiZShx9S0XnN5nRUYk/V2+6nmcod5kOAwRDMOBeYiQw8a3NbxsSj+foMEAwBAM8LBosV59JfG7uvMQP7pcd88cLdBggGIJBGB72Iv1cXhwa2i/xz51d1/W/qwcd10dmwv//qmx2wvexsw9fSbzz9pHEV67aKbf7hyafOzx8mA5jJAKCQQAepvqTSlDrYWFZZySu1z+65qdvHXde1x2wWtK8cYQOAwRDMOiRh5nst7yuj0TgwnS+pfOqXnJ79rXEnxY7zzReKnWe1398fYsOYyQCgkEC92Hp5gX/B+ct5/Vj84HUtpZfdM15s1x3XFd9S+dndBgjERAM4r0P+/2jZpB10tOxByr1YGrLbXvK13mVzs/oMEYiIBgk//uwD3fXYiGAyd6LfRgjERAM+uv7MJWxgntFjaXt0GvgXiIjERAM2IeZeoYuPyg/81qDzre4l8hIBAQDZw/bO/krdkV/aex6yl9YuGOQc8P3+btRg8r6+gYdxkgEBIOE/E9Hdt7gN9Ql52foV1beSTw1ddb/+U3oQg10GCMREAw6HlapPO2rC9Z5RlxqoMMYiYBgIAy0Wu1EXlgm4/+3zOq9u6jVQIcxEgHBIPke5tVLgvKtbtdAhzESAcFA+AfujeHq/ifAxQAAAABJRU5ErkJggg=="
SPRITE_DATA["forklift_pineapple_l__glass"] := "iVBORw0KGgoAAAANSUhEUgAAAJAAAABgCAIAAAB9tmz2AAAC4ElEQVR42u2cT0hUURSH36RuggiNGJRgiBCEgXi1yE2BMlBrF1LkysRWEbiIgoiUMKJBimil1K5wp7ZzsprChYjEIAhDomkLMYwwZtFCwnb33cW73Ptm3rx/832r6/XMnTP8OOfHefPmpdLtGSuq5HpzYm3b58V64lnealSOWIBggGCAYAgGCAYIFnOaG+FD5nqvRDa3D5/mqTBaIiAY4GFKtrY2qTBAMEAwPCz2bHxfDz2HM6c7qTBaIiAY4GG+URjbFuuzXR3a+NXyjlhffpihwgDBEAzwsNAw8a1a4qkwWiIgGATnYelxW6x/3i9VHROX2Wu1XMs5VmAzGRVGSwQEA8fDZB8y8TOZOPqWjMpvmv5WxHpl+oH2nHODz6kwQDAEA64lRgIT39r8tkGFAYIhGOBhkaMwPePMatf6xPrliykqDBAMwSBCHvbu6Jz4o+14i1j//nOg33/tvt89Ev7zq060tor1/v4vT6+9O78teZizf+v2sKW7fii/LxUGCIZgUF8Pk/1Jxq/9sLDtC2JdKi1r43cHD9z/8SWviHcPz85SYYBgCAZBeZjRvOVxPwqofEvpVQHyuH/Bdf963rlf/+2dHSqMlggIBgmcw3YXstqYbL+7B1gDivswT930Jbe1gUltzOeC+/2csm+p/IwKoyUCgkG857DKj/cGUVlPrz32xp/fCVQu7XmKV3mVys+oMFoiIBgk//uwpYm1WAhgMnsxh9ESAcGgsb4Pk+kaOqmNKb/aCz0HriXSEgHBgDnM1DNU8X75mdccVL7FtURaIiAYuHtY542O2CX9text5hsdfWIQc6/q8+uRg8y/wxYqjJYICAYJeU7H1af631A3pdx9qFhcFOuenotVn29CPXKgwmiJgGDgeNijsfHIJlcsfvT9TJVnBEktOVBhtERAMBCk0u2ZRH4w1QxkgnztLmo5UGG0REAwSP4zf2UPMPESv3yr3jlQYbREQDAQ/AfuqONBBJ/+0AAAAABJRU5ErkJggg=="

; =====================================================================
;  STARTUP  (runs once when the script starts)
; =====================================================================

; Each step runs on its own, so one failing (e.g. a picture file that's
; still in use) can never stop the rest from loading.
try SpritesInit()
try LoadSettings()
try SnoozeLoad()
try CustomLoad()
try BindsLoad()
try LoadStats()
try PruneCalls()
try TrayInit()
try MNU.max := IniRead(INI_FILE, "runtime", "menu_max", 0) = 1
try MNU.userW := Integer(IniRead(INI_FILE, "runtime", "menu_w", 0)), MNU.userH := Integer(IniRead(INI_FILE, "runtime", "menu_h", 0))
skipMenu := 0
try skipMenu := IniRead(INI_FILE, "runtime", "skip_menu", 0)
try IniDelete(INI_FILE, "runtime", "skip_menu")
toured := 0
try toured := IniRead(INI_FILE, "runtime", "toured", 0)
if !toured && !skipMenu {
    try ShowTour()              ; first start: the quick tour instead of the menu
} else if (CFG["startup"] = "On" && !skipMenu)
    ShowMenu()
SetTimer(() => SelfCheck(), -4000)
SetTimer(() => HolidayCheck(), -9000)     ; holiday heads-up card (waits for the recap card)
SetTimer(() => HolidayCheck(), 3600000)   ; and again every hour (still once per day)
SetTimer(() => RecapCheck(), -3000)    ; the weekly / daily recap card (never during the tour)
