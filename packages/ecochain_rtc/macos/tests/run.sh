#!/bin/bash
# Checks the movie writer without an app: sound mix, timing, and a file that
# stays playable when the process is killed. Needs Xcode and FFmpeg.
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
src=../ecochain_rtc/Sources/ecochain_rtc
swiftc -suppress-warnings -O -o "$work/movie" $src/AudioMixer.swift $src/MovieWriter.swift main.swift

fail() { echo "FAIL: $1"; exit 1; }
# Mean level in dB of one frequency, between two times.
level() {
  ffmpeg -hide_banner -nostats -ss "$3" -to "$4" -i "$1" -vn \
    -af "bandpass=f=$2:width_type=h:w=60,bandpass=f=$2:width_type=h:w=60,volumedetect" -f null - 2>&1 |
    sed -n 's/.*mean_volume: \(-*[0-9]*\).*/\1/p'
}
duration() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }

"$work/movie" "$work/killed.mp4" 60 & pid=$!
"$work/movie" "$work/whole.mp4" 6
sleep 7
kill -9 $pid; wait $pid 2>/dev/null || true

echo "whole: $(duration "$work/whole.mp4") s, killed at 13 s: $(duration "$work/killed.mp4") s"
ffmpeg -v error -xerror -i "$work/whole.mp4" -fps_mode passthrough -f null - || fail "whole file does not decode"
ffmpeg -v error -i "$work/killed.mp4" -fps_mode passthrough -f null - || fail "killed file does not decode"
[ "$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$work/whole.mp4" | wc -l)" -eq 1 ] || fail "one audio track expected"
awk "BEGIN{exit !($(duration "$work/whole.mp4") > 5.8 && $(duration "$work/whole.mp4") < 6.3)}" || fail "length"
awk "BEGIN{exit !($(duration "$work/killed.mp4") > 6)}" || fail "killed file is too short"
for range in "0.5 1.8" "2.2 3.8" "4.3 5.8"; do
  echo "$range: meeting $(level "$work/whole.mp4" 440 $range) dB, microphone $(level "$work/whole.mp4" 1500 $range) dB"
  [ "$(level "$work/whole.mp4" 440 $range)" -gt -25 ] || fail "meeting sound missing"
done
[ "$(level "$work/whole.mp4" 1500 2.2 3.8)" -gt -25 ] || fail "microphone missing"
[ "$(level "$work/whole.mp4" 1500 4.3 5.8)" -lt -45 ] || fail "microphone after mute"
echo OK
