# KITE | a 15-second test ad

KITE is fictional. These independently rendered shots are the selectable visual material in Cutline. Each contains 72 silent H.264 frames at 24 fps and 960 × 540. The 3-second boundaries are closed, with an IDR at the start, no B-frames, and matching decoder configuration and time base.

| Time | File | Visible content |
|---|---|---|
| 0–3 s | `1.mp4` | Opening macro and wordmark |
| 3–6 s | `2.mp4` | Sliced citrus and product |
| 6–9 s | `3-29.mp4` or `3-24.mp4` | Golden-hour caption, then the pack price |
| 9–12 s | `4.mp4` | Ice and bubbles |
| 12–15 s | `5-29.mp4` or `5-24.mp4` | Matching 12-pack offer |

The optional `3-29b.mp4` and `3-24b.mp4` variants use “Cold. Crisp. Citrus.” for the first caption. Both versions switch to the price at local frame 34, or 7.4167 seconds from the start of the ad. Join one file per row and match the two price suffixes. Sound is handled separately.

## Reproduce

Use macOS with Swift CoreGraphics, Core Text, FFmpeg with libx264, ffprobe and Python 3. Place the original transparent product artwork at `../site/assets/kite.png`. Run in a new output folder with the three source files below. No additional packages are needed.

- `bash render.sh` compiles `Spot.swift` and streams frames into FFmpeg. It also makes a contact sheet of the encoded shots. Existing MP4s and contact sheets are protected against overwriting.
- `python3 -B verify.py` checks each segment, packet times, IDR placement, decoder configuration and time base.
- `bash render.sh check` renders all six combinations for shots 3 and 5 into a streaming source-pixel test. It checks that the right cue changes at the right frame and that every pixel outside the relevant caption or price area stays identical across versions. This comparison happens before lossy encoding. Run each shot in its own process, as the encoder build does.
- `bash render.sh preview` outputs a motion contact sheet without encoding MP4s.

The fruit, water, ice, backgrounds, lettering and choreography are drawn locally. The demo uses prebuilt composites. It measures neither production rendering costs nor live generation times.
