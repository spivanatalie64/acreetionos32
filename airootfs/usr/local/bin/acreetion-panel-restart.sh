#!/usr/bin/env bash
# Work around the xfce4-panel/xfconfd startup race on this image.
#
# Evidence (QEMU boot tests): the panel started by xfce4-session comes
# up with zero plugins (empty bar) on every boot, while the same panel
# restarted minutes later loads every plugin correctly. At session
# start the panel queries its config before xfconfd has finished
# loading the channel files and reads an empty plugin-ids/types view;
# it never re-reads them afterwards. Waiting until the panel config is
# actually readable via xfconf, then restarting the panel over D-Bus,
# makes the session panel load the configured plugins deterministically.
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
  if xfconf-query -c xfce4-panel -p /panels/panel-1/plugin-ids 2>/dev/null | grep -q "array with"; then
    break
  fi
  sleep 0.5
done
xfce4-panel --restart
