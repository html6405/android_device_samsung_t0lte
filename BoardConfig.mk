#
# Copyright (C) 2013 The CyanogenMod Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

# This variable is set first, so it can be overridden
# by BoardConfigVendor.mk
-include device/samsung/smdk4412-common/BoardCommonConfig.mk
-include device/samsung/smdk4412-qcom-common/BoardCommonConfig.mk

-include device/samsung/t0lte/BoardCommonConfig.mk

BOARD_KERNEL_CMDLINE := $(filter-out console=%,$(BOARD_KERNEL_CMDLINE)) console=null

# Named firmware and tombstones mounts need real mount points.
BOARD_ROOT_EXTRA_FOLDERS += firmware tombstones
BOARD_ROOT_EXTRA_SYMLINKS := $(filter-out /data/tombstones:/tombstones,$(BOARD_ROOT_EXTRA_SYMLINKS))
BOARD_SEPOLICY_M4DEFS += target_exynos4_partition_layout=t0lte
TARGET_RELEASETOOLS_EXTENSIONS := device/samsung/t0lte/releasetools

# Test artifact for the verified GT-N7105 with a 2 GiB SYSTEM partition.
ifeq ($(EXYNOS4_T0LTE_CHECKED_OTA),true)
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 2147483648
endif

# GPS
BOARD_GPS_SET_PRIVACY := true

# Restrict the Melfas wake controls to the t0lte power HAL.
BOARD_VENDOR_SEPOLICY_DIRS += device/samsung/t0lte/selinux/dt2w/vendor
