import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// Layout (all positions derived from the screen size in layout()):
//   status icons, slot 1 (inline), slot 2 (inline, date by default), time,
//   slots 3-5 (icon over value), slot 6 (inline), optional goal ring on the bezel.
class KairosView extends WatchUi.WatchFace {
    hidden var w as Number = 0;
    hidden var h as Number = 0;
    hidden var cx as Number = 0;
    hidden var topCx as Number = 0;
    hidden var timeFont as FontType = Graphics.FONT_NUMBER_HOT;
    hidden var aodFont as FontType = Graphics.FONT_NUMBER_MILD;
    hidden var slotFont as FontType = Graphics.FONT_TINY;
    hidden var secFont as FontType = Graphics.FONT_XTINY;
    hidden var slotFh as Number = 0;
    hidden var iconS as Number = 0;
    hidden var rowDx as Number = 0;
    hidden var ringR as Number = 0;
    hidden var ringPen as Number = 0;
    hidden var aodAmp as Number = 2;
    // Instinct-style subscreen [x, y, w, h] or null.
    hidden var sub as Array<Number>? = null;
    // Per-slot touch boxes [x1, y1, x2, y2], refreshed on every full draw.
    hidden var hits as Array<Array<Number>?> = new Array<Array<Number>?>[Cfg.SLOTS];
    // Row centers: status, slot 1, slot 2, time, slots 3-5, slot 6.
    hidden var ys as Array<Number> = [0, 0, 0, 0, 0, 0];
    // Seconds box [x, y, w, h] for onPartialUpdate.
    hidden var secBox as Array<Number> = [0, 0, 0, 0];

    hidden var seenStamp as Number = -1;
    hidden var lastMin as Number = -1;
    hidden var sleeping as Boolean = false;
    hidden var burnIn as Boolean = false;
    var partialOk as Boolean = false;

    function initialize() {
        WatchFace.initialize();
        var ds = System.getDeviceSettings();
        burnIn = (ds has :requiresBurnInProtection) && ds.requiresBurnInProtection;
        partialOk = WatchUi.WatchFace has :onPartialUpdate;
        if (WatchUi has :getSubscreen) {
            var b = WatchUi.getSubscreen();
            if (b != null) {
                sub = [b.x as Number, b.y as Number, b.width, b.height];
            }
        }
    }

    function onLayout(dc as Dc) as Void {
        layout(dc);
    }

    function layout(dc as Dc) as Void {
        w = dc.getWidth();
        h = dc.getHeight();
        cx = w / 2;
        topCx = sub != null ? sub[0] / 2 : cx;
        slotFont = Cfg.large ? Graphics.FONT_SMALL : Graphics.FONT_TINY;
        slotFh = dc.getFontHeight(slotFont);
        iconS = slotFh * 6 / 10;
        rowDx = w * 27 / 100;
        secFont = Cfg.large ? Graphics.FONT_TINY : Graphics.FONT_XTINY;
        var fonts = [Graphics.FONT_NUMBER_THAI_HOT, Graphics.FONT_NUMBER_HOT, Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD];
        timeFont = fit(dc, fonts, w * (Cfg.large ? 76 : 62) / 100, h * (Cfg.large ? 34 : 28) / 100);
        aodFont = fit(dc, fonts, w * 50 / 100, h * 22 / 100);
        // Rows keep their screen fractions unless the fonts are too tall; then they stack from the time outward.
        // Number fonts carry internal leading: the digits cover about 72% of the font height.
        var timeY = h * 48 / 100;
        var half = dc.getFontHeight(timeFont) * 36 / 100;
        var dateY = least(h * 31 / 100, timeY - half - slotFh * 55 / 100);
        var topY = least(h * 215 / 1000, dateY - slotFh);
        var rowY = -least(-h * 69 / 100, -(timeY + half + slotFh * 85 / 100));
        ys = [least(h * 11 / 100, topY - slotFh * 85 / 100), topY, dateY, timeY, rowY,
            -least(-h * 86 / 100, -(rowY + slotFh * 15 / 10))];
        var m = w < h ? w : h;
        ringPen = m / 70 > 2 ? m / 70 : 2;
        // No ring on subscreen devices: it would cut through the subscreen window.
        ringR = sub == null ? m / 2 - ringPen / 2 - 1 : 0;
        // Larger than the digit stroke width (about 1/8 of a number font's height).
        aodAmp = dc.getFontHeight(aodFont) / 8;
        seenStamp = Cfg.stamp;
    }

    hidden function least(a as Number, b as Number) as Number {
        return a < b ? a : b;
    }

    // Largest font whose "00:00" fits in maxW x maxH, else the smallest candidate.
    hidden function fit(dc as Dc, fonts as Array<FontType>, maxW as Number, maxH as Number) as FontType {
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels("00:00", fonts[i]) <= maxW && dc.getFontHeight(fonts[i]) <= maxH) {
                return fonts[i];
            }
        }
        return fonts[fonts.size() - 1];
    }

    function onUpdate(dc as Dc) as Void {
        if (seenStamp != Cfg.stamp) {
            layout(dc);
            Data.invalidate();
        }
        var clock = System.getClockTime();
        if (clock.min != lastMin) {
            lastMin = clock.min;
            Data.invalidate();
        }
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.clearClip();
        if (sleeping && burnIn) {
            drawAod(dc, clock);
            return;
        }
        dc.setColor(Cfg.bg, Cfg.bg);
        dc.clear();
        drawRing(dc);
        if (Cfg.status) {
            drawStatus(dc, topCx, ys[0]);
        }
        var slots = Cfg.slots;
        if (sub != null) {
            drawStacked(dc, 0, slots[0], sub[0] + sub[2] / 2, sub[1] + sub[3] / 2);
        } else {
            drawInline(dc, 0, slots[0], cx, ys[1]);
        }
        drawInline(dc, 1, slots[1], topCx, ys[2]);
        var time = Fmt.time(clock.hour, clock.min, System.getDeviceSettings().is24Hour);
        var timeY = ys[3];
        dc.setColor(Cfg.fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, timeY, timeFont, time, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var secW = dc.getTextWidthInPixels("88", secFont) + 2;
        var secH = dc.getFontHeight(secFont);
        secBox = [cx + dc.getTextWidthInPixels(time, timeFont) / 2 + 4, timeY + dc.getFontHeight(timeFont) / 5 - secH / 2, secW, secH];
        if (Cfg.seconds && (!sleeping || partialOk)) {
            drawSeconds(dc, clock.sec);
        }
        var rowY = ys[4];
        for (var i = 0; i < 3; i++) {
            drawStacked(dc, i + 2, slots[i + 2], cx + (i - 1) * rowDx, rowY);
        }
        drawInline(dc, 5, slots[5], cx, ys[5]);
    }

    // Low-power AMOLED: dim time (and optional date) only, shifted every minute.
    hidden function drawAod(dc as Dc, clock as System.ClockTime) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var off = Fmt.clockShift(clock.hour * 60 + clock.min, aodAmp);
        var y = h / 2 + off[1];
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + off[0], y, aodFont, Fmt.time(clock.hour, clock.min, System.getDeviceSettings().is24Hour),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        if (Cfg.aodDate) {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx + off[0], y + dc.getFontHeight(aodFont) / 2 + 4, Graphics.FONT_XTINY, Data.text(Cfg.DATE),
                Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    hidden function drawRing(dc as Dc) as Void {
        if (ringR <= 0 || Cfg.ring == 0) {
            return;
        }
        dc.setPenWidth(ringPen);
        var cy = h / 2;
        if (Cfg.dim != Cfg.bg) {
            dc.setColor(Cfg.dim, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(cx, cy, ringR);
        }
        var p = Data.ringRatio();
        dc.setColor(Cfg.accent, Graphics.COLOR_TRANSPARENT);
        if (p >= 1) {
            dc.drawCircle(cx, cy, ringR);
        } else if (p > 0) {
            var end = (90 - p * 360).toNumber();
            end = end < 0 ? end + 360 : end;
            // drawArc truncates angles and draws a full circle when start == end, which would show 100% early.
            dc.drawArc(cx, cy, ringR, Graphics.ARC_CLOCKWISE, 90, end == 90 ? 91 : end);
        }
    }

    // Bluetooth (dim when disconnected), Do Not Disturb and alarm (only when active).
    hidden function drawStatus(dc as Dc, x as Number, y as Number) as Void {
        var ds = System.getDeviceSettings();
        var icons = [] as Array<Number>;
        if (ds.phoneConnected || Cfg.dim != Cfg.bg) {
            icons.add(Icons.BLUETOOTH);
        }
        if ((ds has :doNotDisturb) && ds.doNotDisturb) {
            icons.add(Icons.DND);
        }
        if (ds.alarmCount > 0) {
            icons.add(Icons.ALARM);
        }
        var s = iconS * 8 / 10;
        var step = s * 17 / 10;
        var x0 = x - (icons.size() - 1) * step / 2;
        for (var i = 0; i < icons.size(); i++) {
            var color = (icons[i] == Icons.BLUETOOTH && !ds.phoneConnected) ? Cfg.dim : Cfg.fg;
            Icons.draw(dc, icons[i], x0 + i * step, y, s, color, Cfg.bg);
        }
    }

    // Icon left of the value, centered on x. The date is drawn without an icon.
    hidden function drawInline(dc as Dc, slot as Number, type as Number, x as Number, y as Number) as Void {
        hits[slot] = null;
        if (type == Cfg.NONE) {
            return;
        }
        var text = Data.text(type);
        var icon = type != Cfg.DATE;
        var gap = iconS / 3;
        var ph = slotFh * 115 / 100;
        // Room at the capsule's outer edge (round screens narrow there), minus icon and capsule padding.
        var edge = y > h / 2 ? y + ph / 2 : y - ph / 2;
        var room = 2 * (x == cx ? halfChord(edge) : x) - 3 * iconS - (icon ? iconS + gap : 0);
        var font = fitFont(dc, text, room);
        var tw = dc.getTextWidthInPixels(text, font);
        var total = icon ? iconS + gap + tw : tw;
        var left = x - total / 2;
        if (icon && Cfg.glass) {
            panel(dc, left - gap * 2, y - ph / 2, total + gap * 4, ph, ph / 2);
        }
        if (icon) {
            Icons.draw(dc, iconKind(type), left + iconS / 2, y, iconS, Cfg.accent, iconBg());
        }
        dc.setColor(Cfg.fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + total - tw, y, font, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        hits[slot] = [left - gap, y - slotFh / 2, left + total + gap, y + slotFh / 2];
    }

    // Icon above the value, centered on x. The date shows weekday over day number.
    hidden function drawStacked(dc as Dc, slot as Number, type as Number, x as Number, y as Number) as Void {
        hits[slot] = null;
        if (type == Cfg.NONE) {
            return;
        }
        var top = y - slotFh * 55 / 100;
        var bottom = y + slotFh * 35 / 100;
        if (Cfg.glass) {
            var tw = rowDx * 9 / 10;
            var ty = top - iconS * 85 / 100;
            panel(dc, x - tw / 2, ty, tw, bottom + slotFh / 2 - ty, tw / 4);
        }
        var text;
        if (type == Cfg.DATE) {
            var parts = Data.dayParts();
            dc.setColor(Cfg.accent, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, top, Graphics.FONT_XTINY, parts[0], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            text = parts[1];
        } else {
            text = Data.text(type); // first: it decides the weather/sun icon variant
            Icons.draw(dc, iconKind(type), x, top, iconS, Cfg.accent, iconBg());
        }
        dc.setColor(Cfg.fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, bottom, fitFont(dc, text, rowDx * 9 / 10 - iconS / 2), text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var half = rowDx / 2;
        hits[slot] = [x - half, top - iconS, x + half, bottom + slotFh / 2];
    }

    // Slot font, or the largest smaller font that keeps `text` within maxW (XTINY as the last resort).
    hidden function fitFont(dc as Dc, text as String, maxW as Number) as FontType {
        var fonts = [slotFont, Graphics.FONT_TINY, Graphics.FONT_XTINY];
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(text, fonts[i]) <= maxW) {
                return fonts[i];
            }
        }
        return Graphics.FONT_XTINY;
    }

    // Half the visible screen width at row y (round screens narrow toward top and bottom).
    hidden function halfChord(y as Number) as Number {
        if (System.getDeviceSettings().screenShape != System.SCREEN_SHAPE_ROUND) {
            return cx;
        }
        var r = w / 2;
        var dy = y - h / 2;
        return dy * dy >= r * r ? 0 : Math.sqrt(r * r - dy * dy).toNumber();
    }

    // Glass capsule or tile: dark fill, thin rim, brighter rim on the upper part as if lit from above.
    hidden function panel(dc as Dc, x as Number, y as Number, pw as Number, ph as Number, r as Number) as Void {
        dc.setColor(Cfg.GLASS_FILL, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, pw, ph, r);
        dc.setPenWidth(1);
        dc.setColor(Cfg.GLASS_RIM, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(x, y, pw, ph, r);
        dc.setClip(x, y, pw, ph * 2 / 5);
        dc.setColor(Cfg.GLASS_SPECULAR, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(x, y, pw, ph, r);
        dc.clearClip();
    }

    // Background behind icons, used for their cut-out details.
    hidden function iconBg() as Number {
        return Cfg.glass ? Cfg.GLASS_FILL : Cfg.bg;
    }

    hidden function iconKind(type as Number) as Number {
        if (type == Cfg.WEATHER) {
            return Icons.WEATHER_BASE + Data.weatherCategory;
        }
        if (type == Cfg.SUN) {
            return Data.sunrise ? Icons.SUNRISE : Icons.SUNSET;
        }
        return type;
    }

    hidden function drawSeconds(dc as Dc, sec as Number) as Void {
        dc.setColor(Cfg.bg, Cfg.bg);
        dc.fillRectangle(secBox[0], secBox[1], secBox[2], secBox[3]);
        dc.setColor(Cfg.accent, Graphics.COLOR_TRANSPARENT);
        dc.drawText(secBox[0], secBox[1], secFont, sec.format("%02d"), Graphics.TEXT_JUSTIFY_LEFT);
    }

    // MIP low-power seconds: redraw only the seconds box.
    function onPartialUpdate(dc as Dc) as Void {
        if (!Cfg.seconds || !partialOk || burnIn) {
            return;
        }
        dc.setClip(secBox[0], secBox[1], secBox[2], secBox[3]);
        drawSeconds(dc, System.getClockTime().sec);
        dc.clearClip();
    }

    // Slot type under (x, y), or Cfg.NONE.
    function slotAt(x as Number, y as Number) as Number {
        for (var i = 0; i < Cfg.SLOTS; i++) {
            var b = hits[i];
            if (b != null && x >= b[0] && x <= b[2] && y >= b[1] && y <= b[3]) {
                return Cfg.slots[i];
            }
        }
        return Cfg.NONE;
    }

    function onEnterSleep() as Void {
        sleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        sleeping = false;
        WatchUi.requestUpdate();
    }
}
