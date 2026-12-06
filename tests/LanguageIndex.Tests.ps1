$ErrorActionPreference = "Stop"
$tokens = $null; $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot "../src/RimWorld/ModTranslationToolkit.ps1"),[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
$names = @("Get-RimWorldCanonicalLanguageId","New-RimWorldLanguageIndex","Find-RimWorldExistingLanguageEntry")
foreach ($node in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $names -contains $n.Name},$true)) { Invoke-Expression $node.Extent.Text }
$map = @{}
foreach ($item in @(
    @{File='DefInjected\ThingDef\A.xml';Key='Example.label';Text='One'},
    @{File='DefInjected\ThingDef\B.xml';Key='Example.label';Text='Two'},
    @{File='DefInjected\AbilityDef\A.xml';Key='Example.label';Text='Ability'},
    @{File='Keyed\A.xml';Key='Hello';Text='Hello'}
)) {
    $map["$($item.File)|$($item.Key)".ToLowerInvariant()] = [pscustomobject]$item
}
$idx = New-RimWorldLanguageIndex $map
$script:CrossFileTranslationConflicts = New-Object System.Collections.ArrayList
function Lookup($file,$key,$type) {
    Find-RimWorldExistingLanguageEntry $map ([pscustomobject]@{File=$file;Key=$key;DefType=$type}) $idx
}
if ((Lookup 'DefInjected\ThingDef\A.xml' 'Example.label' ThingDef).Text -ne 'One') { throw 'Exact match lost' }
if ($null -ne (Lookup 'DefInjected\ThingDef\C.xml' 'Example.label' ThingDef)) { throw 'Conflict not rejected' }
if ($script:CrossFileTranslationConflicts.Count -ne 1) { throw 'Conflict not recorded' }
if ((Lookup 'DefInjected\AbilityDef\B.xml' 'Example.label' AbilityDef).Text -ne 'Ability') { throw 'Type scoping broken' }
if ((Lookup 'Keyed\B.xml' 'Hello' '').Text -ne 'Hello') { throw 'Keyed fallback broken' }
if ($null -ne (Lookup 'Keyed\B.xml' 'Missing' '')) { throw 'Missing key matched' }
Write-Host 'PASS'
