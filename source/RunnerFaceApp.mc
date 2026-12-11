import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RunnerFaceApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() {
        return [ new RunnerFaceView() ];
    }

    // Se llama cuando el usuario cambia los ajustes desde Garmin Connect
    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
