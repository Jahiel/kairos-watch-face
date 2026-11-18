import Toybox.Lang;

// Pure formatting helpers (no device APIs), covered by Tests.mc.
module Fmt {
    // Weather.CONDITION_* (index) -> icon category: 0 sun, 1 partly, 2 cloud, 3 rain, 4 snow, 5 storm, 6 fog/wind.
    const WEATHER_MAP = "012346546643533344442400333356635646566605544344434412";

    function time(hour as Number, min as Number, is24 as Boolean) as String {
        if (is24) {
            return hour.format("%02d") + ":" + min.format("%02d");
        }
        var h = hour % 12;
        return (h == 0 ? 12 : h).toString() + ":" + min.format("%02d");
    }

    function count(n as Number) as String {
        return n < 100000 ? n.toString() : (n / 1000).toString() + "k";
    }

    function percent(p as Numeric) as String {
        return round(p).toString() + "%";
    }

    function distance(cm as Number, metric as Boolean) as String {
        var v = cm.toFloat() / (metric ? 100000.0 : 160934.4);
        return (v < 10 ? v.format("%.2f") : v.format("%.1f")) + (metric ? "km" : "mi");
    }

    function altitude(meters as Numeric, metric as Boolean) as String {
        return metric ? round(meters).toString() + "m" : round(meters * 3.28084).toString() + "ft";
    }

    function temperature(celsius as Numeric, metric as Boolean) as String {
        var v = metric ? celsius.toFloat() : celsius.toFloat() * 9 / 5 + 32;
        return round(v).toString() + "°";
    }

    function highLow(high as Numeric, low as Numeric, metric as Boolean) as String {
        var t = temperature(high, metric);
        return t.substring(0, t.length() - 1) + "/" + temperature(low, metric);
    }

    function batteryDays(days as Numeric) as String {
        return days >= 1 ? days.toNumber().toString() + "d" : (days * 24).toNumber().toString() + "h";
    }

    // Upper-cased "DOW DD MON" from the device-localized Gregorian strings, without abbreviation dots.
    function dateLine(dow as String, day as Number, month as String) as String {
        return strip(dow) + " " + day.toString() + " " + strip(month);
    }

    function strip(s as String) as String {
        var out = "";
        var chars = s.toUpper().toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            if (chars[i] != '.') {
                out += chars[i].toString();
            }
        }
        return out;
    }

    // "RRGGBB" or "#RRGGBB" -> color, anything else -> null.
    function hexColor(s as String?) as Number? {
        if (s == null) {
            return null;
        }
        var chars = s.toUpper().toCharArray();
        var start = (chars.size() == 7 && chars[0] == '#') ? 1 : 0;
        if (chars.size() - start != 6) {
            return null;
        }
        var v = 0;
        for (var i = start; i < chars.size(); i++) {
            var c = chars[i].toNumber();
            var d = (c >= 48 && c <= 57) ? c - 48 : (c >= 65 && c <= 70) ? c - 55 : -1;
            if (d < 0) {
                return null;
            }
            v = v * 16 + d;
        }
        return v;
    }

    function weatherCategory(condition as Number) as Number {
        if (condition < 0 || condition >= WEATHER_MAP.length()) {
            return 2;
        }
        return WEATHER_MAP.toCharArray()[condition].toNumber() - '0'.toNumber();
    }

    // Burn-in shift for minute-of-day m: a 9-position cycle on a 3x3 grid of pitch amp. Every step (including the
    // wrap) moves on both axes, so with amp above the stroke width no digit pixel stays lit two minutes in a row.
    function clockShift(m as Number, amp as Number) as Array<Number> {
        var i = m % 9;
        var dx = [-1, 0, -1, 0, 1, 0, 1, -1, 1];
        var dy = [-1, 0, 1, -1, 0, 1, -1, 0, 1];
        return [dx[i] * amp, dy[i] * amp];
    }

    function ratio(value as Numeric?, goal as Numeric?) as Float {
        if (value == null || goal == null || goal <= 0) {
            return 0.0;
        }
        var r = value.toFloat() / goal.toFloat();
        return r > 1 ? 1.0 : (r < 0 ? 0.0 : r);
    }

    function round(v as Numeric) as Number {
        return (v >= 0 ? v + 0.5 : v - 0.5).toNumber();
    }
}
