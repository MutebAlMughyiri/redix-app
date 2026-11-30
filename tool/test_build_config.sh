#!/usr/bin/env bash
# Copyright 2026 Tech Details. All rights reserved.
# Use of this file is governed by the LICENSE file at the root of this repository.

# The config a test build is made from (redix-app #118), for its APK and its iPhone app alike: config/<build>.json with the build's server,
# which a tester's phone reaches, never a PC's (R7, R13), its links' host, and its app without the PC's ".local", written to <out>.
# Usage: tool/test_build_config.sh prod|qa|dev <out>
set -euo pipefail
build=$1
out=$2
case "$build" in
  prod) server=$(jq -r .API_BASE_URL config/prod.json) ;;
  qa) server=https://qa.redix.muteb.net:8444 ;;
  dev) server=https://dev.redix.muteb.net:8445 ;;
esac
host=${server#https://}
jq --arg server "$server" --arg host "${host%%:*}" '.API_BASE_URL = $server | .LINK_HOST = $host | .APP_ID_SUFFIX |= sub("[.]local$"; "") | .APP_NAME |= sub(" local$"; "")' "config/$build.json" > "$out"
echo "$build talks to $server"
