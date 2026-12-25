#!/bin/bash

exec >> "$HOME/.kwallet-init.log" 2>&1

echo "================================"
echo "Started at $(date)"
echo "PAM socket: $PAM_KWALLET5_LOGIN"
echo "Wayland display: $WAYLAND_DISPLAY"

echo "Socket status:"
ss -xlpn | /usr/bin/grep kwallet

/usr/lib/pam_kwallet_init

echo "Exit code: $?"
echo "Finished at $(date)"
