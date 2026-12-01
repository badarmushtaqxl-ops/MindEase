# Makes a few SYNTHETIC English test clips with the Windows text-to-speech
# voices, for a first Whisper check. They are clean computer voices — NOT real
# students, not Urdu, not a phone microphone — so their WER is a best case.
# The real check is the §9.2 spike: 20 clips recorded on a phone (10 Urdu,
# 10 English), put in ml\data\whisper_clips\ as <name>.m4a/.wav + <name>.txt.
#   powershell -ExecutionPolicy Bypass -File ml\make_tts_clips.ps1

$ErrorActionPreference = "Stop"
$dir = Join-Path $PSScriptRoot "data\whisper_clips"
New-Item -ItemType Directory -Force $dir | Out-Null
Add-Type -AssemblyName System.Speech

# Made-up diary sentences (no real student text).
$sentences = @(
    "I have two exams this week and I could not sleep last night.",
    "Today was a good day, I finished my assignment on time.",
    "My parents keep asking about my grades and it makes me nervous.",
    "I went for a walk with my friends after class and felt better.",
    "The presentation is tomorrow and I have not practised it yet.",
    "I spent too much time on my phone and now I am behind on my studies."
)
$voices = @("Microsoft David Desktop", "Microsoft Zira Desktop")

$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
$format = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(16000, [System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen, [System.Speech.AudioFormat.AudioChannel]::Mono)
for ($i = 0; $i -lt $sentences.Count; $i++) {
    $name = "en_tts_{0:D2}" -f ($i + 1)
    $synth.SelectVoice($voices[$i % $voices.Count])
    $synth.SetOutputToWaveFile((Join-Path $dir "$name.wav"), $format)
    $synth.Speak($sentences[$i])
    $synth.SetOutputToNull()
    [IO.File]::WriteAllText((Join-Path $dir "$name.txt"), $sentences[$i], (New-Object Text.UTF8Encoding $false))
    Write-Host "made $name.wav"
}
$synth.Dispose()
