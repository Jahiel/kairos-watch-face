import Toybox.Lang;
import Toybox.WatchUi;

class KairosDelegate extends WatchUi.WatchFaceDelegate {
    hidden var view as KairosView;

    function initialize(v as KairosView) {
        WatchFaceDelegate.initialize();
        view = v;
    }

    // Partial updates stop for the rest of the app life-cycle once the budget is exceeded.
    function onPowerBudgetExceeded(info as WatchFacePowerInfo) as Void {
        view.partialOk = false;
    }

    // Touch and hold on a slot opens the matching native complication (API 4.2+ touch devices).
    function onPress(evt as ClickEvent) as Boolean {
        var xy = evt.getCoordinates();
        return Comp.open(view.slotAt(xy[0], xy[1]));
    }
}
