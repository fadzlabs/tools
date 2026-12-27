#!/usr/bin/env bash
# deploy.sh — commit + push + clasp push + clasp deploy untuk Cargo Tally.
# Pakai:  bash deploy.sh "pesan commit"        (deploy penuh)
#         bash deploy.sh --dry-run             (cek saja, tanpa kirim)
set -euo pipefail

DEPLOY_ID="AKfycbwLd89aMH7NKiOAVaIyXrNJgh2vbB7AkfWMToSNFXP_YUQg2wGALyGkTNrSlYvVIjcyIw"
DRY=0
if [ "${1:-}" = "--dry-run" ]; then DRY=1; shift; fi
MSG="${1:-}"

cd "$(dirname "$0")"

BUILD=$(grep -oE "CARGO_BACKEND_BUILD_VERSION = '[^']+'" Code.js | head -1 | sed -E "s/.*'([^']+)'/\1/")
if [ -z "$BUILD" ]; then echo "GAGAL: versi build tidak ditemukan di Code.js"; exit 1; fi
UI_BUILD=$(grep -oE "window\.CARGO_BUILD_VERSION = '[^']+'" index.html | head -1 | sed -E "s/.*'([^']+)'/\1/")
if [ "$BUILD" != "$UI_BUILD" ]; then
  echo "GAGAL: versi backend ($BUILD) != frontend ($UI_BUILD)"; exit 1
fi
echo "Build: $BUILD"

echo "Cek sintaks Code.js..."
node --check Code.js
echo "Cek sintaks script index.html..."
node -e "
const fs=require('fs');const h=fs.readFileSync('index.html','utf8');
const re=/<script[^>]*>([\s\S]*?)<\/script>/gi;let m,bad=0;
while((m=re.exec(h))){const c=m[1];if(!c.trim())continue;try{new Function(c)}catch(e){bad++;console.log('  GAGAL:',e.message)}}
if(bad){process.exit(1)}console.log('  semua blok script lolos');
"

if [ "$DRY" = "1" ]; then echo "DRY-RUN: cek selesai, tidak ada yang dikirim."; exit 0; fi

if [ -z "$MSG" ]; then echo "GAGAL: pesan commit wajib diisi."; echo "Pakai: bash deploy.sh \"pesan\""; exit 1; fi
if [ -n "$(git status --porcelain)" ]; then
  git add .gitignore Code.js index.html appsscript.json 2>/dev/null || git add Code.js index.html appsscript.json
  if git diff --cached --quiet; then echo "Tidak ada perubahan untuk di-commit."; else
    git commit -m "$BUILD: $MSG"
  fi
else
  echo "Git bersih, tidak ada commit baru."
fi

echo "Push ke GitHub..."
git push origin main

echo "clasp push..."
npx clasp push -f

echo "clasp deploy..."
npx clasp deploy -i "$DEPLOY_ID" -d "$BUILD: $MSG"

echo "SELESAI: $BUILD sudah di-push & di-deploy."
