# Compresor de videos para Windows

Convierte una carpeta de grabaciones a MP4 con HandBrake. Recorre las subcarpetas y conserva la orientación y la estructura de directorios. Los originales permanecen en su ubicación.

## Instalación

1. Instala [HandBrake para Windows](https://handbrake.fr/downloads.php) de 64 bits en `C:\Program Files\HandBrake`. El motor usa directamente `hb.dll` y los identificadores de filtros de la versión 1.12.0. Otras versiones pueden requerir ajustes.
2. Instala [PowerShell 7.4 o posterior](https://github.com/PowerShell/PowerShell/releases) y [Node.js 22 o posterior](https://nodejs.org/). Comprueba que funcionan `pwsh -v` y `node -v` en una consola nueva.
3. Descarga el [ZIP del repositorio](https://github.com/caeforga/caeforga/archive/refs/heads/main.zip), extráelo y conserva juntos los archivos de la carpeta `Compresor`. No hace falta instalar paquetes npm.

## Uso

Abre **Comprimir.cmd** y elige primero el origen y después un destino fuera del origen. La conversión comienza al confirmar el destino. Para probar, usa una carpeta con un par de clips. También puedes ejecutar desde PowerShell en la carpeta de la aplicación:

```powershell
.\Comprimir.cmd "D:\Viajes\Enero" "E:\Respaldos"
```

La consola muestra el archivo actual y su posición en el lote. En el destino se crea una carpeta con el nombre del origen y un identificador de ocho caracteres derivado de su ruta. Allí encontrarás las copias y el archivo local `registro.txt`.

- **Pausar**. Pulsa **P** y espera a que termine el archivo actual.
- **Continuar**. Vuelve a elegir las mismas rutas. Se omiten las salidas con la misma fecha de modificación del original. Si las fechas difieren, revisa el conflicto en el registro. Esta comprobación no compara el contenido.
- **Revisar**. Comprueba el recuento de errores y reproduce algunas copias. Si interrumpes la aplicación por la fuerza pueden quedar archivos temporales `*.partial.mp4`.

## Configuración de salida

| Entrada | Salida esperada |
| --- | --- |
| 3840 × 2160 | 1920 × 1080 |
| 2160 × 3840 | 1080 × 1920 |
| 4500 × 3000 | 1620 × 1080 |
| 1280 × 720 | Copia del original |

El lado largo se limita a 1920 píxeles y el corto a 1080. Se redondea a dimensiones pares, sin recortar ni ampliar. El motor usa HEVC de 10 bits, RF 21, preset medium, píxeles cuadrados y frecuencia de fotogramas de origen. Intenta copiar el audio AAC. Los MOV y M4V convertidos reciben el sufijo adicional `.mp4`.

## Compatibilidad y límites

- Admite MP4, MOV y M4V convencionales con una pista de video y hasta una de audio. Los archivos fragmentados o con varias pistas pueden fallar durante el análisis.
- Se copia el original si ya cabe en el límite, si el audio no está marcado como `mp4a` o si la conversión no ahorra espacio. En esos casos puede conservarse una resolución superior a 1080p.
- Antes de aceptar una conversión se comprueban dimensiones, cantidad de fotogramas, duración y presencia de audio. Consulta el registro si una comprobación falla.
- La compresión tiene pérdidas. No se garantiza conservar HDR, subtítulos, telemetría DJI, giroscopio ni otros metadatos. Conserva los originales para edición y estabilización.

## Archivos

| Archivo | Función |
| --- | --- |
| Comprimir.cmd | Localiza las dependencias e inicia la aplicación |
| Inicio.ps1 | Selecciona carpetas, organiza el lote y registra incidencias |
| motor.ps1 | Ejecuta HandBrake en un proceso por video |
| video.cjs | Lee las pistas, calcula dimensiones y verifica la salida |
