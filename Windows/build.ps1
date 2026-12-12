[CmdletBinding()]
param(
    [string]$PythonVersion = "3.12.16",
    [switch]$SkipInstaller,
    [switch]$IncludePortableZip
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$BuildDir = Join-Path $Root "build\windows"
$Variant = "CPU base + optional NVIDIA runtime"
$AppFolderName = "kranval audio"
$StageDir = Join-Path $BuildDir $AppFolderName
$DistDir = Join-Path $Root "dist"
$AppDir = Join-Path $DistDir $AppFolderName
$RequirementsFile = Join-Path $PSScriptRoot "requirements.lock.txt"
$BuildRequirementsFile = Join-Path $PSScriptRoot "build-requirements.lock.txt"
$ZipOutputName = "kranval-audio-windows-x64.zip"
$InstallerBaseName = "kranval-audio-1.3.0-windows-x64-setup"
$VenvDir = Join-Path $BuildDir ".venv"
$PythonArchive = Join-Path $BuildDir "cpython-3.12.16-20261210-win-x64.tar.gz"
$PythonArchiveUrl = "https://github.com/astral-sh/python-build-standalone/releases/download/20261210/cpython-3.12.16%2B20261210-x86_64-pc-windows-msvc-install_only_stripped.tar.gz"
$PythonArchiveSize = 22403552
$PythonArchiveSha256 = "5039be67784d9dbe0f4b91bca9a7031d1b0ad3b79cf36ce5798553fbdc3b41bb"
$VCRedistUrl = "https://download.visualstudio.microsoft.com/download/pr/78d061c5-9ef3-42ab-98ed-3309d1095dc4/9C02C9ED120F671B900E6B9471D890E3B2414117A7E53F4AE2E855466FA2B7C9/VC_redist.x64.exe"
$VCRedistSha256 = "9c02c9ed120f671b900e6b9471d890e3b2414117a7e53f4ae2e855466fa2b7c9"

function Write-Step([string]$Message) {
    Write-Host ""
    Write-Host ("== " + $Message + " ==") -ForegroundColor Cyan
}

function Invoke-Checked([string]$File, [string[]]$Arguments) {
    & $File @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Command failed ($LASTEXITCODE): $File $($Arguments -join ' ')"
    }
}

if (-not [Environment]::Is64BitOperatingSystem) {
    throw "kranval audio Windows build requires 64-bit Windows."
}

Write-Step "Locate Python 3.12 build interpreter"
$HostPython = $null
$HostPythonArgs = @()
$LocalPython = Join-Path $env:LOCALAPPDATA "Programs\Python\Python312\python.exe"
if (Test-Path $LocalPython) {
    $versionText = & $LocalPython --version 2>&1 | Out-String
    if ($versionText -match "Python 3\.12") {
        $HostPython = $LocalPython
    }
}
if (-not $HostPython) {
    $candidate = Get-Command py.exe -CommandType Application -ErrorAction SilentlyContinue
    if ($candidate) {
        & $candidate.Source -3.12 --version 2>$null
        if ($LASTEXITCODE -eq 0) {
            $HostPython = $candidate.Source
            $HostPythonArgs = @("-3.12")
        }
    }
}
if (-not $HostPython) {
    $candidate = Get-Command python.exe -CommandType Application -ErrorAction SilentlyContinue |
        Where-Object { $_.Source -notmatch "\\WindowsApps\\" } |
        Select-Object -First 1
    if ($candidate) {
        $versionText = & $candidate.Source --version 2>&1 | Out-String
        if ($versionText -match "Python 3\.12") {
            $HostPython = $candidate.Source
        }
    }
}
if (-not $HostPython) {
    throw "Install Python 3.12 x64 to build the application. The resulting app bundles its own embedded Python."
}

New-Item -ItemType Directory -Force $BuildDir, $DistDir | Out-Null
$BuildTempDir = Join-Path $BuildDir "temp"
New-Item -ItemType Directory -Force $BuildTempDir | Out-Null
$env:TEMP = $BuildTempDir
$env:TMP = $BuildTempDir
if (-not (Test-Path (Join-Path $VenvDir "Scripts\python.exe"))) {
    Invoke-Checked $HostPython (@($HostPythonArgs) + @("-m", "venv", $VenvDir))
}
$BuildPython = Join-Path $VenvDir "Scripts\python.exe"

Write-Step "Prepare pinned build dependencies"
if (-not (Test-Path $BuildRequirementsFile)) {
    throw "Build dependency lock file not found: $BuildRequirementsFile"
}
Invoke-Checked $BuildPython @(
    "-m", "pip", "install", "--require-hashes", "-r", $BuildRequirementsFile
)

Write-Step "Download and verify CPython 3.12.16 standalone runtime"
if (-not (Test-Path $PythonArchive)) {
    Invoke-WebRequest -Uri $PythonArchiveUrl -OutFile $PythonArchive
}
$PythonArchiveInfo = Get-Item $PythonArchive
if ($PythonArchiveInfo.Length -ne $PythonArchiveSize) {
    throw "CPython standalone archive size mismatch."
}
$PythonArchiveActualHash = (Get-FileHash $PythonArchive -Algorithm SHA256).Hash.ToLowerInvariant()
if ($PythonArchiveActualHash -ne $PythonArchiveSha256) {
    throw "CPython standalone archive SHA-256 mismatch."
}

if (Test-Path $StageDir) {
    Remove-Item $StageDir -Recurse -Force
}
New-Item -ItemType Directory -Force $StageDir | Out-Null

# Bundle a separately executed LGPL FFmpeg shared build for media decoding.
$FfmpegSourceDir = Join-Path $BuildDir "ffmpeg-extracted"
$FfmpegSourceBin = Join-Path $FfmpegSourceDir "bin"
$FfmpegSourceExe = Join-Path $FfmpegSourceBin "ffmpeg.exe"
$FfmpegLicense = Join-Path $FfmpegSourceDir "LICENSE.txt"
if (-not (Test-Path $FfmpegSourceExe) -or -not (Test-Path $FfmpegLicense)) {
    throw "Prepared LGPL FFmpeg runtime or its license text is missing."
}
$FfmpegArchive = Join-Path $BuildDir "ffmpeg-n9.1-lgpl-shared.zip"
$FfmpegArchiveSha256 = "72de42f51f1010389e26b61e3691c322a8c04350065fabe1e8a26496e114c95d"
if (-not (Test-Path $FfmpegArchive)) {
    throw "Pinned FFmpeg source archive is missing."
}
$ActualFfmpegArchiveSha256 = (Get-FileHash $FfmpegArchive -Algorithm SHA256).Hash.ToLowerInvariant()
if ($ActualFfmpegArchiveSha256 -ne $FfmpegArchiveSha256) {
    throw "Pinned FFmpeg archive SHA-256 mismatch."
}
$FfmpegProcess = [System.Diagnostics.Process]::new()
$FfmpegProcess.StartInfo = [System.Diagnostics.ProcessStartInfo]::new()
$FfmpegProcess.StartInfo.FileName = $FfmpegSourceExe
$FfmpegProcess.StartInfo.Arguments = "-buildconf"
$FfmpegProcess.StartInfo.UseShellExecute = $false
$FfmpegProcess.StartInfo.CreateNoWindow = $true
$FfmpegProcess.StartInfo.RedirectStandardOutput = $true
$FfmpegProcess.StartInfo.RedirectStandardError = $true
if (-not $FfmpegProcess.Start()) {
    throw "Unable to start FFmpeg build configuration check."
}
$FfmpegStdoutTask = $FfmpegProcess.StandardOutput.ReadToEndAsync()
$FfmpegStderrTask = $FfmpegProcess.StandardError.ReadToEndAsync()
$FfmpegProcess.WaitForExit()
$FfmpegBuildConf = $FfmpegStdoutTask.Result + $FfmpegStderrTask.Result
if ($FfmpegProcess.ExitCode -ne 0 -or
    $FfmpegBuildConf -match "--enable-gpl|--enable-nonfree|--enable-libx264|--enable-libx265" -or
    $FfmpegBuildConf -notmatch "--disable-libx264" -or
    $FfmpegBuildConf -notmatch "--disable-libx265") {
    throw "FFmpeg build configuration does not satisfy the audited LGPL-only profile."
}
$FfmpegLicenseText = Get-Content -LiteralPath $FfmpegLicense -Raw
if ($FfmpegLicenseText -notmatch "GNU LESSER GENERAL PUBLIC LICENSE" -or
    $FfmpegLicenseText -notmatch "Version 3") {
    throw "FFmpeg license text is not the expected LGPL version 3 license."
}
$FfmpegRuntimeDir = Join-Path $StageDir "runtime\ffmpeg"
New-Item -ItemType Directory -Force $FfmpegRuntimeDir | Out-Null
Copy-Item -LiteralPath $FfmpegSourceBin -Destination $FfmpegRuntimeDir -Recurse -Force
$UnusedFfplay = Join-Path $FfmpegRuntimeDir "bin\ffplay.exe"
if (Test-Path $UnusedFfplay) {
    Remove-Item -LiteralPath $UnusedFfplay -Force
}
Copy-Item -LiteralPath $FfmpegLicense -Destination $FfmpegRuntimeDir -Force

$EmbeddedPython = Join-Path $StageDir "python"
$PythonExtractDir = Join-Path $BuildDir "python-standalone-extract"
if (Test-Path $PythonExtractDir) {
    Remove-Item $PythonExtractDir -Recurse -Force
}
New-Item -ItemType Directory -Force $PythonExtractDir | Out-Null
$TarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if (-not $TarCommand) {
    throw "Windows tar.exe was not found. It is required to extract the verified CPython archive."
}
Invoke-Checked $TarCommand.Source @("-xzf", $PythonArchive, "-C", $PythonExtractDir)
$PythonSourceDir = Join-Path $PythonExtractDir "python"
$StandaloneExe = Join-Path $PythonSourceDir "python.exe"
if (-not (Test-Path $StandaloneExe) -or -not (Test-Path (Join-Path $PythonSourceDir "python312.dll"))) {
    throw "CPython standalone archive did not contain a valid Windows x64 runtime."
}
Copy-Item -LiteralPath $PythonSourceDir -Destination $EmbeddedPython -Recurse -Force

# The standalone runtime ships pip/setuptools for general use. The application
# does not install packages at runtime, so replace that site-packages directory
# with the exact, hash-locked application dependency set.
$SitePackages = Join-Path $EmbeddedPython "Lib\site-packages"
if (Test-Path $SitePackages) {
    Remove-Item $SitePackages -Recurse -Force
}
New-Item -ItemType Directory -Force $SitePackages | Out-Null

Write-Step "Install hash-locked application packages into embedded CPython"
if (-not (Test-Path $RequirementsFile)) {
    throw "Application dependency lock file not found: $RequirementsFile"
}
Invoke-Checked $StandaloneExe @(
    "-m", "pip", "install", "--no-deps", "--require-hashes", "--no-build-isolation",
    "--no-compile", "--target", $SitePackages, "-r", $RequirementsFile
)

Write-Step "Apply CTranslate2 Windows runtime compatibility patch"
$CTranslateCompatibilityPatch = Join-Path $PSScriptRoot "patches\\ctranslate2_windows_compat.py"
if (-not (Test-Path $CTranslateCompatibilityPatch)) {
    throw "CTranslate2 Windows compatibility patch not found."
}
Invoke-Checked $StandaloneExe @($CTranslateCompatibilityPatch, $SitePackages)
Write-Step "Make Faster-Whisper PyAV decoder optional"
$FasterWhisperPatch = Join-Path $PSScriptRoot "patches\patch_faster_whisper_no_pyav.py"
if (-not (Test-Path $FasterWhisperPatch)) {
    throw "Faster-Whisper no-PyAV patch not found."
}
Invoke-Checked $StandaloneExe @($FasterWhisperPatch, $SitePackages)



function Optimize-EmbeddedRuntime([string]$PackageRoot) {
    $RemovedBytes = 0
    $RemovedFiles = 0

    # Static .lib files and C++ headers are only needed to build/link extensions.
    # This application runs prebuilt Python modules and DLLs.
    $StaticLinkLibraries = @(Get-ChildItem $PackageRoot -Filter "*.lib" -File -Recurse -ErrorAction SilentlyContinue)
    if ($StaticLinkLibraries.Count -gt 0) {
        $RemovedBytes += ($StaticLinkLibraries | Measure-Object Length -Sum).Sum
        $RemovedFiles += $StaticLinkLibraries.Count
        $StaticLinkLibraries | Remove-Item -Force
    }

    # Package test suites and benchmarks are not used by the end-user application.
    $PruneDirectories = @(Get-ChildItem $PackageRoot -Directory -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -in @("tests", "test", "benchmarks") } |
        Sort-Object { $_.FullName.Length } -Descending)
    foreach ($Directory in $PruneDirectories) {
        if (Test-Path $Directory.FullName) {
            $Files = @(Get-ChildItem $Directory.FullName -File -Recurse -ErrorAction SilentlyContinue)
            $RemovedBytes += ($Files | Measure-Object Length -Sum).Sum
            $RemovedFiles += $Files.Count
            Remove-Item $Directory.FullName -Recurse -Force
        }
    }

    # Bytecode caches are regenerated automatically when modules are imported.
    $CacheDirectories = @(Get-ChildItem $PackageRoot -Directory -Filter "__pycache__" -Recurse -ErrorAction SilentlyContinue |
        Sort-Object { $_.FullName.Length } -Descending)
    foreach ($Directory in $CacheDirectories) {
        if (Test-Path $Directory.FullName) {
            $Files = @(Get-ChildItem $Directory.FullName -File -Recurse -ErrorAction SilentlyContinue)
            $RemovedBytes += ($Files | Measure-Object Length -Sum).Sum
            $RemovedFiles += $Files.Count
            Remove-Item $Directory.FullName -Recurse -Force
        }
    }
    $LooseBytecode = @(Get-ChildItem $PackageRoot -File -Filter "*.pyc" -Recurse -ErrorAction SilentlyContinue)
    if ($LooseBytecode.Count -gt 0) {
        $RemovedBytes += ($LooseBytecode | Measure-Object Length -Sum).Sum
        $RemovedFiles += $LooseBytecode.Count
        $LooseBytecode | Remove-Item -Force
    }

    Write-Host ("Runtime cleanup removed {0} development/cache files ({1:N0} MiB)." -f $RemovedFiles, ($RemovedBytes / 1MB))
}

Optimize-EmbeddedRuntime -PackageRoot $SitePackages

Write-Step "Trim unused Qt modules for the Windows widget UI"
$PySideDir = Join-Path $SitePackages "PySide6"
$ShibokenDir = Join-Path $SitePackages "shiboken6"
$RequiredQtFiles = @(
    "QtCore.pyd", "QtGui.pyd", "QtWidgets.pyd", "Qt6Core.dll",
    "Qt6Gui.dll", "Qt6Widgets.dll", "pyside6.abi3.dll"
)
foreach ($file in $RequiredQtFiles) {
    if (-not (Test-Path (Join-Path $PySideDir $file))) {
        throw "Required PySide6 runtime file is missing: $file"
    }
}
foreach ($file in @("Shiboken.pyd", "shiboken6.abi3.dll")) {
    if (-not (Test-Path (Join-Path $ShibokenDir $file))) {
        throw "Required Shiboken runtime file is missing: $file"
    }
}
$KeepQtDlls = @("Qt6Core.dll", "Qt6Gui.dll", "Qt6Widgets.dll")
Get-ChildItem $PySideDir -File -Filter "Qt6*.dll" |
    Where-Object { $_.Name -notin $KeepQtDlls } |
    Remove-Item -Force
$KeepQtExtensions = @("QtCore.pyd", "QtGui.pyd", "QtWidgets.pyd")
Get-ChildItem $PySideDir -File -Filter "Qt*.pyd" |
    Where-Object { $_.Name -notin $KeepQtExtensions } |
    Remove-Item -Force
Get-ChildItem $PySideDir -File -Filter "*.pyi" -Recurse |
    Remove-Item -Force
Get-ChildItem $PySideDir -File -Filter "*.exe" -Recurse |
    Remove-Item -Force
foreach ($unusedDirectory in @("qml", "metatypes", "lib", "examples", "translations")) {
    $path = Join-Path $PySideDir $unusedDirectory
    if (Test-Path $path) {
        Remove-Item $path -Recurse -Force
    }
}
$SoftwareOpenGL = Join-Path $PySideDir "opengl32sw.dll"
if (Test-Path $SoftwareOpenGL) {
    Remove-Item $SoftwareOpenGL -Force
}
$PluginsDir = Join-Path $PySideDir "plugins"
if (Test-Path $PluginsDir) {
    Get-ChildItem $PluginsDir -Force |
        Where-Object { $_.Name -ne "platforms" } |
        Remove-Item -Recurse -Force
}
$PlatformPlugins = Join-Path $PluginsDir "platforms"
if (-not (Test-Path (Join-Path $PlatformPlugins "qwindows.dll"))) {
    throw "Required Qt Windows platform plugin is missing."
}
Get-ChildItem $PlatformPlugins -File |
    Where-Object { $_.Name -notin @("qwindows.dll", "qoffscreen.dll") } |
    Remove-Item -Force
foreach ($unusedDirectory in @("include", "lib")) {
    $path = Join-Path $ShibokenDir $unusedDirectory
    if (Test-Path $path) {
        Remove-Item $path -Recurse -Force
    }
}
Get-ChildItem $ShibokenDir -File -Filter "*.pyi" -Recurse |
    Remove-Item -Force


Write-Step "Copy app source"
Copy-Item (Join-Path $Root "Backend") (Join-Path $StageDir "Backend") -Recurse -Force
New-Item -ItemType Directory -Force (Join-Path $StageDir "Windows") | Out-Null
foreach ($file in @("launcher.py", "kranval_audio.py", "gpu_runtime.py", "backend.py", "model_manager.py")) {
    Copy-Item (Join-Path $PSScriptRoot $file) (Join-Path $StageDir "Windows") -Force
}
if (Test-Path (Join-Path $Root "Resources")) {
    Copy-Item (Join-Path $Root "Resources") (Join-Path $StageDir "Resources") -Recurse -Force
}

Write-Step "Generate multi-size Windows application icon"
$IconSource = Join-Path $Root "Resources\kranval-icon.png"
$IconPath = Join-Path $BuildDir "kranval-icon.ico"
if (-not (Test-Path $IconSource)) {
    throw "Application icon source not found: $IconSource"
}
Add-Type -AssemblyName System.Drawing
$SourceImage = [System.Drawing.Bitmap]::new($IconSource)
$IconEntries = @()
try {
    $CropSize = [Math]::Min($SourceImage.Width, $SourceImage.Height)
    $CropX = [int](($SourceImage.Width - $CropSize) / 2)
    $CropY = [int](($SourceImage.Height - $CropSize) / 2)
    foreach ($IconSize in @(16, 24, 32, 48, 64, 128, 256)) {
        $Bitmap = [System.Drawing.Bitmap]::new(
            $IconSize, $IconSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb
        )
        try {
            $Graphics = [System.Drawing.Graphics]::FromImage($Bitmap)
            try {
                $Graphics.Clear([System.Drawing.Color]::Transparent)
                $Graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $Graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
                $Graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
                $Destination = [System.Drawing.Rectangle]::new(0, 0, $IconSize, $IconSize)
                $Source = [System.Drawing.Rectangle]::new($CropX, $CropY, $CropSize, $CropSize)
                $Graphics.DrawImage($SourceImage, $Destination, $Source, [System.Drawing.GraphicsUnit]::Pixel)
            } finally {
                $Graphics.Dispose()
            }
            $Stream = [System.IO.MemoryStream]::new()
            try {
                $Bitmap.Save($Stream, [System.Drawing.Imaging.ImageFormat]::Png)
                $IconEntries += ,([pscustomobject]@{ Size = $IconSize; Bytes = [byte[]]$Stream.ToArray() })
            } finally {
                $Stream.Dispose()
            }
        } finally {
            $Bitmap.Dispose()
        }
    }
} finally {
    $SourceImage.Dispose()
}
$IconStream = [System.IO.File]::Open($IconPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
try {
    $Writer = [System.IO.BinaryWriter]::new($IconStream)
    try {
        $Writer.Write([UInt16]0)
        $Writer.Write([UInt16]1)
        $Writer.Write([UInt16]$IconEntries.Count)
        $ImageOffset = 6 + (16 * $IconEntries.Count)
        foreach ($Entry in $IconEntries) {
            $Dimension = if ($Entry.Size -eq 256) { [byte]0 } else { [byte]$Entry.Size }
            $Writer.Write($Dimension)
            $Writer.Write($Dimension)
            $Writer.Write([byte]0)
            $Writer.Write([byte]0)
            $Writer.Write([UInt16]1)
            $Writer.Write([UInt16]32)
            $Writer.Write([UInt32]$Entry.Bytes.Length)
            $Writer.Write([UInt32]$ImageOffset)
            $ImageOffset += $Entry.Bytes.Length
        }
        foreach ($Entry in $IconEntries) {
            $Writer.Write($Entry.Bytes)
        }
    } finally {
        $Writer.Dispose()
    }
} finally {
    $IconStream.Dispose()
}
Copy-Item $IconPath (Join-Path (Join-Path $StageDir "Resources") "kranval-icon.ico") -Force
Write-Host "Created icon: $IconPath ($((Get-Item $IconPath).Length) bytes; 7 sizes)."

foreach ($file in @("LICENSE", "README_RU.md", "THIRD_PARTY_NOTICES_WINDOWS.md", "THIRD_PARTY_SOURCE_OFFER_WINDOWS.md")) {
    if (Test-Path (Join-Path $Root $file)) {
        Copy-Item (Join-Path $Root $file) $StageDir -Force
    }
}

$DependencyLicenseManifest = Join-Path $PSScriptRoot "DEPENDENCY_LICENSES.md"
if (-not (Test-Path $DependencyLicenseManifest)) {
    throw "Windows dependency license manifest not found: $DependencyLicenseManifest"
}
Copy-Item $DependencyLicenseManifest (Join-Path $StageDir "DEPENDENCY_LICENSES.md") -Force
$ThirdPartyLicenseDir = Join-Path $StageDir "ThirdPartyLicenses"
New-Item -ItemType Directory -Force $ThirdPartyLicenseDir | Out-Null
$QtLgplLicense = Join-Path $PSScriptRoot "licenses\LGPL-3.0-only.txt"
if (-not (Test-Path $QtLgplLicense)) {
    throw "Qt LGPL-3.0-only license text is missing."
}
Copy-Item $QtLgplLicense (Join-Path $ThirdPartyLicenseDir "LGPL-3.0-only.txt") -Force
Copy-Item $FfmpegLicense (Join-Path $ThirdPartyLicenseDir "FFmpeg-LICENSE.txt") -Force

# Carry the complete exact-build component notices and patent records with the installer.
$FfmpegThirdPartyNotices = Join-Path $PSScriptRoot "ffmpeg-third-party-licenses"
if (-not (Test-Path $FfmpegThirdPartyNotices)) {
    throw "FFmpeg third-party notice package is missing: $FfmpegThirdPartyNotices"
}
$FfmpegNoticeTarget = Join-Path $ThirdPartyLicenseDir "FFmpeg"
New-Item -ItemType Directory -Force $FfmpegNoticeTarget | Out-Null
Get-ChildItem -LiteralPath $FfmpegThirdPartyNotices -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $FfmpegNoticeTarget -Recurse -Force
}


Write-Step "Add Microsoft Visual C++ runtime prerequisite"
$SupportDir = Join-Path $StageDir "support"
New-Item -ItemType Directory -Force $SupportDir | Out-Null
$VCRedist = Join-Path $SupportDir "VC_redist.x64.exe"
$CachedVCRedist = Join-Path $BuildDir "support-cache\VC_redist.x64.exe"
if (-not (Test-Path $VCRedist) -and (Test-Path $CachedVCRedist)) {
    Copy-Item -LiteralPath $CachedVCRedist -Destination $VCRedist -Force
}
if (-not (Test-Path $VCRedist)) {
    Invoke-WebRequest -Uri $VCRedistUrl -OutFile $VCRedist
}
$VCRedistActualHash = (Get-FileHash $VCRedist -Algorithm SHA256).Hash.ToLowerInvariant()
if ($VCRedistActualHash -ne $VCRedistSha256) {
    throw "Microsoft VC++ redistributable checksum mismatch."
}
$Signature = Get-AuthenticodeSignature $VCRedist
if ($Signature.Status -ne "Valid" -or $Signature.SignerCertificate.Subject -notmatch "Microsoft Corporation") {
    throw "Microsoft VC++ redistributable signature validation failed."
}

Write-Step "Create launch files"
$StartCmd = @'
@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Start.ps1"
'@
Set-Content -Path (Join-Path $StageDir "Start.cmd") -Value $StartCmd -Encoding ASCII

$StartPs1 = @'
$ErrorActionPreference = "Stop"
$AppRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$RuntimeKey = "HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64"
$Version = [version]"0.0"
try {
    $Entry = Get-ItemProperty $RuntimeKey -ErrorAction Stop
    if ($Entry.Installed -eq 1) {
        $Version = [version]($Entry.Version.TrimStart("v"))
    }
} catch {}
if ($Version -lt [version]"14.40.0.0") {
    $Installer = Join-Path $AppRoot "support\VC_redist.x64.exe"
    if (-not (Test-Path $Installer)) {
        throw "Microsoft Visual C++ Redistributable x64 is missing."
    }
    $Process = Start-Process -FilePath $Installer -ArgumentList "/install","/quiet","/norestart" -Verb RunAs -Wait -PassThru
    if ($Process.ExitCode -notin @(0, 1638, 3010)) {
        throw "Visual C++ runtime installation failed with exit code $($Process.ExitCode)."
    }
}
$Python = Join-Path $AppRoot "python\pythonw.exe"
$Script = Join-Path $AppRoot "Windows\kranval_audio.py"
$ScriptArgument = '"' + $Script + '"'
Start-Process -FilePath $Python -ArgumentList $ScriptArgument -WorkingDirectory $AppRoot
'@
Set-Content -Path (Join-Path $StageDir "Start.ps1") -Value $StartPs1 -Encoding UTF8

Write-Step "Build native Windows launcher executable"
Invoke-Checked $BuildPython @(
    "-m", "PyInstaller", "--noconfirm", "--clean", "--onefile", "--noconsole",
    "--name", "kranval audio",
    "--icon", $IconPath,
    "--distpath", $StageDir,
    "--workpath", (Join-Path $BuildDir "pyinstaller-work"),
    "--specpath", $BuildDir,
    (Join-Path $PSScriptRoot "launcher.py")
)

Write-Step "Smoke test embedded runtime"
$EmbeddedExe = Join-Path $EmbeddedPython "python.exe"
$Smoke = @'
import importlib.util
import os
import subprocess
import sys
import ctranslate2
import faster_whisper
from faster_whisper.audio import decode_audio
import PySide6.QtWidgets
if importlib.util.find_spec("av") is not None:
    raise RuntimeError("PyAV must not be installed in the Windows runtime.")
ffmpeg = os.environ["KRANVAL_FFMPEG_EXE"]
version = subprocess.run([ffmpeg, "-version"], capture_output=True, text=True, check=True)
app_root = os.environ["KRANVAL_APP_ROOT"]
sys.path.insert(0, app_root)
os.environ["QT_QPA_PLATFORM"] = "offscreen"
from Windows.kranval_audio import MainWindow
MainWindow._refresh_models = lambda self: None
app = PySide6.QtWidgets.QApplication([])
window = MainWindow()
window.show()
app.processEvents()
assert window.windowTitle() == "kranval audio"
assert window.model_combo.count() == 5
assert window.language_combo.count() == 3
print("PYTHON", sys.version)
print("CTRANSLATE2", ctranslate2.__version__)
print("CUDA_DEVICES", ctranslate2.get_cuda_device_count())
print("PYAV", "not installed")
print("FASTER_WHISPER", faster_whisper.__version__)
print("FFMPEG", version.stdout.splitlines()[0])
print("PYSIDE6", PySide6.QtWidgets.QApplication.__module__)
print("MAIN_WINDOW_SMOKE", window.size().width(), window.size().height())
window.close()
app.processEvents()
'@
$SmokeFile = Join-Path $BuildDir "smoke_test.py"
Set-Content -Path $SmokeFile -Value $Smoke -Encoding UTF8
$env:PYTHONNOUSERSITE = "1"
$env:KRANVAL_FFMPEG_EXE = Join-Path $StageDir "runtime\ffmpeg\bin\ffmpeg.exe"
$env:KRANVAL_APP_ROOT = $StageDir
$env:QT_QPA_PLATFORM = "offscreen"
Invoke-Checked $EmbeddedExe @($SmokeFile)

# Headers and import/link libraries are only needed to build extension modules.
foreach ($directory in @("include", "libs", "Scripts", "tcl")) {
    $PathToRemove = Join-Path $EmbeddedPython $directory
    if (Test-Path $PathToRemove) {
        Remove-Item $PathToRemove -Recurse -Force
    }
}

# Imports in the smoke test can recreate __pycache__ folders.
Optimize-EmbeddedRuntime -PackageRoot $SitePackages

Write-Step "Publish build folder"
if (Test-Path $AppDir) {
    Remove-Item $AppDir -Recurse -Force
}
Move-Item -LiteralPath $StageDir -Destination $AppDir
$ZipOutput = Join-Path $DistDir $ZipOutputName
if ($IncludePortableZip) {
    if (Test-Path $ZipOutput) {
        Remove-Item $ZipOutput -Force
    }
    Add-Type -AssemblyName System.IO.Compression
        $ZipFileStream = [System.IO.File]::Open($ZipOutput, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        try {
            $ZipArchive = [System.IO.Compression.ZipArchive]::new(
                $ZipFileStream,
                [System.IO.Compression.ZipArchiveMode]::Create,
                $false
            )
            try {
                $FileCount = 0
                foreach ($SourceFile in [System.IO.Directory]::EnumerateFiles(
                    $AppDir, "*", [System.IO.SearchOption]::AllDirectories
                )) {
                    $RelativePath = $SourceFile.Substring($AppDir.Length).TrimStart([char[]]"\/").Replace("\", "/")
                    $Entry = $ZipArchive.CreateEntry(
                        $RelativePath,
                        [System.IO.Compression.CompressionLevel]::NoCompression
                    )
                    $InputStream = [System.IO.File]::OpenRead($SourceFile)
                    try {
                        $EntryStream = $Entry.Open()
                        try {
                            $InputStream.CopyTo($EntryStream, 1048576)
                        } finally {
                            $EntryStream.Dispose()
                        }
                    } finally {
                        $InputStream.Dispose()
                    }
                    $FileCount++
                    if (($FileCount % 1000) -eq 0) {
                        Write-Host "Archived $FileCount files..."
                    }
                }
            } finally {
                $ZipArchive.Dispose()
            }
        } finally {
            $ZipFileStream.Dispose()
        }
        Write-Host "Created portable archive with $FileCount files (stored, no recompression)."
} else {
    Write-Host "Portable ZIP is disabled; the Setup installer is the release artifact."
}

if (-not $SkipInstaller) {
    Write-Step "Build Windows Setup installer"
    $InnoRegistryCandidates = @()
    $InnoUninstallRoots = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
    )
    foreach ($RegistryRoot in $InnoUninstallRoots) {
        foreach ($RegistryKey in (Get-ChildItem $RegistryRoot -ErrorAction SilentlyContinue)) {
            $InstalledApp = Get-ItemProperty $RegistryKey.PSPath -ErrorAction SilentlyContinue
            if ($InstalledApp.DisplayName -like "Inno Setup*" -and $InstalledApp.InstallLocation) {
                $InnoRegistryCandidates += Join-Path $InstalledApp.InstallLocation "ISCC.exe"
            }
        }
    }

    $CompilerCandidates = @(
        $env:ISCC_PATH,
        $InnoRegistryCandidates,
        (Join-Path $env:ProgramFiles "Inno Setup 7\ISCC.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "Inno Setup 7\ISCC.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Inno Setup 7\ISCC.exe"),
        (Join-Path $env:ProgramFiles "Inno Setup 6\ISCC.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "Inno Setup 6\ISCC.exe"),
        "D:\Tools\InnoSetup7\ISCC.exe"
    ) | Where-Object { $_ -and (Test-Path $_) }
    if (-not $CompilerCandidates) {
        $Command = Get-Command ISCC.exe -ErrorAction SilentlyContinue
        if ($Command) {
            $CompilerCandidates = @($Command.Source)
        }
    }
    if (-not $CompilerCandidates) {
        throw "Inno Setup 7 is required to build the installer. Install it from https://jrsoftware.org/inno-setup/downloads or use -SkipInstaller for a portable folder only."
    }
    $InstallerCompiler = $CompilerCandidates[0]
    $InstallerScript = Join-Path $PSScriptRoot "installer.iss"
    if (-not (Test-Path $InstallerScript)) {
        throw "Windows installer script not found: $InstallerScript"
    }
    Invoke-Checked $InstallerCompiler @($InstallerScript)
    $InstallerOutput = Join-Path $DistDir "installer"
    $InstallerAssets = @(Get-ChildItem $InstallerOutput -File |
        Where-Object { $_.Name -like "$InstallerBaseName*" })
    if ($InstallerAssets.Count -lt 1) {
        throw "The Inno Setup installer output is incomplete."
    }
    foreach ($asset in $InstallerAssets) {
        if ($asset.Length -ge 2GB) {
            throw "Installer asset exceeds GitHub's 2 GiB per-file release limit: $($asset.Name)"
        }
    }
    Write-Host "Installer files:" -ForegroundColor Green
    $InstallerAssets | Select-Object Name, Length | Format-Table -AutoSize
}

Write-Host ""
Write-Host "Build completed:" -ForegroundColor Green
Write-Host "Variant: $Variant"
Write-Host "GPU runtime: downloaded separately when requested"
Write-Host "Folder: $AppDir"
if ($IncludePortableZip) {
    Write-Host "Portable ZIP: $ZipOutput"
} else {
    Write-Host "Portable ZIP: not generated (use -IncludePortableZip to opt in)"
}
if (-not $SkipInstaller) {
    Write-Host "Installer files: $(Join-Path $DistDir 'installer')"
}
