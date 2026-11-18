import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Lang;
import Toybox.Position;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;

// Slot values. Everything except heart rate is computed at most once per minute (see invalidate()).
module Data {
    const NO_VALUE = "--";

    var cache as Array<String?> = new Array<String?>[Cfg.SLOT_TYPES];
    // Icon variants decided while computing the weather and sun values.
    var weatherCategory as Number = 0;
    var sunrise as Boolean = true;
    var loc as Array<Double>? = null;
    var om as OpenMeteo.Forecast? = null;
    var omLoaded as Boolean = false;
    var ring as Float? = null;

    function openMeteoChanged() as Void {
        omLoaded = false;
        invalidate();
    }

    function invalidate() as Void {
        cache = new Array<String?>[Cfg.SLOT_TYPES];
        ring = null;
    }

    function text(type as Number) as String {
        if (type == Cfg.HEART_RATE) {
            return heartRate();
        }
        var v = cache[type];
        if (v == null) {
            v = compute(type);
            cache[type] = v;
        }
        return v;
    }

    // [weekday, day of month] for narrow slots.
    function dayParts() as Array<String> {
        var info = Time.Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        return [Fmt.strip(info.day_of_week as String), info.day.toString()];
    }

    function compute(type as Number) as String {
        var act = ActivityMonitor.getInfo();
        var ds = System.getDeviceSettings();
        var stats = System.getSystemStats();
        var metric = Cfg.metric(ds.distanceUnits);
        switch (type) {
            case Cfg.DATE: {
                var info = Time.Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
                return Fmt.dateLine(info.day_of_week as String, info.day, info.month as String);
            }
            case Cfg.BATTERY:
                return Fmt.percent(stats.battery);
            case Cfg.BATTERY_DAYS:
                return (stats has :batteryInDays) ? Fmt.batteryDays(stats.batteryInDays) : NO_VALUE;
            case Cfg.STEPS:
                return orDash(act.steps);
            case Cfg.BODY_BATTERY:
                return orDash(bodyBattery());
            case Cfg.STRESS:
                return orDash(stress());
            case Cfg.CALORIES:
                return orDash(act.calories);
            case Cfg.FLOORS:
                return (act has :floorsClimbed) ? orDash(act.floorsClimbed) : NO_VALUE;
            case Cfg.ACTIVE_MINUTES: {
                var week = (act has :activeMinutesWeek) ? act.activeMinutesWeek : null;
                return week != null ? orDash(week.total) : NO_VALUE;
            }
            case Cfg.DISTANCE: {
                var cm = act.distance;
                return cm != null ? Fmt.distance(cm, metric) : NO_VALUE;
            }
            case Cfg.WEATHER:
                return weather(Cfg.metric(ds.temperatureUnits));
            case Cfg.SUN:
                return sun(ds.is24Hour);
            case Cfg.NOTIFICATIONS:
                return ds.notificationCount.toString();
            case Cfg.HIGH_LOW:
            case Cfg.PRECIPITATION:
            case Cfg.UV_INDEX:
                return forecast(type, Cfg.metric(ds.temperatureUnits));
            case Cfg.ALTITUDE: {
                var m = altitude();
                return m != null ? Fmt.altitude(m, Cfg.metric(ds.elevationUnits)) : NO_VALUE;
            }
        }
        return "";
    }

    // Goal progress 0..1 for the configured ring, cached until invalidate().
    function ringRatio() as Float {
        var r = ring;
        if (r == null) {
            r = computeRing(Cfg.ring);
            ring = r;
        }
        return r;
    }

    function computeRing(kind as Number) as Float {
        var act = ActivityMonitor.getInfo();
        switch (kind) {
            case 1:
                return Fmt.ratio(act.steps, act.stepGoal);
            case 2:
                return Fmt.ratio(System.getSystemStats().battery, 100);
            case 3:
                return Fmt.ratio(bodyBattery(), 100);
            case 4: {
                var week = (act has :activeMinutesWeek) ? act.activeMinutesWeek : null;
                return week != null ? Fmt.ratio(week.total, act.activeMinutesWeekGoal) : 0.0;
            }
            case 5:
                return (act has :floorsClimbed) ? Fmt.ratio(act.floorsClimbed, act.floorsClimbedGoal) : 0.0;
        }
        return 0.0;
    }

    function orDash(v as Number?) as String {
        return v == null ? NO_VALUE : Fmt.count(v);
    }

    function heartRate() as String {
        var info = Activity.getActivityInfo();
        var hr = info != null ? info.currentHeartRate : null;
        if (hr == null && (ActivityMonitor has :getHeartRateHistory)) {
            var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
            if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                hr = sample.heartRate;
            }
        }
        return orDash(hr);
    }

    // Barometric elevation history first (it keeps updating between activities), then the last GPS altitude.
    function altitude() as Numeric? {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getElevationHistory)) {
            var m = newest(SensorHistory.getElevationHistory({:period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST}));
            if (m != null) {
                return m;
            }
        }
        var info = Activity.getActivityInfo();
        return info != null ? info.altitude : null;
    }

    function bodyBattery() as Number? {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
            return newest(SensorHistory.getBodyBatteryHistory({:period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST}));
        }
        return null;
    }

    function stress() as Number? {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getStressHistory)) {
            return newest(SensorHistory.getStressHistory({:period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST}));
        }
        return null;
    }

    function newest(it as SensorHistory.SensorHistoryIterator?) as Number? {
        var s = it != null ? it.next() : null;
        var v = s != null ? s.data : null;
        return v != null ? v.toNumber() : null;
    }

    // Fresh Open-Meteo data when that source is enabled, else null (built-in weather is used).
    function openMeteo() as OpenMeteo.Forecast? {
        if (!Cfg.openMeteo) {
            return null;
        }
        if (!omLoaded) {
            var v = Storage.getValue(OpenMeteo.STORAGE_KEY);
            om = v instanceof Dictionary ? v as OpenMeteo.Forecast : null;
            omLoaded = true;
        }
        var at = om != null ? om["at"] : null;
        return (at instanceof Number && Time.now().value() - at < OpenMeteo.MAX_AGE_S) ? om : null;
    }

    // Today's high/low, chance of precipitation or UV index: Open-Meteo when enabled and fresh, else Garmin weather.
    function forecast(type as Number, metric as Boolean) as String {
        var src = openMeteo();
        var cc = (src == null && (Toybox has :Weather)) ? Weather.getCurrentConditions() : null;
        if (src == null && cc == null) {
            return NO_VALUE;
        }
        if (type == Cfg.HIGH_LOW) {
            var hi = src != null ? src["hi"] : (cc as Weather.CurrentConditions).highTemperature;
            var lo = src != null ? src["lo"] : (cc as Weather.CurrentConditions).lowTemperature;
            return (hi != null && lo != null) ? Fmt.highLow(hi, lo, metric) : NO_VALUE;
        }
        if (type == Cfg.PRECIPITATION) {
            var p = src != null ? src["p"] : (cc as Weather.CurrentConditions).precipitationChance;
            return p != null ? Fmt.percent(p) : NO_VALUE;
        }
        var w = cc as Weather.CurrentConditions;
        var uv = src != null ? src["uv"] : ((w has :uvIndex) ? w.uvIndex : null);
        return uv != null ? Fmt.round(uv).toString() : NO_VALUE;
    }

    function weather(metric as Boolean) as String {
        var src = openMeteo();
        var t = src != null ? src["t"] : null;
        var code = src != null ? src["c"] : null;
        if (t != null && code instanceof Number) {
            weatherCategory = OpenMeteo.wmoCategory(code);
            return Fmt.temperature(t, metric);
        }
        if (!(Toybox has :Weather)) {
            return NO_VALUE;
        }
        var cc = Weather.getCurrentConditions();
        var temp = cc != null ? cc.temperature : null;
        if (cc == null || temp == null) {
            return NO_VALUE;
        }
        var cond = cc.condition;
        if (cond != null) {
            weatherCategory = Fmt.weatherCategory(cond);
        }
        return Fmt.temperature(temp, metric);
    }

    function sun(is24 as Boolean) as String {
        var pos = location();
        if (pos == null) {
            return NO_VALUE;
        }
        var now = Time.now().value();
        var day = Sun.dayIndex(now + System.getClockTime().timeZoneOffset);
        var ev = Sun.next(now, day, pos[0], pos[1]);
        if (ev == null) {
            return NO_VALUE;
        }
        sunrise = ev[1] as Boolean;
        var t = Time.Gregorian.info(new Time.Moment(ev[0] as Number), Time.FORMAT_SHORT);
        return Fmt.time(t.hour, t.min, is24);
    }

    // Last known [lat, lon] in degrees: current activity fix, then weather station, then the stored value.
    function location() as Array<Double>? {
        var info = Activity.getActivityInfo();
        var fix = info != null ? info.currentLocation : null;
        if (fix == null && (Toybox has :Weather)) {
            var cc = Weather.getCurrentConditions();
            fix = cc != null ? cc.observationLocationPosition : null;
        }
        var found = fix != null ? fix.toDegrees() : null;
        if (loc == null) {
            var stored = Storage.getValue("loc");
            if (stored instanceof Array && stored.size() == 2) {
                loc = [(stored[0] as Float).toDouble(), (stored[1] as Float).toDouble()];
            }
        }
        if (found != null && (found[0] != 0 || found[1] != 0)) {
            var lat = found[0].toFloat();
            var lon = found[1].toFloat();
            var known = loc;
            // Persisted so sunrise and Open-Meteo work after a restart without a fresh fix; flash write only on change.
            if (known == null || known[0].toFloat() != lat || known[1].toFloat() != lon) {
                Storage.setValue("loc", [lat, lon]);
            }
            loc = found;
        }
        return loc;
    }
}
