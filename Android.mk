LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),OPWWE231)
include $(call all-subdir-makefiles,$(LOCAL_PATH))
endif