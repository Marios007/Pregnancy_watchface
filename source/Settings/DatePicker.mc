import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

//! month names as string resource ids, index 0 = January
function monthIds() as Array<ResourceId> {
    return [
        Rez.Strings.month01, Rez.Strings.month02, Rez.Strings.month03,
        Rez.Strings.month04, Rez.Strings.month05, Rez.Strings.month06,
        Rez.Strings.month07, Rez.Strings.month08, Rez.Strings.month09,
        Rez.Strings.month10, Rez.Strings.month11, Rez.Strings.month12
    ] as Array<ResourceId>;
}

//! order of the date picker columns: English month-day-year, Chinese year-month-day,
//! all other languages day-month-year -> indexes of [day, month, year]
function dateColumns() as Array<Number> {
    var lang = System.getDeviceSettings().systemLanguage;
    if (lang == System.LANGUAGE_ENG) {
        return [2, 0, 4];
    }
    if (lang == System.LANGUAGE_CHS) {
        return [4, 2, 0];
    }
    return [0, 2, 4];
}

//! localized date with month name, e.g. "15. Jul 2027" / "Jul 15, 2027" / "2027年7月15日"
function formatDate(day as Number, month as Number, year as Number) as String {
    var m = (month >= 1 && month <= 12) ? month : 1;
    var monthName = WatchUi.loadResource($.monthIds()[m - 1]) as String;
    return Lang.format(WatchUi.loadResource(Rez.Strings.dateFormat) as String, [day, monthName, year]);
}

//! Picker to choose a due date, last period date or birth date
class DatePicker extends WatchUi.Picker {

    public function initialize(mode as Symbol) {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var thisYear = now.year;
        var yearStart = thisYear - 1;
        var yearStop = (mode == :dueDate) ? thisYear + 1 : thisYear;

        var titleId;
        var day;
        var month;
        var year;
        if (mode == :birth) {
            titleId = Rez.Strings.birthDate;
            yearStart = thisYear - 3;
            if ($.isBorn()) {
                day = $.propNum("birthDay");
                month = $.propNum("birthMonth");
                year = $.propNum("birthYear");
            } else {
                day = now.day;
                month = now.month as Number;
                year = thisYear;
            }
        } else if (mode == :lmp) {
            titleId = Rez.Strings.group3Title;
            day = $.propNum("lmpDay");
            month = $.propNum("lmpMonth");
            year = $.propNum("lmpYear");
        } else {
            titleId = Rez.Strings.group1Title;
            day = $.propNum("day");
            month = $.propNum("month");
            year = $.propNum("year");
        }

        var yearIndex = year - yearStart;
        if (yearIndex < 0) { yearIndex = 0; }
        if (yearIndex > yearStop - yearStart) { yearIndex = yearStop - yearStart; }
        if (day < 1) { day = 1; }
        if (day > 31) { day = 31; }
        if (month < 1) { month = 1; }
        if (month > 12) { month = 12; }

        var title = new WatchUi.Text({
            :text => titleId,
            :locX => WatchUi.LAYOUT_HALIGN_CENTER,
            :locY => WatchUi.LAYOUT_VALIGN_BOTTOM,
            :font => Graphics.FONT_SYSTEM_TINY,
            :color => Graphics.COLOR_WHITE
        });
        var sep = new WatchUi.Text({
            :text => Rez.Strings.dateSeparator,
            :locX => WatchUi.LAYOUT_HALIGN_CENTER,
            :locY => WatchUi.LAYOUT_VALIGN_CENTER,
            :color => Graphics.COLOR_WHITE
        });

        var columns = $.dateColumns();
        var pattern = [sep, sep, sep, sep, sep] as Array<PickerFactory or Text>;
        var defaults = [0, 0, 0, 0, 0] as Array<Number>;
        pattern[columns[0]] = new $.NumberFactory(1, 31, 1, {:font => Graphics.FONT_NUMBER_MEDIUM});
        pattern[columns[1]] = new $.WordFactory($.monthIds(), {:font => Graphics.FONT_SYSTEM_TINY});
        pattern[columns[2]] = new $.NumberFactory(yearStart, yearStop, 1, {:font => Graphics.FONT_SYSTEM_TINY});
        defaults[columns[0]] = day - 1;
        defaults[columns[1]] = month - 1;
        defaults[columns[2]] = yearIndex;

        Picker.initialize({:title => title, :pattern => pattern, :defaults => defaults});
    }

    public function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        Picker.onUpdate(dc);
    }
}

class DatePickerDelegate extends WatchUi.PickerDelegate {

    private var _mode as Symbol;
    private var _flow as SetupFlow?;

    public function initialize(mode as Symbol, flow as SetupFlow?) {
        PickerDelegate.initialize();
        _mode = mode;
        _flow = flow;
    }

    public function onCancel() as Boolean {
        var flow = _flow;
        if (flow != null) {
            flow.showStart(WatchUi.SLIDE_RIGHT);
        } else {
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
        return true;
    }

    public function onAccept(values as Array) as Boolean {
        var columns = $.dateColumns();
        var day = values[columns[0]];
        var monthIdx = $.monthIds().indexOf(values[columns[1]] as ResourceId);
        var year = values[columns[2]];
        if (day instanceof Number && monthIdx >= 0 && year instanceof Number) {
            var month = monthIdx + 1;
            if (_mode == :birth) {
                var maxDay = $.daysInMonth(month, year);
                if (day > maxDay) { day = maxDay; }
                Properties.setValue("birthDay", day);
                Properties.setValue("birthMonth", month);
                Properties.setValue("birthYear", year);
                Properties.setValue("born", true);
            } else if (_mode == :lmp) {
                $.setDatesFromLmp(day, month, year);
                Properties.setValue("dateSet", 1);
            } else {
                $.setDatesFromDue(day, month, year);
                Properties.setValue("dateSet", 1);
            }
            (Application.getApp() as PregnancyWatchApp).notifySettingsChanged();
        }

        var flow = _flow;
        if (flow != null) {
            flow.showWeekSetting(WatchUi.SLIDE_LEFT);
        } else {
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
        return true;
    }
}
