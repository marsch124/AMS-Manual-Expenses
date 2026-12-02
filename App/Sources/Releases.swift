/// What's new, newest first — shown in Settings › What's new.
/// Every release adds its entry here, with the same version as MARKETING_VERSION in
/// project.yml; a UI test (testTheVersionHasItsWhatsNew) holds the two together.
struct Release {
    let version: String
    let date: String
    let lines: [String]
}

enum Releases {
    static let all: [Release] = [
        Release(version: "1.41", date: "2 December 2026", lines: [
            "Tags, new: before (1.40) an expense had a category, a person and a place, but no word of your own. Now the check sheet has a row under the category with a small purple tag symbol and a field “Tags, like birthday or garden”. Write words with commas or spaces; capitals and # are cleaned away, and the words are kept in lower case.",
            "Under the field, the words you used most show as small purple buttons, for example “#birthday”. Tap one to add it. There are up to 8, and never one that is already typed.",
            "Search finds tags too. Statistics has a new part “By tag”: each tag with the number of expenses and the kronor in all (the 10 dearest tags). Tap a tag to see its expenses. An expense with two tags counts in both.",
            "Tags are kept in the backup file and in iCloud. An older backup file still restores; its expenses just have no tags.",
            "Read the receipt, new: before (1.40) you typed the amount from the receipt yourself. Now, when an expense has a photo, the check sheet shows a button “Read the receipt”. The iPhone reads the text of the photo itself; nothing leaves the phone.",
            "It puts the total in Amount, the date in the date, the currency (SEK, EUR or USD, when it sees one) and the shop name in Description, but only when the description is empty or “Expense”.",
            "A line under the photo says what it found, for example “Read from the receipt: SEK 1,234.50 · Coop Konsum · 28 Nov. Please check the amount.” If it finds no total it says “Could not read a total. Try a brighter, straighter photo.” It is a guess: always check the amount.",
            "Excel sheet for the month, new: before (1.40) the monthly report could be shared only as a PDF. Now Statistics › Monthly report has a second green button, “Share Excel sheet”, next to “Share PDF”. Both buttons have the same size; “Share PDF” now has a document symbol.",
            "The file is called “AMS Manual Expenses 2026-11.xlsx” and has two sheets. “Summary”: the month, the total in kronor and the number of expenses (both are formulas), the categories with kronor and share, and a bar chart “By category” in orange-brown. “Expenses”: every expense with date, description, category, for, paid, place, tags, amount, currency, time and kronor; the top row stays fixed and has a filter. It opens in Excel, Numbers and Google Sheets.",
            "Your year, new: Statistics › Your year is a page for one year (a picker when there are several years). It shows the total in big numbers; how many expenses on how many days, and the kronor on such a day; a bar for each of the 12 months (the dearest month in full colour).",
            "Highlights, each with its own coloured round symbol: the dearest day, the weekday with most expenses, the place you went to most (at least 2 visits) and the dearest single expense.",
            "“Where it went”: one coloured bar and the top 6 categories with percent and kronor, in the category colours as everywhere. “Your tags”: the top 5. The headings are in the orange-brown of the app icon.",
            "Signs in this app, new: a purple tag symbol or #word is a tag you wrote; the green “Share Excel sheet” button is the month as a spreadsheet; each coloured round symbol on Your year is one highlight, not a status.",
            "Guide: How it works (Check it, Statistics) tells about tags, reading the receipt, the Excel sheet and Your year.",
        ]),
        Release(version: "1.40", date: "2 December 2026", lines: [
            "The monthly report in colour, as you asked: before (1.39) the report was plain text lines, in the preview and in the PDF. Now it has colours. A colour in the report is always a category, the same colour as its round icon in the lists.",
            "On the screen (Statistics › Monthly report): under the total of the month there is one rounded bar split in the colours of the categories. Each category row has its coloured icon, its name, the number of expenses and the kronor, a thin coloured bar and its share in percent, for example “42 %”. A very small share shows “<1 %”.",
            "In the PDF (Share PDF): before it was black text on white. Now the first page has an orange-brown band, the colour of the app icon, with the title and the total in white. Under it the month is one coloured bar. In “By category” each row has a coloured dot, the name, a thin coloured bar, the number of expenses, the percent and the kronor (the kronor in bold).",
            "In “Every expense” each row has a small dot in its category colour, and the name of who it was for is a small coloured label in that person’s colour (blue, yellow, green or grey, as in the lists). The pages after the first are plain white.",
            "Nothing else changes: the totals, the numbers, the file name and the columns are as before.",
            "Signs in this app, new: in the report, a colour is always a category (the same colour as its icon); the small coloured label is who it was for.",
            "Guide: How it works (Statistics) now tells about the colours in the monthly report.",
        ]),
        Release(version: "1.39", date: "2 December 2026", lines: [
            "Backup in iCloud, new: before (1.38) your expenses lived on this iPhone only, and saving them was a button you tapped yourself. Now your expenses, their photos, the place photos and your settings are kept in your own private iCloud, and they show on your other iPhones and iPads that are signed in to the same iCloud. There is nothing to do. This is a backup: if the iPhone is lost, your expenses are not.",
            "Your settings travel too: the category list and the default category, the category icons, the names under “Who it was for”, the weekly budget and the order of the places (nearest first or not).",
            "First start after this update: expenses you already have are sent to iCloud the first time you open the app while signed in to iCloud. It can take a little while for them to show on the other devices.",
            "Settings › Backup, changed: before (1.38) this part began with “Back up now”. Now its top line is “Backup in iCloud”: a green “On” when this iPhone is signed in to iCloud, an orange “Off” when it is not. Under “Off” a note says: sign in to iCloud in the iPhone’s Settings app; until then your expenses stay on this iPhone only.",
            "The file buttons are still there, unchanged, in a part now called “An extra copy as a file”: “Back up now”, “Last backup” and “Restore from a backup” work as in 1.38.",
            "If iCloud cannot be used, the app keeps working on this iPhone only, with the same expenses. Nothing is lost and nothing is hidden.",
            "If you change a setting on two devices at the same moment, the later change wins, as a whole: all settings come from the device that changed last.",
            "Not shared between devices, because each device has its own: the saved exchange rates, the language for dictation, the currency you chose by hand, and the “Last backup” time.",
            "Signs in this app, new: a green “On” next to “Backup in iCloud” means this iPhone is signed in to iCloud and your expenses are kept there; an orange “Off” means it is not, and the expenses stay on this iPhone only.",
            "Guide: How it works has new lines about the Backup in iCloud in “Your data”.",
        ]),
        Release(version: "1.38", date: "2 December 2026", lines: [
            "Category colours in the 30-day chart, new: before (1.37) the chart in Statistics showed one light teal bar per day. Now each bar is split in the colours of the categories, the same colours as the round icons in the lists. A small note under the chart says so. “Today” is still marked above today’s bar.",
            "Pin colours on the map, new: before (1.37) all pins on the map of Today and Month were teal. Now each pin has the colour of its expense’s category. A line under the map says: “Pin colours show the category, as in the lists.” The maps of This week and Last week stay as they were: pins coloured by weekday.",
            "Backup, new: before (1.37) there was no way to save all your expenses in one go. Now Settings › Your expenses › Backup has two buttons. “Back up now” saves every expense, with its photo, as one file. A list opens and you choose where to keep it; choose iCloud Drive to have it safe. It is not automatic: you tap the button.",
            "“Last backup” says Never, Today, Yesterday or, for example, 5 days ago. It is orange when there is no backup yet or the last one is 14 days old or more.",
            "“Restore from a backup” adds only the expenses that are not on the phone. Nothing that is already there is changed or removed.",
            "This month card, new: before (1.37) the main screen showed three small day cards. Now under them is a card “This month” with the total so far. Next to it an arrow and “N % more” (orange, arrow up) or “N % less” (green, arrow down) than the same days of last month, with last month’s amount. The card is hidden when last month had nothing on those days.",
            "Signs in this app, new: an orange arrow means you spend more than last month, a green arrow less; an orange “Last backup” means 14 days or more, or none; the colour of a pin is the category on Today and Month and the weekday on the week maps; the colour of a bar in the 30-day chart is the category.",
            "Guide: How it works has a short line about the This month card and about Backup.",
        ]),
        Release(version: "1.37", date: "2 December 2026", lines: [
            "The app icon, new: before (1.36) it was a white microphone on a teal background, which spoke about dictating. Now it is a white wallet on a warm orange-brown background, with a small round coin at the lower left. It fills more of the square than the microphone did, and its lines are thinner.",
            "At night (dark mode) the icon is a copper-coloured wallet and coin on a dark brown background. In the tinted look of iPhone it is a white wallet and coin on black.",
            "Nothing else changes: the screens, the totals and your expenses are as in 1.36.",
        ]),
        Release(version: "1.36", date: "30 November 2026", lines: [
            "The app’s name, changed: before (1.35) the app was called “Expenses” on the Home Screen and at the top of the main screen. Now it is “AMS Manual Expenses” in both places. The iPhone may cut the long name on the Home Screen, for example “AMS Manual Expe…”; that is how iPhone shows long names.",
            "The same name in the texts: before (1.35) the texts said “Expenses”. Now Settings says “Settings › AMS Manual Expenses” where the microphone or speech is turned off. The Shortcuts app says “Opens AMS Manual Expenses…”. How it works says the same for the Action button and Siri.",
            "The files carry the name too: before (1.35) the CSV was “Expenses.csv” and the monthly report “Expenses 2026-11.pdf”, with the heading “Expenses — November 2026”. Now they are “AMS Manual Expenses.csv”, “AMS Manual Expenses 2026-11.pdf” and “AMS Manual Expenses — November 2026”.",
            "How it was paid, new: before (1.35) the app did not know. Now the check sheet has two small buttons, “Cash” and “Card”, on the same line as the place, to the right of it (your ask). One tap chooses; you stay on the sheet. The chosen one is full colour: “Cash” brown, “Card” indigo. The other one is light.",
            "A new expense starts with Cash. All expenses from before 1.36 count as Cash.",
            "In the lists, an expense paid by card shows a small word “Card” in the grey line under its description. Cash shows nothing, because cash is the usual.",
            "“Same again” and the favourites keep how the expense they copy was paid. Undo after delete keeps it too.",
            "The CSV export has a new column “Paid” (Cash or Card), after “Consumer”. Nothing else changes: totals, statistics, search and the monthly report are as before.",
            "Signs in this app, new: the brown “Cash” and the indigo “Card” buttons on the check sheet show how it was paid (the full-colour one is chosen); the small grey word “Card” in a row means that expense was paid by card.",
        ]),
        Release(version: "1.35", date: "29 November 2026", lines: [
            "A note first: version 1.34 never reached TestFlight, because GitHub had no Mac free. So 1.35 is the first build that brings picture mode (from 1.34) to your phone, together with everything below.",
            "A photo for a place, new: before (1.34) a place had only a name. Now, in Settings › Places, tap a place and the page has a new part, Photo, with “Take photo”, “Choose photo” and “Remove photo”, as for an expense. Save keeps the photo; Cancel drops it. Now the photo shows as a small round picture beside the place’s name in the place list of the check sheet, and beside the place button on the check sheet. If you rename a place, it keeps its photo. If you delete a place, its photo is deleted too.",
            "The place gives its position, changed: before (1.34) a new expense kept the GPS position of the phone, even when you chose a place that you had used somewhere else. Now, when the expense has a place that already has a position (the position of its latest expense that has one), the expense always takes the position of the place, not where the phone is. Under the small map, the grey line then says “Position of” and the place’s name.",
            "Entered later, changed: before (1.34) an expense logged later, for example “Coffee 45 yesterday”, got the position of the phone and a place filled in by itself, although you were somewhere else. Now an expense is “entered later” when its time is more than 30 minutes before the moment you log it, also when you change the time back by hand. Such an expense with no place, or with a new place that has no position yet, keeps no position, because the phone is somewhere else. The app also no longer fills in a place by itself for it.",
            "On the check sheet, an expense entered later without a position shows a grey line: “Entered later: no position kept — the phone is somewhere else now. Choose a place to use its position.” When you then choose a place that has a position, the expense takes it. An expense logged now, with no place, works as before: it keeps the position of the phone.",
            "Home Screen actions, new: before (1.34) the app icon showed no actions. Now, when you press and hold the app icon, you see four: “Dictate expense” (opens the app and starts listening), “Type expense” (opens the app with the typing field ready), “On the map” (opens the map of today), and “Same again” with the description of your latest expense under it (opens its check sheet at now, like Same again in the app). “Same again” is there only when you have an expense.",
            "How it works is now a picture guide, as you asked on 27 November: before (1.34) it was a long list of lines. Now each part has one picture of the real screen, day and night, with made-up values, and a few lines of one sentence each. Busy pictures have numbered circles that match the lines. Tap a picture and it opens bigger, with its lines; pinch or double-tap to go closer. There are pictures for Say it, the cards under Today, the map and Statistics; the other parts are short lines. The part about the Home Screen actions and the Action button is new, and Place visited tells about the photo and the position rules. Every detail is in the written specification instead.",
            "Signs in this app: a new sign, a small round picture beside a place’s name means that place’s photo, and a grey line “Entered later: no position kept” means the expense has no position. The other signs are the same, in shorter words.",
        ]),
        Release(version: "1.34", date: "26 November 2026", lines: [
            "Picture mode, new: the app can now start with made-up expenses and open one chosen screen at once, so pictures of the app can be made without any tapping and without your own data. Before (1.33) this was not possible. Now it is there, and you never see it in normal use: it starts only when the app is started with a special launch word.",
            "How it starts: with “-pictures” the app shows about 24 made-up expenses in kronor: 6 for today and the others over the last 14 days. A few have made-up places in Stockholm, so the map has pins. The names for “who was it for” are Sam, Alex and Robin. With “-show” and one of map, statistics, yesterday, this-week or last-week, that screen or that card is open at the start. Without “-pictures”, “-show” does nothing.",
            "Your data is safe: in picture mode the app keeps the made-up expenses only in the memory of the app, never on the iPhone. It does not use iCloud, does not change any setting, does not write any file, does not ask for your location and does not use the internet. When the app is closed, the made-up expenses are gone. Your real expenses are not shown and not touched. A normal start works exactly as before.",
            "Two wrong texts fixed: in Settings, under the weekly budget, the grey note said that the “This week” line on the main screen shows how much is left. That line has been a card since 1.25. Now the note says: when you open “This week” on the main screen, it then says how much is left. And the written specification now describes version 1.34 (it was behind).",
            "Guide: How it works has a new short part, “Pictures of the app”. “Signs in this app” stays right: no mark or colour changed.",
        ]),
        Release(version: "1.33", date: "26 November 2026", lines: [
            "The “who was it for” buttons now come from your own expenses and not from the app’s code. Before (1.32), the four buttons were fixed in the app. Now the app keeps your own list of three names, plus “Others”, on the phone. Nothing else changes: the buttons, their order and their colours look as before.",
            "First start after this update: the app fills the list once from the people already found in your expenses — the names in the order they first appear by date, at most three. If your expenses have fewer than three, the empty places get “Me”, “Work” or “Partner”. A new install with no expenses starts with “Me”, “Work”, “Partner” and “Others”. “Others” is always the last button.",
            "Colours go by place in the list, as before: first name blue, second yellow, third green, “Others” grey. A name that is not in the list is grey.",
            "New in Settings › Your expenses: “Who it was for”. There you can rename the three names. Cancel leaves everything as it was; Save is the full-colour button. When you rename a name, it is renamed in all your expenses too, so the totals, the search, the CSV and the monthly report stay together. A name cannot be empty, cannot be used twice and cannot be “Others”.",
            "A new expense starts with the first name in the list (as before). “Same again”, the favourites row and the coloured tags on the rows keep working as before.",
            "Guide: How it works (For whom, and “Signs in this app”) now says that the names are your own and where to rename them.",
        ]),
        Release(version: "1.32", date: "22 November 2026", lines: [
            "Date and place in full: on the main screen, the grey line under the time now shows the whole date and the whole place, for example “Sun, 22 Nov · Benalmádena, Spain”. Before (1.31), the line was cut off, for example “Sun, 22… · Benalm…”, although there was free space.",
            "Why: the currency button (“EUR · auto”) now stands beside the big time only, not beside both lines. So the line under it can use the whole width of the card. The button works as before.",
            "Only a very long place name is still shortened at its end, with “…”. The date is never shortened.",
        ]),
        Release(version: "1.31", date: "22 November 2026", lines: [
            "Who it was for, with one tap: on the check sheet (New expense and Edit expense), under the category, there are now four buttons on one line: three names of people or purposes, and Others. Tap one and it is chosen at once; you stay on the sheet. Before (1.30), there was one label, for example the first name, and to change it you had to tap it, choose in a list and come back.",
            "Which one is chosen: the chosen button is full colour (the first name blue, the second yellow, the third green, Others grey). The other three are light, in their own colour. Only one is chosen at a time.",
            "Unchanged: a new expense still starts with the first name chosen. “Same again” and the favourites row keep the person of the expense. The coloured tags on the rows in the lists are as before.",
            "Guide: How it works (For whom) and “Signs in this app” now describe the four buttons.",
        ]),
        Release(version: "1.30", date: "21 November 2026", lines: [
            "Route length under the map: on the “On the map” screen, in the small grey lines under the map (where “N of M have a position” is), there is now a new line that says how long the drawn route is: “Route: about 850 m” or “Route: about 2.4 km”. Before (1.29) there was no length anywhere. The number is rounded like the place distances: whole 10 metres below 1 km (850 m), one decimal from 1 km to 10 km (2.4 km), whole kilometres from 10 km up (12 km). A very short route says “Route: under 50 m”.",
            "Several days add up: in “This week” and “Last week”, when the map shows the routes of several days, the line adds them up and says “Routes: about 5.3 km in all”. When you choose one day with the day buttons, only that day’s route is counted (“Route: about 1.2 km”). Tap the day again and the whole week is back.",
            "How it is measured: the number is the length of the dotted line as it is drawn: along the streets where it follows them, along the gentle bow everywhere else. So it is the way as drawn, not a measured walk; the app keeps no GPS track. While the street ways are still being looked up, the number can change a little when they arrive.",
            "When the line is shown: only when a route is drawn, that is two or more pins with a position. With one pin or none there is no line. Month has no route, so it has no length line either.",
            "Direction arrows: on every dotted route there is now a small hand-drawn arrowhead (a chevron with round ends) halfway along each stretch from one pin to the next. It points the way you went, from the older pin to the newer one. It has the colour of its route (teal in Today, the day’s colour in This week and Last week) with a thin white edge, so you see it on any map. Before (1.29) only the numbers told the order. Now you see it on the line itself.",
            "The map no longer turns or tilts: so that the arrows always point the right way, rotating the map with two fingers and tilting it are switched off. Before (1.29) you could turn the map. You can still move it with one finger and zoom with two fingers or a double tap.",
            "Unchanged: the dots, the streets and bows, the pins, their numbers and colours, the day buttons and the lists.",
            "Guide: How it works (the map) now tells about the route length line, the arrows and that the map does not turn, and “Signs in this app” has a new sign: a small arrowhead on the dotted line means the way you went, from the older pin to the newer.",
        ]),
        Release(version: "1.29", date: "21 November 2026", lines: [
            "Dotted routes: on the “On the map” screen the route lines are now a row of small round dots, like a path drawn by hand. Before (1.28) a route was a thin solid line, 3 points wide, straight from pin to pin like a ruler. Now the dots are 4 points wide, in the same colours: teal in Today, the day’s colour for each day in This week and Last week. Month still has no line.",
            "Along the streets when the pins are close: between two pins that are not more than 2 km apart (in a straight line), the dots now follow the streets, the way on foot that Apple Maps finds between the two places. Before, the line cut straight across houses and water. The street way is used only when Apple Maps finds one and it is not more than three times as long as the straight line, so you never get a strange long detour. Pins closer than 30 metres to each other get no street way.",
            "A gentle bow everywhere else: when the pins are farther than 2 km apart, when Apple Maps finds no way, when there is no internet, or when the pins are very close, the dots go in a soft hand-drawn bow from pin to pin instead of a ruler-straight line. One bow after the other bends to the other side, with a small natural wobble, so a route looks like a hand-drawn path.",
            "Internet: the street ways need the internet. They are looked up when the map opens and remembered while the screen stays open. Until they arrive, or without internet, you see the bows; then the street ways replace them. The order is still oldest first, pin 1 to 2 to 3, and a route still needs two or more pins with a position that day. Pins, numbers, colours and day buttons are unchanged.",
            "Your data: to ask for a way, the app sends only the two pin positions to Apple Maps. Nothing else leaves the iPhone.",
            "Guide: How it works (the map) and “Signs in this app” now say that the line between pins is dotted, in the day’s colour (teal in Today), and that it follows the streets when the pins are close and is a gentle bow otherwise.",
        ]),
        Release(version: "1.28", date: "21 November 2026", lines: [
            "A route on Today too: on the “On the map” screen, in “Today”, a thin teal line now joins today’s pins in the order you paid (oldest first, pin 1 to 2 to 3), so you see the way you went today. It is drawn when two or more of today’s expenses have a position; with one pin or none there is no line. Before (1.27) Today showed only the pins, without a line. The line is as thin as the week routes.",
            "“This week” and “Last week” are unchanged (a thin line per day in the day’s colour, two or more pins); “Month” still has no line, because a month has too many days for one line.",
            "Guide: How it works (the map) and “Signs in this app” now say that Today has a teal route and the week maps have one line per day in the day’s colour; Month has none.",
        ]),
        Release(version: "1.27", date: "20 November 2026", lines: [
            "Day buttons under the map: in “This week” and “Last week” on the “On the map” screen, the colour line under the map is now a row of small day buttons. Before (1.26) it was a line of coloured dots with the short day name (“● Mon ● Tue …”) that you could only look at. Now each day that has a pin is a small button with the short day name (“Mon”, “Fri”) in its day colour on a light background of that colour; the dots are gone, the colour of the button is the sign.",
            "Tap a day to see only that day: the map shows only that day’s pins and zooms to them, the list below shows only that day’s expenses, the button turns full colour with white writing, the line “N of M have a position” counts only that day, and the list header shows the day and its total (“This week · Fri”). Tap the same day again, or switch between Today, This week, Last week and Month, and the whole week is back. Before, the colours were only a picture and nothing happened when you tapped.",
            "The numbers stay the week’s numbers: when only Friday shows, a pin that was number 5 in the week is still 5, so the numbers never change under you.",
            "A hint under the map: a small grey line says what the buttons do: “Tap a day to show only that day.” and, when a day is chosen, “Only Fri · tap it again for the whole week.” Before, nothing said that the colours could be tapped.",
            "Route lines: new, for each day with two or more pins a thin line in that day’s colour joins its pins in the order you paid (oldest first), so you see the way you went that day. A day with one pin has no line. Before, the pins stood alone. In Today and Month there are no lines.",
            "Today and Month are unchanged: pins and numbers stay teal, numbered oldest first, with no day buttons and no lines.",
            "Guide: How it works (the map) now tells about the day buttons and the route lines, and “Signs in this app” describes the buttons (a full-colour button = that day shown alone) and the thin coloured line between pins.",
        ]),
        Release(version: "1.26", date: "20 November 2026", lines: [
            "Map pins by day: in “This week” and “Last week” on the “On the map” screen, every numbered pin now has the colour of its weekday: Monday blue, Tuesday green, Wednesday orange, Thursday purple, Friday pink, Saturday red, Sunday brown. Before (1.25) all pins were teal, so you could not see which day a pin belonged to. Now you see at a glance where you were on which day.",
            "Matching numbers in the list: the round number at the left of each row below the map has the same day colour as its pin, so a row and its pin match. Before, all the numbers were teal. A row without a position still has the grey “–”. The numbers still count oldest first across the whole week.",
            "A colour line under the map: new, directly under the map, a small line explains the colours: a small coloured dot and the short day name (“● Mon ● Tue …”), Monday first, and only for the days that have a pin. Before, there was no such line. In Today and Month it is not shown.",
            "Today and Month are unchanged: pins and numbers stay teal, numbered oldest first, and there is no colour line.",
            "Guide: How it works (the map) now tells about the day colours and the colour line, and “Signs in this app” says that the numbered circle takes the colour of its day in This week and Last week.",
        ]),
        Release(version: "1.25", date: "20 November 2026", lines: [
            "Three small cards under Today: before, “Yesterday ›”, “This week · 901 kr · 13 expenses ›” and “Last week · … ›” were three quiet grey lines, one under the other. Now they are three small cards on one line. Each card has its name in its own colour (Yesterday amber, This week teal, Last week indigo), the total in large, bold whole kronor (“901 kr”) and, underneath, for Yesterday how many expenses (“3 expenses”), for This week and Last week seven tiny bars, Monday to Sunday.",
            "Tap a card: it turns full colour with white writing and its expenses open right below it. Tap it again and it closes. Only one is open at a time: tap another card and it switches. All three are closed when the app opens. Before, each line folded open on its own and several could be open together. A card with no expenses shows “0 kr” and does nothing when you tap it; before, an empty line was simply not there.",
            "Below an opened This week or Last week there is now a small line with how many expenses (“13 expenses”). With more than five expenses it also shows the light teal square and “= the 5 highest”; the five highest rows are still tinted light teal, as in 1.23. The big card that used to open first (large total and bars, 1.22) is gone, because the small card now carries the total and the bars.",
            "Yesterday: before, the opened Yesterday started with a summary card (1.15). Now the total and the number of expenses are on the small card itself, and below it you see only yesterday’s expenses.",
            "The weekly budget: before, “· SEK 766 left” (or “· SEK 120 over” in orange) stood at the end of the grey This week line. Now the weekly budget’s left/over shows on the opened This week, in the line with the number of expenses.",
            "Rows behave as before: tap to change, swipe to delete or “Same again”, whole amounts, weekday and time on the week rows.",
            "The map shows more than today: the map button at the top still opens on Today, but a switch at the top now chooses Today, This week, Last week or Month (this calendar month). The pins, their numbers (oldest first), the line “N of M have a position” and the list below all follow your choice, and the list header shows the name of the choice and its total. In This week and Last week each row shows the weekday and time (“Fri 10:24”); in Month the date and time (“20 Nov · 10:24”). The title is now “On the map”; before it was “Today on the map” and it showed only today.",
            "Guide: How it works is updated (the three cards, the budget, the map), and “Signs in this app” has a new sign for the card colours: amber is Yesterday, teal is This week, indigo is Last week, and a full-colour card is the open one. The sign about the small arrow › after those lines is gone, because the arrow is gone.",
        ]),
        Release(version: "1.24", date: "20 November 2026", lines: [
            "Today is marked the same way everywhere: in Statistics › “Last 30 days”, today’s bar is no longer full teal. It is now light teal, like the other days, and a small bold teal word “Today” stands above it, so you still see at once which bar is today. The bars of the other days are a little lighter than before as well. Before (1.9 to 1.23), today’s bar was full teal and the other days a bit darker, with no word. Now the whole app agrees: a light bar, and a teal mark for today (the bold day letter under the small week bars, the word “Today” in the 30-day chart).",
            "The screen explains the coloured rows: when an opened “This week” or “Last week” card has more than five expenses, a small line under “13 expenses” shows a little light teal square and the words “= the 5 highest”. So you no longer have to guess why some rows have a teal background. With five or fewer expenses the line is not shown, because no row is coloured then. Before (1.23), the coloured rows had no explanation on the screen itself, only in How it works.",
            "Guide: How it works is updated for both changes (Statistics, “This week” and “Last week”), and in “Signs in this app” the today sign now covers the 30-day chart too, and the light teal row sign mentions the new little square.",
        ]),
        Release(version: "1.23", date: "20 November 2026", lines: [
            "The five highest expenses are highlighted: in the opened “This week” and the opened “Last week” lists, the five most expensive expenses of that week now have a light teal background on their row, like a highlighter, so you see at once where the money went. What counts is the amount in kronor (an expense in euros is counted at the bank’s rate of its own day). It only happens when the week has more than five expenses; with five or fewer nothing is coloured, because all of them would be. If two cost the same, the one higher in the list wins. Before (1.17 to 1.22), all rows in these two lists looked the same. Today’s and Yesterday’s lists are unchanged.",
            "Today’s bar is no longer strong: in the seven small bars (on the Today card and in the opened “This week” and “Last week” cards), today’s bar is now the same light teal as the days that have passed. Only the little day letter under the bars is still bold teal, so you still see which day is today. Before, today’s bar was full teal and its letter bold teal. Days still to come are still a small grey stub, and the bar heights are as they were.",
            "Guide: How it works is updated for both changes (the bars and the “This week” and “Last week” lists), and in “Signs in this app” the week-bars sign is changed and a new sign is added: a light teal row behind an expense means it is one of that week’s five highest.",
        ]),
        Release(version: "1.22", date: "20 November 2026", lines: [
            "A total card inside “This week”: tap the small grey “This week · SEK 901 · 13 expenses ›” line. The first thing under it is now a card like Today’s: this week’s total big in whole kronor (“901 kr”), under it how many (“13 expenses”), and on the right seven small bars, Monday to Sunday. Today’s bar is full teal, earlier days are light teal, days still to come are a small grey stub. Each bar’s height is that day’s share of the week’s highest day. Then the expenses, as before. Before (1.17 to 1.21), opening it showed only the list, with no total card and no bars. The weekly budget note stays on the grey line, not in the card.",
            "A total card inside “Last week”: tap “Last week · … ›” and the first thing under it is a card with last week’s total big in whole kronor, how many expenses, and seven bars, Monday to Sunday of last week. All days are light teal, because today is not in last week; a day with nothing is a small grey stub. Before, only the list showed. Today’s card and Yesterday’s card are unchanged.",
        ]),
        Release(version: "1.21", date: "20 November 2026", lines: [
            "Which day on the week rows: a row in the opened “This week” and “Last week” lists now starts with the short weekday and then the time, for example “Wed 10:24 · Café”. Before, it showed only “10:24 · Café”, so you could not tell which day it was. Today’s and Yesterday’s rows are unchanged: they show only the time, because the day is clear there.",
            "Whole “+ €8” on the week lines: the small grey “This week · …” and “Last week · …” lines already showed the kronor total in whole kronor (“SEK 901”). When an expense has no exchange rate yet (for example no internet), the line adds it separately, for example “+ €7.50”. That part is now whole too: “+ €8” (half rounds up). Before, it showed the cents. Statistics and everywhere else keep the cents for this part.",
        ]),
        Release(version: "1.20", date: "20 November 2026", lines: [
            "“This week” now folds open: the small grey line “This week · SEK 901 · 13 expenses” (with “· SEK 766 left” or “· SEK 120 over” when you have a weekly budget) has a small arrow ›, like “Yesterday” and “Last week”. Tap it and all of this week’s expenses, Monday to now, show under it, newest first — today’s and yesterday’s too. Tap again to fold them away. It starts folded every time you open the app. Tap an expense to change it, swipe it to the left to delete it (the Undo bar comes), swipe it to the right for “Same again”. Before (1.18 and 1.19), the line was only something to read, not a button.",
            "Whole amounts in the “This week” and “Last week” lists: a row there now shows its amount rounded to whole units, for example “€10” instead of “€10,00”, “€6” instead of “€6,45”, “€53” instead of “€53,15”; half rounds up (“€7,50” becomes “€8”). Only the display in these two folded lists changes. The saved amount, Today’s rows, Yesterday’s rows, the totals and the check sheet keep their cents. The grey “≈ 111 kr” under an amount stays as it was. Before, these rows showed the cents too.",
            "Photo buttons with words: in the new or changed expense, the Photo row now has two small buttons with a picture and a word: “Take photo” (camera, full teal) and “Choose photo” (picture, light teal). Before (1.14 to 1.19), they were two small round icons with no words.",
            "How it works has a new section, “Signs in this app”: every mark and colour that means something — the small arrow ›, the blue, yellow, green and grey tags for who it was for, the orange “over”, the teal dot on the place map, the round category icons, the small photo square, the grey “≈ … kr” line, the week bars, the “EUR · auto” button, the Undo bar and more — each with its meaning in a few plain words. Before, there was no such list.",
        ]),
        Release(version: "1.19", date: "18 November 2026", lines: [
            "Order under Today: the small grey “This week” line now sits under “Yesterday ›” and above “Last week”. Before, it was above Yesterday. When Yesterday is open, its expenses now show directly under it; before, they showed below the Last week line.",
            "Same again on older rows: swipe a row under “Yesterday ›” or “Last week” to the right and tap “Same again”. The same expense is logged again now, today. Before, only Today’s rows had this.",
            "Weekly budget: in Settings, “Weekly budget”, type an amount in kronor. The small grey “This week” line then ends with “· SEK 766 left”, or with “· SEK 120 over” in orange when this week is above the budget. Leave it empty or 0 for no budget; then the line is as before.",
            "Search all expenses: in Statistics, tap “Search expenses”. Type one or more words and you see every expense where the description, category, place, town, who it was for, or the sentence you said contains all the words. Capitals and accents do not matter. Above the list: how many and their total, for example “3 expenses · SEK 245”. The newest is first; tap one to change it. Before, there was no search for expenses.",
            "Place totals: in Settings › Places, each place now shows its total in kronor next to the number of expenses, for example “SEK 1 450 · 12”. Before, it showed only the number.",
            "Photo zoom: in the big photo, pinch with two fingers to zoom in (up to 5 times) and drag to move around. Double-tap zooms to 2.5 times, and again to go back. Before, the photo could not be zoomed.",
            "Monthly report: in Statistics, tap “Monthly report”. Choose “This month” or “Last month” and see the total, the number of expenses and the total for each category. Tap the “Share PDF” button to save or send a PDF (A4) with the total, the categories and every expense of the month: date, time, description, category, who for, place and amount. If nothing was logged, it says “Nothing was logged in this month.”",
            "Favourites row: on the main screen, under the microphone and the typing line, there are up to three small buttons with the descriptions you log most, for example “Coffee”, “Lunch”, “Bus”. One tap opens the check sheet with that expense filled in for now: its latest amount, currency, category, who it was for and place — the same as “Same again”. Check it and tap Save. A description appears only after you logged it at least 3 times. Before, there was no such row.",
            "Undo after delete: when you delete an expense on the main screen (Today, Yesterday or Last week), a small bar appears at the bottom for 6 seconds, for example “Deleted Coffee”, with an “Undo” button. Undo brings the expense back exactly as it was, with its photo. Before, a delete could not be taken back.",
        ]),
        Release(version: "1.18", date: "18 November 2026", lines: [
            "Main screen: a new small grey line just above “Yesterday ›”, for example “This week · SEK 1 234 · 12 expenses” — this week’s total in kronor and how many, Monday to today. It is only a line to read. It is hidden when nothing was logged this week. The Today card with its small week bars stays as it is.",
        ]),
        Release(version: "1.17", date: "18 November 2026", lines: [
            "Last week now folds open like Yesterday: tap the small grey “Last week · …” line and last week’s expenses show under it, newest first. Tap it again to fold them away. It starts folded every time you open the app. Tap an expense to change it; swipe it to the left to delete it.",
            "The Place page has a small map at the bottom, under the list. Each place with a GPS position shows as a small dot with its name, where you used it last; the teal dot is where this expense was logged. Tap a name on the map to choose that place. The map follows the search: only the places still in the list are on it.",
        ]),
        Release(version: "1.16", date: "18 November 2026", lines: [
            "Place page: a new button at the top right, “Nearest first”. Tap it and all places show in one list, the nearest at the top; places without a distance come last. The button then says “Usual order” and brings back Nearby and Other places. The app remembers your choice. The search works in both orders.",
            "Main screen: under the small grey “Yesterday ›” there is now a second small grey line, for example “Last week · SEK 1 234 · 12 expenses” — last week’s total in kronor and how many, Monday to Sunday. It is only there when something was logged last week.",
        ]),
        Release(version: "1.15", date: "18 November 2026", lines: [
            "Yesterday has a summary now, like Today: open the small grey “Yesterday ›” and the first thing you see is yesterday’s total in kronor in large numbers, with how many expenses under it. The “Yesterday ›” line itself stays small and quiet.",
            "The Place page has a search field at the top, “Search places”. Type a few letters and only the places with those letters stay in the list; capitals and accents do not matter. Clear it to see all again.",
            "Every place on the Place page shows how far away it is, in grey on the right: for example “80 m”, “3.4 km” or “25 km”. It is measured from where this expense was logged to the nearest spot where you used that place before. A place without a GPS position shows no distance.",
            "A photo you take with the camera in the app is now also saved in Apple Photos. The first time, the iPhone asks if the app may add photos. A photo you choose from your library is not saved a second time. If you say no, the photo still stays with the expense.",
        ]),
        Release(version: "1.14", date: "4 November 2026", lines: [
            "Yesterday is now almost invisible: a small grey “Yesterday ›” under Today, with no count, no sum and no card behind it. Tap it to fold yesterday’s expenses open, tap again to fold them away.",
            "The photo buttons on the check sheet are small round icons, no words: the camera (filled) takes a photo, the picture (light) chooses one from your photo library. Both icons are hand-drawn, in the style of your other apps.",
        ]),
        Release(version: "1.13", date: "4 November 2026", lines: [
            "A photo with each expense: on the check sheet, tap “Take photo” for the camera or “Choose photo” for your photo library — for example the receipt, or what you bought.",
            "The photo shows small on the expense’s row in the list. Open the expense and tap the photo to see it big; Done closes it.",
            "“Remove photo” on the check sheet takes it away again. One photo per expense; the photos stay on this iPhone only.",
            "The first time you take a photo, the iPhone asks if the app may use the camera.",
        ]),
        Release(version: "1.12", date: "4 November 2026", lines: [
            "Yesterday: a new line under Today with yesterday’s number of expenses and their total in kronor. Tap it and yesterday’s expenses fold open, so you can quickly check that everything was entered. Tap it again to fold them away.",
            "It starts folded every time you open the app.",
            "Tap one of yesterday’s expenses to change it; swipe it to the left to delete it.",
        ]),
        Release(version: "1.11", date: "27 October 2026", lines: [
            "The “This week” line under the Today card is gone. The small bars on the right stay.",
            "The main screen is tighter: the time is smaller, with the date and place on one line under it; the microphone sits on the left with the typing field beside it; less space around the Today card and between the parts; slimmer expense rows.",
        ]),
        Release(version: "1.10", date: "27 October 2026", lines: [
            "The Today card shows this week on the right: a small bar for each day, Monday to Sunday. Today’s bar is the strong one; days still to come are grey.",
            "Under it, “This week” with the week’s total in kronor.",
        ]),
        Release(version: "1.9", date: "27 October 2026", lines: [
            "Every category has its own icon and colour: in the lists, on the check sheet and in Statistics. Change one in Settings › Categories: tap its icon.",
            "Who it was for, in colour on every expense: the first name blue, the second yellow, the third green, Others grey. The third name is new under “For whom”.",
            "Statistics › By category: a ring in the category colours, with the total in the middle. In Last 30 days, today’s bar is the strong one.",
            "The Today card: today’s total in large numbers, and how many expenses.",
            "An amount in euros has its kronor under it, for example “≈ SEK 125”.",
            "Same again: swipe an expense to the right, or open it and tap “Same again, now”, to log it again now. It opens for checking; tap Save.",
            "A short vibration and “Saved” when you save.",
            "The app icon has a dark and a tinted look, for dark and tinted home screens.",
        ]),
        Release(version: "1.8", date: "26 October 2026", lines: [
            "The check sheet shows a small map of where the expense was logged, with the town and how exact the position is (for example ±8 m). Tap it for a big map.",
            "The big map: the time, the place, the town, the position in numbers, how exact it is, and Open in Maps.",
            "Today on the map: the new map button at the top of the main screen. Today’s expenses are numbered in the order you paid; one without a position has a grey “–”.",
            "When the app fills in the place by itself, the check sheet says so: “auto · 12 m away”.",
        ]),
        Release(version: "1.7", date: "26 October 2026", lines: [
            "Every new expense keeps its GPS position.",
            "The place you visited: a new label under “For whom” on the check sheet. Tap it and choose a place, or type a new one on the top line and tap Add.",
            "The places near you are listed first, under Nearby. The next time you log an expense at the same spot, its place is filled in by itself.",
            "Settings › Places: every place with how many expenses have it. Tap one to rename it (every expense follows), swipe to delete it.",
            "The CSV export has the columns Place visited, Latitude and Longitude.",
        ]),
        Release(version: "1.6", date: "24 October 2026", lines: [
            "Who it was for: the last line of the check sheet is a small label — the first name (always first), the second or Others. Tap it to change.",
            "The CSV export has a Consumer column. Earlier expenses count as the first name.",
        ]),
        Release(version: "1.5", date: "23 October 2026", lines: [
            "“Dictate expense” in the Shortcuts app: it opens Expenses and starts listening straight away.",
            "Put it on the Action button: iPhone Settings › Action Button › Shortcut › Expenses › Dictate expense.",
            "Siri knows it too: “Dictate an expense in Expenses”.",
        ]),
        Release(version: "1.4", date: "23 October 2026", lines: [
            "The hint under the microphone is gone.",
            "A new expense starts in Café, unless its description had another category before.",
            "The check sheet: the category is the last line, a small coloured label; the date and time sit on the left as quiet labels (tap them to change: Cancel or Done); the words “Category” and “Time” are gone; what was heard is in italics; the amount is bold.",
        ]),
        Release(version: "1.3", date: "22 October 2026", lines: [
            "Categories: choose one on the check sheet (Category), or later by tapping the expense. “New category…” adds one right there.",
            "The app remembers: the next time you say the same description, its category is filled in by itself.",
            "Statistics › By category: totals in kronor for this week, this month, last month or all time. Tap a category to see its expenses.",
            "Settings › Categories: add, rename (every expense follows), delete and reorder.",
            "The CSV export has a Category column.",
        ]),
        Release(version: "1.2", date: "22 October 2026", lines: [
            "Statistics — the chart button at the top: this week, this month and last month with the average per day; a bar for each of the last 30 days; what you spend most on; and every earlier day.",
            "Earlier days: open a day to see its expenses, tap one to change it, swipe to delete it.",
            "Every total is in kronor. Euros are counted at the European Central Bank's rate of their day — Today's total too.",
        ]),
        Release(version: "1.1", date: "22 October 2026", lines: [
            "Say how long ago you paid: “3 hours ago”, “for 3 hours ago”, “half an hour ago”, “20 minutes ago”, “2 days ago”.",
            "The same in Swedish and German: “för 3 timmar sedan”, “för en halvtimme sen”, “vor 3 Stunden”, “vor einer halben Stunde”.",
        ]),
        Release(version: "1.0", date: "22 October 2026", lines: [
            "Say an expense — “Coffee 45 kronor”, “Taxi 12 euros 50”, “Lunch 129 kr at 1 pm” — and check it before it is saved.",
            "English, Svenska and Deutsch, chosen with the globe.",
            "The currency follows the country you are in; you can fix it by hand.",
            "Today’s expenses with a total per currency. Tap one to change it, swipe to delete.",
            "Settings: export everything as CSV, What's new, How it works and the version.",
        ]),
    ]
}

/// How it works — shown in Settings › How it works (GuidePage, in GuideViews.swift). Update it whenever behaviour changes.
/// 1.35: read in a minute — each part is one picture of the real screen (day and night, invented values) and a few
/// lines of one sentence each. Every detail lives in docs/spec.md. Pictures are made with picture mode (-pictures).
enum Guide {
    static let parts: [GuidePart] = [
        GuidePart(title: "Say it", picture: "home", marks: [
            GuideMark(1, 330, 160), GuideMark(2, 40, 296), GuideMark(3, 190, 296),
            GuideMark(4, 175, 345), GuideMark(5, 175, 405), GuideMark(6, 276, 760),
        ], lines: [
            .n(1, "The currency button: “SEK · auto” is chosen by itself; tap it to fix one."),
            .n(2, "Tap the microphone and say what you paid, for example “Coffee 45 kronor”."),
            .n(3, "Or type the same sentence here and tap Go."),
            .n(4, "The small buttons log your usual expenses again with one tap."),
            .n(5, "Today: the total, the number of expenses and this week as small bars."),
            .n(6, "Yesterday, This week and Last week: tap a card to open its expenses."),
            .plain("Swipe an expense to the left to delete it, to the right for “Same again”."),
        ]),
        GuidePart(title: "Home Screen actions and Action button", lines: [
            .plain("Press and hold the app icon on the Home Screen to see four actions."),
            .plain("“Dictate expense” opens the app and starts listening."),
            .plain("“Type expense” opens the app with the typing field ready."),
            .plain("“On the map” opens the map of today."),
            .plain("“Same again” shows the latest expense’s name and opens its check sheet at now; it is there only when you have an expense."),
            .plain("Action button: iPhone Settings › Action Button › Shortcut › AMS Manual Expenses › Dictate expense."),
        ]),
        GuidePart(title: "Check it", lines: [
            .plain("Every expense opens for checking before it is saved."),
            .plain("You see the description, amount, currency, time, category, for whom and place."),
            .plain("Right of the place, “Cash” or “Card” says how you paid; a new expense starts with Cash."),
            .plain("Save keeps it; Cancel throws it away."),
            .plain("The time is now, or say one: “at 7 pm”, “3 hours ago”, “yesterday”."),
            .plain("The currency is the one you say, or that of the country you are in."),
            .plain("A photo: tap “Take photo” or “Choose photo”; “Remove photo” takes it away."),
            .plain("With a photo, “Read the receipt” fills amount, date, currency and shop; check the amount."),
            .plain("Tags: write words like birthday or garden under the category, or tap a purple #word you used before."),
        ]),
        GuidePart(title: "Place visited", lines: [
            .plain("The last line of the check sheet is the place; tap it, choose one or add a new one."),
            .plain("Places you used near here are listed first, with how far away they are."),
            .plain("A place can have a photo: Settings › Places › tap the place › Photo."),
            .plain("The photo shows as a small round picture beside the place’s name, here and on the check sheet."),
            .plain("A place with a position always gives its position to the expense, not where the phone is."),
            .plain("An expense entered later (more than 30 minutes ago) with no place keeps no position."),
            .plain("Then the check sheet says so in grey; choose a place to use its position."),
            .plain("The app no longer fills in a place by itself for an expense entered later."),
        ]),
        GuidePart(title: "Today, Yesterday, weeks", picture: "week", marks: [
            GuideMark(1, 262, 755), GuideMark(2, 22, 840), GuideMark(3, 336, 845),
        ], lines: [
            .n(1, "The open card is full colour; only one card is open at a time."),
            .n(2, "Under it the number of expenses, and what is left of your weekly budget."),
            .n(3, "The light teal square: the five highest expenses of the week."),
            .plain("Tap an expense to change it."),
            .plain("On the main screen, under the day cards, “This month” shows the total so far and whether you spend more or less than in the same days of last month."),
        ]),
        GuidePart(title: "On the map", picture: "map", marks: [
            GuideMark(1, 105, 168), GuideMark(2, 190, 335), GuideMark(3, 185, 645), GuideMark(4, 375, 739),
        ], lines: [
            .n(1, "Choose Today, This week, Last week or Month."),
            .n(2, "Numbered pins show the order you paid; the dotted line is the way you went."),
            .n(3, "How many have a position, and the length of the route."),
            .n(4, "The list follows the choice; tap an expense for its big map."),
            .plain("An expense without a position has no pin."),
        ]),
        GuidePart(title: "Statistics", picture: "stats", marks: [
            GuideMark(1, 340, 177), GuideMark(2, 150, 330), GuideMark(3, 388, 606), GuideMark(4, 125, 700),
        ], lines: [
            .n(1, "Search expenses, Your year and the Monthly report: a coloured bar and rows per category, and a PDF or Excel sheet to share."),
            .n(2, "Totals for this week, this month and last month, with the average per day."),
            .n(3, "Choose Week, Month, Last month or All for the ring."),
            .n(4, "The ring shows your categories; tap one to see its expenses."),
            .plain("Further down: the last 30 days, By tag (tap a tag to see its expenses), what you spend most on and earlier days."),
        ]),
        GuidePart(title: "Categories and for whom", lines: [
            .plain("The category is the last line of the check sheet; “New category…” adds one."),
            .plain("The same description gets its last category by itself."),
            .plain("Settings › Categories: rename, delete, reorder, and choose icon and colour."),
            .plain("Four buttons say who it was for: your three names and Others."),
            .plain("Rename the three names in Settings › Who it was for."),
        ]),
        GuidePart(title: "Kronor", lines: [
            .plain("Every total is in kronor."),
            .plain("An amount in euros is counted at the bank’s rate of its day."),
            .plain("Without a rate yet (offline) it is shown apart, for example “+ €12.50”."),
        ]),
        GuidePart(title: "Pictures of the app", lines: [
            .plain("Picture mode starts only with the launch word “-pictures”; you do not need it."),
            .plain("It shows made-up expenses that live only in the memory of the app."),
            .plain("Your own expenses are not shown and nothing is saved or sent."),
        ]),
        GuidePart(title: "Signs in this app", lines: [
            .plain("Amber, teal, indigo card: Yesterday, This week, Last week; full colour is the open one."),
            .plain("Blue, yellow, green and grey tags: who it was for (first, second, third name, Others)."),
            .plain("The four buttons on the check sheet: the full-colour one is chosen."),
            .plain("Brown “Cash” and indigo “Card” buttons: how it was paid; the full-colour one is chosen."),
            .plain("A small grey word “Card” under a description: that expense was paid by card."),
            .plain("Orange “· SEK 120 over”: this week is above your weekly budget."),
            .plain("A round coloured icon at the left of a row: the category."),
            .plain("A small square picture on the right of a row: the expense has a photo."),
            .plain("A small round picture beside a place’s name: that place’s photo."),
            .plain("A grey “≈ SEK 125” under an amount: its value in kronor."),
            .plain("An amount like “€10” in the week lists is rounded; elsewhere it shows cents."),
            .plain("Orange arrow up on “This month”: you spend more than last month; green arrow down: less."),
            .plain("Green “On” next to “Backup in iCloud”: your expenses are kept in iCloud; orange “Off”: only on this iPhone."),
            .plain("Orange “Last backup”: 14 days or more ago, or never."),
            .plain("In the monthly report, a colour is always a category (the same as its icon); the small coloured label is who it was for."),
            .plain("A purple tag symbol or #word: a tag you wrote."),
            .plain("Green “Share Excel sheet”: the month as a spreadsheet."),
            .plain("A coloured round symbol on Your year: one highlight, not a status."),
            .plain("A pin’s colour: the category on Today and Month; the weekday on the week maps."),
            .plain("The colours in a bar of the 30-day chart: the categories."),
            .plain("Small bars: one per day, Monday to Sunday; the bold teal letter is today."),
            .plain("A light teal row in a week list: one of that week’s five highest expenses."),
            .plain("“EUR · auto”: the currency is chosen by itself; “auto” is gone when you fix one."),
            .plain("A grey line “Entered later: no position kept”: the expense has no position."),
            .plain("A teal dot with a white ring on the place map: where it was logged."),
            .plain("A numbered circle on the map: the order you paid; in the week maps it has its day’s colour; “–” means no position."),
            .plain("A dotted line between pins: the way you went; the arrowhead shows the direction."),
            .plain("“Route: about 850 m”: the length of the dotted line as drawn."),
            .plain("A red microphone or stop square: the app is listening; red text: something went wrong."),
            .plain("The bar with “Undo”: you just deleted an expense; tap Undo within 6 seconds."),
            .plain("A full teal button is the main action; a light teal button is the second choice."),
        ]),
        GuidePart(title: "Your data", lines: [
            .plain("Your expenses, photos, place photos and settings are kept in your private iCloud (Settings › Backup › Backup in iCloud: On)."),
            .plain("They show on your other iPhones and iPads with the same iCloud. You do nothing."),
            .plain("If it says Off, sign in to iCloud in the iPhone’s Settings app; until then everything stays on this iPhone."),
            .plain("The exchange rates, dictation language, chosen currency and “Last backup” are per device."),
            .plain("“An extra copy as a file”: “Back up now” saves everything as one file; choose iCloud Drive in the list."),
            .plain("“Restore from a backup” adds only what is missing; nothing is changed or removed."),
            .plain("Settings › Export all as CSV gives every expense as a file for Numbers or Excel."),
            .plain("The GPS position is never sent anywhere."),
        ]),
    ]

    /// The same parts as plain text (title and lines), for anything that wants no pictures.
    struct Section {
        let title: String
        let lines: [String]
    }
    static var sections: [Section] {
        parts.map { Section(title: $0.title, lines: $0.lines.map(\.text)) }
    }
}
