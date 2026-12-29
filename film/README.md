# Cutline

**One Line Changed. Why Render the Whole Video Again?**

A silent 25-second motion design study by Mehmet Emin Mayda · MaydaLabs. The KITE 12-pack and the 100 versus 12 credit example are fictional. Both estimates include export. These are illustrative costs and timings, independent of any vendor’s pricing or performance.

## Playback

Use `film.mp4` with the optional English description track `film.vtt` and cover `poster.jpg`. The film runs at 30 fps in 1920 × 1080 H.264 with a BT.709 color matrix. The sheet `contact.jpg` contains twelve frames from the finished file.

## Story

| Time | Action |
| --- | --- |
| 0–3.3 s | The 12-pack price changes from $29 to $24. |
| 3.3–6 s | A 15-second ad contains five three-second clips. |
| 6–11.3 s | Keep all five source clips. Rebuild the voiceover and captions for scene 3 and the price graphic for scene 5. |
| 11.3–14 s | Recompose those two scenes, then export the full ad. |
| 14–17.4 s | Compare fictional credit costs. |
| 17.4–22.1 s | The delayed $29 result arrives and gets blocked. The approved $24 export stays current. |
| 22.1–25 s | Try the edit. |

## Reproduce on macOS

Use Swift with Core Graphics, ImageIO and Core Text, the system Helvetica Neue and Menlo fonts, and FFmpeg with libx264. No network or video generation service is used. All graphics are generated in code except the original KITE product art. Images illustrating the timeline are drawn in the film renderer.

Work from a clean directory containing `Film.swift` and `render.sh`. The default KITE asset is `../site/assets/kite.png` relative to this folder. Set `KITE_ASSET` to an absolute PNG path if the layout differs.

- `bash render.sh preview` creates a layout proof, including placeholder art if the PNG is missing.
- `bash render.sh` requires the product art. It streams raw frames directly to FFmpeg and creates the film, cover and contact sheet. Existing final media will be preserved.
- The English description track is written by hand. Copy `film.vtt` alongside the video.

The compiler uses a temporary directory inside this folder. The renderer cleans it up on exit.
