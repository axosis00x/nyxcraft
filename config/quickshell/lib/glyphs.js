.pragma library

// The pictures of the dot display in the control center. Each one gives a dot
// its brightness (0..1) from its distance to the middle dot and the time t,
// which counts 1 for every 70 ms. Round shapes end in half-lit dots, which makes
// their edges look smooth.

var names = ["Ripple", "Radar", "Rain", "Heart", "Clock", "Name", "Sand timer"];

var digits = [
    ["111", "101", "101", "101", "111"],
    ["010", "110", "010", "010", "111"],
    ["111", "001", "111", "100", "111"],
    ["111", "001", "111", "001", "111"],
    ["101", "101", "111", "001", "001"],
    ["111", "100", "111", "001", "111"],
    ["111", "100", "111", "101", "111"],
    ["111", "001", "001", "001", "001"],
    ["111", "101", "111", "101", "111"],
    ["111", "101", "111", "001", "111"]
];

// Letters, 5 dots tall: a number for each column, the lowest bit is the top dot.
var letters = {
    "A": [30, 5, 5, 30], "B": [31, 21, 21, 10], "C": [14, 17, 17, 17], "D": [31, 17, 17, 14],
    "E": [31, 21, 21, 17], "F": [31, 5, 5, 1], "G": [14, 17, 21, 29], "H": [31, 4, 4, 31],
    "I": [17, 31, 17], "J": [8, 16, 17, 15], "K": [31, 4, 10, 17], "L": [31, 16, 16, 16],
    "M": [31, 2, 4, 2, 31], "N": [31, 2, 4, 31], "O": [14, 17, 17, 14], "P": [31, 5, 5, 2],
    "Q": [14, 17, 9, 22], "R": [31, 5, 13, 18], "S": [18, 21, 21, 9], "T": [1, 1, 31, 1, 1],
    "U": [15, 16, 16, 15], "V": [7, 8, 16, 8, 7], "W": [31, 8, 4, 8, 31], "X": [27, 4, 4, 27],
    "Y": [1, 2, 28, 2, 1], "Z": [25, 21, 21, 19], "-": [4, 4, 4], "_": [16, 16, 16]
};

function textColumns(text) {
    var out = [];
    String(text).toUpperCase().split("").forEach(ch => {
        if (digits[ch])
            out.push(...[0, 1, 2].map(x => digits[ch].reduce((column, row, y) => column | (row.charAt(x) << y), 0)));
        else
            out.push(...(letters[ch] || [0, 0]));
        out.push(0);
    });
    return out;
}

function clamp(v) {
    return Math.max(0, Math.min(1, v));
}

function hash(n) {
    var s = Math.sin(n * 127.1 + 311.7) * 43758.5453;
    return s - Math.floor(s);
}

function ripple(x, y, t) {
    var r = Math.hypot(x, y);
    var wave = 0.5 + 0.5 * Math.cos(r * 1.05 - t * 0.3);
    return wave * wave * wave * (1 - r / 10);
}

function radar(x, y, t) {
    var r = Math.hypot(x, y);
    if (r < 0.5)
        return 1;
    var turn = 2 * Math.PI;
    var behind = (((t * 0.1 - Math.atan2(y, x)) % turn) + turn) % turn;
    // The sweep starts softly, and lights two echoes that fade slowly.
    var sweep = Math.exp(-behind * 1.5) * 0.85 + Math.exp(-(turn - behind) * 9) * 0.85;
    var echo = (x === 3 && y === -2) || (x === -2 && y === 3) ? Math.exp(-behind * 0.45) : 0;
    var ring = clamp(1 - Math.abs(r - 6) * 1.6) * 0.22;
    return Math.max(sweep, echo, ring);
}

function rain(x, y, t) {
    var near = hash(x + 9);
    var length = 3 + 3 * near;
    var head = (t * (0.22 + 0.3 * near) + hash(x + 40) * 30) % (16 + length) - 7;
    var above = head - y;
    return above < 0 ? clamp(1 + above) : clamp(1 - above / length) * (0.5 + 0.5 * near);
}

// Two circles on a point: how far a dot is inside (above 0) or outside.
function heartDepth(x, y) {
    x = Math.abs(x);
    var lobe = 2.75 - Math.hypot(x - 2.45, y + 1.7);
    var point = y > -1.7 ? (4.9 - y - x * 1.12) / 1.5 : -9;
    return Math.max(lobe, Math.min(point, y + 1.7));
}

function heart(x, y, t) {
    var p = t % 17;
    var beat = Math.exp(-p * 0.55) + (p > 4 ? 0.6 * Math.exp(-(p - 4) * 0.55) : 0);
    var size = 0.92 + 0.18 * beat;
    var wave = Math.hypot(x, y) - 3 - p * 0.45;
    return Math.max(clamp(heartDepth(x / size, y / size) * size + 0.5) * (0.72 + 0.28 * Math.min(1, beat)), Math.exp(-wave * wave) * 0.4 * clamp(1 - p / 9));
}

function digit(value, x, y) {
    return x >= 0 && x < 3 && y >= 0 && y < 5 && digits[value][y].charAt(x) === "1";
}

// Hours above minutes, with the seconds pulsing on both sides.
function clock(x, y, t, now) {
    if (y === 0)
        return Math.abs(x) === 5 ? 0.7 * Math.pow(Math.cos(now.getMilliseconds() / 1000 * Math.PI), 2) : 0;
    var value = y < 0 ? now.getHours() : now.getMinutes();
    var row = y < 0 ? y + 5 : y - 1;
    var lit = digit(Math.floor(value / 10), x + 3, row) || digit(value % 10, x - 1, row);
    return lit ? (y < 0 ? 1 : 0.65) : 0;
}

function name(x, y, t, now, columns) {
    if (Math.abs(y) > 2)
        return 0;
    var column = columns[Math.floor(t * 0.36) % (columns.length + 13) - 7 + x] || 0;
    return (column >> (y + 2)) & 1;
}

// Half the width of the sand in each row, counted from the neck.
var sandWidth = [0, 1, 2, 3, 3];

// The order in which grains fill a bulb, keyed by "x,row".
function grainOrder(weight) {
    var cells = [];
    for (var row = 1; row <= 4; row++) {
        for (var x = -sandWidth[row]; x <= sandWidth[row]; x++)
            cells.push({ key: x + "," + row, weight: weight(Math.abs(x), row) + x * 0.01 });
    }
    cells.sort((a, b) => a.weight - b.weight);
    var order = {};
    cells.forEach((cell, i) => order[cell.key] = i);
    return order;
}

// The upper bulb empties from the middle; below, the sand piles up there.
var upper = grainOrder((x, row) => row * 2 - x);
var lower = grainOrder((x, row) => (4 - row) * 2 + x);
var grains = Object.keys(upper).length;

function sandTimer(x, y, t) {
    var cycle = t % 170;
    var done = clamp(cycle / 150);
    // Empty: turn it over, which is where the next round starts.
    if (cycle > 153) {
        var turn = clamp((cycle - 153) / 15);
        var angle = Math.PI * turn * turn * (3 - 2 * turn);
        var rx = Math.round(x * Math.cos(angle) + y * Math.sin(angle));
        y = Math.round(y * Math.cos(angle) - x * Math.sin(angle));
        x = rx;
    }
    var row = Math.abs(y), side = Math.abs(x);
    if (row > 5 || side > 4)
        return 0;
    if (row === 5)
        return 0.45;
    if (side > sandWidth[row])
        return side === sandWidth[row] + 1 ? 0.3 : 0;
    var sand = 0;
    if (y < 0)
        sand = clamp(grains * (1 - done) - upper[x + "," + row]);
    else if (y > 0)
        sand = clamp(grains * done - lower[x + "," + row]);
    var falling = x === 0 && y >= 0 && done < 1 ? Math.pow(0.5 + 0.5 * Math.cos((y - t * 0.45) * 2.1), 2) : 0;
    return Math.max(sand * 0.9, falling);
}

var pictures = [ripple, radar, rain, heart, clock, name, sandTimer];
