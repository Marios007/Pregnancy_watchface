import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Guided setup wizard on the watch:
//! 1. Choose due date or last period
//! 2. Pick the date
//! 3. Choose week counting style (started week vs. completed weeks)
//! 4. Summary screen with the trimester ring and calculated week + due date
class SetupFlow {

    private var _isInitial as Boolean;
    private var _mode as Symbol = :dueDate;

    public function initialize(isInitial as Boolean) {
        _isInitial = isInitial;
    }

    public function createStartMenu() as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({:title => Rez.Strings.setupTitle});
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.group1Title, Rez.Strings.setupDueSub, :dueDate, null));
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.group3Title, Rez.Strings.setupLmpSub, :lmp, null));
        if (_isInitial) {
            menu.addItem(new WatchUi.MenuItem(Rez.Strings.menuTitle, null, :menu, null));
        }
        return menu;
    }

    //! push the first step when started from the settings menu
    public function start() as Void {
        WatchUi.pushView(createStartMenu(), new SetupStartDelegate(self), WatchUi.SLIDE_LEFT);
    }

    public function showStart(transition as SlideType) as Void {
        WatchUi.switchToView(createStartMenu(), new SetupStartDelegate(self), transition);
    }

    public function showDatePicker(mode as Symbol?, transition as SlideType) as Void {
        if (mode != null) {
            _mode = mode;
        }
        WatchUi.switchToView(new DatePicker(_mode), new DatePickerDelegate(_mode, self), transition);
    }

    public function showWeekSetting(transition as SlideType) as Void {
        var menu = new WatchUi.Menu2({:title => Rez.Strings.SettingsAreaTitle});
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SettingsArea0, null, :started, null));
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SettingsArea1, null, :completed, null));
        menu.setFocus(($.propNum("weekSetting") == 1) ? 0 : 1);
        WatchUi.switchToView(menu, new SetupWeekDelegate(self), transition);
    }

    public function showSummary() as Void {
        WatchUi.switchToView(new SetupDoneView(), new SetupDoneDelegate(), WatchUi.SLIDE_LEFT);
    }

    public function openSettingsMenu() as Void {
        WatchUi.switchToView(new SettingsMenu(), new SettingsMenuDelegate(), WatchUi.SLIDE_LEFT);
    }

    public function cancel() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class SetupStartDelegate extends WatchUi.Menu2InputDelegate {

    private var _flow as SetupFlow;

    public function initialize(flow as SetupFlow) {
        Menu2InputDelegate.initialize();
        _flow = flow;
    }

    public function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == :dueDate || id == :lmp) {
            _flow.showDatePicker(id as Symbol, WatchUi.SLIDE_LEFT);
        } else if (id == :menu) {
            _flow.openSettingsMenu();
        }
    }

    public function onBack() as Void {
        _flow.cancel();
    }
}

class SetupWeekDelegate extends WatchUi.Menu2InputDelegate {

    private var _flow as SetupFlow;

    public function initialize(flow as SetupFlow) {
        Menu2InputDelegate.initialize();
        _flow = flow;
    }

    public function onSelect(item as MenuItem) as Void {
        Properties.setValue("weekSetting", (item.getId() == :started) ? 1 : 0);
        (Application.getApp() as PregnancyWatchApp).notifySettingsChanged();
        _flow.showSummary();
    }

    public function onBack() as Void {
        _flow.showDatePicker(null, WatchUi.SLIDE_RIGHT);
    }
}

//! Summary screen at the end of the setup wizard, styled with the WoP trimester ring
class SetupDoneView extends WatchUi.View {

    private var _calc as PregnancyCalc;
    private var _drawer as RingDrawer;
    private var _sweep as Sweep = new Sweep();

    public function initialize() {
        View.initialize();
        _calc = new PregnancyCalc();
        _drawer = new RingDrawer();
    }

    public function onShow() as Void {
        _sweep.start();
    }

    public function onHide() as Void {
        _sweep.stop();
    }

    public function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var dates = _calc.getDates();
        var tri = dates[:trimester] as Number;
        _drawer.drawPregnancy(dc, dates, _sweep.part());

        dc.setColor($.trimesterColor(tri), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.23, Graphics.FONT_SMALL, WatchUi.loadResource(Rez.Strings.setupDoneTitle) as String, center);

        var weekText = Lang.format(WatchUi.loadResource(Rez.Strings.weekFormat) as String,
            [dates[:week], dates[:exactWeek], dates[:dayInWeek]]);
        var weekFont = (dc.getTextWidthInPixels(weekText, Graphics.FONT_TINY) <= w * 0.80)
            ? Graphics.FONT_TINY : Graphics.FONT_XTINY;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.39, weekFont, weekText, center);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.54, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.group1Title) as String, center);

        var dueText = $.formatDate($.propNum("day"), $.propNum("month"), $.propNum("year"));
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.65, Graphics.FONT_TINY, dueText, center);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.80, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.setupHint) as String, center);
    }
}

class SetupDoneDelegate extends WatchUi.BehaviorDelegate {

    public function initialize() {
        BehaviorDelegate.initialize();
    }

    public function onSelect() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    public function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
