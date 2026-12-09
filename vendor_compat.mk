# SPDX-License-Identifier: Apache-2.0

_t0lte_vendor_path := $(LOCAL_PATH)
include vendor/samsung/t0lte/t0lte-vendor.mk
LOCAL_PATH := $(_t0lte_vendor_path)
_t0lte_vendor_path :=

# Use the common staged RIL as the only producer for this destination.
PRODUCT_COPY_FILES := $(filter-out %:vendor/lib/libsec-ril.so,$(PRODUCT_COPY_FILES))
PRODUCT_PACKAGES += exynos_qcom_libsec_ril_compat smdk4412_libcutils_compat
