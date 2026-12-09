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

LOCAL_PATH := device/samsung/t0lte

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.telephony.gsm.xml:vendor/etc/permissions/android.hardware.telephony.gsm.xml

PRODUCT_COPY_FILES += $(LOCAL_PATH)/rootdir/t0lte-modem-staging.rc:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/init/t0lte-modem-staging.rc

# Include common makefile
$(call inherit-product, device/samsung/t0lte/common.mk)

# t0lte-only Melfas DT2W; other models retain their existing power backend.
PRODUCT_PACKAGES += power.t0ltedt2w
PRODUCT_VENDOR_PROPERTIES += ro.hardware.power=t0ltedt2w
DEVICE_PACKAGE_OVERLAYS += device/samsung/t0lte/overlay-dt2w
PRODUCT_COPY_FILES += \
    device/samsung/t0lte/configs/t0lte-dt2w.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/t0lte-dt2w.rc \
    device/samsung/t0lte/configs/sec_touchscreen.kl:$(TARGET_COPY_OUT_VENDOR)/usr/keylayout/sec_touchscreen.kl
