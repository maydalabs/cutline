#!/bin/bash
set -eu -o pipefail
umask 077
cd "$(dirname "$0")"
if [[ ${1:-} != --local-worker ]]; then
  df -k "$HOME" | tail -1
  python3 -B - "$@" <<'PYENV'
import sys, tempfile, subprocess
with tempfile.TemporaryDirectory(dir=".",prefix=".render-") as work:
    subprocess.run(["bash", "render.sh", "--local-worker", work, *sys.argv[1:]], check=True)
PYENV
  exit
fi
work="$2"
shift 2
swiftc -O -module-cache-path "$work/modules" Spot.swift -o "$work/spot"
in=(-hide_banner -loglevel error -f rawvideo -pix_fmt bgra -video_size 960x540 -r 24 -i -)
test -s ../site/assets/kite.png || { echo 'Missing product artwork'; exit 2; }
if [[ ${1:-} = check ]]; then
  for part in 3-29 3-24 3-29b 3-24b 5-29 5-24; do "$work/spot" "$part"; done | python3 -B verify.py --source
  exit
fi
if [[ ${1:-} = preview ]]; then
  "$work/spot" 1:0:22:49:67 2:0:21:50:64 3-24:0:28:39:68 4:0:20:48:67 5-24:0:23:51:71 | ffmpeg "${in[@]}" -vf 'scale=320:180,tile=4x5' -frames:v 1 -q:v 2 -y preview.jpg
  exit
fi
for id in 1 2 3-29 3-24 3-29b 3-24b 4 5-29 5-24; do
  echo "$id"
  "$work/spot" "$id" | ffmpeg "${in[@]}" -map_metadata -1 -an -vf 'scale=in_range=pc:out_range=tv:out_color_matrix=bt709,format=yuv420p' -colorspace bt709 -color_trc bt709 -color_primaries bt709 -c:v libx264 -bf 0 -g 72 -keyint_min 72 -sc_threshold 0 -threads 2 -preset fast -crf 19 -movflags +faststart -n "$id.mp4"
done
# Compare all variants as decoded by ffmpeg. Samples are centered on both caption cues.
for sample in 1:1.04 2:1.50 4:1.25 3-29:0.96 3-29:2.12 5-29:1.66 3-24b:0.96 3-24b:2.12 5-24:1.66 3-24:0.96 3-24:2.12 3-29b:0.96; do
  ffmpeg -hide_banner -v error -ss "${sample#*:}" -i "${sample%:*}.mp4" -frames:v 1 -vf 'scale=416:234' -f rawvideo -pix_fmt rgb24 -
done | ffmpeg -hide_banner -v error -f rawvideo -pix_fmt rgb24 -video_size 416x234 -i - -vf 'tile=3x4' -q:v 2 -frames:v 1 -n contact.jpg
