$ErrorActionPreference = "Stop"
$tokens = $null; $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot "../src/RimWorld/ModTranslationToolkit.ps1"),[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
$names = @("Get-RimWorldNestedLocalizableNodes","Get-DirectDefFieldNode","Resolve-InheritedDefField")
foreach ($node in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $names -contains $n.Name},$true)) { Invoke-Expression $node.Extent.Text }
[xml]$doc = '<ThingDef><defName>Sample</defName><label>sample</label><tools><li><label>first</label></li><!-- comment --><other/><li><label>second</label></li></tools><rulesStrings><li>a->A</li><li>b->B</li></rulesStrings><include><li>Reference</li></include></ThingDef>'
$fields = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
[void]$fields.Add('label')
$lists = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
[void]$lists.Add('rulesStrings')
$results = @(Get-RimWorldNestedLocalizableNodes $doc.DocumentElement '' $fields $lists)
$actual = ($results | ForEach-Object { "$($_.Path)=$($_.Value)" }) -join '|'
$expected = 'label=sample|tools.0.label=first|tools.1.label=second|rulesStrings.0=a->A|rulesStrings.1=b->B'
if ($actual -cne $expected) { throw "Unexpected traversal: $actual" }
Write-Host 'PASS'
