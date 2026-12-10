[CmdletBinding()]
param(
    [string]$PythonVersion = "3.12.10",
    [switch]$SkipInstaller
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
$BuildRequirementsFile = Join-Path $PSScriptRoot "requirements-build.lock.txt"
$ZipOutputName = "kranval-audio-windows-x64.zip"
$InstallerBaseName = "kranval-audio-1.3.0-windows-x64-setup"
$VenvDir = Join-Path $BuildDir ".venv"
$PythonZip = Join-Path $BuildDir "python-embed.zip"
$PythonUrl = "https://www.python.org/ftp/python/$PythonVersion/python-$PythonVersion-embed-amd64.zip"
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

Write-Step "Prepare build dependencies"
if (-not (Test-Path $BuildRequirementsFile)) { throw "Build lock file not found: $BuildRequirementsFile" }
Invoke-Checked $BuildPython @("-m", "pip", "install", "--upgrade", "-r", $BuildRequirementsFile)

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
    "-m", "pip", "install", "--no-build-isolation", "--no-compile", "--target", $SitePackages,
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
$WindowsBackend = Join-Path $PSScriptRoot "Backend"
if (-not (Test-Path $WindowsBackend)) { throw "Windows backend folder is missing: $WindowsBackend" }
Copy-Item $WindowsBackend (Join-Path $StageDir "Backend") -Recurse -Force
New-Item -ItemType Directory -Force (Join-Path $StageDir "Windows") | Out-Null
foreach ($file in @("launcher.py", "kranval_audio.py", "gpu_runtime.py")) {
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

foreach ($file in @("LICENSE", "THIRD_PARTY_NOTICES.md")) {
    if (Test-Path (Join-Path $Root $file)) {
        Copy-Item (Join-Path $Root $file) $StageDir -Force
    }
}
Copy-Item (Join-Path $PSScriptRoot "README.md") (Join-Path $StageDir "README_WINDOWS.md") -Force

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

# Official 7-Zip single-file extractor; 26.06 supports the BCJ2 filter in the pinned CUDA archive.
# The unsigned executable is checked against the upstream release SHA-256.
$SevenZipUrl = "https://github.com/ip7z/7zip/releases/download/26.06/7zr.exe"
$SevenZipSha256 = "e80db2dad715a6c5adabe292d31ed54e11f4e9b99ca349827b50573b175891bc"
$SevenZipSize = 600064
$SevenZip = Join-Path $SupportDir "7zr.exe"
if (-not (Test-Path $SevenZip)) {
    Invoke-WebRequest -Uri $SevenZipUrl -OutFile $SevenZip
}
if ((Get-Item $SevenZip).Length -ne $SevenZipSize) {
    throw "7-Zip 7zr.exe size mismatch."
}
$SevenZipActualHash = (Get-FileHash $SevenZip -Algorithm SHA256).Hash.ToLowerInvariant()
if ($SevenZipActualHash -ne $SevenZipSha256) {
    throw "7-Zip 7zr.exe SHA-256 mismatch."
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
import sys
import av
import ctranslate2
import faster_whisper
import PySide6.QtWidgets
print("PYTHON", sys.version)
print("CTRANSLATE2", ctranslate2.__version__)
print("CUDA_DEVICES", ctranslate2.get_cuda_device_count())
print("PYAV", av.__version__)
print("FASTER_WHISPER", faster_whisper.__version__)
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
    Write-Host "Created portable archive with $FileCount files (stored, no recompression)."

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
Write-Host "Portable ZIP: $ZipOutput"
if (-not $SkipInstaller) {
    Write-Host "Installer files: $(Join-Path $DistDir 'installer')"
}
