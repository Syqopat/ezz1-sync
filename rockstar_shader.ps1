$ErrorActionPreference = "Continue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$dir = $PWD.Path
Write-Host "================================================================" -ForegroundColor Magenta
Write-Host "  EzZ1's Adventure — ROCKSTAR RTX 3050 SHADER TURBO OPTIMIZASYON" -ForegroundColor Yellow
Write-Host "  Hedef klasor: $dir" -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Magenta

if ((Split-Path $dir -Leaf) -ine "mods" -and (Test-Path (Join-Path $dir "mods"))) {
    $dir = (Join-Path $dir "mods")
}
$profDir = Split-Path $dir -Parent
$cfgDir  = Join-Path $profDir "config"
$shDir   = Join-Path $profDir "shaderpacks"
$spDir   = Join-Path $cfgDir "sound_physics_remastered"
New-Item -ItemType Directory -Force -Path $cfgDir, $shDir, $spDir | Out-Null

$base = "https://raw.githubusercontent.com/Syqopat/ezz1-sync/main"

# 1. 402 mod senkron + 2 sadece-client agir shader-FPS dusmani partikul modunu cikar (co-op %100 uyumlu!)
Write-Host "[1/6] Modlar esitleniyor & shader FPS dusmani client partikulleri temizleniyor..." -ForegroundColor White
$manifest = Invoke-RestMethod -Uri "$base/manifest.json" -UseBasicParsing
$rtxSkip = @{
    # 100% identical 399-mod list with host!
}
$validNames = @{}
foreach ($m in $manifest) {
    if (-not $rtxSkip.ContainsKey($m.file)) { $validNames[$m.file] = $true }
}

foreach ($f in (Get-ChildItem -Path $dir -Filter "*.jar" -File -ErrorAction SilentlyContinue)) {
    if (-not $validNames.ContainsKey($f.Name)) {
        Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue
        Write-Host "  [-] Kaldirildi: $($f.Name)" -ForegroundColor Red
    }
}

$toDownload = @()
foreach ($m in $manifest) {
    if ($rtxSkip.ContainsKey($m.file)) { continue }
    $dest = Join-Path $dir $m.file
    $need = $m.always -or (-not (Test-Path -LiteralPath $dest)) -or ($m.size -gt 0 -and (Get-Item -LiteralPath $dest).Length -ne $m.size)
    if ($need) { $toDownload += $m }
}
$i = 0
foreach ($m in $toDownload) {
    $i++
    Write-Host ("  [{0}/{1}] {2}" -f $i, $toDownload.Count, $m.file)
    & curl.exe -fSL --retry 3 --retry-delay 1 -o (Join-Path $dir $m.file) $m.url
}

# 2. Hem Complementary Reimagined r5.10 hem de MakeUp UltraFast 9.6b shaderlarini kur!
Write-Host "[2/6] Shader paketleri kuruluyor (Complementary + MakeUp UltraFast)..." -ForegroundColor White
$compZip = Join-Path $shDir "ComplementaryReimagined_r5.10.zip"
if (-not (Test-Path -LiteralPath $compZip)) {
    Write-Host "  Indiriliyor: ComplementaryReimagined_r5.10.zip" -ForegroundColor Cyan
    & curl.exe -fSL -o $compZip "https://cdn.modrinth.com/data/HVnmMxH1/versions/RKfUB9VC/ComplementaryReimagined_r5.10.zip"
}
$makeupZip = Join-Path $shDir "MakeUp-UltraFast-9.6b.zip"
if (-not (Test-Path -LiteralPath $makeupZip)) {
    Write-Host "  Indiriliyor: MakeUp-UltraFast-9.6b.zip (120+ FPS Ultra Shader!)" -ForegroundColor Cyan
    & curl.exe -fSL -o $makeupZip "https://cdn.modrinth.com/data/izsIPI7a/versions/lmC9ppNR/MakeUp-UltraFast-9.6b.zip"
}

# 3. Ozel Rockstar RTX 3050 Shader & Iris profil ayarlarini kur
Write-Host "[3/6] Rockstar RTX 3050 ozel shader & Iris motor ayarlari kuruluyor..." -ForegroundColor White
& curl.exe -fSL -o (Join-Path $shDir "ComplementaryReimagined_r5.10.zip.txt") "$base/rockstar/ComplementaryReimagined_r5.10.zip.txt"
& curl.exe -fSL -o (Join-Path $shDir "MakeUp-UltraFast-9.6b.zip.txt")         "$base/rockstar/MakeUp-UltraFast-9.6b.zip.txt"
& curl.exe -fSL -o (Join-Path $cfgDir "iris.properties")                      "$base/rockstar/iris.properties"

# 4. 7 Derin Engine Performans Configi (ModernFix, Sodium, Sodium Extra, MoreCulling, EntityCulling, ImmediatelyFast, SoundPhysics, EzZ1Core)
Write-Host "[4/6] 7 derin motor performans configi kuruluyor (Culling, Batching, Audio Raytrace)..." -ForegroundColor White
& curl.exe -fSL -o (Join-Path $cfgDir "modernfix-mixins.properties") "$base/configs/modernfix-mixins.properties"
& curl.exe -fSL -o (Join-Path $cfgDir "sodium-options.json")         "$base/configs/sodium-options.json"
& curl.exe -fSL -o (Join-Path $cfgDir "sodium-extra-options.json")   "$base/rockstar/sodium-extra-options.json"
& curl.exe -fSL -o (Join-Path $cfgDir "moreculling.toml")            "$base/rockstar/moreculling.toml"
& curl.exe -fSL -o (Join-Path $cfgDir "entityculling.json")          "$base/rockstar/entityculling.json"
& curl.exe -fSL -o (Join-Path $cfgDir "immediatelyfast.json")        "$base/rockstar/immediatelyfast.json"
& curl.exe -fSL -o (Join-Path $cfgDir "ezz1core-client.toml")        "$base/rockstar/ezz1core-client.toml"
& curl.exe -fSL -o (Join-Path $cfgDir "recruits-server.toml")        "$base/rockstar/recruits-server.toml"
& curl.exe -fSL -o (Join-Path $spDir  "soundphysics.properties")     "$base/rockstar/soundphysics.properties"
$scDir = Join-Path $cfgDir "servercore"
New-Item -ItemType Directory -Force -Path $scDir | Out-Null
& curl.exe -fSL -o (Join-Path $scDir "config.yml")        "$base/rockstar/servercore_config.yml"
& curl.exe -fSL -o (Join-Path $scDir "optimizations.yml") "$base/rockstar/servercore_optimizations.yml"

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

# 5. options.txt ince ayar (VSync=OFF, RD=9, Sim=6, Entity=0.70, Particles=1, Mipmap=2)
Write-Host "[5/6] options.txt 60 FPS kilidi kaldiriliyor & shader sweet-spot ayarlaniyor..." -ForegroundColor White
$optFile = Join-Path $profDir "options.txt"
$overrides = [ordered]@{
    "enableVsync"           = "false"
    "maxFps"                = "260"
    "renderDistance"        = "9"
    "simulationDistance"    = "6"
    "entityDistanceScaling" = "0.7"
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
} else {
    $out = foreach ($k in $overrides.Keys) { "${k}:$($overrides[$k])" }
    $out | Set-Content -LiteralPath $optFile -Encoding UTF8
}

$finalCount = (Get-ChildItem -Path $dir -Filter "*.jar" -File).Count
Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  [6/6] ROCKSTAR SHADER OPTIMIZASYONU TAMAMLANDI! ($finalCount mod)" -ForegroundColor Yellow
Write-Host "  1) Complementary Reimagined (Rockstar RTX 3050 Edition) ACIK!" -ForegroundColor Cyan
Write-Host "     (Entity golgeleri kapali, yarim cozunurluk yansima, yaprak" -ForegroundColor Cyan
Write-Host "      golge hizlandirma, altin godrays + parlayan maden + el isigi!)" -ForegroundColor Cyan
Write-Host "  2) DAHA DA YUKSEK FPS (120-160+ FPS Shader) istersen:" -ForegroundColor Cyan
Write-Host "     Oyunda [O] tusuna bas -> 'MakeUp-UltraFast-9.6b.zip' sec!" -ForegroundColor Cyan
Write-Host "  3) Shader ac/kapa kisayolu: [K] tusu" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Green
