#!/bin/sh

# Lightweight Maven Wrapper script for Unix-like systems.
# It reads .mvn/wrapper/maven-wrapper.properties, downloads the configured
# Maven distribution if needed, and delegates all arguments to mvn.

set -eu

if [ -n "${MVNW_VERBOSE:-}" ]; then
  set -x
fi

PRG="$0"
while [ -h "$PRG" ]; do
  ls_output=$(ls -ld "$PRG")
  link=$(expr "$ls_output" : '.*-> \(.*\)$')
  if expr "$link" : '/.*' >/dev/null; then
    PRG="$link"
  else
    PRG="$(dirname "$PRG")/$link"
  fi
done

BASE_DIR=$(cd "$(dirname "$PRG")" >/dev/null 2>&1 && pwd -P)
WRAPPER_PROPERTIES="$BASE_DIR/.mvn/wrapper/maven-wrapper.properties"

if [ ! -f "$WRAPPER_PROPERTIES" ]; then
  echo "Cannot find $WRAPPER_PROPERTIES" >&2
  exit 1
fi

distribution_url=$(sed -n 's/^distributionUrl=//p' "$WRAPPER_PROPERTIES" | tail -n 1)
if [ -z "$distribution_url" ]; then
  echo "Cannot read distributionUrl from $WRAPPER_PROPERTIES" >&2
  exit 1
fi

if [ -n "${MVNW_REPOURL:-}" ]; then
  case "$distribution_url" in
    */org/apache/maven/*)
      distribution_url="$MVNW_REPOURL/org/apache/maven/${distribution_url##*/org/apache/maven/}"
      ;;
  esac
fi

maven_user_home="${MAVEN_USER_HOME:-"$HOME/.m2"}"
distribution_name="${distribution_url##*/}"
distribution_base=$(printf '%s' "$distribution_name" | sed 's/\.zip$//;s/\.tar\.gz$//;s/-bin$//')
distribution_hash=$(printf '%s' "$distribution_url" | cksum | cut -d ' ' -f 1)
distribution_dir="$maven_user_home/wrapper/dists/$distribution_base/$distribution_hash"
maven_home="$distribution_dir/$distribution_base"
archive_file="$distribution_dir/$distribution_name"

if [ ! -x "$maven_home/bin/mvn" ]; then
  mkdir -p "$distribution_dir"

  if [ ! -f "$archive_file" ]; then
    echo "Downloading Maven from $distribution_url"
    if command -v curl >/dev/null 2>&1; then
      curl -fsSL "$distribution_url" -o "$archive_file"
    elif command -v wget >/dev/null 2>&1; then
      wget -q "$distribution_url" -O "$archive_file"
    else
      echo "Neither curl nor wget is available to download Maven." >&2
      exit 1
    fi
  fi

  case "$archive_file" in
    *.zip)
      if command -v unzip >/dev/null 2>&1; then
        unzip -q "$archive_file" -d "$distribution_dir"
      else
        echo "unzip is required to extract $archive_file" >&2
        exit 1
      fi
      ;;
    *.tar.gz)
      tar -xzf "$archive_file" -C "$distribution_dir"
      ;;
    *)
      echo "Unsupported Maven distribution archive: $archive_file" >&2
      exit 1
      ;;
  esac
fi

if [ ! -x "$maven_home/bin/mvn" ]; then
  echo "Cannot find Maven executable at $maven_home/bin/mvn" >&2
  exit 1
fi

exec "$maven_home/bin/mvn" "$@"
