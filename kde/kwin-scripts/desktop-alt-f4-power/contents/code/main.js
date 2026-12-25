/*
    KWin Script: Desktop Alt+F4 Power Prompt
    Closes the active window when an application window is focused.
    When on the desktop with no open/visible app window, triggers KDE Plasma's
    power prompt (Shut Down, Restart, Sleep, Log Out).
*/

function isVisibleAppWindow(window) {
    if (!window) {
        return false;
    }
    if (window.desktopWindow || window.dock || window.popupWindow || window.skipTaskbar) {
        return false;
    }
    if (window.minimized) {
        return false;
    }
    const desktop = workspace.currentDesktopForScreen(window.output);
    if (window.desktops && window.desktops.length > 0 && !window.desktops.includes(desktop)) {
        return false;
    }
    if (window.activities && window.activities.length > 0 && !window.activities.includes(workspace.currentActivity)) {
        return false;
    }
    return true;
}

function hasAnyVisibleApp() {
    const windows = workspace.windowList();
    for (let i = 0; i < windows.length; i++) {
        if (isVisibleAppWindow(windows[i])) {
            return true;
        }
    }
    return false;
}

function onDesktopAltF4() {
    const win = workspace.activeWindow;
    if (win && !win.desktopWindow && !win.dock) {
        if (win.closeable) {
            win.closeWindow();
        }
        return;
    }

    if (!win || win.desktopWindow || !hasAnyVisibleApp()) {
        callDBus("org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt", "promptAll");
    }
}

registerShortcut(
    "DesktopAltF4PowerPrompt",
    "Close Window or Show Power Prompt on Desktop",
    "Alt+F4",
    onDesktopAltF4
);
