#!/usr/bin/env bash
set -euo pipefail

cv_html=$(realpath "$1")
pdf_path=$(realpath -m "$2")
chrome=${CHROME_BIN:-google-chrome}
profile=$(mktemp -d)
trap 'rm -rf -- "$profile"' EXIT
url=$(python3 -c 'from pathlib import Path; import sys; print(Path(sys.argv[1]).as_uri())' "$cv_html")

"$chrome" --headless --disable-gpu --disable-background-networking \
  --user-data-dir="$profile" --no-pdf-header-footer \
  --print-to-pdf="$pdf_path" "$url"

export LC_ALL=C
if ! pdfinfo "$pdf_path" | awk '
  /^Pages:/ { single_page = ($2 == 1) }
  /^Page size:/ { a4 = ($3 >= 594 && $3 <= 597 && $5 >= 841 && $5 <= 843) }
  END { exit !(single_page && a4) }
'; then
  echo 'The public CV must fit on one A4 page.' >&2
  exit 1
fi

text=$(pdftotext "$pdf_path" -)
links=$(pdfinfo -url "$pdf_path")
if [[ "$text" != *"Juan Navas"* || "$links" != *"linkedin.com/in/juannavas7"* ]]; then
  echo 'The public CV is missing its expected content or LinkedIn link.' >&2
  exit 1
fi

if [[ "$links" == *mailto:* || "$links" == *tel:* ]] || \
  grep -Eiq '[[:alnum:]._%+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}|\+[[:digit:]][[:digit:] ()-]{7,}[[:digit:]]' <<< "$text"; then
  echo 'The public PDF contains an email address or phone number.' >&2
  exit 1
fi
