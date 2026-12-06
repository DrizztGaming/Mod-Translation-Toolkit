$ErrorActionPreference = "Stop"
$tokens = $null; $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot "../src/RimWorld/ModTranslationToolkit.ps1"),[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
$names = @("Get-DefScanFingerprint","Scan-Defs","Add-Entry","Get-DirectDefFieldNode","Resolve-InheritedDefField","Get-RimWorldNestedLocalizableNodes","Add-RimWorldGeneratedDefEntries","ConvertTo-RimWorldEnglishPlural","Get-RimWorldCoverageStats","Test-RimWorldTechnicalEntry")
foreach ($node in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $names -contains $n.Name},$true)) { Invoke-Expression $node.Extent.Text }
$root = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
[void](New-Item -ItemType Directory -Path $root)
function Get-DefRoots($path) { $path }
function Clear-TestEntries {
    $script:Entries = New-Object System.Collections.ArrayList
    $script:EntryKeys = @{}
}
try {
    $xml = Join-Path $root 'Defs.xml'
    Set-Content -LiteralPath $xml -Encoding UTF8 -Value '<Defs><ThingDef Name="Base"><label>parent label</label></ThingDef><ThingDef ParentName="Base"><defName>A</defName></ThingDef><ThingDef ParentName="Base"><defName>B</defName></ThingDef></Defs>'
    $script:DefScanCache = $null
    $script:HybridScanIndex = $null
    Clear-TestEntries
    if ((Scan-Defs $root) -ne 2) { throw 'Initial scan mismatch' }
    $script:Entries[0].Translation = 'edited'
    Clear-TestEntries
    if ((Scan-Defs $root) -ne 2 -or $script:LastDefScanTiming -ne 'CACHE=HIT') { throw 'Cache not used' }
    if ($script:Entries[0].Translation -ne '') { throw 'Cache leaked translation' }
    if (($script:Entries | Where-Object Source -ne 'parent label').Count -ne 0) { throw 'Inherited text mismatch' }
    Set-Content -LiteralPath $xml -Encoding UTF8 -Value '<Defs><ThingDef><defName>C</defName><label>new label</label></ThingDef></Defs>'
    Clear-TestEntries
    if ((Scan-Defs $root) -ne 1 -or $script:LastDefScanTiming -eq 'CACHE=HIT') { throw 'Cache not invalidated' }
    if ($script:Entries[0].Source -ne 'new label') { throw 'Stale text' }
    $stats = Get-RimWorldCoverageStats @{}
    if ($stats.Missing -ne 1 -or $stats.Total -ne 1) { throw 'Coverage mismatch' }
    Write-Host 'PASS'
} finally { Remove-Item -LiteralPath $root -Recurse -Force }
