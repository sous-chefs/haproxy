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
  allowed_execution_directives ENV.fetch('ALLOW_DIRECTIVES', '').split(',')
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

# Historical snapshots are allowed. A syntax check alone would accept these.
printf 'global\n  ssl-default-bind-options ssl-min-ver TLSv1.1\n' > historical.cfg
cat original.cfg >> historical.cfg
haproxy -c -q -f historical.cfg
cp historical.cfg "$LIVE_CONFIG"
converge create
cmp historical.cfg "$SNAPSHOT"
cp original.cfg "$LIVE_CONFIG"
if converge restore > tls.log 2>&1; then
  echo 'Obsolete TLS configuration unexpectedly restored' >&2
  exit 1
fi
grep -q 'TLS 1.2 or newer required' tls.log
cmp original.cfg "$LIVE_CONFIG"

printf 'global\n  insecure-fork-wanted\n' > trusted.cfg
cat original.cfg >> trusted.cfg
haproxy -c -q -f trusted.cfg
cp trusted.cfg "$SNAPSHOT"
if converge restore > execution.log 2>&1; then
  echo 'Unapproved execution directive unexpectedly restored' >&2
  exit 1
fi
grep -q 'haproxy_config_backup allowed_execution_directives' execution.log
cmp original.cfg "$LIVE_CONFIG"
ALLOW_DIRECTIVES=insecure-fork-wanted converge restore
cmp trusted.cfg "$LIVE_CONFIG"

ln -s original.cfg linked.cfg
if SNAPSHOT="$workdir/linked.cfg" converge restore > link.log 2>&1; then
  echo 'Symlink unexpectedly restored' >&2
  exit 1
fi
grep -q 'Expected a regular file' link.log
cmp trusted.cfg "$LIVE_CONFIG"
echo 'Verified trusted restore, historical snapshot, syntax, policy and link checks.'
