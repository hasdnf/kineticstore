// KineticStore FAQ — the one place the chatbot and the FAQ page both read from.
// Every answer here has to be true of the product today. If it changes, change it here.
window.FAQ = [
  { tag: "sales", q: "What do you sell?", a: "Two Mac apps today: Snapfold ($9, window snap zones on every display) and Perch ($5, the Dock on every display). Above All Else, an always-on-top sticky that shows the clock, today's meetings and your big todos, is in build at $12 — join the list and we will tell you when it is out." },
  { tag: "sales", q: "How much are they?", a: "Snapfold is $9 and Perch is $5, one-time each. Above All Else will be $12 when it ships. A bundle for the whole Desk Suite at $49 is planned but not on sale yet." },
  { tag: "sales", q: "Is it a subscription?", a: "No. One payment, yours to keep. All 1.x updates are included." },
  { tag: "sales", q: "Is there a free trial?", a: "Yes — 14 days, full features, no card, no account. Download the DMG from the app's page and open it." },
  { tag: "sales", q: "What does a licence cover?", a: "One person on up to two Macs that you own or control, including all 1.x updates." },
  { tag: "sales", q: "Can I get a refund?", a: "Yes. Full refund within 14 days of purchase, no questions asked. Reply to your receipt or write to hendrik@hendrikexec.com." },
  { tag: "sales", q: "Which Macs does it run on?", a: "macOS 13 Ventura or later, on Apple silicon and Intel. Both apps are universal builds." },
  { tag: "sales", q: "How do I buy?", a: "Click Buy on the app's page. Payment is through Stripe. Your licence key is shown on the confirmation page and emailed to you in the receipt." },
  { tag: "sales", q: "Can I use one licence on two Macs?", a: "Yes — the same key works on both. Open Licence… in the app on the second Mac and paste it." },
  { tag: "sales", q: "Do you collect any data?", a: "No account and no telemetry. The only thing that leaves your Mac is the licence check when you enter or re-verify a key." },
  { tag: "sales", q: "Is there a Windows or iPhone version?", a: "No. Both apps are Mac only." },
  { tag: "sales", q: "Is there a bundle?", a: "A bundle for the whole Desk Suite is planned at $49, one licence for every app. It is not on sale yet — the list is on the home page." },
  { tag: "sales", q: "What is Above All Else?", a: "An always-on-top sticky panel for your Mac: a bold clock, today's date, today's meetings from your own Calendar and your top todos from Reminders, in one small floating note with 7 background colors. No account, no subscription, no AI needed. $12 when it ships — join the list on the home page." },
  { tag: "sales", q: "What else is coming?", a: "Above All Else ($12, always-on-top sticky with your meetings and todos), FocusGuard (stops apps stealing focus while you type), Big TV (one window across two screens), Prism and Pretzel. Join the list to hear when each one lands." },

  { tag: "support", q: "The app won't open — macOS says it is from an unidentified developer", a: "Right-click the app in Applications, choose Open, then Open again in the dialog. You only have to do this once. Older builds are not notarized yet; that changes with the next release." },
  { tag: "support", q: "Snapfold asks for Accessibility permission", a: "That permission is what lets Snapfold move other apps' windows. Open System Settings → Privacy & Security → Accessibility, switch Snapfold on, and try the hotkey again." },
  { tag: "support", q: "Perch asks for permission", a: "It does not need one. Open it and the bars appear on the displays that do not have a Dock." },
  { tag: "support", q: "My second display already has a Dock", a: "Then macOS is already doing it: System Settings → Desktop & Dock → turn on Displays have separate Spaces. With that on you may not need Perch at all." },
  { tag: "support", q: "Where is my licence key?", a: "It was on the confirmation page right after checkout and it is in your receipt email. If you lost both, email hendrik@hendrikexec.com from the address you bought with and it will be sent back." },
  { tag: "support", q: "How do I enter my licence key?", a: "Open the app's menu in the menu bar, choose Licence…, then Enter Licence Key…, paste the key and press Verify." },
  { tag: "support", q: "My trial has ended", a: "Buy on the product page, paste the key from the confirmation page into Licence…, and the app is activated on that Mac straight away." },
  { tag: "support", q: "How do I update to a new version?", a: "Download the latest DMG from the app's page, replace the app in Applications, and the licence stays — all 1.x updates are included." },
  { tag: "support", q: "What are Snapfold's hotkeys?", a: "Control+Option with the arrow keys gives halves; 7, 9, 1, 3 give quarters; Shift with 1–4 gives four stacked rows; Space opens the zone map; Return fills or restores the window; B spans all external displays." },
  { tag: "support", q: "How do I change Snapfold's spacing?", a: "It is a 12 px inset and gap by default, set from Terminal — there is no settings window." },
  { tag: "support", q: "How do I quit or uninstall an app?", a: "Quit it from its menu bar icon. To uninstall, drag it from Applications to the Trash." },
  { tag: "support", q: "Does Above All Else need an AI or an account?", a: "No. It reads your own Calendar and Reminders on your Mac. An optional AI step (your own API key or a local model) is planned for the \"what should I do today\" ranking — the app is complete without it." },
  { tag: "support", q: "Something is wrong and I can't find it here", a: "Write to hendrik@hendrikexec.com with the app name and what happened — or use the feedback page. We reply within 2 business days." }
];
