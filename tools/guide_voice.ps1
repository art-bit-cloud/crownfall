# Temporary guide voice of the opening, made by a voice of Windows. The files stay out of git: a real voice takes their place with the same names.
# Usage: powershell -File tools/guide_voice.ps1
param([string]$Out = "$PSScriptRoot\..\build\voice")
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Media.SpeechSynthesis.SpeechSynthesizer, Windows.Media.SpeechSynthesis, ContentType = WindowsRuntime]
[void][Windows.Storage.Streams.DataReader, Windows.Storage.Streams, ContentType = WindowsRuntime]
$task = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Wait-For($what, $type) { $t = $task.MakeGenericMethod($type).Invoke($null, @($what)); $t.Wait() | Out-Null; $t.Result }
$voice = New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer
$voice.Voice = [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices | Where-Object { $_.Language -eq 'pt-BR' -and $_.Gender -eq 'Male' } | Select-Object -First 1
$texts = [System.IO.File]::ReadAllLines("$PSScriptRoot\guide_voice.txt", [System.Text.Encoding]::UTF8)
foreach ($line in $texts) {
	$name, $rate, $pitch, $text = $line.Split('|')
	$ssml = "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='pt-BR'><prosody rate='$rate' pitch='$pitch'>$text</prosody></speak>"
	$stream = Wait-For ($voice.SynthesizeSsmlToStreamAsync($ssml)) ([Windows.Media.SpeechSynthesis.SpeechSynthesisStream])
	$reader = New-Object Windows.Storage.Streams.DataReader($stream.GetInputStreamAt(0))
	[void](Wait-For ($reader.LoadAsync([uint32]$stream.Size)) ([uint32]))
	$bytes = New-Object byte[] $stream.Size
	$reader.ReadBytes($bytes)
	[System.IO.File]::WriteAllBytes("$Out\$name.raw.wav", $bytes)
	"$name $($voice.Voice.DisplayName) $($bytes.Length)"
}
