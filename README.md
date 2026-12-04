# Pixie

A small SDDM theme inspired by the GNOME (GDM) login screen.

- Dark grey background, centered clock, blue user cards
- Every user is listed, there is no "Not listed?" entry
- Password field, error message, session selector and power menu
- No animations
- No extra dependencies: `Main.qml` only imports `QtQuick`, which SDDM already requires

## Install

```
sudo cp -r pixie /usr/share/sddm/themes/
sudo mkdir -p /etc/sddm.conf.d
printf '[Theme]\nCurrent=pixie\n' | sudo tee /etc/sddm.conf.d/theme.conf
```

SDDM reads the files of `/etc/sddm.conf.d/` in alphabetical order and the last
one wins. If another file also sets `Current=`, check which one is applied:

```
grep -r Current /etc/sddm.conf /etc/sddm.conf.d/
```

Restart SDDM or reboot to see the change (`sudo systemctl restart sddm` ends
the current session).

## Test without logging out

```
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/pixie
```

Use `sddm-greeter` instead on a Qt5 setup. The
`QLocalSocket::connectToServer: Invalid name` message is normal in test mode.

## Uninstall

```
sudo rm -r /usr/share/sddm/themes/pixie
sudo rm /etc/sddm.conf.d/theme.conf
```
