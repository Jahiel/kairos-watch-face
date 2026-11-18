import Toybox.Lang;

// Slot type -> native complication. Devices below API 4.2 compile the (:noComplications) variant (see monkey.jungle).
module Comp {
    (:complications)
    function open(type as Number) as Boolean {
        var t = null;
        switch (type) {
            case Cfg.DATE: t = Toybox.Complications.COMPLICATION_TYPE_CALENDAR_EVENTS; break;
            case Cfg.BATTERY:
            case Cfg.BATTERY_DAYS: t = Toybox.Complications.COMPLICATION_TYPE_BATTERY; break;
            case Cfg.STEPS:
            case Cfg.DISTANCE: t = Toybox.Complications.COMPLICATION_TYPE_STEPS; break;
            case Cfg.HEART_RATE: t = Toybox.Complications.COMPLICATION_TYPE_HEART_RATE; break;
            case Cfg.BODY_BATTERY: t = Toybox.Complications.COMPLICATION_TYPE_BODY_BATTERY; break;
            case Cfg.STRESS: t = Toybox.Complications.COMPLICATION_TYPE_STRESS; break;
            case Cfg.CALORIES: t = Toybox.Complications.COMPLICATION_TYPE_CALORIES; break;
            case Cfg.FLOORS: t = Toybox.Complications.COMPLICATION_TYPE_FLOORS_CLIMBED; break;
            case Cfg.ACTIVE_MINUTES: t = Toybox.Complications.COMPLICATION_TYPE_INTENSITY_MINUTES; break;
            case Cfg.WEATHER: t = Toybox.Complications.COMPLICATION_TYPE_CURRENT_WEATHER; break;
            case Cfg.SUN: t = Toybox.Complications.COMPLICATION_TYPE_SUNRISE; break;
            case Cfg.NOTIFICATIONS: t = Toybox.Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT; break;
            case Cfg.ALTITUDE: t = Toybox.Complications.COMPLICATION_TYPE_ALTITUDE; break;
            case Cfg.HIGH_LOW: t = Toybox.Complications.COMPLICATION_TYPE_HIGH_LOW_TEMPERATURE; break;
            case Cfg.PRECIPITATION: t = Toybox.Complications.COMPLICATION_TYPE_FORECAST_WEATHER_1DAY; break;
            case Cfg.UV_INDEX: t = Toybox.Complications.COMPLICATION_TYPE_CURRENT_WEATHER; break;
        }
        if (t == null || !(Toybox has :Complications)) {
            return false;
        }
        try {
            Toybox.Complications.exitTo(new Toybox.Complications.Id(t as Toybox.Complications.Type));
            return true;
        } catch (e instanceof Lang.Exception) {
            // Complication not published on this device.
            return false;
        }
    }

    (:noComplications)
    function open(type as Number) as Boolean {
        return false;
    }
}
