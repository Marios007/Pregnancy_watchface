import Toybox.Lang;
using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Application.Properties;
using Toybox.Application.Storage;

//! Date logic taken over from the WoP widget.
//! All date math works on calendar dates: "today" and the due date are both
//! represented as UTC midnight of the respective calendar day, so differences
//! are exact multiples of a day regardless of time zone or DST.

const PREGNANCY_DAYS = 280;
const PREGNANCY_DURATION_SECS = 24192000; // 280 d in s
const MAX_OVERDUE_DAYS = 14;              // shown as overdue until 42+0, invalid afterwards
const DEMO_DAYS_UNTIL_DUE = 207;          // demo date: pregnant 10 weeks 3 days

//! compiled-in default due date - MUST match day/month/year in resources/settings/properties.xml
const DEFAULT_DUE = [1, 1, 2027];

function propNum(key as String) as Number {
    var v = Properties.getValue(key);
    return (v instanceof Number) ? v : 0;
}

function propBool(key as String, fallback as Boolean) as Boolean {
    var v = Properties.getValue(key);
    return (v instanceof Boolean) ? v : fallback;
}

//! keep due date and last period consistent and handle the demo date.
//! Called at the start, after the settings were changed in the phone app and on the change of day.
//! A watch face has no setup on the watch, so as long as the due date was never
//! set in the phone app a rolling demo date is shown (marked as "Demo data").
function syncDates() as Void {
    if (propNum("weekSettingInit") == 0) {
        if (propNum("dateSet") == 0) {
            var lang = System.getDeviceSettings().systemLanguage;
            Properties.setValue("weekSetting", (lang == System.LANGUAGE_DEU) ? 1 : 0);
        }
        Properties.setValue("weekSettingInit", 1);
    }

    if (propNum("dateSet") == 0) {
        var syncDue = Storage.getValue("syncDue");
        var due = [propNum("day"), propNum("month"), propNum("year")];
        if (syncDue == null || sameDate(due, DEFAULT_DUE)) {
            if (sameDate(due, DEFAULT_DUE)) {
                setDemoDate();
            } else {
                setDatesFromDue(due[0], due[1], due[2]);
                Properties.setValue("dateSet", 1);
            }
        } else if (reconcileDates()) {
            Properties.setValue("dateSet", 1); // the user set a date in the phone app
        } else {
            setDemoDate(); // keep the demo date rolling until a date is set
        }
    } else {
        reconcileDates();
    }
}

function isDemo() as Boolean {
    return propNum("dateSet") == 0;
}

//! demo due date 207 days from today; only written when it changes
function setDemoDate() as Void {
    var g = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
    var today = Gregorian.moment({:year => g.year, :month => g.month as Number, :day => g.day, :hour => 0});
    var demo = Gregorian.utcInfo(today.add(new Time.Duration(DEMO_DAYS_UNTIL_DUE * Gregorian.SECONDS_PER_DAY)), Time.FORMAT_SHORT);
    var d = demo.day;
    var m = demo.month as Number;
    var y = demo.year;
    if (!sameDate([propNum("day"), propNum("month"), propNum("year")], [d, m, y])) {
        setDatesFromDue(d, m, y);
    }
}

//! number of days of a month (handles leap years)
function daysInMonth(month as Number, year as Number) as Number {
    var lengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    var max = lengths[month - 1];
    if (month == 2 && year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)) {
        max = 29;
    }
    return max;
}

//! set the due date and derive the last period from it
function setDatesFromDue(day as Number, month as Number, year as Number) as Void {
    var maxDay = daysInMonth(month, year);
    if (day > maxDay) { day = maxDay; }
    var due = Gregorian.moment({:year => year, :month => month, :day => day, :hour => 0});
    var lmp = Gregorian.utcInfo(due.subtract(new Time.Duration(PREGNANCY_DURATION_SECS)) as Time.Moment, Time.FORMAT_SHORT);
    saveDates(day, month, year, lmp.day, lmp.month as Number, lmp.year);
}

//! set the last period and derive the due date from it
function setDatesFromLmp(day as Number, month as Number, year as Number) as Void {
    var maxDay = daysInMonth(month, year);
    if (day > maxDay) { day = maxDay; }
    var lmp = Gregorian.moment({:year => year, :month => month, :day => day, :hour => 0});
    var due = Gregorian.utcInfo(lmp.add(new Time.Duration(PREGNANCY_DURATION_SECS)), Time.FORMAT_SHORT);
    saveDates(due.day, due.month as Number, due.year, day, month, year);
}

//! write both date triples and remember them as the last synced state
function saveDates(dueDay as Number, dueMonth as Number, dueYear as Number,
                   lmpDay as Number, lmpMonth as Number, lmpYear as Number) as Void {
    Properties.setValue("day", dueDay);
    Properties.setValue("month", dueMonth);
    Properties.setValue("year", dueYear);
    Properties.setValue("lmpDay", lmpDay);
    Properties.setValue("lmpMonth", lmpMonth);
    Properties.setValue("lmpYear", lmpYear);
    Storage.setValue("syncDue", [dueDay, dueMonth, dueYear]);
    Storage.setValue("syncLmp", [lmpDay, lmpMonth, lmpYear]);
}

//! after the phone app changed properties, detect which date was edited
//! and recompute the other one (due date wins if both were changed)
//! @return true if a change was detected and applied
function reconcileDates() as Boolean {
    var syncDue = Storage.getValue("syncDue") as Array<Number>?;
    var syncLmp = Storage.getValue("syncLmp") as Array<Number>?;
    if (syncDue == null || syncLmp == null) {
        return false;
    }
    var due = [propNum("day"), propNum("month"), propNum("year")];
    var lmp = [propNum("lmpDay"), propNum("lmpMonth"), propNum("lmpYear")];
    var dueSame = sameDate(due, syncDue);
    var lmpSame = sameDate(lmp, syncLmp);
    if (dueSame && lmpSame) {
        return false;
    }
    if (dueSame) {
        setDatesFromLmp(lmp[0], lmp[1], lmp[2]);
    } else {
        setDatesFromDue(due[0], due[1], due[2]);
    }
    return true;
}

function sameDate(a as Array<Number>?, b as Array<Number>?) as Boolean {
    if (a == null || b == null) {
        return false;
    }
    return a[0] == b[0] && a[1] == b[1] && a[2] == b[2];
}

//! true after the birth was entered in the phone app
function isBorn() as Boolean {
    var v = Properties.getValue("born");
    return (v instanceof Boolean) && v;
}

//! name of the baby, null if not set
function babyName() as String? {
    var name = Properties.getValue("babyName");
    if (name instanceof Lang.String && name.length() > 0) {
        return name;
    }
    return null;
}

class PregnancyCalc {

    function initialize() {
    }

    //! today as UTC midnight of the local calendar day
    function getToday() as Time.Moment {
        var g = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return Gregorian.moment({:year => g.year, :month => g.month as Number, :day => g.day, :hour => 0});
    }

    //! whole days from a to b, both UTC midnight moments
    function daysBetween(a as Time.Moment, b as Time.Moment) as Number {
        return (b.value() - a.value()) / Gregorian.SECONDS_PER_DAY;
    }

    //! week of pregnancy (same keys as in the WoP widget)
    //! :valid, :countdown, :wopWeek (started week), :exactWeek, :dayInWeek, :week (displayed),
    //! :trimester (1-3, 0 if not valid), :angle, :tri2angle, :tri3angle
    function getDates() as Dictionary<Symbol, Object> {
        var due = Gregorian.moment({
            :year => propNum("year"), :month => propNum("month"),
            :day => propNum("day"), :hour => 0});
        var countdown = daysBetween(getToday(), due);
        var daysPregnant = PREGNANCY_DAYS - countdown;
        var valid = daysPregnant >= 0 && daysPregnant <= PREGNANCY_DAYS + MAX_OVERDUE_DAYS;
        if (!valid) {
            daysPregnant = 0;
        }
        var completedWeeks = daysPregnant / 7;
        var wopWeek = completedWeeks + 1;
        return {
            :valid => valid,
            :countdown => countdown,
            :week => (propNum("weekSetting") == 1) ? wopWeek : completedWeeks,
            :wopWeek => wopWeek,
            :exactWeek => completedWeeks,
            :dayInWeek => daysPregnant % 7,
            :trimester => valid ? getTrimester(wopWeek) : 0,
            :angle => getDayAngle(daysPregnant),
            // a trimester starts with the beginning of its first week
            :tri2angle => getAngle(propNum("trimester2start") - 1),
            :tri3angle => getAngle(propNum("trimester3start") - 1)
        } as Dictionary<Symbol, Object>;
    }

    //! the n-th month anniversary of y-m-d as UTC midnight (day clamped to the month length)
    private function monthDay(y as Number, m as Number, d as Number, n as Number) as Time.Moment {
        m += n - 1;
        y += m / 12;
        m = m % 12 + 1;
        var max = daysInMonth(m, y);
        return Gregorian.moment({:year => y, :month => m, :day => (d > max) ? max : d, :hour => 0});
    }

    //! age of the baby: :days, :weeks, :weekDays, :months, :monthDays, :fraction (of the year of life)
    function getBabyAge() as Dictionary<Symbol, Object> {
        var y = propNum("birthYear");
        var m = propNum("birthMonth");
        var d = propNum("birthDay");
        var today = getToday();
        var days = daysBetween(monthDay(y, m, d, 0), today);
        var months = 0;
        var monthDays = 0;
        var monthLength = 30;
        if (days > 0) {
            var t = Gregorian.utcInfo(today, Time.FORMAT_SHORT);
            months = (t.year - y) * 12 + (t.month as Number) - m;
            var last = monthDay(y, m, d, months);
            if (last.value() > today.value()) {
                months--;
                last = monthDay(y, m, d, months);
            }
            monthDays = daysBetween(last, today);
            monthLength = daysBetween(last, monthDay(y, m, d, months + 1));
        } else {
            days = 0;
        }
        return {
            :days => days, :weeks => days / 7, :weekDays => days % 7,
            :months => months, :monthDays => monthDays,
            :fraction => ((months % 12) + monthDays.toFloat() / monthLength) / 12
        } as Dictionary<Symbol, Object>;
    }

    //! trimester according to the started week; overdue weeks still belong to the 3rd trimester
    function getTrimester(week as Number) as Number {
        if (week < propNum("trimester2start")) { return 1; }
        if (week < propNum("trimester3start")) { return 2; }
        return 3;
    }

    //! day of pregnancy -> angle on the ring, so the ring grows a little every day
    //! (280 days = 360°, starting at 12 o'clock, clockwise; overdue days stay at the end)
    function getDayAngle(days as Number) as Number {
        if (days > PREGNANCY_DAYS) {
            days = PREGNANCY_DAYS;
        }
        return 90 - days * 360 / PREGNANCY_DAYS;
    }

    //! completed weeks -> angle on the ring (40 weeks = 360°, starting at 12 o'clock, clockwise)
    function getAngle(week as Number) as Number {
        return (90 - week * 9) % 360;
    }
}
