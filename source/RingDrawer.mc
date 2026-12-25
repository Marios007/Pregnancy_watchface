import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

//! The ring of the WoP widget around the edge of the watch face:
//! pregnancy = 40 weeks in the trimester colors, baby mode = the year of life in 12 months.
class RingDrawer {

    private const GAP = 2;
    private var _dim as Array<Number>;

    function initialize() {
        var settings = System.getDeviceSettings();
        var amoled = (settings has :requiresBurnInProtection) && settings.requiresBurnInProtection;
        _dim = (amoled ? $.DIM_AMOLED : $.DIM_MIP) as Array<Number>;
    }

    //! line widths, relative to the screen; the black gaps are wider than the ring
    //! so they cut through it cleanly
    private function ringWidth(dc as Dc) as Number {
        return max(dc.getWidth() / 34, 4);
    }

    private function cutWidth(dc as Dc) as Number {
        return max(dc.getWidth() / 22, 6);
    }

    //! radius of the white dot at the current position
    private function dotRadius(dc as Dc) as Number {
        return max(dc.getWidth() / 48, 4);
    }

    private function max(a as Number, b as Number) as Number {
        return (a > b) ? a : b;
    }

    //! the dot runs flush along the edge of the screen
    private function radius(dc as Dc) as Number {
        var w = dc.getWidth();
        var h = dc.getHeight();
        return ((w < h) ? w : h) / 2 - dotRadius(dc) - 1;
    }

    //! width of the free space inside the ring at the distance dy from the center
    function innerWidth(dc as Dc, dy as Float) as Number {
        var r = radius(dc) - dotRadius(dc) - max(dc.getWidth() / 120, 2);
        return (dy < r) ? (2 * Math.sqrt(r * r - dy * dy)).toNumber() : 0;
    }

    //! arc from angle a clockwise to angle b (90 = top); empty if there is nothing to draw
    private function arc(dc as Dc, cx as Number, cy as Number, r as Number, a as Number, b as Number, color as Number) as Void {
        if (a > b) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, a, b);
        }
    }

    //! the three trimesters in their colors: bright up to today, dark for the time to come,
    //! black gaps between them and a white dot for today
    //! @param part share of the way from the top to today, see Sweep
    function drawPregnancy(dc as Dc, dates as Dictionary<Symbol, Object>, part as Float) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var r = radius(dc);
        var trimester = dates[:trimester] as Number;
        var angle = (trimester != 0) ? sweepAngle(dates[:angle] as Number, part) : 90;
        var borders = [90, dates[:tri2angle] as Number, dates[:tri3angle] as Number, -270] as Array<Number>;
        var colors = [$.TRI1_COLOR, $.TRI2_COLOR, $.TRI3_COLOR] as Array<Number>;
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setPenWidth(ringWidth(dc));
        for (var i = 0; i < 3; i++) {
            var from = borders[i];
            var to = borders[i + 1];
            var now = (angle > from) ? from : ((angle < to) ? to : angle);
            arc(dc, cx, cy, r, now, to, _dim[i]);
            arc(dc, cx, cy, r, from, now, colors[i]);
        }

        dc.setPenWidth(cutWidth(dc));
        for (var i = 0; i < 3; i++) {
            arc(dc, cx, cy, r, borders[i] + GAP, borders[i] - GAP, Graphics.COLOR_BLACK);
        }
        if (trimester != 0) {
            drawDot(dc, cx, cy, r, angle);
        }
    }

    //! baby mode: the current year of life as a ring of 12 months, bright up to today
    function drawBaby(dc as Dc, fraction as Float, part as Float) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var r = radius(dc);
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        var angle = sweepAngle(90 - (fraction * 360).toNumber(), part);
        dc.setPenWidth(ringWidth(dc));
        arc(dc, cx, cy, r, angle, -270, _dim[3]);
        arc(dc, cx, cy, r, 90, angle, $.BABY_COLOR);
        dc.setPenWidth(cutWidth(dc));
        for (var a = 90; a > -270; a -= 30) {
            var gap = (a == 90) ? GAP : 1;
            arc(dc, cx, cy, r, a + gap, a - gap, Graphics.COLOR_BLACK);
        }
        drawDot(dc, cx, cy, r, angle);
    }

    private function sweepAngle(angle as Number, part as Float) as Number {
        return 90 - ((90 - angle) * part).toNumber();
    }

    //! white dot with a black edge at the current position on the ring
    private function drawDot(dc as Dc, cx as Number, cy as Number, r as Number, angle as Number) as Void {
        var rad = Math.toRadians(angle);
        var x = (cx + r * Math.cos(rad) + 0.5).toNumber();
        var y = (cy - r * Math.sin(rad) + 0.5).toNumber();
        var dot = dotRadius(dc);
        dc.setPenWidth(1);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, dot + max(dot / 2, 2));
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, dot);
    }
}
