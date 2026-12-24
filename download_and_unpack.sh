#!/usr/bin/env bash
set -euo pipefail

REPO="https://raw.githubusercontent.com/Dark0wLL/SQL_HOMEWORK_MINDA261/main"
mkdir -p archive_parts
for part in $(seq -w 1 12); do
  curl -fL "$REPO/archive_parts/part-$part.bin" -o "archive_parts/part-$part.bin"
done

cat archive_parts/part-{01..12}.bin > sql-course-homework.tar.xz
xz -t sql-course-homework.tar.xz
tar -xJf sql-course-homework.tar.xz
echo "Готово: проект распакован в ./sql-course-homework"
