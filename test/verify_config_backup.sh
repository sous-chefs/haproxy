#!/bin/sh
# Run as root on a disposable Linux node with HAProxy and Cinc or Chef installed.
set -eu

cookbooks=$(cd "${1:?Pass the directory containing haproxy and yum-epel}" && pwd)
workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT
cd "$workdir"
mkdir -p cookbooks/recovery/recipes cache
ln -s "$cookbooks/haproxy" cookbooks/haproxy
ln -s "$cookbooks/yum-epel" cookbooks/yum-epel
cat > client.rb <<EOF
cookbook_path ['$workdir/cookbooks']
file_cache_path '$workdir/cache'
node_path '$workdir/nodes'
chef_repo_path '$workdir'
chef_license 'accept'
EOF
cat > cookbooks/recovery/metadata.rb <<'EOF'
name 'recovery'
version '0.0.1'
depends 'haproxy'
EOF
cat > cookbooks/recovery/recipes/default.rb <<'EOF'
haproxy_config_backup ENV.fetch('SNAPSHOT') do
  config_file ENV.fetch('LIVE_CONFIG')
  action ENV.fetch('OPERATION').to_sym
end
EOF
export SNAPSHOT="$workdir/backup.cfg"
export LIVE_CONFIG="$workdir/haproxy.cfg"
converge() {
  OPERATION="$1" "${CHEF_CLIENT:-cinc-client}" --local-mode --config "$workdir/client.rb" --override-runlist 'recipe[recovery]'
}

printf 'listen demo\n  bind 127.0.0.1:18083\n' > original.cfg
cp original.cfg "$LIVE_CONFIG"
converge create
cmp original.cfg "$SNAPSHOT"
test "$(stat -c '%U:%G:%a' "$SNAPSHOT")" = 'root:root:600'

printf 'broken\n' > "$LIVE_CONFIG"
converge restore
cmp original.cfg "$LIVE_CONFIG"
test "$(stat -c '%U:%G:%a' "$LIVE_CONFIG")" = 'root:haproxy:640'

printf 'broken\n' > "$SNAPSHOT"
if converge restore > rejection.log 2>&1; then
  echo 'Invalid backup unexpectedly restored' >&2
  exit 1
fi
grep -q 'Chef::Exceptions::ValidationFailed' rejection.log
cmp original.cfg "$LIVE_CONFIG"
echo 'Restored valid configuration and rejected invalid backup.'
