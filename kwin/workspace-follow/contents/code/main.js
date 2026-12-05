// SPDX-License-Identifier: GPL-3.0-or-later
// KWin 6 script API: keep the selected window and workspace objects native.

let pendingActivationPosition = -1;
let pendingAction = "";
let pendingWindow = null;

function clearPendingAction() {
    pendingActivationPosition = -1;
    pendingAction = "";
    pendingWindow = null;
}

function moveActiveWindowAndFollow(position) {
    const desktops = workspace.desktops;
    const window = workspace.activeWindow;
    if (!window || position < 0 || position >= 20) {
        return;
    }

    if (position < desktops.length) {
        const desktop = desktops[position];
        window.desktops = [desktop];
        workspace.currentDesktop = desktop;
        clearPendingAction();
        return;
    }

    pendingActivationPosition = position;
    pendingAction = "move";
    pendingWindow = window;
    createPendingDesktop();
}

function activateOrCreateDesktop(position) {
    if (position < 0 || position >= 20) {
        return;
    }

    if (position < workspace.desktops.length) {
        clearPendingAction();
        workspace.currentDesktop = workspace.desktops[position];
        return;
    }

    pendingActivationPosition = position;
    pendingAction = "activate";
    pendingWindow = null;
    createPendingDesktop();
}

function createPendingDesktop() {
    if (pendingActivationPosition < 0 || pendingAction === "") {
        return;
    }

    const count = workspace.desktops.length;
    if (count > pendingActivationPosition) {
        const desktop = workspace.desktops[pendingActivationPosition];
        if (pendingAction === "move" && pendingWindow) {
            pendingWindow.desktops = [desktop];
        }
        workspace.currentDesktop = desktop;
        clearPendingAction();
        return;
    }

    if (count >= 20) {
        clearPendingAction();
        return;
    }

    workspace.createDesktop(count, "Espacio " + (count + 1));
}

workspace.desktopsChanged.connect(createPendingDesktop);

for (let i = 0; i < 7; ++i) {
    const position = i;
    registerShortcut(
        "CachyActivateOrCreateDesktop" + (position + 1),
        "Cambiar o crear el escritorio " + (position + 1),
        "",
        function () { activateOrCreateDesktop(position); }
    );
}

for (let i = 0; i < 7; ++i) {
    const position = i;
    registerShortcut(
        "CachyMoveAndFollowDesktop" + (position + 1),
        "Mover ventana y seguir al escritorio " + (position + 1),
        "Meta+Shift+" + (position + 1),
        function () { moveActiveWindowAndFollow(position); }
    );
}
