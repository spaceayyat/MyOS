#!/usr/bin/env bash
# Tests the launcher's quick answers (desktop/launcher/quick.js) with Node.
set -u
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
command -v node >/dev/null || { echo "SKIP node is not installed"; exit 0; }
node - "${root}/desktop/launcher/quick.js" <<'JS'
const fs = require("fs");
const q = new Function(fs.readFileSync(process.argv[2], "utf8") +
  "; return { evaluate, convert, actions, answer, format };")();
let fails = 0;
const eq = (name, got, want) => {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  console.log(`${ok ? "PASS" : "FAIL"} ${name}${ok ? "" : ` (got ${JSON.stringify(got)}, want ${JSON.stringify(want)})`}`);
  if (!ok) fails++;
};
eq("addition", q.evaluate("2+3"), 5);
eq("precedence", q.evaluate("2+3*4"), 14);
eq("parentheses", q.evaluate("(2+3)*4"), 20);
eq("power right-assoc", q.evaluate("2^3^2"), 512);
eq("unary minus", q.evaluate("-3+5"), 2);
eq("decimal", q.evaluate("0.1*3"), 0.30000000000000004);
eq("sqrt", q.evaluate("sqrt(16)+1"), 5);
eq("pi", Math.abs(q.evaluate("2*pi") - 6.283185307) < 1e-6, true);
eq("modulo", q.evaluate("10%3"), 1);
eq("lone number is not an answer", q.evaluate("42"), null);
eq("words are not maths", q.evaluate("firefox"), null);
eq("unbalanced", q.evaluate("(2+3"), null);
eq("divide by zero", q.evaluate("1/0"), null);
eq("trailing junk", q.evaluate("2+3abc"), null);
eq("code is never run", q.evaluate("process.exit()"), null);
eq("constructor is not a function", q.evaluate("constructor(1)"), null);
eq("too long", q.evaluate("1+".repeat(60) + "1"), null);
eq("km to mi", q.convert("5 km in mi"), "5 km = 3.106856 mi");
eq("c to f", q.convert("100 c to f"), "100 c = 212 f");
eq("f to c", q.convert("32f in c"), "32 f = 0 c");
eq("gb to mib", q.convert("1 gib in mib"), "1 gib = 1024 mib");
eq("mixed groups refused", q.convert("5 kg in km"), null);
eq("unknown unit refused", q.convert("5 foo in km"), null);
eq("answer math", q.answer("6*7"), "6*7 = 42");
eq("answer none", q.answer("terminal"), "");
eq("actions dark", q.actions("dark").map(a => a.key), ["theme:dark"]);
eq("actions accent", q.actions("accent rose").map(a => a.key), ["accent:rose"]);
eq("actions need two letters", q.actions("d"), []);
eq("actions apps", q.actions("get apps").map(a => a.key), ["apps"]);
eq("actions none", q.actions("zzzz"), []);
process.exit(fails ? 1 : 0);
JS
