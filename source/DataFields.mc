import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

//! What the three fields at the bottom can show (values of the properties slot1..slot3)
const DATA_OFF = 0;
const DATA_HEART_RATE = 1;
const DATA_STEPS = 2;
const DATA_BATTERY = 3;
const DATA_CALORIES = 4;
const DATA_FLOORS = 5;
const DATA_INTENSITY = 6;
const DATA_BODY_BATTERY = 7;
const DATA_STRESS = 8;
const DATA_NOTIFICATIONS = 9;
const DATA_COUNT = 10;

const SLOT_KEYS = ["slot1", "slot2", "slot3"];
const SLOT_DEFAULTS = [DATA_HEART_RATE, DATA_STEPS, DATA_BATTERY];

//! name of a data type for the settings menu
function dataName(type as Number) as ResourceId {
    var names = [
        Rez.Strings.dataOff, Rez.Strings.dataHeartRate, Rez.Strings.dataSteps, Rez.Strings.dataBattery,
        Rez.Strings.dataCalories, Rez.Strings.dataFloors, Rez.Strings.dataIntensity,
        Rez.Strings.dataBodyBattery, Rez.Strings.dataStress, Rez.Strings.dataNotifications
    ] as Array<ResourceId>;
    return names[(type >= 0 && type < DATA_COUNT) ? type : 0];
}

//! the data type of a field (0-2), falls back to the default for invalid values
function slotType(slot as Number) as Number {
    var v = $.propNum(SLOT_KEYS[slot] as String);
    if (v < 0 || v >= DATA_COUNT) {
        return SLOT_DEFAULTS[slot] as Number;
    }
    return v;
}

//! the system widget that opens on a tap on the field (CIQ 4.2+, null on older watches)
function complicationFor(type as Number) as Number? {
    if (Toybox has :Complications) {
        var types = [
            null,
            Complications.COMPLICATION_TYPE_HEART_RATE,
            Complications.COMPLICATION_TYPE_STEPS,
            Complications.COMPLICATION_TYPE_BATTERY,
            Complications.COMPLICATION_TYPE_CALORIES,
            Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
            Complications.COMPLICATION_TYPE_INTENSITY_MINUTES,
            Complications.COMPLICATION_TYPE_BODY_BATTERY,
            Complications.COMPLICATION_TYPE_STRESS,
            Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT
        ] as Array<Number?>;
        if (type > 0 && type < DATA_COUNT) {
            return types[type];
        }
    }
    return null;
}

//! Reads the values of the bottom fields and draws their icons. The icons are grey: the colors
//! of the watch face stand for the trimesters only (exception: a low battery is red).
//! All icons are drawn with primitives in a box of size s around (x, y).
class DataFields {

    private const ICON_COLOR = Graphics.COLOR_LT_GRAY;

    //! how old a stress or Body Battery value may be
    private const HISTORY_SECONDS = 7200;

    // levels for the battery icons, set by value()
    private var _battery as Float = 0.0;
    private var _bodyBattery as Number = 0;

    // stress and Body Battery are read once a minute
    private var _slowMinute as Number = -1;
    private var _bodyBatteryValue as Number?;
    private var _stressValue as Number?;

    function initialize() {
    }

    //! the text of a field, "--" if the watch has no value
    function value(type as Number) as String {
        var n = null;
        if (type == DATA_HEART_RATE) {
            n = heartRate();
        } else if (type == DATA_STEPS) {
            return formatThousands(ActivityMonitor.getInfo().steps);
        } else if (type == DATA_BATTERY) {
            _battery = System.getSystemStats().battery;
            return _battery.toNumber() + "%";
        } else if (type == DATA_CALORIES) {
            return formatThousands(ActivityMonitor.getInfo().calories);
        } else if (type == DATA_FLOORS) {
            var info = ActivityMonitor.getInfo();
            if (info has :floorsClimbed) {
                n = info.floorsClimbed;
            }
        } else if (type == DATA_INTENSITY) {
            var info = ActivityMonitor.getInfo();
            if (info has :activeMinutesWeek && info.activeMinutesWeek != null) {
                n = (info.activeMinutesWeek as ActivityMonitor.ActiveMinutes).total;
            }
        } else if (type == DATA_BODY_BATTERY) {
            readSlowValues();
            n = _bodyBatteryValue;
            _bodyBattery = (n != null) ? n : 0;
        } else if (type == DATA_STRESS) {
            readSlowValues();
            n = _stressValue;
        } else if (type == DATA_NOTIFICATIONS) {
            n = System.getDeviceSettings().notificationCount;
        }
        return (n != null) ? n.toString() : "--";
    }

    private function heartRate() as Number? {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) {
            return info.currentHeartRate;
        }
        if (ActivityMonitor has :getHeartRateHistory) {
            var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
            if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                return sample.heartRate;
            }
        }
        return null;
    }

    private function readSlowValues() as Void {
        var minute = System.getTimer() / 60000;
        if (minute != _slowMinute) {
            _slowMinute = minute;
            _bodyBatteryValue = bodyBattery();
            _stressValue = stress();
        }
    }

    private function bodyBattery() as Number? {
        var n = null;
        if (Toybox has :SensorHistory && SensorHistory has :getBodyBatteryHistory) {
            n = latest(SensorHistory.getBodyBatteryHistory({:period => new Time.Duration(HISTORY_SECONDS)}));
        }
        return (n != null) ? n : complicationValue(DATA_BODY_BATTERY);
    }

    //! The watch does not measure stress all the time (not while moving, for example), so the newest
    //! entry of the history is often empty: current value first, then the last measured one,
    //! then the value of the system widget. 0 and less means "not measured".
    private function stress() as Number? {
        var info = ActivityMonitor.getInfo();
        if (info has :stressScore) {
            var score = info.stressScore;
            if (score != null && score > 0) {
                return score;
            }
        }
        var n = null;
        if (Toybox has :SensorHistory && SensorHistory has :getStressHistory) {
            n = latest(SensorHistory.getStressHistory({:period => new Time.Duration(HISTORY_SECONDS)}));
        }
        return (n != null) ? n : complicationValue(DATA_STRESS);
    }

    //! newest measured value of a sensor history (rounded), skips empty and invalid entries
    private function latest(history as SensorHistory.SensorHistoryIterator) as Number? {
        for (var sample = history.next(); sample != null; sample = history.next()) {
            var data = sample.data;
            if (data != null && data > 0 && data <= 100) {
                return data.toNumber();
            }
        }
        return null;
    }

    //! the value the system widget shows (CIQ 4.2+)
    private function complicationValue(type as Number) as Number? {
        var id = $.complicationFor(type);
        if (id == null) {
            return null;
        }
        try {
            var v = Complications.getComplication(new Complications.Id(id as Complications.Type)).value;
            if (v instanceof Number && v > 0 && v <= 100) {
                return v;
            }
        } catch (e) {
            // the watch does not offer this value
        }
        return null;
    }

    //! "8432", "12.3k"
    private function formatThousands(n as Number?) as String {
        if (n == null) {
            return "--";
        }
        if (n >= 10000) {
            return (n / 1000.0).format("%.1f") + "k";
        }
        return n.toString();
    }

    //! width of the icon of a data type
    function iconWidth(type as Number, s as Number) as Number {
        if (type == DATA_BATTERY) {
            return (s * 1.4).toNumber();
        }
        if (type == DATA_NOTIFICATIONS) {
            return (s * 1.2).toNumber();
        }
        return s;
    }

    function drawIcon(dc as Dc, type as Number, x as Number, y as Number, s as Number) as Void {
        if (type == DATA_HEART_RATE) {
            drawHeart(dc, x, y, s);
        } else if (type == DATA_STEPS) {
            drawSteps(dc, x, y, s);
        } else if (type == DATA_BATTERY) {
            drawBattery(dc, x, y, iconWidth(type, s), s);
        } else if (type == DATA_CALORIES) {
            drawFlame(dc, x, y, s);
        } else if (type == DATA_FLOORS) {
            drawStairs(dc, x, y, s);
        } else if (type == DATA_INTENSITY) {
            drawBolt(dc, x, y, s);
        } else if (type == DATA_BODY_BATTERY) {
            drawBodyBattery(dc, x, y, s);
        } else if (type == DATA_STRESS) {
            drawStress(dc, x, y, s);
        } else if (type == DATA_NOTIFICATIONS) {
            drawEnvelope(dc, x, y, iconWidth(type, s), s);
        }
    }

    // ------------------------------------------------------------ icons

    //! point at (x + s * fx, y + s * fy)
    private function p(x as Number, y as Number, s as Number, fx as Float, fy as Float) as [Numeric, Numeric] {
        return [(x + s * fx).toNumber(), (y + s * fy).toNumber()];
    }

    private function drawHeart(dc as Dc, x as Number, y as Number, s as Number) as Void {
        var r = s / 4.0;
        dc.setColor(ICON_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle((x - r).toNumber(), (y - r * 0.5).toNumber(), (r + 0.5).toNumber());
        dc.fillCircle((x + r).toNumber(), (y - r * 0.5).toNumber(), (r + 0.5).toNumber());
        dc.fillPolygon([
            [(x - 2 * r - 0.5).toNumber(), (y - r * 0.2).toNumber()],
            [(x + 2 * r + 0.5).toNumber(), (y - r * 0.2).toNumber()],
            [x, (y + 1.9 * r).toNumber()]
        ]);
    }

    //! two footprints, the right one a bit ahead
    private function drawSteps(dc as Dc, x as Number, y as Number, s as Number) as Void {
        dc.setColor(ICON_COLOR, Graphics.COLOR_TRANSPARENT);
        drawFootprint(dc, (x - s * 0.25).toNumber(), (y + s * 0.12).toNumber(), s);
        drawFootprint(dc, (x + s * 0.25).toNumber(), (y - s * 0.12).toNumber(), s);
    }

    //! sole (ellipse) and separate heel (circle), centered at (x, y)
    private function drawFootprint(dc as Dc, x as Number, y as Number, s as Number) as Void {
        var rx = (s * 0.17 + 0.5).toNumber();
        var ry = (s * 0.24 + 0.5).toNumber();
        var heel = (s * 0.13 + 0.5).toNumber();
        if (rx < 2) { rx = 2; }
        if (heel < 1) { heel = 1; }
        dc.fillEllipse(x, (y - s * 0.12).toNumber(), rx, ry);
        dc.fillCircle(x, (y + s * 0.3).toNumber(), heel);
    }

    private function drawBattery(dc as Dc, x as Number, y as Number, w as Number, s as Number) as Void {
        var h = (s * 0.75).toNumber();
        var bw = w - 2;
        var left = x - w / 2;
        var top = y - h / 2;
        dc.setColor((_battery <= 15) ? Graphics.COLOR_RED : ICON_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawRectangle(left, top, bw, h);
        dc.fillRectangle(left + bw, top + h / 4, 2, h / 2);
        var fill = ((bw - 4) * _battery / 100).toNumber();
        if (fill > 0) {
            dc.fillRectangle(left + 2, top + 2, fill, h - 4);
        }
    }

    //! calories: a flame (round bottom, pointed top) with a dark core
    private function drawFlame(dc as Dc, x as Number, y as Number, s as Number) as Void {
        dc.setColor(ICON_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, (y + s * 0.18).toNumber(), (s * 0.3 + 0.5).toNumber());
        dc.fillPolygon([p(x, y, s, -0.3, 0.15), p(x, y, s, 0.05, -0.5), p(x, y, s, 0.3, 0.15)]);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, (y + s * 0.26).toNumber(), (s * 0.14 + 0.5).toNumber());
        dc.fillPolygon([p(x, y, s, -0.14, 0.24), p(x, y, s, 0.02, -0.08), p(x, y, s, 0.14, 0.24)]);
    }

    //! floors: three steps going up to the right
    private function drawStairs(dc as Dc, x as Number, y as Number, s as Number) as Void {
        dc.setColor(ICON_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            p(x, y, s, -0.45, 0.4), p(x, y, s, -0.45, 0.13), p(x, y, s, -0.15, 0.13),
            p(x, y, s, -0.15, -0.13), p(x, y, s, 0.15, -0.13), p(x, y, s, 0.15, -0.4),
            p(x, y, s, 0.45, -0.4), p(x, y, s, 0.45, 0.4)
        ]);
    }

    //! intensity minutes: a lightning bolt
    private function drawBolt(dc as Dc, x as Number, y as Number, s as Number) as Void {
        dc.setColor(ICON_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            p(x, y, s, 0.12, -0.5), p(x, y, s, -0.3, 0.08), p(x, y, s, -0.02, 0.08),
            p(x, y, s, -0.12, 0.5), p(x, y, s, 0.3, -0.08), p(x, y, s, 0.02, -0.08)
        ]);
    }

    //! Body Battery: a person, filled from the feet up to the current level
    private function drawBodyBattery(dc as Dc, x as Number, y as Number, s as Number) as Void {
        var top = y - (s * 0.55 + 0.5).toNumber();
        var h = (s * 1.1 + 0.5).toNumber();
        drawPerson(dc, x, y, s, Graphics.COLOR_DK_GRAY);
        var fill = (h * _bodyBattery / 100.0 + 0.5).toNumber();
        if (fill > 0) {
            dc.setClip(x - s, top + h - fill, 2 * s, fill + 1);
            drawPerson(dc, x, y, s, ICON_COLOR);
            dc.clearClip();
        }
    }

    //! head, shoulders and two legs
    private function drawPerson(dc as Dc, x as Number, y as Number, s as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var head = (s * 0.17 + 0.5).toNumber();
        var half = (s * 0.30 + 0.5).toNumber();         // half width of the shoulders
        var gap = (s / 14 > 1) ? s / 14 : 1;            // between the legs, on both sides of x
        var leg = (s * 0.20 + 0.5).toNumber();
        var shoulder = y - (s * 0.12 + 0.5).toNumber();
        var hip = y + (s * 0.18 + 0.5).toNumber();
        var foot = y + (s * 0.55 + 0.5).toNumber();
        dc.fillCircle(x, y - (s * 0.38 + 0.5).toNumber(), head);
        dc.fillRoundedRectangle(x - half, shoulder, 2 * half + 1, hip - shoulder, (s / 8 > 1) ? s / 8 : 1);
        dc.fillRectangle(x - leg, hip - 1, leg - gap + 1, foot - hip + 1);
        dc.fillRectangle(x + gap, hip - 1, leg - gap + 1, foot - hip + 1);
    }

    //! stress: a zigzag line
    private function drawStress(dc as Dc, x as Number, y as Number, s as Number) as Void {
        var pts = [
            p(x, y, s, -0.45, 0.1), p(x, y, s, -0.25, -0.35), p(x, y, s, -0.05, 0.35),
            p(x, y, s, 0.15, -0.35), p(x, y, s, 0.32, 0.2), p(x, y, s, 0.45, 0.0)
        ];
        dc.setColor(ICON_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth((s < 14) ? 1 : ((s / 7 > 2) ? s / 7 : 2));
        for (var i = 0; i < pts.size() - 1; i++) {
            var a = pts[i];
            var b = pts[i + 1];
            dc.drawLine(a[0], a[1], b[0], b[1]);
        }
        dc.setPenWidth(1);
    }

    //! notifications: an envelope
    private function drawEnvelope(dc as Dc, x as Number, y as Number, w as Number, s as Number) as Void {
        var h = (s * 0.75).toNumber();
        var left = x - w / 2;
        var top = y - h / 2;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawRectangle(left, top, w, h);
        dc.drawLine(left, top, x, top + h * 6 / 10);
        dc.drawLine(x, top + h * 6 / 10, left + w - 1, top);
    }
}

//! small alarm clock (outline), shown next to the time while an alarm is set
//! @param x, y center of the icon
//! @param s height of the icon
function drawAlarmClock(dc as Dc, x as Number, y as Number, s as Number) as Void {
    var r = (s * 0.36 + 0.5).toNumber();
    var cy = y + (s * 0.06 + 0.5).toNumber();
    dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
    dc.setPenWidth((s >= 20) ? 2 : 1);
    dc.drawCircle(x, cy, r);
    // hands
    dc.drawLine(x, cy, x, cy - (r * 0.6 + 0.5).toNumber());
    dc.drawLine(x, cy, x + (r * 0.5 + 0.5).toNumber(), cy);
    // bells at the top and feet at the bottom, left and right
    for (var side = -1; side <= 1; side += 2) {
        dc.drawLine(x + side * (s * 0.18 + 0.5).toNumber(), y - (s * 0.46 + 0.5).toNumber(),
            x + side * (s * 0.46 + 0.5).toNumber(), y - (s * 0.20 + 0.5).toNumber());
        dc.drawLine(x + side * (s * 0.26 + 0.5).toNumber(), y + (s * 0.34 + 0.5).toNumber(),
            x + side * (s * 0.36 + 0.5).toNumber(), y + (s * 0.46 + 0.5).toNumber());
    }
    dc.setPenWidth(1);
}
