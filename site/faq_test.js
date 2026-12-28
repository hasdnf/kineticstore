// FAQ test suite — run:  node faq_test.js   (from the site/ folder)
// Each case: the way a customer might type it → the FAQ id that must answer it.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const ctx = { window: {} };
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(path.join(__dirname, "faq.js"), "utf8"), ctx);
vm.runInContext(fs.readFileSync(path.join(__dirname, "faq_match.js"), "utf8"), ctx);
const FAQ = ctx.window.FAQ;
const match = ctx.window.KS_MATCH;

const CASES = [
  ["what do you sell", "s01"],
  ["what is snapfold", "s02"],
  ["what is perch", "s03"],
  ["what does dock echo do", "s03"],
  ["what is above all else", "s04"],
  ["how much is snapfold", "s05"],
  ["how much does it cost", "s05"],
  ["price?", "s05"],
  ["do I have to pay monthly", "s06"],
  ["is this a subscription", "s06"],
  ["free trial?", "s07"],
  ["can I try before buying", "s07"],
  ["how many macs can I use one licence on", "s08"],
  ["refund policy", "s09"],
  ["I want my money back", "s09"],
  ["does it run on macOS Ventura", "s10"],
  ["apple silicon or intel", "s10"],
  ["how do I buy it", "s11"],
  ["do you track me", "s12"],
  ["is there a windows version", "s13"],
  ["iphone app?", "s13"],
  ["is there a bundle", "s14"],
  ["what else are you making", "s15"],
  ["do I need an ai", "s16"],
  ["does it need an account", "s16"],
  ["I got a new mac, does my licence still work", "s17"],
  ["are updates included", "s18"],
  ["student discount?", "s19"],
  ["who is kinetic store", "s20"],
  ["the app is damaged and wont open", "t01"],
  ["unidentified developer", "t01"],
  ["snapfold accessibility permission", "t02"],
  ["does dockecho need permissions", "t03"],
  ["my second monitor already has a dock", "t04"],
  ["where is my key", "t05"],
  ["how do I activate my licence", "t06"],
  ["licence verification failed", "t07"],
  ["my trial expired", "t08"],
  ["how do I update", "t09"],
  ["what are the keyboard shortcuts", "t10"],
  ["how do I change the snap gap", "t11"],
  ["a hotkey does nothing", "t12"],
  ["dock is missing on one screen", "t13"],
  ["make the dock icons bigger", "t14"],
  ["does it need screen recording", "t15"],
  ["how do I uninstall", "t16"],
  ["how do I report a bug", "t18"],
  ["how long to reply", "t19"],
  ["does it work with different sized monitors", "t20"],
  ["snapfold and full screen apps", "t21"],
  ["do I need internet", "t23"],
  ["which version of macOS do I need", "t24"],
];

let pass = 0, fail = 0;
for (const [q, want] of CASES) {
  const hit = match(q, FAQ);
  const got = hit ? hit.id : "(none)";
  if (got === want) pass++;
  else { fail++; console.log(`FAIL  "${q}"  → expected ${want}, got ${got}${hit ? " [" + hit.q + "]" : ""}`); }
}
// must NOT match nonsense
for (const q of ["asdfgh qwerty", "zzzz"]) {
  const hit = match(q, FAQ);
  if (hit) { fail++; console.log(`FAIL  "${q}" should not match, got ${hit.id}`); } else pass++;
}
console.log(`\n${pass} passed, ${fail} failed, ${FAQ.length} FAQ entries`);
process.exit(fail ? 1 : 0);
