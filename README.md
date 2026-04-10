# FFmpeg Agent

A simple wrapper script that calls FFmpeg to trim video files based on pre-configured parameters.

> **Getting Started:** Read [**`ELI5.md`**](ELI5.md) first
> (Step-by-step instructions from FFmpeg installation to execution).

## Purpose
Use this when you want to quickly trim a portion of a video without GUI or complicated commands.

## Features
- Interactively accepts input file path, start time, and end time, then generates an output file in the same folder with `-Clip` suffix.
- Video and audio encoders, as well as detailed ffmpeg options, can be modified in [`Config.ini`](Config.ini).

## Prerequisites
- Windows environment (batch file `FFmpegAgent.bat` assumed).
- `ffmpeg` is registered in PATH, or you can run `ffmpeg` from the command prompt.
- If using hardware encoders (e.g., `h264_nvenc`), ensure compatible GPU and drivers are available.

## How to Use

1. Double-click `FFmpegAgent.bat` or run it from command prompt.
2. Follow the prompt and enter the input file path (even long paths work if enclosed in quotes).
3. Enter the start and end times for trimming (see Time Format section below).
4. An output file with the name `original-filename-fromHH-fromMM-fromSS-toHH-toMM-toSS` is created in the same folder.

Example execution (command prompt):

```text
FFmpegAgent.bat
```

Example FFmpeg command executed internally (using default [`Config.ini`](Config.ini) values):

```text
ffmpeg -ss 00:01:00 -to 00:02:00 -i "input.mp4" -c:v h264_nvenc -pix_fmt yuv420p -color_range tv -aspect:v 16:9 -r:v 60 -cq 23 -spatial-aq 1 -b_ref_mode 1 -multipass 1 -c:a aac -b:a 128k -ar 48k -hide_banner -movflags +faststart "input-Clip.mp4"
```

## Time Format
- Conforms to FFmpeg time duration syntax: `hh:mm:ss[.xxx]` or `mm:ss`, etc.
- Examples: `00:01:23`, `1:23`, `00:00:10.500`

## [`Config.ini`](Config.ini) Description

The following are keys in the existing [`Config.ini`](Config.ini) and their brief explanations (see the actual file for default values).

- `video_encoder` : Video encoder (e.g., `h264_nvenc`, `libx264`). Check available encoders with `ffmpeg -encoders` or `ffmpeg -h encoder=<name>`.
- `audio_encoder` : Audio encoder (e.g., `aac`, `libmp3lame`).
- `video_options` : Additional options for video encoder (e.g., `-cq 23 -spatial-aq 1 -multipass 1`).
- `audio_options` : Audio encoder options (e.g., `-b:a 128k -ar 48k`).
- `framerate` : Output frame rate (e.g., `60`).
- `aspect` : Aspect ratio (e.g., `16:9`). Internally passed as `-aspect:v`.
- `color_fmt` : Output pixel format (e.g., `yuv420p`).
- `color_range` : Color range (e.g., `tv` or `pc`).
- `option` : General-purpose options (e.g., `-hide_banner -movflags +faststart`).

After changing settings, re-run `FFmpegAgent.bat` to verify the new settings are applied.

## Tips and Notes
- By default, fast seek (key-frame aligned) is used. If you need frame-accurate trimming, consider specifying `-ss` and `-to` after `-i` instead (note: video file loading may be slower in this case).
- Output filename is in the same directory as the original, with `-fromHH-fromMM-fromSS-toHH-toMM-toSS` appended. Be careful about overwrites.
- By default, NVENC H.264 (`h264_nvenc`) encoder is used. Check GPU compatibility. Switching to software encoding (e.g., `libx264`) may resolve issues.

## Troubleshooting
- FFmpeg not found: Run `ffmpeg -version` from command prompt to verify. If not found, visit https://ffmpeg.org/, obtain the executable, and add it to PATH.
- Specified encoder is invalid: Check the list with `ffmpeg -encoders` and change `video_encoder` in [`Config.ini`](Config.ini).
- Output file not created / Access denied: Verify you have write permissions in the output folder. Delete or rename the file if it already exists.
