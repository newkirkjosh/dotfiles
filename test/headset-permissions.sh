#!/usr/bin/env bash
# Exercise installation and the no-sudo repeat path without touching host rules.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT
mkdir "$test_dir/bin"
export HEADSET_TEST_DIR="$test_dir"
cat > "$test_dir/bin/sudo" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$HEADSET_TEST_DIR/commands"
if [ "$1" = install ]; then
    [ "$2" = -m ] && [ "$3" = 0644 ]
    [ "$5" = /etc/udev/rules.d/70-steelseries-nova-pro.rules ]
    cp "$4" "$HEADSET_TEST_DIR/installed.rules"
fi
MOCK
cat > "$test_dir/bin/cmp" <<'MOCK'
#!/usr/bin/env bash
exec /usr/bin/cmp "$1" "$2" "$HEADSET_TEST_DIR/installed.rules"
MOCK
chmod +x "$test_dir/bin/"*
chezmoi --source "$repo" --override-data '{"chezmoi":{"osRelease":{"id":"bazzite"}}}' \
    execute-template --file "$repo/.chezmoiscripts/run_onchange_after_setup-headset-permissions.sh.tmpl" > "$test_dir/setup.sh"
PATH="$test_dir/bin:$PATH" bash "$test_dir/setup.sh"
/usr/bin/cmp "$test_dir/installed.rules" "$repo/.chezmoitemplates/70-steelseries-nova-pro.rules"
[ "$(wc -l < "$test_dir/commands")" -eq 4 ]
cp "$test_dir/commands" "$test_dir/first-commands"
PATH="$test_dir/bin:$PATH" bash "$test_dir/setup.sh"
/usr/bin/cmp "$test_dir/commands" "$test_dir/first-commands"
echo "PASS: scoped Nova Pro rule installs and repeat setup needs no sudo"
