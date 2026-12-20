import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

const CONTACT_EMAIL = "wop.garmin@outlook.com";

//! About page, opened from the last item of the settings menu:
//! app name, version and contact (same layout as the about page of the WoP widget)
class AboutView extends WatchUi.View {

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var w = dc.getWidth();
        var cx = w / 2;
        var spacing = (dc.getHeight() < 160) ? 1.1 : 1.3;
        var line = dc.getFontHeight(Graphics.FONT_XTINY) * spacing;
        var y = dc.getHeight() / 2.5;
        var justify = Graphics.TEXT_JUSTIFY_CENTER;

        // the app name is long in some languages: take the largest font that fits
        var name = WatchUi.loadResource(Rez.Strings.AppName) as String;
        var fonts = [Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY] as Array<FontDefinition>;
        var font = Graphics.FONT_XTINY;
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(name, fonts[i]) <= w * 0.8) {
                font = fonts[i];
                break;
            }
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y - dc.getFontHeight(font) * spacing * spacing, font, name, justify);

        dc.drawText(cx, y, Graphics.FONT_XTINY, APP_VERSION, justify);
        y += line;
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.aboutBy) as String, justify);
        y += line;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y, Graphics.FONT_XTINY, CONTACT_EMAIL, justify);
    }
}
