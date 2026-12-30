.pragma library

function escapeHtml(text) {
    return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

// Escaped text with the characters at the given indices in bold color.
function mark(text, indices, color) {
    var marked = new Set(indices);
    var out = "";
    for (var i = 0; i < text.length;) {
        var on = marked.has(i);
        var end = i;
        while (end < text.length && marked.has(end) === on)
            end++;
        var part = escapeHtml(text.slice(i, end));
        out += on ? "<font color=\"" + color + "\"><b>" + part + "</b></font>" : part;
        i = end;
    }
    return out;
}

function range(start, length) {
    return Array.from({ length: length }, (_, i) => start + i);
}
