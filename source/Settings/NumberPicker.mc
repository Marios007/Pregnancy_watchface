import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Picker for trimester start weeks
class NumberPicker extends WatchUi.Picker {

    public function initialize(key as String, start as Number, stop as Number, titleId as ResourceId) {
        var title = new WatchUi.Text({
            :text => titleId,
            :locX => WatchUi.LAYOUT_HALIGN_CENTER,
            :locY => WatchUi.LAYOUT_VALIGN_BOTTOM,
            :font => Graphics.FONT_SYSTEM_TINY,
            :color => Graphics.COLOR_WHITE
        });
        var current = $.propNum(key);
        var index = (current >= start && current <= stop) ? (current - start) : 0;
        Picker.initialize({
            :title => title,
            :pattern => [new $.NumberFactory(start, stop, 1, {:font => Graphics.FONT_NUMBER_MEDIUM})],
            :defaults => [index]
        });
    }

    public function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        Picker.onUpdate(dc);
    }
}

class NumberPickerDelegate extends WatchUi.PickerDelegate {

    private var _key as String;

    public function initialize(key as String) {
        PickerDelegate.initialize();
        _key = key;
    }

    public function onCancel() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }

    public function onAccept(values as Array) as Boolean {
        var val = values[0];
        if (val instanceof Number) {
            Properties.setValue(_key, val);
            (Application.getApp() as PregnancyWatchApp).notifySettingsChanged();
        }
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}
