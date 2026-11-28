#!/usr/bin/env bash
# Read-only search for the NML Go server source, including Git objects and archives.
set -u
roots=()
if [ "$#" -gt 0 ]; then
  roots=("$@")
else
  for d in /opt /root /home /srv /var/backups /tmp; do
    [ -d "$d" ] && roots+=("$d")
  done
fi
printf 'SOURCE FILES\n'
find "${roots[@]}" \( -name .cargo -o -name .rustup -o -name node_modules -o -name target -o -path /root/go/pkg -o -path /root/.cache \) -prune -o -type f -name '*.go' -print 2>/dev/null | grep -E '/(nml|server|api|cmd)/' | head -50 || true
printf 'GIT OBJECTS\n'
while IFS= read -r gitdir; do
  repo=${gitdir%/.git}
  git -C "$repo" rev-list --objects --all 2>/dev/null | grep -E ' (nml-server/)?(cmd/server/main\.go|internal/api/api\.go)$' | head -10 | sed "s|^|$repo: |"
done < <(find "${roots[@]}" \( -name .cargo -o -name .rustup -o -name node_modules -o -name target -o -path /root/go/pkg -o -path /root/.cache \) -prune -o -type d -name .git -print 2>/dev/null)
printf 'ARCHIVES\n'
while IFS= read -r archive; do
  case "$archive" in
    *.zip) members=$(timeout 10 unzip -Z1 "$archive" 2>/dev/null | grep -E '(^|/)nml-server/(cmd/server/main\.go|internal/api/api\.go)$' | head -3) ;;
    *) members=$(timeout 10 tar -tf "$archive" 2>/dev/null | grep -E '(^|/)nml-server/(cmd/server/main\.go|internal/api/api\.go)$' | head -3) ;;
  esac
  [ -z "$members" ] || printf '%s: %s\n' "$archive" "$members"
done < <(find "${roots[@]}" \( -name .cargo -o -name .rustup -o -name node_modules -o -name target -o -path /root/go/pkg -o -path /root/.cache \) -prune -o -type f \( -name '*.tar.gz' -o -name '*.tgz' -o -name '*.tar' -o -name '*.tar.xz' -o -name '*.zip' \) -size -500M -print 2>/dev/null | head -100)
