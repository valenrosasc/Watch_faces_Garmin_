# Runner Glow: esfera para Garmin

![vista previa](docs/preview.png)

*Vistas previas aproximadas: en el reloj, los textos pequeños usan las fuentes de Garmin.*

## Características
- **Hora gigante** con degradado de color (12 o 24 h según el reloj).
- **6 temas de color**: Atardecer, Océano, Lima, Fuego, Violeta y Hielo.
- **3 anillos de progreso configurables**: cada uno puede mostrar pasos, batería, minutos de intensidad, pisos subidos, Body Battery o estrés.
- **Valor opcional** dentro del anillo grande (por ejemplo `7.2K` pasos).
- **Dato de arriba configurable**: ritmo cardíaco, temperatura, amanecer/atardecer, notificaciones, calorías o nada.
- **Modo siempre encendido (AMOLED)** con números de contorno tenues que se mueven un poco cada minuto para proteger la pantalla.
- Idiomas: inglés, español y portugués.

Todo se configura desde la app **Connect IQ** del teléfono (Mis dispositivos → la esfera → Ajustes).

![temas](docs/store/hero_themes.png)

## Relojes compatibles
- **Forerunner:** 55, 165, 165 Music, 245/245M, 255/255M/255S/255S Music, 265/265S, 745, 945/945 LTE, 955, 965
- **Venu:** 2, 2S, 2 Plus, 3, 3S
- **vivoactive:** 4, 4S, 5
- **fēnix:** 7, 7S, 7X · **epix:** Gen 2

Para agregar más modelos redondos (por ejemplo Forerunner 570/970 o fēnix 8), usa **Monkey C: Edit Products** en VS Code. Si su resolución no está en `SIZES` de `tools/design.py`, agrégala y vuelve a generar las fuentes.

## Cómo compilar y probar
1. Instala [VS Code](https://code.visualstudio.com/) y la extensión **Monkey C** de Garmin.
2. Instala el **Connect IQ SDK Manager** (developer.garmin.com/connect-iq/sdk), descarga el SDK más reciente y los dispositivos de la lista.
3. En VS Code: **Monkey C: Generate a Developer Key** (solo la primera vez).
4. Abre esta carpeta y ejecuta **Monkey C: Run** para verla en el simulador. En el simulador, *File → Edit Persistent Storage → Edit Application.Properties* permite probar los ajustes.
5. Para tu reloj: **Monkey C: Build for Device** → `fr165m`, y copia el `.prg` a `GARMIN/APPS` con el reloj conectado por USB.

## Cómo publicarla en la tienda Connect IQ
1. **Monkey C: Export Project** genera el archivo `.iq`.
2. En https://apps.garmin.com/developer sube el `.iq`, la descripción, el ícono y las capturas listas en `docs/store/` (`hero_themes.png` como imagen principal y una captura por tema).
3. Garmin la revisa (normalmente unos días) y queda publicada.

> Guarda tu developer key en un lugar seguro: para publicar actualizaciones necesitas la misma.

## Cambiar colores o agregar resoluciones
Los números usan una fuente propia (Fredoka Bold, licencia libre OFL) generada para cada tamaño de pantalla en `resources-round-WxH/fonts`. El degradado se pinta en el reloj, así que para cambiar o agregar temas basta con editar `THEME_C1` / `THEME_C2` en `source/RunnerFaceView.mc` (y `THEMES` en `tools/design.py` para las imágenes).

Para regenerar fuentes, vista previa e imágenes de la tienda:

```bash
pip install pillow
python3 tools/design.py Fredoka-Bold.ttf
```
