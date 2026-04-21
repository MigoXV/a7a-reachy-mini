#!/usr/bin/env bash
set -Eeuo pipefail

DEVICE="/dev/video0"
DURATION_SECONDS=15
WIDTH=1920
HEIGHT=1080
FPS=30
BITRATE_KBPS=2500
OUTPUT=""

usage() {
  cat <<'USAGE'
Usage:
  ./record-reachy-mini-h264.sh [options]

Options:
  -o, --output FILE       Output MP4 file. Default: reachy-mini-h264-YYYYmmdd-HHMMSS.mp4
  -d, --duration SECONDS  Recording duration in seconds. Default: 15
  --device DEVICE         V4L2 camera device. Default: /dev/video0
  --width PIXELS          Capture width. Default: 1920
  --height PIXELS         Capture height. Default: 1080
  --fps FPS               Output framerate. Default: 30
  --bitrate KBPS          H.264 bitrate for x264enc. Default: 2500
  -h, --help              Show this help

Example:
  ./record-reachy-mini-h264.sh
  ./record-reachy-mini-h264.sh --duration 30 --output demo.mp4
USAGE
}

log() {
  printf '[reachy-mini-record] %s\n' "$*"
}

die() {
  printf '[reachy-mini-record] ERROR: %s\n' "$*" >&2
  exit 1
}

is_positive_integer() {
  [[ "$1" =~ ^[1-9][0-9]*$ ]]
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -o|--output)
      [[ $# -ge 2 ]] || die "$1 requires a value"
      OUTPUT="$2"
      shift 2
      ;;
    -d|--duration)
      [[ $# -ge 2 ]] || die "$1 requires a value"
      DURATION_SECONDS="$2"
      shift 2
      ;;
    --device)
      [[ $# -ge 2 ]] || die "$1 requires a value"
      DEVICE="$2"
      shift 2
      ;;
    --width)
      [[ $# -ge 2 ]] || die "$1 requires a value"
      WIDTH="$2"
      shift 2
      ;;
    --height)
      [[ $# -ge 2 ]] || die "$1 requires a value"
      HEIGHT="$2"
      shift 2
      ;;
    --fps)
      [[ $# -ge 2 ]] || die "$1 requires a value"
      FPS="$2"
      shift 2
      ;;
    --bitrate)
      [[ $# -ge 2 ]] || die "$1 requires a value"
      BITRATE_KBPS="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "unknown option: $1"
      ;;
  esac
done

is_positive_integer "$DURATION_SECONDS" || die "--duration must be a positive integer"
is_positive_integer "$WIDTH" || die "--width must be a positive integer"
is_positive_integer "$HEIGHT" || die "--height must be a positive integer"
is_positive_integer "$FPS" || die "--fps must be a positive integer"
is_positive_integer "$BITRATE_KBPS" || die "--bitrate must be a positive integer"

[[ -e "$DEVICE" ]] || die "camera device was not found: $DEVICE"
command -v v4l2-ctl >/dev/null 2>&1 || die "v4l2-ctl is required"
command -v gst-launch-1.0 >/dev/null 2>&1 || die "gst-launch-1.0 is required"
command -v gst-inspect-1.0 >/dev/null 2>&1 || die "gst-inspect-1.0 is required"

for element in fdsrc jpegparse jpegdec videoconvert x264enc h264parse mp4mux filesink; do
  gst-inspect-1.0 "$element" >/dev/null 2>&1 || die "missing GStreamer element: $element"
done

if [[ -z "$OUTPUT" ]]; then
  OUTPUT="reachy-mini-h264-$(date +%Y%m%d-%H%M%S).mp4"
fi

FRAME_COUNT=$((DURATION_SECONDS * FPS))
TMP_LOG="$(mktemp)"
trap 'rm -f "$TMP_LOG"' EXIT

log "recording ${DURATION_SECONDS}s from $DEVICE to $OUTPUT"
log "capture: ${WIDTH}x${HEIGHT} MJPEG, output: H.264 ${FPS}fps"

v4l2-ctl \
  -d "$DEVICE" \
  --set-fmt-video="width=${WIDTH},height=${HEIGHT},pixelformat=MJPG" \
  --set-parm="$FPS" \
  --stream-mmap=3 \
  --stream-count="$FRAME_COUNT" \
  --stream-to=- \
  2>"$TMP_LOG" \
  | gst-launch-1.0 -q -e \
      fdsrc do-timestamp=true \
      ! "image/jpeg,width=${WIDTH},height=${HEIGHT},framerate=${FPS}/1" \
      ! jpegparse \
      ! jpegdec \
      ! videoconvert \
      ! "video/x-raw,format=I420,framerate=${FPS}/1" \
      ! x264enc speed-preset=ultrafast tune=zerolatency bitrate="$BITRATE_KBPS" key-int-max="$FPS" \
      ! h264parse \
      ! mp4mux faststart=true \
      ! filesink location="$OUTPUT"

if [[ -s "$TMP_LOG" ]]; then
  sed 's/^/[reachy-mini-record] v4l2: /' "$TMP_LOG"
fi

[[ -s "$OUTPUT" ]] || die "recording failed; output file is empty: $OUTPUT"
log "done: $OUTPUT"
