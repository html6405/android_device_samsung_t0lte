# SPDX-License-Identifier: Apache-2.0
"""Standard GT-N7105 block OTAs and an explicitly selected local add-on prototype."""

import json
from pathlib import Path
import re

import common


_SYSTEM = "/dev/block/platform/dw_mmc/by-name/SYSTEM"
_BOOT_SYSTEM_BYTES = 2147483648
_WRAPPER = "exynos4-checked-addon.sh"
_OPT_IN = "exynos4_checked_addon"


def _enabled(info):
    choice = info.extras.get(_OPT_IN)
    if choice is not None and choice != "1":
        raise ValueError(f"{_OPT_IN} requires the exact value 1")
    return choice == "1"


def _emit(info, args, failure):
    call = ", ".join(json.dumps(arg) for arg in args)
    info.script.AppendExtra(
        f"assert(run_program({call}) == \"0\" || abort({json.dumps(failure)}));"
    )


def _target_incremental(info):
    value = common.BuildInfo(info.info_dict, None).GetBuildProp("ro.build.version.incremental")
    if not re.fullmatch(r"eng\.html64\.[A-Za-z0-9._-]+", value):
        raise ValueError("Checked t0lte OTA requires a pinned HTML6405 target incremental")
    return value


def FullOTA_Assertions(info):
    if not _enabled(info):
        return
    opts = common.OPTIONS
    target = common.BuildInfo(info.info_dict, None)
    if (not opts.backuptool or opts.two_step or opts.wipe_user_data or
            info.info_dict.get("use_dynamic_partitions") == "true"):
        raise ValueError("Checked t0lte OTA requires a full non-A/B data-preserving OTA with backup")
    if int(info.info_dict.get("system_size", 0)) != _BOOT_SYSTEM_BYTES:
        raise ValueError("Checked t0lte OTA requires an explicit 2 GiB target filesystem")
    if target.GetBuildProp("ro.exynos4.microg.signinginfo") != "1":
        raise ValueError("Checked t0lte OTA requires the approved SigningInfo implementation")
    _target_incremental(info)
    command = (
        'test "$(getprop ro.product.model)" = GT-N7105 && '
        'test "$(getprop ro.product.device)" = t0lte || exit 1; '
        f"device={_SYSTEM}; "
        'test -b "$device" && test "$(readlink -f "$device")" = /dev/block/mmcblk0p13 || exit 1; '
        'if command -v blockdev >/dev/null 2>&1; then size=$(blockdev --getsz "$device") || exit 1; '
        'else size=$(/sbin/busybox blockdev --getsz "$device") || exit 1; fi; '
        'test "$size" = 4194304'
    )
    _emit(info, ["/sbin/sh", "-c", command],
          "Checked prototype requires the verified GT-N7105 2 GiB SYSTEM layout.")


def FullOTA_InstallBegin(info):
    if _enabled(info):
        wrapper = Path(__file__).with_name("checked-addon.sh")
        if not wrapper.is_file():
            raise ValueError("Use --device_specific with the t0lte source releasetools directory")
        common.ZipWriteStr(info.output_zip, f"install/bin/{_WRAPPER}", wrapper.read_bytes())


def _stage(info, command):
    _emit(info, ["/sbin/sh", f"/tmp/install/bin/{_WRAPPER}", command, _SYSTEM, "ext4",
                 _target_incremental(info)],
          f"Checked add-on {command} failed. Remain in recovery and preserve the backup.")


def FullOTA_RunBackup(info, command, sysmount, dynamic):
    if not _enabled(info):
        return False
    fstab = info.script.fstab.get(sysmount)
    if dynamic or fstab is None or fstab.device != _SYSTEM or fstab.fs_type != "ext4":
        raise ValueError("Unexpected checked t0lte SYSTEM mapping")
    if command not in ("backup", "restore"):
        raise ValueError("Unexpected checked t0lte add-on command")
    _stage(info, command)
    return True


def FullOTA_InstallEnd(info):
    if _enabled(info):
        _stage(info, "finalize")


def IncrementalOTA_Assertions(info):
    if _enabled(info):
        raise ValueError("Incremental OTAs have not been qualified for checked add-on preservation")
