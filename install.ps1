$ErrorActionPreference = "Stop"

$NexaRepo = if ($env:NEXA_REPO) { $env:NEXA_REPO } else { "meypanhawath/nexa-cli" }
$NexaVersion = if ($env:NEXA_VERSION) { $env:NEXA_VERSION } else { "latest" }
$NexaInstallDir = if ($env:NEXA_INSTALL_DIR) { $env:NEXA_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA "nexa" }
$NexaBinDir = if ($env:NEXA_BIN_DIR) { $env:NEXA_BIN_DIR } else { Join-Path $NexaInstallDir "bin" }
$NexaLocalDist = if ($env:NEXA_LOCAL_DIST) { $env:NEXA_LOCAL_DIST } else { "" }

function Write-Log($Message) {
  Write-Host "  ■ $Message"
}

function Find-Uv {
  $cmd = Get-Command uv -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  $candidates = @(
    (Join-Path $env:USERPROFILE ".local\bin\uv.exe"),
    (Join-Path $env:USERPROFILE ".cargo\bin\uv.exe")
  )
  foreach ($c in $candidates) {
    if (Test-Path $c) { return $c }
  }
  return $null
}

Write-Host ""
Write-Log "Installing Nexa CLI ($NexaRepo · $NexaVersion)"

# 1. Ensure uv is installed
$UvBin = Find-Uv
if ($UvBin) {
  Write-Log "Found uv at $UvBin (skipping uv install)"
} else {
  Write-Log "Installing uv (Python package & runtime manager)..."
  Invoke-RestMethod https://astral.sh/uv/install.ps1 | Invoke-Expression
  $UvBin = Find-Uv
  if (-not $UvBin) {
    throw "uv installed but could not be found in PATH or ~/.local/bin."
  }
  Write-Log "Installed uv at $UvBin"
}

# 2. Download wheels + SHA256SUMS.txt
$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("nexa-install-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TmpDir | Out-Null

try {
  if ($NexaLocalDist) {
    Write-Log "Using local release directory: $NexaLocalDist"
    Copy-Item (Join-Path $NexaLocalDist "SHA256SUMS.txt") $TmpDir
    Copy-Item (Join-Path $NexaLocalDist "*.whl") $TmpDir
  } else {
    $BaseUrl = if ($NexaVersion -eq "latest") {
      "https://github.com/$NexaRepo/releases/latest/download"
    } else {
      "https://github.com/$NexaRepo/releases/download/$NexaVersion"
    }

    Write-Log "Downloading release manifest..."
    $ManifestPath = Join-Path $TmpDir "SHA256SUMS.txt"
    Invoke-WebRequest -Uri "$BaseUrl/SHA256SUMS.txt" -OutFile $ManifestPath -UseBasicParsing

    foreach ($line in (Get-Content $ManifestPath)) {
      $trimmed = $line.Trim()
      if (-not $trimmed) { continue }
      $parts = $trimmed -split "\s+", 2
      if ($parts.Count -lt 2) { continue }
      $expectedHash = $parts[0].ToLowerInvariant()
      $fileName = $parts[1].TrimStart("*")
      $destPath = Join-Path $TmpDir $fileName

      Write-Log "Downloading $fileName..."
      Invoke-WebRequest -Uri "$BaseUrl/$fileName" -OutFile $destPath -UseBasicParsing

      $actualHash = (Get-FileHash -Path $destPath -Algorithm SHA256).Hash.ToLowerInvariant()
      if ($actualHash -ne $expectedHash) {
        throw "SHA-256 checksum mismatch for $fileName"
      }
    }
    Write-Log "Verified SHA-256 checksums."
  }

  # 3. Create isolated Python 3.12 virtualenv
  New-Item -ItemType Directory -Force -Path (Join-Path $NexaInstallDir "data") | Out-Null
  New-Item -ItemType Directory -Force -Path (Join-Path $NexaInstallDir "storage") | Out-Null
  New-Item -ItemType Directory -Force -Path $NexaBinDir | Out-Null

  $VenvDir = Join-Path $NexaInstallDir ".venv"
  Write-Log "Setting up isolated Python 3.12 environment in $VenvDir..."
  & $UvBin venv --python 3.12 --clear $VenvDir | Out-Null

  $VenvPython = Join-Path $VenvDir "Scripts\python.exe"
  $Wheels = Get-ChildItem -Path $TmpDir -Filter "*.whl" | ForEach-Object { $_.FullName }
  Write-Log "Installing Nexa packages..."
  & $UvBin pip install --python $VenvPython @Wheels | Out-Null

  # 4. Install nexa.cmd launcher
  $LauncherPath = Join-Path $NexaBinDir "nexa.cmd"
  $VenvExe = Join-Path $VenvDir "Scripts\nexa.exe"
  $LauncherContent = "@echo off`r`nif not defined NEXA_HOME set `"NEXA_HOME=$NexaInstallDir`"`r`n`"$VenvExe`" %*`r`n"
  Set-Content -Path $LauncherPath -Value $LauncherContent -Encoding ASCII

  # 5. Add bin dir to user PATH if missing
  $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
  $PathEntries = if ($UserPath) { $UserPath -split ";" } else { @() }
  if ($PathEntries -notcontains $NexaBinDir) {
    $NewPath = if ($UserPath) { "$UserPath;$NexaBinDir" } else { $NexaBinDir }
    [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
    $env:Path = "$env:Path;$NexaBinDir"
    Write-Log "Added $NexaBinDir to your user PATH."
  }

  Write-Host ""
  Write-Log "Installed nexa -> $LauncherPath"
  Write-Log "Workspace directory: $NexaInstallDir"
  Write-Host ""
  Write-Host "  Run 'nexa' to start (first launch asks for your access token)."
  Write-Host "  If 'nexa' is not recognized yet, open a new PowerShell / Windows Terminal window."
  Write-Host ""
} finally {
  if (Test-Path $TmpDir) {
    Remove-Item -Recurse -Force $TmpDir
  }
}
