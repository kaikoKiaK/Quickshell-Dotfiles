#!/bin/sh
# Microphone recording and speech-to-text helper for the AI chat window.
#
#   speech.sh record <raw-file>      record 16 kHz mono s16le PCM until killed
#   speech.sh transcribe <raw-file>  transcribe the raw file and print the text
#
# Requirements: ffmpeg, parec or arecord, and a speech-to-text engine.
# Recommended setup (Arch):
#   sudo pacman -S whisper-cpp
#   mkdir -p ~/.local/share/whisper
#   curl -L -o ~/.local/share/whisper/ggml-base.bin \
#       https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.bin
#
# Optional environment:
#   WHISPER_MODEL       Path to a whisper.cpp ggml model
#   WHISPER_MODEL_NAME  Model name for the openai-whisper fallback (default: base)

set -u

usage() {
    echo "usage: $0 {record|transcribe} <file>" >&2
    exit 64
}

[ "$#" -ge 2 ] || usage

mode="$1"
raw="$2"

case "$mode" in
record)
    if command -v parec >/dev/null 2>&1; then
        exec parec --format=s16le --rate=16000 --channels=1 --latency-msec=20 >"$raw"
    elif command -v arecord >/dev/null 2>&1; then
        exec arecord -q -f S16_LE -r 16000 -c 1 -t raw >"$raw"
    fi
    echo "No microphone recorder found. Install pipewire-pulse or alsa-utils." >&2
    exit 69
    ;;
transcribe)
    wav="${raw%.raw}.wav"
    cleanup() {
        rm -f "$raw" "$wav"
    }
    trap cleanup EXIT

    if [ ! -s "$raw" ]; then
        echo "No audio was recorded." >&2
        exit 65
    fi

    if ! command -v ffmpeg >/dev/null 2>&1; then
        echo "ffmpeg is required to convert the recording." >&2
        exit 69
    fi

    # whisper.cpp only accepts a 16-bit PCM WAV file.
    if ! ffmpeg -hide_banner -loglevel error -y \
        -f s16le -ar 16000 -ac 1 -i "$raw" -c:a pcm_s16le "$wav"; then
        echo "Failed to convert the recording." >&2
        exit 70
    fi

    model="${WHISPER_MODEL:-}"
    if [ -z "$model" ]; then
        for candidate in \
            "$HOME/.local/share/whisper/ggml-base.bin" \
            "$HOME/.local/share/whisper/ggml-base.en.bin" \
            "$HOME/.local/share/whisper/ggml-small.bin" \
            "$HOME/.local/share/whisper/ggml-small.en.bin" \
            "$HOME/.local/share/whisper.cpp/ggml-base.bin" \
            "$HOME/.cache/whisper/ggml-base.bin" \
            "/usr/share/whisper.cpp/models/ggml-base.bin"; do
            if [ -f "$candidate" ]; then
                model="$candidate"
                break
            fi
        done
    fi

    if command -v whisper-cli >/dev/null 2>&1; then
        if [ -z "$model" ]; then
            echo "No Whisper model found. Set WHISPER_MODEL or download one to ~/.local/share/whisper/." >&2
            exit 78
        fi
        whisper-cli -m "$model" -f "$wav" -l auto -nt -np
        exit $?
    fi

    # Fallback for the Python openai-whisper package, which downloads its models.
    if command -v whisper >/dev/null 2>&1; then
        outdir="${TMPDIR:-/tmp}/quickshell-ai-whisper"
        mkdir -p "$outdir" || exit 70
        base="$(basename "${raw%.raw}")"
        if ! whisper "$wav" \
            --model "${WHISPER_MODEL_NAME:-base}" \
            --language auto \
            --output_format txt \
            --output_dir "$outdir" \
            --fp16 False \
            --verbose False >/dev/null 2>&1; then
            echo "Whisper transcription failed." >&2
            exit 70
        fi
        cat "$outdir/$base.txt" 2>/dev/null || exit 70
        exit 0
    fi

    echo "No speech-to-text engine found. Install whisper-cpp and a ggml model." >&2
    exit 69
    ;;
*)
    usage
    ;;
esac
