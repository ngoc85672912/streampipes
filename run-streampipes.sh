#!/usr/bin/env bash
set -euo pipefail

# Simple helper to build and run an individual module of the StreamPipes monorepo.
# Default module is streampipes-service-core (the main server). Use -m to change.

DEFAULT_MODULE="streampipes-service-core"
MODULE="$DEFAULT_MODULE"
DO_BUILD=true
THREADS="1C"
SKIP_TESTS=false

usage() {
  cat <<EOF
Usage: $0 [options]

Options:
  -m, --module MODULE      Maven module to run (default: $DEFAULT_MODULE)
  --no-build               Skip building before running
  -t, --threads THREADS    Maven -T value to use for the build (default: $THREADS)
  --skip-tests             Pass -DskipTests=true to build
  -h, --help               Show this help

Examples:
  Build and run default module:
    $0

  Build and run another module:
    $0 -m streampipes-service-core-minimal

  Skip build and run (assumes project already built):
    $0 --no-build
EOF
}

# Parse args
while [[ $# -gt 0 ]]; do
  case "$1" in
    -m|--module)
      MODULE="$2"; shift 2;;
    --no-build)
      DO_BUILD=false; shift;;
    -t|--threads)
      THREADS="$2"; shift 2;;
    --skip-tests)
      SKIP_TESTS=true; shift;;
    -h|--help)
      usage; exit 0;;
    *)
      echo "Unknown option: $1" >&2; usage; exit 2;;
  esac
done

# Check for mvn
if ! command -v mvn >/dev/null 2>&1; then
  echo "mvn (Maven) is not installed or not on PATH. Install Maven to continue." >&2
  exit 2
fi

echo "Module: $MODULE"
if [ "$DO_BUILD" = true ]; then
  echo "Building module '$MODULE' with mvn -T$THREADS ..."
  MVN_SKIP_TESTS_FLAG=""
  if [ "$SKIP_TESTS" = true ]; then
    MVN_SKIP_TESTS_FLAG="-DskipTests=true"
  fi

  # Build the selected module and its required modules (-am)
  mvn -T"$THREADS" $MVN_SKIP_TESTS_FLAG -pl "$MODULE" -am clean package
else
  echo "Skipping build as requested (--no-build)."
fi

# Run the module. Use spring-boot:run which works for Spring Boot modules.
# If the module isn't Spring Boot, users can run their desired command manually.

echo "Starting module '$MODULE' (using mvn -pl $MODULE -am spring-boot:run)"
set +e
mvn -pl "$MODULE" -am spring-boot:run
RC=$?
set -e

if [ $RC -ne 0 ]; then
  echo "Application exited with code $RC" >&2
  exit $RC
fi

exit 0
