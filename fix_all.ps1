$ErrorActionPreference = "Continue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$dir = $PWD.Path
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  EzZ1's Adventure - 402 MOD + RTX 3050 FPS TURBO AYARI" -ForegroundColor Yellow
Write-Host "  Hedef klasor: $dir" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan

if ((Split-Path $dir -Leaf) -ine "mods" -and (Test-Path (Join-Path $dir "mods"))) {
    $dir = (Join-Path $dir "mods")
    Write-Host "  [BILGI] 'mods' alt klasorune gecildi: $dir" -ForegroundColor Yellow
}
$profDir = Split-Path $dir -Parent

Write-Host "[1/5] 402 modluk kesin liste GitHub'dan indiriliyor..." -ForegroundColor White
$base = "https://raw.githubusercontent.com/Syqopat/ezz1-sync/main"
$manifest = Invoke-RestMethod -Uri "$base/manifest.json" -UseBasicParsing
$validNames = @{}
foreach ($m in $manifest) { $validNames[$m.file] = $true }
Write-Host "      Liste hazir: $($manifest.Count) mod." -ForegroundColor Green

Write-Host "[2/5] Ayar cokerten / FPS yiyen / eski modlar siliniyor..." -ForegroundColor White
$delCount = 0
foreach ($f in (Get-ChildItem -Path $dir -Filter "*.jar" -File -ErrorAction SilentlyContinue)) {
    if (-not $validNames.ContainsKey($f.Name)) {
        Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue
        Write-Host "  [-] Silindi: $($f.Name)" -ForegroundColor Red
        $delCount++
    }
}
Write-Host "      Silinen eski/cakisan mod: $delCount" -ForegroundColor Gray

Write-Host "[3/5] Eksik veya guncel modlar indiriliyor..." -ForegroundColor White
$toDownload = @()
foreach ($m in $manifest) {
    $dest = Join-Path $dir $m.file
    $need = $false
    if ($m.always) {
        $need = $true
    } elseif (-not (Test-Path -LiteralPath $dest)) {
        $need = $true
    } elseif ($m.size -gt 0 -and (Get-Item -LiteralPath $dest).Length -ne $m.size) {
        $need = $true
    }
    if ($need) { $toDownload += $m }
}
Write-Host "      Indirilecek mod sayisi: $($toDownload.Count)" -ForegroundColor Cyan
$i = 0
foreach ($m in $toDownload) {
    $i++
    $dest = Join-Path $dir $m.file
    Write-Host ("  [{0}/{1}] {2}" -f $i, $toDownload.Count, $m.file)
    & curl.exe -fSL --retry 3 --retry-delay 1 -o $dest $m.url
    if ($LASTEXITCODE -ne 0) {
        Invoke-WebRequest -Uri $m.url -OutFile $dest -UseBasicParsing
    }
}

Write-Host "[4/5] RTX 3050 / 16GB RAM Yuksek FPS Configleri uygulaniyor..." -ForegroundColor White
$cfgDir = Join-Path $profDir "config"
$shDir  = Join-Path $profDir "shaderpacks"
New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
New-Item -ItemType Directory -Force -Path $shDir  | Out-Null

# Eski bozuk/kalinti configleri temizle
foreach ($stale in @("reeses-sodium-options.json", "ryoamiclights.toml", "obsidianui.json")) {
    $sp = Join-Path $cfgDir $stale
    if (Test-Path $sp) { Remove-Item -LiteralPath $sp -Force -ErrorAction SilentlyContinue }
}
if (Test-Path (Join-Path $profDir "kubejs")) {
    Remove-Item -LiteralPath (Join-Path $profDir "kubejs") -Recurse -Force -ErrorAction SilentlyContinue
}
$ftCfg = Join-Path $cfgDir "fallingtree.json"
if (Test-Path $ftCfg) {
    (Get-Content -LiteralPath $ftCfg -Raw) -replace "SHIFT_DOWN","SNEAK_DISABLE" | Set-Content -LiteralPath $ftCfg -Encoding UTF8
}

# Turbo FPS configlerini indir
& curl.exe -fSL -o (Join-Path $cfgDir "modernfix-mixins.properties") "$base/configs/modernfix-mixins.properties"
& curl.exe -fSL -o (Join-Path $cfgDir "sodium-options.json")         "$base/configs/sodium-options.json"
& curl.exe -fSL -o (Join-Path $cfgDir "iris.properties")             "$base/configs/iris.properties"
& curl.exe -fSL -o (Join-Path $cfgDir "ezz1core-client.toml")        "$base/configs/ezz1core-client.toml"
& curl.exe -fSL -o (Join-Path $shDir  "ComplementaryReimagined_r5.10.zip.txt") "$base/configs/ComplementaryReimagined_r5.10.zip.txt"

# options.txt FPS ayarlari (VSync kapat, 60 FPS kilidini kaldir, render/sim/particle optimize et!)
$optFile = Join-Path $profDir "options.txt"
$overrides = [ordered]@{
    "enableVsync"           = "false"
    "maxFps"                = "260"
    "renderDistance"        = "10"
    "simulationDistance"    = "6"
    "entityDistanceScaling" = "0.75"
    "particles"             = "1"
    "mipmapLevels"          = "2"
    "biomeBlendRadius"      = "2"
}
if (Test-Path $optFile) {
    $lines = Get-Content -LiteralPath $optFile
    $out = New-Object System.Collections.Generic.List[string]
    $seen = @{}
    foreach ($ln in $lines) {
        $matched = $false
        foreach ($k in $overrides.Keys) {
            if ($ln -like "${k}:*") {
                $out.Add("${k}:$($overrides[$k])")
                $seen[$k] = $true
                $matched = $true
                break
            }
        }
        if (-not $matched) { $out.Add($ln) }
    }
    foreach ($k in $overrides.Keys) {
        if (-not $seen.ContainsKey($k)) { $out.Add("${k}:$($overrides[$k])") }
    }
    $out | Set-Content -LiteralPath $optFile -Encoding UTF8
    Write-Host "      [*] options.txt FPS ayarlari guncellendi (VSync=OFF, RD=10, Sim=6)!" -ForegroundColor Green
} else {
    $out = foreach ($k in $overrides.Keys) { "${k}:$($overrides[$k])" }
    $out | Set-Content -LiteralPath $optFile -Encoding UTF8
    Write-Host "      [*] Yeni yuksek-FPS options.txt olusturuldu!" -ForegroundColor Green
}

$finalCount = (Get-ChildItem -Path $dir -Filter "*.jar" -File).Count
Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "  [5/5] TAMAMLANDI! Toplam mod: $finalCount / $($manifest.Count)" -ForegroundColor Yellow
Write-Host "  * Ayarlar cokme riski giderildi (RSO/RyoamicLights/NoTelemetry silindi)" -ForegroundColor Cyan
Write-Host "  * VSync KAPATILDI + ModernFix/Sodium/Particle RTX 3050 FPS ayari yapildi!" -ForegroundColor Cyan
Write-Host "  * Shader varsayilan KAPALI (130+ FPS) — Istersen oyunda [K] tusuyla ac!" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Green
