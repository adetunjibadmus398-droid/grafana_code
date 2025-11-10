# build01_user_data.ps1
# Brave Browser v1.84.132 Build Script
# This script replicates the Ansible playbook functionality in pure PowerShell

# Set error handling
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

# Configuration Variables
$BASE_DIR = "$env:USERPROFILE\brave-browser-build"
$VS_PATH = "C:\Program Files\Microsoft Visual Studio\2022\Community"
$SDK_PATH = "C:\Program Files (x86)\Windows Kits\10"
$ATL_SOURCE = "$VS_PATH\VC\Tools\MSVC\14.44.35207\atlmfc\include\atlbase.h"
$ATL_TARGET = "C:\Program Files (x86)\Microsoft Visual Studio\2019\BuildTools\VC\Auxiliary\VS\include\atlbase.h"
$LOG_FILE = "C:\brave-build-log.txt"

# Logging function
function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] $Message"
    Write-Output $logMessage
    Add-Content -Path $LOG_FILE -Value $logMessage
}

Write-Log "=== Starting Brave Browser Build Process ==="

# Check if Visual Studio is installed
Write-Log "Checking if Visual Studio 2022 Community is installed..."
if (-not (Test-Path "$VS_PATH\VC\Tools\MSVC")) {
    Write-Log "ERROR: Visual Studio 2022 Community is required but not found."
    Write-Log "Please install Visual Studio 2022 Community with the following components:"
    Write-Log "  - Desktop development with C++"
    Write-Log "  - Windows 10/11 SDK"
    Write-Log "  - ATL for latest build (x86 and x64)"
    throw "Visual Studio 2022 Community not found at: $VS_PATH"
}
Write-Log "Visual Studio 2022 Community found"

# Check if Windows SDK is installed
Write-Log "Checking if Windows SDK 10.0.19041.0 is installed..."
if (-not (Test-Path "$SDK_PATH\include\10.0.19041.0")) {
    Write-Log "ERROR: Windows SDK 10.0.19041.0 is required but not found."
    Write-Log "Please install Windows SDK from Visual Studio Installer."
    throw "Windows SDK 10.0.19041.0 not found at: $SDK_PATH"
}
Write-Log "Windows SDK found"

# Create base directory
Write-Log "Creating base directory: $BASE_DIR"
if (-not (Test-Path $BASE_DIR)) {
    New-Item -ItemType Directory -Path $BASE_DIR -Force | Out-Null
    Write-Log "Base directory created"
} else {
    Write-Log "Base directory already exists"
}

# Create ATL headers directory
Write-Log "Creating ATL headers directory..."
$ATL_TARGET_DIR = Split-Path -Parent $ATL_TARGET
if (-not (Test-Path $ATL_TARGET_DIR)) {
    New-Item -ItemType Directory -Path $ATL_TARGET_DIR -Force | Out-Null
    Write-Log "ATL headers directory created"
} else {
    Write-Log "ATL headers directory already exists"
}

# Create symbolic link for ATL headers
Write-Log "Creating symbolic link for ATL headers..."
if (-not (Test-Path $ATL_TARGET)) {
    if (Test-Path $ATL_SOURCE) {
        try {
            cmd.exe /c mklink "$ATL_TARGET" "$ATL_SOURCE" 2>&1 | Out-Null
            Write-Log "ATL symbolic link created successfully"
        } catch {
            Write-Log "Warning: Could not create ATL symbolic link: $_"
        }
    } else {
        Write-Log "Warning: ATL source file not found at $ATL_SOURCE"
    }
} else {
    Write-Log "ATL symbolic link already exists"
}

# Configure Git
Write-Log "Configuring Git..."
git config --global core.autocrlf false
git config --global core.filemode false
git config --global core.longpaths true

# Clone Brave Browser repository
Write-Log "Cloning Brave Browser repository..."
Set-Location $BASE_DIR
if (-not (Test-Path "$BASE_DIR\README.md")) {
    try {
        Write-Log "Running: git clone https://github.com/brave/brave-browser.git ."
        git clone https://github.com/brave/brave-browser.git . 2>&1 | ForEach-Object { Write-Log $_ }
        Write-Log "Brave Browser repository cloned successfully"
    } catch {
        Write-Log "ERROR: Failed to clone Brave Browser repository: $_"
        throw $_
    }
} else {
    Write-Log "Brave Browser repository already exists"
}

# Checkout specific release tag
Write-Log "Checking out release tag v1.84.132..."
Set-Location $BASE_DIR
try {
    git checkout v1.84.132 2>&1 | ForEach-Object { Write-Log $_ }
    Write-Log "Checked out v1.84.132 successfully"
} catch {
    Write-Log "ERROR: Failed to checkout v1.84.132: $_"
    throw $_
}

# Create src/brave directory
Write-Log "Creating src/brave directory..."
$BRAVE_DIR = "$BASE_DIR\src\brave"
if (-not (Test-Path $BRAVE_DIR)) {
    New-Item -ItemType Directory -Path $BRAVE_DIR -Force | Out-Null
    Write-Log "src/brave directory created"
} else {
    Write-Log "src/brave directory already exists"
}

# Clone brave-core repository
Write-Log "Cloning brave-core repository..."
if (-not (Test-Path "$BRAVE_DIR\README.md")) {
    try {
        Write-Log "Running: git clone https://github.com/brave/brave-core.git src\brave"
        git clone https://github.com/brave/brave-core.git "src\brave" 2>&1 | ForEach-Object { Write-Log $_ }
        Write-Log "brave-core repository cloned successfully"
    } catch {
        Write-Log "ERROR: Failed to clone brave-core repository: $_"
        throw $_
    }
} else {
    Write-Log "brave-core repository already exists"
}

# Checkout correct brave-core commit
Write-Log "Checking out brave-core commit 9d412ec0f22e810027b406bf670b58978576f735..."
Set-Location $BRAVE_DIR
try {
    git checkout 9d412ec0f22e810027b406bf670b58978576f735 2>&1 | ForEach-Object { Write-Log $_ }
    Write-Log "Checked out correct brave-core commit"
} catch {
    Write-Log "ERROR: Failed to checkout brave-core commit: $_"
    throw $_
}

# Run npm install
Write-Log "Running npm install (this may take several minutes)..."
Set-Location $BRAVE_DIR
try {
    npm install 2>&1 | ForEach-Object { Write-Log $_ }
    if ($LASTEXITCODE -ne 0) {
        throw "npm install failed with exit code $LASTEXITCODE"
    }
    Write-Log "npm install completed successfully"
} catch {
    Write-Log "ERROR: npm install failed: $_"
    throw $_
}

# Initialize build environment
Write-Log "Initializing build environment (this may take 15-30 minutes)..."
Write-Log "This will download Chromium source and dependencies..."
Set-Location $BRAVE_DIR
try {
    npm run init 2>&1 | ForEach-Object { Write-Log $_ }
    if ($LASTEXITCODE -ne 0) {
        throw "npm run init failed with exit code $LASTEXITCODE"
    }
    Write-Log "Build environment initialized successfully"
} catch {
    Write-Log "ERROR: Build initialization failed: $_"
    throw $_
}

# Build Brave Browser
Write-Log "Building Brave Browser (this may take 1-3 hours depending on hardware)..."
Write-Log "CPU-intensive compilation process starting..."
Set-Location $BRAVE_DIR
try {
    npm run build 2>&1 | ForEach-Object { Write-Log $_ }
    if ($LASTEXITCODE -ne 0) {
        throw "npm run build failed with exit code $LASTEXITCODE"
    }
    Write-Log "Brave Browser build completed successfully"
} catch {
    Write-Log "ERROR: Build failed: $_"
    throw $_
}

# Check if build was successful
Write-Log "Verifying build output..."
$BRAVE_EXE = "$BASE_DIR\src\out\Component\brave.exe"
if (Test-Path $BRAVE_EXE) {
    $fileInfo = Get-Item $BRAVE_EXE
    Write-Log "=== BUILD SUCCEEDED ==="
    Write-Log "Brave Browser executable is located at: $BRAVE_EXE"
    Write-Log "File size: $([math]::Round($fileInfo.Length / 1MB, 2)) MB"
    Write-Log "Created: $($fileInfo.CreationTime)"
    Write-Log "========================"
    
    # Create desktop shortcut
    try {
        $WshShell = New-Object -ComObject WScript.Shell
        $Shortcut = $WshShell.CreateShortcut("$env:USERPROFILE\Desktop\Brave Browser.lnk")
        $Shortcut.TargetPath = $BRAVE_EXE
        $Shortcut.Save()
        Write-Log "Desktop shortcut created"
    } catch {
        Write-Log "Warning: Could not create desktop shortcut: $_"
    }
} else {
    Write-Log "=== BUILD FAILED ==="
    Write-Log "Brave Browser executable not found at expected location: $BRAVE_EXE"
    Write-Log "Please check the build logs for errors"
    Write-Log "===================="
    throw "Build failed - executable not found"
}

Write-Log "=== Brave Browser Build Process Complete ==="
Write-Log "Full build log available at: $LOG_FILE"