import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

//! Fills the ring within one second: after start() the first picture begins, 20 more per second follow,
//! part() tells how far to draw. After that the timer is off, so it costs no battery.
class Sweep {

    private const LENGTH = 1000; // ms

    private var _timer as Timer.Timer = new Timer.Timer();
    private var _begin as Number?;
    private var _waiting as Boolean = false; // the first picture starts the timer: watch faces may not do it earlier

    function start() as Void {
        stop();
        _waiting = true;
        WatchUi.requestUpdate();
    }

    function stop() as Void {
        _timer.stop();
        _begin = null;
        _waiting = false;
    }

    function onTick() as Void {
        WatchUi.requestUpdate();
    }

    //! share of the way, 0 to 1: fast at first, gentle at the end
    function part() as Float {
        if (_waiting) {
            _waiting = false;
            _begin = System.getTimer();
            _timer.start(method(:onTick), 50, true);
        }
        if (_begin == null) {
            return 1.0;
        }
        var time = System.getTimer() - (_begin as Number);
        if (time < 0 || time >= LENGTH) {
            stop();
            return 1.0;
        }
        var rest = 1 - time.toFloat() / LENGTH;
        return 1 - rest * rest * rest;
    }
}
