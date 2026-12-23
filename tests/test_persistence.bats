#!/usr/bin/env bats

check_daemon_path() {
  local installer="$1" action="$2" label="$3"
  local entrypoint
  for entrypoint in unleash unleash-standalone.sh; do
    local folder="$BATS_TEST_TMPDIR/$entrypoint/Tool Folder & <profile> \"quoted\""
    local target="$BATS_TEST_TMPDIR/$entrypoint/Target"
    local script="$folder/renamed standalone.sh"
    local definitions="$BATS_TEST_TMPDIR/$entrypoint.functions"
    mkdir -p "$folder" "$target/Library"
    printf '#!/bin/bash\nprintf "ACTION=%%s\\n" "$1"\n' > "$script"
    if [ "$entrypoint" = unleash ]; then
      ln -s "$BATS_TEST_DIRNAME/../lib" "$folder/lib"
    fi
    sed '/^main "\$@"$/d' "$BATS_TEST_DIRNAME/../$entrypoint" > "$definitions"
    run "${UNLEASH_TEST_SHELL:-bash}" -u -c '
      unset SCRIPT_DIR SCRIPT_PATH
      source "$1"
      chown() { [ "$1" = -R ] || [ "$1" = 0:0 ]; }
      "$3" "$2"
    ' "$script" "$definitions" "$target" "$installer"
    [ "$status" -eq 0 ]
    run python3 - "$target/Library/LaunchDaemons/$label.plist" "$script" "$action" "$target" <<'PY'
import pathlib,plistlib,subprocess,sys
with open(sys.argv[1],'rb') as source:
    data=plistlib.load(source)
arguments=data['ProgramArguments']
assert arguments[0]=='/bin/bash' and arguments[2]==sys.argv[3], arguments
assert arguments[1].startswith('/Library/Application Support/Unleash/'), arguments
installed=pathlib.Path(sys.argv[4]) / arguments[1].lstrip('/')
assert installed.is_file()
assert not installed.stat().st_mode & 0o022
assert not installed.parent.stat().st_mode & 0o022
pathlib.Path(sys.argv[2]).write_text('exit 98\n')
result=subprocess.run(['/bin/bash',str(installed),sys.argv[3]],capture_output=True,text=True,timeout=5)
assert result.returncode==0, result.stderr
assert result.stdout=='ACTION='+sys.argv[3]+'\n', result.stdout
PY
    [ "$status" -eq 0 ]
  done
}

@test "persistence runs an independent protected copy after the original script changes" {
  check_daemon_path install_persist_launchdaemon heal com.unleash.heal
}

@test "monitor runs an independent protected copy after the original script changes" {
  check_daemon_path install_monitor_launchdaemon monitor com.unleash.monitor
}

@test "daemon installation refuses a symlinked install directory" {
  load '../lib/colors.sh'
  load '../lib/launchd.sh'
  load '../lib/heal.sh'
  local target="$BATS_TEST_TMPDIR/target"
  mkdir -p "$target/Library/Application Support" "$BATS_TEST_TMPDIR/elsewhere"
  ln -s "$BATS_TEST_TMPDIR/elsewhere" "$target/Library/Application Support/Unleash"
  SCRIPT_PATH="$BATS_TEST_DIRNAME/../unleash"
  run install_persist_launchdaemon "$target"
  [ "$status" -ne 0 ]
  [ ! -e "$target/Library/LaunchDaemons/com.unleash.heal.plist" ]
}

@test "runtime cleanup waits until both daemons have been removed" {
  load '../lib/launchd.sh'
  local target="$BATS_TEST_TMPDIR/target"
  local runtime="$target/Library/Application Support/Unleash"
  mkdir -p "$runtime" "$target/Library/LaunchDaemons"
  touch "$target/Library/LaunchDaemons/com.unleash.monitor.plist"
  run _remove_launchd_runtime "$target"
  [ "$status" -eq 0 ]
  [ -d "$runtime" ]
  rm "$target/Library/LaunchDaemons/com.unleash.monitor.plist"
  run _remove_launchd_runtime "$target"
  [ "$status" -eq 0 ]
  [ ! -e "$runtime" ]
}

@test "installed modular scripts keep working after source libraries change" {
  load '../lib/colors.sh'
  load '../lib/launchd.sh'
  local target="$BATS_TEST_TMPDIR/target" source_dir="$BATS_TEST_TMPDIR/source"
  mkdir -p "$target/Library" "$source_dir/lib"
  printf '#!/bin/bash\nsource "$(dirname "$0")/lib/sample.sh"\nsample\n' > "$source_dir/unleash"
  printf 'sample() { echo original; }\n' > "$source_dir/lib/sample.sh"
  SCRIPT_PATH="$source_dir/unleash"
  LIB_DIR="$source_dir/lib"
  STANDALONE_BUILD=false
  chown() { [ "$1" = -R ] || [ "$1" = 0:0 ]; }
  run _launchd_script_path "$target"
  [ "$status" -eq 0 ]
  local installed="$target$output"
  printf 'sample() { echo changed; }\n' > "$source_dir/lib/sample.sh"
  run bash "$installed"
  [ "$status" -eq 0 ]
  [ "$output" = original ]
}
