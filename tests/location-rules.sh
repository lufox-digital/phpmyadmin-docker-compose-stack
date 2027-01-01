#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Lufox Digital GmbH
#
# Checks which addresses nginx answers itself and which it hands to php-fpm.
#
# Usage: tests/location-rules.sh <nginx container> <base URL> <status of index.php>
#
# The last argument is 200 with php-fpm behind nginx. Without php-fpm it is 502:
# nginx handed the request on and nobody answered.

set -euo pipefail

container="${1:?container}"
base="${2:?base URL}"
php="${3:?status of index.php}"
failed=0

expect() {
  local want="$1" path="$2" got
  got="$(curl -sS -o /dev/null -w '%{http_code}' "$base/$path")"
  if [[ "$got" == "$want" ]]; then
    echo "ok: /$path answers $got"
  else
    echo "::error::/$path answers $got, expected $want"
    failed=1
  fi
}

for dir in libraries templates vendor tmp; do
  # nginx answers 404 for a file that does not exist, so the file must exist.
  docker exec -u 0 "$container" sh -c \
    "mkdir -p /var/www/html/$dir && touch /var/www/html/$dir/location-test.php"
  expect 404 "$dir/location-test.php"
  docker exec -u 0 "$container" rm "/var/www/html/$dir/location-test.php"
done

expect "$php" index.php
expect 200 js/vendor/jquery/jquery.min.js

exit "$failed"
