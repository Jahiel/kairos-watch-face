import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// User settings, read once per change from Application.Properties.
module Cfg {
    // Slot content types. Order must match the listEntry values in settings.xml and Menu.slotNames().
    enum {
        NONE, DATE, BATTERY, BATTERY_DAYS, STEPS, HEART_RATE, BODY_BATTERY, STRESS,
        CALORIES, FLOORS, ACTIVE_MINUTES, DISTANCE, WEATHER, SUN, NOTIFICATIONS, ALTITUDE,
        HIGH_LOW, PRECIPITATION, UV_INDEX
    }
    const SLOT_TYPES = 19;
    const SLOTS = 6;
    const THEMES = 6;
    const GLASS_THEME = 0;
    const RINGS = 6; // none, steps, battery, body battery, active minutes, floors
    const UNITS = 3; // watch setting, metric, imperial

    // [background, foreground, dim, accent] per theme. Index 0 (Liquid glass) uses iOS dark-mode colors;
    // the others stay on 64-color MIP palette values.
    const PRESETS = [
        [0x000000, 0xFFFFFF, 0x2C2C2E, 0x0A84FF],
        [0x000000, 0xFFFFFF, 0x555555, 0x00AAFF],
        [0x000000, 0xFFFFFF, 0x555555, 0xFF5500],
        [0x000000, 0xFFFFFF, 0x555555, 0x55FF55],
        [0x000000, 0xFFFFFF, 0x555555, 0xFFAA00],
        [0xFFFFFF, 0x000000, 0xAAAAAA, 0x0055AA]
    ];
    // Liquid glass material, faked with opaque layers (no blur or alpha on most targets).
    const GLASS_FILL = 0x1C1C1E;
    const GLASS_RIM = 0x3A3A3C;
    const GLASS_SPECULAR = 0x8E8E93;
    const DEFAULT_SLOTS = [WEATHER, DATE, HEART_RATE, STEPS, BODY_BATTERY, BATTERY];

    var bg as Number = 0x000000;
    var fg as Number = 0xFFFFFF;
    var dim as Number = 0x555555;
    var accent as Number = 0x00AAFF;
    var slots as Array<Number> = [];
    var ring as Number = 1;
    var units as Number = 0;
    var large as Boolean = false;
    var seconds as Boolean = true;
    var status as Boolean = true;
    var aodDate as Boolean = true;
    var openMeteo as Boolean = false;
    // Glass panels behind slots: Liquid glass theme on AMOLED only (MIP palettes cannot render the shades).
    var glass as Boolean = false;
    // Bumped on every load so views can tell that layout or colors changed.
    var stamp as Number = 0;

    function load() as Void {
        var theme = option("theme", GLASS_THEME, THEMES);
        var p = PRESETS[theme];
        bg = p[0];
        fg = p[1];
        dim = p[2];
        var custom = Fmt.hexColor(read("accent") as String?);
        accent = custom != null ? custom : p[3];
        var ds = System.getDeviceSettings();
        glass = theme == GLASS_THEME && (ds has :requiresBurnInProtection) && ds.requiresBurnInProtection;
        // shortcut: semi-octagon screens are the 2-color Instinct MIP models in our product list; revisit if a color one ships.
        if (ds.screenShape == System.SCREEN_SHAPE_SEMI_OCTAGON) {
            bg = Graphics.COLOR_BLACK;
            fg = Graphics.COLOR_WHITE;
            accent = Graphics.COLOR_WHITE;
            dim = Graphics.COLOR_BLACK;
        }
        slots = [];
        for (var i = 0; i < SLOTS; i++) {
            slots.add(option("slot" + (i + 1), DEFAULT_SLOTS[i], SLOT_TYPES));
        }
        ring = option("ring", 1, RINGS);
        units = option("units", 0, UNITS);
        large = flag("largeText", false)
            || ((ds has :isEnhancedReadabilityModeEnabled) && ds.isEnhancedReadabilityModeEnabled);
        seconds = flag("seconds", true);
        status = flag("status", true);
        aodDate = flag("aodDate", true);
        openMeteo = flag("openMeteo", false);
        stamp++;
    }

    // Metric display for one kind of value, given the watch's own unit setting for it.
    function metric(deviceUnit as System.UnitsSystem) as Boolean {
        return units == 0 ? deviceUnit == System.UNIT_METRIC : units == 1;
    }

    // Stored list index, or `def` when missing or out of range.
    function option(key as String, def as Number, count as Number) as Number {
        return clamp(read(key), def, count);
    }

    function clamp(v as Object?, def as Number, count as Number) as Number {
        return (v instanceof Number && v >= 0 && v < count) ? v : def;
    }

    function flag(key as String, def as Boolean) as Boolean {
        var v = read(key);
        return v instanceof Boolean ? v : def;
    }

    function read(key as String) as Object? {
        try {
            return Properties.getValue(key);
        } catch (e instanceof Lang.Exception) {
            return null;
        }
    }
}
