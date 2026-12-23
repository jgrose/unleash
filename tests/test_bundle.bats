#!/usr/bin/env bats

@test "generated standalone exposes the same optional commands as the modular entrypoint" {
  local repo="$BATS_TEST_DIRNAME/.."
  cd "$BATS_TEST_TMPDIR"
  run bash "$repo/examples/build-standalone.sh"
  [ "$status" -eq 0 ]
  sed '/^main "\$@"$/d' unleash-standalone.sh > functions
  run bash -u -c '
    source "$1"
    load_config() { :; }
    TELEMETRY_FILE="$2/nonexistent"
    main telemetry
    for handler in cmd_init cmd_suggest cmd_remediate cmd_predict; do
      declare -F "$handler" >/dev/null || exit 97
    done
  ' "$BATS_TEST_TMPDIR/unleash-standalone.sh" "$BATS_TEST_TMPDIR/functions" "$BATS_TEST_TMPDIR"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Telemetry: disabled"* ]]
}
