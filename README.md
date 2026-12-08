# TEAM CERRAO — proyecto Flutter

Proyecto inicial para crear una APK Android independiente, enfocada en el encierre/captura de palomas.

## Qué incluye esta primera base
- Fichas de palomas con anilla, sexo, foto, datos y selección de padres.
- Capturas ligadas a la paloma que hizo el encierre, con foto, anilla, fecha y video opcional limitado al selector a 30 segundos.
- Parejas y alta de pichones desde una pareja, con padre y madre asignados.
- Vista inicial de árbol genealógico y descendientes.
- Registro local de cuidados.
- Persistencia local automática en el teléfono.

## Importante
- Este ZIP contiene el **código fuente Flutter**, no una APK compilada.
- No necesitas instalar Flutter en tu PC: el workflow de GitHub Actions prepara Flutter y compila la APK en la nube.
- Esta es una primera versión de desarrollo. Debe compilarse y probarse en el Samsung A07 antes de considerarla lista.
- En esta base, las fotos y videos se guardan como rutas locales del dispositivo; los datos de texto se guardan en preferencias locales. La persistencia de medios y el respaldo/recuperación de archivos deben reforzarse en una siguiente versión antes de usarla como archivo definitivo.
- Las notificaciones con la app cerrada todavía no están implementadas en esta base.
- No desinstales ni borres datos de una versión anterior esperando que migre automáticamente: esta base es independiente.

## Cómo subirlo a GitHub
1. Crea un repositorio nuevo, por ejemplo `team-cerrao`.
2. Descomprime este ZIP en tu computadora.
3. Sube **el contenido** de la carpeta al repositorio (no subas la carpeta contenedora como una subcarpeta adicional).
4. Comprueba que `pubspec.yaml`, `lib/main.dart` y `.github/workflows/build-apk.yml` aparecen en la raíz del repositorio.

## Cómo generar la APK
1. En GitHub abre el repositorio.
2. Entra en la pestaña **Actions**.
3. Selecciona **Compilar APK TEAM CERRAO**.
4. Pulsa **Run workflow** si no se ejecutó automáticamente al subir archivos.
5. Espera a que termine correctamente.
6. Abre la ejecución y descarga el artefacto `TEAM-CERRAO-APK`.

Si el workflow falla, comparte una captura del error y lo corregimos.
