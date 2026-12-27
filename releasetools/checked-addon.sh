#!/sbin/sh
# SPDX-License-Identifier: Apache-2.0
# GT-N7105 local checked addon.d reference, pinned to prototype 5.
set -eu
umask 077

PHASE=${1:-}
SYSTEM=${2:-}
TYPE=${3:-}
TARGET=${4:-}
BY_NAME=/dev/block/platform/dw_mmc/by-name
SYSTEM_BLOCK=/dev/block/mmcblk0p13
DATA_BLOCK=/dev/block/mmcblk0p16
MOUNT=/tmp/exynos4-checked-system
SESSION=/tmp/exynos4-checked-addon
STATE=/data/misc/exynos4-ota-addons-t0lte
ADDON=50-exynos4-google-services.sh
ADDON_HASH=27ea7f99a822677d96cf2e0e402b7531f7eead9fd88ab2908b2a8f91158ba19e
LINEAGE_ADDON_HASH=5b57f695f7c9bc54874e787d2e8594f496ace6bad14aefd8bf3e452c34b57538
ADDON_STATE=exynos4-microg-phonesky-api34/state
MOUNTED=0

fail() { printf 'Exynos4 checked OTA: %s\n' "$*" >&2; exit 1; }
unmount_system() {
    if [ "$MOUNTED" = 1 ]; then
        umount "$MOUNT" || fail 'cannot unmount SYSTEM'
        MOUNTED=0
    fi
}
trap 'unmount_system' EXIT

plain_path() {
    local path=$1
    while [ "$path" != / ]; do
        [ ! -L "$path" ] || return 1
        path=${path%/*}
        [ -n "$path" ] || path=/
    done
}

private_dir() {
    plain_path "$1" && [ -d "$1" ] && [ "$(stat -c '%u:%a' "$1")" = 0:700 ]
}

regular_file() {
    plain_path "$1" && [ -f "$1" ] && [ "$(stat -c '%h' "$1")" = 1 ]
}

digest() {
    local line
    line=$(sha256sum "$1") || return 1
    printf '%s\n' "${line%% *}"
}

check_addon() {
    regular_file "$1" && [ "$(digest "$1")" = "$ADDON_HASH" ]
}

check_lineage_addon() {
    regular_file "$1" && [ "$(digest "$1")" = "$LINEAGE_ADDON_HASH" ]
}

label_is_system_file() {
    [ "$(ls -Zd "$1" | grep -o 'u:object_r:[^[:space:]]*')" = u:object_r:system_file:s0 ]
}

property() {
    local value
    value=$(awk -v key="$1" 'index($0,key "=")==1 { n++; v=substr($0,length(key)+2) }
        END {if(n==1 && v!="") print v; else exit 1}' "$S/build.prop") || return 1
    printf '%s\n' "$value"
}

mount_source() {
    awk -v target="$1" '$2==target { n++; value=$1 "|" $3 "|" $4 }
        END { if(n==1) print value; else exit 1 }' /proc/mounts
}

verify_mount() {
    local entry source remainder fs opts
    entry=$(mount_source "$1") || return 1
    source=${entry%%|*}
    remainder=${entry#*|}
    fs=${remainder%%|*}
    opts=${remainder#*|}
    [ "$(readlink -f "$source")" = "$2" ] && [ "$fs" = ext4 ] || return 1
    case ",$opts," in *,"$3",*) return 0 ;; *) return 1 ;; esac
}

require_unmounted_system() {
    local source resolved
    while read -r source _; do
        case "$source" in /dev/*)
            resolved=$(readlink -f "$source") || fail 'cannot verify mounted block alias'
            [ "$resolved" != "$SYSTEM_BLOCK" ] || fail 'SYSTEM already mounted by another session'
            ;;
        esac
    done < /proc/mounts
}

mount_system() {
    require_unmounted_system
    if [ ! -e "$MOUNT" ]; then mkdir -m 0700 "$MOUNT"; fi
    private_dir "$MOUNT" || fail 'unsafe SYSTEM mountpoint'
    local options=$1
    [ "$1" != ro ] || options=ro,noload
    mount -t ext4 -o "$options" "$SYSTEM_BLOCK" "$MOUNT" || fail 'cannot mount SYSTEM'
    MOUNTED=1
    verify_mount "$MOUNT" "$SYSTEM_BLOCK" "$1" || fail 'incorrect SYSTEM mount'
    S=$MOUNT/system
    plain_path "$S/build.prop" || fail 'unsafe SYSTEM build.prop path'
}

check_data() {
    [ "$(readlink -f "$BY_NAME/USERDATA")" = "$DATA_BLOCK" ] &&
        [ -b "$DATA_BLOCK" ] && verify_mount /data "$DATA_BLOCK" rw &&
        plain_path /data/misc && [ -d /data/misc ] || fail 'need verified mounted USERDATA'
}

write_record() {
    local path=$1 value=$2
    (set -C; printf '%s\n' "$value" > "$path.next") || fail 'cannot write transaction record'
    sync
    mv -f "$path.next" "$path"
    sync
}

read_record() {
    regular_file "$1" || fail 'missing or unsafe transaction record'
    cat "$1"
}

check_target() {
    [ "$(property ro.build.version.incremental)" = "$TARGET" ] &&
        [ "$(property ro.exynos4.microg.signinginfo)" = 1 ] &&
        [ "$(property ro.build.version.sdk)" = 34 ] &&
        [ "$(property ro.product.system.device)" = t0lte ] || fail 'wrong target SYSTEM build'
}

run_stage() {
    EXYNOS4_ADDON_PROTOCOL=1 S="$S" C="$STATE/backup" /sbin/sh "$STATE/$ADDON" "$1" ||
        fail "managed add-on failed in $1; backup retained"
}

verify_enrollment() {
    check_data
    private_dir "$STATE" && private_dir "$STATE/backup" && check_addon "$STATE/$ADDON" ||
        fail 'missing verified add-on backup'
    [ "$(read_record "$STATE/target")" = "$TARGET" ] || fail 'wrong transaction target'
}

[ "$(id -u)" = 0 ] && [ "$TYPE" = ext4 ] && [ "$SYSTEM" = "$BY_NAME/SYSTEM" ] &&
    [ "$(readlink -f "$SYSTEM")" = "$SYSTEM_BLOCK" ] && [ -b "$SYSTEM_BLOCK" ] ||
    fail 'unsupported SYSTEM geometry or updater context'
case "$TARGET" in eng.html64.*) ;; *) fail 'unsupported OTA target tag' ;; esac
case "$TARGET" in *[!A-Za-z0-9._-]*) fail 'invalid OTA target tag' ;; esac

case "$PHASE" in
backup)
    [ ! -e "$SESSION" ] && [ ! -L "$SESSION" ] || fail 'existing checked OTA session'
    mkdir -m 0700 "$SESSION"
    mount_system ro
    addon_path=$S/addon.d/$ADDON
    plain_path "$addon_path" || fail 'unsafe add-on path'
    if [ ! -e "$addon_path" ]; then
        [ ! -e "$STATE" ] && [ ! -L "$STATE" ] || fail 'incomplete managed transaction'
        [ ! -e "$S/etc/exynos4-google-services/installed.json" ] ||
            fail 'installed managed package lacks its add-on script'
        unmount_system
        write_record "$SESSION/mode" legacy
        exec /sbin/sh /tmp/install/bin/backuptool.sh backup "$SYSTEM" "$TYPE"
    fi
    check_addon "$addon_path" || fail 'unqualified Exynos4 add-on'
    stock_lineage=0
    for entry in "$S"/addon.d/*.sh; do
        case "$entry" in
        "$addon_path") ;;
        "$S/addon.d/50-lineage.sh")
            check_lineage_addon "$entry" || fail 'unqualified Lineage add-on'
            stock_lineage=1 ;;
        *) fail 'unqualified additional add-on in managed transaction' ;;
        esac
    done
    check_data
    [ ! -e "$STATE" ] && [ ! -L "$STATE" ] || fail 'existing durable backup; inspect it in recovery'
    free=$(df -Pk /data | awk 'NR==2 {print $4}')
    case "$free" in ''|*[!0-9]*) fail 'unknown USERDATA free space' ;; esac
    [ "$free" -ge 327680 ] || fail 'insufficient USERDATA backup space'
    mkdir -m 0700 "$STATE" "$STATE/backup"
    cp "$addon_path" "$STATE/$ADDON"
    check_addon "$STATE/$ADDON" || fail 'script backup verification failed'
    owner=$(stat -c '%u:%g:%a' "$addon_path")
    case "$owner" in 0:0:644|0:0:755) ;; *) fail 'unexpected add-on owner or mode' ;; esac
    label_is_system_file "$addon_path" || fail 'unexpected add-on SELinux label'
    if [ "$stock_lineage" = 1 ]; then
        # The exact standard Lineage script preserves only /system/etc/hosts.
        hosts=$S/etc/hosts
        regular_file "$hosts" && [ "$(stat -c '%u:%g:%a' "$hosts")" = 0:0:644 ] &&
            label_is_system_file "$hosts" || fail 'unexpected Lineage hosts file'
        cp "$hosts" "$STATE/lineage-hosts"
        hosts_hash=$(digest "$hosts")
        [ "$(digest "$STATE/lineage-hosts")" = "$hosts_hash" ] || fail 'hosts backup mismatch'
        write_record "$STATE/lineage-hosts-sha256" "$hosts_hash"
    fi
    write_record "$STATE/metadata" "$owner"
    write_record "$STATE/target" "$TARGET"
    run_stage pre-backup
    run_stage backup
    run_stage post-backup
    [ "$(read_record "$STATE/backup/$ADDON_STATE")" = READY ] || fail 'add-on backup not READY'
    write_record "$STATE/phase" BACKUP_VERIFIED
    write_record "$SESSION/mode" managed
    unmount_system
    ;;
restore)
    private_dir "$SESSION" || fail 'missing checked OTA session'
    mode=$(read_record "$SESSION/mode")
    if [ "$mode" = legacy ]; then
        exec /sbin/sh /tmp/install/bin/backuptool.sh restore "$SYSTEM" "$TYPE"
    fi
    [ "$mode" = managed ] || fail 'unknown checked OTA session'
    verify_enrollment
    [ "$(read_record "$STATE/phase")" = BACKUP_VERIFIED ] || fail 'invalid restore phase'
    mount_system rw
    check_target
    write_record "$STATE/phase" RESTORE_PENDING
    run_stage pre-restore
    run_stage restore
    run_stage post-restore
    [ "$(read_record "$STATE/backup/$ADDON_STATE")" = VALIDATED ] || fail 'payload not VALIDATED'
    if [ -e "$STATE/lineage-hosts" ]; then
        check_lineage_addon "$S/addon.d/50-lineage.sh" || fail 'target Lineage add-on changed'
        hosts=$S/etc/hosts
        regular_file "$hosts" || fail 'unsafe target hosts file'
        hosts_hash=$(read_record "$STATE/lineage-hosts-sha256")
        regular_file "$STATE/lineage-hosts" &&
            [ "$(digest "$STATE/lineage-hosts")" = "$hosts_hash" ] || fail 'hosts backup mismatch'
        host_temp=$hosts.checked-ota.tmp
        (set -C; cat "$STATE/lineage-hosts" > "$host_temp") || fail 'copy hosts file failed'
        chmod 0644 "$host_temp"
        chown 0:0 "$host_temp"
        chcon u:object_r:system_file:s0 "$host_temp"
        [ "$(digest "$host_temp")" = "$hosts_hash" ] || fail 'hosts copy mismatch'
        sync
        mv "$host_temp" "$hosts"
    fi
    plain_path "$S/addon.d" && [ -d "$S/addon.d" ] || fail 'unsafe target addon.d'
    destination=$S/addon.d/$ADDON
    [ ! -e "$destination" ] && [ ! -L "$destination" ] || fail 'foreign target add-on script'
    temp=$destination.checked-ota.tmp
    (set -C; cat "$STATE/$ADDON" > "$temp") || fail 'copy add-on script failed'
    owner=$(read_record "$STATE/metadata")
    case "$owner" in 0:0:644|0:0:755) ;; *) fail 'invalid recorded add-on metadata' ;; esac
    chmod "${owner##*:}" "$temp"
    chown 0:0 "$temp"
    chcon u:object_r:system_file:s0 "$temp"
    check_addon "$temp" || fail 'add-on copy hash mismatch'
    sync
    mv "$temp" "$destination"
    check_addon "$destination" &&
        [ "$(stat -c '%u:%g:%a' "$destination")" = "$owner" ] &&
        label_is_system_file "$destination" ||
        fail 'add-on copy metadata mismatch'
    write_record "$STATE/phase" RESTORE_VERIFIED
    unmount_system
    ;;
finalize)
    private_dir "$SESSION" || fail 'missing checked OTA session'
    mode=$(read_record "$SESSION/mode")
    if [ "$mode" = legacy ]; then exit 0; fi
    [ "$mode" = managed ] || fail 'unknown checked OTA session'
    verify_enrollment
    [ "$(read_record "$STATE/phase")" = RESTORE_VERIFIED ] || fail 'restore not verified before BOOT completion'
    mount_system rw
    check_target
    check_addon "$S/addon.d/$ADDON" &&
        [ "$(stat -c '%u:%g:%a' "$S/addon.d/$ADDON")" = "$(read_record "$STATE/metadata")" ] &&
        label_is_system_file "$S/addon.d/$ADDON" ||
        fail 'add-on script integrity failure after BOOT write'
    if [ -e "$STATE/lineage-hosts" ]; then
        regular_file "$S/etc/hosts" &&
            [ "$(digest "$S/etc/hosts")" = "$(read_record "$STATE/lineage-hosts-sha256")" ] &&
            [ "$(stat -c '%u:%g:%a' "$S/etc/hosts")" = 0:0:644 ] &&
            label_is_system_file "$S/etc/hosts" || fail 'Lineage hosts integrity failure'
    fi
    run_stage post-restore
    unmount_system
    write_record "$STATE/phase" COMPLETE
    # Keep the transaction until explicitly cleaned by the prototype operator.
    # This leaves a durable audit and does not erase the only verified backup.
    printf 'Exynos4 checked OTA: completed; durable backup retained\n'
    ;;
*) fail 'unknown checked OTA phase' ;;
esac
