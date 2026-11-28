#!/usr/bin/env bash
# Read-only, bounded inventory for recovering the NML Go service source.
set -u
export LC_ALL=C
printf 'SERVICE\n'
timeout 4 systemctl show nml-server -p FragmentPath -p ExecStart -p WorkingDirectory --no-pager 2>/dev/null || true
printf 'DIRECTORIES\n'
timeout 12 find / -xdev \( -path /proc -o -path /sys -o -path /dev -o -path /run -o -path /root/.cargo -o -path /root/.rustup -o -path /root/go/pkg -o -name node_modules -o -name target -o -name .cache \) -prune -o -type d \( -iname '*nml*' -o -iname '*qsh*' \) -print 2>/dev/null | head -100 || true
printf 'GO SOURCE\n'
timeout 20 find / -xdev \( -path /proc -o -path /sys -o -path /dev -o -path /run -o -path /root/.cargo -o -path /root/.rustup -o -path /root/go/pkg -o -name node_modules -o -name target -o -name .cache \) -prune -o -type f \( -name go.mod -o -name api.go -o -name main.go \) -print 2>/dev/null | grep -Ei '(nml|qsh|server)' | head -100 || true
printf 'ARCHIVE CANDIDATES\n'
timeout 12 find / -xdev \( -path /proc -o -path /sys -o -path /dev -o -path /run -o -path /root/.cargo -o -path /root/.rustup -o -path /root/go/pkg -o -name node_modules -o -name target -o -name .cache \) -prune -o -type f \( -iname '*nml*.tar*' -o -iname '*nml*.zip' -o -iname '*qsh*.tar*' -o -iname '*server*source*.tar*' \) -print 2>/dev/null | head -100 || true
printf 'OTHER MOUNTS\n'
findmnt -rn -o TARGET,FSTYPE 2>/dev/null | grep -Ev ' (proc|sysfs|devtmpfs|tmpfs|overlay|cgroup2?|squashfs|securityfs|debugfs|tracefs|pstore|autofs|fusectl)($| )' | head -40 || true
printf 'DONE\n'
