#!/usr/bin/env bash
set -euo pipefail

REPO="https://raw.githubusercontent.com/Dark0wLL/SQL_HOMEWORK_MINDA261/main"
mkdir -p archive_parts
for part in 01 02 03 04; do
  curl -fL "$REPO/archive_parts/part-$part.bin" -o "archive_parts/part-$part.bin"
done

cat archive_parts/part-01.bin archive_parts/part-02.bin archive_parts/part-03.bin archive_parts/part-04.bin > sql-course-homework.tar.xz
tar -xJf sql-course-homework.tar.xz
echo "Готово: проект распакован в ./sql-course-homework"
