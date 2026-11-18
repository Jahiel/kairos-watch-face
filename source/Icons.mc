import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Resolution-independent icons drawn with primitives, so no bitmap per screen size is needed.
// Slot icons reuse the Cfg slot type ids; extra glyphs below start at 20.
module Icons {
    enum {
        BLUETOOTH = 20, DND, ALARM,
        WEATHER_BASE = 30, // + Fmt.weatherCategory()
        SUNRISE = 40, SUNSET
    }

    // Draws icon `kind` centered on (x, y) within a box of `s` pixels, using `color` on background `bg`.
    function draw(dc as Dc, kind as Number, x as Number, y as Number, s as Number, color as Number, bg as Number) as Void {
        var h = s / 2.0;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(s / 8 > 1 ? s / 8 : 1);
        switch (kind) {
            case Cfg.DATE:
                dc.drawRectangle(x - h, y - h * 0.8, s, h * 1.8);
                dc.fillRectangle(x - h, y - h * 0.8, s, h * 0.5);
                break;
            case Cfg.BATTERY:
            case Cfg.BATTERY_DAYS:
                dc.drawRectangle(x - h, y - h * 0.5, s * 0.9, h);
                dc.fillRectangle(x + h * 0.8, y - h * 0.2, h * 0.2, h * 0.4);
                dc.fillRectangle(x - h * 0.7, y - h * 0.25, h, h * 0.5);
                break;
            case Cfg.STEPS:
                dc.fillEllipse(x - h * 0.45, y + h * 0.2, h * 0.3, h * 0.55);
                dc.fillEllipse(x + h * 0.45, y - h * 0.25, h * 0.3, h * 0.55);
                break;
            case Cfg.HEART_RATE:
                dc.fillCircle(x - h * 0.45, y - h * 0.3, h * 0.5);
                dc.fillCircle(x + h * 0.45, y - h * 0.3, h * 0.5);
                dc.fillPolygon([[x - h * 0.93, y - h * 0.1], [x + h * 0.93, y - h * 0.1], [x, y + h * 0.9]]);
                break;
            case Cfg.BODY_BATTERY:
                dc.fillPolygon([[x + h * 0.25, y - h], [x - h * 0.6, y + h * 0.15], [x - h * 0.05, y + h * 0.15],
                    [x - h * 0.25, y + h], [x + h * 0.6, y - h * 0.15], [x + h * 0.05, y - h * 0.15]]);
                break;
            case Cfg.STRESS:
                dc.drawLine(x - h, y, x - h * 0.5, y - h * 0.6);
                dc.drawLine(x - h * 0.5, y - h * 0.6, x, y + h * 0.6);
                dc.drawLine(x, y + h * 0.6, x + h * 0.5, y - h * 0.6);
                dc.drawLine(x + h * 0.5, y - h * 0.6, x + h, y);
                break;
            case Cfg.CALORIES:
                dc.fillCircle(x, y + h * 0.35, h * 0.6);
                dc.fillPolygon([[x - h * 0.6, y + h * 0.25], [x, y - h], [x + h * 0.6, y + h * 0.25]]);
                // Inner cut-out tells the flame apart from the precipitation drop.
                dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x, y + h * 0.5, h * 0.25);
                break;
            case Cfg.PRECIPITATION:
                dc.fillCircle(x, y + h * 0.35, h * 0.55);
                dc.fillPolygon([[x - h * 0.52, y + h * 0.2], [x, y - h], [x + h * 0.52, y + h * 0.2]]);
                break;
            case Cfg.HIGH_LOW:
                dc.fillRectangle(x - h * 0.15, y - h, h * 0.3, h * 1.3);
                dc.fillCircle(x, y + h * 0.55, h * 0.38);
                break;
            case Cfg.UV_INDEX:
                weather(dc, 0, x, y, h, color, bg);
                break;
            case Cfg.FLOORS:
                dc.fillPolygon([[x - h, y + h], [x - h, y + h * 0.33], [x - h * 0.33, y + h * 0.33], [x - h * 0.33, y - h * 0.33],
                    [x + h * 0.33, y - h * 0.33], [x + h * 0.33, y - h], [x + h, y - h], [x + h, y + h]]);
                break;
            case Cfg.ACTIVE_MINUTES:
                dc.drawCircle(x, y + h * 0.15, h * 0.75);
                dc.drawLine(x, y + h * 0.15, x + h * 0.35, y - h * 0.2);
                dc.fillRectangle(x - h * 0.25, y - h, h * 0.5, h * 0.2);
                break;
            case Cfg.DISTANCE:
                dc.fillCircle(x, y - h * 0.3, h * 0.6);
                dc.fillPolygon([[x - h * 0.52, y], [x + h * 0.52, y], [x, y + h]]);
                dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x, y - h * 0.3, h * 0.25);
                break;
            case Cfg.NOTIFICATIONS:
                dc.drawRectangle(x - h, y - h * 0.65, s, h * 1.3);
                dc.drawLine(x - h, y - h * 0.65, x, y + h * 0.1);
                dc.drawLine(x, y + h * 0.1, x + h, y - h * 0.65);
                break;
            case Cfg.ALTITUDE:
                dc.fillPolygon([[x - h, y + h * 0.7], [x - h * 0.2, y - h * 0.7], [x + h * 0.15, y - h * 0.05],
                    [x + h * 0.4, y - h * 0.4], [x + h, y + h * 0.7]]);
                break;
            case BLUETOOTH:
                dc.drawLine(x - h * 0.5, y - h * 0.45, x + h * 0.5, y + h * 0.45);
                dc.drawLine(x + h * 0.5, y + h * 0.45, x, y + h);
                dc.drawLine(x, y + h, x, y - h);
                dc.drawLine(x, y - h, x + h * 0.5, y - h * 0.45);
                dc.drawLine(x + h * 0.5, y - h * 0.45, x - h * 0.5, y + h * 0.45);
                break;
            case DND:
                dc.fillCircle(x, y, h * 0.8);
                dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x + h * 0.4, y - h * 0.3, h * 0.65);
                break;
            case ALARM:
                dc.fillCircle(x, y - h * 0.1, h * 0.6);
                dc.fillRectangle(x - h * 0.6, y - h * 0.1, h * 1.2, h * 0.6);
                dc.fillRectangle(x - h * 0.85, y + h * 0.45, h * 1.7, h * 0.2);
                dc.fillCircle(x, y + h * 0.8, h * 0.2);
                break;
            case SUNRISE:
            case SUNSET:
                dc.fillCircle(x, y + h * 0.5, h * 0.55);
                dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x - h, y + h * 0.55, s, h);
                dc.setColor(color, Graphics.COLOR_TRANSPARENT);
                dc.drawLine(x - h, y + h * 0.6, x + h, y + h * 0.6);
                var tip = kind == SUNRISE ? y - h : y - h * 0.15;
                var base = kind == SUNRISE ? y - h * 0.15 : y - h;
                dc.fillPolygon([[x - h * 0.4, base], [x + h * 0.4, base], [x, tip]]);
                break;
            default:
                if (kind >= WEATHER_BASE && kind < WEATHER_BASE + 7) {
                    weather(dc, kind - WEATHER_BASE, x, y, h, color, bg);
                }
        }
    }

    function weather(dc as Dc, cat as Number, x as Number, y as Number, h as Float, color as Number, bg as Number) as Void {
        if (cat == 0 || cat == 1) {
            var sx = cat == 0 ? x : x + h * 0.35;
            var sy = cat == 0 ? y : y - h * 0.35;
            var r = cat == 0 ? h * 0.45 : h * 0.35;
            dc.fillCircle(sx, sy, r);
            for (var i = 0; i < 8; i++) {
                var a = i * 0.785398;
                dc.drawLine(sx + Math.cos(a) * r * 1.4, sy + Math.sin(a) * r * 1.4, sx + Math.cos(a) * r * 1.9, sy + Math.sin(a) * r * 1.9);
            }
            if (cat == 0) {
                return;
            }
        }
        if (cat == 6) {
            for (var i = -1; i <= 1; i++) {
                dc.drawLine(x - h, y + i * h * 0.55, x + h, y + i * h * 0.55);
            }
            return;
        }
        // Cloud, raised when precipitation is drawn below it.
        var cy = cat >= 3 ? y - h * 0.3 : y + h * 0.1;
        dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x + h * 0.15, cy - h * 0.15, h * 0.68);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - h * 0.45, cy + h * 0.1, h * 0.4);
        dc.fillCircle(x + h * 0.15, cy - h * 0.15, h * 0.55);
        dc.fillRectangle(x - h * 0.45, cy + h * 0.1, h * 1.3, h * 0.4);
        for (var i = -1; i <= 1; i++) {
            var px = x + i * h * 0.5;
            if (cat == 3) {
                dc.drawLine(px, cy + h * 0.75, px - h * 0.15, cy + h * 1.15);
            } else if (cat == 4) {
                dc.fillCircle(px, cy + h * 0.95, h * 0.12);
            }
        }
        if (cat == 5) {
            dc.fillPolygon([[x + h * 0.1, cy + h * 0.55], [x - h * 0.3, cy + h * 1.0], [x, cy + h * 1.0], [x - h * 0.15, cy + h * 1.3], [x + h * 0.35, cy + h * 0.85], [x + h * 0.05, cy + h * 0.85]]);
        }
    }
}
