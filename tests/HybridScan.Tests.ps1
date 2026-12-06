$ErrorActionPreference = "Stop"
$tokens = $null; $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot "../src/RimWorld/ModTranslationToolkit.ps1"),[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
$names = @("Get-RimWorldCanonicalLanguageId","Add-Entry")
foreach ($node in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $names -contains $n.Name},$true)) { Invoke-Expression $node.Extent.Text }
$script:Entries = New-Object System.Collections.ArrayList
$script:EntryKeys = @{}
$script:HybridScanIndex = @{}
Add-Entry DefInjected 'DefInjected\ThingDef\English.xml' 'Example.label' 'Preferred'
Add-Entry DefInjected 'DefInjected\ThingDef\ThingDef.xml' 'Example.label' 'Duplicate' ThingDef
Add-Entry DefInjected 'DefInjected\ThingDef\ThingDef.xml' 'Example.description' 'Missing field' ThingDef
Add-Entry DefInjected 'DefInjected\AbilityDef\AbilityDef.xml' 'Example.label' 'Different type' AbilityDef
Add-Entry Language 'Keyed\A.xml' 'ExampleKey' 'First'
Add-Entry Language 'Keyed\B.xml' 'ExampleKey' 'Duplicate'
if ($script:Entries.Count -ne 4) { throw "Expected four unique entries" }
if ($script:Entries[0].Source -ne 'Preferred') { throw "Localization priority lost" }
$script:HybridScanIndex = $null
$script:EntryKeys = @{}
$script:Entries.Clear()
Add-Entry DefInjected 'DefInjected\ThingDef\English.xml' 'Example.label' 'Preferred'
Add-Entry DefInjected 'DefInjected\ThingDef\ThingDef.xml' 'Example.label' 'Duplicate' ThingDef
if ($script:Entries.Count -ne 2) { throw "Deep scan behavior changed" }
Write-Host "PASS"
