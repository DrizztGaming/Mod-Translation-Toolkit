$ErrorActionPreference = "Stop"
$tokens = $null; $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot "../src/RimWorld/ModTranslationToolkit.ps1"),[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
$names = @("Get-Placeholders","Protect-TranslationPlaceholders","Restore-TranslationPlaceholders","Test-TranslationPlaceholderIntegrity","Finalize-TranslatedText")
foreach ($node in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $names -contains $n.Name},$true)) { Invoke-Expression $node.Extent.Text }
$src = '{LEADERKIND_label} {0_label} {RESEARCH} {RESEARCH} [escortees0_label] \n'
$map = $null
$protected = Protect-TranslationPlaceholders $src ([ref]$map)
if ($map.Count -ne 6) { throw "Expected six independent markers" }
if ((Finalize-TranslatedText $src $protected $map) -cne $src) { throw "Round trip failed" }
if (Test-TranslationPlaceholderIntegrity $src ($src.Replace('{RESEARCH}','{badania}'))) { throw "Corruption accepted" }
if (Test-TranslationPlaceholderIntegrity $src ($src.Replace('[escortees0_label]',''))) { throw "Missing grammar reference accepted" }
Write-Host "PASS"
