import Toybox.Application;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// Optional weather source (setting "openMeteo", off by default): https://open-meteo.com, free, no API key.
// Runs as a background temporal event; the phone relays the request.
(:background)
module OpenMeteo {
    const URL = "https://api.open-meteo.com/v1/forecast";
    const PERIOD_S = 1800;
    // Older data falls back to Garmin's built-in weather.
    const MAX_AGE_S = 10800;
    const STORAGE_KEY = "om";

    typedef Forecast as Dictionary<String, Number or Float or Null>;

    // Trims a forecast response to {"t", "c", "hi", "lo", "p", "uv", "at"}, or null when malformed.
    function parse(data as Dictionary<String, Object?>, now as Number) as Forecast? {
        var cur = data["current"];
        var day = data["daily"];
        if (!(cur instanceof Dictionary) || !(day instanceof Dictionary)) {
            return null;
        }
        var c = cur as Dictionary<String, Object?>;
        var d = day as Dictionary<String, Object?>;
        var t = number(c["temperature_2m"]);
        var code = c["weather_code"];
        if (t == null || !(code instanceof Number)) {
            return null;
        }
        return {
            "t" => t, "c" => code, "at" => now,
            "hi" => first(d["temperature_2m_max"]), "lo" => first(d["temperature_2m_min"]),
            "p" => first(d["precipitation_probability_max"]), "uv" => first(d["uv_index_max"])
        } as Forecast;
    }

    function first(v as Object?) as Number or Float or Null {
        return (v instanceof Array && v.size() > 0) ? number(v[0] as Object?) : null;
    }

    // JSON numbers arrive as Number or Float; anything else (null, strings) is treated as missing.
    function number(v as Object?) as Number or Float or Null {
        if (v instanceof Number) {
            return v;
        }
        return v instanceof Float ? v : null;
    }

    // WMO weather interpretation code -> Fmt.weatherCategory() categories.
    function wmoCategory(code as Number) as Number {
        if (code == 0) {
            return 0;
        }
        if (code <= 2) {
            return 1;
        }
        if (code == 3) {
            return 2;
        }
        if (code == 45 || code == 48) {
            return 6;
        }
        if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
            return 4;
        }
        if (code >= 95) {
            return 5;
        }
        return (code >= 51 && code <= 82) ? 3 : 2;
    }

    // Starts or stops the background fetch to match the setting.
    function schedule(enabled as Boolean) as Void {
        if (!(Toybox has :Background)) {
            return;
        }
        if (enabled) {
            Background.registerForTemporalEvent(new Time.Duration(PERIOD_S));
        } else {
            Background.deleteTemporalEvent();
        }
    }
}

(:background)
class WeatherService extends System.ServiceDelegate {
    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        var loc = Storage.getValue("loc");
        if (!(loc instanceof Array) || loc.size() != 2) {
            Background.exit(null);
            return;
        }
        // Two decimals (~1 km) is enough for the model grid and sends less precise location data.
        Communications.makeWebRequest(OpenMeteo.URL, {
                "latitude" => (loc[0] as Float).format("%.2f"),
                "longitude" => (loc[1] as Float).format("%.2f"),
                "current" => "temperature_2m,weather_code",
                "daily" => "temperature_2m_max,temperature_2m_min,precipitation_probability_max,uv_index_max",
                "timezone" => "auto",
                "forecast_days" => "1"
            }, {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
            }, method(:onResponse));
    }

    function onResponse(code as Number, data as Dictionary or String or Null) as Void {
        var f = (code == 200 && data instanceof Dictionary)
            ? OpenMeteo.parse(data as Dictionary<String, Object?>, Time.now().value()) : null;
        Background.exit(f as Dictionary<PropertyKeyType, PropertyValueType>?);
    }
}
