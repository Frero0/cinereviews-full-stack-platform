#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PIDS=()

if [[ ! -f "$ROOT_DIR/.env" ]]; then
  echo "Missing .env file. Copy .env.example to .env and set DATABASE_PASSWORD." >&2
  exit 1
fi

set -a
# shellcheck disable=SC1091
source "$ROOT_DIR/.env"
set +a

if [[ -z "${DATABASE_PASSWORD:-}" ]]; then
  echo "DATABASE_PASSWORD must be set in .env." >&2
  exit 1
fi

if ! java -version >/dev/null 2>&1; then
  for candidate in \
    /opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home \
    /usr/local/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home; do
    if [[ -x "$candidate/bin/java" ]]; then
      export JAVA_HOME="$candidate"
      export PATH="$JAVA_HOME/bin:$PATH"
      break
    fi
  done
fi

cleanup() {
  if ((${#PIDS[@]})); then
    kill "${PIDS[@]}" 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

npm --prefix "$ROOT_DIR/services/nosql-broker" start &
PIDS+=("$!")

"$ROOT_DIR/services/sql-broker/gradlew" -p "$ROOT_DIR/services/sql-broker" bootRun &
PIDS+=("$!")

npm --prefix "$ROOT_DIR/apps/web" start &
PIDS+=("$!")

echo "CineReviews is starting at http://localhost:3000"
wait
