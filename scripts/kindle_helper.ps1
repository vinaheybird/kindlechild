param(
    [Parameter(Mandatory = $false)]
    [ValidateSet("Inspect", "FillStorage", "CleanFiller", "Deploy", "DeployWifi", "DeployGambatte")]
    [string]$Action = "Inspect",

    [Parameter(Mandatory = $false)]
    [string]$DriveLetter = "",

    [Parameter(Mandatory = $false)]
    [string]$KindleIP = "",

    [Parameter(Mandatory = $false)]
    [int]$SshPort = 2222,

    [Parameter(Mandatory = $false)]
    [string]$SshUser = "root",

    [Parameter(Mandatory = $false)]
    [switch]$SkipBooks
)

$ErrorActionPreference = "Stop"

$WorkspaceRoot = Split-Path -Parent $PSScriptRoot
$FillerFolderName = "_jb_filler"

function Find-KindleDrive {
    param([string]$PreferredDrive)

    if ($PreferredDrive) {
        $clean = $PreferredDrive.TrimEnd(":", "\") + ":"
        $vol = Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DeviceID -eq $clean }
        if (-not $vol) {
            throw "Khong tim thay o dia $clean. Vui long kiem tra lai."
        }
        return $vol
    }

    $candidates = Get-CimInstance Win32_LogicalDisk | Where-Object {
        $_.VolumeName -eq "Kindle" -or (
            $_.DriveType -eq 2 -and
            (Test-Path (Join-Path $_.DeviceID "documents")) -and
            (Test-Path (Join-Path $_.DeviceID "system"))
        )
    }

    if (-not $candidates) {
        return $null
    }
    return ($candidates | Select-Object -First 1)
}

function Format-SizeMB {
    param([long]$Bytes)
    return [math]::Round($Bytes / 1MB, 1)
}

function Invoke-Inspect {
    $drive = Find-KindleDrive -PreferredDrive $DriveLetter
    if (-not $drive) {
        Write-Host "CHUA PHAT HIEN KINDLE QUA USB." -ForegroundColor Yellow
        Write-Host "- Hay dam bao da cam cap USB truyen du lieu (khong phai cap chi sac)."
        Write-Host "- Neu Kindle van dang o man hinh ngu, hay mo khoa man hinh Kindle."
        return
    }

    $root = $drive.DeviceID + "\"
    $totalMB = Format-SizeMB -Bytes $drive.Size
    $freeMB = Format-SizeMB -Bytes $drive.FreeSpace

    Write-Host "=== THONG TIN KINDLE ===" -ForegroundColor Cyan
    Write-Host ("O dia        : {0} ({1})" -f $drive.DeviceID, $drive.VolumeName)
    Write-Host ("Dung luong   : {0} MB tong | {1} MB trong" -f $totalMB, $freeMB)

    $checks = @(
        @{ Label = "Thu muc _jb_filler"; Path = (Join-Path $root $FillerFolderName) },
        @{ Label = "KOReader (/koreader)"; Path = (Join-Path $root "koreader") },
        @{ Label = "Patch giao dien (2-kindlechild-ui)"; Path = (Join-Path $root "koreader\patches\2-kindlechild-ui.lua") },
        @{ Label = "Patch sua loi SSH (2-kindlechild-ssh-fix)"; Path = (Join-Path $root "koreader\patches\2-kindlechild-ssh-fix.lua") },
        @{ Label = "Plugin Toddler Lock"; Path = (Join-Path $root "koreader\plugins\toddlerlock.koplugin") },
        @{ Label = "Plugin Modules (kc/config.lua)"; Path = (Join-Path $root "koreader\plugins\toddlerlock.koplugin\kc\config.lua") },
        @{ Label = "KUAL Extensions (/extensions)"; Path = (Join-Path $root "extensions") },
        @{ Label = "Gambatte-K2 (extensions)"; Path = (Join-Path $root "extensions\gambatte-k2") },
        @{ Label = "Sach cua Be (/documents/Books_Be)"; Path = (Join-Path $root "documents\Books_Be") },
        @{ Label = "Sach Bo Me (/documents/Books_BoMe)"; Path = (Join-Path $root "documents\Books_BoMe") }
    )

    foreach ($item in $checks) {
        $exists = Test-Path $item.Path
        $status = if ($exists) { "CO" } else { "CHUA CO" }
        $color = if ($exists) { "Green" } else { "DarkGray" }
        Write-Host ("{0,-34}: {1}" -f $item.Label, $status) -ForegroundColor $color
    }

    $booksBePath = Join-Path $root "documents\Books_Be"
    if (Test-Path $booksBePath) {
        $books = Get-ChildItem -Path $booksBePath -File
        if ($books.Count -gt 0) {
            Write-Host "Danh sach file trong Books_Be:" -ForegroundColor Cyan
            foreach ($b in $books) {
                $sizeMB = [math]::Round($b.Length / 1MB, 2)
                Write-Host ("  - {0} ({1} MB)" -f $b.Name, $sizeMB)
            }
        }
    }

    $booksBoMePath = Join-Path $root "documents\Books_BoMe"
    if (Test-Path $booksBoMePath) {
        $parentBooks = Get-ChildItem -Path $booksBoMePath -Recurse -File | Where-Object { $_.FullName -notmatch '\.sdr\\' }
        Write-Host ("So file sach trong Books_BoMe: {0}" -f $parentBooks.Count) -ForegroundColor Cyan
    }
}

function Invoke-FillStorage {
    $drive = Find-KindleDrive -PreferredDrive $DriveLetter
    if (-not $drive) {
        throw "Chua ket noi Kindle qua USB. Hay cam cap USB va thu lai."
    }

    $root = $drive.DeviceID + "\"
    $fillerDir = Join-Path $root $FillerFolderName
    if (-not (Test-Path $fillerDir)) {
        New-Item -ItemType Directory -Path $fillerDir | Out-Null
    }

    $leaveBytes = [long]25MB
    $chunkSize = [long]100MB
    $bufferSize = [long]1MB
    $zeroBuffer = New-Object byte[] $bufferSize

    $freeBytes = [long](Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DeviceID -eq $drive.DeviceID }).FreeSpace
    $toWrite = $freeBytes - $leaveBytes
    if ($toWrite -le 0) {
        Write-Host ("Kindle chi con {0} MB trong (da du day de chan OTA)." -f (Format-SizeMB -Bytes $freeBytes)) -ForegroundColor Green
        return
    }

    Write-Host ("Dang lap day bo nho Kindle (de lai ~25 MB trong) de chan Amazon tu cap nhat OTA...") -ForegroundColor Cyan
    $index = 1
    while ($toWrite -gt 0) {
        $currentTarget = [math]::Min([long]$chunkSize, [long]$toWrite)
        $fileName = "filler_{0:D4}.bin" -f $index
        $filePath = Join-Path $fillerDir $fileName
        while (Test-Path $filePath) {
            $index++
            $fileName = "filler_{0:D4}.bin" -f $index
            $filePath = Join-Path $fillerDir $fileName
        }

        $stream = [System.IO.File]::Create($filePath)
        try {
            $remaining = $currentTarget
            while ($remaining -gt 0) {
                $writeCount = [int][math]::Min([long]$bufferSize, [long]$remaining)
                $stream.Write($zeroBuffer, 0, $writeCount)
                $remaining -= $writeCount
            }
        }
        finally {
            $stream.Dispose()
        }

        $toWrite -= $currentTarget
        $index++
        $nowFree = (Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DeviceID -eq $drive.DeviceID }).FreeSpace
        Write-Host ("  Da tao {0} | Con trong: {1} MB" -f $fileName, (Format-SizeMB -Bytes $nowFree))
    }

    Write-Host "HOAN TAT FILL STORAGE! Bay gio ban co the bat Wi-Fi an toan de chay Jailbreak." -ForegroundColor Green
}

function Invoke-CleanFiller {
    $drive = Find-KindleDrive -PreferredDrive $DriveLetter
    if (-not $drive) {
        throw "Chua ket noi Kindle qua USB. Hay cam cap USB va thu lai."
    }

    $root = $drive.DeviceID + "\"
    $fillerDir = Join-Path $root $FillerFolderName
    if (Test-Path $fillerDir) {
        Remove-Item -Path $fillerDir -Recurse -Force
        $nowFree = (Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DeviceID -eq $drive.DeviceID }).FreeSpace
        Write-Host ("Da xoa {0}. Dung luong trong hien tai: {1} MB" -f $fillerDir, (Format-SizeMB -Bytes $nowFree)) -ForegroundColor Green
    }
    else {
        Write-Host "Khong tim thay thu muc _jb_filler tren Kindle." -ForegroundColor Yellow
    }
}

function Invoke-Deploy {
    $drive = Find-KindleDrive -PreferredDrive $DriveLetter
    if (-not $drive) {
        throw "Chua ket noi Kindle qua USB. Hay cam cap USB va thu lai."
    }

    $root = $drive.DeviceID + "\"
    $koreaderRoot = Join-Path $root "koreader"
    $booksBeDir = Join-Path $root "documents\Books_Be"
    $booksBoMeDir = Join-Path $root "documents\Books_BoMe"

    if (-not (Test-Path $booksBeDir)) { New-Item -ItemType Directory -Path $booksBeDir -Force | Out-Null }
    if (-not (Test-Path $booksBoMeDir)) { New-Item -ItemType Directory -Path $booksBoMeDir -Force | Out-Null }

    $localBooksDir = Join-Path $WorkspaceRoot "books\output"
    $cbzFiles = @()
    if (Test-Path $localBooksDir) {
        $cbzFiles = Get-ChildItem -Path $localBooksDir -Filter "*.cbz" -File
    }
    if ($cbzFiles.Count -gt 0) {
        foreach ($book in $cbzFiles) {
            Copy-Item -Path $book.FullName -Destination (Join-Path $booksBeDir $book.Name) -Force
        }
        Write-Host ("Da copy {0} cuon sach (.cbz) vao {1}" -f $cbzFiles.Count, $booksBeDir) -ForegroundColor Green
    }
    else {
        Write-Host "Chua tim thay file .cbz trong books\output\. Hay chay build_books.py truoc." -ForegroundColor Yellow
    }

    if (-not (Test-Path $koreaderRoot)) {
        Write-Host "CHU Y: Chua thay thu muc /koreader tren Kindle!" -ForegroundColor Yellow
        Write-Host "Da tao san Books_Be / Books_BoMe va copy sach, nhung da bo qua copy plugin/config KOReader."
        Write-Host "Hay cai dat KOReader len Kindle truoc, roi chay lai lenh -Action Deploy."
        return
    }

    $pluginSrc = Join-Path $WorkspaceRoot "koreader\plugins\toddlerlock.koplugin"
    $pluginsRootDst = Join-Path $koreaderRoot "plugins"
    $pluginDst = Join-Path $pluginsRootDst "toddlerlock.koplugin"
    if (Test-Path $pluginSrc) {
        if (-not (Test-Path $pluginsRootDst)) {
            New-Item -ItemType Directory -Path $pluginsRootDst -Force | Out-Null
        }
        if (Test-Path $pluginDst) {
            Remove-Item -Path $pluginDst -Recurse -Force
        }
        Copy-Item -Path $pluginSrc -Destination $pluginsRootDst -Recurse -Force
        Write-Host ("Da cai sach plugin Toddler Lock (module kc/) vao {0}" -f $pluginDst) -ForegroundColor Green
    }

    $patchesSrcDir = Join-Path $WorkspaceRoot "koreader\patches"
    $patchDirDst = Join-Path $koreaderRoot "patches"
    if (Test-Path $patchesSrcDir) {
        if (-not (Test-Path $patchDirDst)) {
            New-Item -ItemType Directory -Path $patchDirDst -Force | Out-Null
        }
        $patchFiles = Get-ChildItem -Path $patchesSrcDir -Filter "*.lua" -File
        foreach ($pf in $patchFiles) {
            Copy-Item -Path $pf.FullName -Destination (Join-Path $patchDirDst $pf.Name) -Force
        }
        Write-Host ("Da cai {0} user patch vao {1}" -f $patchFiles.Count, $patchDirDst) -ForegroundColor Green
    }

    $defaultsSrc = Join-Path $WorkspaceRoot "koreader\defaults.custom.lua"
    $defaultsDst = Join-Path $koreaderRoot "defaults.custom.lua"
    if (Test-Path $defaultsSrc) {
        if (Test-Path $defaultsDst) {
            Copy-Item -Path $defaultsDst -Destination ($defaultsDst + ".bak") -Force
        }
        Copy-Item -Path $defaultsSrc -Destination $defaultsDst -Force
        Write-Host ("Da cai cau hinh muot PW4 vao {0}" -f $defaultsDst) -ForegroundColor Green
    }

    $sleepSrc = Join-Path $WorkspaceRoot "koreader\screensaver\toddler_sleep.png"
    $sleepDirDst = Join-Path $koreaderRoot "screensaver"
    if (Test-Path $sleepSrc) {
        if (-not (Test-Path $sleepDirDst)) {
            New-Item -ItemType Directory -Path $sleepDirDst -Force | Out-Null
        }
        Copy-Item -Path $sleepSrc -Destination (Join-Path $sleepDirDst "toddler_sleep.png") -Force
        Write-Host ("Da copy anh man hinh nghi vao {0}" -f $sleepDirDst) -ForegroundColor Green
    }

    $null = Deploy-GambatteConfig -KindleRoot $root

    Write-Host ""
    Write-Host "=== HOAN TAT DEPLOY ===" -ForegroundColor Cyan
    Write-Host "Hay rut an toan (Eject) Kindle va mo KOReader."
    Write-Host "KOReader se mo thang KindleChild E-Ink Launcher (Tieng Viet, toan man hinh):"
    Write-Host "  - Home Hub: Chon SACH CUA BE, SACH BO ME (kem nut DOC TIEP 1 cham), Nhan Wi-Fi, Den nen, KOReader, Ve Kindle."
    Write-Host "  - Be: Tu sach bia to 2x2 (cham hay giu li deu mo sach). Mo khoa: cham 3 lan goc tren-trai."
    Write-Host "  - Bo Me: Cham mep tren mo Bottom Control Sheet (co chu A-/A+, cat le PDF, nen toi, xoay man)."
    Write-Host "  - Nhan Wi-Fi: Bam nut Nhan Wi-Fi -> mo dia chi http://<IP>:8080 tren trinh duyet PC/dien thoai de keo-tha sach."
}

function Invoke-DeployWifi {
    if (-not (Get-Command ssh.exe -ErrorAction SilentlyContinue)) {
        throw "Khong tim thay ssh.exe (OpenSSH Client). Hay bat Windows OpenSSH Client trong Optional Features."
    }
    if (-not (Get-Command tar.exe -ErrorAction SilentlyContinue)) {
        throw "Khong tim thay tar.exe tren Windows."
    }

    $targetIp = $KindleIP.Trim()
    if (-not $targetIp) {
        $targetIp = (Read-Host "Nhap dia chi IP cua Kindle (xem trong KOReader -> May chu SSH)").Trim()
    }
    if (-not $targetIp) {
        throw "Chua nhap dia chi IP cua Kindle."
    }
    if ($targetIp -notmatch '^\d{1,3}(\.\d{1,3}){3}$') {
        throw "Dia chi IP khong hop le: $targetIp"
    }
    if ($SshUser -notmatch '^[a-zA-Z0-9._-]+$') {
        throw "Ten nguoi dung SSH khong hop le: $SshUser"
    }
    if ($SshPort -lt 1 -or $SshPort -gt 65535) {
        throw "Cong SSH khong hop le: $SshPort"
    }

    $stageDir = Join-Path $env:TEMP ("kindlechild_wifi_" + [guid]::NewGuid().ToString("N"))
    $tarFile = $stageDir + ".tar"

    try {
        $stageKo = Join-Path $stageDir "koreader"
        $stagePlugins = Join-Path $stageKo "plugins"
        $stagePatches = Join-Path $stageKo "patches"
        $stageScreensaver = Join-Path $stageKo "screensaver"
        New-Item -ItemType Directory -Path $stagePlugins -Force | Out-Null
        New-Item -ItemType Directory -Path $stagePatches -Force | Out-Null
        New-Item -ItemType Directory -Path $stageScreensaver -Force | Out-Null

        $pluginSrc = Join-Path $WorkspaceRoot "koreader\plugins\toddlerlock.koplugin"
        if (Test-Path $pluginSrc) {
            Copy-Item -Path $pluginSrc -Destination $stagePlugins -Recurse -Force
        }
        $patchesSrcDir = Join-Path $WorkspaceRoot "koreader\patches"
        if (Test-Path $patchesSrcDir) {
            $patchFiles = Get-ChildItem -Path $patchesSrcDir -Filter "*.lua" -File
            foreach ($pf in $patchFiles) {
                Copy-Item -Path $pf.FullName -Destination (Join-Path $stagePatches $pf.Name) -Force
            }
        }
        $defaultsSrc = Join-Path $WorkspaceRoot "koreader\defaults.custom.lua"
        if (Test-Path $defaultsSrc) {
            Copy-Item -Path $defaultsSrc -Destination (Join-Path $stageKo "defaults.custom.lua") -Force
        }
        $sleepSrc = Join-Path $WorkspaceRoot "koreader\screensaver\toddler_sleep.png"
        if (Test-Path $sleepSrc) {
            Copy-Item -Path $sleepSrc -Destination (Join-Path $stageScreensaver "toddler_sleep.png") -Force
        }

        $bookCount = 0
        if (-not $SkipBooks) {
            $localBooksDir = Join-Path $WorkspaceRoot "books\output"
            if (Test-Path $localBooksDir) {
                $cbzFiles = Get-ChildItem -Path $localBooksDir -Filter "*.cbz" -File
                if ($cbzFiles.Count -gt 0) {
                    $stageBooksBe = Join-Path $stageDir "documents\Books_Be"
                    New-Item -ItemType Directory -Path $stageBooksBe -Force | Out-Null
                    foreach ($book in $cbzFiles) {
                        Copy-Item -Path $book.FullName -Destination (Join-Path $stageBooksBe $book.Name) -Force
                        $bookCount++
                    }
                }
            }
        }

        & tar.exe --format ustar -cf $tarFile -C $stageDir .
        if ($LASTEXITCODE -ne 0) {
            throw "Khong tao duoc goi tar tam."
        }

        $tarBytes = (Get-Item $tarFile).Length
        $tarSizeMB = Format-SizeMB -Bytes $tarBytes
        Write-Host ("=== DEPLOY QUA WI-FI -> {0}@{1}:{2} ===" -f $SshUser, $targetIp, $SshPort) -ForegroundColor Cyan
        if ($SkipBooks) {
            Write-Host ("Goi tar: {0} MB (chi plugin/patch/config/screensaver, bo qua sach)" -f $tarSizeMB)
        }
        else {
            Write-Host ("Goi tar: {0} MB (gom {1} cuon sach .cbz)" -f $tarSizeMB, $bookCount)
        }

        $remoteCmd = "set -e; mkdir -p /mnt/us/documents/Books_Be /mnt/us/documents/Books_BoMe /mnt/us/koreader/plugins /mnt/us/koreader/patches /mnt/us/koreader/screensaver; if [ -f /mnt/us/koreader/defaults.custom.lua ]; then cp /mnt/us/koreader/defaults.custom.lua /mnt/us/koreader/defaults.custom.lua.bak; fi; rm -rf /mnt/us/koreader/plugins/toddlerlock.koplugin; tar -xf - -C /mnt/us; sync; echo KINDLE_WIFI_DEPLOY_OK"
        $cmdLine = 'ssh.exe -T -p {0} -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL -o ConnectTimeout=10 {1}@{2} "{3}" < "{4}"' -f $SshPort, $SshUser, $targetIp, $remoteCmd, $tarFile

        & cmd.exe /c $cmdLine
        if ($LASTEXITCODE -ne 0) {
            throw "Deploy qua Wi-Fi that bai (ma loi $LASTEXITCODE). Hay kiem tra: (1) dung IP Kindle, (2) da bat May chu SSH (cong $SshPort) trong KOReader, (3) bat Dang nhap khong mat khau hoac nhap dung mat khau."
        }

        Write-Host ""
        Write-Host "=== HOAN TAT DEPLOY QUA WI-FI ===" -ForegroundColor Green
        Write-Host "Cac buoc tiep theo tren Kindle:"
        Write-Host "  1. Tat May chu SSH trong KOReader."
        Write-Host "  2. Tat Wi-Fi / bat lai Airplane Mode."
        Write-Host "  3. Chon Khoi dong lai KOReader de ap dung ban moi."
    }
    finally {
        if (Test-Path $stageDir) { Remove-Item -Path $stageDir -Recurse -Force }
        if (Test-Path $tarFile) { Remove-Item -Path $tarFile -Force }
    }
}

function Deploy-GambatteConfig {
    param(
        [Parameter(Mandatory = $true)]
        [string]$KindleRoot,

        [switch]$WarnIfMissing
    )

    $cfgSrc = Join-Path $WorkspaceRoot "extensions\gambatte-k2\config.ini"
    if (-not (Test-Path $cfgSrc)) {
        throw "Khong tim thay file cau hinh mau: $cfgSrc"
    }

    $gambatteDir = Join-Path $KindleRoot "extensions\gambatte-k2"
    if (-not (Test-Path $gambatteDir)) {
        if ($WarnIfMissing) {
            Write-Host "CHU Y: Khong tim thay thu muc \extensions\gambatte-k2 tren Kindle!" -ForegroundColor Yellow
            Write-Host "Hay giai nen Gambatte-K2 vao \extensions\gambatte-k2 tren Kindle truoc, roi chay lai -Action DeployGambatte."
        }
        return $false
    }

    $cfgDst = Join-Path $gambatteDir "config.ini"
    $bakDst = $cfgDst + ".bak"
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $normalizedContent = [System.IO.File]::ReadAllText($cfgSrc, [System.Text.Encoding]::UTF8).Replace("`r`n", "`n").Replace("`r", "`n")

    $preservedLastDir = $null
    if (Test-Path $cfgDst) {
        if (-not (Test-Path $bakDst)) {
            Copy-Item -Path $cfgDst -Destination $bakDst -Force
            Write-Host ("Da sao luu cau hinh goc tai {0}" -f $bakDst) -ForegroundColor DarkGray
        }
        $existingContent = [System.IO.File]::ReadAllText($cfgDst, [System.Text.Encoding]::UTF8).Replace("`r`n", "`n").Replace("`r", "`n")
        $matchLastDir = [regex]::Match($existingContent, '(?m)^last_dir=(.+)$')
        if ($matchLastDir.Success) {
            $existingLastDir = $matchLastDir.Groups[1].Value.Trim()
            if ($existingLastDir -and ($existingLastDir -ne "/mnt/us")) {
                $normalizedContent = [regex]::Replace($normalizedContent, '(?m)^last_dir=.*$', ("last_dir=" + $existingLastDir))
                $preservedLastDir = $existingLastDir
            }
        }
    }

    [System.IO.File]::WriteAllText($cfgDst, $normalizedContent, $utf8NoBom)
    Write-Host ("Da cap nhat cau hinh Gambatte-K2 toi uu PW4 vao {0}" -f $cfgDst) -ForegroundColor Green
    if ($preservedLastDir) {
        Write-Host ("  - Giu nguyen last_dir={0}" -f $preservedLastDir) -ForegroundColor DarkGray
    }
    Write-Host "  - Chuan hoa UTF-8 no BOM + LF cho Linux/Kindle" -ForegroundColor DarkGray
    Write-Host "  - fbink_mode=false, audio=false, max_fps=20, contrast=60" -ForegroundColor DarkGray
    Write-Host "  - gb_colorization=disabled, mgba_interframe_blending=disabled" -ForegroundColor DarkGray
    return $true
}

function Invoke-DeployGambatte {
    $cfgSrc = Join-Path $WorkspaceRoot "extensions\gambatte-k2\config.ini"
    if (-not (Test-Path $cfgSrc)) {
        throw "Khong tim thay file cau hinh mau: $cfgSrc"
    }

    $targetIp = $KindleIP.Trim()
    if ($targetIp) {
        if (-not (Get-Command ssh.exe -ErrorAction SilentlyContinue)) {
            throw "Khong tim thay ssh.exe (OpenSSH Client). Hay bat Windows OpenSSH Client trong Optional Features."
        }
        if ($targetIp -notmatch '^\d{1,3}(\.\d{1,3}){3}$') {
            throw "Dia chi IP khong hop le: $targetIp"
        }
        if ($SshUser -notmatch '^[a-zA-Z0-9._-]+$') {
            throw "Ten nguoi dung SSH khong hop le: $SshUser"
        }
        if ($SshPort -lt 1 -or $SshPort -gt 65535) {
            throw "Cong SSH khong hop le: $SshPort"
        }

        Write-Host ("=== DEPLOY GAMBATTE-K2 QUA WI-FI -> {0}@{1}:{2} ===" -f $SshUser, $targetIp, $SshPort) -ForegroundColor Cyan

        $remoteCmd = "set -e; if [ ! -d /mnt/us/extensions/gambatte-k2 ]; then echo GAMBATTE_NOT_FOUND; exit 2; fi; if [ -f /mnt/us/extensions/gambatte-k2/config.ini ]; then if [ ! -f /mnt/us/extensions/gambatte-k2/config.ini.bak ]; then cp /mnt/us/extensions/gambatte-k2/config.ini /mnt/us/extensions/gambatte-k2/config.ini.bak; fi; fi; tr -d '\r' > /mnt/us/extensions/gambatte-k2/config.ini; sync; echo GAMBATTE_WIFI_DEPLOY_OK"
        $cmdLine = 'ssh.exe -T -p {0} -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL -o ConnectTimeout=10 {1}@{2} "{3}" < "{4}"' -f $SshPort, $SshUser, $targetIp, $remoteCmd, $cfgSrc

        & cmd.exe /c $cmdLine
        if ($LASTEXITCODE -eq 2) {
            throw "Khong tim thay thu muc /mnt/us/extensions/gambatte-k2 tren Kindle. Hay cai/giai nen Gambatte-K2 truoc roi thu lai."
        }
        if ($LASTEXITCODE -ne 0) {
            throw "Deploy Gambatte-K2 qua Wi-Fi that bai (ma loi $LASTEXITCODE). Hay kiem tra: (1) dung IP Kindle, (2) da bat May chu SSH (cong $SshPort) trong KOReader, (3) bat Dang nhap khong mat khau hoac nhap dung mat khau."
        }

        Write-Host ""
        Write-Host "=== HOAN TAT DEPLOY GAMBATTE-K2 QUA WI-FI ===" -ForegroundColor Green
        Write-Host "Da cap nhat config.ini (co backup config.ini.bak neu lan dau):" -ForegroundColor Green
        Write-Host "  - fbink_mode=false, audio=false, max_fps=20, contrast=60" -ForegroundColor DarkGray
        Write-Host "  - gb_colorization=disabled, mgba_interframe_blending=disabled" -ForegroundColor DarkGray
        Write-Host "Cac buoc tiep theo tren Kindle:"
        Write-Host "  1. Tat May chu SSH trong KOReader."
        Write-Host "  2. Tat Wi-Fi / bat lai Airplane Mode."
        Write-Host "  3. Neu truoc do game bi cham/lag, hay Restart Kindle 1 lan roi mo lai Gambatte-K2."
        return
    }

    $drive = Find-KindleDrive -PreferredDrive $DriveLetter
    if (-not $drive) {
        throw "Chua ket noi Kindle qua USB. Hay cam cap USB (hoac truyen -KindleIP <IP> de deploy qua Wi-Fi SSH) va thu lai."
    }

    $ok = Deploy-GambatteConfig -KindleRoot ($drive.DeviceID + "\") -WarnIfMissing
    if ($ok) {
        Write-Host ""
        Write-Host "=== HOAN TAT DEPLOY GAMBATTE-K2 ===" -ForegroundColor Cyan
        Write-Host "Hay rut an toan (Eject) Kindle. Neu truoc do game bi cham/lag, hay Restart Kindle 1 lan roi mo lai."
    }
}

switch ($Action) {
    "Inspect"        { Invoke-Inspect }
    "FillStorage"    { Invoke-FillStorage }
    "CleanFiller"    { Invoke-CleanFiller }
    "Deploy"         { Invoke-Deploy }
    "DeployWifi"     { Invoke-DeployWifi }
    "DeployGambatte" { Invoke-DeployGambatte }
}
