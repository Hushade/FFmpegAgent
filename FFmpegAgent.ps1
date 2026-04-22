#Requires -Version 5.0

<#
.SYNOPSIS
    Video clip extraction tool using FFmpeg with GPU acceleration support.

.DESCRIPTION
    FFmpegAgent extracts a segment from a video file using FFmpeg, with support for
    custom encoding options, GPU acceleration (NVIDIA), and automatic creation time
    synchronization between source and output files.

.PARAMETER InputPath
    Path to the source video file. If not provided, the user will be prompted to enter it.

.EXAMPLE
    .\FFmpegAgent.ps1 "C:\Videos\sample.mp4"

.EXAMPLE
    .\FFmpegAgent.ps1
    # Script will prompt for input file path

.NOTES
    Requires ffmpeg to be installed and available in PATH.
    Configuration is loaded from Config.ini in the script directory.
#>

param(
    [string]$InputPath = ""
)

# Set strict error handling
$ErrorActionPreference = 'Stop'

# ============================================================================
# FUNCTIONS
# ============================================================================

function Invoke-FfmpegCommand {
    <#
    .SYNOPSIS
        Executes an ffmpeg command and handles exit codes.
    #>
    param(
        [string]$Command
    )

    Write-Host "Executing command: $Command" -ForegroundColor Cyan
    Write-Host ""

    # Execute via cmd.exe to match batch behavior
    $result = cmd.exe /c $Command

    if ($LASTEXITCODE -ne 0) {
        throw "FFmpeg execution failed with exit code $LASTEXITCODE"
    }

    return $result
}

function Sync-FileCreationTime {
    <#
    .SYNOPSIS
        Synchronizes the creation time of destination file to match source file.
    #>
    param(
        [string]$SourcePath,
        [string]$DestinationPath
    )

    try {
        $sourceItem = Get-Item -LiteralPath $SourcePath -ErrorAction Stop
        $destItem = Get-Item -LiteralPath $DestinationPath -ErrorAction Stop

        $destItem.CreationTime = $sourceItem.CreationTime
        Write-Host "Creation time synchronized: $DestinationPath" -ForegroundColor Green
    }
    catch {
        Write-Warning "Failed to synchronize creation time: $_"
    }
}

function Import-IniFile {
    <#
    .SYNOPSIS
        Imports a simple INI file format (key=value pairs, ; for comments).
    #>
    param(
        [string]$Path
    )

    $config = @{}

    try {
        $content = Get-Content -LiteralPath $Path -ErrorAction Stop

        foreach ($line in $content) {
            # Skip empty lines and comments
            if ([string]::IsNullOrWhiteSpace($line) -or $line.TrimStart().StartsWith(";")) {
                continue
            }

            # Import key=value
            if ($line -match '^\s*([^=]+)=(.*)$') {
                $key = $matches[1].Trim()
                $value = $matches[2].Trim()
                $config[$key] = $value
            }
        }
    }
    catch {
        throw "Failed to Import config file '$Path': $_"
    }

    return $config
}

# ============================================================================
# INITIALIZATION
# ============================================================================

# Set working directory to script location
$scriptDir = Split-Path -Parent $PSCommandPath
Set-Location -Path $scriptDir

Write-Host "FFmpegAgent - Video Clip Extraction Tool" -ForegroundColor Yellow
Write-Host "Working directory: $scriptDir" -ForegroundColor Gray
Write-Host ""

# Validate Config.ini exists
$configPath = Join-Path -Path $scriptDir -ChildPath "Config.ini"
if (-not (Test-Path -LiteralPath $configPath)) {
    Write-Host "Error: Config.ini not found at: $configPath" -ForegroundColor Red
    exit 1
}

# Load configuration
Write-Host "Loading configuration from Config.ini..." -ForegroundColor Gray
$config = Import-IniFile -Path $configPath

# Validate ffmpeg is installed
$ffmpegCmd = Get-Command ffmpeg -ErrorAction SilentlyContinue
if (-not $ffmpegCmd) {
    Write-Host "Error: ffmpeg not found in PATH. Please install ffmpeg and ensure it's in your system PATH." -ForegroundColor Red
    exit 1
}

Write-Host "FFmpeg found: $($ffmpegCmd.Source)" -ForegroundColor Green
Write-Host ""

# ============================================================================
# INPUT FILE HANDLING
# ============================================================================

# Get input file path (from parameter or user prompt)
if ([string]::IsNullOrWhiteSpace($InputPath)) {
    $InputPath = Read-Host "Input file path"
}

# Remove surrounding quotes if present
$InputPath = $InputPath.Trim('"')

# Validate input file exists
if (-not (Test-Path -LiteralPath $InputPath)) {
    Write-Host "Error: Specified file not found: $InputPath" -ForegroundColor Red
    exit 1
}

# Get file information
$fileItem = Get-Item -LiteralPath $InputPath
$dirname = $fileItem.DirectoryName
$filename = $fileItem.Name
$base = $fileItem.BaseName
$ext = $fileItem.Extension

Write-Host "Input file: $filename" -ForegroundColor Green
Write-Host "Location: $dirname" -ForegroundColor Gray
Write-Host ""

# ============================================================================
# TIME INPUT & VALIDATION
# ============================================================================

$start = Read-Host "Video clip start time (MM:SS)"
if ([string]::IsNullOrWhiteSpace($start)) {
    Write-Host "Error: Start time not specified." -ForegroundColor Red
    exit 1
}

$end = Read-Host "Video clip end time (MM:SS)"
if ([string]::IsNullOrWhiteSpace($end)) {
    Write-Host "Error: End time not specified." -ForegroundColor Red
    exit 1
}

Write-Host "Clip duration: $start to $end" -ForegroundColor Cyan
Write-Host ""

# ============================================================================
# OUTPUT FILE CONSTRUCTION
# ============================================================================

# Replace colons with dashes for filename compatibility
$startClean = $start.Replace(':', '-')
$endClean = $end.Replace(':', '-')

$outputFile = "$base-$startClean-$endClean$ext"
$outputPath = Join-Path -Path $dirname -ChildPath $outputFile

Write-Host "Output file: $outputFile" -ForegroundColor Cyan

# ============================================================================
# FFMPEG COMMAND CONSTRUCTION & EXECUTION
# ============================================================================

# Build ffmpeg command with all configuration parameters
# Quote file paths to handle spaces
$ffmpegCommand = @(
    'ffmpeg'
    '-ss', $start
    '-to', $end
    '-i', "`"$InputPath`""
    '-c:v', $config['video_encoder']
    '-pix_fmt', $config['color_fmt']
    '-color_range', $config['color_range']
    '-aspect:v', $config['aspect']
    '-r:v', $config['framerate']
    $config['video_options'] -split '\s+' | ForEach-Object { $_ }
    '-c:a', $config['audio_encoder']
    $config['audio_options'] -split '\s+' | ForEach-Object { $_ }
    $config['option'] -split '\s+' | ForEach-Object { $_ }
    "`"$outputPath`""
) -join ' '

# Execute ffmpeg
try {
    Invoke-FfmpegCommand -Command $ffmpegCommand
}
catch {
    Write-Host "Error: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# ============================================================================
# POST-PROCESSING
# ============================================================================

# Sync creation time from source to output
if (Test-Path -LiteralPath $outputPath) {
    Sync-FileCreationTime -SourcePath $InputPath -DestinationPath $outputPath
    Write-Host ""
    Write-Host "Video clip extraction completed successfully!" -ForegroundColor Green
}
else {
    Write-Host "Warning: Output file was not created." -ForegroundColor Yellow
}
