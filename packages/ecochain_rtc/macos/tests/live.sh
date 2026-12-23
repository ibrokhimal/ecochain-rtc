#!/bin/bash
# Records a real window for 9 s: moving, resized, then minimised, with a quiet
# tone. Shows the window. The terminal needs the Screen Recording permission.
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
src=../ecochain_rtc/Sources/ecochain_rtc
# WebRTC is replaced by stubs in live/main.swift: there is no microphone here.
sed -e '/^import WebRTC/d' -e '/^import flutter_webrtc/d' $src/LocalRecorder.swift > "$work/LocalRecorder.swift"
swiftc -suppress-warnings -o "$work/live" $src/AudioMixer.swift $src/MovieWriter.swift "$work/LocalRecorder.swift" live/main.swift
result=$("$work/live" "$work/out.mp4")
[ "$result" = "stopped: ok" ] || { echo "FAIL: $result"; exit 1; }
length=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$work/out.mp4")
awk "BEGIN{exit !($length > 8.5 && $length < 11)}" || { echo "FAIL: length $length"; exit 1; }
level=$(ffmpeg -hide_banner -nostats -ss 6 -to 8 -i "$work/out.mp4" -vn -af volumedetect -f null - 2>&1 | sed -n 's/.*mean_volume: \(-*[0-9]*\).*/\1/p')
[ "$level" -gt -45 ] || { echo "FAIL: no sound while minimised ($level dB)"; exit 1; }
echo OK
