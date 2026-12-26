# tts.ps1 <json: [{out,text,rate,pitch}]>  голос Windows Pavel -> wav
param([string]$Json)
$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Media.SpeechSynthesis.SpeechSynthesizer,Windows.Media.SpeechSynthesis,ContentType=WindowsRuntime]
$as=[System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
$syn=New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer
$syn.Voice=[Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices | Where-Object { $_.DisplayName -like '*Pavel*' } | Select-Object -First 1
$list=[IO.File]::ReadAllText($Json) | ConvertFrom-Json
foreach($l in $list){
  $syn.Options.SpeakingRate=$l.rate; $syn.Options.AudioPitch=$l.pitch
  $task=$as.MakeGenericMethod([Windows.Media.SpeechSynthesis.SpeechSynthesisStream]).Invoke($null,@($syn.SynthesizeTextToStreamAsync($l.text)))
  $task.Wait()
  $in=[System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($task.Result)
  $out=[IO.File]::Create($l.out); $in.CopyTo($out); $out.Close()
}
