# AMS Manual Expenses (on the iPhone: "AMS Expenses") — specification

What the app does, rule by rule, written from the code (version 1.36, 30 Nov 2026).
Change this file in the same commit as the behaviour it describes.

## 1. The main screen (`ContentView.swift`)

One list, three parts:

1. **Header** (one block since 1.11, §15) — the town (1.61: no time and no date),
   (from location, else the time-zone name); the **currency button**
   (`home-currency`) showing the currency in use and "· auto" when it comes from
   location.
2. **Dictation** — the microphone button (`home-dictate`; red with a stop sign while
   listening), a status line (`home-status`: "Listening…", the words heard so far, or an
   error in red — and nothing at all while idle; the hint was removed in 1.4, his ask), and a text field (`home-type-field`) with **Go**
   (`home-type-go`, disabled while the field is empty) for typing the same sentence.
3. **Today** — today's expenses, newest first (`expense-row-0`, `-1`, …), each with
   description, time (and category, since 1.3) and amount in its own currency. The section header holds "Today"
   and the total in kronor (`today-total`, §9; before 1.2 one total per currency). Empty: "No expenses yet today."
   (`today-empty`). Tap a row to change it; swipe left to delete it (no question).
4. **Yesterday** (1.12, his ask: a quick look back when he logs the day's first expense) — its own
   section under Today. First row `yesterday-toggle`: "Yesterday" (headline), "1 expense" / "N expenses"
   (secondary), yesterday's total in kronor on the right (§9, only when there is one) and an accent
   chevron that turns down when open. A tap folds open / shut (animated). Folded at every start
   (plain view state, not remembered). Open: yesterday's expenses newest first (`yesterday-row-0` …,
   the same `ExpenseRow` as Today); a tap opens the editor, swipe left deletes. Open with none:
   "Nothing was logged yesterday." (`yesterday-empty`). Test: `testYesterdayFoldsOpenUnderToday`.
   **Since 1.25 the Yesterday, This week and Last week lines are three small cards on one line (see §1.25); `yesterday-toggle`, `this-week-toggle`, `last-week-toggle` and the summary/week cards of 1.15, 1.17, 1.20 and 1.22 are replaced by `day-tile-*`.**

Toolbar: the map (`home-map`, 1.8) opens the map on Today (§14; since 1.25 it has a Today / This week / Last week / Month switch). Since 1.53 the dictation language is in Settings (`settings-language`); before, the globe (`home-language`) picked it — English (en-US),
Svenska (sv-SE), Deutsch (de-DE); stored as `dictationLanguage`. The chart
(`home-statistics`) opens Statistics (§10). The gear (`home-settings`) opens Settings.

## 2. Dictation (`SpeechRecognizer.swift`)

- First use asks for speech recognition, then the microphone. A refusal shows
  "… is turned off. Allow it in Settings › AMS Manual Expenses." in the status line.
- Recording stops by itself 1.8 s after the last new word, or after 6 s if nothing
  is heard; a second tap stops it at once.
- Nothing heard: "Nothing heard. Tap the microphone and try again."
- The sentence then goes to the parser, exactly like a typed one.

## 3. The parser (`Core/Sources/ExpenseCore/ExpenseParser.swift`)

Input: a sentence and the default currency. Output: description, amount, currency,
time, and whether currency and time were spoken.

- **Currency words** (longest match first): EUR — euros, euro, eur, €, cents, cent;
  SEK — swedish crowns, swedish kronor, kronor, kronan, krona, kronen, krone, crowns,
  crown, sek, kr, spänn, öre.
- **Amount**: the number right next to a currency word (before or after it, only
  spaces between); otherwise the largest number. "12 euros 50" and "12 euro and 50
  cents" give 12.50. Numbers: "1,234" = 1234, "12,50" = 12.5, "1,234.50" = 1234.5.
  Rounded to cents.
- **Currency**: the one next to the amount; else the first currency word; else the
  default.
- **Time ago** (1.1) wins over everything below: [for] N hours / minutes / days ago;
  för N timmar / minuter / dagar sedan (or "sen"), för en halvtimme sedan; vor N Stunden /
  Minuten / Tagen. N is a number (1.5 allowed) or a word: a, an, one … twelve, half an;
  en, ett, två … tolv, en halv; ein, eine, einer, einem, zwei … zwölf, einer halben. The
  time is now minus that. "for 3 hours" without "ago" is not a time (it stays in the
  description).
- **Time**: "at / around / klockan / kl / um / gegen" + hour[:minutes] [am/pm/Uhr], or
  hour[:minutes] + am/pm/Uhr. "yesterday / igår / i går / gestern" moves it to
  yesterday. No time said: now.
- **Description**: what is left after amount, currency and time words are removed,
  filler words stripped only at the start and end ("I paid … for lunch" → "Lunch";
  "Kaffe och bulle" stays whole), first letter capitalised. Empty → "Expense" on save.

The tests (`Core/Tests`) hold real sentences in all three languages.

## 4. Currency in use

Manual choice (stored as `manualCurrency`) wins. Otherwise automatic: the currency of
the country the iPhone is in (location, reverse geocoded, kilometre accuracy, asked
again each time the app comes to the front); without a location, from the time zone
(Europe/Stockholm → SEK, euro-zone time zones → EUR); else SEK.
The currency menu offers Automatic, SEK, EUR and the local currency if it is another.

## 5. Checking an entry (`EntryEditor`)

Opens for every new expense and when a row is tapped. From the top (1.4 order, his ask):
what was heard (`entry-heard`); Description (`entry-title`); Amount (`entry-amount`,
decimal pad, comma or point) with the Currency beside it (`entry-currency`); the date and
time on the left as two quiet labels without a heading (`entry-time`; a tap opens the
calendar with the time in its own sheet, `entry-time-picker`, Cancel / Done); what was heard is in italics; last, the category without a label
(`entry-category`, showing `entry-category-value`: the name, or "No category" in grey;
opens the chooser, §11); then (1.6) who it was for: since 1.31 four buttons on one line,
`consumer-choice-0` … the three names of the owner's list (1.33, §6) / Others, value "Chosen" on the chosen one (before
1.31 a pill `entry-consumer` that opened a list); a new expense is the first name, earlier ones count as the first name. Since 1.7 the last line is the place
visited (`entry-place`, value `entry-place-value`: the name, or "No place" in grey; opens
the chooser, §13). A new expense's category is the one its description had last
time, else the default category (§11).
**Save** (`entry-save`) is off until the amount is a number above 0. **Cancel**
(`entry-cancel`) keeps nothing. An existing expense also has **Delete expense**
(`entry-delete`).

## 6. Settings (`SettingsScreen.swift`)

- **Categories** (`settings-categories`): §11.
- **Who it was for** (`settings-who`, 1.33): the three names on the check sheet's buttons; see §1.33 at the end.
- **Places** (`settings-places`, 1.7): §13.
- **Export all as CSV** (`settings-export`): every expense, oldest first, columns
  Date, Time, Description, Category (1.3), Consumer (1.6), Paid (1.36, "Cash" or "Card"), Place visited (1.7), Amount,
  Currency, Place, Time zone, Latitude, Longitude (1.7, six decimals; empty without a fix); date and time in the
  time zone where it was logged; every field quoted.
- **What's new** (`settings-whatsnew`): `Releases.all`, newest first; the top version
  is `whatsnew-0-version`.
- **How it works** (`settings-howitworks`): `Guide.sections`.
- **Version** (`settings-version`): "version (build)", read from the app itself.
- **Done** (`settings-done`).

## 7. Data (`Expense.swift`)

SwiftData, on the iPhone and (since 1.38) in his own iCloud. An expense: title, amount, currency, date, time-zone id
and place at the moment it was logged, the sentence heard, created-at, category (1.3, a
name; "" = none), consumer (1.6), latitude and longitude (1.7, the GPS fix; nil = none) and
the place visited (1.7, `visitedPlace`; "" = none), and the fix's accuracy in metres (1.8,
`locationAccuracy`; nil = not known), and (1.36) `payment: String` ("" or "Cash" = cash, "Card" = card; default ""). The category list is UserDefaults `categories`, one name per line.

## 8. Test hooks

`-uiTesting`: the store is in memory and starts empty; location is never asked; no
exchange rate is fetched — one euro is always 10 kronor; `-uiTestingFix <lat>,<lon>[,<accuracy>]` (1.7;
accuracy 1.8) sets the GPS fix, and then the area is "Stockholm, Sweden"; the category list starts as a
new install's.
UI tests also pass `-manualCurrency SEK -dictationLanguage en-US -AppleLanguages (en)
-AppleLocale en_US`.

## 9. Kronor (1.2, `ExchangeRates.swift`, `Core/…/Statistics.swift`)

Every total is in kronor (his choice, 22 Oct 2026). An amount in another currency is
multiplied by the European Central Bank's rate of its day: the rate of that day, else the
last one before it (weekends, holidays, today before the rate is out), else the first one
after it. Rates come from `https://api.frankfurter.dev/v1/<start>..<end>?base=SEK&symbols=<code>`
— one request per currency, from a week before the oldest expense in that currency to
today — and are kept in UserDefaults (`exchangeRates`), so days already fetched work
offline. Fetched when the app starts or an expense is added or removed, and when
Statistics opens; at most once an hour unless a currency has no rate at all. Only dates
and currency codes are sent. An amount with no rate yet is shown apart: "SEK 45 + €12.50".
Totals are whole kronor.

## 10. Statistics (1.2, `StatisticsScreen.swift`)

- **Totals**: This week (`stats-week-total`; the week starts on the iPhone's first
  weekday — Monday in Sweden), This month (`stats-month-total`), Last month
  (`stats-lastmonth-total`); each with "… a day" (`…-perday`): the total divided by the
  days so far (today included) for this week and this month, by all its days for last month.
- **By category** (1.3): a segmented choice (`stats-category-span`) Week / Month (the
  default) / Last month / All; each category in that span with count and kronor, the
  dearest first, "No category" as one more row (`stats-category-0` …). A row opens its
  expenses (with dates) in the same list screen as a day.
- **Last 30 days** (`stats-chart`): one bar per day, today the last; 0 for a day with nothing.
- **What you spend most on** (`stats-top-0` …): the 5 descriptions used most often
  ("coffee" and "Coffee " are one), then the dearest: "Coffee · 14× · 630 kr".
- **Earlier days** (`stats-day-0` …): every day with an expense except today, newest
  first, with its total. A day opens `ExpenseListScreen`: its expenses (`list-row-0` …),
  the total (`list-total`); tap one to change it (the same check sheet as §5), swipe to
  delete it.
- Footer (`stats-rates-note`): that totals are in kronor at the bank's rate, or that some
  rates are still missing.

## 11. Categories (1.3, `CategoryViews.swift`)

Asked for on 22 Oct 2026: "coffee and café were in different statistics".

- A new install's list: Café, Groceries, Restaurant, Transport, Shopping, Home, Health,
  Leisure, Travel, Other (`Categories.defaults`).
- **Chooser** (from the check sheet): None (`category-choice-none`), each category
  (`category-choice-0` …, a check mark on the chosen one); a tap chooses and goes back.
  **New category…** (`category-new`) asks for a name (`category-new-name`; Cancel / Add):
  added at the end of the list and chosen. A name already there (any spelling) is chosen
  instead of added twice.
- **Remembered**: a new expense gets the category of the latest expense with the same
  description (trimmed, any capitals); none → the **default category** (1.4, his ask:
  Café; UserDefaults `defaultCategory`, marked "default" in Settings › Categories,
  follows a rename, cleared when that category is deleted — then no category). He can
  change it before Save.
- **Settings › Categories** (`categories-row-0` …, each with how many expenses use it):
  tap = rename (Cancel / Save; every expense with it moves along; renaming onto another
  category's name joins the two); swipe = delete (when used, asks first — "Delete
  category" / "Keep it"; its expenses keep no category, the expenses stay); Edit
  (`categories-edit`) = reorder; **Add category** (`categories-add`) at the bottom.

## 12. Shortcuts and the Action button (1.5, `Shortcuts.swift`)

`DictateExpenseIntent` ("Dictate expense", opens the app) sets `DictationRequest.pending`;
the main screen takes it when it appears or when it changes: closes an open check sheet or
Settings and, 0.4 s later, starts dictation (if not already listening). `ExpenseShortcuts`
(App Shortcuts) lists it in Shortcuts, the Action button's Shortcut choice and Siri
("Dictate an expense in AMS Manual Expenses", "Log an expense in AMS Manual Expenses"). UI tests:
`-uiTestingDictateRequest` plays the action; the microphone is not used, the request is
counted in `home-dictate`'s value ("requests 1").

## 13. GPS fix and place visited (1.7, his ask 25 Oct 2026; `LocationService.swift`, `Core/…/Places.swift`, `PlaceChooser`)

- **GPS fix**: location is asked at the best accuracy the iPhone gives, when the app comes
  to the front and when the microphone is tapped to start. A new expense keeps the latest
  fix at the moment its check sheet opens (`Draft.fix`); editing never changes it. No fix
  (location off, not yet known) = none. Expenses from before 1.7 have none.
- **Place visited**: a name, chosen on the check sheet. The list is every name already used
  (once each, any spelling; the latest spelling wins) — no separate list in Settings.
- **Chooser** (`PlaceChooser`): at the top a typing line "New place" (`place-new-name`) with
  **Add** (`place-new-add`, off while empty; Done on the keyboard does the same) — a name
  already used (any spelling) is chosen instead; no pop-up (the UI tests could not reach one).
  Then None (`place-choice-none`); **Nearby**: the places used within 1 km of this expense's
  fix, nearest first; then the other places, the latest used first (`place-choice-0` …
  counting on from Nearby).
  Without a fix the footer says so and there is no Nearby section.
- **Filled in by itself**: a new expense gets the place used nearest to its fix within 150 m
  (`Places.sameSpot`); none → "No place". He can change it before Save.
- Nothing about the position leaves the iPhone except in the CSV he exports.
- **Settings › Places** (`PlacesScreen`): every place used, A to Z, once each (any spelling),
  with how many expenses have it (`places-row-0` …; empty: `places-empty`). Tap = rename on
  its own screen (`places-rename-name`, Save `places-rename-save`, or Back): every expense with it follows;
  onto another place's name (any spelling) joins the two in that place's spelling. Swipe =
  delete, always asked first ("Delete place" `places-delete-confirm` / "Keep it"): its
  expenses keep no place, the expenses stay. No Add: a place exists while an expense has it.

## 14. Maps (1.8, his choice 26 Oct 2026 of concepts A, B and C; `MapViews.swift`)

Apple's map (MapKit). Nothing is sent anywhere by the app; Apple's map loads its own tiles.

- **A · on the check sheet**, after the place: when the draft has a fix, a small map that does
  not move (`FixPreview`, 120 pt) with the teal dot, and under it "<area> · ±<accuracy> m"
  (either part left out when unknown; neither: "Where it was logged"). The row (`entry-map`)
  opens C. Beside the place pill, while the place is still the one filled in by itself:
  "auto · N m away" (`entry-place-auto`; N = metres to the nearest earlier expense with that
  place, `Places.nearest`).
- **C · Where** (`ExpenseMapScreen`): a big map (it moves) with the dot; rows: description and
  amount, When, Place, Area, Position (`map-position`, six decimals), Accuracy (`map-accuracy`,
  when known); **Open in Maps** (`map-open`) opens `https://maps.apple.com/?ll=<lat>,<lon>&q=<place>`.
  Footer: "The position stays on your own devices and in your own iCloud."
- **B · Today on the map** (`TodayMapScreen`; since 1.25 titled "On the map" with a span switch `map-span`, see §1.25) (since 1.26 pins coloured by day in the week spans, see §1.26) (1.27: day buttons and routes, see §1.27) (1.28: route on Today, see §1.28) (1.29: dotted routes along streets, see §1.29) (1.30: route length and arrows, see §1.30): today's expenses, oldest first, numbered 1, 2 …
  only those with a fix; all on one map (fitted to them), then the list (`todaymap-row-0` …:
  number or a grey "–", description, time · place or "no position", amount) with Today's total
  in the header. A row with a fix opens C. Footer `todaymap-count`: "N of M have a position".
  None with a fix: "No expense today has a position yet." (`todaymap-empty`).

## 15. Colours and icons (1.9, his ask 27 Oct 2026: "implement all of them"; `Looks.swift`, `Core/…/Looks.swift`)

- **Category look**: an SF Symbol in a coloured circle (`CategoryIcon`). A new install's ten
  categories each have one (`CategoryLooks.defaults`: Café cup/brown, Groceries cart/green,
  Restaurant fork and knife/orange, Transport car/blue, Shopping bag/pink, Home house/indigo,
  Health heart/red, Leisure masks/purple, Travel airplane/teal, Other grid/grey); any other
  category a grey tag; no category a grey question mark. Shown in every expense row, the
  category chooser, the check sheet (beside the category pill) and Statistics › By category.
- **Settings › Categories**: the icon (`categories-icon-0` …, value = the symbol) is its own
  button; it opens the 17 choices (`icon-choice-0` …; Cancel `icon-cancel`); a tap chooses and
  closes. Kept in UserDefaults `categoryIcons`, "name<TAB>symbol" per line. Renaming keeps the
  look (onto another category: that one's look stays); deleting drops the choice.
- **For whom** (his colours, by place in the list of three names, 1.33): first blue, second yellow (dark text), third green
  (`consumer-choice-2`; Others is `consumer-choice-3`), Others grey; a value not in the list is grey. Each row shows the name
  in a small coloured label (`ConsumerTag`, read aloud "for <name>"); the check sheet's four
  buttons (1.31) use the same colours.
- **Rows** (`ExpenseRow`): icon · description over "time · category" and the For-whom label ·
  amount, and under an amount in another currency "≈ SEK N" at its day's rate (none while the
  rate is missing).
- **Today card**: the first row of Today when there is something: the total (`today-total`,
  34 pt bold) and "1 expense" / "N expenses" (`today-count`). The section header is just "Today".
  1.10 (his pick B of the 27 Oct concept): on its right `WeekBars` (`today-week-bars`; value
  "Mon SEK 0, Tue SEK 125, …"): this week from the iPhone's first weekday, one bar per day,
  height = its kronor over the week's highest day (4 pt stub for none), today full accent colour
  (changed in 1.23: today's bar is now the same light accent as earlier days; only today's letter stays
  bold accent), earlier days lighter, days to come grey; narrow weekday letters under them, today's bold. (1.10
  also had a "This week" sum under the card; 1.11 removed it, his ask: only the small bars.)
  1.11 (his ask "take away all extra space"): the main list has compact section spacing and a
  34 pt minimum row height; the card's row insets are 4 pt top and bottom, each expense row's 3 pt;
  rows use a 26 pt category icon and no gap between their lines. The header is one block: the
  time (32 pt) and under it "Tue 27 Oct · <place>" in grey, the currency button on the right.
  Dictation is one row: the microphone (64 pt) on the left, the typing field and Go beside it,
  the status line under the field.
- **Same again**: swipe a Today row to the right (`row-same-again`; a full swipe runs it at once),
  or open an expense from the main screen and tap **Same again, now** (`entry-same-again`, above
  Delete expense; not in Statistics' lists, which have no location): a new draft with the same
  description, amount, currency, category, For whom and place, the time now, the GPS fix and
  area now, no "Heard"; it opens for checking like any new expense.
- **Saved**: every Save (new or changed) gives the success vibration and shows "Saved"
  (`home-saved`) at the top for 2.5 s (15 s under `-uiTesting`, so the slow CI simulator sees it).
- **Statistics**: above By category's rows a ring (`stats-category-ring`) of the span's
  categories in their colours, the total and the span in the middle. Last 30 days: one bar per day; since 1.24
  all bars, today's too, are light accent (0.35 opacity) and today has a bold accent "Today" above its
  bar (before 1.24 today's bar was full colour, the others lighter at 0.4).
- **App icon**: dark (light teal microphone on near-black) and tinted (white on black, the
  iPhone tints it) versions, both opaque like the main one.

## 1.13 · A photo per expense (his ask, 4 Nov 2026)

- Data: `Expense.photo` (JPEG, longest side 1600 px, quality 0.7, `.externalStorage`) and
  `Expense.photoThumb` (120 px) — both optional, so older expenses simply have none. Draft carries
  both; Save (new or edited) writes them. Never leaves the iPhone (not in the CSV).
- Check sheet, own section after the main one (`PhotoSection` in `PhotoViews.swift`):
  none → "Take photo" (`entry-photo-camera`, filled, only where there is a camera; opens the camera
  full screen) and "Choose photo" (`entry-photo-choose`, bordered; opens the photo library, images
  only; in UI tests it puts in a plain teal test picture instead). With one → the photo 160 pt high,
  full width (`entry-photo`, tap → `PhotoViewer` sheet: the photo fitted, `photo-viewer-image`,
  Done `photo-viewer-done`) and "Remove photo" (`entry-photo-remove`, red, no question; the change
  counts only on Save, Cancel keeps the old one).
- List row (`ExpenseRow`, Today, Yesterday, Statistics' day lists): the small copy 30×30, rounded,
  left of the amount; accessibility label "Photo".
- Camera permission text: "The camera takes a photo of a receipt or of what you bought, kept with
  the expense. It stays on your own devices and in your own iCloud."
- Test: `testAPhotoIsKeptWithTheExpense`.

## 1.14 · Quieter Yesterday, icon photo buttons (his asks, 4 Nov 2026)

- `yesterday-toggle` (replaces §4's 1.12 look): "Yesterday" + a small chevron (turns down when
  open), footnote, secondary colour, no row background (`listRowBackground(.clear)`), no count and no
  total — his words: "almost invisible". Behaviour unchanged.
- Photo row (replaces 1.13's two wide buttons): "Photo" in grey on the left; on the right two 40 pt
  circles without words — `entry-photo-camera` (accent fill, white camera) and `entry-photo-choose`
  (light accent, accent picture); accessibility labels "Take photo" / "Choose photo".
- Icons: `LineIcon` draws on the AMS Icon Library grid (24 pt, 1.9 stroke, round ends, no fill).
  `CameraGlyph` = the library's camera; `PictureGlyph` is new (frame, two hills, sun) and not yet
  in the library.


## 1.15 · Yesterday summary, place search and distance, photos to Apple Photos

- **Yesterday card** (adds to §4 and 1.14; the grey `yesterday-toggle` line stays as it is). When open,
  the first row under it is a summary card like Today's but without the week bars: yesterday's total
  in kronor in large numbers (`yesterday-total`, §9, same look as the Today card) and under it the
  count as "1 expense" / "N expenses" (`yesterday-count`). Then yesterday's expenses
  (`yesterday-row-0` …) as before. Nothing logged yesterday: no card, only "Nothing was logged
  yesterday." (`yesterday-empty`). Folded: no card.
- **Place search** (adds to §13, `PlaceChooser`): the system search bar at the top of the place page,
  prompt "Search places". Typing filters the Nearby and Other places lists to the names that contain
  the typed letters, ignoring capitals (a contains match, not only the start). Empty field = all
  places again. The "New place" line (`place-new-name`, `place-new-add`) and None
  (`place-choice-none`) are never filtered. A name that does not match is not shown, and the numbering
  `place-choice-N` follows the shown list.
- **Place distance** (adds to §13): each place row shows its distance on the right, in grey, identifier
  `place-distance-N` on the distance of choice N (the same N as `place-choice-N`). Value = metres from
  this expense's fix to the nearest earlier spot where that place was used (the nearest expense with
  that place and a fix; `Places.nearest`). Format: under 1 km: metres rounded to 10 m ("80 m");
  from 1 km to under 10 km: one decimal ("3.4 km"); from 10 km: whole kilometres ("25 km"). A
  place with no expense that has a position, or an expense (draft) without a fix: no distance, and no
  `place-distance-N` element. None and "New place" have no distance.
- **Photos to Apple Photos** (adds to 1.13): a photo taken with the in-app camera is also saved to the
  photo library (add-only access, `PHPhotoLibrary` `.addOnly`). The first save makes iOS ask for
  permission. A photo chosen from the library is never saved again. If permission is refused, or the
  save fails, nothing is shown and the photo stays with the expense as before. The saved copy is
  independent: removing the photo from the expense, or deleting the expense, does not remove it from
  Apple Photos.
- Permission text, `NSPhotoLibraryAddUsageDescription`: "Photos you take in the app are also saved to
  your photo library."
- Guide (How it works): the Today, Place visited and photo lines are updated for all four changes.

## 1.16 · Nearest first on the place page, Last week line

- **Nearest first** (adds to §13 and 1.15, `PlaceChooser`): a button at the top right of the place page,
  identifier `place-sort`, reading "Nearest first". Tap it and all places show in one list, in a
  section titled "By distance", the nearest first (smallest distance, the 1.15 distance, first). Places
  without a distance come last, in their usual order (the "Other places" order: latest used first). The
  Nearby and Other places lists are not shown in this order. The button then reads "Usual order"; tap it
  and Nearby and Other places come back.
- The choice is remembered: the next time the place page opens, it is in the order you left it. It is
  kept on this iPhone only.
- Without a GPS position for the expense (location turned off, or an expense from before 1.7, or a
  draft without a fix) there is no distance to sort by, so the button is not shown, and the page
  is in the usual order whatever was chosen before.
- The search ("Search places", 1.15) works in both orders: only names that contain the typed letters
  are shown, and the order of what is shown stays as chosen. "New place" and None are never filtered
  and stay in both orders. `place-choice-N` and `place-distance-N` number the places in the shown order.
- **Last week line** (adds to §1 and 1.15): under the small grey "Yesterday ›" line on the main screen
  there is a second small grey line, identifier `last-week-summary`, for example
  "Last week · SEK 1 234 · 12 expenses" (1 expense: "1 expense"). Last week = the week before this
  one, Monday to Sunday. The total is in kronor (euro expenses at their kronor value, as everywhere).
  It is just a line to read: not a button, it does not open or fold anything. Same small grey look as
  "Yesterday ›". Nothing logged last week: the line is not shown.
- Guide (How it works): the Place visited and Today lines are updated for both changes.

## 1.17 · Last week folds open, map on the place page

- **Last week is a button** (changes 1.16, §1): the small grey "Last week · SEK 1 234 · 12 expenses" line
  under "Yesterday ›" is now a button, identifier `last-week-toggle`, with a small arrow like
  "Yesterday ›". Same small grey look and same text as before.
- Tap it and last week's expenses fold open under it, the newest first. Rows are numbered
  `last-week-row-N` in the shown order. Tap it again and they fold away.
- It starts folded every time the app opens. The open or folded state is not remembered.
- Tap an expense to change it (the same check sheet as for Today). Swipe it to the left to delete it.
  Last week = the week before this one, Monday to Sunday, as in 1.16.
- Nothing logged last week: the button is not shown, as before.
- **Map on the place page** (adds to §13, §14, 1.15 and 1.16, `PlaceChooser`): at the bottom of the place
  page, after the place lists, there is a small map, about 150 points high, identifier `place-map`.
- For each place that has a GPS position the map shows a small dot with the place's name. The dot is at
  the spot where that place was used most recently. A teal dot shows where this expense was logged.
- Tap a place's name on the map to choose that place: the same as tapping it in the list (the page
  closes with that place chosen).
- The map follows the search ("Search places", 1.15): only the places still in the list are shown on
  the map. Clear the field and all places with a position are back. The sort order (1.16) does not
  change the map.
- No map when no place and no expense has a GPS position (for example location turned off and no
  place ever used with a position). If only the expense has a position, the map shows just the teal dot;
  if only places have one, just their dots.
- Guide (How it works): the Today line (Last week) and the Place visited line (map) are updated.

## 1.18 · This week line

- **This week line** (adds to the Today screen, 1.15 to 1.17): on the main screen, just above the small
  grey "Yesterday ›" line, there is a new small grey line, for example
  "This week · SEK 1 234 · 12 expenses" (1 expense: "1 expense"). Identifier `this-week-summary`.
- This week = Monday to today. The total is in kronor (expenses in other currencies at the bank's rate
  of their day, as everywhere). The number is how many expenses were logged in that time.
- It is just a line to read: not a button, it does not open or fold anything. Same quiet small grey look
  as "Yesterday ›" and the "Last week" line.
- Nothing logged this week (for example on a Monday morning before the first expense): the line is not
  shown.
- The Today card with its small week bars stays exactly as it was.
- Guide (How it works): a new line for "This week", next to the Yesterday and Last week lines.

## 1.19 · Eight helpers: same again, budget, search, report, favourites, undo

- **Same again on older rows** (adds to 1.12, 1.14, 1.17): rows under "Yesterday ›" and "Last week" get the
  same right-swipe action "Same again" as Today's rows. It logs the same expense again with the time
  now (today), the same description, amount, currency, category, who for and place as Today's "Same again".
  Before, only Today's rows had it. Swipe to the left still deletes.
- **Weekly budget** (adds to 1.18): Settings › "Weekly budget", a field for an amount in kronor, identifier
  `settings-budget`. Empty or 0 = no budget. With a budget, the "This week · SEK 1 234 · 12 expenses" line
  ends with "· SEK 766 left" (budget minus this week's total). If the total is above the budget it ends
  with "· SEK 120 over", in orange. Without a budget the line is as in 1.18. The budget is kept on the
  iPhone. The line is still hidden when nothing was logged this week.
- **Search expenses**: Statistics › "Search expenses", identifier `stats-search`, opens a Search page with
  a search field "Search expenses". The text is split into words; an expense is found when its
  description, category, place visited, town, who it was for or dictated sentence contains every word.
  Capitals and accents do not matter. Above the results: the count and the total in kronor, for example
  "3 expenses · SEK 245" (`search-summary`). Results are newest first, rows `search-row-N`; tap one to
  change it (the check sheet). Empty field: a hint line (`search-hint`). No match: "Nothing found."
  (`search-empty`).
- **Place totals** (adds to Settings › Places, 1.9): each place shows its total in kronor beside the number
  of expenses, for example "SEK 1 450 · 12" (expenses in other currencies at the bank's rate of their
  day, as everywhere). Identifier `places-total-N`. Before, only the number.
- **Photo zoom** (adds to 1.13): in the big photo view, pinch with two fingers to zoom in, up to 5 times, and
  drag to move around. Double-tap zooms to 2.5 times; double-tap again goes back to normal size. Before,
  the photo could not be zoomed.
- **Monthly report**: Statistics › "Monthly report", identifier `stats-report`, opens a page. A choice
  "This month" / "Last month" (`report-month`) shows the month's total in kronor, the number of expenses
  and the total for each category. The full-colour button "Share PDF" (`report-share`) makes an A4 PDF with
  the total, the categories and every expense of the month (date, time, description, category, who for,
  place, amount) and opens the share sheet to save or send it. An empty month shows "Nothing was logged in
  this month." (`report-empty`).
- **Favourites row**: on the main screen, under the microphone and the typing line, up to three small
  buttons with the descriptions you log most often (for example "Coffee", "Lunch", "Bus"), identifiers
  `favourite-0` to `favourite-2`. A description counts only when it was logged at least 3 times. One tap
  opens the check sheet exactly like "Same again" on that description's latest expense (amount, currency,
  category, who for, place visited; date = now); Save logs it. Nothing is logged without the check sheet. Before, no such row.
- **Undo after delete**: after a delete on the main screen (Today, Yesterday or Last week) a small bar
  (text `undo-text`) shows at the bottom for 6 seconds: "Deleted Coffee" and an "Undo" button (`undo-button`).
  Undo brings the expense back exactly as it was, photo included. After 6 seconds, or when another
  delete replaces it, the bar goes and the delete is final. Before, a delete could not be taken back.
- Guide (How it works): the Today lines (Same again on older rows, favourites, undo, budget, photo zoom),
  Place visited (place totals) and Statistics (search, report) are updated.
- What's new: a 1.19 entry with one line per feature.
- **Order under Today (1.19, his ask)**: "Yesterday ›" and, when open, its card and rows directly under
  it; then the "This week" line; then "Last week" and, when open, its rows. (1.18 had This week above
  Yesterday; 1.16–1.18 showed Yesterday's opened rows below the Last week line — a slip, fixed.)
- **Undo button**: at least 44 points high. The UI test taps it a second time when the simulator
  swallows the first touch after a swipe-delete.

## 1.20 · This week folds open, whole amounts, photo button words, Signs

- **This week folds open** (changes 1.18 "This week line", which was only a line to read; the 1.19 order
  stays): the small grey line "This week · SEK 901 · 13 expenses" (with the budget note "· SEK 766 left" or
  "· SEK 120 over" in orange when a weekly budget is set) is now a button with a small arrow ›, like
  "Yesterday ›" and "Last week ›". Identifier of the button `this-week-toggle`; the line's text keeps
  `this-week-summary`. Tap: all expenses of this week (Monday to now, including today and yesterday)
  fold open under it, newest first; tap again: they fold away. It starts folded every time the app
  opens (not remembered). Rows `this-week-row-N` (N from 0, newest first). Tap a row: the check sheet; swipe
  left: delete with the Undo bar; swipe right: "Same again" (as on Yesterday and Last week rows).
  Still hidden when nothing was logged this week. Before (1.18, 1.19): a line only, not a button.
- **Order under Today** (unchanged since 1.19): Yesterday › (and its card and rows when open) → This week ›
  (and its rows when open) → Last week › (and its rows when open).
- **Whole amounts** (Core: `Money rounding` = `WholeAmount.rounded(_:)` in
  `Core/Sources/ExpenseCore/WholeAmount.swift`, half away from zero; test `WholeAmountTests.swift`): a row in
  the This week and Last week lists shows its amount rounded to whole units, for example €10,00 → "€10",
  €6,45 → "€6", €53,15 → "€53", €7,50 → "€8". Only the display in those two folded lists. Kept with cents:
  the stored amount, Today's rows, Yesterday's rows, all totals and the check sheet. The grey
  "≈ 111 kr" line under an amount is unchanged. Before: the cents were shown there too.
- **Photo row words** (changes 1.14 "icon photo buttons"): in the new/edit expense sheet the two 40-point
  round icon buttons are now small capsule buttons with icon and word: "Take photo" (camera, full teal) and
  "Choose photo" (picture, light teal). Behaviour is unchanged (camera, library, Remove photo, one photo
  per expense). From his mark check of 19 Nov: a button that is only a symbol gets a word.
- **Signs in this app**: Guide (How it works) has a new section "Signs in this app", before "Your data",
  with every mark and colour that means something and its meaning: the arrow › (folds open), the consumer
  tags (first name blue, second yellow, third green, Others grey), the orange "over", the category round icon, the
  photo square on a row, "≈ … kr", whole amounts, the week bars (1.10 to 1.22: today strong teal, earlier days pale
  teal, empty or future days grey; since 1.23 today's bar is pale too, only its letter is bold; the Last 30 days chart follows in 1.24: pale bars, bold "Today" word above today's), "EUR · auto", "auto · 12 m away", the teal dot with white ring and the
  small named dots on the place map, the numbered circles and grey "–" on the day map, the red microphone,
  the Undo bar, full vs light teal buttons.
- Guide: the This week line, the Last week line (whole amounts) and the photo row text are updated.
- What's new: a 1.20 entry with one line per change.

## 1.21 · Day on week rows, whole extra amounts on the week lines

- **Day on week rows** (changes 1.20 "This week folds open" and 1.18 "Last week folds open"): a row in the
  opened This week and Last week lists now shows the short weekday, then the time, then the description, for
  example "Wed 10:24 · Café". Before: "10:24 · Café". Code: `ExpenseRow(showsWeekday: true)` on the
  `this-week-row-N` rows and on the Last week rows. Today's and Yesterday's rows keep `showsWeekday: false`
  (the default) and show only the time, because the day is clear there. Nothing else on the row changes
  (amount, tags, photo square, "≈ … kr", swipes, identifiers).
- **Whole extra amounts on the week lines** (extends 1.20 "Whole amounts"): the grey "This week · …" and
  "Last week · …" lines already showed the kronor total in whole kronor ("SEK 901"). When an expense has no
  exchange rate yet (no internet, so it cannot be turned into kronor), the line adds that amount separately,
  for example "+ €7.50". That part is now whole too: "+ €8". Code: `Money.text(_, whole: true)` in
  `App/Sources/ExchangeRates.swift`, which uses `WholeAmount.rounded(_:)` (half away from zero, so €7.50 becomes
  €8). Before: "+ €7.50". Everywhere else (Statistics, Monthly report, Search, the check sheet) this part keeps
  its cents, because `whole` is false there by default.
- **Unchanged**: the kronor total and count on the lines, the budget note ("· SEK 766 left" / "· SEK 120 over"),
  the order under Today, the folded start, the whole amounts on the rows from 1.20, the stored amounts.
- Guide: the This week and Last week texts now mention the weekday on each row and the whole "+ €8"; the
  "Signs in this app" entry about whole amounts adds the "+ €8" part.
- What's new: a 1.21 entry with one line per change.

## 1.22 · Total card with week bars inside This week and Last week

- **This week card** (changes 1.20 "This week folds open"): when the This week button (`this-week-toggle`)
  is open, the first thing under it is a summary card like Today's, before the rows `this-week-row-N`:
  this week's total in large numbers in whole kronor ("901 kr", identifier `this-week-total`), under it the
  count ("13 expenses", 1 = "1 expense", identifier `this-week-count`), and on the right seven small bars
  (`this-week-bars`, same `WeekBars` as Today's): Monday to Sunday of this week (from the iPhone's first
  weekday). Today full accent teal and its letter bold, earlier days light teal, days to come (and days with
  nothing) a 4 pt grey stub; each bar's height = that day's kronor over the week's highest day.
- **Last week card** (changes 1.17 "Last week folds open"): same card under the open Last week button:
  `last-week-total` (last week's total, whole kronor), `last-week-count`, `last-week-bars`: the seven days
  Monday to Sunday of last week, all light teal (none full teal, today is not in last week); a day with nothing
  is a grey stub.
- **Before** (1.17 to 1.21): opening them showed only the list of expenses, no total card, no bars.
- **Unchanged**: Today's card (`today-week-bars` keeps its identifier), Yesterday's card (no bars), the grey
  line texts, the weekly budget note (stays on the This week line, not in the card), the order under Today,
  the folded start, rows and swipes, the whole amounts.
- Guide: the This week and Last week texts describe the card; the "Signs in this app" week-bars entry says the
  bars also appear in the opened This week and Last week cards (full teal = today; light teal = a day that has
  passed; grey stub = nothing spent or still to come).
- What's new: a 1.22 entry with one line per change.

## 1.23 · Highest five highlighted in the week lists, today's bar no longer strong

- **Top five highlighted** (adds to 1.20 "This week folds open" and 1.17/1.18 "Last week folds open"): in
  the opened This week list (`this-week-row-N`) and the opened Last week list, the five highest expenses of
  that week get a tinted row background, like a highlighter. Rule: rank the week's expenses by their amount
  in kronor, each at the rate of its own day (the same conversion as the totals; an expense with no rate yet
  counts as 0 and is never tinted); the five highest are tinted. Only when the week has MORE than five
  expenses; with five or fewer nothing is tinted (all would be). Ties: the one listed earlier (higher in the
  list, newest first) wins. Tint = the accent colour (teal) at low opacity, applied with
  `.listRowBackground` on those rows; the other rows keep the normal background. Today's and Yesterday's
  lists are not tinted. Code: `Statistics.highest(_:count:rates:calendar:)` in Core returns which rows;
  tested by one data test. Before (1.17 to 1.22): no row in these lists was tinted.
- **Today's bar no longer strong** (changes 1.10 and 1.22, the `WeekBars` on the Today card and in the opened
  This week and Last week cards): today's bar is the same light accent colour as the days that have passed.
  Only today's weekday letter under the bars stays bold accent colour. Days to come: grey stub; heights and
  the accessibility value ("Mon SEK 0, Tue SEK 125, …") unchanged. Before (1.10 to 1.22): today's bar was
  full accent colour. (Statistics' Last 30 days chart is a different chart and was unchanged in 1.23; 1.24 brings it in line.)
- Guide (How it works): the Today line, the This week and Last week texts, and "Signs in this app" (week-bars
  sign changed; new sign: light teal row = one of the week's five highest) are updated.
- What's new: a 1.23 entry with one line per change.

## 1.24 · "Today" word on the 30-day chart, note under the tinted week rows (his yes, 20 Nov 2026)

- **Last 30 days chart** (`stats-chart`, Statistics §10; changes 1.9 and 1.23): today's bar is no longer full
  accent colour. All bars, today's included, are the accent colour at 0.35 opacity (was 0.4 for the days other
  than today, same value as the `WeekBars` since 1.23). Instead, today's bar carries a small bold accent-colour
  "Today" above it (an annotation on today's bar mark, shown even when today's value is 0, so the stub is
  still marked). Before (1.9 to 1.23): today's bar full accent colour, the others 0.4, no word. Day count (30,
  today the last), bar heights, 0 for a day with nothing, and the identifier `stats-chart` are unchanged.
- **One rule for today** (whole app): light bar, accent-colour marker text. Week bars (Today card, This week,
  Last week): bold accent day letter (1.23). Last 30 days: bold accent word "Today" (1.24). No bar is full
  colour any more.
- **Note under the tinted rows** (adds to 1.23): in the opened This week and Last week cards, directly under
  the count ("N expenses", `this-week-count` / `last-week-count`), when the week has MORE than five expenses
  (the same condition as the tint in 1.23) a small line: a light teal swatch (small rounded square, accent at
  the same opacity as the row tint) followed by "= the 5 highest" (caption size, secondary text colour).
  Identifiers `this-week-top-note` and `last-week-top-note`. With five or fewer expenses (or none) the line is
  not in the view at all, because no row is tinted then. Before (1.23): the tint had no explanation on the
  screen, only in How it works. Today's and Yesterday's cards are unchanged.
- Guide (How it works): Statistics (Last 30 days), This week and Last week texts; "Signs in this app": the
  week-bars sign now also covers the "Today" word of the 30-day chart (a light bar there too, never full
  teal), the tinted-row sign mentions the swatch line. No sign says a today bar is full teal any more.
- What's new: a 1.24 entry with one line per change (before / now for both, plus the guide line).
- Tests: one screen test finds `this-week-top-note` by its identifier (a week with more than five expenses)
  and checks that it is absent with five or fewer.

## 1.25 · Three small day cards, map by span (his asks, 20 Nov 2026; he picked the cards from a picture of 3 options)

- **Three cards on one line** (replace the 1.12/1.14 Yesterday line, the 1.16-1.18 Last week and This week
  lines and their 1.20 fold-open; §1 item 4, 1.15, 1.17, 1.18, 1.20, 1.22): under the Today card, three small
  cards in one row, in the order Yesterday, This week, Last week. Each is a button: `day-tile-yesterday`,
  `day-tile-this-week`, `day-tile-last-week`; its accessibility label reads e.g. "This week, 901 kr". Content:
  its name in its own colour (Yesterday amber/orange, This week teal, Last week indigo), the total in whole
  kronor, large and bold (§9 rates; an amount with no rate yet is added separately, whole, "+ €8"), and under
  it: Yesterday "N expenses" (1: "1 expense"); This week and Last week seven tiny day bars Monday to Sunday (same
  `WeekBars` look as 1.23: light, bold accent letter only for today, short grey stub for an empty or future day;
  Last week has no today).
- **Open and close**: tap a card = it turns full colour (its colour as background, white writing) and its
  expenses open below it; tap again = closed. Only one is open at a time (tapping another switches). All closed on
  launch (plain view state). A card with no expenses shows "0 kr" and a tap does nothing (it never opens).
  Before: three grey lines with a chevron "›", each folding open on its own, hidden when empty.
- **Rows** keep their identifiers `yesterday-row-N`, `this-week-row-N`, `last-week-row-N` and behaviour (tap to
  edit; swipe left Delete with the 1.19 Undo bar; swipe right Same again; whole amounts and weekday + time on the
  week rows, 1.20/1.21).
- **Below an opened week** (This week / Last week): a small line with `this-week-count` / `last-week-count`
  ("N expenses") and, with more than five expenses, `this-week-top-note` / `last-week-top-note` (swatch + "= the
  5 highest", 1.24); the five highest rows keep the light teal tint (1.23). The big total + bars card of 1.22
  (`this-week-total`, `last-week-total`, `this-week-bars`, `last-week-bars`) is gone: the tile carries total and
  bars. Below an opened Yesterday: only yesterday's rows; the 1.15 summary card (`yesterday-total`,
  `yesterday-count`) is gone (the tile shows total and count).
- **Weekly budget** (changes 1.19): the "· SEK 766 left" / "· SEK 120 over" (orange) note no longer ends a grey
  line; it shows in the opened This week's line with the number of expenses. Empty or 0 = no budget, as before.
- **Map by span** (changes §14 B and 1.8): the map button (`home-map`) still opens on Today; a switch at the top
  (`map-span`, segmented) chooses Today / This week / Last week / Month (this calendar month, from the 1st).
  Pins, numbers (oldest first, only those with a fix), the count footer `todaymap-count` ("N of M have a
  position") and the list (`todaymap-row-N`) follow the choice; the list header shows the choice's name and its
  total. Row time text: Today "10:24 · place"; This week / Last week weekday + time ("Fri 10:24"); Month date +
  time ("20 Nov · 10:24"). Navigation title "On the map" (was "Today on the map"). Empty span:
  `todaymap-empty` with the span's wording. A row with a fix still opens C.
- Guide (How it works): the Today section describes the three cards, the budget and the map; "Signs in this
  app": the chevron sign is replaced by the card colours (amber = Yesterday, teal = This week, indigo = Last
  week; full colour = the open one); week-bars, tinted-row, budget and map signs adjusted.
- What's new: a 1.25 entry (before / now for the cards, open/close, week line, Yesterday, budget, map, guide).
- Tests: one screen test finds the three `day-tile-*` buttons, opens This week, checks switching and the
  empty card; one test for the map switch `map-span`. Older tests that used `*-toggle` identifiers move to the
  tiles.

## 1.26 · Map pins coloured by day (his ask, 20 Nov 2026)

- **Day colours** (changes §14 B and 1.25): in the spans This week and Last week of `TodayMapScreen`
  (`map-span`), each numbered pin has the colour of its weekday: Monday blue, Tuesday green, Wednesday orange,
  Thursday purple, Friday pink, Saturday red, Sunday brown. Before (1.25) every pin was teal. Rule in Core:
  `DayColours` (Core/Sources/ExpenseCore/DayColours.swift): `names` = ["blue","green","orange","purple","pink",
  "red","brown"], Monday first; `name(for:calendar:)` gives a date's colour by its weekday, whatever the first
  day of the week is.
- **List numbers**: the round number at the left of each row (`todaymap-row-N`) has the same day colour as its
  pin. A row without a position keeps the grey "-". Numbers still count oldest first across the whole span.
- **Colour line** `todaymap-legend`, directly under the map: a small coloured dot and the short day name
  ("● Mon ● Tue ..."), only for the days that have a pin, Monday first. Not shown in Today and Month.
- **Today and Month unchanged**: pins and numbers teal, oldest first, no legend.
- Guide (How it works): the map sentence mentions the day colours and the colour line; "Signs in this app": the
  numbered circle takes the colour of its day in This week and Last week, the line under the map shows which
  colour is which day.
- What's new: a 1.26 entry (before / now for pins, list numbers, colour line, Today and Month, guide).
- Tests: data test `testEachWeekdayHasItsOwnColour` (DayColoursTests.swift); screen test
  `testTodayIsShownOnTheMap` also switches to This week and finds `todaymap-legend` with today's short weekday
  in it.

## 1.27 · Day buttons and routes on the week map (his yes, 20 Nov 2026)

- **Day buttons** (change §14 B and 1.26): in This week and Last week of `TodayMapScreen`, the colour line
  `todaymap-legend` under the map is now a row of small capsule buttons `todaymap-day-<short day name>` (e.g.
  `todaymap-day-Fri`), one per day that has a pin, Monday first. Each shows the short day name in its day colour
  on a light background of that colour; the dots of 1.26 are gone. Today and Month: no buttons.
- **Choosing a day**: tap a day and the map shows only that day's pins and its route and zooms to them; the
  list shows only that day's expenses; the button turns full colour with white writing; the footer
  `todaymap-count` ("N of M have a position") counts that day; the list header shows the day ("This week · Fri")
  and that day's total. Tapping the same day again, or switching `map-span`, shows the whole week again.
- **Numbers**: the pin and list numbers stay the week's numbers (pin 5 stays 5 when only Friday shows).
- **Hint** `todaymap-day-hint`, a small grey line under the map's footer: "Tap a day to show only that day."; with a
  day chosen: "Only Fri · tap it again for the whole week."
- **Route lines**: for each day with two or more pins, a thin line in that day's colour joins its pins in the
  order paid (oldest first). Days with one pin: no line. Today and Month: no lines.
- **Core rule**: `DayColours.byDay(_:date:calendar:)` groups things by weekday, Monday first, each day's things
  oldest first; used for the buttons and the routes.
- Guide (How it works): the map sentence describes the day buttons and the route lines; "Signs in this app":
  the numbered circle line mentions the day buttons (full colour = the day shown alone), and a new line: a thin
  coloured line between pins = the way you went that day, in the order you paid.
- What's new: a 1.27 entry (before / now for the buttons, choosing a day, numbers, hint, routes, Today and
  Month, guide).
- Tests: data test `testThingsAreGroupedByDayOldestFirst` (DayColoursTests.swift); screen test
  `testTodayIsShownOnTheMap` now taps today's day button in This week, finds the hint (`todaymap-day-hint`)
  saying "Only", and taps the button again.

## 1.28 · A route on Today too (his yes, 21 Nov 2026)

- **Today route** (change §14 B and 1.27): in Today of `TodayMapScreen`, when two or more of today's expenses
  have a position, a thin teal line joins today's pins in the order paid (oldest first, pin 1 → 2 → 3), so you
  see the way you went today. Same thickness as the week routes (3 points). One pin or none: no line.
- **Unchanged**: This week and Last week keep one line per day in the day's colour (two or more pins);
  Month still has no line (too many days for one line). No new data rule.
- Guide (How it works): the map sentence says Today has a teal route too and Month none; "Signs in this app":
  the thin line sign says teal in Today, the day's colour in This week and Last week.
- What's new: a 1.28 entry (before / now for the Today route, week and Month unchanged, guide).
- Tests: no new test (the route is drawn on the map, which screen tests cannot see); the existing screen test
  `testTodayIsShownOnTheMap` still passes.

## 1.29 · Dotted, hand-drawn routes that follow streets (his ask, 21 Nov 2026)

His ask: "Make the lines a bit more organic and hand written. Maybe dotted? Maybe follow some roads, if not too far."

- **Dotted** (change §14 B, 1.27, 1.28): the route lines on `TodayMapScreen` are a row of small round dots, 4 points
  wide, same colours as before (Today teal; This week / Last week one line per day in the day's colour; Month still
  no line). Before (1.28): a thin solid line, 3 points, straight from pin to pin.
- **Along streets when close**: between two pins at most 2 km apart (straight line) the dots follow the way on
  foot that Apple Maps finds between the two places. Used only when Apple Maps finds one and it is not more than
  three times as long as the straight line (no strange detours). Pins closer than 30 m get no street way.
- **Bow elsewhere**: farther than 2 km, no way found, no internet, or very close pins: the dots go in a gentle
  hand-drawn bow from pin to pin instead of a ruler-straight line. Consecutive bows bend to alternate sides, with a
  small natural wobble.
- **Timing**: street ways need the internet; looked up when the map opens and remembered while the screen stays
  open. Until they arrive (or without internet) the bows show, then the street ways replace them. Order is still
  oldest first, pin 1 → 2 → 3. Lines still need two or more pins with a position that day. Pins, numbers, colours
  and day buttons unchanged.
- **Data**: the app sends only the two pin positions to Apple Maps to ask for the way; nothing else.
- **Core `RouteShape`** (`Core/Sources/ExpenseCore/RouteShape.swift`): `roadReach = 2000` m, `nearest = 30` m;
  `asksForRoad(straight:)` is true when 30 < straight <= 2000; `usesRoad(straight:road:)` is true when it asks and
  the road length is <= 3 x straight; `bow(from:to:side:steps:)` = quadratic bow whose middle is bent sideways by
  15 % of the distance to `side` (+1 left / -1 right), plus a small sine wobble of 2 %; first point = start, last
  point = end. Data test: `RouteShapeTests`.
- **App**: `RoadWays` (in `MapViews.swift`) asks `MKDirections` for a walking route per pin pair, one at a time,
  keeps the results while the screen is open, and is skipped in UI tests (`-uiTesting`). Stroke =
  `StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round, dash: [0.1, 8])`, opacity 0.85.
- Guide (How it works): the map sentence and the "Signs in this app" line sign describe the dotted line, along
  streets when close, otherwise a gentle bow.
- What's new: a 1.29 entry (before / now for dots, streets, bows, internet, data, guide).
- Tests: data test `RouteShapeTests` only; the drawing itself is not visible to screen tests.

## 1.30 · Route length and direction arrows (his yes, 21 Nov 2026)

His yes to two ideas.

- **Route length**: on "On the map", in the small grey lines under the map (with "N of M have a position"), a new line
  tells how long the drawn route is: "Route: about 850 m" / "Route: about 2.4 km". Rounded like the place distances
  (whole 10 m below 1 km, one decimal below 10 km, whole km above). Very short: "Route: under 50 m". When This week /
  Last week shows several days' routes the line adds them up: "Routes: about 5.3 km in all". With one day chosen by
  the day buttons only that day's route counts. It measures the dotted line as drawn (along the street way where it
  follows one, along the bow elsewhere): the way drawn, not a measured walk (no GPS track). Shown only when a route is
  drawn (two or more pins with a position); Month has no route, so no line. While the street ways are still being
  looked up the number can change a little when they arrive. Before (1.29): no length.
- **Direction arrows**: on each dotted route a small hand-drawn arrowhead (a chevron, stroked with round ends, in the
  route's colour with a thin white edge so it shows on any map) sits halfway along every stretch from one pin to the
  next and points the way you went (older pin to newer pin). Before: only the numbers told the order.
- **Map interaction**: to keep the arrows pointing right the map no longer turns (two-finger rotate) or tilts; move
  and zoom still work. Before 1.30 the map could be turned.
- **Core `RouteShape`**: `length(_:)` = sum of the distances along a `[Fix]`; `lengthText(_:)` = "under 50 m" below
  50 m, else "about " + `Places.distanceText`; `halfway(of:)` returns the point halfway along a leg by length and its
  bearing in degrees clockwise from north (flat, longitude x cos latitude); nil for a leg shorter than 1 m.
  Data test `testRouteLengthAndHalfway` in `RouteShapeTests`.
- **App**: `RoadWays.legs(through:)` returns one `[Fix]` list per pin-to-pin stretch (street way or bow); `path`
  joins them. Arrows are `RouteArrow` annotations rotated by the bearing. Map is
  `Map(initialPosition:interactionModes: [.pan, .zoom])`. Footer text id `todaymap-route-length`.
- Guide (How it works): the map text tells about the length line, the arrows and the map that no longer turns;
  "Signs in this app" has the arrowhead sign.
- What's new: a 1.30 entry (before / now for length, several days, how measured, arrows, no turning, guide).
- Tests: data test `testRouteLengthAndHalfway`; screen test `testTheRouteSaysHowLong` (finds `todaymap-route-length`).

## 1.31 · Who it was for: four buttons on one line (his ask, 22 Nov 2026)

His words: "I don't want to press the toggle in order to change from one person to the next.
Make it so that it fits on one line."

- **Check sheet** (`EntryEditor`, new and edit): under the category, `ConsumerButtons` (in `CategoryViews.swift`)
  replaces the pill that opened the For whom list (`ConsumerChooser`, removed; ids `entry-consumer` and
  `entry-consumer-value` are gone). Four capsule buttons on one line, equal widths, order as before:
  first name `consumer-choice-0`, second `consumer-choice-1`, third `consumer-choice-2`, Others `consumer-choice-3`.
  One tap chooses and the sheet stays. Chosen: full colour with its text colour (first blue, second yellow with
  dark text, third green, Others grey), accessibility value "Chosen". Not chosen: a light tint (15 %) of its
  colour, the writing in its colour (second place dark yellow, `Looks.consumerInk`). Subheadline semibold, one line,
  shrinks to 70 % before it would wrap. Before (1.30): one pill, a tap opened a list, a tap there went back.
- Unchanged: a new expense is the first name; Same again and favourites keep the expense's person; the row tags.
- Guide (How it works): For whom describes the buttons; "Signs in this app" has the buttons sign.
- What's new: a 1.31 entry.
- Tests: `testWhoItWasForIsOneTapOnOneLine` (new: four buttons on the same line, inside the screen, one tap
  chooses the third name then Others, only one chosen, the sheet stays); `testTheConsumerStartsAsTheFirstNameAndIsKept` and
  `testTheRowShowsWhoItWasFor` now tap the buttons directly.

## 1.32 · Date and place line in full (his ask, 22 Nov 2026)

From his phone picture of 22 Nov in Benalmádena: the line under the time read "Sun, 22… · Benalm…" with free
space beside it. He said "fix".

- **Header** (main screen, first card): the currency button (`home-currency`) now sits in one row with the big
  time (time left, button right, centred on the time). The grey line with the date (`home-date`) and the place
  (`home-place`) is below that row and has the whole width of the card. Before (1.11 to 1.31) the button stood
  beside the time and the line together, and the line got only about half of the width, so both the date and the
  place were cut. The date never shrinks (`fixedSize`); a place too long for the line ends with "…".
- Test hook: `-uiTestingPlace <name>` sets the place name in UI tests.
- What's new: a 1.32 entry. Guide (Currency): the button is beside the time; the grey line under it shows the date and place.
- Test: `testTheDateAndPlaceLineHasTheWholeWidth` (place "Santa Cruz de Tenerife, Spain"; the date and the place
  start below the currency button and stay on the screen).

## 1.33 · The "who was it for" names are the owner's own (26 Nov 2026)

Why: the repository is public, and the names of the owner, their company and their partner were written in the code.

- **Stored value**: an expense's `consumer` stays the plain name string, so every expense already saved keeps its value.
  The model's stored default is now `""` (every initialiser sets a name, so it is never used).
- **The list**: UserDefaults `consumerNames` (`Consumers.key`), the three names one per line; "Others" is always the
  fourth button and is not stored. `Consumers.names` / `all` / `initial` read it; the first name is what a new expense
  starts with. Until it is filled, `Consumers.names` answers the neutral defaults Me, Work, Partner.
- **Seeding, once** (`WhoNames.seed(from:)` in Core, called by `Consumers.seedIfNeeded` from `ExpensesApp.init`, before
  any screen shows): when `consumerNames` is empty, the distinct `consumer` values of the stored expenses, oldest
  first by date, "Others" and empty ones left out, at most three. Fewer than three: the empty place takes the default
  of that place (Me / Work / Partner; the next unused default when that name is already taken). No expenses (new
  install): Me, Work, Partner. A UI test run clears `consumerNames` first, like the category list.
- **Colours by place** (`Looks.consumer`): first blue, second yellow (dark text, `consumerInk` dark yellow), third green,
  Others and any name not in the list grey. Same colours as before 1.33.
- **Settings › Your expenses › Who it was for** (`WhoScreen`, `settings-who`): three text fields `who-name-0…2` with the
  colour dot, "Others" grey and fixed below. Toolbar Cancel (`who-cancel`, nothing changes) and Save (`who-save`,
  full colour, disabled until something changed and the list is valid: no empty name, no two the same, none "Others").
  Save renames the value in every stored expense in one look-up per expense (`WhoNames.renames`, so a swap works),
  writes `consumerNames`, and the buttons, tags, search, CSV and report follow. No Mac target, so no Escape key.
- Not touched: favourites, Same again, the undo bar, statistics, search and the report only copy or print the stored string.
- Guide (For whom, Signs in this app) and What's new (1.33) updated; history entries 1.6–1.31 no longer name people.
- Tests: Core `WhoNamesTests` (seeding rule, rename and validity rules; invented names); the UI tests that tapped the
  buttons now work by place (a new install shows Me / Work / Partner).

## 1.34 · Picture mode (26 Nov 2026)

For making screenshots without taps and without real data. Not a feature the owner uses; it runs only from a launch word.

- **Launch words** (read by `PictureMode.parse` in Core, `PictureMode.swift`): `-pictures` turns picture mode on;
  `-show <screen>` with `map`, `statistics`, `yesterday`, `this-week` or `last-week` opens that screen (0.7 s after the start, the map or
  Statistics pushed on the main screen; the Yesterday / This week / Last week card opened). `-show` without `-pictures`
  does nothing; an unknown screen word opens nothing. Test: Core `PictureModeTests`.
- **Sample** (`PictureSample.swift`): 24 invented expenses in SEK — 6 today (never in the future, always today) and 18
  over the 13 days before, dates relative to now; some with an invented place and a position in central Stockholm
  (corner café, market hall, pharmacy …), two with none. "Who was it for": Sam, Alex, Robin, held in memory
  (`Consumers.pictureNames`, which `Consumers.names` answers first). `homeCurrency` stays "SEK"; the currency button
  shows SEK; the place line says "Stockholm, Sweden". Nothing personal.
- **What it never touches** (`ExpensesApp.isolated` = `-uiTesting` or picture mode): the store is in memory only
  (`isStoredInMemoryOnly`); no location question and no location request; no internet (exchange rates fixed, no
  street-way look-ups for the map routes); no `UserDefaults` write (the names are not seeded or stored; the category,
  icon and name settings are not wiped as `-uiTesting` does) and no file written. Closing the app drops the sample.
- **Normal starts and UI tests** behave exactly as before (`-uiTesting` keeps its own clearing, fixed rates, timings and hooks).
- Texts: What's new (1.34), Guide part "Pictures of the app", Settings budget note (said a "This week" line that is a card
  since 1.25: now "When you open “This week” on the main screen, it then says how much is left."). Signs in this app: no change.
- Tests: one Core data test (`PictureModeTests`); no new UI test.

## 1.35 · Place photo, place position, Home Screen actions, picture guide (29 Nov 2026)

1.34 never reached TestFlight (GitHub had no Mac free); 1.35 is the first build that brings picture mode to the owner's phone.

### Photo for a place
- Model `PlacePhoto` (SwiftData, `Expense.swift`): `key` (the place's name, trimmed and lowercased: `PlacePhoto.key(_:)`), `photo`
  (`externalStorage`) and `thumb` (the small copy, as for an expense photo). One photo per place. The store is made with
  `Expense.self, PlacePhoto.self`.
- Settings › Places › tap a place opens the place page (rename). New part **Photo**, like the expense photo (`PhotoViews.swift`):
  `place-photo` (the picture), buttons `place-photo-camera` ("Take photo"), `place-photo-choose` ("Choose photo"),
  `place-photo-remove` ("Remove photo"). A camera photo is also saved to Apple Photos, as for an expense; a chosen one is not.
- Save keeps the photo; Cancel drops it (nothing is written before Save). Renaming a place moves its photo to the new key; when the new
  name already exists the places join (the photo on the page, if any, becomes the joined place's photo; otherwise the existing place's photo stays). Deleting a place deletes its photo.
- Shown: `place-thumb-N` (small round picture beside the place's name in the Place chooser, N = row) and `entry-place-photo`
  (beside the place button on the check sheet). A place without a photo shows nothing there.
- Photos stay on the iPhone (not in the CSV).

### Place position (`Places.position`, Core `Places.swift`)
- `Places.later` = 30 minutes. `Places.isLater(date:loggedAt:)` is true when `loggedAt - date > 30 min` ("entered later", e.g.
  "Coffee 45 yesterday", or the time changed back by hand on the sheet).
- `Places.position(place:date:loggedAt:loggedFix:history:)` returns `(fix, fromPlace)`:
  1. the place (trimmed, lowercased) has a position in `Places.spots(history:)` — the GPS of its latest expense that has one —
     → that position, `fromPlace = true`, always, also when the phone is somewhere else;
  2. otherwise, entered later → no position (`nil`);
  3. otherwise the phone's position at the moment of logging.
- `Draft` keeps `loggedAt` (now for a new expense; the expense's `createdAt` when editing), `loggedFix`, `fixFromPlace`, `settled`;
  `settlePosition(visits:)` applies the rule and sets `settled`; `isLater` is the check above. It runs when the place or the time is
  changed on the sheet and at save. `Expense.apply` writes a new position (latitude, longitude, accuracy) only when `settled`.
- Entered later: the app no longer fills in a place by itself (the "auto · N m away" suggestion is skipped). A place chosen by hand
  works as above.
- Check sheet, under the small map: caption "Position of <place>" when `fixFromPlace`; otherwise the usual caption (town, ±N m).
  Entered later with no position: no map; instead a grey line `entry-map-later`: "Entered later: no position kept — the phone is
  somewhere else now. Choose a place to use its position."
- An expense with no position has no pin on the maps and no distance in the place list (unchanged).
- Test: Core `PlacesTests` (the rule, the 30-minute edge, place without position).

### Home Screen actions (`Shortcuts.swift`, `Info.plist`)
- `UIApplicationShortcutItems` in Info.plist: `dictate` "Dictate expense", `type` "Type expense", `map` "On the map". The fourth,
  `same-again`, is dynamic: title "Same again", subtitle = the description of the latest expense; set by `QuickActions.update(latest:)`
  whenever the app leaves the screen; none (empty list) when there is no expense. Not set in tests and picture mode.
- `QuickActionDelegate` (`@UIApplicationDelegateAdaptor`) and `QuickActionSceneDelegate` hand the chosen item to
  `QuickActions.shared.pending` at a cold start and while the app runs. `ContentView` takes it: `dictate` = start listening
  (as the Action button, §2); `type` = the typing field gets focus; `map` = opens the map of Today (§14); `same-again` = opens the
  check sheet for the latest expense at now (as "Same again, now").
- "Dictate expense" from the Action button / Shortcuts app is unchanged.

### How it works as a picture guide (`GuideViews.swift`, `Releases.swift`)
- `Guide.parts` (`GuidePart`: title, picture name, numbered marks, lines) replaces the long list; `Guide.sections` stays as plain text.
  Settings › How it works is `GuidePage`.
- Pictures: `Assets.xcassets/Guide-<name>-day|night.imageset` (JPEG, 804 x 1748 = a 402 x 874 pt screen at 2x), made from picture mode
  with invented values: `home` (Say it), `week` (the cards, This week open), `map`, `stats`. Marks are in points of the picture.
- A tap on a picture (`guidePicture-<name>`) opens `GuideViewerView` (sheet; Done, Escape; pinch or double-tap to zoom, up to 3x) with
  the lines. Under each picture: "Tap the picture to see it bigger".
- New part "Home Screen actions and Action button"; "Place visited" tells the photo and position rules; "Signs in this app" has two
  new signs (small round picture beside a place's name; grey line "Entered later: no position kept").
- Rule (his, 27 Nov 2026): a part is read in a minute — one picture and a few lines of one sentence each; every detail is here instead.

### Texts and tests
- What's new 1.35. Version 1.35.
- Tests: Core data test for the position rule; one screen test each for the place photo buttons and the entered-later line (by the
  identifiers above).

## 1.36 · App name "AMS Manual Expenses", paid by Cash or Card (his asks, 30 Nov 2026)

### App name
- Display name (Home Screen) and the main screen's navigation title: "AMS Manual Expenses" (before: "Expenses"). The iPhone may cut a long
  name on the Home Screen ("AMS Manual Expe…"); that is iOS, not the app.
- Texts: "Allow it in Settings › AMS Manual Expenses." (mic/speech status, §2); the Shortcuts description "Opens AMS Manual Expenses…" and the
  Siri phrases (§12); the Guide's Action button path "Shortcut › AMS Manual Expenses › Dictate expense".
- Files: CSV "AMS Manual Expenses.csv"; monthly PDF "AMS Manual Expenses 2026-11.pdf" (year-month), its heading
  "AMS Manual Expenses — November 2026". Old What's new entries keep the old name (history).

### How it was paid (`Expense.payment`, check sheet, rows, CSV)
- Model: `Expense.payment: String`. "" or "Cash" = cash; "Card" = card. Default "" in the model; every expense from before 1.36 has "" and
  counts as Cash (a light SwiftData migration with a default value; nothing is rewritten). A new expense is saved as "Cash".
- Check sheet (§5): two small buttons (`PaymentButtons(compact: true)`) on the place line, right of the place (his ask; the place is
  the `entry-place` NavigationLink in the same HStack — a Button + navigationDestination there froze the sheet). One tap chooses, the sheet
  stays open. Ids `payment-choice-cash` ("Cash") and `payment-choice-card` ("Card"); the chosen one has accessibilityValue "Chosen".
  Chosen Cash = full brown button; chosen Card = full indigo button; the other one is light in its own colour. A new expense starts
  with Cash. Editing an old expense shows "" as Cash chosen. `Draft.payment` carries the choice; `Expense.apply` writes it.
- List rows (`ExpenseRow`, Today, Yesterday, week lists, day lists, search, category lists): when the expense is paid by card the grey
  line under the description shows the small word "Card" (with the time / category parts as before); cash shows nothing.
- "Same again" (swipe, Home Screen action, favourites row) copies `payment` with the rest. Undo after delete restores it.
- CSV (§6): new column "Paid" after "Consumer": "Cash" (for "" too) or "Card". Total column order: Date, Time, Description, Category,
  Consumer, Paid, Place visited, Amount, Currency, Place, Time zone, Latitude, Longitude.
- Unchanged: totals, statistics, search, monthly report, budget, maps. Payment is not a filter and not a total.

### Texts and tests
- What's new 1.36; How it works: the check-sheet part has the Cash/Card line; "Signs in this app" has two new signs (brown "Cash" /
  indigo "Card" buttons; grey word "Card" in a row). Version 1.36.
- Tests: Core data test for the CSV "Paid" column and cash for ""; one screen test for the two buttons (by the ids above).

## 1.37 — App icon

White hand-drawn wallet with a round coin at the lower left on flat orange-brown (#D2693A); dark look: copper on dark brown; tinted look: white on black. Opaque, 1024 px, line 1.3 on the library's 24-point wallet. Nothing else changed.

## 1.38 — Category colours, Backup, This month

### Category colours (Statistics, maps)
- Statistics, "Last 30 days" chart: each day's bar is stacked in the category colours (the same colours as the round category icons in the
  lists), one segment per category of that day. Before (1.37) it was one light teal bar per day. Core: `Statistics.dailyByCategory`.
  A small grey note under the chart (`stats-chart-note`) says that the colours are the categories. "Today" stays marked above today's bar.
- Maps: on Today and Month each pin has the colour of its expense's category (before: all teal). The footer line (`todaymap-category-note`):
  "Pin colours show the category, as in the lists." This week and Last week are unchanged: pins coloured by weekday.

### Backup (Settings › Your expenses › Backup, id `settings-backup`)
- "Back up now" (`backup-now`) writes every expense with its photo as one file and opens the Files save list; the owner chooses where
  (iCloud Drive). It is a Files save, not automatic. `backup-message` shows the result.
- "Last backup" (`backup-last`): Never / Today / Yesterday / "N days ago". Orange when there is none or the age is 14 days or more
  (`Backup`: age >= 14 days = overdue).
- "Restore from a backup" (`backup-restore`) adds only the expenses that are not on the phone; nothing present is changed or removed.
- Core `Backup`: JSON, format 1, dates in milliseconds. Key of an expense = createdAt ms | title | amount | currency. Restore adds only
  expenses whose key is missing. Photos travel inside the file.

### This month card (main screen)
- Under the three small day cards: card "This month" (`month-card`) with the total so far (`month-card-total`) and the change
  (`month-card-change`): arrow up, orange, "N % more", or arrow down, green, "N % less", than the same days of last month, with last
  month's amount.
- Core `Statistics.monthCompare`: this month from the 1st to now against last month from the 1st to the same day number, clipped to the
  length of last month; the percent is rounded. Hidden when last month had nothing on those days.

### Texts
- What's new 1.38; How it works: a line about This month (week part) and two about Backup (Your data); "Signs in this app": orange/green
  arrow, orange "Last backup", pin colour, chart bar colour. No new pictures. Version 1.38.
- Identifiers: month-card, month-card-total, month-card-change, backup-now, backup-restore, backup-last, backup-message,
  settings-backup, stats-chart-note, todaymap-category-note.

## 1.39 — Backup in iCloud

Before (1.38): expenses lived on the iPhone only; Settings › Backup was a manual file save/restore. Now: expenses, their photos, place
photos and the settings are kept in the owner's private iCloud and show on his other devices signed in to the same iCloud. Called
"Backup" in the app (his words: "it IS a backup").

### Data (SwiftData + CloudKit)
- `ModelConfiguration` with `cloudKitDatabase: .private("iCloud.com.schabbauer.AMSManualExpenses")` for `Expense` and `PlacePhoto`.
  If the cloud store cannot be made, fall back to local-only (`.none`) on the same store: same data, iPhone only.
- UI tests and picture mode use a memory store with `cloudKitDatabase: .none` (no iCloud, as in 1.34).
- Existing expenses go to iCloud the first time the update is opened while signed in.
- Entitlements `App/Config/App.entitlements`: icloud-container-identifiers, icloud-services CloudKit, ubiquity-kvstore-identifier,
  `aps-environment` development (Apple's signing replaces it for TestFlight). Info.plist `UIBackgroundModes`: remote-notification.
- `CloudSync`: the container name and `signedIn` = `FileManager.default.ubiquityIdentityToken != nil`.

### Settings (NSUbiquitousKeyValueStore)
- `SettingsSync`: keys `settings.v1` (a dictionary of texts) and `settings.stamp`; the local stamp is `settingsStamp`.
- Synced keys: categories, defaultCategory, categoryIcons, consumerNames, weeklyBudget, placesNearestFirst.
- Sync runs on start, on an external change, and 1.5 s after any UserDefaults change.
- Core `SettingsMerge.decide`: iCloud empty -> push if local has any; cloud stamp newer -> pull unless equal; else push unless equal.
- Newest change wins as a whole (one stamp): two devices changed at the same moment, the later one wins.
- Not synced (per device): exchange-rate cache, dictation language, manual currency choice, "Last backup" time.

### Settings screen
- Top line "Backup in iCloud" (`backup-icloud`): green "On" when signed in, orange "Off" with a footer (sign in to iCloud in the iPhone's
  Settings app; until then expenses stay on this iPhone only). The file save/restore is now the section "An extra copy as a file" (unchanged).

### Texts
- What's new 1.39; How it works: "Your data" rewritten (iCloud, Off, per-device items, extra copy as a file); "Signs in this app": green
  "On" / orange "Off" next to "Backup in iCloud". No new pictures. Version 1.39.
- Identifier: backup-icloud.

## 1.40 — The monthly report in colour

Before (1.39): the report (preview and PDF) was plain text lines. Now: colour, always meaning the category (the colour of the
category's icon, from Looks via the user's icon choices).

### Core
- `MonthReport.shares`: each category's share of the kronor total (0...1). They add up to 1. All zeros when there is no kronor value.
- `MonthReport.percentText`: "75 %", "<1 %" when tiny, "0 %" when zero.

### Screen (Statistics › Monthly report)
- Under the month's total: `StackedBar` (App/Sources/ReportScreen.swift), one rounded bar split in the category colours (`report-stacked-bar`).
- Each category row (`report-category-N`): coloured icon, name, count and kronor, a thin coloured bar, share in percent.

### PDF (Share PDF)
- First page: band in the brand colour #D2693A (the app icon's colour), 84 pt high, with the title and the total in white; under it the
  month as one coloured bar.
- "By category": coloured dot, name, thin coloured bar, count, percent, kronor in bold.
- "Every expense": a small dot in the category colour; the "for" name as a small label in that person's colour (blue, yellow, green,
  grey, as in the lists). Later pages are plain white.
- Unchanged: totals, numbers, file name, the columns.

### Texts
- What's new 1.40; How it works (Statistics) names the colours; "Signs in this app": in the report a colour is a category, the small
  coloured label is who it was for. No new pictures. Version 1.40.
- Identifiers: report-stacked-bar, report-category-N.

## 1.41 — Tags, receipt reading, Excel sheet, Your year

Before (1.40): no tags, the amount from a receipt photo was typed by hand, the monthly report was a PDF only, no yearly page.

### Tags
- `Expense.tags`: stored text, for example "birthday,garden". Core `Tags`: `parse` (words split at commas and spaces, capitals and # removed, lower case),
  `stored`, `shown` ("#birthday"), `popular` (most used, up to 8, not those already typed). `Statistics.byTag`: count and kronor per tag; an expense with
  two tags counts in both.
- `Spend.place` and `Spend.tags` added. Search also looks in tags.
- Check sheet, under the category: purple tag symbol, field "Tags, like birthday or garden" (`entry-tags`), purple buttons "#word"
  (`entry-tag-suggestion-<tag>`).
- Statistics › "By tag": the 10 dearest tags, count and kronor; a tap lists the expenses (`stats-tag-N`).
- `BackupExpense.tags` is optional; backup format stays 1; an older file restores with no tags.
- iCloud: `CD_Expense` gets the field `CD_tags`. The schema must be deployed to Production before shipping.

### Receipt reading
- `ReceiptReader`: Vision `VNRecognizeTextRequest`, accurate, languages en/sv/de, lines joined per row. On the phone only.
- `ReceiptParser.parse(lines:now:calendar:)`: total from a line with total words ("att betala", "total", "summa"), else the biggest amount with 2 decimals;
  date patterns yyyy-mm-dd, dd.mm.yyyy, yy-mm-dd, never in the future; shop = first line that looks like a name; currency SEK/EUR/USD when seen.
- Check sheet, with a photo: button "Read the receipt" (text.viewfinder, `entry-receipt-read`). Fills Amount, date, currency; the shop name goes in
  Description only when it is empty or "Expense". Line under the photo (`entry-receipt-note`): "Read from the receipt: SEK 1,234.50 · Coop Konsum · 28 Nov.
  Please check the amount." or "Could not read a total. Try a brighter, straighter photo."

### Excel monthly sheet
- Statistics › Monthly report: second green button "Share Excel sheet" (tablecells, `report-share-excel`) beside "Share PDF" (now with a document symbol, same size).
- `MonthSheet.parts` builds the xlsx parts; `ZipArchive` writes a plain zip (files stored). File "AMS Manual Expenses 2026-11.xlsx".
- Sheet "Summary": month title, total kronor and expense count as formulas, categories with kronor and share, bar chart "By category" in orange-brown.
- Sheet "Expenses": date, description, category, for, paid, place, tags, amount, currency, time, kronor; header row fixed, filter on.

### Your year
- Statistics › Your year (`stats-year`); `YearReview.make/years`; `year-picker` when there are several years.
- Total in big numbers (`year-total`); expenses on days and kronor per day (`year-summary`); a bar per month, dearest in full colour (`year-months`).
- Highlights with coloured round symbols: dearest day, weekday with most expenses, place visited most (at least 2 visits), dearest single expense
  (`year-dearest-day`, `year-weekday`, `year-place`, `year-biggest`).
- "Where it went": `year-stacked-bar` and the top 6 categories with percent and kronor (`year-category-N`); "Your tags": top 5 (`year-tag-N`).
  Headings in the icon's orange-brown.

### Texts
- What's new 1.41; How it works (Check it, Statistics); "Signs in this app": purple tag, green "Share Excel sheet", coloured round symbols on Your year. Version 1.41.

## 1.42 — Scan receipt on the main screen

Before (1.41): a receipt could be read only after starting an expense with a few words and adding a photo on the check sheet ("Read the receipt" there).

### Main screen
- `ContentView.dictation` row: button "Scan receipt" (`doc.text.viewfinder`, filled accent colour, white text, `home-scan-receipt`), right, under the typing field, beside the
  microphone block. While reading: "Reading the receipt…" with a small spinner, left of the button (`home-scan-reading`).
- `startScan()`: in UI tests it uses a made-up picture; otherwise the camera when there is one, else a `PhotosPicker` (iPad, Simulator). A camera photo also goes to Apple Photos, as "Take photo".
- `scanReceipt(_:)` reads the photo on the phone (Vision, as in 1.41) and builds a `Draft`: title = shop or empty, amount, currency (SEK/EUR/USD if seen, else the usual one),
  date, `photo`, `photoThumb`, `receiptNote`. Category and place as for any new expense. The usual check sheet opens; nothing is saved until Save.
- `Draft.receiptNote` (new): the sentence shown under the photo when the sheet opens (`entry-receipt-note`).
- `ReceiptReader.note(for:currency:)`: the one shared sentence ("Read from the receipt: SEK 1,234.50 · Coop Konsum · 28 Nov. Please check the amount." or
  "Could not read a total. Try a brighter, straighter photo."). The check sheet's "Read the receipt" button uses it too and works as before.

### Texts
- What's new 1.42; How it works (Say it, Check it); "Signs in this app": the filled "Scan receipt" button starts an expense from a receipt photo. Version 1.42.
- Identifiers: home-scan-receipt, home-scan-reading, entry-receipt-note.

## 1.43 · Who it was for: three fixed names (his ask, 4 Dec 2026)
- Fixed: `WhoNames.fixed` = Martin (blue), AMS (yellow), Anna (green), by place (`Looks.consumer` unchanged). No list in the settings, no renaming, no "Others" button: `Consumers.all` = three names, `consumer-choice-0…2`, no `consumer-choice-3`. A new expense starts with Martin.
- Removed: `WhoScreen`, `settings-who`, the `consumerNames` key from iCloud settings sync, `seed`/`renames`/`isValid` rules.
- Cause of the drift: the expense stores the name as text; the list was a separate setting (synced separately). A rename, or a list that did not match the data, showed names never chosen.
- One-time move (`Consumers.migrateIfNeeded`, `WhoNames.migration`): the old list's place 1/2/3 → Martin/AMS/Anna, one look-up per expense; then the old key is removed so it cannot run twice. A value outside the old list ("Others", anything else) is not touched and shows a grey tag.
- Texts: What's new 1.43; How it works (Categories and for whom, Signs in this app). Version 1.43.
- Tests: Core `WhoNamesTests` (fixed names, the move, a swap); UI `testTheWhoNamesAreFixed`.

## 1.44 · Not assigned (his pick, 4 Dec 2026)
- Statistics: row `stats-unassigned` ("Not assigned", grey dot, count) above Totals, only when at least one expense has a name outside Martin/AMS/Anna (`WhoNames.unassigned`).
- Page `UnassignedScreen`: one section per old name (biggest first; "" shows "(no name)") with its count and three person buttons `unassigned-<group>-<0…2>`; section "All" = `unassigned-all-<0…2>`. A tap asks (confirmation dialog, `unassigned-confirm`; Cancel changes nothing); then only the expenses of that group (or all grey ones) get the new name. Expenses for the three names are never touched. Empty: `unassigned-empty`.
- Tests: Core `UnassignedTests`; UI `testNotAssignedMovesTheGreyOnes` (launch argument `-greySample`, UI tests only, adds two expenses named "Work").
- Texts: What's new 1.44; How it works Signs. Version 1.44.

## 1.45 · Scan icon only, receipt items, translation (his ask, 4 Dec 2026)
- `home-scan-receipt`: the symbol `doc.text.viewfinder` only, in the full-colour capsule; VoiceOver label "Scan receipt".
- New field `Expense.itemsText` (synced through iCloud; default ""; the iCloud schema must be re-published to Production before shipping, like `tags` in 1.41). One item per line: name, price, English, separated by tabs (`ReceiptItems.encode/decode`). Also `BackupExpense.items` (nil before 1.45) and the Undo copy.
- `ReceiptItems.parse(lines:)`: a line that ends in an amount with two decimals and starts with a name of at least two letters; lines with total, VAT, card, cash, change, date, shop-detail words are left out; a leading quantity ("2 x") is cut off. Every line is a guess.
- Check sheet: section "Items on the receipt" under Photo (`ReceiptItemsSection`), rows `entry-item-N` (name) with the price right and `entry-item-english-N` under it; swipe removes a line; shown only when there are items. Filled by Scan receipt and by Read the receipt (when it finds items; else left as it was).
- `entry-items-translate` ("Translate to English", iOS 18+): Apple's `TranslationSession` on the phone, source detected, target English; sets each line's English. Failure: `entry-items-message`.
- Tests: Core `ReceiptItemsTests`; UI `testReceiptItemsAreListedWithTranslate` (launch argument `-itemsSample`, UI tests only).
- Texts: What's new 1.45; How it works (Check it, Signs in this app). Version 1.45.

## 1.46 · Not assigned lists each expense, question inside the page (his ask, 5 Dec 2026)
- On his iPhone the 1.44 confirmation dialog did not appear (a tap on a name did nothing); the UI test on CI passed. The cause was not found, so the dialog is gone: the question is shown under the tapped row (`unassigned-question`, `unassigned-confirm` "Set to …", `unassigned-cancel`). Buttons use `.borderless` with a capsule hit shape.
- Each group section: "All N together" (`unassigned-<group>-<0…2>`), then every expense of the group (`ExpenseRow` with date) with its own three buttons `unassigned-e<group>-<row>-<0…2>`. Section "All" as before (`unassigned-all-<0…2>`).
- Tests: UI `testNotAssignedMovesTheGreyOnes` (now also sees the question in the page) and `testNotAssignedMovesOneExpense`.
- Texts: What's new 1.46; How it works (Categories and for whom). Version 1.46.
## 1.47 · Send to Steward
- Statistics › Monthly report: button `report-send-steward` ("Send to Steward", `paperplane`) sends the month shown. Settings › Your expenses: `settings-steward-folder` ("Steward handover folder", shows the folder name or "Not chosen"); folder chosen once with the system folder picker, kept as a bookmark in UserDefaults on this iPhone only. No folder: the picker opens first. Confirmation line `report-steward-sent`: "Sent 12 entries for November to Steward".
- File `AMS Manual Expenses YYYY-MM.json`, written atomically, overwritten on resend. No change to the SwiftData model.
- Schema v1 (pretty-printed, sorted keys; Core `StewardHandover`): `format` "ams-handover", `version` 1, `source` "manual-expenses", `month` "2026-11", `sentAt` ISO-8601 UTC, `device` "iPhone", `items`: `id`, `date` (yyyy-MM-dd), `title`, `amountMinor` (positive integer, öre/cents), `currency`, `sekMinor` (only when the currency is not SEK and a rate is known), `category`, `who`, `note` (empty: the app has no note field), `tags`, `hasPhoto`; since 1.57 `photos` (see 1.57 below).
- `id`: the app has no persistent UUID, so it is a stable hash (two FNV-1a 64) of `createdAt` in milliseconds plus the sentence as heard; both never change after logging, so it survives edits and resends.
- Only expenses whose date is in that month (Europe/Stockholm calendar); amount 0 skipped; expenses paid with the card skipped until 1.57 (they are in the Swedbank file; since 1.58 in `cardItems`, see 1.58 below); sorted by date then title. Photos: since 1.57.
- Test: Core `StewardHandoverTests`.

## 1.48 · Categories from Steward
- AMS Financial Steward writes `Steward categories.json` into the same folder as the handover file (bookmark `stewardFolderBookmark`). Schema v1, only read here: `{"format":"ams-categories","version":1,"writtenAt":...,"source":"steward","categories":[...]}`, names in display form, in Steward's order. Core `StewardCategories.parse` gives nil for another format, another version or an empty list; names are trimmed and empty or duplicate names (capitals and accents ignored) are dropped. `StewardList.read()` (App) reads it with file coordination and asks iCloud to download it; no folder, no file or a bad file = nil and nothing is shown anywhere. UI tests stand in for the file with the launch argument `-stewardCategoriesSample "Fika|Gifts"`.
- Settings › Categories: when the list differs from the app's (names, order, spelling), and the list was never taken over on this iPhone (UserDefaults `stewardCategoriesApplied`, not synced), a card (`steward-use`, indigo "Use Steward's categories") leads to the page. After the first time the same place shows the orange line `steward-changed` "Steward's list changed · Update" instead; the category chooser shows that line too (at its top). Nothing changes by itself.
- Page (`StewardCategoriesPage`; Cancel `steward-cancel`, Use `steward-apply`): the new list (`steward-new-N`), then "Your old categories": each name that expenses still use and Steward's list lacks, with its count and a menu (`steward-old-N`: "Keep as it is" or any Steward category). Core `StewardCategories.plan(current:steward:inUse:)` suggests the home: the same name ignoring capitals and accents (also when only the spelling differs), else Café or Coffee to Fika when Steward has Fika, else none (= Keep as it is).
- Use: expenses of each old name with a chosen home get that category; `categories` becomes Steward's list in Steward's order (syncs through SettingsSync); `defaultCategory` follows the mapping, else the Steward spelling of the same name, else the first Steward category. The remembered category by description is read from the expenses, so it follows. Category icon choices are left as they are (a new name gets the default look). No expense is deleted. Cancel changes nothing.
- Chooser: "New category…" stays; once Steward's list has been taken over and the file is there, a grey line says "Not in Steward yet — it will ask you when the cash page is read." (Steward's side of that promise is not in this app.)
- Tests: Core `StewardCategoriesTests` (parse, plan); UI `testStewardCategoriesReplaceTheList`. Texts: What's new 1.48; How it works (Categories and for whom, Signs in this app). Version 1.48. No change to the SwiftData model.

## 1.49 · Lines of a Steward category
- `Steward categories.json` (Steward 0.51) may also hold `"lines": {"Fika": ["Cafés","Bakery"]}`, keyed by the category name as in `categories`. Core `StewardCategories.parseLines` reads it (names trimmed, empty and duplicate lines dropped, a category with no lines left out); `lines(of:in:)` finds a category's lines ignoring capitals and accents; `keptLine` keeps a line only when the new category has it. An older file without `lines` gives none: no line pick. UI tests stand in for the file with `-stewardLinesSample "Café=Cafés,Bakery;Gifts=Birthday"`.
- Check sheet: under the category pill, when the chosen category has lines, a second pill (`entry-line`, value `entry-line-value`, "No line" when empty) opens `LineChooser` (None `line-choice-none`, lines `line-choice-N`; same look as the category list). Changing the category clears the line when the new category does not have it. Lists show it after the category (`ExpenseRow`); statistics stay by category.
- Model: new optional-by-default field `Expense.line` (String, default ""), synced through iCloud (CloudKit production schema needs `CD_line`), in the backup file (`BackupExpense.line`, nil in old backups), kept by Undo and Same again.
- "Send to Steward": each item gets `"line"` next to `category` when it has one; omitted otherwise. Schema stays version 1.
- Tests: Core `Release149Tests`; UI `testStewardLinePick`. Texts: What's new 1.49; How it works (Categories and for whom). Version 1.49.

## 1.50 · Lines shown in Settings › Categories
- His report (6 Dec 2026): he could not see the lines under the categories (Settings › Categories and the check sheet).
- Settings › Categories: under each name, the category's Steward lines in grey, joined by " · " (`StewardCategories.lines(of:in:)`, so capitals and accents are ignored); part of the row `categories-row-N`. No lines: nothing under the name.
- When `Steward categories.json` is there (`StewardList.read()` not nil) but `parseLines` gives none, a top section shows the orange note `categories-no-lines`: "Steward's file has no lines yet, so no line can be picked under a category. Steward writes its lines from version 0.51 on."
- `StewardList.readLines()` now asks iCloud to download the file (`startDownloadingUbiquitousItem`), as `read()` does; the check sheet only calls `readLines()`, so before a file only in iCloud gave no lines there.
- Lines are keyed by Steward's category names: a category of his own list (for example Café) gets lines only if Steward has a category of that name.
- Tests: UI `testStewardLinesInCategories`, `testStewardFileWithoutLinesSaysSo`. Version 1.50. No change to the SwiftData model.

## 1.51 · Short name under the icon: "AMS Expenses" (his ask, 6 Dec 2026)
- `CFBundleDisplayName` and `CFBundleName` (project.yml + App/Config/Info.plist): "AMS Expenses" (before: "AMS Manual Expenses", cut to "AMS Manual…" on the Home Screen). 12 letters: fits in full.
- Texts that name the app as iPhone Settings and Shortcuts show it: mic/speech status "Allow it in Settings › AMS Expenses."; the Shortcuts description "Opens AMS Expenses and starts listening straight away."; the Guide's Action button path "Shortcut › AMS Expenses › Dictate expense". Siri phrases use `\(.applicationName)` and follow by themselves.
- Unchanged on purpose: the main screen's title "AMS Manual Expenses", the file names (CSV, PDF, Excel, backup, the Send to Steward file "AMS Manual Expenses YYYY-MM.json", which Steward reads), the App Store Connect / TestFlight name, bundle id, iCloud container.
- Version 1.51; carries 1.50 (never shipped alone). No change to the data model.

## 1.52 · Course line in How it works (8 Dec 2026)
- How it works (`GuidePage`, GuideViews.swift) starts with one row, "Course: learn it with a practice screen" (id `guide-course`), a `Link` that opens https://claude.ai/artifact/8U8HWHvUNAma25738Utyma in the browser, in the app's accent colour. No new mark, so "Signs in this app" is unchanged. What's new has a 1.52 entry. No change to the data model.

## 1.53 · Go button like Scan, language in Settings, no title (his asks, 17 Dec 2026)

- `home-type-go`: a capsule like `home-scan-receipt` — "Go" in `.subheadline` semibold, white, 14 pt side padding, 30 pt high,
  accent fill; while the field is empty (`typedEmpty`) the fill is accent at 45 % and the button is disabled. `.fixedSize()` so the
  typing field gives way, not the button.
- The globe menu (`home-language`) is gone from the main screen's toolbar. Settings has a new section with a Picker
  "Dictation language" (`settings-language`): English en-US, Svenska sv-SE, Deutsch de-DE; same `@AppStorage("dictationLanguage")`,
  so the chosen language is kept. Footer: "The language you speak to the microphone on the main screen."
- The main screen's title ("AMS Manual Expenses", principal toolbar Text since 1.36) is removed: `navigationTitle("")`, no
  principal item. Toolbar keeps map, Statistics, Settings on the right. Display name and file names unchanged.
- Bottom bar (his ask): `ToolbarItemGroup(placement: .bottomBar)` with a Spacer each side — Map (`home-map`), Statistics
  (`home-statistics`), Settings (`home-settings`); each `BottomButton`: SF Symbol 20 pt in a 24 pt frame over its word in
  `.caption2`, min width 64. The top navigation bar is hidden on the main screen (`.toolbar(.hidden, for: .navigationBar)`);
  pushed screens keep theirs.
- Today frame (his ask): every row of the Today section draws `FramedRow` as its background — grouped-background fill and a
  1 pt `strokeBorder` in accent at 55 %, radius 26 (matches the iOS 26 section corners); top edge on the first row (card, or the
  empty line), bottom edge on the last row; open edges are pushed 2 pt outside so the frame runs unbroken. Swipes unchanged.
- Go when empty: `Color("AccentColor")` at 45 % (not `Color.accentColor`, which turns grey when disabled), `.buttonStyle(.plain)`.
- Top line on ONE line (his ask, with his screenshot): time 20 pt bold rounded · date (`.caption`, fixed) over town
  (`.caption`, the part of `placeName` before the first comma, truncates) · Spacer · wallet (`home-cash`) · currency button
  (`.footnote` bold, 8 pt padding, 26 pt high). Before: 32 pt time + currency on line 1, date · place on line 2.
- Count cash (his ask): `home-cash` = `WalletBadge` (SF `wallet.bifold` 13 pt + the sum in `.footnote` bold, white on brown —
  brown = cash, as the Cash button; 26 pt high, radius 7); no sum before the first count. Tap → camera (photo library where
  there is no camera; the fixed test picture in UI tests) → `CashCountSheet` ("Count cash", Cancel / Save): photo thumb,
  "Counting the money…", then the sum (`cash-total`), one Stepper per value (`cash-piece-N`, 0…99), "Add a note or coin"
  menu (`cash-add`, 500 … 0.1), footer "Tap − or + where the count is wrong. The photo is read on this iPhone and not kept."
- Reading (`CashReader`): iOS 27 FoundationModels, `SystemLanguageModel.default` with `.vision`; prompt + `Attachment(cgImage,
  orientation:)`, guided output `SeenCash { currency, pieces[{value, count}] }`. The sum is NEVER the model's: Core
  `CashCount.tidy` (drops ≤0 / non-finite / zero counts, joins equal values to the cent, biggest first) and `CashCount.total`
  (in cents). Currency: the model's 3-letter code, else the app's current currency. Errors shown in orange in the sheet:
  not on this iPhone (no Apple Intelligence / older iOS), nothing found, failed — each says to add by hand. UI tests:
  fixed answer 2×20, 1×5, 3×1 = 48.
- Kept: `@AppStorage` `cashTotal` (−1 = never) and `cashCurrency` — this iPhone only, not synced, not an expense, in no total.
  Wallet text `CashCount.short` ("85", "12.50") + sign (EUR €, SEK/NOK/DKK kr, USD $, GBP £, else the code). Picture mode
  shows an invented "640 kr".
- Tests: Core `CashCountTests` (tidy, total, short); UI `testTheWalletCountsCash` (tap wallet → 48 → Save → wallet says 48).
- Guide "Say it": mark 7 (bottom buttons), mark 8 (wallet) + a plain line on the sheet; Signs: brown wallet, pale Go, teal frame;, line 5 mentions the frame; two plain lines added (tap an expense to change it; language in Settings); pictures retaken.
- Signs in this app: no change (the globe was not listed). Tests: no new rule, no new screen — none added.

## 1.54 · Wallet shows what is left, its bottom line, press and hold (his asks, 17 Dec 2026)

- Wallet text = `CashCount.left(counted:currency:since:spends:)`: the last count minus every expense with payment cash
  (`Payment(stored:) == .cash`), the SAME currency as the count, dated AFTER `cashCountedAt` (@AppStorage, seconds since 1970,
  set on Save; a 1.53 count without a time gets "now" when the main screen first shows, so older cash expenses do not empty it). Currency compared trimmed and in capitals; only expenses dated after the count are mapped. "Count again" from the hold menu opens the camera 0.5 s later (the menu must be gone first). Amounts summed in cents;
  0 < amount ≤ 100 000 only. `left` ≥ 0; `share` = left ÷ counted (0…1).
- Bottom line (his idea "the bottom of the wallet could be this line"): inside `WalletBadge`, 5 pt from each side, 2 pt high,
  4 pt above the bottom: a white 30 % track the full width and a white 90 % capsule `share` of it. No extra room. Hidden to VoiceOver.
- Press and hold (`.contextMenu`): "Counted today at 11:20: 640 kr" (weekday + date when not today), "Cash spent since: 45 kr",
  "Left: 595 kr" or "Spent more than counted — count again"; button "Count again" (camera). VoiceOver label
  "Cash left: 595 kr. Tap to count again, press and hold for details".
- Count sheet footer adds "Later cash expenses come off the wallet; press and hold it for the details."
- Tests: Core `testWhatIsLeftIsTheCountMinusLaterCashInTheSameCurrency`; UI `testTheWalletCountsCash` extended (48, then
  "Coffee 8" → "left: 40"). Guide: Say it + Signs (wallet, line). Picture mode shows 640 kr at 70 %.

## 1.55 · Cash out, orange wallet when overspent (his yes, 17 Dec 2026)

- Hold menu (`.contextMenu` on `home-cash`) gets "Cash out…" (`home-cash-out`, only after a first count), opened 0.5 s after the
  menu closes. `CashOutSheet` (half height): "Amount" decimal field (`cashout-amount`, `Budget.parse`, comma or dot) + the count's
  currency; footer "Added to what is in the wallet now. Use it after a cash machine. To start from a real count, use Count again.";
  Cancel / Add (`cashout-add`, disabled at 0 or above 100 000).
- Add: `cashTotal = CashCount.afterCashOut(left:amount:)` = max(0, left) + amount (to the cent; bad amounts change nothing) and
  `cashCountedAt = now` — the wallet starts again from there, so an overspent wallet becomes exact.
- After Add: `cashFromCashOut = true` (@AppStorage; a photo count sets it false) → the hold menu says "Cash out today at 12:10: 100 kr"
  instead of "Counted …". An empty count currency falls back to the app's currency. A typed amount that is 0 or too big shows an
  orange hint "Type an amount above 0, for example 500 or 12,50." (`cashout-hint`). Keyboard focus is asked 0.45 s after opening.
- Overspent (`CashCount.overspent`: cash spent since the count > counted): `WalletBadge(overspent:)` fills deep orange
  (`WalletBadge.deepOrange` 0.78/0.36/0.0, dark enough for white letters; not red: no alarm),
  shows "Count" instead of the sum, no bottom line; VoiceOver "More cash spent than counted. Tap to count again". Tap = count.
- Tests: Core `testCashOutAddsToWhatIsLeftAndOverspendingIsSeen`; UI `testTheWalletCountsCash` goes on: "Lunch 50" → orange
  ("More cash spent…"), hold → Cash out 100 → "left: 100". Signs: orange wallet. Guide Say it: a Cash out line. Pictures unchanged
  (picture mode shows the brown wallet).

## 1.56 · Receipts and keepsakes, several photos each (his ask, 21 Dec 2026)

- Why: he wants to take several photos per expense and keep receipt photos apart from photos
  kept as memorabilia.
- Data (Core `PhotoSet`, `Shot`, `ShotKind`): the FIRST receipt stays in `Expense.photo` /
  `photoThumb` (so expenses from before 1.56 need no change and show their photo as a receipt).
  Every other photo (more receipts, all keepsakes) is one JSON blob in `Expense.morePhotos`
  (`.externalStorage`, synced as an iCloud asset); `Expense.keepsakeThumb` holds the first
  keepsake's small copy. `Expense.photoSet` reads and writes all four fields; `rowThumb` =
  `photoThumb ?? keepsakeThumb` (the list row's picture). Two new iCloud fields: CD_morePhotos,
  CD_keepsakeThumb — deployed to Production before shipping.
- Check sheet: `ShotsSection` (PhotoViews.swift) replaces the one-photo `PhotoSection` (which the
  place page still uses). Two rows, `ShotRow`: "Receipts" (accent orange, SF `receipt`) and
  "Keepsakes" (pink, SF `heart`), each with its count (`entry-receipts-count` /
  `entry-keepsakes-count`, only when >0), "Take" (filled, camera, only where there is one;
  `…-camera`) and "Choose" (light, photo library, up to 10, in the order picked; `…-choose`;
  UI tests add a made-up picture). Photos 64 pt squares side by side with a 1.5 pt frame in the
  row's colour, scrolling sideways (`entry-receipts-photo-N`, `entry-keepsakes-photo-N`).
  Tap = `PhotoViewer`; press and hold = "Move to Keepsakes"/"Move to Receipts" (to the end of the
  other row) and "Remove photo" (no question; Cancel on the sheet undoes it). Footer, when any photo:
  "Tap a photo to see it big. Press and hold it to move it to the other row or remove it."
- "Read the receipt" shows when there is at least one receipt photo and reads all receipt photos in
  order, their lines joined. "Scan receipt" puts its photo in as the first receipt.
- Camera photos also go to Apple Photos (as since 1.15).
- Backup file: `morePhotos` and `keepsakeThumb` added (nil in older files; format number unchanged).
  Undo after delete keeps them. Send to Steward: `hasPhoto` is true for any photo.
- Tests: Core `PhotoSetTests`; UI `testReceiptsAndKeepsakesAreKeptApart` (replaces
  `testAPhotoIsKeptWithTheExpense`).

## 1.56 · The wallet grows up (his 7 picks + his own ask, 21 Dec 2026)

- Data: new synced `@Model CashEvent` (kind "count"/"add", amount, currency, date, source). One wallet per
  currency. Core `CashLedger` (`CashMove`, `WalletState`): a wallet walks through time from its last count
  (or from 0 before its first event when never counted): an add fills it, a cash expense in that currency
  empties it, never below 0 (overspent = it hit 0 since the last count or add; an add clears that — the 1.55
  rule). `filled` = what it held after the last count or add (the line's full length). Card expenses, other
  currencies and expenses dated before the start do not count. Old 1.53–1.55 `@AppStorage` count
  (`cashTotal`, `cashCurrency`, `cashCountedAt`) becomes one count event on first start, then `cashTotal = -1`.
  New iCloud record type CD_CashEvent — deployed to Production before shipping.
- Top line: the wallet of `CashLedger.shown` (the country's currency when it has a wallet, else the one used
  last). Brown; yellow with black letters (`WalletText.lowYellow`) when below his level; deep orange "Count"
  when overspent. Tap → Wallet page (`home-cash` → `WalletPage`). Press and hold: the detail lines
  (counted, added since, spent since, left), "Count", "Add cash…" (`home-cash-out`), "Pay cash".
- Wallet page (sheet, Done `wallet-done`): SEK / EUR segmented picker when more than one wallet
  (`wallet-currency`); big "124 kr left" (`wallet-left`) with a brown line; overspent or low text;
  "Counted … / Added since … / Cash spent since …". Three buttons: Pay cash (full brown, `wallet-pay`),
  Add cash (`wallet-add`), Count (`wallet-count`). "Warn below" amount per wallet (`wallet-low-level`;
  stored as text "EUR=20;SEK=200" in `cashLowLevels`, synced with the other settings). History "Counts and
  cash added", newest 50, swipe Remove (`wallet-event-N`). Empty: "No cash yet" (`wallet-empty`).
- Add cash (`AddCashSheet`, replaces 1.55 `CashOutSheet`): Amount (`cashout-amount`), currency picker when
  there is a choice, From: Cash machine / Hotel stash / Change back / Other (`cashout-source`); Cancel / Add.
- Pay cash: a new expense on the check sheet, payment Cash, the wallet's currency, empty amount.
- Missing cash: when a count is saved, `CashLedger.check` gives what the wallet expected. A difference of 1
  or more → alert "52 kr not logged" with "Log 52 kr as an expense" (opens the check sheet: "Cash not logged",
  Cash, dated one minute before the count so it does not come off twice) / "Leave it"; counted more →
  "40 kr more than expected", OK. The count is saved either way.
- Statistics › Cash (`stats-cash`, `CashStatsScreen`): wallets now; cash spent this week and last week
  (`cash-week-0`); cash spent per month for six months in kronor with "Cash machine 2× · Hotel stash 1×"
  under it (`cash-month-N`).
- Picture mode: `-show wallet` and `-show check` (sample: a count of 640 kr, 500 kr from a cash machine,
  50 € from a hotel stash; today's first expense with two invented receipts and two keepsakes). Guide pictures
  `wallet` and `check`, day and night.
- Tests: Core `CashLedgerTests`; UI `testTheWalletCountsCash` extended (page, Add cash, missing cash, Pay cash).

### 1.56 · After the second review
- Photos are written to the expense only when they changed (`PhotoSet.samePhotos`), so a small edit never
  overwrites photos added on another device. An extra-photos field that cannot be read is kept untouched
  (`PhotoSet.unreadable`). At most 12 photos per expense (`PhotoSet.limit`; message under the row).
  Library photos load away from the screen's work; "Adding photos…" shows and Save waits (`addingPhotos`);
  photos that cannot be loaded are named in an orange line.
- Known and accepted: the first receipt and the other photos are two iCloud fields. If two devices change
  the photos of the same expense at the same moment, one change can win over the other.
- Backup file format 2: it also holds the wallet (`cashEvents`; restore adds the missing ones by kind, time,
  amount, currency). A 1.55 app says "from a newer version — update first" instead of dropping photos.
- Missing cash: the logged expense is dated one second before the count; no message after a count when the
  wallet was overspent (it expected nothing). The check sheet opens 0.6 s after the message closes.
- The wallet looks only at expenses after the earliest wallet start (`CashLedger.earliestStart`).
- Wallet page: removing a count or Add cash asks first. Low shows as a yellow capsule (same yellow as the wallet).
  Statistics › Cash says how many cash expenses have no exchange rate yet.
- The old 1.53–1.55 count is forgotten only after the new event is saved. Send to Steward reads only the small
  pictures (`hasPhoto` = any photo).

## 1.57 · Photos go to Steward, and the link amsexpenses://

- "Send to Steward" also sends each entry's photos. Format stays "ams-handover", version 1; older Steward
  versions ignore the new field. An item with photos has `"photos": [{"file": "<name>", "kind": "receipt" |
  "keepsake"}, …]`, receipts first, then keepsakes, each in their own order. No photos: no `photos` key.
  `hasPhoto` is unchanged. Card-paid expenses are not in the file (until 1.58), nor are their photos.
- `<name>` = `<item id>-<first 16 lowercase hex letters of SHA-256 of the photo's bytes>.jpg`: the same photo
  has the same name on every send. The same picture twice in one entry is one file, listed once.
- The full photos (not the small copies) go into `AMS Manual Expenses YYYY-MM photos` inside the chosen folder.
- Order: photos first, the JSON last. A file already there with the same size is not written again. A photo
  that cannot be written is left out of `photos`. After a good JSON write, files in that month's photos folder
  with our own name pattern that the JSON does not name are removed; nothing else is ever removed.
- All writes and removals use NSFileCoordinator, off the main thread; photos are taken one expense at a time.
  One send at a time (`StewardSender.shared`); the button says "Sending…" and takes no tap meanwhile.
- A photos field that cannot be read (`PhotoSet.unreadable`): what can be read is sent. The line says for how
  many entries not every photo went.
- Line (`report-steward-sent`): "Sent 12 entries, 5 receipts and 2 photos for November to Steward" (parts that
  are 0 are left out; "photos" = keepsakes), plus, if needed, ". Not every photo could be sent for 1 entry.
  Send again to try once more." JSON not written: "Could not send. Choose the folder again in Settings."
- URL scheme `amsexpenses` (CFBundleURLTypes): `amsexpenses://` opens the app. No other link behaviour.
- Tests: Core `StewardPhotosTests`.

## 1.58 · Card payments go to Steward too
- `StewardHandover.build` also takes expenses paid with the card. They stand in a list of their own, `cardItems` (key only when there is one), with the same fields as `items` plus `payment` "card" and, when known, `shop` (the visited place). `format` and `version` unchanged: an AMS Financial Steward before 1.16 reads only `items` and never takes a card payment for cash.
- Their photos go into the same "… photos" folder, with `file` and `kind` as since 1.57. The clean-up of that folder counts them in.
- `items` and `cardItems` never share an entry: one that changes from cash to card moves to the other list with the same `id`.
- Line after sending: "Sent 12 entries (4 paid by card), 5 receipts and 2 photos for November to Steward"; without card payments as before. A month with only card payments can be sent.
- Steward 1.16 makes a purchase note of each (`note:me:<id>`), which waits for its bank row and never counts itself.
- No change to the stored data. Test: Core `StewardHandoverTests` (`testAMonthOfOnlyCardEntries`).

## 1.59 · Notes
- His ask (23 Dec 2026). `Expense.notes` (String, default ""), synced through iCloud: `CD_notes` (String) on `CD_Expense`, deployed to Production 23 Dec 2026 before the release.
- Check sheet: the row `entry-notes` (grey `note.text`, placeholder "Notes", one to six lines) stands between the category line and the tags. Return = new line, never saves; Save and Cancel as for every other field. Spaces round it are cut; at most 2 000 characters are kept (`Draft.storedNotes`).
- Search looks in it. The backup file has `notes` (nil before 1.59). Undo of a removed expense brings it back. "Same again" leaves it out. Not in the CSV, the PDF or the Excel sheet.
- "Send to Steward": the item's `note` (there since 1.47, always "" until now) carries it, line breaks and all, in `items` and `cardItems`. Steward 1.20 shows it as "Our note".
- Tests: Core `testNotesGoAlong`; screen `testNotesAreKept`.

## 1.60 · New look of the check sheet, tight lists, lines that fit Steward
- His asks (25 Dec 2026). This section wins over the older layouts in §5, 1.31, 1.36 and 1.53.
- Order: Heard; the head card; category (`entry-category`), Steward line (`entry-line`), notes, tags, place (`entry-place`), map; photos; receipt items; Same again / Delete.
- **Head card** (`headCard`, one list row): Description (headline); the sum (`entry-amount`, large title, rounded, bold; shrinks to half when long), the currency right after it (`entry-currency`, a menu: small word and two small arrows, no background), `PaymentButtons` at the right (under it at the accessibility text sizes); a tap on the empty space beside the sum opens the sum; then date and time (`entry-time`) with `ConsumerButtons` at the right (under it when the text is too large for one line).
- Colour (`headColour`): the category's colour, as a gradient 34 % to 12 %; steel blue `Looks.place` for no category and for a red one (red = alarm only). The category and line labels and the currency use it too, darker by day for pale colours (`Looks.ink`); the place is always `Looks.place`. Nothing on the sheet's labels uses the teal accent.
- **Icon buttons** (`IconChoice`, 42 × 34, icon 26): coins / bank card; man / couple / woman = place 1 / 2 / 3 of the names. Hand-drawn on the 24-point grid (`CoinsGlyph`, `BankCardGlyph`, `ManGlyph`, `CoupleGlyph`, `WomanGlyph`). Identifiers and the value "Chosen" as before; VoiceOver says "Cash", "Card" and the names.
- `RowIcon`: white symbol in a 30-point full-colour circle at the left of line, notes (grey), tags (purple), place.
- **Spacing**: `tightRows()` on everything in a list (4 above and below, 14 at the sides; rows with their own insets have the same sides) and `tightList()` on every List and Form (lowest row 34, 8 between sections, 4 at the top), both in Looks.swift.
- **Copied lines**: quick buttons, Same again (row, sheet, Home Screen) set the line with `StewardCategories.fittedLine`: kept when Steward's file has it (its spelling), else the category's only line, else none. No file or no lines in it: the old line stays. The file is read beside the screen after the sheet opens (`Draft.fitsLine`), so a slow iCloud never holds it up. Saved before it has been read: the copied line is kept as it was; after a change of category it is left empty. Saved expenses are never changed.
- Picture mode: `-show edit` opens the check sheet at its top.
- Tests: Core `Release160Tests`; the screen tests for cash/card, for whom, line, place, tags.

## 1.61 · The only line comes by itself, no clock on the top line
- His asks (25 Dec 2026). This section wins over the header in §1, §15, 1.32 and 1.53.
- **Line after a category is chosen** (`StewardCategories.chosenLine`): the same line when the new category has it, else the category's only line when it has just one, else none; no file: none. Choosing the category the expense already has only fills an empty line; it never takes a line away.
- **New expenses** (typed, spoken, receipt, cash): when Steward's list has been read, the category's only line is filled in. A saved expense that is only opened is never changed.
- Save before the list has arrived (slow iCloud): a new expense is saved without the filled-in line.
- **Top line** of the main screen: town (`home-place`, subheadline), wallet, currency button. No time and no date (`home-date` is gone).
- Tests: Core `Release161Tests`; screen tests `testTheOnlyLineComesByItself`, `testTheTopLineHasTheTownAndNoDate`.

## 1.62 · The keyboard stays away after Save
- His pick (25 Dec 2026), after a look on the simulator: saving a TYPED expense brought the keyboard back within a second (the typing field kept its cursor under the check page and iOS gave the keyboard back when the page closed); it covered Map, Statistics and Settings (`home-map`, `home-statistics`, `home-settings`).
- **Rule.** `handle(_:)` (Go, or the keyboard's Done): the typing field lets go of the keyboard BEFORE the check page opens — `typingFocused = false` plus `resignFirstResponder` sent through `UIApplication`, so the page has nothing to give back — and remembers in `keyboardBackOnCancel` whether the keyboard was up.
- **Save** (`save(_:)`): `keyboardBackOnCancel = false`; the keyboard stays away. A tap on the field brings it back.
- **Cancel** (the sheet's `onDismiss`): when `keyboardBackOnCancel` is still true the field takes the keyboard again, as before 1.62.
- A Home Screen action or the Shortcuts action that closes an open check page (`draft = nil`) clears `keyboardBackOnCancel` first; `sameAgain` and a finished receipt scan clear it too (their page can replace an open typed one).
- Spoken, scanned, cash and Same again expenses never had the keyboard up; nothing changes for them. Setting `typingFocused = false` in `save` alone does NOT work (tried: iOS still gives the keyboard back).
- Tests: screen test `testTheKeyboardStaysAwayAfterSavingATypedExpense` (no keyboard 3 s after Save, Statistics can be tapped, a tap on the field brings it back, Cancel brings it back); `testACategoryChosenAtEntryIsCountedByCategory` is green again (red on GitHub since 1.53).

## 1.63 · The main colour is green, not teal
- His pick (25 Dec 2026) from one picture of the main screen in blue, green and berry, by day and by night: **2 Green**. Reason: his no-teal rule; the main colour was teal (day `#0F766E`, night `#14B8A6`).
- **The colour**: asset `AccentColor`, sRGB. Day 0.165 / 0.490 / 0.227 (`#2A7D3A`), night 0.239 / 0.710 / 0.369 (`#3DB55E`). Still named in `project.yml` as the global accent colour.
- **One name in code**: `Looks.main` = `Color("AccentColor")`. Every place that used `Color.accentColor`, `.accentColor` or `Color("AccentColor")` uses `Looks.main` (9 files). The window's content has `.tint(Looks.main)` (`ExpensesApp`), so words and marks that take the app's tint (quick buttons, the currency button's words, toolbar buttons, links) take the same green. Reason: on an iOS 27.0 simulator `Color.accentColor` showed the system blue although the asset was in the app; the named colour does not depend on that.
- **What is green** (was teal): microphone (`home-dictate`, red while recording as before), Go (`home-type-go`, 45 % when empty), Scan receipt (`home-scan-receipt`), Saved (`home-saved`), the Undo bar, quick buttons' words, currency button (15 % fill), Today's frame (55 %), week bars (35 %) and today's bold letter, the This week card, the five-highest tint (14 %) and its swatch, "Today" in the Last 30 days chart, Today's route on the map, `FixDot`, the place map's dots, Take photo (full) and Choose photo (15 %), the ticks in the category, line and place choosers, "Set to …" in Not assigned, the course line in How it works.
- **Bottom bar**: Map, Statistics and Settings (`home-map`, `home-statistics`, `home-settings`) take the tint, so they are green too.
- **Monthly report**: Share PDF (`report-share`) has its own colour `Looks.pdf` (`#D2693A`, the PDF band's and the app icon's orange-brown). It had no colour of its own and would have turned leaf green beside the system-green Share Excel sheet. Send to Steward stays indigo, Share Excel sheet green.
- **Scan receipt while reading** (`scanning`): the fill is 45 % (was: grey by itself, because the system's accent colour greys in a disabled button; a named colour does not).
- **Unchanged**: Yesterday orange, Last week indigo, wallet brown, who-tags blue / yellow / green, category colours (a category can still be given teal, cyan or mint in Settings › Categories; Travel starts as teal), weekday pin colours, steel blue `Looks.place` on the check sheet, receipts orange, keepsakes pink.
- **Signs**: green now means the main action in full and the second choice in light. The third who-tag is the system's green, a lighter and brighter green; by night the two are close. A tag is a small pill with a name, never a button.
- How it works and "Signs in this app" are not changed in this release (his pause till 31 Dec 2026): their words say teal and their pictures show teal until the January round.
- Tests: no new rule. `testTheVersionHasItsWhatsNew`; the home screen tests run unchanged (identifiers are the same).

## 1.64 · No blue-green among the category colours
- His yes (25 Dec 2026) to "take teal out of the category colours": Travel gets another colour and teal can no longer be picked. The system's cyan and mint are blue-greens next to teal, so they went in the same release (his no-teal rule covers a green-blue close to teal). This section wins over the "Unchanged" line of 1.63 for category colours.
- **Choices** (`CategoryLooks.choices`, still 17, same order, same symbols): `airplane` teal → `lime`; `tram.fill` cyan → `slate`; `gift.fill` mint → `berry`. The other 14 are unchanged.
- **Colours** (`Looks.color`, the app's own, sRGB): lime day 0.435 / 0.639 / 0.071 (`#6FA312`), night 0.525 / 0.714 / 0.137 (`#86B623`); slate day 0.357 / 0.463 / 0.565 (`#5B7690`), night 0.455 / 0.573 / 0.686 (`#7492AF`); berry day 0.710 / 0.208 / 0.498 (`#B5357F`), night 0.859 / 0.373 / 0.659 (`#DB5FA8`). The names teal, cyan and mint are no longer known to `Looks.color` (they would be grey).
- **Words on a light tint** (`Looks.ink`): lime is darkened to 70 % by day, like green; slate and berry are used as they are.
- **Saved choices**: a choice is kept as name → symbol (`categoryIcons`), never as a colour, so nothing is converted. A category with the airplane, the tram or the gift shows the new colour at once in the lists, the map pins, Statistics, the year page, the monthly report and its PDF.
- **Travel** on a new install and wherever he has not chosen an icon: airplane in lime.
- The made-up picture for screen tests (`Photos.testImage`) is indigo (was teal).
- How it works is not changed (pause till 31 Dec 2026): its pictures show the old colours until the January round.
- Tests: Core `LooksTests.testNoChoiceIsABlueGreen` (no choice is teal, cyan or mint; Travel starts as airplane in lime; 17 choices); `testHisChoiceWinsAndUnknownsFallBack` updated; screen test `testTheVersionHasItsWhatsNew`.
