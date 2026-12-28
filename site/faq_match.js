// Kinetic Store — the FAQ matcher. Shared by chat.js (browser) and faq_test.js (tests).
// Plain word scoring: a hit in the question is worth 3, a hit in the answer 1. Below 3 → no answer.
(function () {
  var STOPS = ("a an the is are am do does did can could i my me you your it its of on in to for and or with " +
    "how what when where which who why there this that be been have has had will would should about from at as " +
    "if so but not no yes any i'm its whats there's im need needs needed want before already").split(" ");
  var SYN = {
    cost: ["price", "much"], price: ["cost", "much"], much: ["price", "cost"], buy: ["buy", "purchase", "checkout"],
    purchase: ["buy", "checkout"], pay: ["payment"], payment: ["stripe", "buy"], monthly: ["subscription"],
    try: ["trial"], trying: ["trial"], money: ["refund"], back: ["refund"],
    making: ["coming"], activate: ["enter"], activation: ["enter"], expired: ["ended"], expires: ["ended"],
    verification: ["verify"], failed: ["verify"], fails: ["verify"],
    internet: ["internet", "offline", "online"],
    trial: ["trial"], free: ["trial"], refund: ["refund"], refunds: ["refund"],
    install: ["download", "open"], download: ["download", "dmg"],
    licence: ["licence", "license", "key"], license: ["licence", "license", "key"], key: ["licence", "key"],
    second: ["two", "macs"], macs: ["macs", "two"],
    dock: ["dockecho", "dock"], dockecho: ["dockecho"], perch: ["dockecho"], snapfold: ["snapfold"], snap: ["snapfold"],
    ai: ["ai", "account"], account: ["account", "sign"],
    permissions: ["accessibility", "permission"], permission: ["accessibility", "permission"],
    "accessibility": ["accessibility"], notify: ["update"], update: ["update"], updates: ["update"],
    support: ["feedback", "reply"], help: ["feedback", "reply"], contact: ["email", "feedback"],
    bug: ["bug", "feedback"], broken: ["bug", "wrong"], wrong: ["wrong", "bug"],
    crash: ["open", "wrong"], crashes: ["open", "wrong"],
    above: ["above"], sticky: ["above", "sticky"], bundle: ["suite", "bundle"], suite: ["bundle", "suite"],
    discount: ["discount", "team"], team: ["team", "discount"], student: ["student", "discount"],
    cancel: ["subscription", "refund"], subscription: ["subscription"], monthly: ["subscription"],
    windows: ["windows"], pc: ["windows"], iphone: ["iphone"], ipad: ["iphone"], phone: ["iphone"],
    monitors: ["display", "displays"], monitor: ["display"], display: ["display"], displays: ["display"],
    screen: ["display"], screens: ["display"], fullscreen: ["full-screen", "full"], hotkeys: ["hotkey", "hotkeys"],
    shortcut: ["hotkey", "hotkeys"], shortcuts: ["hotkey", "hotkeys"], hotkey: ["hotkey"],
    size: ["bigger", "smaller", "size"], sizes: ["size"], icons: ["icon", "size"],
    privacy: ["data", "telemetry"], track: ["telemetry", "data"], tracking: ["telemetry"],
    uninstall: ["uninstall", "trash"], uninstalling: ["uninstall"], remove: ["uninstall", "trash"],
    quit: ["quit"], version: ["macos", "version"], ventura: ["ventura", "macos"], sonoma: ["macos", "ventura"],
    "intel": ["intel"], arm: ["silicon"], m1: ["silicon"], m2: ["silicon"], m3: ["silicon"],
    invoice: ["receipt", "refund"], receipt: ["receipt"],
    "new": ["new", "mac"], moved: ["new", "macs"], replaced: ["new", "macs"],
    kinetic: ["irk", "solutions"], store: ["irk", "solutions"]
  };

  function tokens(s) {
    return (s || "").toLowerCase().replace(/[^a-z0-9\s]/g, " ").split(/\s+/).filter(function (w) {
      return w.length > 1 && STOPS.indexOf(w) === -1;
    });
  }

  function match(q, faq) {
    faq = faq || (typeof window !== "undefined" && window.FAQ) || [];
    var toks = tokens(q);
    if (!toks.length) return null;
    var expanded = [];
    toks.forEach(function (t) { expanded.push(t); (SYN[t] || []).forEach(function (x) { expanded.push(x); }); });
    function forms(t) {
      var out = [t, t + "s", t + "es", t + "ed", t + "ing"];
      if (t.slice(-1) === "e") { out.push(t + "d"); out.push(t.slice(0, -1) + "ing"); }
      if (t.slice(-1) === "y") out.push(t.slice(0, -1) + "ies");
      return out;
    }
    function hit(hay, t) {
      var f = forms(t);
      for (var i = 0; i < f.length; i++) if (hay.indexOf(" " + f[i] + " ") !== -1) return true;
      return false;
    }
    var best = null, bestScore = 0;
    faq.forEach(function (e) {
      var qh = " " + e.q.toLowerCase().replace(/[^a-z0-9\s-]/g, " ").replace(/\s+/g, " ") + " ";
      var ah = " " + e.a.toLowerCase().replace(/[^a-z0-9\s-]/g, " ").replace(/\s+/g, " ") + " ";
      var score = 0, seen = {};
      expanded.forEach(function (t) {
        if (seen[t]) return;
        seen[t] = 1;
        if (hit(qh, t)) score += 3;
        else if (hit(ah, t)) score += 1;
      });
      if (/^how do i\b/i.test(q || "") && /^how do i\b/i.test(e.q)) score += 2;
      if (score > bestScore) { bestScore = score; best = e; }
    });
    return bestScore >= 3 ? best : null;
  }

  if (typeof window !== "undefined") window.KS_MATCH = match;
  if (typeof module !== "undefined") module.exports = { match: match, tokens: tokens };
})();
