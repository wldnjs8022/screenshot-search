import AppKit

let allDocs: [Doc] = pricingDocs + chatCodeDocs + moneyTravelDocs + studySettingsDocs + articleDocs + shopSheetDocs + pictureDocs

let pricingDocs: [Doc] = [
    Doc(key: "price_cloud", w: 1180, h: 680, category: "pricing", language: "ko", theme: "light", notes: "Browser window, three plan cards, blue accent, middle card outlined", draw: priceCloud),
    Doc(key: "price_notes", w: 1080, h: 690, category: "pricing", language: "en", theme: "light", notes: "Browser window, three plan cards on cream, green accent, serif heading", draw: priceNotes),
    Doc(key: "price_design", w: 1200, h: 780, category: "pricing", language: "ko", theme: "dark", notes: "Dark comparison table with four plan columns, purple highlight on the third", draw: priceDesign),
    Doc(key: "price_hosting", w: 1100, h: 580, category: "pricing", language: "mixed", theme: "light", notes: "Navy header, table of five virtual server sizes with monthly price", draw: priceHosting),
    Doc(key: "price_gym", w: 620, h: 710, category: "pricing", language: "ko", theme: "dark", notes: "Gym membership poster, black to dark red background with yellow highlight", draw: priceGym),
    Doc(key: "err_disk", w: 480, h: 216, category: "error dialog", language: "ko", theme: "light", notes: "Small system alert with drive icon and yellow warning triangle, three buttons", draw: errDisk),
    Doc(key: "err_save", w: 900, h: 600, category: "error dialog", language: "ko", theme: "dark", notes: "Alert in front of a document window, lock icon, two buttons", draw: errSave),
    Doc(key: "err_crash", w: 540, h: 350, category: "error dialog", language: "en", theme: "light", notes: "Crash report alert with app icon and monospaced details box", draw: errCrash),
    Doc(key: "err_payment", w: 760, h: 560, category: "error dialog", language: "ko", theme: "light", notes: "Web modal over a dimmed order page, red cross icon", draw: errPayment),
]

let chatCodeDocs: [Doc] = [
    Doc(key: "chat_dinner", w: 420, h: 680, category: "chat", language: "ko", theme: "light", notes: "Phone messenger group chat, pale green background, white and green bubbles, emoji", draw: chatDinner),
    Doc(key: "chat_work", w: 1100, h: 640, category: "chat", language: "mixed", theme: "dark", notes: "Team messenger with channel sidebar", draw: chatWork),
    Doc(key: "chat_landlord", w: 420, h: 640, category: "chat", language: "en", theme: "light", notes: "Phone text messages, blue and grey bubbles", draw: chatLandlord),
    Doc(key: "chat_mom", w: 420, h: 610, category: "chat", language: "ko", theme: "light", notes: "Phone messenger one-to-one chat, pale purple background", draw: chatMom),
    Doc(key: "chat_market", w: 420, h: 690, category: "chat", language: "ko", theme: "light", notes: "Second-hand trade chat with item card (monitor picture) at the top, orange bubbles", draw: chatMarket),
    Doc(key: "code_swift", w: 1000, h: 560, category: "code", language: "mixed", theme: "dark", notes: "Code editor with file sidebar, Swift with Korean comments", draw: codeSwift),
    Doc(key: "code_python", w: 860, h: 500, category: "code", language: "mixed", theme: "light", notes: "Code editor on white, Python with Korean comments", draw: codePython),
    Doc(key: "code_sql", w: 960, h: 600, category: "code", language: "mixed", theme: "dark", notes: "SQL editor on dark teal with a result grid below", draw: codeSQL),
    Doc(key: "code_ts", w: 760, h: 460, category: "code", language: "en", theme: "dark", notes: "TypeScript snippet on dark purple-grey, no window frame", draw: codeTS),
    Doc(key: "code_diff", w: 1000, h: 570, category: "code", language: "en", theme: "light", notes: "Pull request diff with red and green lines and a review comment", draw: codeDiff),
    Doc(key: "term_build", w: 860, h: 370, category: "terminal", language: "en", theme: "dark", notes: "Terminal window with a failing build", draw: termBuild),
    Doc(key: "term_git", w: 860, h: 370, category: "terminal", language: "mixed", theme: "dark", notes: "Terminal window, git output with Korean commit messages", draw: termGit),
    Doc(key: "term_server", w: 900, h: 360, category: "terminal", language: "mixed", theme: "dark", notes: "Black console with green, yellow and red log lines", draw: termServer),
    Doc(key: "term_disk", w: 760, h: 330, category: "terminal", language: "en", theme: "light", notes: "Terminal window with cream background, one red row", draw: termDisk),
]

let moneyTravelDocs: [Doc] = [
    Doc(key: "rcpt_cafe", w: 360, h: 560, category: "receipt", language: "ko", theme: "light", notes: "Narrow paper-like slip from a cafe, dashed separators", draw: rcptCafe),
    Doc(key: "rcpt_mart", w: 380, h: 660, category: "receipt", language: "ko", theme: "light", notes: "Supermarket slip with seven items and a barcode", draw: rcptMart),
    Doc(key: "rcpt_en", w: 360, h: 590, category: "receipt", language: "en", theme: "light", notes: "Restaurant bill in typewriter font on dark grey", draw: rcptEn),
    Doc(key: "rcpt_app", w: 760, h: 560, category: "receipt", language: "en", theme: "light", notes: "Order e-mail for a software licence, purple button", draw: rcptApp),
    Doc(key: "bank_send", w: 390, h: 740, category: "banking", language: "ko", theme: "light", notes: "Phone banking result screen, green check mark", draw: bankSend),
    Doc(key: "bank_rent", w: 860, h: 520, category: "banking", language: "ko", theme: "dark", notes: "Internet banking result table on dark navy, gold accent", draw: bankRent),
    Doc(key: "bank_card", w: 420, h: 710, category: "banking", language: "ko", theme: "light", notes: "Card bill summary with coloured horizontal bars per category", draw: bankCard),
    Doc(key: "bank_fx", w: 804, h: 580, category: "banking", language: "mixed", theme: "light", notes: "Exchange rate table with a blue line graph below", draw: bankFx),
    Doc(key: "flight_ko", w: 780, h: 520, category: "travel", language: "ko", theme: "light", notes: "Flight itinerary, outbound and return leg, navy header", draw: flightKo),
    Doc(key: "flight_en", w: 820, h: 370, category: "travel", language: "en", theme: "dark", notes: "Boarding pass card with purple-blue gradient and QR-like code", draw: flightEn),
    Doc(key: "hotel_ko", w: 820, h: 550, category: "travel", language: "ko", theme: "light", notes: "Hotel booking confirmation with a small drawing of a hotel by the sea", draw: hotelKo),
    Doc(key: "hotel_en", w: 820, h: 520, category: "travel", language: "en", theme: "light", notes: "Inn booking confirmation with a small map and red pin", draw: hotelEn),
    Doc(key: "train_ko", w: 390, h: 610, category: "travel", language: "ko", theme: "light", notes: "Phone train ticket on blue with QR-like code", draw: trainKo),
    Doc(key: "note_trip", w: 840, h: 520, category: "note", language: "ko", theme: "light", notes: "Notes app with sidebar, trip plan by day", draw: noteTrip),
    Doc(key: "parcel_ko", w: 420, h: 620, category: "parcel", language: "ko", theme: "light", notes: "Parcel tracking timeline, orange accent, box icon", draw: parcelKo),
    Doc(key: "parcel_en", w: 760, h: 540, category: "parcel", language: "en", theme: "light", notes: "Parcel tracking page with progress bar and timeline, green accent", draw: parcelEn),
    Doc(key: "parcel_return", w: 420, h: 600, category: "parcel", language: "ko", theme: "light", notes: "Return request summary with a navy vest thumbnail, purple accent", draw: parcelReturn),
    Doc(key: "recipe_kimchi", w: 870, h: 620, category: "recipe", language: "ko", theme: "light", notes: "Recipe blog page with a drawing of a red stew in a black pot", draw: recipeKimchi),
    Doc(key: "recipe_pasta", w: 820, h: 540, category: "recipe", language: "en", theme: "light", notes: "Recipe page on cream in serif type with a drawing of a pasta plate", draw: recipePasta),
    Doc(key: "recipe_cake", w: 760, h: 520, category: "recipe", language: "ko", theme: "dark", notes: "Baking recipe on dark brown, ingredients on the left and six steps on the right", draw: recipeCake),
]

let studySettingsDocs: [Doc] = [
    Doc(key: "slide_os", w: 960, h: 540, category: "slide", language: "mixed", theme: "light", notes: "Lecture slide with four numbered points and a cycle diagram of circles and squares", draw: slideOS),
    Doc(key: "slide_bio", w: 960, h: 540, category: "slide", language: "en", theme: "light", notes: "Lecture slide on pale green with a leaf and a sun", draw: slideBio),
    Doc(key: "slide_econ", w: 960, h: 540, category: "slide", language: "ko", theme: "dark", notes: "Lecture slide on navy with two crossing curves, blue and red", draw: slideEcon),
    Doc(key: "slide_ml", w: 960, h: 540, category: "slide", language: "en", theme: "dark", notes: "Lecture slide on near black with a U-shaped curve and orange dots rolling down", draw: slideML),
    Doc(key: "slide_history", w: 960, h: 540, category: "slide", language: "ko", theme: "light", notes: "Lecture slide on beige in serif type with a drawing of an old coin", draw: slideHistory),
    Doc(key: "cal_month", w: 1000, h: 680, category: "calendar", language: "ko", theme: "light", notes: "Month grid with coloured events", draw: calMonth),
    Doc(key: "cal_week", w: 1000, h: 640, category: "calendar", language: "en", theme: "dark", notes: "Week grid with coloured event blocks", draw: calWeek),
    Doc(key: "cal_exam", w: 890, h: 440, category: "calendar", language: "ko", theme: "light", notes: "School exam timetable as a grid", draw: calExam),
    Doc(key: "set_display", w: 760, h: 540, category: "settings", language: "ko", theme: "dark", notes: "System preferences style window with sidebar, slider and switches", draw: setDisplay),
    Doc(key: "set_notify", w: 680, h: 584, category: "settings", language: "en", theme: "light", notes: "Preferences page with switches and an app list with icons", draw: setNotify),
    Doc(key: "set_keys", w: 700, h: 520, category: "settings", language: "ko", theme: "light", notes: "List of keyboard shortcuts drawn as key caps", draw: setKeys),
    Doc(key: "set_router", w: 900, h: 460, category: "settings", language: "mixed", theme: "light", notes: "Router admin web page with side menu and a table of port rules", draw: setRouter),
    Doc(key: "set_storage", w: 720, h: 420, category: "settings", language: "ko", theme: "light", notes: "Disk usage panel with a multi-coloured stacked bar", draw: setStorage),
]

let articleDocs: [Doc] = [
    Doc(key: "art_rain", w: 880, h: 710, category: "article", language: "ko", theme: "light", notes: "Newspaper web page in serif type with a drawing of a red car in a flooded street", draw: artRain),
    Doc(key: "art_sleep", w: 860, h: 610, category: "article", language: "ko", theme: "light", notes: "Health column with a small night sky drawing", draw: artSleep),
    Doc(key: "art_coral", w: 880, h: 620, category: "article", language: "en", theme: "light", notes: "Magazine article in serif type with a drawing of a coral reef and fish", draw: artCoral),
    Doc(key: "art_cache", w: 860, h: 590, category: "article", language: "mixed", theme: "dark", notes: "Developer blog post with an HTTP header code block", draw: artCache),
    Doc(key: "art_lease", w: 800, h: 680, category: "article", language: "ko", theme: "light", notes: "Numbered checklist article, purple accent", draw: artLease),
    Doc(key: "art_paper", w: 940, h: 640, category: "article", language: "en", theme: "light", notes: "Two-column research article page in a small serif face with a table", draw: artPaper),
]

let shopSheetDocs: [Doc] = [
    Doc(key: "prod_vacuum", w: 1000, h: 580, category: "product", language: "ko", theme: "light", notes: "Shop page with a drawing of a stick vacuum cleaner, red price", draw: prodVacuum),
    Doc(key: "prod_chair", w: 1000, h: 560, category: "product", language: "ko", theme: "light", notes: "Shop page with a drawing of a black office chair on the right", draw: prodChair),
    Doc(key: "prod_backpack", w: 1000, h: 600, category: "product", language: "en", theme: "light", notes: "Browser window, shop page with a drawing of a green backpack", draw: prodBackpack),
    Doc(key: "prod_kettle", w: 880, h: 500, category: "product", language: "ko", theme: "light", notes: "Low contrast minimalist shop page, pale grey text and kettle on off-white", draw: prodKettle),
    Doc(key: "sheet_budget", w: 900, h: 470, category: "spreadsheet", language: "ko", theme: "light", notes: "Spreadsheet of household income and spending", draw: sheetBudget),
    Doc(key: "sheet_sales", w: 840, h: 340, category: "spreadsheet", language: "en", theme: "light", notes: "Spreadsheet of quarterly revenue by region", draw: sheetSales),
    Doc(key: "sheet_stock", w: 890, h: 400, category: "spreadsheet", language: "mixed", theme: "dark", notes: "Dark spreadsheet of warehouse stock with coloured status words", draw: sheetStock),
    Doc(key: "chart_bar", w: 760, h: 470, category: "chart", language: "none", theme: "light", notes: "Blue bar graph with twelve bars, only axis numbers as text", draw: chartBar),
    Doc(key: "chart_line", w: 820, h: 440, category: "chart", language: "en", theme: "light", notes: "Red line graph going down, short title", draw: chartLine),
    Doc(key: "chart_pie", w: 640, h: 460, category: "chart", language: "ko", theme: "light", notes: "Ring graph in purple, teal, yellow and pink with a legend", draw: chartPie),
    Doc(key: "chart_scatter", w: 700, h: 500, category: "chart", language: "none", theme: "light", notes: "Scatter plot of orange and purple dots, no text at all", draw: chartScatter),
    Doc(key: "chart_candle", w: 1000, h: 560, category: "chart", language: "none", theme: "dark", notes: "Stock candlestick graph in green and red with a yellow average line and volume bars, only prices as text", draw: chartCandle),
]

let pictureDocs: [Doc] = [
    Doc(key: "map_park", w: 900, h: 620, category: "map", language: "none", theme: "light", notes: "Street map with a green park, a pond, a river, an orange main road, a blue route and a red pin, no text at all", draw: mapPark),
    Doc(key: "map_transit", w: 900, h: 620, category: "map", language: "ko", theme: "light", notes: "Metro diagram with green, blue and orange lines and invented station names", draw: mapTransit),
    Doc(key: "plan_floor", w: 760, h: 560, category: "map", language: "ko", theme: "light", notes: "Apartment floor plan, black walls, room names and sizes", draw: planFloor),
    Doc(key: "illus_mountain", w: 900, h: 560, category: "illustration", language: "none", theme: "dark", notes: "Drawing of a sunset over mountains with a lake and fir trees, no text at all", draw: illusMountain),
    Doc(key: "illus_cat", w: 640, h: 540, category: "illustration", language: "none", theme: "light", notes: "Drawing of an orange cat with green eyes on a purple cushion, no text at all", draw: illusCat),
    Doc(key: "wifi_note", w: 440, h: 420, category: "note", language: "mixed", theme: "light", notes: "Yellow sticky note pinned to a cork board, slightly rotated text", draw: wifiNote),
    Doc(key: "job_ad", w: 800, h: 680, category: "job ad", language: "ko", theme: "light", notes: "Job posting page, green accent, leaf logo", draw: jobAd),
    Doc(key: "clinic", w: 420, h: 440, category: "message", language: "ko", theme: "light", notes: "Phone text message with one long grey bubble", draw: clinic),
    Doc(key: "health_result", w: 820, h: 570, category: "document", language: "ko", theme: "light", notes: "Medical check-up table, two orange rows", draw: healthResult),
    Doc(key: "weather", w: 420, h: 710, category: "weather", language: "ko", theme: "light", notes: "Phone weather screen on sky blue, sun, cloud and snow emoji", draw: weather),
    Doc(key: "video_sub", w: 960, h: 540, category: "video", language: "ko", theme: "dark", notes: "Video frame of a night sea with a moon and a seated figure, one subtitle, player controls", draw: videoSub),
    Doc(key: "desktop_full", w: 1512, h: 982, category: "desktop", language: "mixed", theme: "light", notes: "Whole desktop with menu bar, wiki in a browser, to-do note, terminal and dock", draw: desktopFull),
    Doc(key: "email_inbox", w: 1120, h: 660, category: "email", language: "mixed", theme: "light", notes: "Mail client with folder list, eight messages and one open message", draw: emailInbox),
    Doc(key: "qr_ticket", w: 400, h: 640, category: "ticket", language: "ko", theme: "dark", notes: "Exhibition ticket with colourful header and a QR-like code", draw: qrTicket),
]
