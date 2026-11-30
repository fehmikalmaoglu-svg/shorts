# Short Motoru kurulumu - 2. tur: Python 3.14 + eksikler. Her indirmeden once sorar. Hicbir sey silmez.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$OutputEncoding = [Text.Encoding]::UTF8
$env:PYTHONIOENCODING = 'utf-8'
Set-Location -LiteralPath $PSScriptRoot
$gunluk = Join-Path $PSScriptRoot 'kurulum-gunluk2.txt'
"Basladi: $(Get-Date)" | Out-File -FilePath $gunluk -Encoding utf8

function Yaz($t) { Write-Host $t; "$t" | Out-File -FilePath $gunluk -Append -Encoding utf8 }
function Baslik($t) { Yaz ""; Yaz "==== $t ====" }
# Programi calistirir, ciktisini hem ekrana hem gunluge yazar
function Calistir {
  param([string]$Exe, [string[]]$Arg)
  Yaz "> $Exe $($Arg -join ' ')"
  & $Exe @Arg 2>&1 | ForEach-Object { Yaz "$_" }
  Yaz "(cikis kodu: $LASTEXITCODE)"
}
function Yenile-Path {
  $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
}
function KomutVar($k) { [bool](Get-Command $k -ErrorAction SilentlyContinue) }
function Sor($soru) {
  while ($true) {
    $c = Read-Host "$soru [E/H]"
    if ($c -match '^[eEyY]') { Yaz "$soru -> EVET"; return $true }
    if ($c -match '^[hHnN]') { Yaz "$soru -> HAYIR"; return $false }
  }
}
$WG = '--accept-source-agreements','--accept-package-agreements','-e'

Yaz "Short Motoru kurulumu (2. tur). Python 3.15'e dokunulmaz; yanina 3.14 kurulur."

# 1. Python 3.14
Baslik "1. Python 3.14"
$pm = KomutVar pymanager
Yaz "Python yukleyici yoneticisi (pymanager): $pm"
Calistir py @('list')
$v314 = (& py -V:3.14 --version 2>&1 | Out-String)
if ($v314 -match 'Python 3\.14') { Yaz "Python 3.14 zaten var: $($v314.Trim())" }
elseif (Sor "Python 3.14 kurulsun mu? (kurulu hali ~140 MB; 3.15 oldugu gibi kalir)") {
  if ($pm) { Calistir py @('install','3.14') }
  else { Calistir winget (@('install','--id','Python.Python.3.14') + $WG) }
  Yenile-Path
}

# 2. 'py -3' 3.14'u acsin
Baslik "2. py -3 hangi Python'u aciyor"
$hedef = (& py -3 --version 2>&1 | Out-String).Trim()
Yaz "Su an py -3 = $hedef"
if ($hedef -notmatch 'Python 3\.14') {
  if ($pm) {
    $cfgDir = Join-Path $env:APPDATA 'Python'
    $cfg = Join-Path $cfgDir 'pymanager.json'
    if (Sor "Motor 'py -3' kullanir. $cfg dosyasina varsayilan surum olarak 3.14 yazilsin mi?") {
      New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
      $o = @{}
      if (Test-Path $cfg) {
        Copy-Item $cfg "$cfg.yedek" -Force
        try { (Get-Content $cfg -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $o[$_.Name] = $_.Value } } catch {}
      }
      $o['default_tag'] = '3.14'
      ($o | ConvertTo-Json -Depth 10) | Set-Content -Path $cfg -Encoding ASCII
      Yaz "Yazildi: $cfg"
    }
  } else {
    $ini = Join-Path $env:LOCALAPPDATA 'py.ini'
    if (Sor "Motor 'py -3' kullanir. $ini dosyasina varsayilan surum olarak 3.14 yazilsin mi?") {
      if (Test-Path $ini) { Copy-Item $ini "$ini.yedek" -Force }
      "[defaults]`r`npython=3.14`r`npython3=3.14" | Set-Content -Path $ini -Encoding ASCII
      Yaz "Yazildi: $ini"
    }
  }
  $hedef = (& py -3 --version 2>&1 | Out-String).Trim()
  Yaz "Simdi py -3 = $hedef"
}
if ($hedef -notmatch 'Python 3\.14' -and $pm -and $hedef -match 'Python 3\.15') {
  if (Sor "py -3 hala 3.15'i aciyor. Python 3.15 kaldirilsin mi? (3.14 ve diger Python'lar kalir)") {
    Calistir py @('uninstall','--yes','3.15')
    $hedef = (& py -3 --version 2>&1 | Out-String).Trim()
    Yaz "Simdi py -3 = $hedef"
  }
}
if ($hedef -notmatch 'Python 3\.14') {
  Yaz "UYARI: py -3 hala 3.14'u acmiyor. Bu pencerenin ciktisini Claude'a goster; devam etmiyorum."
  Read-Host "Kapatmak icin Enter"; exit 1
}

# 3. Python paketleri
Baslik "3. Python paketleri (3.14'e)"
& py -3 -c "import numpy,PIL,scipy,cv2,faster_whisper,ctranslate2" 2>$null
if ($LASTEXITCODE -eq 0) { Yaz "Paketler zaten kurulu." }
elseif (Sor "Python paketleri (numpy, Pillow, scipy, opencv, faster-whisper) kurulsun mu? (kurulu hali ~550 MB)") {
  Calistir py @('-3','-m','pip','install','-r','requirements.txt')
}

# 4. ffmpeg / node kontrol
Baslik "4. ffmpeg ve Node"
Yenile-Path
if (KomutVar ffmpeg) { Yaz ((& ffmpeg -hide_banner -version 2>&1 | Select-Object -First 1) | Out-String).Trim() } else { Yaz "ffmpeg bulunamadi!" }
if (KomutVar node) { Yaz ("node " + (& node --version)) } else { Yaz "node bulunamadi!" }

# 5. HyperFrames
Baslik "5. HyperFrames 0.8.140"
if (KomutVar hyperframes) { Yaz ("hyperframes " + ((& hyperframes --version 2>&1) | Out-String).Trim()) }
elseif ((KomutVar npm) -and (Sor "HyperFrames 0.8.140 kurulsun mu? (kurulu hali ~110 MB)")) {
  Calistir npm @('i','-g','hyperframes@0.8.140')
  Yenile-Path
}
if (KomutVar hyperframes) {
  $tel = ((& hyperframes telemetry status 2>&1) | Out-String).Trim(); Yaz "Telemetri: $tel"
  if ($tel -notmatch 'disabled|kapal' -and (Sor "HyperFrames anonim kullanim verisi gonderir. Kapatayim mi?")) { Calistir hyperframes @('telemetry','disable') }
} else { Yaz "hyperframes bulunamadi!" }

# 6. Chrome
Baslik "6. HyperFrames'in Chrome'u"
$chromeYol = Join-Path $env:USERPROFILE '.cache\hyperframes\chrome\chrome-headless-shell\win64-152.0.7977.30'
if (Test-Path $chromeYol) { Yaz "Chrome zaten var." }
elseif ((KomutVar hyperframes) -and (Sor "HyperFrames'in Chrome Headless Shell'i indirilsin mi? (kurulu hali ~270 MB)")) { Calistir hyperframes @('browser','ensure') }

# 7. Whisper modeli
Baslik "7. Whisper modeli large-v3-turbo"
$j = (& py -3 kur_kontrol.py --json 2>$null | Out-String)
if ($j -match '"id":\s*"whisper_model"[^}]*"durum":\s*"var"') { Yaz "Model zaten var." }
elseif (Sor "Whisper modeli (~1,6 GB) indirilsin mi? Yavas hatta 15-20 dk surebilir") {
  Calistir py @('-3','-c',"from faster_whisper import download_model; download_model('large-v3-turbo')")
}

# 8. Son kontrol
Baslik "8. Son kontrol"
& py -3 kur_kontrol.py --json 2>&1 | Out-File -FilePath (Join-Path $PSScriptRoot 'kur-durum.json') -Encoding utf8
Calistir py @('-3','kur_kontrol.py')

# 9. Deneme
Baslik "9. Kendi kendine deneme"
if (Sor "Kurulum denemesi calissin mi? (~1 dk)") { Calistir py @('-3','kurulum_testi.py') }

Yaz ""
Yaz "Bitti: $(Get-Date). Gunluk: $gunluk"
Read-Host "Kapatmak icin Enter"
