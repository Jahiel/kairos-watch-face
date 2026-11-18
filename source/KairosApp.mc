import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class KairosApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
        Cfg.load();
    }

    function getInitialView() {
        var view = new KairosView();
        return [view, new KairosDelegate(view)];
    }

    // Phone (Garmin Connect / Connect IQ app) settings changed.
    function onSettingsChanged() as Void {
        Cfg.load();
        WatchUi.requestUpdate();
    }

    // On-watch settings from the system "Customize watch face" menu.
    function getSettingsView() {
        return [new Menu(), new MenuDelegate()];
    }
}
