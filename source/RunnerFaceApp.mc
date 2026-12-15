import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RunnerFaceApp extends Application.AppBase {

    private var _view as RunnerFaceView? = null;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var view = new RunnerFaceView();
        _view = view;
        return [ view ];
    }

    // Se llama cuando el usuario cambia los ajustes desde Garmin Connect
    function onSettingsChanged() as Void {
        var view = _view;
        if (view != null) {
            view.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
