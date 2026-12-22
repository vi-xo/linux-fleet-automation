#!/usr/bin/env bash
# Read-only local checks for admin-01. Exit 0 PASS, 1 FAIL, 2 WARN only.
set -uo pipefail
export LC_ALL=C PATH=/usr/sbin:/usr/bin:/sbin:/bin
if (( EUID != 0 )); then echo 'FAIL Run with sudo bash verify-baseline.sh' >&2; exit 1; fi
pass=0 fail=0 warn=0
report() {
    printf '%-5s %s\n' "$1" "$2"
    case "$1" in
        PASS) ((++pass));;
        FAIL) ((++fail));;
        WARN) ((++warn));;
    esac
}
check() {
    local label=$1
    shift
    if "$@"; then report PASS "$label"; else report FAIL "$label"; fi
}
date -u '+admin-01 baseline | %FT%TZ'
check 'Ubuntu 24.04' grep -qx 'VERSION_ID="24.04"' /etc/os-release
check 'hostname admin-01' test "$(hostname -s)" = admin-01
check 'ens34 management' grep -Fq ' 10.10.10.10/24 ' <<<"$(ip -4 -o addr show dev ens34 up)"
check 'ens33 NAT' grep -Eq ' 192\.168\.80\.[0-9]+/24 ' <<<"$(ip -4 -o addr show dev ens33 up)"
routes=$(ip -4 route show default)
check "single default route via NAT" awk 'END {exit !(NR==1 && $1=="default" && $3=="192.168.80.2" && $5=="ens33")}' <<<"$routes"
check 'root on ubuntu-vg/ubuntu-lv' test "$(findmnt -no SOURCE /)" = /dev/mapper/ubuntu--vg-ubuntu--lv
free=$(vgs --noheadings --units m --nosuffix -o vg_free ubuntu-vg | xargs)
if [[ $free =~ ^[0-9]+([.][0-9]+)?$ ]]; then
    check "LVM reserve >= 4 GiB (observed $free MiB)" awk -v n="$free" 'BEGIN{exit !(n>=4096)}'
else report FAIL 'Cannot read ubuntu-vg'; fi
for mount in / /boot; do
    check "$mount mounted" mountpoint -q "$mount"
    used=$(df --output=pcent "$mount" | tail -1 | tr -dc '0-9')
    if [[ ! $used =~ ^[0-9]+$ ]]; then report FAIL "$mount usage unavailable"
    elif (( used >= 95 )); then report FAIL "$mount used $used%"
    elif (( used >= 80 )); then report WARN "$mount used $used%"
    else report PASS "$mount used $used%"; fi
done
check 'SSH syntax' sshd -t
ssh_cfg=$(sshd -T)
for setting in 'permitrootlogin no' 'passwordauthentication no' 'pubkeyauthentication yes' 'kbdinteractiveauthentication no' 'x11forwarding no' 'permitemptypasswords no' 'maxauthtries 3'; do
    check "SSH $setting" grep -Fxq "$setting" <<<"$ssh_cfg"
done
fw=$(ufw status verbose)
check 'UFW active' grep -Fxq 'Status: active' <<<"$fw"
check 'UFW defaults' grep -Fq 'Default: deny (incoming), allow (outgoing)' <<<"$fw"
check 'UFW logging low' grep -Fq 'Logging: on (low)' <<<"$fw"
check 'UFW management SSH' grep -Eq '^10\.10\.10\.10 22/tcp on ens34 +ALLOW IN +10\.10\.10\.0/24( |$)' <<<"$fw"
check 'UFW exactly one allow rule' test "$(grep -Ec ' (ALLOW|LIMIT) ' <<<"$fw")" = 1
for unit in chrony.service apt-daily.timer apt-daily-upgrade.timer; do
    check "$unit enabled" systemctl is-enabled --quiet "$unit"
    check "$unit active" systemctl is-active --quiet "$unit"
done
check 'Chrony selected NTP server' grep -q '^\^\*' <<<"$(chronyc -n sources)"
check 'Chrony synchronized' grep -Eq '^Leap status +: Normal$' <<<"$(chronyc tracking)"
cfg=$(apt-config dump)
for key in Update-Package-Lists Unattended-Upgrade; do
    check "APT daily $key" grep -Fxq "APT::Periodic::$key \"1\";" <<<"$cfg"
done
for key in Automatic-Reboot Remove-Unused-Dependencies Remove-New-Unused-Dependencies Remove-Unused-Kernel-Packages; do
    check "APT $key disabled" grep -Fxq "Unattended-Upgrade::$key \"false\";" <<<"$cfg"
done
check 'unattended-upgrades installed' test "$(dpkg-query -W -f='${Status}' unattended-upgrades)" = 'install ok installed'
check 'security origin' grep -Fq '${distro_id}:${distro_codename}-security' <<<"$cfg"
if grep -E '^Unattended-Upgrade::(Allowed-Origins|Origins-Pattern).*-(updates|proposed|backports)' <<<"$cfg" >/dev/null; then report FAIL 'Unexpected automatic update channel'; fi
if failed=$(systemctl --failed --no-legend --no-pager); then
    check 'no failed systemd units' test -z "$failed"
else report FAIL 'systemd query failed'; fi
if [[ -e /run/reboot-required ]]; then report WARN 'Reboot required'; else report PASS 'No reboot requested'; fi
printf 'TOTAL PASS=%d WARN=%d FAIL=%d\n' "$pass" "$warn" "$fail"
if ((fail)); then exit 1; elif ((warn)); then exit 2; fi
exit 0
