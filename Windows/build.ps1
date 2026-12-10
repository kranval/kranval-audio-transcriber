[CmdletBinding()]
param(
    [string]$PythonVersion = "3.12.10",
    [switch]$SkipFFmpeg,
    [switch]$SkipInstaller,
    [switch]$CpuOnly
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$BuildDir = Join-Path $Root "build\windows"
$Variant = if ($CpuOnly) { "cpu" } else { "cuda" }
$AppFolderName = if ($CpuOnly) { "kranval audio-cpu" } else { "kranval audio" }
$StageDir = Join-Path $BuildDir $AppFolderName
$DistDir = Join-Path $Root "dist"
$AppDir = Join-Path $DistDir $AppFolderName
$RequirementsFile = Join-Path $PSScriptRoot $(if ($CpuOnly) { "requirements-cpu.txt" } else { "requirements.txt" })
$ZipOutputName = if ($CpuOnly) { "kranval-audio-windows-x64-cpu.zip" } else { "kranval-audio-windows-x64.zip" }
$InstallerBaseName = if ($CpuOnly) { "kranval-audio-1.2.0-windows-x64-cpu-setup" } else { "kranval-audio-1.2.0-windows-x64-setup" }
$VenvDir = Join-Path $BuildDir ".venv"
$PythonZip = Join-Path $BuildDir "python-embed.zip"
$FFmpegZip = Join-Path $BuildDir "ffmpeg-lgpl.zip"
$PythonUrl = "https://www.python.org/ftp/python/$PythonVersion/python-$PythonVersion-embed-amd64.zip"
$FFmpegRelease = "https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/download/latest"
$FFmpegAsset = "ffmpeg-master-latest-win64-lgpl.zip"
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
if (-not (Test-Path (Join-Path $VenvDir "Scripts\python.exe"))) {
    Invoke-Checked $HostPython (@($HostPythonArgs) + @("-m", "venv", $VenvDir))
}
$BuildPython = Join-Path $VenvDir "Scripts\python.exe"

Write-Step "Prepare build dependencies"
Invoke-Checked $BuildPython @("-m", "pip", "install", "--upgrade", "pip", "setuptools==78.1.0", "pyinstaller==6.22.3")

Write-Step "Download CPython embedded distribution"
if (-not (Test-Path $PythonZip)) {
    Invoke-WebRequest -Uri $PythonUrl -OutFile $PythonZip
}
if ((Get-Item $PythonZip).Length -lt 8MB) {
    throw "The CPython embedded archive is unexpectedly small."
}

if (Test-Path $StageDir) {
    Remove-Item $StageDir -Recurse -Force
}
New-Item -ItemType Directory -Force $StageDir | Out-Null
$EmbeddedPython = Join-Path $StageDir "python"
New-Item -ItemType Directory -Force $EmbeddedPython | Out-Null
Expand-Archive -LiteralPath $PythonZip -DestinationPath $EmbeddedPython -Force

$PthFile = Get-ChildItem $EmbeddedPython -Filter "*._pth" | Select-Object -First 1
if (-not $PthFile) {
    throw "Embedded Python ._pth file not found."
}
$PthLines = @(Get-Content $PthFile.FullName)
$PthLines = @($PthLines | Where-Object { $_ -ne "#import site" -and $_ -ne "import site" })
if ($PthLines -notcontains "Lib\site-packages") {
    $PthLines += "Lib\site-packages"
}
$PthLines += "import site"
Set-Content -Path $PthFile.FullName -Value $PthLines -Encoding ASCII
$SitePackages = Join-Path $EmbeddedPython "Lib\site-packages"
New-Item -ItemType Directory -Force $SitePackages | Out-Null

Write-Step "Install application Python packages into the embedded runtime ($Variant)"
if (-not (Test-Path $RequirementsFile)) {
    throw "Requirements file not found: $RequirementsFile"
}
Invoke-Checked $BuildPython @(
    "-m", "pip", "install", "--no-build-isolation", "--target", $SitePackages,
    "-r", $RequirementsFile
)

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

    $TorchHeaders = Join-Path $PackageRoot "torch\include"
    if (Test-Path $TorchHeaders) {
        $HeaderFiles = @(Get-ChildItem $TorchHeaders -File -Recurse -ErrorAction SilentlyContinue)
        $RemovedBytes += ($HeaderFiles | Measure-Object Length -Sum).Sum
        $RemovedFiles += $HeaderFiles.Count
        Remove-Item $TorchHeaders -Recurse -Force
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

Write-Step "Copy app source"
Copy-Item (Join-Path $Root "Backend") (Join-Path $StageDir "Backend") -Recurse -Force
Copy-Item $PSScriptRoot (Join-Path $StageDir "Windows") -Recurse -Force
if (Test-Path (Join-Path $StageDir "Windows\__pycache__")) {
    Remove-Item (Join-Path $StageDir "Windows\__pycache__") -Recurse -Force
}
if (Test-Path (Join-Path $Root "Resources")) {
    Copy-Item (Join-Path $Root "Resources") (Join-Path $StageDir "Resources") -Recurse -Force
}
foreach ($file in @("LICENSE", "README_RU.md")) {
    if (Test-Path (Join-Path $Root $file)) {
        Copy-Item (Join-Path $Root $file) $StageDir -Force
    }
}

if (-not $SkipFFmpeg) {
    Write-Step "Download and verify static LGPL FFmpeg"
    if (-not (Test-Path $FFmpegZip)) {
        Invoke-WebRequest -Uri "$FFmpegRelease/$FFmpegAsset" -OutFile $FFmpegZip
    }
    $ChecksumsFile = Join-Path $BuildDir "ffmpeg-checksums.sha256"
    Invoke-WebRequest -Uri "$FFmpegRelease/checksums.sha256" -OutFile $ChecksumsFile
    $ChecksumLine = Get-Content $ChecksumsFile | Where-Object { $_ -match [regex]::Escape($FFmpegAsset) } | Select-Object -First 1
    if (-not $ChecksumLine) {
        throw "FFmpeg asset checksum not found in the release checksum file."
    }
    $ExpectedHash = ($ChecksumLine -split '\s+')[0].ToLowerInvariant()
    $ActualHash = (Get-FileHash $FFmpegZip -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ActualHash -ne $ExpectedHash) {
        throw "FFmpeg archive checksum mismatch. Expected $ExpectedHash, got $ActualHash."
    }

    $FFmpegExtract = Join-Path $BuildDir "ffmpeg-extract"
    if (Test-Path $FFmpegExtract) {
        Remove-Item $FFmpegExtract -Recurse -Force
    }
    Expand-Archive -LiteralPath $FFmpegZip -DestinationPath $FFmpegExtract -Force
    $FFmpegExe = Get-ChildItem $FFmpegExtract -Filter "ffmpeg.exe" -Recurse | Select-Object -First 1
    if (-not $FFmpegExe) {
        throw "ffmpeg.exe not found in the FFmpeg archive."
    }
    Copy-Item $FFmpegExe.FullName (Join-Path $StageDir "ffmpeg.exe") -Force
    $FFmpegLicense = Get-ChildItem $FFmpegExtract -File -Recurse |
        Where-Object { $_.Name -match "LICENSE|COPYING|README" } |
        Select-Object -First 5
    if ($FFmpegLicense) {
        $Notices = Join-Path $StageDir "ThirdPartyNotices"
        New-Item -ItemType Directory -Force $Notices | Out-Null
        foreach ($notice in $FFmpegLicense) {
            Copy-Item $notice.FullName $Notices -Force
        }
    }
    $FFmpegExePath = Join-Path $StageDir "ffmpeg.exe"
    $LicenseText = cmd.exe /c "`"$FFmpegExePath`" -L 2>&1" | Out-String
    if ($LASTEXITCODE -ne 0 -or $LicenseText -notmatch "LGPL|GNU Lesser General Public License") {
        throw "The downloaded FFmpeg binary did not identify itself as LGPL."
    }
}

Write-Step "Add Microsoft Visual C++ runtime prerequisite"
$SupportDir = Join-Path $StageDir "support"
New-Item -ItemType Directory -Force $SupportDir | Out-Null
$VCRedist = Join-Path $SupportDir "VC_redist.x64.exe"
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
    "--distpath", $StageDir,
    "--workpath", (Join-Path $BuildDir "pyinstaller-work"),
    "--specpath", $BuildDir,
    (Join-Path $PSScriptRoot "launcher.py")
)

Write-Step "Smoke test embedded runtime"
$EmbeddedExe = Join-Path $EmbeddedPython "python.exe"
$Smoke = @'
import sys
import torch
import numpy
import whisper
import PySide6.QtWidgets
print("PYTHON", sys.version)
print("TORCH", torch.__version__)
print("CUDA", torch.cuda.is_available())
print("NUMPY", numpy.__version__)
print("WHISPER", whisper.__file__)
print("PYSIDE6", PySide6.QtWidgets.QApplication.__module__)
'@
$SmokeFile = Join-Path $BuildDir "smoke_test.py"
Set-Content -Path $SmokeFile -Value $Smoke -Encoding UTF8
$env:PYTHONNOUSERSITE = "1"
Invoke-Checked $EmbeddedExe @($SmokeFile)

# Imports in the smoke test can recreate __pycache__ folders.
Optimize-EmbeddedRuntime -PackageRoot $SitePackages

Write-Step "Publish build folder"
if (Test-Path $AppDir) {
    Remove-Item $AppDir -Recurse -Force
}
Move-Item -LiteralPath $StageDir -Destination $AppDir
$ZipOutput = Join-Path $DistDir $ZipOutputName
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
    Write-Host "Created archive with $FileCount files (stored, no recompression)."

if (-not $SkipInstaller) {
    Write-Step "Build Windows Setup installer"
    $CompilerCandidates = @(
        $env:ISCC_PATH,
        (Join-Path $env:ProgramFiles "Inno Setup 7\ISCC.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "Inno Setup 7\ISCC.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Inno Setup 7\ISCC.exe"),
        (Join-Path $env:ProgramFiles "Inno Setup 6\ISCC.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "Inno Setup 6\ISCC.exe")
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
    $InstallerScriptName = if ($CpuOnly) { "installer-cpu.iss" } else { "installer.iss" }
    $InstallerScript = Join-Path $PSScriptRoot $InstallerScriptName
    if (-not (Test-Path $InstallerScript)) {
        throw "Windows installer script not found: $InstallerScript"
    }
    Invoke-Checked $InstallerCompiler @($InstallerScript)
    $InstallerOutput = Join-Path $DistDir "installer"
    $InstallerAssets = @(Get-ChildItem $InstallerOutput -File |
        Where-Object { $_.Name -like "$InstallerBaseName*" })
    if ($InstallerAssets.Count -lt 2) {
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
Write-Host "Folder: $AppDir"
Write-Host "Portable ZIP: $ZipOutput"
if (-not $SkipInstaller) {
    Write-Host "Installer files: $(Join-Path $DistDir 'installer')"
}
