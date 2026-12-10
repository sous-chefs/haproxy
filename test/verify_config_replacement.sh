#!/bin/sh
# Run as root on a test Linux node with Chef/Cinc, HAProxy and the haproxy account.
# Pass the directory containing the haproxy and yum-epel cookbooks.
set -eu

cookbook_path=$(cd "${1:?Pass the cookbook directory}" && pwd)
client=${CHEF_CLIENT:-cinc-client}
workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT

mkdir -p "$workdir/cookbooks/validation/recipes" "$workdir/conf" "$workdir/cache"
ln -s "$cookbook_path/haproxy" "$workdir/cookbooks/haproxy"
ln -s "$cookbook_path/yum-epel" "$workdir/cookbooks/yum-epel"

cat > "$workdir/client.rb" <<EOF
cookbook_path ['$workdir/cookbooks']
file_cache_path '$workdir/cache'
node_path '$workdir/nodes'
chef_repo_path '$workdir'
chef_license 'accept'
EOF

cat > "$workdir/cookbooks/validation/metadata.rb" <<'EOF'
name 'validation'
version '0.0.1'
depends 'haproxy'
EOF

cat > "$workdir/cookbooks/validation/recipes/default.rb" <<'EOF'
path = ENV.fetch('HAPROXY_TEST_CONFIG')

haproxy_config_global 'global' do
  config_file path
  extra_options 'invalid-test-directive' => 'on' if ENV['HAPROXY_INVALID_CANDIDATE'] == '1'
end

haproxy_config_defaults 'defaults' do
  config_file path
end

haproxy_frontend 'regression' do
  config_file path
  bind '127.0.0.1:18082'
end
EOF

export HAPROXY_TEST_CONFIG="$workdir/conf/haproxy.cfg"
touch "$HAPROXY_TEST_CONFIG"
chown haproxy:haproxy "$workdir/conf" "$HAPROXY_TEST_CONFIG"
export HAPROXY_INVALID_CANDIDATE=0
"$client" --local-mode --config "$workdir/client.rb" --override-runlist 'recipe[validation]'

test "$(stat -c '%U:%G:%a' "$workdir/conf")" = 'root:haproxy:750'
test "$(stat -c '%U:%G:%a' "$HAPROXY_TEST_CONFIG")" = 'root:haproxy:640'
/usr/sbin/haproxy -c -q -f "$HAPROXY_TEST_CONFIG"
cp "$HAPROXY_TEST_CONFIG" "$workdir/last-working.cfg"

export HAPROXY_INVALID_CANDIDATE=1
if "$client" --local-mode --config "$workdir/client.rb" --override-runlist 'recipe[validation]' > "$workdir/rejection.log" 2>&1; then
  echo 'Chef unexpectedly accepted an invalid HAProxy configuration' >&2
  exit 1
fi
if ! grep -q 'Chef::Exceptions::ValidationFailed' "$workdir/rejection.log"; then
  cat "$workdir/rejection.log" >&2
  exit 1
fi
cmp "$workdir/last-working.cfg" "$HAPROXY_TEST_CONFIG"
/usr/sbin/haproxy -c -q -f "$HAPROXY_TEST_CONFIG"
echo 'Invalid candidate rejected and last working HAProxy config preserved.'
