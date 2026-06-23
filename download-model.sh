#!/bin/bash
# Resilient WhisperKit model downloader. Survives Hugging Face Xet CDN stalls
# by resuming (curl -C -) and retrying each file until complete.
# Usage: ./download-model.sh openai_whisper-large-v3-v20240930
set -eo pipefail

MODEL="${1:?usage: ./download-model.sh <model-name>}"
REPO="argmaxinc/whisperkit-coreml"
BASE="${HOME}/Documents/huggingface/models/${REPO}"
LIST="$(mktemp)"

echo "Listing files for ${MODEL}..."
curl -sL --retry 5 "https://huggingface.co/api/models/${REPO}/tree/main/${MODEL}?recursive=1" \
    | python3 -c "import sys,json; [print(e['path']) for e in json.load(sys.stdin) if e.get('type')=='file']" \
    > "${LIST}"

COUNT="$(grep -c . "${LIST}" || true)"
if [ "${COUNT}" -eq 0 ]; then echo "No files found (bad model name or network)."; exit 1; fi
echo "Downloading ${COUNT} files to ${BASE}/${MODEL}"

i=0
while IFS= read -r path; do
    [ -z "${path}" ] && continue
    i=$((i+1))
    out="${BASE}/${path}"
    mkdir -p "$(dirname "${out}")"
    url="https://huggingface.co/${REPO}/resolve/main/${path}"
    echo "[${i}/${COUNT}] ${path}"
    # Loop until complete; -C - resumes, --speed-time aborts a stalled transfer.
    until curl -fL -C - --connect-timeout 30 --speed-limit 2000 --speed-time 30 \
               -o "${out}" "${url}"; do
        echo "   ...stalled, retrying $(basename "${path}")"
        sleep 3
    done
done < "${LIST}"

rm -f "${LIST}"
echo "Done. ${MODEL}:"
du -sh "${BASE}/${MODEL}"
