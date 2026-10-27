# Limpieza manual revisada — 15 de octubre de 2026

No se ha ejecutado el borrado desde el agente. El primer intento manual se detuvo tras eliminar un fotograma de prueba; el fallo de escritura del CSV se corrigió. Se puede volver a ejecutar el lanzador: omite automáticamente los objetivos que ya no existen.

## Uso

1. Cierra el juego y cualquier prueba de captura que esté ejecutándose.
2. En la raíz de CyberCity, abre **LIMPIAR_GENERADOS.cmd** con doble clic.
3. Revisa el resumen. Escribe **LIMPIAR** para confirmar o cualquier otra cosa para cancelar.

No requiere permisos de administrador ni cambia la política de ejecución de PowerShell. El lanzador utiliza el PowerShell 7 que ya está instalado con el entorno de trabajo; si falta, intenta el PowerShell de Windows. Si la política de ese intérprete lo bloquea, se detiene, sin desactivarla.

Para consultar únicamente la lista resumida, sin borrar ni escribir archivos, ejecuta desde la raíz:

```powershell
& 'C:\Users\fer06\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -File .\LIMPIAR_GENERADOS.ps1 -VistaPrevia
```

## Alcance

El inventario inicial identificó 3.301 archivos, 3.650.069.053 bytes (3,40 GiB):

- PNG de tandas antiguas de capturas y fotogramas, únicamente en las 22 carpetas incluidas explícitamente en el script.
- Ocho archivos de exportaciones Windows Foundation/Phase0 de septiembre.
- Tres ZIP de herramientas Android, solo si se comprueba que el SDK extraído está presente.

Se conservan los vídeos, las capturas finales, los JSON y documentos de revisión, las guías regionales, las referencias maestras, todo `game`, todo `art`, el SDK instalado y el APK actual. No se busca ni se borra ninguna partida.

No se incluyen archivos modificados después de la auditoría, cuyo corte es `2026-10-16T02:55:54Z` (15 de octubre, hora de Ciudad de México).

## Seguridad y recuperación

El script valida la raíz exacta del proyecto y cada archivo; rechaza rutas externas, enlaces simbólicos y junctions. Solo borra archivos individuales mediante rutas literales, nunca carpetas de forma recursiva. Comprueba tamaño y fecha antes y durante la ejecución y se detiene ante un error.

El borrado es **permanente**, no pasa por la papelera. Las capturas y exportaciones pueden generarse de nuevo; los ZIP pueden descargarse otra vez. El plan y los resultados de cada archivo quedan en `builds/cleanup_reports` después de confirmar. El registro escribe `pendiente` antes de intentar borrar y `eliminado` o `error` después. No existe una copia de recuperación de lo eliminado.

Para repetir la limpieza se puede volver a ejecutar el mismo archivo: los objetivos que ya no existen se omiten. Si cambias el proyecto de carpeta, el script se negará a ejecutarse hasta que se revise su raíz.

## Validación realizada

- Sintaxis analizada sin errores.
- Dos ejecuciones de `-VistaPrevia`, ambas con 3.301 archivos y 3.650.069.053 bytes; salida correcta.
- Seis comprobaciones de rechazo: la raíz misma, rutas externas o con prefijo engañoso, el proyecto de Godot, el APK y el SDK.
- Una única instrucción de eliminación, con `-LiteralPath` y sin `-Recurse`.
- Las pruebas del agente no ejecutan la eliminación. Los registros del primer intento manual se conservan intactos.

Tras corregir el CSV, `tools/test_cleanup_record.ps1` pasa siete comprobaciones en memoria, incluidas comillas, comas, cantidades grandes, saltos de línea y fallo del escritor. La nueva vista previa termina correctamente con los 3.300 objetivos restantes; no ejecuta el borrado.
