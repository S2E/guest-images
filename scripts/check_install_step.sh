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


# Checks that the script of an installation step ran until its end and that the
# guest did not crash. If there is a crash dump on the disk, extracts it.
#
# QEMU runs with -no-reboot and exits normally when the guest crashes. Without
# this check, the build would continue with an incomplete image.
#
# The guest scripts write their commands to the serial port. The last one must
# be the shutdown command, or the message of 00-run-all-scripts.cmd.
# The shutdown may interrupt the script, which adds text (^C) after the command.

set -e

if [ $# -ne 2 ]; then
    echo "Usage: $0 disk_image output_prefix"
    exit 1
fi

DISK="$1"
SERIAL="$2_serial.txt"
SCREENSHOTS="$2_screenshots"
DUMP="$2_crash.dmp"

read_guest_file() {
    guestfish --ro --format=raw -a "$DISK" -i "$@"
}

rm -f "$DUMP"

# Windows XP writes the dump to the pagefile, the other versions to crash.dmp.
# These files start with PAGEDUMP or PAGEDU64 only if there was a crash. Windows
# would move the dump to MEMORY.DMP at the next boot, which does not happen here.
for f in /crash.dmp /pagefile.sys; do
    if [ "$(read_guest_file is-file "$f")" != "true" ]; then
        continue
    fi

    case "$(read_guest_file pread "$f" 8 0 | tr -d '\000')" in
        PAGEDUMP|PAGEDU64)
            read_guest_file download "$f" "$DUMP"
            fallocate --dig-holes "$DUMP" || true
            echo "The guest crashed. The crash dump is in $DUMP." >&2
            echo "Please check $SCREENSHOTS and $SERIAL for details." >&2
            exit 1
            ;;
    esac
done

if tr -d '\000\r' < "$SERIAL" | \
    grep -aqE '(>shutdown /[rs] /t 0|00-run-all-scripts\.cmd: finished\.)[[:space:]]*$'; then
    exit 0
fi

echo "The installation step did not complete. The guest may have crashed." >&2
echo "Please check $SCREENSHOTS and $SERIAL for details." >&2
exit 1
