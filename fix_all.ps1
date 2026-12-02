$ErrorActionPreference = "Continue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  EzZ1's Adventure - TAM OTOMATIK 406 MOD ESITLEYICI" -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Cyan

# 1. Manifesti cek (406 modun tam listesi)
Write-Host "[1/4] 406 modluk kesin liste GitHub'dan indiriliyor..." -ForegroundColor White
$manifestUrl = "https://raw.githubusercontent.com/Syqopat/ezz1-sync/main/manifest.json"
$manifest = Invoke-RestMethod -Uri $manifestUrl -UseBasicParsing
$validNames = @{}
foreach ($m in $manifest) { $validNames[$m.file] = $true }
Write-Host "      Liste hazir: $($manifest.Count) mod." -ForegroundColor Green

# 2. Bilgisayardaki TUM EzZ1 mods klasorlerini otomatik bul!
Write-Host "[2/4] Oyun mods klasorleri otomatik araniyor..." -ForegroundColor White
$foundDirs = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase)

# Once mevcut klasor ve alt klasoru kontrol et
foreach ($cand in @($PWD.Path, (Join-Path $PWD.Path "mods"))) {
    if (Test-Path $cand) {
        if ((Test-Path (Join-Path $cand "ezz1core-1.0.0.jar")) -or
            (Test-Path (Join-Path $cand "Structory_Towers_26.2_v1.0.17.jar")) -or
            (Test-Path (Join-Path $cand "sodiumoptionsapi-neoforge-1.0.10-1.21.1.jar")) -or
            (Test-Path (Join-Path $cand "FarmersDelight-1.21.1-1.3.4.jar"))) {
            [void]$foundDirs.Add((Resolve-Path $cand).Path)
        }
    }
}

# Tum populer launcher yollarini tara (Modrinth, Prism, MultiMC, CurseForge, ATLauncher, TLauncher, .minecraft, Masaustu)
$searchRoots = @(
    (Join-Path $env:APPDATA "ModrinthApp\profiles"),
    (Join-Path $env:APPDATA "com.modrinth.theseus\profiles"),
    (Join-Path $env:APPDATA "PrismLauncher\instances"),
    (Join-Path $env:APPDATA "MultiMC\instances"),
    (Join-Path $env:APPDATA ".minecraft"),
    (Join-Path $env:USERPROFILE "curseforge\minecraft\Instances"),
    (Join-Path $env:LOCALAPPDATA "ModrinthApp\profiles"),
    (Join-Path $env:USERPROFILE "Desktop"),
    (Join-Path $env:USERPROFILE "Downloads")
)

foreach ($root in $searchRoots) {
    if (-not (Test-Path $root)) { continue }
    # Hizli tarama: en fazla 4 seviye derinlikte mods klasorlerini bul
    try {
        $hits = Get-ChildItem -Path $root -Filter "ezz1core-*.jar" -Recurse -Depth 5 -ErrorAction SilentlyContinue
        foreach ($h in $hits) { [void]$foundDirs.Add($h.DirectoryName) }
        $hits2 = Get-ChildItem -Path $root -Filter "Structory_Towers_26.2*.jar" -Recurse -Depth 5 -ErrorAction SilentlyContinue
        foreach ($h in $hits2) { [void]$foundDirs.Add($h.DirectoryName) }
        $hits3 = Get-ChildItem -Path $root -Filter "sodiumoptionsapi-*.jar" -Recurse -Depth 5 -ErrorAction SilentlyContinue
        foreach ($h in $hits3) { [void]$foundDirs.Add($h.DirectoryName) }
    } catch {}
}

# Sadece .jar iceren gercek mods klasorlerini tut (ornek: Desktop'a tek basina atilmis ezz1core'u degil!)
$targetDirs = @()
foreach ($d in $foundDirs) {
    $jarCount = (Get-ChildItem -Path $d -Filter "*.jar" -File -ErrorAction SilentlyContinue).Count
    if ($jarCount -ge 20 -or (Split-Path $d -Leaf) -ieq "mods") {
        $targetDirs += $d
    }
}

if ($targetDirs.Count -eq 0) {
    Write-Host "[HATA] Hicbir EzZ1 mods klasoru bulunamadi!" -ForegroundColor Red
    $manual = Read-Host "Lutfen oyunun 'mods' klasorunun tam yolunu yapistirip Enter'a bas"
    $manual = $manual.Trim('"').Trim()
    if (Test-Path $manual) { $targetDirs += $manual } else { exit 1 }
}

Write-Host "      Bulunan mods klasorleri ($($targetDirs.Count) adet):" -ForegroundColor Green
foreach ($td in $targetDirs) { Write-Host "        -> $td" -ForegroundColor Cyan }

# 3. Her bulunan mods klasorunu 406 modluk kesin listeye birebir esitle!
foreach ($dir in $targetDirs) {
    Write-Host ""
    Write-Host "==========================================================" -ForegroundColor DarkCyan
    Write-Host "[3/4] Isleniyor: $dir" -ForegroundColor Yellow

    # 3a) Whitelist'te OLMAYAN tum eski/bozuk/fazla .jar dosyalarini sil!
    $delCount = 0
    foreach ($f in (Get-ChildItem -Path $dir -Filter "*.jar" -File)) {
        if (-not $validNames.ContainsKey($f.Name)) {
            Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue
            Write-Host "  [-] Silindi: $($f.Name)" -ForegroundColor Red
            $delCount++
        }
    }
    Write-Host "  Toplam silinen eski/uyumsuz mod: $delCount" -ForegroundColor Gray

    # 3b) Eski kubejs klasorunu temizle ve fallingtree.json duzelt
    $profDir = Split-Path $dir -Parent
    $kubeDir = Join-Path $profDir "kubejs"
    if (Test-Path $kubeDir) {
        Remove-Item -LiteralPath $kubeDir -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "  [-] Eski kubejs klasoru temizlendi." -ForegroundColor Gray
    }
    $ftCfg = Join-Path $profDir "config\fallingtree.json"
    if (Test-Path $ftCfg) {
        $txt = Get-Content -LiteralPath $ftCfg -Raw
        if ($txt -match "SHIFT_DOWN") {
            $txt -replace "SHIFT_DOWN","SNEAK_DISABLE" | Set-Content -LiteralPath $ftCfg -Encoding UTF8
            Write-Host "  [*] fallingtree.json duzeltildi!" -ForegroundColor Green
        }
    }

    # 3c) Eksik veya boyutu uyusmayan tum modlari indir (ezz1core dahil!)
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

    Write-Host "  Indirilecek eksik/guncel mod sayisi: $($toDownload.Count)" -ForegroundColor Cyan
    $i = 0
    foreach ($m in $toDownload) {
        $i++
        $dest = Join-Path $dir $m.file
        Write-Host ("  [{0}/{1}] {2}" -f $i, $toDownload.Count, $m.file)
        & curl.exe -fSL --retry 3 --retry-delay 1 -o $dest $m.url
        if ($LASTEXITCODE -ne 0) {
            Write-Host "    [UYARI] curl basarisiz, PowerShell ile tekrar deneniyor..." -ForegroundColor Yellow
            Invoke-WebRequest -Uri $m.url -OutFile $dest -UseBasicParsing
        }
    }

    # 4. Son dogrulama
    $finalCount = (Get-ChildItem -Path $dir -Filter "*.jar" -File).Count
    Write-Host ""
    Write-Host "[4/4] BITTI -> $dir" -ForegroundColor Green
    Write-Host "      Toplam .jar sayisi: $finalCount / $($manifest.Count)" -ForegroundColor Green
}

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "  HER SEY %100 ESITLENDI! ARTIK OYUNA GIREBILIRSIN!" -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Green
