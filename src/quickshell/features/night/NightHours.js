.pragma library
// The light of each hour: the sun's colour (or the accent's, at night), the top of the sky and its foot. `h` is an hour
// of a day whose sun rises at UP and sets at DOWN; `hour` turns a real one, with its own sunrise and sunset, into that.
var UP = 6.5, DOWN = 17.9;
function mix(a, b, k) { return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k]; }
function keyed(list, h) {
    for (var i = 1; i < list.length - 1 && list[i][0] <= h; i++);
    var a = list[i - 1], b = list[i];
    return mix(a[1], b[1], Math.max(0, Math.min(1, (h - a[0]) / (b[0] - a[0]))));
}
function dim(c, k) { return [c[0] * k, c[1] * k, c[2] * k]; }
function light(h, acc) { return keyed([[0, acc], [4.8, acc], [6, [1, .66, .48]], [8, [1, .88, .70]], [12, [.92, .97, 1]], [16, [1, .90, .70]], [18, [1, .58, .38]], [19.4, [.86, .52, .66]], [20.6, acc], [24, acc]], h); }
function top(h) { return keyed([[0, [.016, .022, .040]], [4.8, [.03, .04, .08]], [6.2, [.16, .20, .36]], [8, [.13, .34, .58]], [12, [.10, .34, .62]], [16, [.14, .32, .55]], [18, [.13, .13, .28]], [19.4, [.04, .05, .11]], [21, [.016, .022, .040]], [24, [.016, .022, .040]]], h); }
function low(h, acc) { return keyed([[0, dim(acc, .15)], [4.8, dim(acc, .22)], [6.2, [.86, .52, .40]], [8, [.56, .72, .82]], [12, [.48, .70, .86]], [16, [.66, .70, .70]], [18, [.92, .45, .28]], [19.4, [.34, .18, .28]], [21, dim(acc, .16)], [24, dim(acc, .15)]], h); }
function isDay(h) { return h >= UP && h <= DOWN; }
// how far the sun is along the day, or the moon along the night
function along(h) { return isDay(h) ? (h - UP) / (DOWN - UP) : ((h - DOWN + 24) % 24) / (24 - DOWN + UP); }
function hour(h, up, down) {
    if (!(up >= 0) || !(down > up)) return h;
    if (h >= up && h <= down) return UP + (h - up) / (down - up) * (DOWN - UP);
    return (DOWN + ((h - down + 24) % 24) / (24 - down + up) * (24 - DOWN + UP)) % 24;
}
