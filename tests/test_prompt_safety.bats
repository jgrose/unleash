#!/usr/bin/env bats

@test "account prompts preserve literal shell syntax and defaults" {
  local entrypoint
  for entrypoint in unleash unleash-standalone.sh; do
    local script="$BATS_TEST_DIRNAME/../$entrypoint"
    local definitions="$BATS_TEST_TMPDIR/functions"
    sed '/^main "\$@"$/d' "$script" > "$definitions"
    run "${UNLEASH_TEST_SHELL:-bash}" -u -c '
      source "$1"
      expected='\''$(printf UNEXPECTED) "quoted" `printf OTHER` \\ text'\''
      prompt_default result "Name" Apple <<< "$expected"
      [ "$result" = "$expected" ] || exit 10
      prompt_password result <<< "$expected"
      [ "$result" = "$expected" ] || exit 11
      prompt_default result "Name" Apple <<< ""
      [ "$result" = Apple ] || exit 12
      prompt_password result <<< ""
      [ "$result" = 1234 ] || exit 13
      prompt_username result <<< ""
      [ "$result" = Apple ] || exit 14
    ' "$script" "$definitions"
    [ "$status" -eq 0 ]
  done
}
