//@ pragma UseQApplication
import QtQuick
import Quickshell
import qs.bar
import qs.notifications
import qs.launcher
import qs.lock
import qs.polkit
import qs.screensaver
import qs.keybinds

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }

    Popups {}
    Launcher {}
    Lock {}
    Polkit {}
    Screensaver {}
    Keybinds {}
}
