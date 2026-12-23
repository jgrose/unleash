_launchd_script_path() {
  local root="${1:-}" path
  local install_dir="${root}/Library/Application Support/Unleash"
  local script_path="${SCRIPT_PATH:-$0}"
  # The system Library is trusted; refuse symlinks below it before writing.
  for path in "${root}/Library" "${root}/Library/Application Support" "$install_dir"; do
    [ ! -L "$path" ] || error_exit "Refusing symlinked installation path: $path"
  done
  mkdir -p "$install_dir" || return 1
  chown 0:0 "$install_dir" && chmod 755 "$install_dir" || return 1

  local runtime
  runtime=$(mktemp -d "$install_dir/runtime.XXXXXX") || return 1
  if ! cp "$script_path" "$runtime/unleash"; then
    rm -rf "$runtime"
    return 1
  fi
  if [ "${STANDALONE_BUILD:-false}" != true ]; then
    local lib_dir="${LIB_DIR:-$(dirname "$script_path")/lib}"
    mkdir "$runtime/lib" || { rm -rf "$runtime"; return 1; }
    for path in "$lib_dir/"*.sh; do
      # Copy file contents, never install links back into a user-writable tree.
      cp "$path" "$runtime/lib/$(basename "$path")" || { rm -rf "$runtime"; return 1; }
    done
    if ! chmod 755 "$runtime/lib" || ! chmod 644 "$runtime/lib/"*.sh; then
      rm -rf "$runtime"
      return 1
    fi
  fi
  if ! chown -R 0:0 "$runtime" || ! chmod 755 "$runtime" "$runtime/unleash"; then
    rm -rf "$runtime"
    return 1
  fi
  # A Recovery target's mount prefix must not appear in the boot-time path.
  printf '/Library/Application Support/Unleash/%s/unleash' "${runtime##*/}"
}

_remove_launchd_runtime() {
  local root="${1:-}"
  if [ ! -e "$root/Library/LaunchDaemons/com.unleash.heal.plist" ] \
    && [ ! -e "$root/Library/LaunchDaemons/com.unleash.monitor.plist" ]; then
    rm -rf "$root/Library/Application Support/Unleash"
  fi
}
