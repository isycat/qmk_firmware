# This board needs patches to lib/chibios-contrib (see patches/). Without them
# the build either fails deep inside ChibiOS or, worse, links firmware with
# broken RGB or a hanging LCD. Stop early with a clear message instead.
# Set AK820PRO_SKIP_PATCH_CHECK=yes to bypass (e.g. a tree with no git).
ifneq ($(strip $(AK820PRO_SKIP_PATCH_CHECK)),yes)
    AK820PRO_PATCH_DIR := $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))/patches
    ifneq ($(shell bash $(AK820PRO_PATCH_DIR)/apply.sh --check >/dev/null 2>&1 && echo ok),ok)
        $(error AK820 Pro: the lib/chibios-contrib patches are not applied. Run keyboards/a_jazz/ak820pro/patches/apply.sh first)
    endif
endif
