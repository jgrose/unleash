#!/usr/bin/env bats

@test "dry-run cleanup and firewall operations leave the target untouched" {
  local entrypoint
  for entrypoint in unleash unleash-standalone.sh; do
    local script="$BATS_TEST_DIRNAME/../$entrypoint"
    local definitions="$BATS_TEST_TMPDIR/$entrypoint.functions"
    local target="$BATS_TEST_TMPDIR/$entrypoint-target"
    mkdir -p "$target/Users/test/Library/LaunchAgents" "$target/etc/pf.anchors/com.unleash"
    printf 'mdm\n' > "$target/Users/test/Library/LaunchAgents/example.plist"
    printf 'original rules\n' > "$target/etc/pf.conf"
    cp -R "$target" "$target.before"
    sed '/^main "\$@"$/d' "$script" > "$definitions"
    run "${UNLEASH_TEST_SHELL:-bash}" -u -c '
      source "$1"
      DRY_RUN=true
      harden_live_os "$2"
      install_pf_mdm_block "$2"
      install_selective_block "$2"
      remove_pf_mdm_block "$2"
    ' "$script" "$definitions" "$target"
    [ "$status" -eq 0 ]
    diff -r "$target.before" "$target"
  done
}

@test "dry-run mutating commands return before their command handlers" {
  local script="$BATS_TEST_DIRNAME/../unleash"
  local definitions="$BATS_TEST_TMPDIR/functions"
  sed '/^main "\$@"$/d' "$script" > "$definitions"
  run "${UNLEASH_TEST_SHELL:-bash}" -u -c '
    source "$1"
    load_config() { :; }
    cmd_heal() { return 97; }
    cmd_firewall() { return 97; }
    cmd_persist() { return 97; }
    cmd_monitor() { return 97; }
    cmd_backup() { return 97; }
    do_uninstall() { return 97; }
    for action in heal firewall persist monitor backup uninstall; do
      main --dry-run "$action" || exit "$?"
    done
  ' "$script" "$definitions"
  [ "$status" -eq 0 ]
  [[ "$output" == *"[DRY RUN]"* ]]
}

@test "bypass output does not disclose the entered password" {
  local script="$BATS_TEST_DIRNAME/../unleash"
  local definitions="$BATS_TEST_TMPDIR/functions"
  sed '/^main "\$@"$/d' "$script" > "$definitions"
  mkdir -p "$BATS_TEST_TMPDIR/target/private/var/db"
  run "${UNLEASH_TEST_SHELL:-bash}" -u -c '
    source "$1"
    prompt_default() { printf -v "$1" "%s" Fixture; }
    prompt_username() { printf -v "$1" "%s" fixture; }
    prompt_password() { printf -v "$1" "%s" private-test-password; }
    check_user_exists() { return 1; }
    find_available_uid() { echo 501; }
    create_admin_user() { [ "$5" = private-test-password ]; }
    add_to_filevault() { :; }
    suppress_enrollment() { :; }
    full_bypass_mode "$2"
  ' "$script" "$definitions" "$BATS_TEST_TMPDIR/target"
  [ "$status" -eq 0 ]
  [[ "$output" != *private-test-password* ]]
}

@test "test command previews never resolve or mount a target volume" {
  local script="$BATS_TEST_DIRNAME/../unleash"
  local definitions="$BATS_TEST_TMPDIR/functions"
  sed '/^main "\$@"$/d' "$script" > "$definitions"
  run bash -u -c '
    source "$1"
    load_config() { :; }
    is_root() { return 0; }
    is_recovery() { return 0; }
    resolve_data_volume() { echo TARGET_ACCESSED; return 97; }
    for action in heal harden firewall whitelist; do
      main test "$action" || exit "$?"
    done
  ' "$script" "$definitions"
  [ "$status" -eq 0 ]
  [[ "$output" != *TARGET_ACCESSED* ]]
}
