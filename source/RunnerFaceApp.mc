import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RunnerFaceApp extends Application.AppBase {

    private var _view = null;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() {
        _view = new RunnerFaceView();
        return [ _view ];
    }

    // Se llama cuando el usuario cambia los ajustes desde Garmin Connect
    function onSettingsChanged() as Void {
        if (_view != null) {
            _view.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
