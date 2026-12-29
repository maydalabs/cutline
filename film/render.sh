#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
umask 077
df -k "$HOME" | tail -1
scratch=$(mktemp -d './.cutline.XXXXXX')
trap 'rm -rf -- "$scratch"' EXIT
swiftc -module-cache-path "$scratch/modules" -O Film.swift -o "$scratch/film"
pipe=(-v error -nostdin -f rawvideo -video_size 1920x1080 -pix_fmt bgra -r 30 -i -)
times=(2.17 4.91 7.32 10.52 12.95 15.92 17.16 19.21 19.94 21.64 23.14 24.55)
if [[ "${1:-}" == peek ]]; then
    shift
    "$scratch/film" "$@" | ffmpeg "${pipe[@]}" -vf 'scale=800:450,tile=2x2' -frames:v 1 -q:v 2 -y peek.jpg
    exit
fi
if [[ "${1:-}" == preview ]]; then
    "$scratch/film" "${times[@]}" | ffmpeg "${pipe[@]}" -vf 'scale=512:288,tile=3x4' -frames:v 1 -q:v 2 -y preview.jpg
    exit
fi
"$scratch/film" 2.17 | ffmpeg "${pipe[@]}" -frames:v 1 -q:v 2 -n poster.jpg
"$scratch/film" | ffmpeg "${pipe[@]}" -vf 'scale=in_range=pc:out_range=tv:out_color_matrix=bt709,format=yuv420p' -c:v libx264 -preset fast -crf 17 -threads 3 -color_primaries bt709 -color_trc bt709 -colorspace bt709 -map_metadata -1 -metadata title='Cutline · One Line Changed. Why Render the Whole Video Again?' -metadata artist='Mehmet Emin Mayda · MaydaLabs' -movflags +faststart -n film.mp4
ffmpeg -v error -nostdin -i film.mp4 -vf "select='eq(n,65)+eq(n,147)+eq(n,220)+eq(n,316)+eq(n,389)+eq(n,478)+eq(n,515)+eq(n,576)+eq(n,598)+eq(n,649)+eq(n,694)+eq(n,737)',scale=512:288,tile=3x4" -frames:v 1 -q:v 2 -n contact.jpg
