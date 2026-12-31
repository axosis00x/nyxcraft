.pragma library

// The lists the portal hands to a share picker, as rows of
// { key, title, subtitle, icon, app }. `key` is what the portal expects back.

function rows(list, pattern, row) {
    var found = [];
    list.replace(pattern, (...match) => found.push(row(match)));
    return found;
}

function monitors(list) {
    return rows(list, /\d+:(.+?):-?\d+:-?\d+:(\d+):(\d+);/g, m => ({
                key: "screen:" + m[1],
                title: m[1],
                subtitle: m[2] + " × " + m[3],
                icon: "monitor",
                app: ""
            }));
}

function windows(list) {
    return rows(list, /(\d+)\[HC>\]([^]*?)\[HT>\]([^]*?)\[HE>\][^]*?\[HA>\]/g, m => ({
                key: "window:" + m[1],
                title: m[3] || m[2],
                subtitle: m[3] ? m[2] : "",
                icon: "",
                app: m[2]
            }));
}

function workspaces(list) {
    return rows(list, /(\d+)\[HN>\]\d+:([^]*?)\[HM>\]\d+:([^]*?)\[HE>\]/g, m => ({
                key: "workspace-id:" + m[1],
                title: "Workspace " + m[2],
                subtitle: m[3].replace(/^\d+:/, "on "),
                icon: "space_dashboard",
                app: ""
            }));
}
