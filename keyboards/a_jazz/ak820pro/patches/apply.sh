#!/usr/bin/env bash
# Copyright 2026 isycat
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Apply the AK820 Pro patches to the lib/chibios-contrib submodule.
#
#   keyboards/a_jazz/ak820pro/patches/apply.sh          apply what is missing
#   keyboards/a_jazz/ak820pro/patches/apply.sh --check  report only, exit 1 if any is missing
#
# Safe to run more than once: patches that are already applied are skipped.
# `git submodule update` resets the submodule and drops them; run this again
# after it. post_rules.mk runs --check on every build.

set -u

mode=apply
case "${1:-}" in
    --check) mode=check ;;
    "") ;;
    *) echo "usage: $0 [--check]" >&2; exit 2 ;;
esac

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
qmk_home="$(cd "$here/../../../.." && pwd)"
target="$qmk_home/lib/chibios-contrib"

if [ ! -e "$target/.git" ]; then
    echo "ak820pro: $target is not checked out. Run: qmk git-submodule" >&2
    exit 1
fi

# The SN32 CT PWM sources are CRLF upstream and the patches are stored LF,
# so context is matched with --ignore-whitespace.
git_apply() {
    git -C "$target" apply --ignore-whitespace "$@"
}

missing=0
for patch in "$here"/chibios-contrib/*.patch; do
    name="$(basename "$patch")"
    if git_apply --reverse --check "$patch" 2>/dev/null; then
        [ "$mode" = apply ] && echo "ak820pro: $name already applied"
    elif git_apply --check "$patch" 2>/dev/null; then
        if [ "$mode" = check ]; then
            echo "ak820pro: $name is not applied" >&2
            missing=1
        else
            git_apply "$patch" && echo "ak820pro: applied $name" || exit 1
        fi
    else
        echo "ak820pro: $name neither applies nor is applied." >&2
        echo "          lib/chibios-contrib has other changes; reset it with" >&2
        echo "          git -C lib/chibios-contrib checkout -- . and run this again." >&2
        exit 1
    fi
done

exit $missing
