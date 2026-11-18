import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// On-watch settings. List items cycle through their options on select; toggles flip a boolean property.
class Menu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => Rez.Strings.Settings});
        addList("theme", Rez.Strings.Theme);
        addList("ring", Rez.Strings.Ring);
        addList("units", Rez.Strings.Units);
        for (var i = 1; i <= Cfg.SLOTS; i++) {
            addList("slot" + i, Opts.slotLabels()[i - 1]);
        }
        addToggle("largeText", Rez.Strings.LargeText, Cfg.flag("largeText", false));
        addToggle("seconds", Rez.Strings.Seconds, Cfg.seconds);
        addToggle("status", Rez.Strings.StatusIcons, Cfg.status);
        addToggle("aodDate", Rez.Strings.AodDate, Cfg.aodDate);
        addToggle("openMeteo", Rez.Strings.OpenMeteo, Cfg.openMeteo);
    }

    hidden function addList(key as String, label as ResourceId) as Void {
        addItem(new WatchUi.MenuItem(label, Opts.name(key, Opts.current(key)), key, null));
    }

    hidden function addToggle(key as String, label as ResourceId, on as Boolean) as Void {
        addItem(new WatchUi.ToggleMenuItem(label, null, key, on, null));
    }
}

class MenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var key = item.getId() as String;
        if (item instanceof WatchUi.ToggleMenuItem) {
            Properties.setValue(key, item.isEnabled());
        } else {
            var next = (Opts.current(key) + 1) % Opts.list(key).size();
            Properties.setValue(key, next);
            item.setSubLabel(Opts.name(key, next));
        }
        Cfg.load();
        OpenMeteo.schedule(Cfg.openMeteo);
        Data.openMeteoChanged();
        WatchUi.requestUpdate();
    }
}

// Option labels per list property. Order must match settings.xml listEntry values.
module Opts {
    function current(key as String) as Number {
        return Cfg.option(key, 0, list(key).size());
    }

    function name(key as String, index as Number) as String {
        return WatchUi.loadResource(list(key)[index]) as String;
    }

    function list(key as String) as Array<ResourceId> {
        if (key.equals("theme")) {
            return [Rez.Strings.ThemeGlass, Rez.Strings.ThemeMidnight, Rez.Strings.ThemeEmber, Rez.Strings.ThemeMoss, Rez.Strings.ThemeSand, Rez.Strings.ThemePaper];
        }
        if (key.equals("units")) {
            return [Rez.Strings.UnitsDevice, Rez.Strings.UnitsMetric, Rez.Strings.UnitsImperial];
        }
        if (key.equals("ring")) {
            return [Rez.Strings.None, Rez.Strings.Steps, Rez.Strings.Battery, Rez.Strings.BodyBattery, Rez.Strings.ActiveMinutes, Rez.Strings.Floors];
        }
        return [Rez.Strings.None, Rez.Strings.Date, Rez.Strings.Battery, Rez.Strings.BatteryDays, Rez.Strings.Steps,
            Rez.Strings.HeartRate, Rez.Strings.BodyBattery, Rez.Strings.Stress, Rez.Strings.Calories, Rez.Strings.Floors,
            Rez.Strings.ActiveMinutes, Rez.Strings.Distance, Rez.Strings.Weather, Rez.Strings.Sun, Rez.Strings.Notifications, Rez.Strings.Altitude,
            Rez.Strings.HighLow, Rez.Strings.Precipitation, Rez.Strings.UvIndex];
    }

    function slotLabels() as Array<ResourceId> {
        return [Rez.Strings.Slot1, Rez.Strings.Slot2, Rez.Strings.Slot3, Rez.Strings.Slot4, Rez.Strings.Slot5, Rez.Strings.Slot6];
    }
}
