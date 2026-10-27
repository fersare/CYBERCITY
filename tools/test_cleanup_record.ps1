#requires -Version 5.1
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'LIMPIAR_GENERADOS.ps1'
$tokens = $null
$parseErrors = $null
$ast = [Management.Automation.Language.Parser]::ParseFile($scriptPath, [ref]$tokens, [ref]$parseErrors)
if ($parseErrors.Count) { throw ($parseErrors.Message -join '; ') }
$helper = $ast.Find({
    param($node)
    $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Write-CleanupRecord'
}, $true)
if ($null -eq $helper) { throw 'Missing record writer.' }
# Load only the formatting helper, never the cleanup script body.
. ([scriptblock]::Create($helper.Extent.Text))
$writer = [IO.StringWriter]::new()
$writer.WriteLine('"Archivo","Bytes","Resultado","Detalle"')
$cases = @(
    @('motion\frame0001.png', 663407, 'eliminado', ''),
    @('captura, prueba.png', 0, 'pendiente', ''),
    @('archivo.png', 1339345780, 'error', 'Acceso denegado a "archivo", reintentar.'),
    @('otra.png', 1, 'error', "Primera linea`r`nSegunda linea")
)
foreach ($case in $cases) { Write-CleanupRecord $writer $case[0] $case[1] $case[2] $case[3] }
$rows = @(ConvertFrom-Csv -InputObject $writer.ToString())
if ($rows.Count -ne $cases.Count) { throw 'Incorrect CSV row count.' }
$checks = 1
for ($i = 0; $i -lt $cases.Count; $i++) {
    if ($rows[$i].Archivo -cne $cases[$i][0] -or [long]$rows[$i].Bytes -ne $cases[$i][1] -or
        $rows[$i].Resultado -cne $cases[$i][2] -or $rows[$i].Detalle -cne $cases[$i][3]) {
        throw ('Incorrect CSV roundtrip: ' + $i)
    }
    $checks++
}
$writer.Dispose()
$caught = $false
try { Write-CleanupRecord $writer 'sin-borrado.png' 1 'pendiente' } catch { $caught = $true }
if (-not $caught) { throw 'A failed writer must stop before deletion.' }
$checks++
$removals = @($ast.FindAll({
    param($node)
    $node -is [Management.Automation.Language.CommandAst] -and $node.GetCommandName() -eq 'Remove-Item'
}, $true))
if ($removals.Count -ne 1 -or $removals[0].Extent.Text -notmatch '-LiteralPath' -or $removals[0].Extent.Text -match '-Recurse') {
    throw 'Removal scope changed.'
}
$checks++
Write-Output ('PASS: ' + $checks + ' cleanup record checks. No files deleted.')
