#!/bin/bash
set -euo pipefail

# Convert the clipboard contents to text-only.
# On Linux, set this up as a keyboard shortcut such as Shift+Ctrl+F.
# On Windows, use Steve Miller's PureText: https://stevemiller.net/puretext/
# or https://apps.microsoft.com/detail/9PKJV6319QTL

xsel -b | xsel -ib
