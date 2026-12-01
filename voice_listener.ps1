$ErrorActionPreference = "Stop"
$script:paused = $false
$script:acceptAfter = [DateTime]::MinValue
$recognizer = $null

try {
    Add-Type -AssemblyName System.Speech

    $recognizerInfo = [System.Speech.Recognition.SpeechRecognitionEngine]::InstalledRecognizers() |
        Where-Object { $_.Culture.Name -eq "en-US" } |
        Select-Object -First 1
    if (-not $recognizerInfo) {
        throw "No installed en-US Windows speech recognizer was found."
    }

    $recognizer = New-Object System.Speech.Recognition.SpeechRecognitionEngine -ArgumentList $recognizerInfo
    $recognizer.SetInputToDefaultAudioDevice()
    $recognizer.LoadGrammar((New-Object System.Speech.Recognition.DictationGrammar))
    $wakeBuilder = New-Object System.Speech.Recognition.GrammarBuilder
    $wakeBuilder.Culture = $recognizerInfo.Culture
    $wakeBuilder.Append("Hey")
    $wakeBuilder.Append("Nirfaa")
    $recognizer.LoadGrammar((New-Object System.Speech.Recognition.Grammar -ArgumentList $wakeBuilder))
    $recognizer.InitialSilenceTimeout = [TimeSpan]::FromSeconds(5)
    $recognizer.BabbleTimeout = [TimeSpan]::FromSeconds(2)
    $recognizer.add_SpeechRecognized({
        param($eventSource, $eventArgs)

        if ($script:paused -or [DateTime]::UtcNow -lt $script:acceptAfter -or $eventArgs.Result.Confidence -lt 0.45) {
            return
        }

        $text = $eventArgs.Result.Text.Trim()
        if ($text) {
            $message = [ordered]@{
                type = "utterance"
                text = $text
                confidence = [Math]::Round($eventArgs.Result.Confidence, 2)
            } | ConvertTo-Json -Compress
            [Console]::Out.WriteLine($message)
            [Console]::Out.Flush()
        }
    })

    $recognizer.RecognizeAsync([System.Speech.Recognition.RecognizeMode]::Multiple)
    [Console]::Out.WriteLine((@{ type = "ready"; culture = $recognizerInfo.Culture.Name } | ConvertTo-Json -Compress))
    [Console]::Out.Flush()

    $running = $true
    while ($running) {
        $command = [Console]::ReadLine()
        if ($null -eq $command) {
            break
        }

        switch ($command.Trim()) {
            "pause" {
                $script:paused = $true
            }
            "resume" {
                $script:acceptAfter = [DateTime]::UtcNow.AddSeconds(1)
                $script:paused = $false
            }
            "stop" {
                $running = $false
            }
        }
    }
}
catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
finally {
    if ($null -ne $recognizer) {
        $recognizer.Dispose()
    }
}
