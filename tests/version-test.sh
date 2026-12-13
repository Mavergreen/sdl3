#!/bin/sh
# platform: host-agnostic
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/helpers/assert.sh"
t_tmp T
mkdir -p "$T/shipyard"
cat > "$T/shipyard/version.sh" <<'EOF'
#!/bin/sh
set -eu
v=$(tr -d ' \t\n' < "$MAVERICKS_ROOT/UPSTREAM_VERSION")
printf '%s-mavericks.%s\n' "$v" "${MAVERICKS_PORT_REVISION:-1}"
EOF
chmod +x "$T/shipyard/version.sh"
a_eq "$(tr -d ' \t\n' < "$ROOT/UPSTREAM_VERSION")-mavericks.7" "$(SHIPYARD_SCRIPTS="$T/shipyard" MAVERICKS_PORT_REVISION=7 sh "$ROOT/build/version.sh")" "version derives from the upstream pin and port revision"
a_done
