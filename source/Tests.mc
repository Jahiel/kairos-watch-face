import Toybox.Lang;
import Toybox.Test;

// Unit tests for pure logic. Compiled only with --unit-test; stripped from normal builds.
// Sun expectations come from a double-precision reference of the same equation (scripts/sun_reference.py),
// itself within ~3 min of published almanac times.

(:test)
function testTimeFormat(logger as Logger) as Boolean {
    Test.assertEqual(Fmt.time(7, 5, true), "07:05");
    Test.assertEqual(Fmt.time(0, 0, true), "00:00");
    Test.assertEqual(Fmt.time(23, 59, true), "23:59");
    Test.assertEqual(Fmt.time(0, 7, false), "12:07");
    Test.assertEqual(Fmt.time(12, 30, false), "12:30");
    Test.assertEqual(Fmt.time(13, 0, false), "1:00");
    return true;
}

(:test)
function testValueFormats(logger as Logger) as Boolean {
    Test.assertEqual(Fmt.count(12345), "12345");
    Test.assertEqual(Fmt.count(123456), "123k");
    Test.assertEqual(Fmt.percent(82.6), "83%");
    Test.assertEqual(Fmt.distance(842000, true), "8.42km");
    Test.assertEqual(Fmt.distance(1609344, false), "10.0mi");
    Test.assertEqual(Fmt.distance(321869, false), "2.00mi");
    Test.assertEqual(Fmt.altitude(1234.4, true), "1234m");
    Test.assertEqual(Fmt.altitude(1000, false), "3281ft");
    Test.assertEqual(Fmt.temperature(21.4, true), "21°");
    Test.assertEqual(Fmt.temperature(0, false), "32°");
    Test.assertEqual(Fmt.temperature(-3.6, true), "-4°");
    Test.assertEqual(Fmt.batteryDays(9.6), "9d");
    Test.assertEqual(Fmt.batteryDays(0.5), "12h");
    Test.assertEqual(Fmt.dateLine("mer.", 18, "nov."), "MER 18 NOV");
    return true;
}

(:test)
function testHexColor(logger as Logger) as Boolean {
    Test.assertEqual(Fmt.hexColor("FF5500") as Number, 0xFF5500);
    Test.assertEqual(Fmt.hexColor("#00aaff") as Number, 0x00AAFF);
    Test.assert(Fmt.hexColor("") == null);
    Test.assert(Fmt.hexColor(null) == null);
    Test.assert(Fmt.hexColor("12345") == null);
    Test.assert(Fmt.hexColor("XYZ123") == null);
    Test.assert(Fmt.hexColor("#1234567") == null);
    return true;
}

(:test)
function testWeatherCategory(logger as Logger) as Boolean {
    Test.assertEqual(Fmt.weatherCategory(0), 0);  // CLEAR
    Test.assertEqual(Fmt.weatherCategory(1), 1);  // PARTLY_CLOUDY
    Test.assertEqual(Fmt.weatherCategory(3), 3);  // RAIN
    Test.assertEqual(Fmt.weatherCategory(4), 4);  // SNOW
    Test.assertEqual(Fmt.weatherCategory(6), 5);  // THUNDERSTORMS
    Test.assertEqual(Fmt.weatherCategory(8), 6);  // FOG
    Test.assertEqual(Fmt.weatherCategory(53), 2); // UNKNOWN
    Test.assertEqual(Fmt.weatherCategory(99), 2); // out of range
    return true;
}

(:test)
function testClockShiftStaysInBounds(logger as Logger) as Boolean {
    var prev = Fmt.clockShift(59, 3);
    for (var m = 0; m < 60; m++) {
        var o = Fmt.clockShift(m, 3);
        Test.assert(o[0] >= -3 && o[0] <= 3 && o[1] >= -3 && o[1] <= 3);
        Test.assert(o[0] != prev[0] || o[1] != prev[1]);
        prev = o;
    }
    return true;
}

(:test)
function testRatio(logger as Logger) as Boolean {
    Test.assertEqual(Fmt.ratio(5000, 10000), 0.5);
    Test.assertEqual(Fmt.ratio(15000, 10000), 1.0);
    Test.assertEqual(Fmt.ratio(10, 0), 0.0);
    Test.assertEqual(Fmt.ratio(null, 100), 0.0);
    return true;
}

(:test)
function testSettingsClamp(logger as Logger) as Boolean {
    Test.assertEqual(Cfg.clamp(3, 0, 5), 3);
    Test.assertEqual(Cfg.clamp(5, 1, 5), 1);
    Test.assertEqual(Cfg.clamp(-1, 2, 5), 2);
    Test.assertEqual(Cfg.clamp("3", 4, 5), 4);
    Test.assertEqual(Cfg.clamp(null, 0, 5), 0);
    return true;
}

function near(actual as Number, expected as Number, tolerance as Number) as Boolean {
    var d = actual - expected;
    return d <= tolerance && d >= -tolerance;
}

(:test)
function testSunriseSunset(logger as Logger) as Boolean {
    // Paris 2024-06-21: 03:46:59 / 19:57:49 UTC
    var r = Sun.riseSet(19895, 48.8566d, 2.3522d);
    Test.assert(r != null && near(r[0], 1718941619, 60) && near(r[1], 1718999869, 60));
    // New York 2024-12-21: 12:16:48 / 21:31:50 UTC
    r = Sun.riseSet(20078, 40.7128d, -74.006d);
    Test.assert(r != null && near(r[0], 1734783408, 60) && near(r[1], 1734816710, 60));
    // Sydney 2024-03-20 local: 19:58:11 UTC (previous day) / 08:07:11 UTC
    r = Sun.riseSet(19802, -33.8688d, 151.2093d);
    Test.assert(r != null && near(r[0], 1710878291, 60) && near(r[1], 1710922031, 60));
    // Longyearbyen midsummer: midnight sun
    Test.assert(Sun.riseSet(19895, 78.22d, 15.65d) == null);
    return true;
}

(:test)
function testNextSunEvent(logger as Logger) as Boolean {
    var r = Sun.riseSet(19895, 48.8566d, 2.3522d) as Array<Number>;
    var e = Sun.next(r[0] - 60, 19895, 48.8566d, 2.3522d) as Array;
    Test.assert((e[0] as Number) == r[0] && (e[1] as Boolean));
    e = Sun.next(r[0] + 60, 19895, 48.8566d, 2.3522d) as Array;
    Test.assert((e[0] as Number) == r[1] && !(e[1] as Boolean));
    e = Sun.next(r[1] + 60, 19895, 48.8566d, 2.3522d) as Array;
    var t = e[0] as Number;
    Test.assert((e[1] as Boolean) && t - r[0] > 86000 && t - r[0] < 86800);
    return true;
}

(:test)
function testDayIndex(logger as Logger) as Boolean {
    Test.assertEqual(Sun.dayIndex(0), 0);
    Test.assertEqual(Sun.dayIndex(86399), 0);
    Test.assertEqual(Sun.dayIndex(86400), 1);
    Test.assertEqual(Sun.dayIndex(-1), -1);
    return true;
}
