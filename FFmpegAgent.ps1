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

function ConvertFrom-TimeFormat {
    <#
    .SYNOPSIS
        Converts FFmpeg time format to normalized time components.
    .DESCRIPTION
        Parses and normalizes FFmpeg time formats:
        - [-][HH:]MM:SS[.m...]
        - [-]S+[.m...][s|ms|us]
        
        Returns a hashtable with normalized time components.
    #>
    param(
        [string]$TimeString
    )

    if ([string]::IsNullOrWhiteSpace($TimeString)) {
        throw "Time string cannot be empty"
    }

    $TimeString = $TimeString.Trim()
    $originalInput = $TimeString

    # Handle negative time (for seeking before start)
    $isNegative = $false
    if ($TimeString.StartsWith('-')) {
        $isNegative = $true
        $TimeString = $TimeString.Substring(1)
    }

    # Check if it's in seconds format (S+[.m...][s|ms|us])
    if ($TimeString -match '^(\d+(?:\.\d+)?)(s|ms|us)?$') {
        $seconds = [double]$matches[1]
        $unit = $matches[2]
        
        # Convert to seconds if unit specified
        if ($unit -eq 'ms') {
            $seconds = $seconds / 1000.0
        }
        elseif ($unit -eq 'us') {
            $seconds = $seconds / 1000000.0
        }
        
        # Convert to HH:MM:SS.mmm format
        $hours = [math]::Floor($seconds / 3600)
        $minutes = [math]::Floor(($seconds % 3600) / 60)
        $secs = [math]::Floor($seconds % 60)
        $millis = [math]::Round(($seconds - [math]::Floor($seconds)) * 1000)
        
        return @{
            IsValid = $true
            IsNegative = $isNegative
            Hours = $hours
            Minutes = $minutes
            Seconds = $secs
            Milliseconds = $millis
            OriginalInput = $originalInput
        }
    }

    # Check if it's in [HH:]MM:SS[.m...] format
    if ($TimeString -match '^(?:(\d+):)?(\d{1,2}):(\d{1,2})(?:\.(\d+))?$') {
        $hours = 0
        $minutes = 0
        $seconds = 0
        $millis = 0

        if ($null -ne $matches[1]) {
            # HH:MM:SS[.m...] format
            $hours = [int]$matches[1]
            $minutes = [int]$matches[2]
            $seconds = [int]$matches[3]
            if ($null -ne $matches[4]) {
                $millis = [int]($matches[4].PadRight(3, '0').Substring(0, 3))
            }
        }
        else {
            # MM:SS[.m...] format
            $minutes = [int]$matches[2]
            $seconds = [int]$matches[3]
            if ($null -ne $matches[4]) {
                $millis = [int]($matches[4].PadRight(3, '0').Substring(0, 3))
            }
        }

        # Validate ranges
        if ($minutes -gt 59 -or $seconds -gt 59) {
            throw "Invalid time format: minutes and seconds must be 0-59. Input: $originalInput"
        }

        return @{
            IsValid = $true
            IsNegative = $isNegative
            Hours = $hours
            Minutes = $minutes
            Seconds = $seconds
            Milliseconds = $millis
            OriginalInput = $originalInput
        }
    }

    throw "Invalid time format. Use HH:MM:SS, MM:SS, or seconds (e.g., 90, 90.5, 90s). Input: $originalInput"
}

function Get-NormalizedTimeForFilename {
    <#
    .SYNOPSIS
        Converts time components to filename-safe format, omitting unpadded parts.
    #>
    param(
        [hashtable]$TimeInfo
    )

    $parts = @()

    # Only include hours if > 0
    if ($TimeInfo.Hours -gt 0) {
        $parts += "{0:D2}" -f $TimeInfo.Hours
    }

    # Minutes always included (padded to 2 digits)
    $parts += "{0:D2}" -f $TimeInfo.Minutes

    # Seconds always included (padded to 2 digits)
    $parts += "{0:D2}" -f $TimeInfo.Seconds

    # Milliseconds only if > 0
    if ($TimeInfo.Milliseconds -gt 0) {
        $parts += "{0:D3}" -f $TimeInfo.Milliseconds
    }

    return $parts -join '-'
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

$start = Read-Host "Video clip start time (e.g., MM:SS, HH:MM:SS, 90s, 90.5)"
if ([string]::IsNullOrWhiteSpace($start)) {
    Write-Host "Error: Start time not specified." -ForegroundColor Red
    exit 1
}

$end = Read-Host "Video clip end time (e.g., MM:SS, HH:MM:SS, 90s, 90.5)"
if ([string]::IsNullOrWhiteSpace($end)) {
    Write-Host "Error: End time not specified." -ForegroundColor Red
    exit 1
}

# Validate and parse time format
try {
    $startTime = ConvertFrom-TimeFormat -TimeString $start
    $endTime = ConvertFrom-TimeFormat -TimeString $end
}
catch {
    Write-Host "Error: $_" -ForegroundColor Red
    exit 1
}

# Build display string for user
$displayStart = $startTime.OriginalInput
$displayEnd = $endTime.OriginalInput

Write-Host "Clip duration: $displayStart to $displayEnd" -ForegroundColor Cyan
Write-Host ""

# ============================================================================
# OUTPUT FILE CONSTRUCTION
# ============================================================================

# Generate filename-safe time strings (omit unpadded parts, sanitize periods)
$startClean = Get-NormalizedTimeForFilename -TimeInfo $startTime
$endClean = Get-NormalizedTimeForFilename -TimeInfo $endTime

$outputFile = "$base-$startClean-$endClean$ext"
$outputPath = Join-Path -Path $dirname -ChildPath $outputFile

Write-Host "Output file: $outputFile" -ForegroundColor Cyan

# ============================================================================
# FFMPEG COMMAND CONSTRUCTION & EXECUTION
# ============================================================================

# Build ffmpeg command with all configuration parameters
# Quote file paths to handle spaces
# Use original input format for FFmpeg (it accepts various time formats)
$ffmpegCommand = @(
    'ffmpeg'
    '-ss', $displayStart
    '-to', $displayEnd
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
