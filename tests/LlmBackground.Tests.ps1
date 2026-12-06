param([int]$MockPort=0)
$ErrorActionPreference="Stop"
$path=Join-Path $PSScriptRoot "../src/RimWorld/ModTranslationToolkit.ps1"
$t=$null;$e=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$t,[ref]$e)
if ($e.Count) { throw ($e | Out-String) }
$names=@("Get-DefaultTranslationProviderSettings","Get-LanguageByCode","Get-LlmBaseUrl","Get-LlmHeaders","Get-LlmOutputLimit","Invoke-LlmJson","Translate-LlmBatch","Get-Placeholders","Restore-TranslationPlaceholders","Test-TranslationPlaceholderIntegrity","Finalize-TranslatedText","Start-LlmBackgroundBatch","Complete-LlmBackgroundBatch","Invoke-LlmAdaptiveBatch")
foreach ($node in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $names -contains $n.Name},$true)) { Invoke-Expression $node.Extent.Text }
function Assert($condition,$message) { if (-not $condition) { throw $message } }
$script:Languages=@([pscustomobject]@{Code="en";Name="English"},[pscustomobject]@{Code="pl";Name="Polish"})
$s=Get-DefaultTranslationProviderSettings
$s.LlmModel="fake"
$items=@([pscustomobject]@{Source="Hello {0}";Context="ok";Terminology=@()},[pscustomobject]@{Source="Bad";Context="bad";Terminology=@()},[pscustomobject]@{Source="Next";Context="next";Terminology=@()})
$state=[pscustomobject]@{Stop=$false}
$accepted=New-Object System.Collections.ArrayList
$rejected=New-Object System.Collections.ArrayList
$calls=New-Object System.Collections.ArrayList
$request={param($batch,$src,$dst,$opts)
    [void]$calls.Add($batch.Count)
    if ($batch.Count -gt 1 -or $batch[0].Context -eq "bad") { return @{Ok=$false;Error="bad format"} }
    return @{Ok=$true;Result=@{"0"="translated"}}
}
$accept={param($item,$value) [void]$accepted.Add($item.Context)}
$reject={param($item,$message) [void]$rejected.Add($item.Context)}
$events=New-Object System.Collections.ArrayList
$onEvent={param($msg) [void]$events.Add($msg)}
Invoke-LlmAdaptiveBatch $items en pl $s $state $request $accept $reject $onEvent
Assert ($events.Count -eq 3 -and $events[0] -like "Split 3*") "Expected split/retry events"
Assert (($accepted -join ",") -eq "ok,next") "Good entries must survive bad entry"
Assert (($rejected -join ",") -eq "bad") "Bad entry must be reported"
Assert ($calls.Count -eq 6) "Expected recursive split and one retry"
$state.Stop=$true
Invoke-LlmAdaptiveBatch $items en pl $s $state $request $accept $reject
Assert ($calls.Count -eq 6) "Stop must prevent new requests"
$state.Stop=$false
$transport={param($batch,$src,$dst,$opts) @{Ok=$false;Error="LLM request failed: offline"}}
$failed=$false
try { Invoke-LlmAdaptiveBatch $items en pl $s $state $transport $accept $reject } catch { $failed=$true }
Assert $failed "Transport failure must stop"
$cancelled={param($batch,$src,$dst,$opts) @{Cancelled=$true;Ok=$false}}
Invoke-LlmAdaptiveBatch $items en pl $s $state $cancelled $accept $reject
Assert ($accepted.Count -eq 2 -and $rejected.Count -eq 1) "Cancelled request must not accept or reject"

if ($MockPort -gt 0) {
    $s.LlmEndpoint="http://localhost:$MockPort/v1"
    $job=Start-LlmBackgroundBatch @($items[0]) en pl $s
    # Server delays response, so the caller can continue before completion.
    Start-Sleep -Milliseconds 50
    Assert (-not $job.Handle.IsCompleted) "Expected background work to remain in progress"
    $result=Complete-LlmBackgroundBatch $job
    Assert $result.Ok "Background request failed: $($result.Error)"
    Assert ($result.Result["0"] -ceq "Witaj {0}") "Wrong background translation"
    $job=Start-LlmBackgroundBatch @($items[0]) en pl $s
    Start-Sleep -Milliseconds 150
    $stop=$job.PowerShell.BeginStop($null,$null)
    $job.PowerShell.EndStop($stop)
    $job.PowerShell.Dispose()
    Assert $stop.IsCompleted "Cancellation did not complete"
}
"PASS background / adaptive tests"
