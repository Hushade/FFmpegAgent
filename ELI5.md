# FFmpegAgent Setup Guide

This guide explains step-by-step how to install FFmpeg and run FFmpegAgent, tailored for users who are not very experienced with computers.

## Setup Steps

### Step ①: Install FFmpeg (One-time only)

#### Check if FFmpeg is already installed
- Open command prompt and run:
  ```cmd
  ffmpeg -version
  ```
- If version information is displayed → Skip to "Step ②".
- If "ffmpeg not found" is displayed → Follow the installation steps below.

#### Install FFmpeg (using Winget)
- Open command prompt as administrator.
- Run the following command:
  ```cmd
  winget install ffmpeg
  ```
- After installation completes, restart command prompt and verify with `ffmpeg -version`.

### Step ②: Double-click FFmpegAgent

- Open File Explorer and double-click `FFmpegAgent.bat` to run it.
- A command prompt window will open.

### Step ③: Drag and drop the file to trim

- The screen displays "Input file path> ".
- In File Explorer, drag and drop the video file you want to trim (e.g., `myGOATclip.mp4`) into the command prompt window.
- The file path will be automatically entered; press Enter.

### Step ④: Enter start time

- The screen displays "Video clip start time (MM:SS)> ".
- Enter the time at which you want the trim to begin.
  - Examples: `01:23` (starting from 1 minute 23 seconds), `03:10.500` (from 3 minutes 10.5 seconds)
- Press Enter.

### Step ⑤: Enter end time

- The screen displays "Video clip end time (MM:SS)> ".
- Enter the time at which you want the trim to end (must be after the start time).
- Press Enter.

### Step ⑥: Wait for processing to complete

- FFmpeg processes the video. The window shows the progress.
- Wait until processing is complete (may take several seconds to minutes depending on file size and video length).
- After completion, the command prompt window closes automatically (or press Enter).

### Step ⑦: Verify the output file

- A file named `original-filename-XX-XX-XX-XX` is created in the same folder as the original.
  - Example: `video.mp4` → `video-01-23-02-45-mp4`
- Play the new file to verify it was trimmed correctly.

## Common Troubleshooting
- FFmpeg still says "not found" even after installation → Restart command prompt and verify again with `ffmpeg -version`.
- File not found error → Copy and paste the file path from File Explorer and try again.
- `File '~~~-XX-XX-XX-XX.mp4' already exists. Overwrite? [y/N]` appears → This happens when an output file with the same name already exists. It's asking if you want to overwrite. Press `y` to continue and overwrite, or `n` to cancel.

Note:
- To change settings, edit [`Config.ini`](Config.ini).
- For highly precise trimming, refer to [`README.md`](README.md).
