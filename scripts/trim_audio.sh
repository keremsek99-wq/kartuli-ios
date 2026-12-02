#!/usr/bin/env bash
# Cuts the silence the voice service leaves around each clip (about 0.25 s
# before and 1 s after), so a tap on a speaker button answers at once.
# Usage: scripts/trim_audio.sh [clip ...]   (default: every clip in Kartuli/Audio)
set -euo pipefail
cd "$(dirname "$0")/.."
clips=("$@")
[ ${#clips[@]} -gt 0 ] || clips=(Kartuli/Audio/*.mp3)
tmp="$(mktemp -d)"
for clip in "${clips[@]}"; do
  out="$tmp/$(basename "$clip")"
  ffmpeg -hide_banner -loglevel error -y -i "$clip" \
    -af "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.04,areverse,silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.12,areverse" \
    -ac 1 -ar 24000 -b:a 48k -codec:a libmp3lame "$out"
  mv "$out" "$clip"
done
echo "trimmed ${#clips[@]} clips"
