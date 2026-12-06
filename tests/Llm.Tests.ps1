$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "../src/RimWorld/ModTranslationToolkit.ps1"
$tokens = $null; $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
$names = @("Get-DefaultTranslationProviderSettings","Get-LlmBaseUrl","Get-LlmHeaders","Get-LlmModels","Translate-Llm","Get-LlmOutputLimit","Invoke-LlmJson","Translate-LlmBatch","Invoke-LlmRimWorldBatch","Get-Placeholders","Protect-TranslationPlaceholders","Restore-TranslationPlaceholders","Test-TranslationPlaceholderIntegrity","Finalize-TranslatedText","Test-TranslationLanguagePair","Translate-Configured")
foreach ($node in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $names -contains $n.Name},$true)) { Invoke-Expression $node.Extent.Text }
function Get-LanguageByCode($code) {
    switch ($code) { "en" { [pscustomobject]@{Name="English"} } "pl" { [pscustomobject]@{Name="Polish"} } }
}
function Assert($condition,$message) { if (-not $condition) { throw $message } }
function Expect-Failure([scriptblock]$action) {
    $failed = $false
    try { & $action | Out-Null } catch { $failed = $true }
    Assert $failed "Expected failure."
}
$script:responseText = '{"translation":"Zażółć ZXQMTTPH0000QXZ ZXQGLOSS0000QXZ"}'
$script:finish = "stop"
function Invoke-RestMethod {
    param($Uri,$Method,$Headers,$ContentType,$Body,$TimeoutSec,$ErrorAction)
    if ($Method -eq "Get") {
        Assert ($Uri -eq "http://localhost:1234/v1/models") "Wrong models route"
        return @{data=@(@{id="mistral"})}
    }
    Assert ($Uri -eq "http://localhost:1234/v1/chat/completions") "Wrong completion route"
    Assert ($TimeoutSec -eq 300) "Wrong timeout"
    $payload = [Text.Encoding]::UTF8.GetString($Body) | ConvertFrom-Json
    Assert ($payload.max_tokens -ge 128 -and $payload.max_tokens -le 8192) "Missing or invalid output limit"
    Assert ($payload.model -eq "mistral") "Wrong model"
    Assert ($payload.messages.Count -eq 2) "Wrong messages"
    Assert ($payload.messages[1].content -match "ZXQMTTPH0000QXZ") "Placeholder not protected"
    if ($payload.messages[1].content -match '"entries"') {
        $data = $payload.messages[1].content | ConvertFrom-Json
        Assert ($data.entries[0].terminology[0].preferred -eq "Witaj") "Glossary context missing"
        Assert ($data.entries[1].text -match "ZXQMTTPH0001QXZ") "Batch marker numbering"
    }
    return @{choices=@(@{finish_reason=$script:finish;message=@{content=$script:responseText}})}
}
$s = Get-DefaultTranslationProviderSettings
$s.Provider = "LLM"; $s.LlmModel = "mistral"
Assert ((Get-LlmModels $s) -eq "mistral") "Model discovery"
Assert ((Test-TranslationLanguagePair en pl $s).Supported) "Language pair"
Assert (-not (Test-TranslationLanguagePair en xx $s).Supported) "Unknown language"
$src = "Hello {0} ZXQGLOSS0000QXZ"
Assert ((Translate-Llm $src en pl $s) -ceq "Zażółć {0} ZXQGLOSS0000QXZ") "UTF8 / restoration"
$script:responseText = '```json' + [Environment]::NewLine + '{"translation":"Witamy, ZXQMTTPH0000QXZ, w kolonii."}' + [Environment]::NewLine + '```'
Assert ((Translate-Llm "Welcome, {0}, to the colony." en pl $s) -ceq "Witamy, {0}, w kolonii.") "Markdown JSON fence"
$script:responseText = "Commentary " + $script:responseText
Expect-Failure { Translate-Llm "Welcome, {0}, to the colony." en pl $s }
foreach ($bad in @("not JSON",'{"translation":""}','{"translation":"missing"}','{"translation":"ZXQMTTPH0000QXZ"}','{"translation":"ZXQMTTPH0000QXZ ZXQGLOSS0000QXZ ZXQGLOSS0000QXZ"}')) {
    $script:responseText = $bad
    Expect-Failure { Translate-Llm $src en pl $s }
}
$script:responseText = '{"translation":"ZXQMTTPH0000QXZ ZXQMTTPH0001QXZ ZXQMTTPH0002QXZ"}'
Assert ((Translate-Llm "{0} {0} [0]" en pl $s) -ceq "{0} {0} [0]") "Repeated placeholders / square marker"
$script:responseText = '{"translation":"ZXQMTTPH0000QXZ ZXQMTTPH0002QXZ ZXQMTTPH0001QXZ"}'
Expect-Failure { Translate-Llm "{0} {0} [0]" en pl $s }
$batch = @(
    [pscustomobject]@{Source="Hello {0}";Terminology=@(@{source="Hello";preferred="Witaj"});Context="Greeting"},
    [pscustomobject]@{Source="Find [0]";Terminology=@();Context="Search"}
)
$script:responseText = '{"translations":[{"id":"1","translation":"Znajdź ZXQMTTPH0001QXZ"},{"id":"0","translation":"Witaj ZXQMTTPH0000QXZ"}]}'
$result = Translate-LlmBatch $batch en pl $s
Assert ($result["0"] -ceq "Witaj {0}" -and $result["1"] -ceq "Znajdź [0]") "Batch IDs / placeholders"
$script:responseText = '{"entries":[{"id":"1","text":"Znajdź ZXQMTTPH0001QXZ"},{"id":"0","text":"Witaj ZXQMTTPH0000QXZ","context":"Greeting"}]}'
$result = Translate-LlmBatch $batch en pl $s
Assert ($result["0"] -ceq "Witaj {0}" -and $result["1"] -ceq "Znajdź [0]") "Alternative schema"
$s.LlmMaxTokens=512
Assert ((Get-LlmOutputLimit @("hello") $s) -eq 512) "Manual token limit"
$s.LlmMaxTokens=0
$script:responseText = '{"entries":[{"id":"0","text":"Hello ZXQMTTPH0000QXZ"},{"id":"1","text":"Znajdź ZXQMTTPH0001QXZ"}]}'
Expect-Failure { Translate-LlmBatch $batch en pl $s }
foreach ($bad in @(
    '{"translations":[{"id":"0","translation":"Witaj ZXQMTTPH0000QXZ"}]}',
    '{"translations":[{"id":"0","translation":"Witaj ZXQMTTPH0000QXZ"},{"id":"0","translation":"Witaj ZXQMTTPH0000QXZ"}]}',
    '{"translations":[{"id":"0","translation":"Witaj ZXQMTTPH0001QXZ"},{"id":"1","translation":"Znajdź ZXQMTTPH0000QXZ"}]}'
)) {
    $script:responseText = $bad
    Expect-Failure { Translate-LlmBatch $batch en pl $s }
}
# Exercise recursive splitting independently of the HTTP mock.
function Get-MatchingRimWorldGlossaryRules($entry,$workflow) {
    if ($entry.Key -eq "exact") { return [pscustomobject]@{Source="Leader";Target="Przywódca"} }
    return [pscustomobject]@{Source="Hello";Target="Witaj"}
}
function Set-RimWorldLearningBaseline($entry,$workflow,$translation) {}
$script:batchCalls = 0
function Translate-LlmBatch($items,$sourceLang,$targetLang,$settings) {
    $script:batchCalls++
    if ($items.Count -gt 1) { throw "LLM batch response count mismatch." }
    Assert ($items[0].Terminology[0].preferred -eq "Witaj") "Glossary preference missing"
    return @{"0"="Witaj"}
}
$entries = @(
    [pscustomobject]@{Source="Hello friend";Key="a";Translation=""},
    [pscustomobject]@{Source="Hello pawn";Key="b";Translation=""},
    [pscustomobject]@{Source="Leader";Key="exact";Translation=""},
    [pscustomobject]@{Source="Keep";Key="c";Translation="Existing"}
)
Invoke-LlmRimWorldBatch $entries Mod en pl $s
Assert ($script:batchCalls -eq 3) "Batch split did not run"
Assert ($entries[0].Translation -eq "Witaj" -and $entries[1].Translation -eq "Witaj" -and $entries[2].Translation -eq "Przywódca" -and $entries[3].Translation -eq "Existing") "Batch integration failed"
Assert ((Get-LlmOutputLimit @("short")) -lt (Get-LlmOutputLimit @("x"*1000))) "Dynamic limit"
$script:finish = "length"
Expect-Failure { Translate-Llm $src en pl $s }
$s.LlmEndpoint = "file:///tmp/x"
Expect-Failure { Get-LlmBaseUrl $s }
$s.LlmEndpoint = "http://example.com/v1"; $s.LlmKey = "secret"
Expect-Failure { Get-LlmBaseUrl $s }
"PASS: LLM provider tests"
