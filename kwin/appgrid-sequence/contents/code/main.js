function showDock() {
    print("CACHY_APPGRID_KWIN_META_CALLBACK");
    callDBus(
        "org.cachy.dots.AppGridSequence",
        "/org/cachy/dots/AppGridSequence",
        "org.cachy.dots.AppGridSequence",
        "ShowDock"
    );
}

registerShortcut(
    "Cachy-dots AppGrid sequence",
    "Show dock, then open AppGrid",
    "Meta",
    showDock
);
