import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;
import Toybox.WatchUi;
import Toybox.Weather;

// ---------------------------------------------------------------------------
// Temas (mismo orden que settings.xml y tools/design.py)
// Sunset, Ocean, Lime, Fire, Violet, Ice
// ---------------------------------------------------------------------------
const THEME_C1 = [0xFFAA50, 0x40E0FF, 0xD4FF3A, 0xFFE04A, 0xC77DFF, 0xFFFFFF];
const THEME_C2 = [0xF0407A, 0x3060FF, 0x20C997, 0xFF3B2F, 0xFF4FD8, 0x7FD8FF];

const C_BG     = 0x000000;
const C_TEXT   = 0xFFFFFF;
// AMOLED (muchos colores) vs MIP (64 colores: cada canal solo 00/55/AA/FF).
// En MIP 0x222222 se redondea a negro y el fondo de los anillos desaparece.
const C_TRACK      = 0x222222;
const C_TRACK_MIP  = 0x555555;
const C_TICK       = 0x3A3A3A;
const C_TICK_H     = 0x777777;
const C_TICK_MIP   = 0x555555;
const C_TICK_H_MIP = 0xAAAAAA;

// Datos de los anillos (Ring1/Ring2/Ring3 en settings.xml)
const DATA_STEPS     = 0;
const DATA_BATTERY   = 1;
const DATA_INTENSITY = 2;
const DATA_FLOORS    = 3;
const DATA_BODYBATT  = 4;
const DATA_STRESS    = 5;
const DATA_HR        = 6;
const DATA_MAX       = 6;

// Dato de arriba (TopField en settings.xml)
const TOP_HR    = 0;
const TOP_TEMP  = 1;
const TOP_SUN   = 2;
const TOP_NOTIF = 3;
const TOP_CAL   = 4;
const TOP_NONE  = 5;

// ---------------------------------------------------------------------------
// Posiciones (relativas al radio; x,y desde el centro)
// ---------------------------------------------------------------------------
const DIGITS_X = 0.22;
const HOUR_Y   = -0.30;
const MIN_Y    = 0.24;
const DATE_Y   = 0.64;
const TOP_X    = 0.12;
const TOP_Y    = -0.72;

class RunnerFaceView extends WatchUi.WatchFace {

    private var _cx = 0;
    private var _cy = 0;
    private var _r = 0;
    private var _font = Graphics.FONT_SMALL;
    private var _valueFont = Graphics.FONT_TINY;
    private var _digits = null;
    private var _digitsOutline = null;
    private var _band = 3;
    private var _sleeping = false;
    private var _burnIn = false;
    private var _track = C_TRACK;
    private var _tick = C_TICK;
    private var _tickH = C_TICK_H;

    // Ajustes
    private var _c1 = 0xFFAA50;
    private var _c2 = 0xF0407A;
    private var _rings = [DATA_HR, DATA_STEPS, DATA_BODYBATT];
    private var _showValue = true;
    private var _topField = TOP_HR;

    function initialize() {
        WatchFace.initialize();
        loadSettings();
    }

    function loadSettings() as Void {
        var theme = readNumber("Theme", 0, THEME_C1.size() - 1);
        _c1 = THEME_C1[theme];
        _c2 = THEME_C2[theme];
        _rings = [
            readNumber("Ring1", DATA_HR, DATA_MAX),
            readNumber("Ring2", DATA_STEPS, DATA_MAX),
            readNumber("Ring3", DATA_BODYBATT, DATA_MAX)
        ];
        _topField = readNumber("TopField", TOP_NONE, 5);
        var sv = readValue("ShowValue");
        _showValue = (sv == null) ? true : (sv == true);
    }

    function onLayout(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        _cx = w / 2;
        _cy = h / 2;
        _r = (w < h ? w : h) / 2;
        _band = max1(_r * 0.015);

        _font = pickFont(dc, [Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY], 0.15);
        _valueFont = pickFont(dc, [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY], 0.12);
        _digits = WatchUi.loadResource(Rez.Fonts.Digits);

        var ds = System.getDeviceSettings();
        _burnIn = (ds has :requiresBurnInProtection) && ds.requiresBurnInProtection;
        _track = _burnIn ? C_TRACK : C_TRACK_MIP;
        _tick = _burnIn ? C_TICK : C_TICK_MIP;
        _tickH = _burnIn ? C_TICK_H : C_TICK_H_MIP;
    }

    function onExitSleep() as Void {
        _sleeping = false;
        _digitsOutline = null;   // libera memoria
        WatchUi.requestUpdate();
    }

    function onEnterSleep() as Void {
        _sleeping = true;
        if (_burnIn) {
            _digitsOutline = WatchUi.loadResource(Rez.Fonts.DigitsOutline);
        }
        WatchUi.requestUpdate();
    }

    // -----------------------------------------------------------------------
    // Dibujo principal
    // -----------------------------------------------------------------------
    function onUpdate(dc as Dc) as Void {
        dc.setColor(C_BG, C_BG);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }

        var clock = System.getClockTime();
        var hourText = formatHour(clock.hour);
        var minText = clock.min.format("%02d");

        // AMOLED con pantalla siempre encendida: numeros de contorno,
        // tenues y moviendose un poco cada minuto (protege la pantalla).
        if (_sleeping && _burnIn && _digitsOutline != null) {
            var step = _r * 0.03;
            var dx = n(((clock.min % 5) - 2) * step);
            var dy = n((((clock.min / 5) % 3) - 1) * step);
            var c1 = dim(_c1);
            var c2 = dim(_c2);
            drawGradientText(dc, _digitsOutline, hourText, _cx + dx, n(_cy + _r * -0.27) + dy, 0.0, 0.75, c1, c2);
            drawGradientText(dc, _digitsOutline, minText, _cx + dx, n(_cy + _r * 0.27) + dy, 0.25, 1.0, c1, c2);
            return;
        }

        drawTicks(dc);

        var p = pos(-0.36, -0.52);
        drawDataRing(dc, p[0], p[1], 0.13, 0.035, _rings[0], false);
        p = pos(-0.50, -0.02);
        drawDataRing(dc, p[0], p[1], 0.21, 0.045, _rings[1], _showValue);
        p = pos(-0.36, 0.44);
        drawDataRing(dc, p[0], p[1], 0.15, 0.040, _rings[2], false);

        drawTopField(dc);

        var x = n(_cx + _r * DIGITS_X);
        drawGradientText(dc, _digits, hourText, x, n(_cy + _r * HOUR_Y), 0.0, 0.75, _c1, _c2);
        drawGradientText(dc, _digits, minText, x, n(_cy + _r * MIN_Y), 0.25, 1.0, _c1, _c2);

        drawDate(dc);
    }

    // Dibuja texto con degradado horizontal: se pinta por franjas verticales
    // usando recortes (clip), cada una de un color.
    function drawGradientText(dc, font, text, xCenter, yCenter, t0, t1, c1, c2) {
        var w = dc.getTextWidthInPixels(text, font);
        var h = dc.getFontHeight(font);
        var left = xCenter - w / 2;
        var top = yCenter - h / 2;
        for (var bx = 0; bx < w; bx += _band) {
            var t = t0 + (t1 - t0) * (bx + _band / 2.0) / w;
            dc.setClip(left + bx, top, _band, h);
            dc.setColor(mix(c1, c2, t), Graphics.COLOR_TRANSPARENT);
            dc.drawText(xCenter, top, font, text, Graphics.TEXT_JUSTIFY_CENTER);
        }
        dc.clearClip();
    }

    function formatHour(hour) {
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour.format("%02d");
    }

    // -----------------------------------------------------------------------
    // Anillos
    // -----------------------------------------------------------------------
    function drawDataRing(dc, x, y, radK, penK, type, withValue) {
        var data = getRingData(type);   // [porcentaje, texto]
        if (type == DATA_HR) {
            drawHeartField(dc, x, y, data[1]);
            return;
        }
        var rad = _r * radK;
        drawRing(dc, x, y, rad, _r * penK, data[0]);
        if (withValue) {
            drawRingIcon(dc, type, x, n(y - _r * 0.07), rad * 0.30);
            dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, n(y + _r * 0.075), _valueFont, data[1],
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (type == DATA_BODYBATT) {
            iconBodyBattery(dc, x, y, rad * 0.55);
        } else {
            drawRingIcon(dc, type, x, y, rad * 0.42);
        }
    }

    // Pulso sin anillo: corazon + numero, centrados en (x, y)
    function drawHeartField(dc, x, y, text) {
        var s = _r * 0.055;
        var gap = n(_r * 0.03);
        var tw = dc.getTextWidthInPixels(text, _font);
        var left = x - (2 * s + gap + tw) / 2;
        iconHeart(dc, left + s, y, s);
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(n(left + 2 * s + gap), y, _font, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawRing(dc, x, y, rad, pen, pct) {
        if (pct < 0) { pct = 0.0; }
        if (pct > 1) { pct = 1.0; }
        var ir = n(rad);
        dc.setPenWidth(max1(pen));
        dc.setColor(_track, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(x, y, ir);

        var sweep = 360.0 * pct;
        if (sweep >= 1) {
            var segs = Math.ceil(sweep / 6.0).toNumber();
            for (var i = 0; i < segs; i++) {
                var a0 = 90 - sweep * i / segs;
                var a1 = 90 - sweep * (i + 1) / segs - 1;
                dc.setColor(mix(_c1, _c2, i.toFloat() / segs), Graphics.COLOR_TRANSPARENT);
                dc.drawArc(x, y, ir, Graphics.ARC_CLOCKWISE, norm(a0), norm(a1));
            }
        }
        dc.setPenWidth(1);

        var ae = Math.toRadians(90 - sweep);
        dc.setColor(_c2, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x + rad * Math.cos(ae)), n(y - rad * Math.sin(ae)), max1(pen * 1.1));
    }

    function getRingData(type) {
        var info = ActivityMonitor.getInfo();
        if (type == DATA_STEPS) {
            if (info != null && info.steps != null) {
                var goal = (info.stepGoal != null && info.stepGoal > 0) ? info.stepGoal : 10000;
                return [info.steps.toFloat() / goal, formatK(info.steps)];
            }
        } else if (type == DATA_BATTERY) {
            var b = System.getSystemStats().battery;
            return [b / 100.0, b.toNumber().toString() + "%"];
        } else if (type == DATA_INTENSITY) {
            if (info != null && (info has :activeMinutesWeek) && info.activeMinutesWeek != null) {
                var total = info.activeMinutesWeek.total;
                var g = (info.activeMinutesWeekGoal != null && info.activeMinutesWeekGoal > 0) ? info.activeMinutesWeekGoal : 150;
                return [total.toFloat() / g, total.toString()];
            }
        } else if (type == DATA_FLOORS) {
            if (info != null && (info has :floorsClimbed) && info.floorsClimbed != null) {
                var fg = (info.floorsClimbedGoal != null && info.floorsClimbedGoal > 0) ? info.floorsClimbedGoal : 10;
                return [info.floorsClimbed.toFloat() / fg, info.floorsClimbed.toString()];
            }
        } else if (type == DATA_BODYBATT) {
            var bb = latestSensor(true);
            if (bb != null) {
                return [bb / 100.0, bb.toNumber().toString()];
            }
        } else if (type == DATA_HR) {
            var hr = getHeartRate();
            if (hr != null) {
                return [hr.toFloat() / getMaxHeartRate(), hr.toString()];
            }
        } else if (type == DATA_STRESS) {
            var st = latestSensor(false);
            if (st != null) {
                return [st / 100.0, st.toNumber().toString()];
            }
        }
        return [0.0, "--"];
    }

    // Ultimo valor de Body Battery (bodyBattery=true) o de estres (false)
    function latestSensor(bodyBattery) {
        if (!(Toybox has :SensorHistory)) {
            return null;
        }
        var it = null;
        if (bodyBattery) {
            if (SensorHistory has :getBodyBatteryHistory) {
                it = SensorHistory.getBodyBatteryHistory({ :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST });
            }
        } else if (SensorHistory has :getStressHistory) {
            it = SensorHistory.getStressHistory({ :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST });
        }
        if (it == null) {
            return null;
        }
        var s = it.next();
        if (s == null || s.data == null) {
            return null;
        }
        return s.data;
    }

    function drawRingIcon(dc, type, x, y, s) {
        if (type == DATA_STEPS) {
            iconFeet(dc, x, y, s);
        } else if (type == DATA_BATTERY) {
            iconBattery(dc, x, y, s * 0.72, System.getSystemStats().battery / 100.0, false);
        } else if (type == DATA_INTENSITY) {
            iconBolt(dc, x, y, s, C_TEXT);
        } else if (type == DATA_FLOORS) {
            iconStairs(dc, x, y, s);
        } else if (type == DATA_BODYBATT) {
            iconBattery(dc, x, y, s * 0.72, 1.0, true);
        } else if (type == DATA_STRESS) {
            iconStress(dc, x, y, s);
        }
    }

    // -----------------------------------------------------------------------
    // Dato de arriba
    // -----------------------------------------------------------------------
    function drawTopField(dc) {
        if (_topField == TOP_NONE) {
            return;
        }
        var p = pos(TOP_X, TOP_Y);
        var s = _r * 0.045;
        var text = "--";
        if (_topField == TOP_HR) {
            iconHeart(dc, p[0], p[1], s);
            var hr = getHeartRate();
            if (hr != null) { text = hr.toString(); }
        } else if (_topField == TOP_TEMP) {
            iconSun(dc, p[0], p[1], s);
            var t = getTemperature();
            if (t != null) {
                if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
                    t = t * 9.0 / 5.0 + 32;
                }
                text = t.toNumber().toString() + "°";
            }
        } else if (_topField == TOP_SUN) {
            var ev = getSunEvent();
            iconSunrise(dc, p[0], p[1], s, ev == null ? true : ev[0]);
            if (ev != null) { text = ev[1]; }
        } else if (_topField == TOP_NOTIF) {
            iconBell(dc, p[0], p[1], s);
            text = System.getDeviceSettings().notificationCount.toString();
        } else if (_topField == TOP_CAL) {
            iconFlame(dc, p[0], p[1], s);
            var info = ActivityMonitor.getInfo();
            if (info != null && info.calories != null) { text = info.calories.toString(); }
        }
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(p[0] + n(_r * 0.08), p[1], _font, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawDate(dc) {
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dow = info.day_of_week.toString().toUpper();
        if (dow.length() > 3) {
            dow = dow.substring(0, 3);
        }
        var p = pos(DIGITS_X, DATE_Y);
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(p[0], p[1], _font, dow + " " + info.day.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawTicks(dc) {
        var rad = _r * 0.955;
        var small = max1(_r * 0.008);
        var big = max1(_r * 0.014);
        for (var i = 0; i < 60; i++) {
            var a = Math.PI * i / 30.0;
            var isHour = (i % 5 == 0);
            dc.setColor(isHour ? _tickH : _tick, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(n(_cx + rad * Math.cos(a)), n(_cy - rad * Math.sin(a)), isHour ? big : small);
        }
    }

    // -----------------------------------------------------------------------
    // Datos del sistema
    // -----------------------------------------------------------------------
    function getHeartRate() {
        var act = Activity.getActivityInfo();
        if (act != null && act.currentHeartRate != null) {
            return act.currentHeartRate;
        }
        if (ActivityMonitor has :getHeartRateHistory) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            if (it != null) {
                var sample = it.next();
                if (sample != null && sample.heartRate != null &&
                    sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                    return sample.heartRate;
                }
            }
        }
        return null;
    }

    // FC maxima del perfil del usuario (ultima zona); 190 si no hay perfil
    function getMaxHeartRate() {
        if ((Toybox has :UserProfile) && (UserProfile has :getHeartRateZones)) {
            var z = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_GENERIC);
            if (z != null && z.size() > 0 && z[z.size() - 1] != null && z[z.size() - 1] > 0) {
                return z[z.size() - 1].toFloat();
            }
        }
        return 190.0;
    }

    function getTemperature() {
        if (!(Toybox has :Weather)) {
            return null;
        }
        var cond = Weather.getCurrentConditions();
        if (cond == null || cond.temperature == null) {
            return null;
        }
        return cond.temperature.toFloat();
    }

    // Devuelve [esAmanecer, "7:24"] con el proximo amanecer o atardecer
    function getSunEvent() {
        if (!(Toybox has :Weather) || !(Weather has :getSunrise)) {
            return null;
        }
        var cond = Weather.getCurrentConditions();
        if (cond == null || cond.observationLocationPosition == null) {
            return null;
        }
        var loc = cond.observationLocationPosition;
        var now = Time.now();
        var rise = Weather.getSunrise(loc, now);
        var set = Weather.getSunset(loc, now);
        if (rise == null || set == null) {
            return null;
        }
        if (now.compare(rise) < 0) {
            return [true, formatMoment(rise)];
        }
        if (now.compare(set) < 0) {
            return [false, formatMoment(set)];
        }
        var rise2 = Weather.getSunrise(loc, now.add(new Time.Duration(Gregorian.SECONDS_PER_DAY)));
        return rise2 == null ? null : [true, formatMoment(rise2)];
    }

    function formatMoment(m) {
        var info = Gregorian.info(m, Time.FORMAT_SHORT);
        var h = info.hour;
        if (!System.getDeviceSettings().is24Hour) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        return h.toString() + ":" + info.min.format("%02d");
    }

    // -----------------------------------------------------------------------
    // Iconos
    // -----------------------------------------------------------------------
    function iconFeet(dc, x, y, s) {
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        var offs = [[-0.42, 0.15], [0.42, -0.25]];
        for (var i = 0; i < 2; i++) {
            var fx = x + offs[i][0] * s;
            var fy = y + offs[i][1] * s;
            dc.fillEllipse(n(fx), n(fy - s * 0.25), max1(s * 0.28), max1(s * 0.45));
            dc.fillCircle(n(fx), n(fy + s * 0.5), max1(s * 0.2));
        }
    }

    function iconBattery(dc, x, y, s, pct, withBolt) {
        var w = s * 1.0;
        var h = s * 1.6;
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(max1(s * 0.15));
        dc.drawRoundedRectangle(n(x - w / 2), n(y - h / 2), n(w), n(h), max1(s * 0.15));
        dc.setPenWidth(1);
        dc.fillRectangle(n(x - w * 0.2), n(y - h / 2 - s * 0.22), max1(w * 0.4), max1(s * 0.22));
        if (pct < 0) { pct = 0.0; }
        if (pct > 1) { pct = 1.0; }
        var fillH = (h - s * 0.5) * pct;
        if (fillH >= 1) {
            dc.fillRectangle(n(x - w / 2 + s * 0.25), n(y + h / 2 - s * 0.25 - fillH), max1(w - s * 0.5), n(fillH));
        }
        if (withBolt) {
            iconBolt(dc, x, y, s * 0.6, C_BG);
        }
    }

    // Logo de Body Battery: bateria de contorno con un rayo de color dentro
    function iconBodyBattery(dc, x, y, s) {
        var w = s * 0.95;
        var h = s * 1.55;
        var pen = max1(s * 0.12);
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(pen);
        dc.drawRoundedRectangle(n(x - w / 2), n(y - h / 2 + s * 0.1), n(w), n(h), max1(s * 0.18));
        dc.setPenWidth(1);
        dc.fillRectangle(n(x - w * 0.22), n(y - h / 2 - s * 0.12), max1(w * 0.44), max1(s * 0.22));
        iconBolt(dc, x, n(y + s * 0.1), s * 0.5, _c1);
    }

    function iconBolt(dc, x, y, s, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            pt(x + s * 0.3, y - s),
            pt(x - s * 0.6, y + s * 0.15),
            pt(x - s * 0.05, y + s * 0.15),
            pt(x - s * 0.3, y + s),
            pt(x + s * 0.6, y - s * 0.15),
            pt(x + s * 0.05, y - s * 0.15)
        ]);
    }

    function iconStairs(dc, x, y, s) {
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            pt(x - s, y + s * 0.8),
            pt(x - s, y + s * 0.2),
            pt(x - s * 0.33, y + s * 0.2),
            pt(x - s * 0.33, y - s * 0.4),
            pt(x + s * 0.33, y - s * 0.4),
            pt(x + s * 0.33, y - s),
            pt(x + s, y - s),
            pt(x + s, y + s * 0.8)
        ]);
    }

    function iconStress(dc, x, y, s) {
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(max1(s * 0.22));
        var px = [-1.0, -0.5, -0.15, 0.2, 0.55, 1.0];
        var py = [0.1, 0.1, -0.7, 0.7, -0.2, -0.2];
        for (var i = 0; i < 5; i++) {
            dc.drawLine(n(x + px[i] * s), n(y + py[i] * s), n(x + px[i + 1] * s), n(y + py[i + 1] * s));
        }
        dc.setPenWidth(1);
    }

    function iconHeart(dc, x, y, s) {
        dc.setColor(_c2, Graphics.COLOR_TRANSPARENT);
        var cr = max1(s * 0.5);
        dc.fillCircle(n(x - s * 0.45), n(y - s * 0.3), cr);
        dc.fillCircle(n(x + s * 0.45), n(y - s * 0.3), cr);
        dc.fillPolygon([pt(x - s * 0.93, y - s * 0.15), pt(x + s * 0.93, y - s * 0.15), pt(x, y + s * 0.95)]);
    }

    function iconSun(dc, x, y, s) {
        dc.setColor(_c2, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x), n(y), max1(s * 0.45));
        dc.setPenWidth(max1(s * 0.15));
        for (var i = 0; i < 8; i++) {
            var a = Math.PI * i / 4.0;
            dc.drawLine(n(x + Math.cos(a) * s * 0.65), n(y - Math.sin(a) * s * 0.65),
                n(x + Math.cos(a) * s), n(y - Math.sin(a) * s));
        }
        dc.setPenWidth(1);
    }

    function iconSunrise(dc, x, y, s, up) {
        var hy = y + s * 0.45;
        dc.setColor(_c2, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x), n(hy), max1(s * 0.5));
        dc.setColor(C_BG, C_BG);
        dc.fillRectangle(n(x - s), n(hy) + 1, n(2 * s) + 1, max1(s));
        dc.setColor(_c2, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(max1(s * 0.15));
        dc.drawLine(n(x - s), n(hy), n(x + s), n(hy));
        dc.setPenWidth(1);
        if (up) {
            dc.fillPolygon([pt(x, y - s), pt(x - s * 0.4, y - s * 0.35), pt(x + s * 0.4, y - s * 0.35)]);
        } else {
            dc.fillPolygon([pt(x, y - s * 0.15), pt(x - s * 0.4, y - s * 0.8), pt(x + s * 0.4, y - s * 0.8)]);
        }
    }

    function iconBell(dc, x, y, s) {
        dc.setColor(_c2, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x), n(y - s * 0.2), max1(s * 0.55));
        dc.fillPolygon([pt(x - s * 0.55, y - s * 0.2), pt(x + s * 0.55, y - s * 0.2),
            pt(x + s * 0.85, y + s * 0.55), pt(x - s * 0.85, y + s * 0.55)]);
        dc.fillCircle(n(x), n(y + s * 0.75), max1(s * 0.2));
    }

    function iconFlame(dc, x, y, s) {
        dc.setColor(_c2, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x), n(y + s * 0.35), max1(s * 0.6));
        dc.fillPolygon([pt(x - s * 0.6, y + s * 0.3), pt(x + s * 0.1, y - s), pt(x + s * 0.6, y + s * 0.3)]);
    }

    // -----------------------------------------------------------------------
    // Utilidades
    // -----------------------------------------------------------------------
    function readValue(key) {
        try {
            return Application.Properties.getValue(key);
        } catch (e) {
            return null;
        }
    }

    function readNumber(key, def, maxVal) {
        var v = readValue(key);
        if (v == null) {
            return def;
        }
        v = v.toNumber();
        if (v == null || v < 0 || v > maxVal) {
            return def;
        }
        return v;
    }

    function pickFont(dc, fonts, maxK) {
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getFontHeight(fonts[i]) <= _r * maxK) {
                return fonts[i];
            }
        }
        return fonts[fonts.size() - 1];
    }

    function pos(xRel, yRel) {
        return [n(_cx + _r * xRel), n(_cy + _r * yRel)];
    }

    function mix(c1, c2, t) {
        if (t < 0) { t = 0.0; }
        if (t > 1) { t = 1.0; }
        var r1 = (c1 >> 16) & 0xFF;
        var g1 = (c1 >> 8) & 0xFF;
        var b1 = c1 & 0xFF;
        var r = (r1 + (((c2 >> 16) & 0xFF) - r1) * t).toNumber();
        var g = (g1 + (((c2 >> 8) & 0xFF) - g1) * t).toNumber();
        var b = (b1 + ((c2 & 0xFF) - b1) * t).toNumber();
        return (r << 16) | (g << 8) | b;
    }

    // Color mas oscuro para el modo siempre encendido
    function dim(c) {
        return mix(0x000000, c, 0.55);
    }

    function formatK(v) {
        if (v < 1000) {
            return v.toString();
        }
        if (v < 10000) {
            return (v / 1000.0).format("%.1f") + "K";
        }
        return (v / 1000).toString() + "K";
    }

    function pt(x, y) {
        return [n(x), n(y)];
    }

    function n(v) {
        return Math.round(v).toNumber();
    }

    function max1(v) {
        var r = n(v);
        return r < 1 ? 1 : r;
    }

    function norm(deg) {
        var d = Math.round(deg).toNumber() % 360;
        return d < 0 ? d + 360 : d;
    }
}
