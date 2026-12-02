$ErrorActionPreference = "Continue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$dir = $PWD.Path
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  EzZ1's Adventure - BU KLASORU 406 MODA ESITLE" -ForegroundColor Yellow
Write-Host "  Hedef klasor: $dir" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan

# Guvenlik: eger icinde mods alt klasoru varsa ve kendisi mods degilse uyar
if ((Split-Path $dir -Leaf) -ine "mods" -and (Test-Path (Join-Path $dir "mods"))) {
    $dir = (Join-Path $dir "mods")
    Write-Host "  [BILGI] 'mods' alt klasorune gecildi: $dir" -ForegroundColor Yellow
}

Write-Host "[1/4] 406 modluk kesin liste GitHub'dan indiriliyor..." -ForegroundColor White
$manifest = Invoke-RestMethod -Uri "https://raw.githubusercontent.com/Syqopat/ezz1-sync/main/manifest.json" -UseBasicParsing
$validNames = @{}
foreach ($m in $manifest) { $validNames[$m.file] = $true }
Write-Host "      Liste hazir: $($manifest.Count) mod." -ForegroundColor Green

Write-Host "[2/4] Listede olmayan eski/bozuk/cakisan .jar dosyalari siliniyor..." -ForegroundColor White
$delCount = 0
foreach ($f in (Get-ChildItem -Path $dir -Filter "*.jar" -File -ErrorAction SilentlyContinue)) {
    if (-not $validNames.ContainsKey($f.Name)) {
        Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue
        Write-Host "  [-] Silindi: $($f.Name)" -ForegroundColor Red
        $delCount++
    }
}
Write-Host "      Silinen eski/uyumsuz mod: $delCount" -ForegroundColor Gray

# Eski kubejs ve fallingtree.json duzeltmesi
$profDir = Split-Path $dir -Parent
$kubeDir = Join-Path $profDir "kubejs"
if (Test-Path $kubeDir) {
    Remove-Item -LiteralPath $kubeDir -Recurse -Force -ErrorAction SilentlyContinue
}
$ftCfg = Join-Path $profDir "config\fallingtree.json"
if (Test-Path $ftCfg) {
    $txt = Get-Content -LiteralPath $ftCfg -Raw
    if ($txt -match "SHIFT_DOWN") {
        $txt -replace "SHIFT_DOWN","SNEAK_DISABLE" | Set-Content -LiteralPath $ftCfg -Encoding UTF8
        Write-Host "      [*] fallingtree.json duzeltildi!" -ForegroundColor Green
    }
}

Write-Host "[3/4] Eksik veya guncellenmesi gereken modlar kontrol ediliyor..." -ForegroundColor White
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

$finalCount = (Get-ChildItem -Path $dir -Filter "*.jar" -File).Count
Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "  [4/4] BITTI! Hedef: $dir" -ForegroundColor Green
Write-Host "  Klasordeki TOPLAM .jar sayisi: $finalCount / $($manifest.Count)" -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Green
