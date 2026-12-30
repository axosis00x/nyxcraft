.pragma library

// Arithmetic for the launcher. A small parser rather than eval, so typed text
// is never run as code.

var CONSTANTS = { pi: Math.PI, "π": Math.PI, e: Math.E, deg: Math.PI / 180 };
var FUNCTIONS = {
    sqrt: Math.sqrt, "√": Math.sqrt, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil,
    sin: Math.sin, cos: Math.cos, tan: Math.tan, ln: Math.log, log: Math.log10, exp: Math.exp
};
var MAX_LENGTH = 200;

function tokenize(text) {
    var pattern = /\s*(?:((?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?)|(\*\*|[-+*\/%^()])|([a-zπ]+|√))/iy;
    var tokens = [];
    while (pattern.lastIndex < text.length) {
        var match = pattern.exec(text);
        if (!match)
            return null;
        if (match[1] !== undefined)
            tokens.push(Number(match[1]));
        else
            tokens.push(match[2] === "**" ? "^" : (match[2] || match[3].toLowerCase()));
    }
    return tokens;
}

// Each level returns { value, percent }: "10%" on its own is 0.1, but added to
// or taken from a number it means that share of the number.
function parse(tokens) {
    var at = 0;

    function sum() {
        var left = product();
        while (tokens[at] === "+" || tokens[at] === "-") {
            var sign = tokens[at++] === "+" ? 1 : -1;
            var right = product();
            left = { value: left.value + sign * (right.percent ? left.value * right.value : right.value) };
        }
        return left;
    }

    function product() {
        var left = unary();
        for (;;) {
            var token = tokens[at];
            if (token === "*" || token === "/") {
                at++;
                var right = unary().value;
                left = { value: token === "*" ? left.value * right : left.value / right };
            } else if (token === "%" && startsValue(tokens[at + 1])) {
                at++;
                left = { value: left.value % unary().value };
            } else if (startsValue(token)) {
                left = { value: left.value * power().value };
            } else {
                return left;
            }
        }
    }

    function unary() {
        if (tokens[at] === "-") {
            at++;
            var inner = unary();
            return { value: -inner.value, percent: inner.percent };
        }
        if (tokens[at] === "+")
            at++;
        return power();
    }

    function power() {
        var base = atom();
        if (tokens[at] === "^") {
            at++;
            base = { value: Math.pow(base.value, unary().value) };
        }
        if (tokens[at] === "%" && !startsValue(tokens[at + 1])) {
            at++;
            return { value: base.value / 100, percent: true };
        }
        return base;
    }

    function atom() {
        var token = tokens[at++];
        if (typeof token === "number")
            return { value: token };
        if (token === "(") {
            var inner = sum();
            // The last brackets may still be missing while typing.
            if (tokens[at] === ")")
                at++;
            else if (at < tokens.length)
                throw "bracket";
            return { value: inner.value };
        }
        if (CONSTANTS.hasOwnProperty(token))
            return { value: CONSTANTS[token] };
        if (FUNCTIONS.hasOwnProperty(token))
            return { value: FUNCTIONS[token](atom().value) };
        throw "token";
    }

    var result = sum();
    if (at < tokens.length)
        throw "rest";
    return result.value;
}

function startsValue(token) {
    return typeof token === "number" || token === "(" || CONSTANTS.hasOwnProperty(token) || FUNCTIONS.hasOwnProperty(token);
}

// The result as text, or "" when the text isn't a calculation. A leading "="
// forces one, otherwise it needs a digit and something to work out.
function evaluate(text) {
    var forced = text.startsWith("=");
    if (text.length > MAX_LENGTH || !/[\dπ]|pi/i.test(text))
        return "";
    if (!forced && !/[-+*\/%^(√×÷−]|[a-z]{2,}\s*\d|\d\s*(pi|π)/i.test(text))
        return "";
    var tokens = tokenize(text.replace(/^=/, "").replace(/(\d),(?=\d{3}(?!\d))/g, "$1").replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-").trim());
    if (!tokens || tokens.length < 2 && !forced)
        return "";
    try {
        var value = parse(tokens);
        // Twelve digits hide rounding noise such as 0.1 + 0.2.
        return isFinite(value) ? String(Number(value.toPrecision(12)) || 0) : "";
    } catch (error) {
        return "";
    }
}
