import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

//! "6 weeks", "1 month 14 days": the amounts with their units, zero parts are left out
//! @param units string resources [singular, plural] of the first and the second unit
function amountText(a as Number, b as Number, units as Array<ResourceId?>) as String {
    var text = "";
    if (a > 0) {
        var idA = units[(a == 1) ? 0 : 1];
        if (idA != null) {
            text = a + " " + (WatchUi.loadResource(idA) as String);
        }
    }
    if (b > 0) {
        var idB = units[(b == 1) ? 2 : 3];
        if (idB != null) {
            text += ((a > 0) ? " " : "") + b + " " + (WatchUi.loadResource(idB) as String);
        }
    }
    return text;
}

//! Watch face in the design of the WoP widget: black background, the trimester ring at the edge,
//! time and date at the top, the size comparison (illustration, length, weight) in the middle,
//! week of pregnancy and countdown below, three selectable fields (heart rate, steps, battery, ...) at the bottom.
//! After the birth: the age of the baby and the year-of-life ring.
class PregnancyWatchView extends WatchUi.WatchFace {

    private var _calc as PregnancyCalc;
    private var _drawer as RingDrawer;
    private var _w as Number = 0;
    private var _h as Number = 0;
    private var _cx as Number = 0;
    private var _timeFont as FontDefinition = Graphics.FONT_NUMBER_MEDIUM;
    private var _dateFormat as String = "";
    private var _demoHint as String = "";
    private var _sleeping as Boolean = false;
    private var _burnIn as Boolean = false;
    private var _is24Hour as Boolean = true;
    private var _alarm as Boolean = false;
    private var _demo as Boolean = false;
    private var _fields as DataFields;
    private var _sweep as Sweep = new Sweep();

    // display settings (read in refresh())
    private var _showLine1 as Boolean = true;
    private var _showLine2 as Boolean = true;
    private var _slots as Array<Number> = [0, 0, 0] as Array<Number>;

    // values that only change once a day (or after a settings change)
    private var _dayKey as Number?;
    private var _born as Boolean = false;
    private var _dates as Dictionary<Symbol, Object>?;
    private var _fraction as Float = 0.0;
    private var _image as BitmapResource?;
    private var _imageId as ResourceId?;
    private var _big as String = "";   // week / name of the baby, next to the illustration
    private var _unit as String = "";  // small text behind it
    private var _size as String = "";  // length and weight / age in days
    private var _length as String = "";
    private var _weight as String = "";
    private var _line1 as String = "";
    private var _line2 as String = "";
    private var _line2Color as Number = Graphics.COLOR_WHITE;
    private var _accent as Number = Graphics.COLOR_WHITE;
    private var _short as String = "";
    private var _hint as Boolean = false; // line 1 and 2 are a hint to set the date

    // hitboxes of the bottom fields for a tap that opens the system widget
    private var _statY as Number = 0;
    private var _statType as Array<Number> = [0, 0, 0] as Array<Number>;
    private var _statLeft as Array<Number> = [0, 0, 0] as Array<Number>;
    private var _statRight as Array<Number> = [0, 0, 0] as Array<Number>;

    function initialize() {
        WatchFace.initialize();
        _calc = new PregnancyCalc();
        _drawer = new RingDrawer();
        _fields = new DataFields();
        var settings = System.getDeviceSettings();
        _burnIn = (settings has :requiresBurnInProtection) && settings.requiresBurnInProtection;
        readDeviceSettings();
    }

    function onLayout(dc as Dc) as Void {
        _w = dc.getWidth();
        _h = dc.getHeight();
        _cx = _w / 2;
        // largest number font that fits into a quarter of the screen height; the digits are
        // checked as well: on the fenix 5 Plus and fr645m they fill the whole font height
        var fonts = [Graphics.FONT_NUMBER_HOT, Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD];
        _timeFont = Graphics.FONT_NUMBER_MILD;
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getFontHeight(fonts[i]) <= _h * 0.25 && Graphics.getFontAscent(fonts[i]) <= _h * 0.21) {
                _timeFont = fonts[i];
                break;
            }
        }
        _dateFormat = WatchUi.loadResource(Rez.Strings.dateLine) as String;
        _demoHint = WatchUi.loadResource(Rez.Strings.demoHint) as String;
    }

    //! recalculate on the next update (settings changed)
    function invalidate() as Void {
        _dayKey = null;
    }

    //! 12/24 h and the alarms: read at the start, when the watch face is shown again
    //! (back from a menu or the system settings) and when the watch wakes up
    private function readDeviceSettings() as Void {
        var settings = System.getDeviceSettings();
        _is24Hour = settings.is24Hour;
        _alarm = settings.alarmCount > 0;
    }

    function onShow() as Void {
        readDeviceSettings();
        if (!_sleeping) { // a sleeping watch face must not start a timer
            _sweep.start();
        }
    }

    function onHide() as Void {
        _sweep.stop();
    }

    function onEnterSleep() as Void {
        _sleeping = true;
        _sweep.stop();
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _sleeping = false;
        readDeviceSettings();
        _sweep.start();
    }

    // ---------------------------------------------------------------- daily values

    private function refresh() as Void {
        var today = _calc.getToday().value();
        if (_dayKey != null && _dayKey == today) {
            return;
        }
        if (_dayKey != null) {
            $.syncDates(); // change of day: keeps the demo date rolling
        }
        _dayKey = today;
        _born = $.isBorn();
        _demo = $.isDemo();
        _showLine1 = $.propBool("showWeek", true);
        _showLine2 = $.propBool("showCountdown", true);
        for (var i = 0; i < 3; i++) {
            _slots[i] = $.slotType(i);
        }
        _hint = false;
        var imageId = _born ? computeBaby() : computePregnancy();
        if (imageId != _imageId) {
            _image = null; // free the old bitmap first
            _image = WatchUi.loadResource(imageId) as BitmapResource;
            _imageId = imageId;
        }
    }

    private function str(id as ResourceId) as String {
        return WatchUi.loadResource(id) as String;
    }

    //! @return the illustration for the size comparison
    private function computePregnancy() as ResourceId {
        var dates = _calc.getDates();
        _dates = dates;
        var tri = dates[:trimester] as Number;
        var countdown = dates[:countdown] as Number;
        var size = $.sizeForWeek(dates[:wopWeek] as Number, dates[:valid] as Boolean);
        _length = size[0] as String;
        _weight = size[1] as String;
        _accent = $.trimesterColor(tri);
        _line2Color = _accent;
        _big = Lang.format(str(Rez.Strings.weekBig), [dates[:exactWeek], dates[:dayInWeek]]);
        _unit = ($.propNum("weekSetting") == 1)
            ? Lang.format(str(Rez.Strings.weekUnitStarted), [dates[:week]])
            : str(Rez.Strings.weekUnit);
        _size = _length + " · " + _weight;
        _short = Lang.format(str(Rez.Strings.weekShort), [dates[:exactWeek], dates[:dayInWeek]]);
        if (tri == 0) {
            _length = "";
            _weight = "";
            _short = "";
            _line2Color = Graphics.COLOR_LT_GRAY;
            _hint = true;
            if (countdown < 0) {
                // more than 2 weeks past the due date: the baby is most likely here
                _line1 = str(Rez.Strings.bornQuestion);
                _line2 = str(Rez.Strings.bornAppHint);
            } else {
                _line1 = str(Rez.Strings.invalidDate);
                _line2 = str(Rez.Strings.invalidDateHint);
            }
        } else if (countdown > 1) {
            _line2 = Lang.format(str(Rez.Strings.countdown), [countdown]);
        } else if (countdown == 1) {
            _line2 = str(Rez.Strings.countdown1);
        } else if (countdown == 0) {
            _line2 = str(Rez.Strings.dueToday);
        } else if (countdown == -1) {
            _line2 = str(Rez.Strings.overdue1);
        } else {
            _line2 = Lang.format(str(Rez.Strings.overdue), [-countdown]);
        }
        return size[2] as ResourceId;
    }

    //! baby mode: "Emma", "45 days old" and "1 month 15 days" / "3 months old today!"
    private function computeBaby() as ResourceId {
        var age = _calc.getBabyAge();
        var days = age[:days] as Number;
        var months = age[:months] as Number;
        var monthDays = age[:monthDays] as Number;
        _fraction = age[:fraction] as Float;
        _accent = $.BABY_COLOR;
        _line2Color = $.BABY_COLOR;
        _length = "";
        _weight = "";

        var daysText;
        if (days == 0) {
            daysText = str(Rez.Strings.babyBornToday);
        } else if (days == 1) {
            daysText = str(Rez.Strings.babyDayOld);
        } else {
            daysText = Lang.format(str(Rez.Strings.babyDaysOld), [days]);
        }
        var name = $.babyName();
        _big = (name != null) ? name : daysText;
        _unit = "";
        _size = (name != null) ? daysText : "";
        _short = daysText;

        // month anniversary: a single unit, from 2 years on only on the birthday
        var anniversary = null;
        if (monthDays == 0 && months > 0) {
            if (months % 12 == 0) {
                anniversary = $.amountText(months / 12, 0, [Rez.Strings.unitYear, Rez.Strings.unitYears, null, null] as Array<ResourceId?>);
            } else if (months < 24) {
                anniversary = $.amountText(months, 0, [Rez.Strings.unitMonth, Rez.Strings.unitMonths, null, null] as Array<ResourceId?>);
            }
        }
        if (anniversary != null) {
            _line2 = Lang.format(str(Rez.Strings.babyToday), [anniversary]);
        } else if (months >= 12) {
            _line2 = $.amountText(months / 12, months % 12,
                [Rez.Strings.unitYear, Rez.Strings.unitYears, Rez.Strings.unitMonth, Rez.Strings.unitMonths] as Array<ResourceId?>);
        } else if (months > 0) {
            _line2 = $.amountText(months, monthDays,
                [Rez.Strings.unitMonth, Rez.Strings.unitMonths, Rez.Strings.unitDay, Rez.Strings.unitDays] as Array<ResourceId?>);
        } else if (days >= 7) {
            _line2 = $.amountText(age[:weeks] as Number, age[:weekDays] as Number,
                [Rez.Strings.unitWeek, Rez.Strings.unitWeeks, Rez.Strings.unitDay, Rez.Strings.unitDays] as Array<ResourceId?>);
        } else {
            _line2 = "";
        }
        return Rez.Drawables.baby;
    }

    // ---------------------------------------------------------------- drawing

    function onUpdate(dc as Dc) as Void {
        refresh();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var clock = System.getClockTime();
        var timeText = timeString(clock);

        if (_sleeping && _burnIn) {
            drawAlwaysOn(dc, clock, timeText);
            return;
        }

        if (_born) {
            _drawer.drawBaby(dc, _fraction, _sweep.part());
        } else if (_dates != null) {
            _drawer.drawPregnancy(dc, _dates as Dictionary<Symbol, Object>, _sweep.part());
        }

        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        // date (or the demo hint as long as no due date was set)
        if (!_born && _demo) {
            dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(_cx, _h * 0.14, Graphics.FONT_XTINY, _demoHint, center);
        } else {
            var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(_cx, _h * 0.14, Graphics.FONT_XTINY,
                Lang.format(_dateFormat, [info.day_of_week, info.day, info.month]), center);
        }

        // time, with an alarm clock on the right while an alarm is set
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var ty = _h * 0.278;
        dc.drawText(_cx, ty, _timeFont, timeText, center);
        if (_alarm) {
            var icon = (dc.getFontHeight(Graphics.FONT_XTINY) * 0.7).toNumber();
            var bx = _cx + dc.getTextWidthInPixels(timeText, _timeFont) / 2 + _w * 0.045 + icon / 2;
            $.drawAlarmClock(dc, bx.toNumber(), ty.toNumber(), icon);
        }

        if (_hint) {
            _statY = 0;
            drawHint(dc);
        } else {
            drawMain(dc);
            drawStats(dc, (_h * 0.80).toNumber());
        }
    }

    //! no valid date: two lines that say what to do and the illustration instead of the fields
    private function drawHint(dc as Dc) as Void {
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var img = _image;
        if (img != null) {
            dc.drawBitmap(_cx - img.getWidth() / 2, _h * 0.70 - img.getHeight() / 2, img);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx, _h * 0.43, fit(dc, _line1, [Graphics.FONT_TINY, Graphics.FONT_XTINY], _w * 0.80), _line1, center);
        dc.setColor(_line2Color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx, _h * 0.52, Graphics.FONT_XTINY, _line2, center);
    }

    //! The illustration on the left, next to it the week and the countdown (or name and age of
    //! the baby), below them length and weight. The week and the countdown can be switched off,
    //! then the next text takes their place. If the second line is too long for the space next to
    //! the illustration, it swaps places with the row below.
    private function drawMain(dc as Dc) as Void {
        var small = Graphics.FONT_XTINY;
        var white = Graphics.COLOR_WHITE;
        var size = (_born && !_showLine1) ? "" : _size;
        var fonts = [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY, small] as Array<FontDefinition>;
        var first = _big;
        var firstColor = white;
        var unit = _unit;
        var second = _line2;
        var secondColor = _line2Color;
        var row = size;
        var rowColor = white;
        if (!_showLine1) {
            unit = "";
            if (_showLine2 && !_line2.equals("")) {
                fonts = fonts.slice(2, null) as Array<FontDefinition>;
                first = _line2;
                firstColor = _line2Color;
                second = size;
            } else {
                first = _length;
                second = _weight;
            }
            secondColor = white;
            row = "";
        } else if (!_showLine2 || _line2.equals("")) {
            second = size;
            secondColor = white;
            row = "";
        }

        var img = _image;
        var imgW = (img != null) ? img.getWidth() : 0;
        var imgH = (img != null) ? img.getHeight() : 0;
        var gap = first.equals("") ? 0 : _w / 24;
        var room = _drawer.innerWidth(dc, _h * 0.10) - _w / 60 - imgW - gap;
        if (dc.getTextWidthInPixels(second, small) > room) {
            var text = second;
            var color = secondColor;
            second = row;
            secondColor = rowColor;
            row = text;
            rowColor = color;
        }
        var y = (_h * (row.equals("") ? 0.54 : 0.51)).toNumber();

        // the first line in the largest font that fits; of a long name with several parts
        // only the first one is shown, a single long name is shortened
        var unitW = unit.equals("") ? 0 : dc.getTextWidthInPixels(unit, small) + _w / 45;
        var space = first.find(" ");
        if (_born && _showLine1 && space != null && dc.getTextWidthInPixels(first, Graphics.FONT_SMALL) > room) {
            first = first.substring(0, space) as String;
        }
        var font = fit(dc, first, fonts, (room - unitW).toFloat());
        while (first.length() > 2 && dc.getTextWidthInPixels(first, font) > room - unitW) {
            first = first.substring(0, first.length() - 2) + ".";
        }
        var firstW = dc.getTextWidthInPixels(first, font);
        var textW = firstW + unitW;
        var secondW = dc.getTextWidthInPixels(second, small);
        if (secondW > textW) {
            textW = secondW;
        }

        var x = _cx - (imgW + gap + textW) / 2;
        if (img != null) {
            dc.drawBitmap(x, y - imgH / 2, img);
        }
        x += imgW + gap;

        // both lines are centered vertically by the height of their capitals
        var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var cap1 = Graphics.getFontAscent(font) * 0.72;
        var cap2 = Graphics.getFontAscent(small) * 0.72;
        var total = second.equals("") ? cap1 : cap1 + cap2 * 1.9;
        var y1 = y - total / 2 + cap1 / 2;
        dc.setColor(firstColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y1, font, first, left);
        if (!unit.equals("")) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + firstW + _w / 45, y1 + (cap1 - cap2) / 2, small, unit, left);
        }
        dc.setColor(secondColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + total / 2 - cap2 / 2, small, second, left);
        dc.setColor(rowColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx, _h * 0.70, small, row, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function timeString(clock as System.ClockTime) as String {
        var hour = clock.hour;
        if (!_is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
            return hour.format("%d") + ":" + clock.min.format("%02d");
        }
        return hour.format("%02d") + ":" + clock.min.format("%02d");
    }

    //! first font of the list in which the text fits into the width
    private function fit(dc as Dc, text as String, fonts as Array<FontDefinition>, maxWidth as Float) as FontDefinition {
        for (var i = 0; i < fonts.size() - 1; i++) {
            if (dc.getTextWidthInPixels(text, fonts[i]) <= maxWidth) {
                return fonts[i];
            }
        }
        return fonts[fonts.size() - 1];
    }

    //! AMOLED always-on: only a few pixels, moved every minute against burn-in.
    //! x and y both change every minute (diagonal jump), so no stroke of the digits
    //! stays on the same pixels; the pattern repeats after 15 minutes
    private function drawAlwaysOn(dc as Dc, clock as System.ClockTime, timeText as String) as Void {
        var step = _w / 50;
        var dx = (clock.min % 5 - 2) * step;
        var dy = (clock.min % 3 - 1) * step;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx + dx, _h * 0.45 + dy, Graphics.FONT_NUMBER_MILD, timeText, center);
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx + dx, _h * 0.6 + dy, Graphics.FONT_XTINY, _short, center);
    }

    // ---------------------------------------------------------------- the fields at the bottom

    //! up to three fields (icon + value), centered as a group; fields set to "off" are left out.
    //! If the row does not fit into the ring, the icons and gaps get smaller, then the "%"
    //! and at last the decimal of "12.3k" is dropped
    private function drawStats(dc as Dc, y as Number) as Void {
        var font = Graphics.FONT_XTINY;
        var types = [] as Array<Number>;
        for (var i = 0; i < 3; i++) {
            if (_slots[i] != DATA_OFF) {
                types.add(_slots[i]);
            }
        }
        var n = types.size();
        _statY = 0;
        if (n == 0) {
            return;
        }
        var texts = new Array<String>[n];
        var iconW = new Array<Number>[n];
        var textW = new Array<Number>[n];
        for (var i = 0; i < n; i++) {
            texts[i] = _fields.value(types[i]);
        }
        // the lower corners of the digits are closest to the ring
        var room = _drawer.innerWidth(dc, (y - _h / 2).abs() + Graphics.getFontAscent(font) * 0.36);
        var iconSize = [0.6, 0.5, 0.5, 0.42] as Array<Float>;
        var gapDivider = [22, 34, 34, 48] as Array<Number>;
        var s = 0;
        var gapIcon = 0;
        var gapItem = 0;
        var total = 0;
        for (var level = 0; level < 4; level++) {
            s = (dc.getFontHeight(font) * iconSize[level]).toNumber();
            if (s < 10) {
                s = 10;
            }
            gapIcon = (level == 0) ? s / 3 : s / 4;
            if (gapIcon < 3) {
                gapIcon = 3;
            }
            gapItem = _w / gapDivider[level];
            total = (n - 1) * gapItem;
            for (var i = 0; i < n; i++) {
                if (level == 2 && types[i] == DATA_BATTERY) {
                    texts[i] = texts[i].substring(0, texts[i].length() - 1) as String;
                }
                var dot = texts[i].find(".");
                if (level == 3 && dot != null) {
                    texts[i] = texts[i].substring(0, dot) + "k";
                }
                iconW[i] = _fields.iconWidth(types[i], s);
                textW[i] = dc.getTextWidthInPixels(texts[i], font);
                total += iconW[i] + gapIcon + textW[i];
            }
            if (total <= room) {
                break;
            }
        }
        var x = _cx - total / 2;
        var pad = gapItem / 2;
        _statY = y;
        for (var i = 0; i < 3; i++) {
            _statType[i] = DATA_OFF;
        }
        for (var i = 0; i < n; i++) {
            _statType[i] = types[i];
            _statLeft[i] = x - pad;
            _fields.drawIcon(dc, types[i], x + iconW[i] / 2, y, s);
            x += iconW[i] + gapIcon;
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y, font, texts[i], Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            x += textW[i];
            _statRight[i] = x + pad;
            x += gapItem;
        }
    }

    //! the data type of the field at (x, y), null if no field was hit
    function getStatAt(x as Number, y as Number) as Number? {
        if (_statY == 0 || (y - _statY).abs() > (_h * 0.08).toNumber()) {
            return null;
        }
        for (var i = 0; i < 3; i++) {
            if (_statType[i] != DATA_OFF && x >= _statLeft[i] && x <= _statRight[i]) {
                return _statType[i];
            }
        }
        return null;
    }
}

//! A tap on one of the fields at the bottom opens the matching system widget (CIQ 4.2+)
class PregnancyWatchDelegate extends WatchUi.WatchFaceDelegate {

    private var _view as PregnancyWatchView;

    public function initialize(view as PregnancyWatchView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    public function onPress(clickEvent as ClickEvent) as Boolean {
        if (Toybox has :Complications) {
            var coords = clickEvent.getCoordinates();
            var stat = _view.getStatAt(coords[0], coords[1]);
            if (stat != null) {
                var type = $.complicationFor(stat);
                if (type != null) {
                    try {
                        Complications.exitTo(new Complications.Id(type as Complications.Type));
                        return true;
                    } catch (e) {
                        return false;
                    }
                }
            }
        }
        return false;
    }
}
