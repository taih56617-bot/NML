#!/usr/bin/env bash
# Read-only search for the NML Go server source, including Git objects and archives.
set -u
roots=()
if [ "$#" -gt 0 ]; then
  roots=("$@")
else
  for d in /opt/nml-v2 /root /home /srv /var/backups; do
    [ -d "$d" ] && roots+=("$d")
  done
fi
printf 'SOURCE FILES\n'
timeout 5 find "${roots[@]}" -maxdepth 7 \( -name .cargo -o -name .rustup -o -name .hermes -o -name .npm -o -name .local -o -name .cache -o -name node_modules -o -name target -o -path /root/go \) -prune -o -type f -name '*.go' -print 2>/dev/null | grep -E '/(nml|nml-v2|nml-server)/' | head -30 || true
printf 'ARCHIVES\n'
while IFS= read -r archive; do
  case "$archive" in
    *.zip) members=$(timeout 3 unzip -Z1 "$archive" 2>/dev/null | grep -E '(^|/)nml-server/(cmd/server/main\.go|internal/api/api\.go)$' | head -3) ;;
    *) members=$(timeout 3 tar -tf "$archive" 2>/dev/null | grep -E '(^|/)nml-server/(cmd/server/main\.go|internal/api/api\.go)$' | head -3) ;;
  esac
  [ -z "$members" ] || printf '%s: %s\n' "$archive" "$members"
done < <(timeout 5 find "${roots[@]}" -maxdepth 6 \( -name .cargo -o -name .rustup -o -name .hermes -o -name .npm -o -name .local -o -name .cache -o -name node_modules -o -name target -o -path /root/go \) -prune -o -type f \( -name '*.tar.gz' -o -name '*.tgz' -o -name '*.tar' -o -name '*.tar.xz' -o -name '*.zip' \) -size -500M -print 2>/dev/null | head -20)
printf 'GIT OBJECTS\n'
while IFS= read -r gitdir; do
  repo=${gitdir%/.git}
  timeout 3 git -C "$repo" rev-list --objects --all 2>/dev/null | grep -E ' (nml-server/)?(cmd/server/main\.go|internal/api/api\.go)$' | head -10 | sed "s|^|$repo: |"
done < <(timeout 5 find "${roots[@]}" -maxdepth 6 \( -name .cargo -o -name .rustup -o -name .hermes -o -name .npm -o -name .local -o -name .cache -o -name node_modules -o -name target -o -path /root/go \) -prune -o -type d -name .git -print 2>/dev/null | head -10)
