#!/bin/sh

# Copyright (c) 2026, Vitaly Chipounov
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.


# Turns crash dumps on or off in the disk image of an application.
#
# The final base images have crash dumps disabled. This script enables them for
# the installation of the application, so that check_install_step.sh can find
# them. The settings are the same as in 01_post_install/15-cleanup.cmd.

set -e

if [ $# -ne 3 ]; then
    echo "Usage: $0 on|off disk_image os_version"
    exit 1
fi

MODE="$1"
DISK="$2"
OS_VERSION="$3"

CRASH_CONTROL='HKEY_LOCAL_MACHINE\SYSTEM\ControlSet001\Control\CrashControl'
MEMORY='HKEY_LOCAL_MACHINE\SYSTEM\ControlSet001\Control\Session Manager\Memory Management'

# Prints a string as UTF-16 bytes for a .reg file
utf16() {
    printf '%s\0\0' "$1" | iconv -f ASCII -t UTF-16LE | od -An -v -tx1 | tr -d '\n' | sed 's/^ //; s/ /,/g'
}

print_settings() {
    printf 'Windows Registry Editor Version 5.00\n\n[%s]\n' "$CRASH_CONTROL"

    case "$MODE-$OS_VERSION" in
        on-xp*)
            # Windows XP can write dumps only to the pagefile
            printf '"CrashDumpEnabled"=dword:00000002\n\n[%s]\n' "$MEMORY"
            printf '"PagingFiles"=hex(7):%s\n' "$(utf16 'c:\pagefile.sys 2050 2050')"
            ;;
        off-xp*)
            printf '"CrashDumpEnabled"=dword:00000003\n\n[%s]\n' "$MEMORY"
            printf '"PagingFiles"=hex(7):00,00\n'
            ;;
        on-*)
            printf '"DedicatedDumpFile"="c:\\\\crash.dmp"\n'
            printf '"DumpFileSize"=dword:00000800\n'
            printf '"IgnorePagefileSize"=dword:00000001\n'
            ;;
        off-*)
            printf '"DedicatedDumpFile"=-\n"DumpFileSize"=-\n"IgnorePagefileSize"=-\n'
            ;;
    esac
}

case "$MODE" in
    on|off) ;;
    *) echo "Invalid mode $MODE" >&2; exit 1 ;;
esac

REG_FILE="$(mktemp)"
trap 'rm -f "$REG_FILE"' EXIT
print_settings > "$REG_FILE"
virt-win-reg "$DISK" --merge "$REG_FILE"

if [ "$MODE" = "off" ]; then
    guestfish --format=raw -a "$DISK" -i rm-f /crash.dmp : rm-f /pagefile.sys
fi
