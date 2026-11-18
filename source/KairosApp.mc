import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Also loaded by the background process (Open-Meteo fetch), so foreground-only work stays out of initialize().
(:background)
class KairosApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    (:typecheck(disableBackgroundCheck))
    function getInitialView() {
        Cfg.load();
        OpenMeteo.schedule(Cfg.openMeteo);
        var view = new KairosView();
        return [view, new KairosDelegate(view)];
    }

    // Phone (Garmin Connect / Connect IQ app) settings changed.
    (:typecheck(disableBackgroundCheck))
    function onSettingsChanged() as Void {
        Cfg.load();
        OpenMeteo.schedule(Cfg.openMeteo);
        WatchUi.requestUpdate();
    }

    // On-watch settings from the system "Customize watch face" menu.
    (:typecheck(disableBackgroundCheck))
    function getSettingsView() {
        return [new Menu(), new MenuDelegate()];
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new WeatherService()];
    }

    (:typecheck(disableBackgroundCheck))
    function onBackgroundData(data as PersistableType) as Void {
        if (data instanceof Dictionary) {
            Storage.setValue(OpenMeteo.STORAGE_KEY, data as Dictionary<Storage.KeyType, Storage.ValueType>);
            Data.openMeteoChanged();
            WatchUi.requestUpdate();
        }
    }
}
