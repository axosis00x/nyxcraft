.pragma library

// The installed fonts worth choosing from: one entry per family instead of one
// per weight, and none that only hold icons or emoji.
function families(installed) {
    var weight = /( (Thin|ExtraLight|ExLight|Light|Medium|SemiBold|ExtraBold|Black|Italic))+$/;
    var names = installed.map(name => name.replace(/ \[[^\]]*\]$/, ""));
    var known = new Set(names);
    return Array.from(known).filter(name => {
        if (/symbols|emoji|webdings|\.pcf$|^fixed$|csur/i.test(name))
            return false;
        // Nerd Fonts register a second, short name: "X NF" for "X Nerd Font".
        if (known.has(name.replace(/ NF([MP]?)$/, " Nerd Font")) && / NF[MP]?$/.test(name))
            return false;
        var plain = name.replace(weight, "");
        return plain === name || !known.has(plain);
    }).sort((a, b) => a.localeCompare(b));
}
