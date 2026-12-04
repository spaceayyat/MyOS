// Quick answers for Constellation's search box: arithmetic, unit conversion and
// settings actions. No eval and no shell: input is parsed by hand and actions
// are names the launcher maps to fixed calls.

// ---- arithmetic --------------------------------------------------------------
function evaluate(text) {
    var s = String(text).toLowerCase().replace(/\s+/g, "").replace(/×/g, "*").replace(/÷/g, "/")
    if (s === "" || s.length > 80) return null
    var pos = 0
    var fail = false
    var funcs = { sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan,
                  log: Math.log10, ln: Math.log, abs: Math.abs, round: Math.round }
    function peek() { return s.charAt(pos) }
    function number() {
        var m = /^(\d+\.?\d*|\.\d+)(e[+-]?\d+)?/.exec(s.slice(pos))
        if (!m) { fail = true; return 0 }
        pos += m[0].length
        return parseFloat(m[0])
    }
    function primary() {
        var c = peek()
        if (c === "(") {
            pos++
            var v = sum()
            if (peek() !== ")") fail = true; else pos++
            return v
        }
        if (c === "-") { pos++; return -power() }
        if (c === "+") { pos++; return power() }
        var w = /^[a-z]+/.exec(s.slice(pos))
        if (w) {
            pos += w[0].length
            if (w[0] === "pi") return Math.PI
            if (w[0] === "e" && peek() !== "(") return Math.E
            if (funcs.hasOwnProperty(w[0]) && peek() === "(") {
                pos++
                var a = sum()
                if (peek() !== ")") fail = true; else pos++
                return funcs[w[0]](a)
            }
            fail = true
            return 0
        }
        return number()
    }
    function power() {
        var base = primary()
        if (peek() === "^") { pos++; return Math.pow(base, power()) }
        return base
    }
    function product() {
        var v = power()
        while (!fail && (peek() === "*" || peek() === "/" || peek() === "%")) {
            var op = s.charAt(pos++)
            var r = power()
            v = op === "*" ? v * r : op === "/" ? v / r : v % r
        }
        return v
    }
    function sum() {
        var v = product()
        while (!fail && (peek() === "+" || peek() === "-")) {
            var op = s.charAt(pos++)
            var r = product()
            v = op === "+" ? v + r : v - r
        }
        return v
    }
    var result = sum()
    if (fail || pos !== s.length || !isFinite(result)) return null
    // A lone number is not an answer worth showing.
    if (/^[+-]?(\d+\.?\d*|\.\d+)$/.test(s)) return null
    return result
}

function format(n) {
    if (Math.abs(n) >= 1e15 || (Math.abs(n) < 1e-6 && n !== 0)) return n.toExponential(6)
    return String(parseFloat(n.toPrecision(7)))
}

// ---- units ---------------------------------------------------------------------
// Each unit: a group and a factor to the group's base unit.
var units = {
    mm: ["len", 0.001], cm: ["len", 0.01], m: ["len", 1], km: ["len", 1000],
    in: ["len", 0.0254], ft: ["len", 0.3048], yd: ["len", 0.9144], mi: ["len", 1609.344],
    g: ["mass", 0.001], kg: ["mass", 1], oz: ["mass", 0.028349523125], lb: ["mass", 0.45359237],
    ml: ["vol", 0.001], l: ["vol", 1], gal: ["vol", 3.785411784], cup: ["vol", 0.2365882365],
    b: ["data", 1], kb: ["data", 1e3], mb: ["data", 1e6], gb: ["data", 1e9], tb: ["data", 1e12],
    kib: ["data", 1024], mib: ["data", 1048576], gib: ["data", 1073741824],
    s: ["time", 1], min: ["time", 60], h: ["time", 3600], d: ["time", 86400],
    kmh: ["speed", 1 / 3.6], mph: ["speed", 0.44704], ms: ["speed", 1]
}
function toCelsius(v, u) { return u === "c" ? v : u === "f" ? (v - 32) * 5 / 9 : v - 273.15 }
function fromCelsius(v, u) { return u === "c" ? v : u === "f" ? v * 9 / 5 + 32 : v + 273.15 }

// "5 km in mi", "20 c to f", "2.5gb in mib" -> "5 km = 3.10686 mi" or null
function convert(text) {
    var m = /^\s*(-?\d+\.?\d*|-?\.\d+)\s*([a-z]+)\s+(?:in|to|as)\s+([a-z]+)\s*$/i.exec(String(text))
    if (!m) return null
    var v = parseFloat(m[1]), from = m[2].toLowerCase(), to = m[3].toLowerCase()
    var temps = ["c", "f", "k"]
    var out
    if (temps.indexOf(from) >= 0 && temps.indexOf(to) >= 0) {
        out = fromCelsius(toCelsius(v, from), to)
    } else {
        if (!units.hasOwnProperty(from) || !units.hasOwnProperty(to)) return null
        if (units[from][0] !== units[to][0]) return null
        out = v * units[from][1] / units[to][1]
    }
    if (!isFinite(out)) return null
    return m[1] + " " + from + " = " + format(out) + " " + to
}

// ---- actions ---------------------------------------------------------------------
var accents = ["indigo", "lilac", "cyan", "rose", "amber"]
function allActions() {
    var list = [
        { key: "theme:dark", label: "Dark theme", words: "dark theme night mode" },
        { key: "theme:light", label: "Light theme", words: "light theme day mode" },
        { key: "nightlight", label: "Toggle night light", words: "night light warm screen filter" },
        { key: "keepawake", label: "Toggle keep awake", words: "keep awake caffeine stay on no lock" },
        { key: "lock", label: "Lock the screen", words: "lock screen" },
        { key: "apps", label: "Get apps", words: "get apps install software download programs" },
        { key: "corners:round", label: "Round corners", words: "corners round" },
        { key: "corners:soft", label: "Soft corners", words: "corners soft" },
        { key: "corners:sharp", label: "Sharp corners", words: "corners sharp square" }
    ]
    accents.forEach(function (a) {
        list.push({ key: "accent:" + a, label: "Accent: " + a, words: "accent colour color " + a })
    })
    return list
}

// Actions whose words contain every word typed (at least two letters typed).
function actions(text) {
    var q = String(text).toLowerCase().trim()
    if (q.length < 2) return []
    var parts = q.split(/\s+/)
    return allActions().filter(function (a) {
        return parts.every(function (p) { return a.words.indexOf(p) !== -1 })
    }).slice(0, 6)
}

// The answer line for a query, or "".
function answer(text) {
    var c = convert(text)
    if (c) return c
    var n = evaluate(text)
    return n === null ? "" : String(text).trim() + " = " + format(n)
}
