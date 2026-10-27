#requires -Version 5.1
[CmdletBinding()]
param([switch]$VistaPrevia)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$expectedRoot = 'C:\Users\fer06\Desktop\Carpeta de archivos\CyberCity'
$cleanupRoot = [IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\')
if (-not [string]::Equals($cleanupRoot, $expectedRoot, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Este script solo puede usarse desde la carpeta CyberCity que se audito.'
}
$cleanupPrefix = $cleanupRoot + [IO.Path]::DirectorySeparatorChar
if (-not (Test-Path -LiteralPath (Join-Path $cleanupRoot 'game\project.godot') -PathType Leaf)) {
    throw 'No se encontro el proyecto de Godot esperado. No se modifica nada.'
}
$cutoff = [DateTimeOffset]::Parse('2026-10-16T02:55:54Z').UtcDateTime
$targets = [Collections.Generic.List[object]]::new()
$seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)

function Assert-SafePath([string]$Candidate) {
    $absolute = [IO.Path]::GetFullPath($Candidate)
    if (-not $absolute.StartsWith($cleanupPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw ('Ruta fuera del proyecto: ' + $absolute)
    }
    # Check every ancestor, not just the file itself: no junctions or symlinks.
    $cursor = $absolute
    while (-not [string]::IsNullOrEmpty($cursor)) {
        if (Test-Path -LiteralPath $cursor) {
            $entry = Get-Item -LiteralPath $cursor -Force
            if (($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw ('No se permiten enlaces o junctions: ' + $cursor)
            }
        }
        $parent = [IO.Path]::GetDirectoryName($cursor)
        if ($parent -eq $cursor) { break }
        $cursor = $parent
    }
    return $absolute
}

function Add-Candidate([IO.FileInfo]$Entry, [string]$Category) {
    $absolute = Assert-SafePath $Entry.FullName
    if ($Entry.LastWriteTimeUtc -gt $cutoff -or $Entry.CreationTimeUtc -gt $cutoff) { return }
    if (-not $seen.Add($absolute)) { return }
    foreach ($protected in @('game', 'art', 'design\ui_reference', '.tooling\android-sdk', 'builds\android')) {
        $protectedPrefix = (Join-Path $cleanupRoot $protected) + '\'
        if ($absolute.StartsWith($protectedPrefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw ('Archivo protegido: ' + $absolute)
        }
    }
    $targets.Add([PSCustomObject]@{
        Path = $absolute
        RelativePath = $absolute.Substring($cleanupPrefix.Length)
        Bytes = [long]$Entry.Length
        LastWriteUtcTicks = $Entry.LastWriteTimeUtc.Ticks
        CreatedUtcTicks = $Entry.CreationTimeUtc.Ticks
        Category = $Category
    })
}

function Write-CleanupRecord(
    [IO.TextWriter]$Writer,
    [string]$RelativePath,
    [long]$Bytes,
    [string]$Result,
    [string]$Detail = ''
) {
    # Finish formatting before passing one complete string to WriteLine.
    $line = '"{0}",{1},"{2}","{3}"' -f $RelativePath.Replace('"','""'), $Bytes, $Result.Replace('"','""'), $Detail.Replace('"','""')
    $Writer.WriteLine($line)
}

Write-Host 'Comprobando las carpetas auditadas. No se borra nada durante la revision...'
$pngDirectories = @(
    'design\combat_runtime_review_v3\motion',
    'design\verification\map_hud_v7_20261005\motion',
    'design\verification\map_hud_v7_20261005\motion_review',
    'design\verification\map_hud_v7_20261005\motion_release',
    'design\verification\map_hud_v7_20261005\runtime',
    'design\verification\map_hud_v7_20261005\runtime_review',
    'design\verification\map_hud_v7_20261005\runtime_final',
    'design\verification\map_v6_20261005_interiors\before',
    'design\verification\map_v6_20261005_interiors\after',
    'design\verification\map_v6_20261005_interiors\after2',
    'design\verification\map_v6_20261005_integration\before',
    'design\verification\map_v6_20261005_integration\after_candidate',
    'design\verification\map_v6_20261005_east\before',
    'design\verification\map_v6_20261005_east\after',
    'design\verification\map_v6_20261005_east\after2',
    'design\verification\map_v6_20261005_industrial\before',
    'design\verification\map_v6_20261005_industrial\after',
    'design\verification\map_v6_20261005_industrial\after2',
    'design\verification\map_v6_20261004\candidate',
    'design\verification\map_v6_20261004\corporate_registration_v2',
    'design\verification\map_v6_20261004\refined_candidate',
    'design\verification\map_v6_20261004\live'
)
foreach ($relative in $pngDirectories) {
    $directory = Assert-SafePath (Join-Path $cleanupRoot $relative)
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) { continue }
    $pending = [Collections.Generic.Stack[string]]::new()
    $pending.Push($directory)
    while ($pending.Count -gt 0) {
        $current = Assert-SafePath ($pending.Pop())
        foreach ($entry in Get-ChildItem -LiteralPath $current -Force) {
            $null = Assert-SafePath $entry.FullName
            if ($entry.PSIsContainer) {
                $pending.Push($entry.FullName)
            } elseif ($entry.Extension -ieq '.png') {
                Add-Candidate $entry 'Capturas y fotogramas antiguos'
            }
        }
    }
}

$oldWindowsFiles = @(
    'builds\windows\CyberCityFoundation.console.exe',
    'builds\windows\CyberCityFoundation.exe',
    'builds\windows\CyberCityFoundation.pck',
    'builds\windows\CyberCityFoundationRelease.exe',
    'builds\windows\CyberCityFoundationRelease.pck',
    'builds\windows\CyberCityPhase0.console.exe',
    'builds\windows\CyberCityPhase0.exe',
    'builds\windows\CyberCityPhase0.pck'
)
foreach ($relative in $oldWindowsFiles) {
    $path = Assert-SafePath (Join-Path $cleanupRoot $relative)
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        Add-Candidate (Get-Item -LiteralPath $path) 'Exportaciones Windows de septiembre'
    }
}

$sdkReady = $true
foreach ($relative in @(
    '.tooling\android-sdk\platform-tools\adb.exe',
    '.tooling\android-sdk\build-tools\35.0.1\aapt2.exe',
    '.tooling\android-sdk\platforms\android-35\android.jar'
)) {
    $path = Assert-SafePath (Join-Path $cleanupRoot $relative)
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { $sdkReady = $false }
}
if ($sdkReady) {
    foreach ($relative in @(
        '.tooling\downloads\build-tools-35.0.1.zip',
        '.tooling\downloads\platform-35.zip',
        '.tooling\downloads\platform-tools-windows.zip'
    )) {
        $path = Assert-SafePath (Join-Path $cleanupRoot $relative)
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            Add-Candidate (Get-Item -LiteralPath $path) 'ZIP de SDK ya instalado'
        }
    }
} else {
    Write-Host 'No se ha comprobado el SDK instalado: se conservaran sus ZIP.'
}

Write-Host ''
Write-Host 'LIMPIEZA REVISADA DE CYBER CITY' -ForegroundColor Cyan
Write-Host ('Proyecto: ' + $cleanupRoot)
Write-Host 'No se incluyen archivos creados o modificados despues de la auditoria.'
Write-Host ''
$targets | Group-Object Category | ForEach-Object {
    [PSCustomObject]@{
        Categoria = $_.Name
        Archivos = $_.Count
        MB = [Math]::Round(($_.Group | Measure-Object Bytes -Sum).Sum / 1MB, 2)
    }
} | Format-Table -AutoSize | Out-Host

$totalBytes = [long](($targets | Measure-Object Bytes -Sum).Sum)
Write-Host ('TOTAL: {0} archivos, {1:N2} GiB ({2:N2} GB).' -f $targets.Count, ($totalBytes / 1GB), ($totalBytes / 1000000000))
Write-Host 'Se conservan codigo, assets, referencias maestras, partidas, APK y SDK.'
Write-Host 'Tambien se conservan los videos y las revisiones finales.'
if ($VistaPrevia) {
    Write-Host 'VISTA PREVIA: no se ha borrado ni escrito ningun archivo.'
    return
}
if ($targets.Count -eq 0) {
    Write-Host 'No queda nada de la lista que limpiar.'
    return
}
Write-Host ''
Write-Host 'El borrado es PERMANENTE: no usa la papelera.' -ForegroundColor Yellow
Write-Host 'Los archivos elegidos son salidas regenerables; para recuperarlos habra que generarlos otra vez.'
$answer = Read-Host 'Escribe exactamente LIMPIAR para continuar; cualquier otra respuesta cancela'
if ($answer -cne 'LIMPIAR') {
    Write-Host 'Cancelado. No se ha eliminado nada.'
    return
}

# Revalidate the complete inventory before the first deletion.
foreach ($target in $targets) {
    $null = Assert-SafePath $target.Path
    $entry = Get-Item -LiteralPath $target.Path -Force
    if ($entry.PSIsContainer -or $entry.Length -ne $target.Bytes -or $entry.LastWriteTimeUtc.Ticks -ne $target.LastWriteUtcTicks -or $entry.CreationTimeUtc.Ticks -ne $target.CreatedUtcTicks) {
        throw ('La lista cambio desde la vista previa. No se inicia el borrado: ' + $target.Path)
    }
}

$reportDirectory = Assert-SafePath (Join-Path $cleanupRoot 'builds\cleanup_reports')
if (-not (Test-Path -LiteralPath $reportDirectory)) {
    $null = New-Item -ItemType Directory -Path $reportDirectory
}
$reportId = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N')
$planPath = Assert-SafePath (Join-Path $reportDirectory ($reportId + '-plan.csv'))
$resultPath = Assert-SafePath (Join-Path $reportDirectory ($reportId + '-resultados.csv'))
$targets | Select-Object RelativePath, Bytes, LastWriteUtcTicks, CreatedUtcTicks, Category |
    Export-Csv -LiteralPath $planPath -NoTypeInformation -Encoding UTF8
$journal = [IO.StreamWriter]::new($resultPath, $false, [Text.UTF8Encoding]::new($true))
$journal.AutoFlush = $true
$journal.WriteLine('"Archivo","Bytes","Resultado","Detalle"')
$removedCount = 0
$removedBytes = 0L
$failure = $null
try {
    foreach ($target in $targets) {
        try {
            $absolute = Assert-SafePath $target.Path
            $entry = Get-Item -LiteralPath $absolute -Force
            if ($entry.PSIsContainer -or $entry.Length -ne $target.Bytes -or $entry.LastWriteTimeUtc.Ticks -ne $target.LastWriteUtcTicks -or $entry.CreationTimeUtc.Ticks -ne $target.CreatedUtcTicks) {
                throw 'El archivo cambio durante la limpieza.'
            }
            # Record intent before deletion so even an interrupted run has a trace.
            Write-CleanupRecord $journal $target.RelativePath $target.Bytes 'pendiente'
            # Individual, validated literal files only. Never recursive deletion.
            Remove-Item -LiteralPath $absolute -Force -ErrorAction Stop
            $removedCount++
            $removedBytes += $target.Bytes
            Write-CleanupRecord $journal $target.RelativePath $target.Bytes 'eliminado'
        } catch {
            $failure = $_.Exception.Message
            try {
                Write-CleanupRecord $journal $target.RelativePath $target.Bytes 'error' $failure
            } catch {
                Write-Warning ('No se pudo completar el registro: ' + $_.Exception.Message)
            }
            break
        }
        if ($removedCount % 50 -eq 0) {
            Write-Progress -Activity 'Limpiando salidas antiguas' -Status ($removedCount.ToString() + ' de ' + $targets.Count) -PercentComplete (100.0 * $removedCount / $targets.Count)
        }
    }
} finally {
    $journal.Dispose()
    Write-Progress -Activity 'Limpiando salidas antiguas' -Completed
}
Write-Host ''
Write-Host ('Eliminados: {0} archivos. Espacio: {1:N2} GiB.' -f $removedCount, ($removedBytes / 1GB))
Write-Host ('Registro: ' + $resultPath)
if ($null -ne $failure) {
    Write-Warning ('La limpieza se detuvo: ' + $failure + '. El registro indica lo que ya se elimino.')
    exit 1
}
Write-Host 'Limpieza terminada. El juego y el APK se han conservado.' -ForegroundColor Green
