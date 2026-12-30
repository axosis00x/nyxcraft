.pragma library

function overlaps(a, b, gap) {
    return a.x < b.x + b.width + gap - 0.5 && b.x < a.x + a.width + gap - 0.5 && a.y < b.y + b.height + gap - 0.5 && b.y < a.y + a.height + gap - 0.5;
}

// The free spot nearest to `want` (a rect) inside `bounds` that keeps `gap` to
// every rect in `taken`. The nearest free point always lies on the wanted
// coordinate or against a neighbour's edge on each axis, so trying those
// combinations is exact. Returns `want`, clamped, if nothing is free.
function settle(want, taken, bounds, gap) {
    var clamp = (v, lo, hi) => Math.max(lo, Math.min(v, Math.max(lo, hi)));
    var right = bounds.x + bounds.width - want.width, bottom = bounds.y + bounds.height - want.height;
    var home = {
        x: clamp(want.x, bounds.x, right),
        y: clamp(want.y, bounds.y, bottom),
        width: want.width,
        height: want.height
    };
    var xs = [home.x], ys = [home.y];
    taken.forEach(t => {
        xs.push(t.x - want.width - gap, t.x + t.width + gap);
        ys.push(t.y - want.height - gap, t.y + t.height + gap);
    });
    var best = null, bestDistance = Infinity;
    xs.forEach(x => {
        ys.forEach(y => {
            if (x < bounds.x || x > right || y < bounds.y || y > bottom)
                return;
            var spot = {
                x: x,
                y: y,
                width: want.width,
                height: want.height
            };
            var distance = (x - want.x) * (x - want.x) + (y - want.y) * (y - want.y);
            if (distance < bestDistance && !taken.some(t => overlaps(spot, t, gap))) {
                best = spot;
                bestDistance = distance;
            }
        });
    });
    return best || home;
}
