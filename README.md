# Runner Dash: esfera para Garmin Forerunner

![vista previa](docs/preview.png)

*La vista previa es aproximada: en el reloj se usan las fuentes de Garmin.*

## Qué muestra
| Posición | Dato |
|---|---|
| Centro | Hora (arriba) y minutos (abajo), colores configurables |
| Arco arriba-izq. | Pasos (progreso hacia tu meta diaria) |
| Arco arriba-der. | Batería (días restantes, o % si el reloj no lo da) |
| Arco abajo-izq. | Temperatura (del clima del teléfono) |
| Arco abajo-der. | Ritmo cardíaco |
| Círculo arriba | Calorías |
| Círculo izquierda | Próximo amanecer / atardecer |
| Círculo derecha | Día de la semana y fecha |
| Círculo abajo | Notificaciones |

En relojes AMOLED (FR165, 265, 965) con pantalla siempre encendida, solo se ve la hora en gris y se mueve un poco cada minuto. Así se protege la pantalla del quemado, como exige Garmin.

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

## Ajustes
Desde la app Garmin Connect / Connect IQ se puede cambiar el color de la hora y de los minutos.
Las proporciones del diseño están al inicio de `source/RunnerFaceView.mc` (constantes `K_...`) por si quieres afinar algo.
