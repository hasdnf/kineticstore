// KineticStore chat widget — sales and tech-support answers from faq.js.
// Local and free: it matches the question against the FAQ in the browser. No account, no tracking.
// If the store later sets window.STORE.chatApi (a URL that answers questions), the widget asks it first.
(function () {
  if (!window.FAQ || !Array.isArray(window.FAQ)) return;

  var STOPS = ("a an the is are am do does did can could i my me you your it its of on in to for and or with " +
    "how what when where which who why there this that be been have has had will would should about from at as " +
    "if so but not no yes any there's whats").split(" ");
  var SYN = {
    cost: ["price", "cost", "how much"], price: ["cost", "price"], "how much": ["price", "cost"],
    buy: ["buy", "purchase", "checkout"], purchase: ["buy", "checkout"], money: ["price", "refund"],
    trial: ["trial", "free"], free: ["trial"], refund: ["refund"], refunds: ["refund"],
    install: ["open", "download", "install"], download: ["download", "dmg"], licence: ["licence", "license", "key"],
    license: ["licence", "license", "key"], key: ["licence", "key"], second: ["two", "second", "macs"],
    dock: ["dock", "perch"], snap: ["snapfold", "snap"], snapfold: ["snapfold"], perch: ["perch"],
    ai: ["ai", "account"], permissions: ["accessibility", "permission"], permission: ["accessibility", "permission"]
  };

  function tokens(s) {
    return (s || "").toLowerCase().replace(/[^a-z0-9\s+]/g, " ").split(/\s+/).filter(function (w) {
      return w.length > 1 && STOPS.indexOf(w) === -1;
    });
  }

  function match(q) {
    var toks = tokens(q);
    if (!toks.length) return null;
    var expanded = [];
    toks.forEach(function (t) { expanded.push(t); (SYN[t] || []).forEach(function (x) { expanded.push(x); }); });
    var best = null, bestScore = 0;
    window.FAQ.forEach(function (e) {
      var qh = " " + e.q.toLowerCase() + " ", ah = " " + e.a.toLowerCase() + " ";
      var score = 0;
      expanded.forEach(function (t) {
        if (qh.indexOf(t) !== -1) score += 3;
        else if (ah.indexOf(t) !== -1) score += 1;
      });
      if (score > bestScore) { bestScore = score; best = e; }
    });
    return bestScore >= 3 ? best : null;
  }

  // ---------- styles
  var css = document.createElement("style");
  css.textContent =
    "#ks-chat-btn{position:fixed;right:20px;bottom:20px;z-index:9998;display:flex;align-items:center;gap:8px;" +
    "background:var(--accent,#1a6cff);color:#fff;border:0;border-radius:999px;padding:12px 18px;font:600 15px " +
    "-apple-system,BlinkMacSystemFont,'SF Pro Text',Arial,sans-serif;cursor:pointer;box-shadow:0 6px 20px rgba(0,0,0,.22)}" +
    "#ks-chat-btn:hover{filter:brightness(1.06)}" +
    "#ks-chat{position:fixed;right:20px;bottom:78px;z-index:9999;width:min(380px,calc(100vw - 32px));max-height:min(560px,calc(100vh - 110px));" +
    "display:none;flex-direction:column;background:var(--bg,#fff);color:var(--ink,#10151c);border:1px solid var(--line,#e3e8ef);" +
    "border-radius:16px;box-shadow:0 18px 50px rgba(0,0,0,.28);overflow:hidden;font:15px/1.45 -apple-system,BlinkMacSystemFont,'SF Pro Text',Arial,sans-serif}" +
    "#ks-chat.open{display:flex}" +
    "#ks-chat header{padding:12px 14px;border-bottom:1px solid var(--line,#e3e8ef);font-weight:650;display:flex;justify-content:space-between;align-items:center}" +
    "#ks-chat header button{background:none;border:0;font-size:20px;cursor:pointer;color:var(--muted,#5b6775)}" +
    "#ks-log{flex:1;overflow-y:auto;padding:12px 14px;display:flex;flex-direction:column;gap:10px;min-height:180px}" +
    ".ks-m{max-width:88%;padding:9px 12px;border-radius:12px;font-size:14.5px}" +
    ".ks-bot{background:var(--soft,#f4f7fb);border:1px solid var(--line,#e3e8ef);align-self:flex-start}" +
    ".ks-me{background:var(--accent,#1a6cff);color:#fff;align-self:flex-end}" +
    ".ks-q{display:block;width:100%;text-align:left;background:none;border:1px solid var(--line,#e3e8ef);border-radius:10px;" +
    "padding:7px 10px;font:inherit;font-size:13.5px;cursor:pointer;color:var(--ink,#10151c);margin-top:4px}" +
    ".ks-q:hover{background:var(--soft,#f4f7fb)}" +
    "#ks-form{display:flex;gap:8px;padding:10px 12px;border-top:1px solid var(--line,#e3e8ef)}" +
    "#ks-in{flex:1;border:1px solid var(--line,#e3e8ef);border-radius:10px;padding:9px 11px;font:inherit;background:var(--bg,#fff);color:var(--ink,#10151c)}" +
    "#ks-form button{border:0;border-radius:10px;padding:0 14px;background:var(--accent,#1a6cff);color:#fff;font:600 14px -apple-system,BlinkMacSystemFont,'SF Pro Text',Arial,sans-serif;cursor:pointer}" +
    "#ks-note{padding:0 14px 10px;font-size:12px;color:var(--muted,#5b6775)}";
  document.head.appendChild(css);

  // ---------- markup
  var btn = document.createElement("button");
  btn.id = "ks-chat-btn";
  btn.type = "button";
  btn.innerHTML = "<span>Ask us</span>";
  btn.setAttribute("aria-label", "Ask a question about the apps");

  var box = document.createElement("div");
  box.id = "ks-chat";
  box.setAttribute("role", "dialog");
  box.setAttribute("aria-label", "KineticStore help");
  box.innerHTML =
    '<header><span>KineticStore — sales &amp; support</span><button type="button" aria-label="Close chat" id="ks-x">×</button></header>' +
    '<div id="ks-log"></div>' +
    '<form id="ks-form"><input id="ks-in" type="text" autocomplete="off" placeholder="Ask about an app, a licence, a problem…">' +
    '<button type="submit">Send</button></form>' +
    '<div id="ks-note">Answers come from our own FAQ. If it does not know, email hendrik@hendrikexec.com.</div>';

  document.addEventListener("DOMContentLoaded", function () {
    document.body.appendChild(btn);
    document.body.appendChild(box);
  });
  if (document.readyState !== "loading") {
    if (!document.getElementById("ks-chat-btn")) { document.body.appendChild(btn); document.body.appendChild(box); }
  }

  var log, input, started = false;

  function add(who, text) {
    var d = document.createElement("div");
    d.className = "ks-m " + (who === "me" ? "ks-me" : "ks-bot");
    d.textContent = text;
    log.appendChild(d);
    log.scrollTop = log.scrollHeight;
    return d;
  }

  function suggestions(list) {
    var wrap = document.createElement("div");
    wrap.className = "ks-m ks-bot";
    wrap.style.background = "none";
    wrap.style.border = "0";
    wrap.style.padding = "0";
    wrap.style.maxWidth = "100%";
    list.forEach(function (item) {
      var b = document.createElement("button");
      b.type = "button"; b.className = "ks-q"; b.textContent = item.q;
      b.addEventListener("click", function () { ask(item.q); });
      wrap.appendChild(b);
    });
    log.appendChild(wrap);
    log.scrollTop = log.scrollHeight;
  }

  function start() {
    if (started) return; started = true;
    add("bot", "Hi — ask me anything about Snapfold, Perch or the apps we are building. Or pick one:");
    suggestions([
      { q: "How much is Snapfold?" },
      { q: "Is there a free trial?" },
      { q: "Where is my licence key?" },
      { q: "My second display already has a Dock" },
      { q: "What is Above All Else?" }
    ]);
  }

  function unknownEmail(q) {
    try {
      fetch("/api/feedback", {
        method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ kind: "chat_unknown", app: "store", message: q })
      }).catch(function () {});
    } catch (e) {}
  }

  function ask(q) {
    q = (q || "").trim();
    if (!q) return;
    add("me", q);
    var hit = match(q);
    if (hit) {
      add("bot", hit.a);
    } else {
      add("bot", "I don't have an answer for that one. Email hendrik@hendrikexec.com and you will get a reply within 2 business days — or use the feedback page.");
      unknownEmail(q);
    }
  }

  document.addEventListener("click", function (ev) {
    if (ev.target.closest && ev.target.closest("#ks-chat-btn")) {
      box.classList.add("open");
      log = log || document.getElementById("ks-log");
      input = input || document.getElementById("ks-in");
      start(); input.focus();
      btn.style.display = "none";
    }
    if (ev.target.closest && ev.target.closest("#ks-x")) {
      box.classList.remove("open");
      btn.style.display = "";
    }
  });
  document.addEventListener("submit", function (ev) {
    if (ev.target && ev.target.id === "ks-form") {
      ev.preventDefault();
      var v = document.getElementById("ks-in");
      ask(v.value); v.value = "";
    }
  });
})();
