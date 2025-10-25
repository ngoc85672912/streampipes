#!/usr/bin/env bash
# run-from-pom.sh - build & run StreamPipes modules based on the parent pom
# Usage:
#   ./run-from-pom.sh [--module <module>] [--mode <run|package|jar>] [--skip-tests]
# Examples:
#   ./run-from-pom.sh                 # runs default module (streampipes-service-core) via spring-boot:run
#   ./run-from-pom.sh --module streampipes-rest --mode run
#   ./run-from-pom.sh --module streampipes-rest --mode package --skip-tests
#   ./run-from-pom.sh --module streampipes-rest --mode jar

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_MODULE="streampipes-service-core"
MODULE="$DEFAULT_MODULE"
MODE="run"   # run | package | jar
SKIP_TESTS=false
MVN_CMD="mvn"
JAVA_CMD="java"

print_help() {
  cat <<EOF
Usage: $0 [--module <module>] [--mode <run|package|jar>] [--skip-tests] [--help]

Options:
  --module     Maven module to build/run (default: $DEFAULT_MODULE)
  --mode       run: use spring-boot:run  | package: mvn package | jar: run built jar (find in module/target)
  --skip-tests Skip tests during build (only affects package/jar)
  --help       Show this help

Notes:
  - This script is a convenience wrapper for multi-module Maven projects (parent pom).
  - For running the Spring Boot app directly from source it uses: mvn -pl <module> -am spring-boot:run
  - For jar mode it packages the module and runs the produced jar with java -jar
  - Ensure Java 17 and Maven are installed and on PATH.
EOF
}

# simple arg parsing
while [[ $# -gt 0 ]]; do
  case "$1" in
    --module)
      MODULE="$2"; shift 2;;
    --mode)
      MODE="$2"; shift 2;;
    --skip-tests)
      SKIP_TESTS=true; shift 1;;
    -h|--help)
      print_help; exit 0;;
    *)
      echo "Unknown arg: $1" >&2; print_help; exit 2;;
  esac
done

# checks
if ! command -v "$MVN_CMD" >/dev/null 2>&1; then
  echo "Maven not found (expected 'mvn' on PATH). Install Maven or set MVN_CMD." >&2
  exit 3
fi

if ! command -v "$JAVA_CMD" >/dev/null 2>&1; then
  echo "Java not found (expected 'java' on PATH). Install Java 17 or set JAVA_CMD." >&2
  exit 4
fi

echo "Running with module: $MODULE, mode: $MODE, skip-tests: $SKIP_TESTS"

if [[ "$MODE" == "run" ]]; then
  echo "Starting Spring Boot via Maven (this will compile and run the module)..."
  if [[ "$SKIP_TESTS" == "true" ]]; then
    mvn -pl "$MODULE" -am -DskipTests=true spring-boot:run
  else
    mvn -pl "$MODULE" -am spring-boot:run
  fi
  exit $?
fi

if [[ "$MODE" == "package" ]]; then
  echo "Packaging module $MODULE (will include dependencies for that module)..."
  if [[ "$SKIP_TESTS" == "true" ]]; then
    mvn -pl "$MODULE" -am -DskipTests package
  else
    mvn -pl "$MODULE" -am package
  fi
  echo "Package completed. Built artifacts are in $MODULE/target"
  exit 0
fi

if [[ "$MODE" == "jar" ]]; then
  echo "Packaging module and running jar..."
  if [[ "$SKIP_TESTS" == "true" ]]; then
    mvn -pl "$MODULE" -am -DskipTests package
  else
    mvn -pl "$MODULE" -am package
  fi

  # find a suitable jar in target
  JAR_PATH="$(find "$MODULE/target" -maxdepth 1 -type f -name '*.jar' ! -name '*-sources.jar' ! -name '*-javadoc.jar' | sort | tail -n 1)"
  if [[ -z "$JAR_PATH" ]]; then
    echo "No jar found in $MODULE/target" >&2
    exit 6
  fi

  echo "Running jar: $JAR_PATH"
  exec "$JAVA_CMD" -jar "$JAR_PATH"
fi

echo "Unknown mode: $MODE" >&2
print_help
exit 2
