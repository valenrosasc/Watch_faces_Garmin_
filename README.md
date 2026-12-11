# Runner Glow: esfera para Garmin Forerunner

![vista previa](docs/preview.png)

*La vista previa es aproximada: en el reloj se usan las fuentes de Garmin.*

## Qué muestra
- **Hora y minutos** grandes con degradado naranja → rosa (12 o 24 h según tu reloj).
- **Anillo pequeño (rayo):** minutos de intensidad de la semana vs. tu meta.
- **Anillo grande (huellas):** pasos del día vs. tu meta.
- **Anillo inferior (batería):** carga de la batería.
- **Arriba:** ritmo cardíaco.
- **Abajo:** día de la semana y fecha.

En relojes AMOLED (FR165, 265, 965) con pantalla siempre encendida, solo se ve la hora en tono tenue y se mueve un poco cada minuto para proteger la pantalla (Garmin lo exige).

## Relojes compatibles
Forerunner 55, 165, 165 Music, 245/245M, 255/255M/255S/255S Music, 265/265S, 745, 945/945 LTE, 955, 965.
Para agregar más modelos (por ejemplo 570 o 970), en VS Code usa **Monkey C: Edit Products**.

## Cómo compilar y probar
1. Instala [VS Code](https://code.visualstudio.com/) y la extensión **Monkey C** de Garmin.
2. Instala el **Connect IQ SDK Manager** (desde developer.garmin.com/connect-iq/sdk). Con él descarga el SDK más reciente y los dispositivos que quieras, como el Forerunner 165 Music.
3. En VS Code ejecuta **Monkey C: Generate a Developer Key** (solo la primera vez).
4. Abre esta carpeta y ejecuta **Monkey C: Run** para verla en el simulador.
5. Para probarla en tu reloj, ejecuta **Monkey C: Build for Device** y elige `fr165m`. Conecta el reloj por USB y copia el `.prg` a la carpeta `GARMIN/APPS`.

## Cómo publicarla en la tienda Connect IQ
1. Ejecuta **Monkey C: Export Project**. Genera un archivo `.iq`.
2. Entra a https://apps.garmin.com/developer, sube el `.iq` y agrega capturas, descripción e ícono.
3. Garmin la revisa (normalmente unos días) y queda publicada.

> Guarda tu developer key en un lugar seguro: para publicar actualizaciones necesitas la misma.

## Cambiar los números o los colores
Los números son imágenes con degradado, una por cada tamaño de pantalla (carpetas `resources-round-WxH`).
Se generan con `tools/design.py`, que también crea la vista previa `docs/preview.png`:

```bash
pip install pillow
python3 tools/design.py Fredoka-Bold.ttf
```

La fuente usada es **Fredoka Bold** (Google Fonts, licencia libre OFL). Los colores del degradado están en `ORANGE` y `PINK`, en `tools/design.py` y en `source/RunnerFaceView.mc`.
