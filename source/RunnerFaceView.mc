import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// ---------------------------------------------------------------------------
// Colores
// ---------------------------------------------------------------------------
const C_BG     = 0x000000;
const C_TEXT   = 0xFFFFFF;
const C_ORANGE = 0xFFAA50;   // inicio del degradado
const C_PINK   = 0xF0407A;   // final del degradado
const C_TRACK  = 0x222222;   // fondo de los anillos
const C_TICK   = 0x3A3A3A;   // marcas de minutos
const C_TICK_H = 0x777777;   // marcas de horas
const C_AOD    = 0x9A5070;   // hora en modo "siempre encendido" (AMOLED)

// ---------------------------------------------------------------------------
// Posiciones (relativas al radio de la pantalla; x,y desde el centro).
// Deben coincidir con tools/design.py si quieres que la vista previa sea igual.
// ---------------------------------------------------------------------------
const DIGITS_X   = 0.22;   // centro horizontal de los numeros
const HOUR_Y     = -0.30;  // centro vertical de la hora
const MIN_Y      = 0.24;   // centro vertical de los minutos
const DIGIT_GAP  = 0.03;   // espacio entre los dos digitos
const DATE_Y     = 0.64;
const HR_X       = 0.12;
const HR_Y       = -0.72;

class RunnerFaceView extends WatchUi.WatchFace {

    private var _cx = 0;
    private var _cy = 0;
    private var _r = 0;
    private var _font = Graphics.FONT_SMALL;
    private var _sleeping = false;
    private var _burnIn = false;
    private var _digitsL = [];
    private var _digitsR = [];

    function initialize() {
        WatchFace.initialize();
        // Numeros con degradado (imagenes en resources-round-WxH/drawables)
        _digitsL = [
            Rez.Drawables.D0L, Rez.Drawables.D1L, Rez.Drawables.D2L, Rez.Drawables.D3L, Rez.Drawables.D4L,
            Rez.Drawables.D5L, Rez.Drawables.D6L, Rez.Drawables.D7L, Rez.Drawables.D8L, Rez.Drawables.D9L
        ];
        _digitsR = [
            Rez.Drawables.D0R, Rez.Drawables.D1R, Rez.Drawables.D2R, Rez.Drawables.D3R, Rez.Drawables.D4R,
            Rez.Drawables.D5R, Rez.Drawables.D6R, Rez.Drawables.D7R, Rez.Drawables.D8R, Rez.Drawables.D9R
        ];
    }

    function onLayout(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        _cx = w / 2;
        _cy = h / 2;
        _r = (w < h ? w : h) / 2;

        var fonts = [Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY];
        _font = Graphics.FONT_XTINY;
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getFontHeight(fonts[i]) <= _r * 0.15) {
                _font = fonts[i];
                break;
            }
        }

        var ds = System.getDeviceSettings();
        _burnIn = (ds has :requiresBurnInProtection) && ds.requiresBurnInProtection;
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

        // AMOLED con pantalla siempre encendida: solo la hora, tenue y
        // moviendose un poco cada minuto para evitar quemado de pantalla.
        if (_sleeping && _burnIn) {
            drawLowPower(dc, clock);
            return;
        }

        drawTicks(dc);

        var info = ActivityMonitor.getInfo();

        // Anillo pequeno: minutos de intensidad de la semana
        var imPct = 0.0;
        if (info != null && info has :activeMinutesWeek && info.activeMinutesWeek != null &&
            info.activeMinutesWeekGoal != null && info.activeMinutesWeekGoal > 0) {
            imPct = info.activeMinutesWeek.total.toFloat() / info.activeMinutesWeekGoal;
        }
        var p = pos(-0.36, -0.50);
        drawRing(dc, p[0], p[1], _r * 0.10, _r * 0.035, imPct);
        iconBolt(dc, p[0], p[1], _r * 0.042);

        // Anillo grande: pasos
        var stepPct = 0.0;
        if (info != null && info.steps != null && info.stepGoal != null && info.stepGoal > 0) {
            stepPct = info.steps.toFloat() / info.stepGoal;
        }
        p = pos(-0.50, -0.02);
        drawRing(dc, p[0], p[1], _r * 0.21, _r * 0.045, stepPct);
        iconFeet(dc, p[0], p[1], _r * 0.088);

        // Anillo inferior: bateria
        var batt = System.getSystemStats().battery;
        p = pos(-0.36, 0.44);
        drawRing(dc, p[0], p[1], _r * 0.15, _r * 0.040, batt / 100.0);
        iconBattery(dc, p[0], p[1], _r * 0.063, batt / 100.0);

        drawHeartRate(dc);
        drawTime(dc, clock);
        drawDate(dc);
    }

    // -----------------------------------------------------------------------
    // Hora con numeros en degradado
    // -----------------------------------------------------------------------
    function drawTime(dc, clock) {
        drawNumber(dc, formatHour(clock.hour), HOUR_Y);
        drawNumber(dc, clock.min.format("%02d"), MIN_Y);
    }

    function drawNumber(dc, text, yRel) {
        var a = WatchUi.loadResource(_digitsL[text.substring(0, 1).toNumber()]);
        var b = WatchUi.loadResource(_digitsR[text.substring(1, 2).toNumber()]);
        var gap = n(_r * DIGIT_GAP);
        var total = a.getWidth() + gap + b.getWidth();
        var x = n(_cx + _r * DIGITS_X - total / 2.0);
        var y = n(_cy + _r * yRel - a.getHeight() / 2.0);
        dc.drawBitmap(x, y, a);
        dc.drawBitmap(x + a.getWidth() + gap, y, b);
    }

    function drawLowPower(dc, clock) {
        var text = formatHour(clock.hour) + ":" + clock.min.format("%02d");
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
    // Fecha y ritmo cardiaco
    // -----------------------------------------------------------------------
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

    function drawHeartRate(dc) {
        var hr = getHeartRate();
        var p = pos(HR_X, HR_Y);
        iconHeart(dc, p[0], p[1], _r * 0.045);
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(p[0] + n(_r * 0.08), p[1], _font, hr == null ? "--" : hr.toString(),
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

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

    // -----------------------------------------------------------------------
    // Marcas alrededor
    // -----------------------------------------------------------------------
    function drawTicks(dc) {
        var rad = _r * 0.955;
        var small = max1(_r * 0.008);
        var big = max1(_r * 0.014);
        for (var i = 0; i < 60; i++) {
            var a = Math.PI * i / 30.0;
            var isHour = (i % 5 == 0);
            dc.setColor(isHour ? C_TICK_H : C_TICK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(n(_cx + rad * Math.cos(a)), n(_cy - rad * Math.sin(a)), isHour ? big : small);
        }
    }

    // -----------------------------------------------------------------------
    // Anillo de progreso con degradado naranja -> rosa y punto al final
    // -----------------------------------------------------------------------
    function drawRing(dc, x, y, rad, pen, pct) {
        if (pct < 0) { pct = 0.0; }
        if (pct > 1) { pct = 1.0; }
        var ir = n(rad);
        var pw = max1(pen);

        dc.setPenWidth(pw);
        dc.setColor(C_TRACK, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(x, y, ir);

        var sweep = 360.0 * pct;
        if (sweep >= 1) {
            var segs = Math.ceil(sweep / 4.0).toNumber();
            for (var i = 0; i < segs; i++) {
                var a0 = 90 - sweep * i / segs;
                var a1 = 90 - sweep * (i + 1) / segs - 1;   // 1 grado de solape
                dc.setColor(mix(C_ORANGE, C_PINK, i.toFloat() / segs), Graphics.COLOR_TRANSPARENT);
                dc.drawArc(x, y, ir, Graphics.ARC_CLOCKWISE, norm(a0), norm(a1));
            }
        }
        dc.setPenWidth(1);

        // punto al final del progreso
        var ae = Math.toRadians(90 - sweep);
        dc.setColor(C_PINK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(n(x + rad * Math.cos(ae)), n(y - rad * Math.sin(ae)), max1(pen * 1.1));
    }

    // -----------------------------------------------------------------------
    // Iconos blancos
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

    function iconBattery(dc, x, y, s, pct) {
        var w = s * 1.0;
        var h = s * 1.6;
        var pen = max1(s * 0.15);
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(pen);
        dc.drawRoundedRectangle(n(x - w / 2), n(y - h / 2), n(w), n(h), max1(s * 0.15));
        dc.setPenWidth(1);
        dc.fillRectangle(n(x - w * 0.2), n(y - h / 2 - s * 0.22), n(w * 0.4), max1(s * 0.22));
        if (pct < 0) { pct = 0.0; }
        if (pct > 1) { pct = 1.0; }
        var inner = h - s * 0.5;
        var fillH = inner * pct;
        if (fillH >= 1) {
            dc.fillRectangle(n(x - w / 2 + s * 0.25), n(y + h / 2 - s * 0.25 - fillH),
                n(w - s * 0.5), n(fillH));
        }
    }

    function iconBolt(dc, x, y, s) {
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            pt(x + s * 0.3, y - s),
            pt(x - s * 0.6, y + s * 0.15),
            pt(x - s * 0.05, y + s * 0.15),
            pt(x - s * 0.3, y + s),
            pt(x + s * 0.6, y - s * 0.15),
            pt(x + s * 0.05, y - s * 0.15)
        ]);
    }

    function iconHeart(dc, x, y, s) {
        dc.setColor(C_PINK, Graphics.COLOR_TRANSPARENT);
        var cr = max1(s * 0.5);
        dc.fillCircle(n(x - s * 0.45), n(y - s * 0.3), cr);
        dc.fillCircle(n(x + s * 0.45), n(y - s * 0.3), cr);
        dc.fillPolygon([
            pt(x - s * 0.93, y - s * 0.15),
            pt(x + s * 0.93, y - s * 0.15),
            pt(x, y + s * 0.95)
        ]);
    }

    // -----------------------------------------------------------------------
    // Utilidades
    // -----------------------------------------------------------------------
    function pos(xRel, yRel) {
        return [n(_cx + _r * xRel), n(_cy + _r * yRel)];
    }

    function mix(c1, c2, t) {
        var r1 = (c1 >> 16) & 0xFF;
        var g1 = (c1 >> 8) & 0xFF;
        var b1 = c1 & 0xFF;
        var r2 = (c2 >> 16) & 0xFF;
        var g2 = (c2 >> 8) & 0xFF;
        var b2 = c2 & 0xFF;
        var r = (r1 + (r2 - r1) * t).toNumber();
        var g = (g1 + (g2 - g1) * t).toNumber();
        var b = (b1 + (b2 - b1) * t).toNumber();
        return (r << 16) | (g << 8) | b;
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
