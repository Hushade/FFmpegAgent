# FFmpegAgent

A PowerShell wrapper script for efficient video clip extraction using FFmpeg with GPU acceleration support.

## Overview

FFmpegAgent simplifies the process of extracting segments from video files on Windows. It provides:

- **Easy-to-use interface** with interactive prompts or command-line arguments
- **GPU acceleration** using NVIDIA hardware (h264_nvenc encoder by default)
- **Configurable encoding** via `Config.ini` for custom video/audio settings
- **Automatic creation time sync** - output files inherit the source file's creation timestamp
- **Robust error handling** with helpful error messages

## Requirements

- **Windows PowerShell 5.0+** (or Windows PowerShell ISE)
- **FFmpeg** installed and available in system PATH
  - Download from: https://ffmpeg.org/download.html
  - Or via package managers (e.g., `choco install ffmpeg`)

## Installation & Setup

1. **Clone or download this repository** to your desired location
2. **Install FFmpeg:**
   - Download from [ffmpeg.org](https://ffmpeg.org/download.html)
   - Add FFmpeg `bin` directory to your system PATH
   - Verify installation: Open PowerShell and run `ffmpeg -version`
3. **Review `Config.ini`** to customize encoding settings (optional)

## Usage

### Via Command Line

```powershell
.\FFmpegAgent.ps1 "C:\Videos\sample.mp4"
```

The script will then prompt you for:
- **Video clip start time** (format: see Time Format Support below)
- **Video clip end time** (format: see Time Format Support below)

### Interactive Mode

```powershell
.\FFmpegAgent.ps1
```

You will be prompted for:
1. Input file path
2. Clip start time
3. Clip end time

### Example Session

```
FFmpegAgent - Video Clip Extraction Tool
Working directory: C:\Users\YourName\Desktop\FFmpegAgent
Loading configuration from Config.ini...
FFmpeg found: C:\ffmpeg\bin\ffmpeg.exe

Input file path: C:\Videos\movie.mp4
Input file: movie.mp4
Location: C:\Videos

Video clip start time (e.g., MM:SS, HH:MM:SS, 90s, 90.5): 00:30
Video clip end time (e.g., MM:SS, HH:MM:SS, 90s, 90.5): 01:45
Clip duration: 00:30 to 01:45

Output file: movie-00-30-01-45.mp4

Executing command: ffmpeg -ss 00:30 -to 01:45 -i "C:\Videos\movie.mp4" ...
[ffmpeg output...]

Creation time synchronized: C:\Videos\movie-00-30-01-45.mp4

Video clip extraction completed successfully!
```

## Output File Naming

Output files follow the naming convention:

```
{original_filename}-{start_time}-{end_time}{extension}
```

**Example:**
- Source: `vacation.mp4`
- Extracted from: `01:23` to `04:56`
- Output: `vacation-01-23-04-56.mp4`

### Time Format in Filenames

The script supports multiple time input formats. The filename will reflect the input format:

| Input Format | Example | Filename Output |
|-------------|---------|-----------------|
| MM:SS | `05:30` | `video-05-30.mp4` |
| HH:MM:SS | `01:05:30` | `video-01-05-30.mp4` |
| Seconds (numeric) | `330` | `video-330.mp4` |
| Seconds with decimal | `330.5` | `video-330-500.mp4` |
| Seconds with unit | `90s` | `video-90.mp4` |
| Milliseconds | `90ms` | `video-0-90.mp4` |
| With milliseconds | `05:30.500` | `video-05-30-500.mp4` |

**Key behaviors:**
- Hours are only included in filename if > 0
- Minutes and seconds are always padded to 2 digits
- Milliseconds are only included if > 0 (padded to 3 digits)
- Colons (`:`) and periods (`.`) are replaced with dashes (`-`) for filename compatibility

## Configuration

The `Config.ini` file controls encoding parameters. Key settings:

| Parameter | Default | Description |
|-----------|---------|-------------|
| `video_encoder` | `h264_nvenc` | Video codec (NVIDIA GPU encoding) |
| `audio_encoder` | `aac` | Audio codec |
| `video_options` | `-cq 23 -spatial-aq 1 -b_ref_mode 1 -multipass 1` | FFmpeg video encoder options |
| `audio_options` | `-b:a 128k -ar 48k` | FFmpeg audio encoder options |
| `framerate` | `60` | Output frame rate (fps) |
| `aspect` | `16:9` | Video aspect ratio |
| `color_fmt` | `yuv420p` | Pixel format |
| `color_range` | `tv` | Color range (tv = broadcast, pc = full) |
| `option` | `-hide_banner -movflags +faststart` | Additional FFmpeg options |

### Customization Examples

**For AMD/Intel GPU (H.265):**
```ini
video_encoder=hevc_amf
video_options=-rc cqp -qp_p 28
```

**For software encoding (no GPU):**
```ini
video_encoder=libx264
video_options=-crf 23 -preset medium
```

**For higher quality audio:**
```ini
audio_options=-b:a 256k -ar 48k
```

See `ffmpeg -h encoder=<ENCODER_NAME>` for full encoder-specific options.

## Features

### Automatic Creation Time Synchronization

The output file's creation timestamp is automatically set to match the source file's creation timestamp. This is useful for maintaining file metadata consistency.

### Error Handling

The script validates:
- ✓ Config.ini exists in the script directory
- ✓ FFmpeg is installed and in PATH
- ✓ Input file exists and is readable
- ✓ Start and end times are provided
- ✓ FFmpeg execution completes successfully

Error messages are color-coded and clearly indicate what went wrong.

### Flexible Time Format Support

The script accepts all FFmpeg time formats as defined in the [FFmpeg time duration syntax](https://ffmpeg.org/ffmpeg-utils.html#time-duration-syntax):

| Format | Example | Description |
|--------|---------|-------------|
| `MM:SS` | `05:30` | Minutes and seconds |
| `HH:MM:SS` | `01:05:30` | Hours, minutes, and seconds |
| `S+` | `330` | Total seconds (numeric) |
| `S+.m` | `330.5` | Seconds with decimal fraction |
| `S+s` | `90s` | Seconds with unit suffix |
| `S+ms` | `500ms` | Milliseconds |
| `S+us` | `500us` | Microseconds |

Negative times (e.g., `-5:00`) are supported for pre-roll seeking.

## Troubleshooting

### "ffmpeg not found in PATH"

**Solution:** Install FFmpeg and add it to your system PATH
```powershell
# Test if ffmpeg is accessible
ffmpeg -version

# If not found, update your system PATH in Environment Variables
# Environment Variables > Path > Add ffmpeg bin directory
```

### "Specified file not found"

**Solution:** Verify the file path is correct and the file exists
```powershell
# Check if file exists
Test-Path "C:\path\to\video.mp4"

# Use full absolute paths, not relative paths
```

### "Config.ini not found"

**Solution:** Ensure Config.ini is in the same directory as FFmpegAgent.ps1
```powershell
# Check script location
$PSCommandPath

# Config.ini should be in that same directory
```

### FFmpeg fails to encode

**Possible causes:**
- Source file format not supported
- GPU encoder unavailable (try software encoder in Config.ini)
- Insufficient disk space
- File permissions issue

**Solution:**
- Test FFmpeg directly: `ffmpeg -ss 00:00 -to 00:10 -i "input.mp4" -c:v h264_nvenc output.mp4`
- Check GPU availability: `ffmpeg -encoders | findstr "nvenc"`
- Switch to software encoder in Config.ini

### PowerShell Execution Policy

If you get an error like "cannot be loaded because running scripts is disabled":

```powershell
# Set execution policy for current user
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# Or run script with bypass (for this execution only)
powershell -ExecutionPolicy Bypass -File .\FFmpegAgent.ps1
```

## Migration Notes

This PowerShell version (`FFmpegAgent.ps1`) is a complete rewrite of the original batch file (`FFmpegAgent.bat`). Key improvements:

- **Better error handling** with meaningful error messages
- **Native PowerShell** INI parsing (no external utilities needed)
- **Improved path handling** for files with spaces or special characters
- **Inline creation time sync** (no subprocess overhead)
- **Structured code** with reusable functions
- **Built-in help** (`Get-Help .\FFmpegAgent.ps1`)

The batch version is retained for reference but all new usage should be with FFmpegAgent.ps1.

## License

See [LICENSE](LICENSE) file for details.

## Contributing

For issues, feature requests, or improvements, please refer to the project repository.
