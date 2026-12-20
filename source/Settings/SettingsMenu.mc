import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.WatchUi;

const MAX_NAME_LENGTH = 20;

//! On-device settings menu (accessible via "Customize" in the watch face picker)
class SettingsMenu extends WatchUi.Menu2 {

    public function initialize() {
        Menu2.initialize({:title => Rez.Strings.menuTitle});
        addItem(new WatchUi.MenuItem(Rez.Strings.group1Title, null, :dueDate, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.group3Title, null, :lmp, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.SettingsAreaTitle, null, :weekSetting, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.SettingsTri2, null, :tri2, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.SettingsTri3, null, :tri3, null));
        addItem(new WatchUi.ToggleMenuItem(Rez.Strings.SettingsBornTitle, null, :born, $.isBorn(), null));
        addItem(new WatchUi.MenuItem(Rez.Strings.birthDate, null, :birth, null));
        if (WatchUi has :TextPicker) {
            addItem(new WatchUi.MenuItem(Rez.Strings.babyName, null, :name, null));
        }
        addItem(new WatchUi.ToggleMenuItem(Rez.Strings.SettingsShowWeek, null, :showWeek, $.propBool("showWeek", true), null));
        addItem(new WatchUi.ToggleMenuItem(Rez.Strings.SettingsShowCountdown, null, :showCountdown, $.propBool("showCountdown", true), null));
        addItem(new WatchUi.MenuItem(Rez.Strings.SettingsSlot1, null, :slot1, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.SettingsSlot2, null, :slot2, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.SettingsSlot3, null, :slot3, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.setupRestart, null, :setup, null));
        // version below the title, selecting it opens the about page with the contact
        addItem(new WatchUi.MenuItem(Rez.Strings.aboutTitle, APP_VERSION, :about, null));
        updateSubLabels();
    }

    public function onShow() as Void {
        updateSubLabels();
    }

    public function updateSubLabels() as Void {
        setSub(:dueDate, $.formatDate($.propNum("day"), $.propNum("month"), $.propNum("year")));
        setSub(:lmp, $.formatDate($.propNum("lmpDay"), $.propNum("lmpMonth"), $.propNum("lmpYear")));
        var areaId = ($.propNum("weekSetting") == 1) ? Rez.Strings.SettingsArea0 : Rez.Strings.SettingsArea1;
        setSub(:weekSetting, WatchUi.loadResource(areaId) as String);
        var week = WatchUi.loadResource(Rez.Strings.weekLabel) as String;
        setSub(:tri2, week + " " + $.propNum("trimester2start"));
        setSub(:tri3, week + " " + $.propNum("trimester3start"));
        setToggle(:born, $.isBorn());
        setToggle(:showWeek, $.propBool("showWeek", true));
        setToggle(:showCountdown, $.propBool("showCountdown", true));
        var slotIds = [:slot1, :slot2, :slot3] as Array<Symbol>;
        for (var i = 0; i < 3; i++) {
            setSub(slotIds[i], WatchUi.loadResource($.dataName($.slotType(i))) as String);
        }
        setSub(:birth, $.formatDate($.propNum("birthDay"), $.propNum("birthMonth"), $.propNum("birthYear")));
        var name = $.babyName();
        setSub(:name, (name != null) ? name : (WatchUi.loadResource(Rez.Strings.nameNotSet) as String));
    }

    private function setToggle(id as Symbol, enabled as Boolean) as Void {
        var idx = findItemById(id);
        if (idx >= 0) {
            var toggle = getItem(idx) as ToggleMenuItem;
            toggle.setEnabled(enabled);
            updateItem(toggle, idx);
        }
    }

    private function setSub(id as Symbol, text as String) as Void {
        var idx = findItemById(id);
        if (idx >= 0) {
            var item = getItem(idx) as MenuItem;
            item.setSubLabel(text);
            updateItem(item, idx);
        }
    }
}

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    public function initialize() {
        Menu2InputDelegate.initialize();
    }

    public function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == :dueDate) {
            WatchUi.pushView(new DatePicker(:dueDate), new DatePickerDelegate(:dueDate, null), WatchUi.SLIDE_LEFT);
        } else if (id == :lmp) {
            WatchUi.pushView(new DatePicker(:lmp), new DatePickerDelegate(:lmp, null), WatchUi.SLIDE_LEFT);
        } else if (id == :weekSetting) {
            var next = ($.propNum("weekSetting") == 1) ? 0 : 1;
            Properties.setValue("weekSetting", next);
            var areaId = (next == 1) ? Rez.Strings.SettingsArea0 : Rez.Strings.SettingsArea1;
            item.setSubLabel(WatchUi.loadResource(areaId) as String);
            (Application.getApp() as PregnancyWatchApp).notifySettingsChanged();
        } else if (id == :tri2) {
            WatchUi.pushView(new NumberPicker("trimester2start", 12, 14, Rez.Strings.SettingsTri2),
                new NumberPickerDelegate("trimester2start"), WatchUi.SLIDE_LEFT);
        } else if (id == :tri3) {
            WatchUi.pushView(new NumberPicker("trimester3start", 26, 29, Rez.Strings.SettingsTri3),
                new NumberPickerDelegate("trimester3start"), WatchUi.SLIDE_LEFT);
        } else if (id == :born) {
            if (item instanceof ToggleMenuItem) {
                Properties.setValue("born", item.isEnabled());
                (Application.getApp() as PregnancyWatchApp).notifySettingsChanged();
            }
        } else if (id == :showWeek || id == :showCountdown) {
            if (item instanceof ToggleMenuItem) {
                Properties.setValue((id == :showWeek) ? "showWeek" : "showCountdown", item.isEnabled());
                (Application.getApp() as PregnancyWatchApp).notifySettingsChanged();
            }
        } else if (id == :slot1 || id == :slot2 || id == :slot3) {
            var slot = (id == :slot1) ? 0 : ((id == :slot2) ? 1 : 2);
            WatchUi.pushView(new DataFieldMenu(slot), new DataFieldMenuDelegate(slot), WatchUi.SLIDE_LEFT);
        } else if (id == :birth) {
            WatchUi.pushView(new DatePicker(:birth), new DatePickerDelegate(:birth, null), WatchUi.SLIDE_LEFT);
        } else if (id == :name) {
            if (WatchUi has :TextPicker) {
                var name = $.babyName();
                WatchUi.pushView(new WatchUi.TextPicker((name != null) ? name : ""), new BabyNameDelegate(), WatchUi.SLIDE_LEFT);
            }
        } else if (id == :setup) {
            new SetupFlow(false).start();
        } else if (id == :about) {
            WatchUi.pushView(new AboutView(), new WatchUi.BehaviorDelegate(), WatchUi.SLIDE_LEFT);
        }
    }

    public function onBack() as Void {
        (Application.getApp() as PregnancyWatchApp).notifySettingsChanged();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class BabyNameDelegate extends WatchUi.TextPickerDelegate {

    public function initialize() {
        TextPickerDelegate.initialize();
    }

    public function onTextEntered(text as String, changed as Boolean) as Boolean {
        if (text.length() > MAX_NAME_LENGTH) {
            text = text.substring(0, MAX_NAME_LENGTH) as String;
        }
        Properties.setValue("babyName", text);
        (Application.getApp() as PregnancyWatchApp).notifySettingsChanged();
        return true;
    }

    public function onCancel() as Boolean {
        return true;
    }
}

//! list of all data types for one of the three fields at the bottom
class DataFieldMenu extends WatchUi.Menu2 {

    public function initialize(slot as Number) {
        var titles = [Rez.Strings.SettingsSlot1, Rez.Strings.SettingsSlot2, Rez.Strings.SettingsSlot3] as Array<ResourceId>;
        Menu2.initialize({:title => titles[slot]});
        for (var i = 0; i < DATA_COUNT; i++) {
            addItem(new WatchUi.MenuItem($.dataName(i), null, i, null));
        }
        setFocus($.slotType(slot));
    }
}

class DataFieldMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _slot as Number;

    public function initialize(slot as Number) {
        Menu2InputDelegate.initialize();
        _slot = slot;
    }

    public function onSelect(item as MenuItem) as Void {
        Properties.setValue(SLOT_KEYS[_slot] as String, item.getId() as Number);
        (Application.getApp() as PregnancyWatchApp).notifySettingsChanged();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
