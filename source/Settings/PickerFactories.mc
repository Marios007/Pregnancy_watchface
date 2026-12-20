import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Factory for numeric picker columns (day, year, trimester week)
class NumberFactory extends WatchUi.PickerFactory {
    private var _start as Number;
    private var _stop as Number;
    private var _increment as Number;
    private var _formatString as String;
    private var _font as FontDefinition;

    public function initialize(start as Number, stop as Number, increment as Number, options as {
        :font as FontDefinition,
        :format as String
    }) {
        PickerFactory.initialize();
        _start = start;
        _stop = stop;
        _increment = increment;
        var format = options.get(:format);
        _formatString = (format != null) ? format : "%d";
        var font = options.get(:font);
        _font = (font != null) ? font : Graphics.FONT_NUMBER_MEDIUM;
    }

    public function getIndex(value as Number) as Number {
        return (value - _start) / _increment;
    }

    public function getDrawable(index as Number, selected as Boolean) as Drawable? {
        var value = getValue(index);
        var text = (value instanceof Number) ? value.format(_formatString) : "";
        return new WatchUi.Text({
            :text => text,
            :color => Graphics.COLOR_WHITE,
            :font => _font,
            :locX => WatchUi.LAYOUT_HALIGN_CENTER,
            :locY => WatchUi.LAYOUT_VALIGN_CENTER
        });
    }

    public function getValue(index as Number) as Object? {
        return _start + (index * _increment);
    }

    public function getSize() as Number {
        return (_stop - _start) / _increment + 1;
    }
}

//! Factory for string resource picker columns (month names)
class WordFactory extends WatchUi.PickerFactory {
    private var _words as Array<ResourceId>;
    private var _font as FontDefinition;

    public function initialize(words as Array<ResourceId>, options as {:font as FontDefinition}) {
        PickerFactory.initialize();
        _words = words;
        var font = options.get(:font);
        _font = (font != null) ? font : Graphics.FONT_SYSTEM_TINY;
    }

    public function getIndex(value as Object) as Number {
        for (var i = 0; i < _words.size(); i++) {
            if (_words[i].equals(value)) {
                return i;
            }
        }
        return 0;
    }

    public function getSize() as Number {
        return _words.size();
    }

    public function getValue(index as Number) as Object? {
        return _words[index];
    }

    public function getDrawable(index as Number, selected as Boolean) as Drawable? {
        return new WatchUi.Text({
            :text => _words[index],
            :color => Graphics.COLOR_WHITE,
            :font => _font,
            :locX => WatchUi.LAYOUT_HALIGN_CENTER,
            :locY => WatchUi.LAYOUT_VALIGN_CENTER
        });
    }
}
