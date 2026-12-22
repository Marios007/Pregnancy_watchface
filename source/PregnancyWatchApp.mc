import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

//! app version, shown in the settings menu and on the about page - update with every release
//! (and enter the same number when uploading to the Connect IQ store)
const APP_VERSION = "1.0.1";

class PregnancyWatchApp extends Application.AppBase {

    private var _view as PregnancyWatchView?;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        $.syncDates();
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new PregnancyWatchView();
        _view = view;
        return [view, new PregnancyWatchDelegate(view)];
    }

    //! On-device settings ("Customize" in the watch face picker):
    //! opens the guided setup wizard as long as no date has been set yet,
    //! otherwise the full settings menu
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        if ($.isDemo() && !$.isBorn()) {
            var flow = new SetupFlow(true);
            return [flow.createStartMenu(), new SetupStartDelegate(flow)];
        }
        return [new SettingsMenu(), new SettingsMenuDelegate()];
    }

    //! called after on-device settings were edited
    function notifySettingsChanged() as Void {
        var view = _view;
        if (view != null) {
            view.invalidate();
        }
        WatchUi.requestUpdate();
    }

    //! settings changed in the Connect IQ app on the phone
    function onSettingsChanged() as Void {
        $.syncDates();
        notifySettingsChanged();
    }
}
