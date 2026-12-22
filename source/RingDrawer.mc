import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

//! The ring of the WoP widget around the edge of the watch face:
//! pregnancy = 40 weeks in the trimester colors, baby mode = the year of life in 12 months.
class RingDrawer {

    private const GAP = 2;

    function initialize() {
    }

    //! line widths, relative to the screen: thin grey track, the progress a bit stronger,
    //! black gaps and the marker wider than the progress so they cut through it cleanly
    private function trackWidth(dc as Dc) as Number {
        return max(dc.getWidth() / 52, 3);
    }

    private function progressWidth(dc as Dc) as Number {
        return max(dc.getWidth() / 34, 4);
    }

    private function cutWidth(dc as Dc) as Number {
        return max(dc.getWidth() / 22, 6);
    }

    private function max(a as Number, b as Number) as Number {
        return (a > b) ? a : b;
    }

    //! the progress line runs flush along the edge of the screen
    private function radius(dc as Dc) as Number {
        var w = dc.getWidth();
        var h = dc.getHeight();
        return ((w < h) ? w : h) / 2 - progressWidth(dc) / 2;
    }

    //! width of the free space inside the ring at the distance dy from the center
    function innerWidth(dc as Dc, dy as Float) as Number {
        var r = radius(dc) - progressWidth(dc) / 2 - max(dc.getWidth() / 120, 2);
        return (dy < r) ? (2 * Math.sqrt(r * r - dy * dy)).toNumber() : 0;
    }

    //! grey ring, progress in the trimester colors, gaps at the trimester borders, white marker
    function drawPregnancy(dc as Dc, dates as Dictionary<Symbol, Object>) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var r = radius(dc);
        var trimester = dates[:trimester] as Number;
        var angle = dates[:angle] as Number;
        var tri2 = dates[:tri2angle] as Number;
        var tri3 = dates[:tri3angle] as Number;
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(trackWidth(dc));
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 0, 360);

        dc.setPenWidth(progressWidth(dc));
        if (trimester == 1 && angle < 90) { // on day 0 there is nothing to fill yet
            dc.setColor($.TRI1_COLOR, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 90, angle);
        } else if (trimester == 2) {
            dc.setColor($.TRI1_COLOR, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 90, tri2);
            dc.setColor($.TRI2_COLOR, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, tri2 + GAP, angle);
        } else if (trimester == 3) {
            dc.setColor($.TRI1_COLOR, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 90, tri2);
            dc.setColor($.TRI2_COLOR, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, tri2 + GAP, tri3 + GAP);
            dc.setColor($.TRI3_COLOR, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, tri3 + GAP, angle);
        }

        // black gaps: start and trimester borders
        dc.setPenWidth(cutWidth(dc));
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 92, 88);
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, tri2 + GAP, tri2 - GAP);
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, tri3 + GAP, tri3 - GAP);
        if (trimester != 0) {
            drawMarker(dc, cx, cy, r, angle);
        }
    }

    //! baby mode: the current year of life as a ring of 12 months, filled up to today
    function drawBaby(dc as Dc, fraction as Float) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var r = radius(dc);
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(trackWidth(dc));
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 0, 360);
        var angle = 90 - (fraction * 360).toNumber();
        if (angle < 89) {
            dc.setColor($.BABY_COLOR, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(progressWidth(dc));
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 90, angle);
        }
        dc.setPenWidth(cutWidth(dc));
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 92, 88);
        for (var a = 60; a > -270; a -= 30) {
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, a + 1, a - 1);
        }
        drawMarker(dc, cx, cy, r, angle);
    }

    //! white mark at the current position on the ring
    private function drawMarker(dc as Dc, cx as Number, cy as Number, r as Number, angle as Number) as Void {
        dc.setPenWidth(cutWidth(dc));
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, angle + 2, angle - 2);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, angle + 3, angle + 2);
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, angle - 2, angle - 3);
    }
}
