import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

// ---------------------------------------------------------------------------
// Colores
// ---------------------------------------------------------------------------
const C_BG      = 0x000000;
const C_TEXT    = 0xFFFFFF;
const C_TRACK   = 0x2A2A2A;   // fondo de los arcos
const C_RING    = 0x3C4A2A;   // borde de los circulos
const C_TICK    = 0x777777;   // puntos de las horas
const C_STEPS   = 0xFF4D6D;
const C_BATT    = 0x7ED321;
const C_TEMP    = 0xFF8A00;
const C_HR      = 0xFF3344;
const C_CAL     = 0xCCCCCC;
const C_BELL    = 0xFFC21A;
const C_SUN     = 0xFF8A00;
const C_DAY     = 0x9FE0D0;
const C_AOD     = 0x8A8A8A;   // color en modo "siempre encendido" (AMOLED)

// Paleta para los ajustes (mismo orden que settings.xml)
const PALETTE = [0xFFC21A, 0xFF5A5F, 0xFFFFFF, 0x33CCFF, 0x55FF55, 0xFF8A00];

// ---------------------------------------------------------------------------
// Proporciones del diseno (relativas al radio de la pantalla).
// Si algo se ve muy junto o separado en algun modelo, ajusta estos valores.
// ---------------------------------------------------------------------------
const K_ARC_RADIUS   = 0.87;  // radio de los arcos
const K_ARC_PEN      = 0.055; // grosor de los arcos
const K_TICK_RADIUS  = 0.955; // radio de los puntos de las horas
const K_CIRCLE_DIST  = 0.66;  // distancia del centro a los 4 circulos
const K_CIRCLE_R     = 0.17;  // radio de los 4 circulos
const K_LABEL_RADIUS = 0.70;  // radio donde van los textos de los arcos
const K_ICON_RADIUS  = 0.74;  // radio donde van los iconos de los arcos

class RunnerFaceView extends WatchUi.WatchFace {

    private var _cx = 0;
    private var _cy = 0;
    private var _r = 0;
    private var _bigFont = Graphics.FONT_NUMBER_MILD;
    private var _gap = 0;
    private var _smallFont = Graphics.FONT_XTINY;
    private var _sleeping = false;
    private var _burnIn = false;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        _cx = w / 2;
        _cy = h / 2;
        _r = (w < h ? w : h) / 2;

        // Fuente grande: la mas grande que quepa entre los circulos
        var bigFonts = [
            Graphics.FONT_NUMBER_THAI_HOT,
            Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM,
            Graphics.FONT_NUMBER_MILD
        ];
        _bigFont = Graphics.FONT_NUMBER_MILD;
        for (var i = 0; i < bigFonts.size(); i++) {
            var f = bigFonts[i];
            if (dc.getFontAscent(f) <= _r * 0.46 &&
                dc.getTextWidthInPixels("88", f) <= _r * 0.84) {
                _bigFont = f;
                break;
            }
        }
        _gap = (dc.getFontAscent(_bigFont) * 0.52).toNumber();

        // Fuente pequena para datos
        var smallFonts = [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY];
        _smallFont = Graphics.FONT_XTINY;
        for (var j = 0; j < smallFonts.size(); j++) {
            if (dc.getFontHeight(smallFonts[j]) <= _r * 0.17) {
                _smallFont = smallFonts[j];
                break;
            }
        }

        var ds = System.getDeviceSettings();
        _burnIn = (ds has :requiresBurnInProtection) && ds.requiresBurnInProtection;
    }

    function onShow() as Void {
    }

    function onHide() as Void {
    }

    function onExitSleep() as Void {
        _sleeping = false;
        WatchUi.requestUpdate();
    }

    function onEnterSleep() as Void {
        _sleeping = true;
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

        // Pantallas AMOLED (ej. Forerunner 165/265/965) en modo siempre
        // encendido: solo la hora, tenue y moviendose para evitar quemado.
        if (_sleeping && _burnIn) {
            drawLowPower(dc, clock);
            return;
        }

        drawTicks(dc);
        drawStepsGauge(dc);
        drawBatteryGauge(dc);
        drawTempGauge(dc);
        drawHeartGauge(dc);

        var d = (_r * K_CIRCLE_DIST).toNumber();
        drawCaloriesCircle(dc, _cx, _cy - d);
        drawSunCircle(dc, _cx - d, _cy);
        drawDateCircle(dc, _cx + d, _cy);
        drawNotifCircle(dc, _cx, _cy + d);

        drawTime(dc, clock);
    }

    // -----------------------------------------------------------------------
    // Hora
    // -----------------------------------------------------------------------
    function drawTime(dc, clock) {
        var hourColor = getPaletteSetting("HourColor", 0);
        var minColor = getPaletteSetting("MinuteColor", 1);
        var just = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(hourColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx, _cy - _gap, _bigFont, formatHour(clock.hour), just);
        dc.setColor(minColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx, _cy + _gap, _bigFont, clock.min.format("%02d"), just);
    }

    function drawLowPower(dc, clock) {
        var text = formatHour(clock.hour) + ":" + clock.min.format("%02d");
        // Desplazamiento suave cada minuto (protege la pantalla AMOLED)
        var step = (_r * 0.04).toNumber();
        var dx = ((clock.min % 5) - 2) * step;
        var dy = (((clock.min / 5) % 5) - 2) * step;
        dc.setColor(C_AOD, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx + dx, _cy + dy, Graphics.FONT_NUMBER_MILD, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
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
    // Puntos de las horas
    // -----------------------------------------------------------------------
    function drawTicks(dc) {
        dc.setColor(C_TICK, Graphics.COLOR_TRANSPARENT);
        var rad = _r * K_TICK_RADIUS;
        var dot = max1(_r * 0.012);
        for (var i = 0; i < 12; i++) {
            var a = Math.PI * i / 6.0;
            dc.fillCircle(n(_cx + rad * Math.cos(a)), n(_cy - rad * Math.sin(a)), dot);
        }
    }

    // -----------------------------------------------------------------------
    // Arcos
    // Angulos en grados: 0 = las 3, 90 = las 12, 180 = las 9, 270 = las 6.
    // -----------------------------------------------------------------------
    function drawStepsGauge(dc) {
        var steps = 0;
        var goal = 10000;
        var info = ActivityMonitor.getInfo();
        if (info != null) {
            if (info.steps != null) { steps = info.steps; }
            if (info.stepGoal != null && info.stepGoal > 0) { goal = info.stepGoal; }
        }
        // arriba-izquierda: de 165 a 105 (llena hacia arriba)
        drawGauge(dc, 165, 60, true, steps.toFloat() / goal, C_STEPS);
        drawArcLabel(dc, 140, formatK(steps));
        var p = polar(116, K_ICON_RADIUS);
        iconSteps(dc, p[0], p[1], _r * 0.065, C_STEPS);
    }

    function drawBatteryGauge(dc) {
        var stats = System.getSystemStats();
        var pct = stats.battery;
        var label = pct.toNumber() + "%";
        if ((stats has :batteryInDays) && stats.batteryInDays != null) {
            label = stats.batteryInDays.toNumber() + "d";
        }
        // arriba-derecha: de 15 a 75
        drawGauge(dc, 15, 60, false, pct / 100.0, C_BATT);
        drawArcLabel(dc, 40, label);
        var p = polar(64, K_ICON_RADIUS);
        iconBolt(dc, p[0], p[1], _r * 0.065, C_BATT);
    }

    function drawTempGauge(dc) {
        var label = "--";
        var pct = 0.0;
        var temp = getTemperature();
        if (temp != null) {
            // escala del arco: -10 C a 40 C
            pct = (temp - (-10.0)) / 50.0;
            var shown = temp;
            if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
                shown = temp * 9.0 / 5.0 + 32;
            }
            label = shown.toNumber() + "°";
        }
        // abajo-izquierda: de 195 a 255 (llena hacia abajo)
        drawGauge(dc, 195, 60, false, pct, C_TEMP);
        drawArcLabel(dc, 220, label);
        var p = polar(244, K_ICON_RADIUS);
        iconSun(dc, p[0], p[1], _r * 0.065, C_TEMP);
    }

    function drawHeartGauge(dc) {
        var hr = getHeartRate();
        var label = "--";
        var pct = 0.0;
        if (hr != null) {
            label = hr.toString();
            // escala del arco: 40 a 180 ppm
            pct = (hr - 40) / 140.0;
        }
        // abajo-derecha: de 345 a 285
        drawGauge(dc, 345, 60, true, pct, C_HR);
        drawArcLabel(dc, 320, label);
        var p = polar(296, K_ICON_RADIUS);
        iconHeart(dc, p[0], p[1], _r * 0.065, C_HR);
    }

    // Dibuja el fondo del arco y la parte llena con puntas redondeadas
    function drawGauge(dc, start, sweep, clockwise, pct, color) {
        if (pct < 0) { pct = 0.0; }
        if (pct > 1) { pct = 1.0; }
        var rad = n(_r * K_ARC_RADIUS);
        var pen = max1(_r * K_ARC_PEN);

        dc.setPenWidth(pen);
        dc.setColor(C_TRACK, Graphics.COLOR_TRANSPARENT);
        drawArcPart(dc, rad, start, sweep, clockwise);

        var filled = n(sweep * pct);
        if (filled >= 1) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            drawArcPart(dc, rad, start, filled, clockwise);
            var end = clockwise ? start - filled : start + filled;
            var capR = max1(pen / 2.0);
            var p1 = polar(start, K_ARC_RADIUS);
            var p2 = polar(end, K_ARC_RADIUS);
            dc.fillCircle(p1[0], p1[1], capR);
            dc.fillCircle(p2[0], p2[1], capR);
        }
        dc.setPenWidth(1);
    }

    function drawArcPart(dc, rad, start, sweep, clockwise) {
        if (clockwise) {
            dc.drawArc(_cx, _cy, rad, Graphics.ARC_CLOCKWISE, norm(start), norm(start - sweep));
        } else {
            dc.drawArc(_cx, _cy, rad, Graphics.ARC_COUNTER_CLOCKWISE, norm(start), norm(start + sweep));
        }
    }

    function drawArcLabel(dc, angle, text) {
        var p = polar(angle, K_LABEL_RADIUS);
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(p[0], p[1], _smallFont, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // -----------------------------------------------------------------------
    // Circulos
    // -----------------------------------------------------------------------
    function drawRing(dc, x, y) {
        dc.setColor(C_RING, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(max1(_r * 0.012));
        dc.drawCircle(x, y, n(_r * K_CIRCLE_R));
        dc.setPenWidth(1);
    }

    function drawCircleText(dc, x, y, text, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, _smallFont, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawCaloriesCircle(dc, x, y) {
        drawRing(dc, x, y);
        var cal = 0;
        var info = ActivityMonitor.getInfo();
        if (info != null && info.calories != null) {
            cal = info.calories;
        }
        iconFlame(dc, x, y - _r * 0.075, _r * 0.055, C_CAL);
        drawCircleText(dc, x, y + n(_r * 0.065), cal.toString(), C_TEXT);
    }

    function drawSunCircle(dc, x, y) {
        drawRing(dc, x, y);
        var ev = getSunEvent();
        if (ev == null) {
            iconSunrise(dc, x, y - _r * 0.075, _r * 0.055, C_SUN, true);
            drawCircleText(dc, x, y + n(_r * 0.065), "--", C_TEXT);
        } else {
            iconSunrise(dc, x, y - _r * 0.075, _r * 0.055, C_SUN, ev[0]);
            drawCircleText(dc, x, y + n(_r * 0.065), ev[1], C_TEXT);
        }
    }

    function drawDateCircle(dc, x, y) {
        drawRing(dc, x, y);
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dow = info.day_of_week.toString().toUpper();
        if (dow.length() > 3) {
            dow = dow.substring(0, 3);
        }
        drawCircleText(dc, x, y - n(_r * 0.065), dow, C_DAY);
        drawCircleText(dc, x, y + n(_r * 0.065), info.day.toString(), C_TEXT);
    }

    function drawNotifCircle(dc, x, y) {
        drawRing(dc, x, y);
        var count = System.getDeviceSettings().notificationCount;
        iconBell(dc, x, y - _r * 0.075, _r * 0.055, C_BELL);
        drawCircleText(dc, x, y + n(_r * 0.065), count.toString(), C_TEXT);
    }

    // -----------------------------------------------------------------------
    // Datos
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

    // Devuelve [esAmanecer, "7:24"] con el proximo amanecer/atardecer
    function getSunEvent() {
        if (!(Toybox has :Weather) || !(Weather has :getSunrise)) {
            return null;
        }
        var cond = Weather.getCurrentConditions();
        if (cond == null) {
            return null;
        }
        var loc = cond.observationLocationPosition;
        if (loc == null) {
            return null;
        }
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
        var tomorrow = now.add(new Time.Duration(Gregorian.SECONDS_PER_DAY));
        var rise2 = Weather.getSunrise(loc, tomorrow);
        if (rise2 == null) {
            return null;
        }
        return [true, formatMoment(rise2)];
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

    function getPaletteSetting(key, def) {
        var idx = def;
        try {
            var v = Application.Properties.getValue(key);
            if (v != null) {
                idx = v.toNumber();
            }
        } catch (e) {
            idx = def;
        }
        if (idx == null || idx < 0 || idx >= PALETTE.size()) {
            idx = def;
        }
        return PALETTE[idx];
    }

    // -----------------------------------------------------------------------
    // Iconos dibujados con figuras (se ven bien en cualquier resolucion)
    // -----------------------------------------------------------------------
    function iconSteps(dc, x, y, s, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(n(x - s * 0.45), n(y + s * 0.25), max1(s * 0.3), max1(s * 0.55));
        dc.fillEllipse(n(x + s * 0.45), n(y - s * 0.25), max1(s * 0.3), max1(s * 0.55));
    }

    function iconBolt(dc, x, y, s, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x), n(y), max1(s));
        dc.setColor(C_BG, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            pt(x + s * 0.15, y - s * 0.75),
            pt(x - s * 0.45, y + s * 0.1),
            pt(x - s * 0.05, y + s * 0.1),
            pt(x - s * 0.15, y + s * 0.75),
            pt(x + s * 0.45, y - s * 0.1),
            pt(x + s * 0.05, y - s * 0.1)
        ]);
    }

    function iconSun(dc, x, y, s, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x), n(y), max1(s * 0.45));
        dc.setPenWidth(max1(s * 0.15));
        for (var i = 0; i < 8; i++) {
            var a = Math.PI * i / 4.0;
            var c = Math.cos(a);
            var sn = Math.sin(a);
            dc.drawLine(n(x + c * s * 0.65), n(y - sn * s * 0.65), n(x + c * s), n(y - sn * s));
        }
        dc.setPenWidth(1);
    }

    function iconHeart(dc, x, y, s, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var cr = max1(s * 0.5);
        dc.fillCircle(n(x - s * 0.45), n(y - s * 0.3), cr);
        dc.fillCircle(n(x + s * 0.45), n(y - s * 0.3), cr);
        dc.fillPolygon([
            pt(x - s * 0.93, y - s * 0.15),
            pt(x + s * 0.93, y - s * 0.15),
            pt(x, y + s * 0.95)
        ]);
    }

    function iconFlame(dc, x, y, s, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x), n(y + s * 0.35), max1(s * 0.6));
        dc.fillPolygon([
            pt(x - s * 0.6, y + s * 0.3),
            pt(x + s * 0.1, y - s),
            pt(x + s * 0.6, y + s * 0.3)
        ]);
    }

    function iconBell(dc, x, y, s, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x), n(y - s * 0.2), max1(s * 0.55));
        dc.fillPolygon([
            pt(x - s * 0.55, y - s * 0.2),
            pt(x + s * 0.55, y - s * 0.2),
            pt(x + s * 0.85, y + s * 0.55),
            pt(x - s * 0.85, y + s * 0.55)
        ]);
        dc.fillCircle(n(x), n(y + s * 0.75), max1(s * 0.2));
        dc.fillCircle(n(x), n(y - s * 0.8), max1(s * 0.12));
    }

    function iconSunrise(dc, x, y, s, color, up) {
        var hy = y + s * 0.45;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x), n(hy), max1(s * 0.5));
        // tapa la mitad inferior del sol
        dc.setColor(C_BG, C_BG);
        dc.fillRectangle(n(x - s), n(hy) + 1, n(2 * s) + 1, n(s));
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(max1(s * 0.15));
        dc.drawLine(n(x - s), n(hy), n(x + s), n(hy));
        dc.setPenWidth(1);
        if (up) {
            dc.fillPolygon([pt(x, y - s), pt(x - s * 0.4, y - s * 0.35), pt(x + s * 0.4, y - s * 0.35)]);
        } else {
            dc.fillPolygon([pt(x, y - s * 0.15), pt(x - s * 0.4, y - s * 0.8), pt(x + s * 0.4, y - s * 0.8)]);
        }
    }

    // -----------------------------------------------------------------------
    // Utilidades
    // -----------------------------------------------------------------------
    function polar(angleDeg, radiusK) {
        var a = Math.toRadians(angleDeg);
        var rad = _r * radiusK;
        return [n(_cx + rad * Math.cos(a)), n(_cy - rad * Math.sin(a))];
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
        var d = deg.toNumber() % 360;
        return d < 0 ? d + 360 : d;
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
}
