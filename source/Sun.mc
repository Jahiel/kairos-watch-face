import Toybox.Lang;
import Toybox.Math;

// Sunrise equation (https://en.wikipedia.org/wiki/Sunrise_equation), accurate to ~2 min below the polar circles.
module Sun {
    const J2000_UNIX = 946728000.0d; // 2000-01-01 12:00 UTC
    const DAYS_1970_TO_2000 = 10957;
    const RAD = 0.017453292519943295d;

    // [sunriseUnix, sunsetUnix] for the given local calendar day (days since 1970-01-01),
    // or null on polar day/night. lon is east-positive.
    function riseSet(dayIndex as Number, lat as Double, lon as Double) as Array<Number>? {
        var js = (dayIndex - DAYS_1970_TO_2000).toDouble() - lon / 360.0d;
        var m = mod360(357.5291d + 0.98560028d * js) * RAD;
        var c = 1.9148d * Math.sin(m) + 0.02d * Math.sin(2 * m) + 0.0003d * Math.sin(3 * m);
        var l = mod360(m / RAD + c + 282.9372d) * RAD;
        var transit = js + 0.0053d * Math.sin(m) - 0.0069d * Math.sin(2 * l);
        var sinDecl = Math.sin(l) * Math.sin(23.4397d * RAD);
        var cosDecl = Math.cos(Math.asin(sinDecl));
        var phi = lat * RAD;
        var cosW = (Math.sin(-0.833d * RAD) - Math.sin(phi) * sinDecl) / (Math.cos(phi) * cosDecl);
        if (cosW > 1 || cosW < -1) {
            return null;
        }
        var half = Math.acos(cosW) / RAD / 360.0d;
        return [toUnix(transit - half), toUnix(transit + half)];
    }

    // Next sun event after `now`: [unixTime, isSunrise], or null on polar day/night.
    function next(now as Number, dayIndex as Number, lat as Double, lon as Double) as Array? {
        var today = riseSet(dayIndex, lat, lon);
        if (today == null) {
            return null;
        }
        if (now < today[0]) {
            return [today[0], true];
        }
        if (now < today[1]) {
            return [today[1], false];
        }
        var tomorrow = riseSet(dayIndex + 1, lat, lon);
        return tomorrow == null ? null : [tomorrow[0], true];
    }

    // Floor division, correct for negative timestamps.
    function dayIndex(localUnix as Number) as Number {
        var d = localUnix / 86400;
        return (localUnix < 0 && d * 86400 != localUnix) ? d - 1 : d;
    }

    function toUnix(daysSinceJ2000 as Double) as Number {
        return (J2000_UNIX + daysSinceJ2000 * 86400.0d + 0.5d).toLong().toNumber();
    }

    function mod360(x as Double) as Double {
        var t = (x / 360.0d).toLong().toDouble();
        if (t > x / 360.0d) {
            t -= 1;
        }
        return x - 360.0d * t;
    }
}
