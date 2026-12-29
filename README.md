# Cutline

### One line changed. Why render the whole video again?

An independent product engineering study for Vivideo by Mehmet Emin Mayda, MaydaLabs. KITE, the campaign brief and all credit and time estimates are fictional.

[Watch the walkthrough and try the editor](https://maydalabs.github.io/cutline/) · [Inspect the queue](site/engine.mjs) · [Review the tests](site/tests/)

[![Cutline walkthrough. The price of a KITE 12-pack changes from $29 to $24.](docs/assets/poster.jpg)](https://maydalabs.github.io/cutline/)

## Try it

Open `site/index.html` in a modern browser with H.264 and AAC support. The film has a 25-second English narration and optional closed captions. The ad has 15 seconds of motion, music and captioned speech. Playback and export run locally.

1. Leave the price change selected. Choose **Render changes**. Compare Original and Edited on the $29 and $24 offer cards.
2. Select scene 03 to hear the revised line. Pause and toggle the cuts to inspect a caption at the same time. Use **Play full ad** to start at the beginning.
3. Download the edited MP4, test the late export, then save the JSON comparison for the job history and full scene hashes.
4. Change just the tagline. Scene 5 now stays intact. Change both fields to see the two inputs share the same downstream work. Reset while the queue runs to discard that attempt.

## What is real

The video is assembled in the browser from prepared media. The four combinations share a bank of nine encoded scenes, four audio mixes and four matching MP4 headers. Each scene starts on a keyframe. Each recipe selects one header, five AVC sample groups and one audio track. The browser makes a playable Blob and compares every encoded scene byte against the original. The JSON includes SHA-256 hashes calculated when packaging the media.

The queue and credit model are simulations. Voice and music were generated in advance with Sound, then mixed locally. There are no live generation, cloud or billing calls. The five clean source clips are a modeling assumption. For the price change the exported video actually reuses three complete encoded scenes, replaces two prepared composites and selects the matching full audio track. The tagline change alone replaces one composition. See [the scheduling model](site/ENGINE.md) for the pricing assumptions and limits.

## Verify and build

- Run `node --test site/tests/*.test.mjs` from this folder with Node 22 and ffprobe. The engine suite alone has no outside dependencies. The media suite checks digests, packet offsets, sync, keyframes, scene reuse and decoded frame counts.
- Run `python3 -B build.py` to recreate `site/index.html` and the portable `site/Cutline.html` from the included sources and media. The build also copies the relative-asset page to `docs/` for GitHub Pages. No package installation or server is required.
- `site/template.html`, `site/style.css`, `site/app.js` and `site/engine.mjs` contain the UI, MP4 assembly, comparison and revision logic. The media library is data. The template is a build input.
- [Manrope](site/assets/Manrope-license.txt) is distributed under the SIL Open Font License. The logo, can, sets, typography motion and editing interface were drawn or programmed for this study.

## Recreate the graphics

Optional, in a fresh unpacked copy on macOS with Swift, FFmpeg including libx264, ffprobe and Python 3. The final AAC mixes and transparent can artwork are included. For the artwork source, run `swift art/Can.swift` from this folder. See the [scene](spot/README.md) and [walkthrough](film/README.md) notes for the two renderers. The latter describes the silent intermediate. The finished page uses the narrated version.

```sh
bash spot/render.sh
python3 -B spot/verify.py
bash spot/render.sh check
bash film/render.sh
ffmpeg -y -i film/film.mp4 -i audio/guide.m4a -map 0:v:0 -map 1:a:0 -map_metadata -1 -c copy -movflags +faststart -metadata title="Cutline | One Line Changed. Why Render the Whole Video Again?" -metadata artist="Mehmet Emin Mayda" site/assets/Cutline.mp4
python3 -B make_media.py
python3 -B build.py
node --test site/tests/*.test.mjs
```

`make_media.py` uses FFmpeg stream copy, groups media samples into reusable sections and rewrites MP4 chunk offsets. It expects the specific small two-track files produced here. It rejects incompatible layouts and is not a general muxer. Arbitrary text lengths, burned-in prices, variable shot durations and untrusted uploads would need additional handling.
