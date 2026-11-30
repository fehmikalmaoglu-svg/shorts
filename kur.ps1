# Short Motoru kurulumu - KURULUM-AJAN.md adimlarina gore. Her indirmeden once sorar. Hicbir sey silmez.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location -LiteralPath $PSScriptRoot
$gunluk = Join-Path $PSScriptRoot 'kurulum-gunluk.txt'
Start-Transcript -Path $gunluk -Append | Out-Null

function Yenile-Path {
  $m = [Environment]::GetEnvironmentVariable('Path','Machine')
  $u = [Environment]::GetEnvironmentVariable('Path','User')
  $env:Path = "$m;$u"
}
function KomutVar($komut) { [bool](Get-Command $komut -ErrorAction SilentlyContinue) }
function Sor($soru) {
  while ($true) {
    $c = Read-Host "$soru [E/H]"
    if ($c -match '^[eEyY]') { return $true }
    if ($c -match '^[hHnN]') { return $false }
  }
}
function Baslik($t) { Write-Host ""; Write-Host "==== $t ====" -ForegroundColor Cyan }
$WG = '--accept-source-agreements','--accept-package-agreements','-e'

Write-Host "Short Motoru kurulumu basliyor. Her indirmeden once soracagim." -ForegroundColor Green
Write-Host "Bazi kurulumlarda Windows 'degisiklige izin ver' penceresi acar: 'Evet'e sen bas."
Write-Host "Zorunlularin toplami diskte ~3,4 GB."

# 0. winget
if (-not (KomutVar winget)) {
  Write-Host "winget yok. Microsoft Store'dan 'Uygulama Yukleyici' (App Installer) kurup bu dosyayi yeniden calistir." -ForegroundColor Red
}

# 1. Python
Baslik "1. Python"
$pyOk = $false
if (KomutVar py) { $v = (& py -3 --version 2>&1) | Out-String; Write-Host $v.Trim(); if ($v -match 'Python 3\.(1[1-9]|[2-9]\d)') { $pyOk = $true } }
if (-not $pyOk) {
  if (Sor "Python 3.14 kurulsun mu? (kurulu hali ~140 MB)") {
    winget install --id Python.Python.3.14 @WG
    Yenile-Path
  }
}

# 2. Python paketleri
Baslik "2. Python paketleri"
if (KomutVar py) {
  $eksik = (& py -3 -c "import numpy,PIL,scipy,cv2,faster_whisper,ctranslate2" 2>&1) | Out-String
  if ($LASTEXITCODE -eq 0) { Write-Host "Paketler zaten kurulu." }
  elseif (Sor "Python paketleri (numpy, Pillow, scipy, opencv, faster-whisper) kurulsun mu? (kurulu hali ~550 MB)") {
    & py -3 -m pip install -r requirements.txt
  }
} else { Write-Host "Python bulunamadi; pencereyi kapatip bu dosyayi yeniden calistir." -ForegroundColor Yellow }

# 3. ffmpeg
Baslik "3. ffmpeg"
if (KomutVar ffmpeg) { (& ffmpeg -hide_banner -version 2>&1 | Select-Object -First 1) }
elseif (Sor "ffmpeg (gyan.dev full) kurulsun mu? (kurulu hali ~660 MB)") { winget install --id Gyan.FFmpeg @WG; Yenile-Path }

# 4. Node.js
Baslik "4. Node.js"
$nodeOk = $false
if (KomutVar node) { $nv = (& node --version); Write-Host $nv; if ($nv -match '^v(2[2-9]|[3-9]\d)') { $nodeOk = $true } else { Write-Host "Node 22+ gerekli; mevcut Node'u ben yukseltmiyorum." -ForegroundColor Yellow } }
elseif (Sor "Node.js LTS kurulsun mu? (kurulu hali ~100 MB)") { winget install --id OpenJS.NodeJS.LTS @WG; Yenile-Path; $nodeOk = KomutVar node }

# 5. HyperFrames
Baslik "5. HyperFrames 0.8.140"
if (KomutVar hyperframes) { Write-Host ("hyperframes " + (& hyperframes --version 2>&1)) }
elseif (KomutVar npm) {
  if (Sor "HyperFrames 0.8.140 kurulsun mu? (kurulu hali ~110 MB)") {
    & npm i -g hyperframes@0.8.140
    Yenile-Path
    if ((KomutVar hyperframes) -and (Sor "HyperFrames anonim kullanim verisi gonderir. Kapatayim mi?")) { & hyperframes telemetry disable }
  }
} else { Write-Host "npm yok; Node kurulduysa pencereyi kapatip bu dosyayi yeniden calistir." -ForegroundColor Yellow }

# 6. Chrome
Baslik "6. HyperFrames'in Chrome'u"
$chromeYol = Join-Path $env:USERPROFILE '.cache\hyperframes\chrome\chrome-headless-shell\win64-152.0.7977.30'
if (Test-Path $chromeYol) { Write-Host "Chrome zaten var." }
elseif (KomutVar hyperframes) { if (Sor "HyperFrames'in Chrome Headless Shell'i indirilsin mi? (kurulu hali ~270 MB)") { & hyperframes browser ensure } }
else { Write-Host "HyperFrames yok, bu adim atlandi." -ForegroundColor Yellow }

# 7. Whisper modeli
Baslik "7. Whisper modeli large-v3-turbo"
if (KomutVar py) {
  $j = (& py -3 kur_kontrol.py --json 2>$null) | Out-String
  if ($j -match '"id":\s*"whisper_model"[^}]*"durum":\s*"var"') { Write-Host "Model zaten var." }
  elseif (Sor "Whisper modeli (~1,6 GB) indirilsin mi? Yavas hatta 15-20 dk surebilir") {
    & py -3 -c "from faster_whisper import download_model; download_model('large-v3-turbo')"
  }
}

# 9. Ekran karti
Baslik "9. Ekran karti"
if (KomutVar py) {
  try {
    $k = (& py -3 kur_kontrol.py --json 2>$null | Out-String) | ConvertFrom-Json
    $ek = $k.ekran_karti
    Write-Host ("Kart: " + $ek.ad + " | oneri: " + $ek.oneri + " | " + $ek.neden)
    if ($ek.oneri -eq 'kur' -or $ek.oneri -eq 'sor') {
      if (Sor "NVIDIA kart icin CUDA kutuphaneleri (~1,5 GB) kurulsun mu? Uzun kayitlarda yaziya dokme ~5 kat hizlanir; yalniz Short icin gerekmez") {
        & py -3 -m pip install nvidia-cublas-cu12 "nvidia-cudnn-cu12==9.*"
        & py -3 kod/ses_yazi.py --cihaz
      }
    }
  } catch { Write-Host "Ekran karti bilgisi okunamadi." }
}

# 10. Son kontrol
Baslik "10. Son kontrol"
if (KomutVar py) { & py -3 kur_kontrol.py }

# 11. Deneme
Baslik "11. Kendi kendine deneme"
if (KomutVar py) { if (Sor "Kurulum denemesi calissin mi? (~1 dk, ~22 MB yazar)") { & py -3 kurulum_testi.py } }

Write-Host ""
Write-Host "Bitti. Gunluk: $gunluk" -ForegroundColor Green
Write-Host "'taninmiyor' hatasi gorduysen pencereyi kapatip KUR.cmd'ye yeniden cift tikla; kurulu adimlar atlanir."
Stop-Transcript | Out-Null
Read-Host "Kapatmak icin Enter"
