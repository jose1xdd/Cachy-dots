var plasma = getApiVersion(1);
var launchers = "@LAUNCHERS@";
var wallpaper = "@WALLPAPER@";
var appGridIcon = "@APP_GRID_ICON@";
var showWidgets = @SHOW_WIDGETS@;
var panelDefinitions = [];
var dockApplets = [];
var launcherEntries = launchers ? launchers.split(",") : [];
dockApplets.push({
    "config": {
        "/General": {
            "customButtonImage": "",
            "icon": appGridIcon,
            "useCustomButtonImage": "false"
        },
        "/Shortcuts": { "global": "" }
    },
    "plugin": "dev.xarbit.appgrid.panel"
});
dockApplets.push({
    "config": {
        "/General": {
            "groupingStrategy": "1",
            "indicateAudioStreams": "true",
            "launchers": launchers,
            "maxStripes": "1",
            "showOnlyCurrentActivity": "false",
            "showOnlyCurrentDesktop": "false",
            "showOnlyCurrentScreen": "false"
        }
    },
    "plugin": "org.kde.plasma.icontasks"
});

panelDefinitions.push({
        "alignment": "left",
    "applets": [
        {
            "config": { "/General": { "expanding": "true" } },
            "plugin": "org.kde.plasma.panelspacer"
        },
        {
            "config": {
                "/Appearance": {
                    "autoFontAndSize": "false",
                    "dateDisplayFormat": "1",
                    "dateFormat": "custom",
                    "customDateFormat": "ddd d MMM",
                    "fontFamily": "Noto Sans",
                    "fontSize": "9",
                    "showDate": "true",
                    "showSeconds": "0",
                    "use24hFormat": "2"
                }
            },
            "plugin": "org.kde.plasma.digitalclock"
        },
        {
            "config": { "/General": { "expanding": "true" } },
            "plugin": "org.kde.plasma.panelspacer"
        },
        { "config": { "/General": { "scaleIconsToFit": "false" } }, "plugin": "org.kde.plasma.systemtray" },
        {
            "config": {
                "/Appearance": {
                    "layout": "1",
                    "icon": "preferences-system-symbolic",
                    "scale": "100",
                    "floatingTiles": "false",
                    "transparency": "true",
                    "transparencyLevel": "78",
                    "useCustomButtonImage": "false",
                    "preferChangeGlobalTheme": "false",
                    "showBattery": "false"
                }
            },
            "plugin": "org.liquidglass.controlcenter"
        }
    ],
    "config": {
        "/": {
            "formfactor": "2",
            "immutability": "1",
            "lastScreen": "0",
            "wallpaperplugin": "org.kde.image"
        }
    },
    "floating": false,
    "floatingApplets": false,
    "height": 1.5555555555555556,
    "hiding": "normal",
    "lengthMode": "fill",
    "location": "top",
    "maximumLength": 100,
    "minimumLength": 100,
    "offset": 0,
    "opacity": "translucent"
});

panelDefinitions.push({
    "alignment": "center",
    "applets": dockApplets,
    "config": {
        "/": {
            "formfactor": "2",
            "immutability": "1",
            "lastScreen": "0",
            "wallpaperplugin": "org.kde.image"
        }
    },
    "floating": true,
    "floatingApplets": false,
    "height": 3.25,
    "hiding": "autohide",
    "lengthMode": "fit",
    "location": "bottom",
    "maximumLength": 90,
    "minimumLength": 15,
    "offset": 0,
    "opacity": "adaptive"
});

if (showWidgets) {
    panelDefinitions.push({
        "alignment": "center",
        "applets": [
            { "config": {}, "plugin": "org.kde.plasma.systemmonitor.cpu" },
            { "config": {}, "plugin": "org.kde.plasma.systemmonitor.memory" },
            { "config": {}, "plugin": "org.kde.plasma.systemmonitor.net" }
        ],
        "config": {
            "/": {
                "formfactor": "3",
                "immutability": "1",
                "lastScreen": "0",
                "wallpaperplugin": "org.kde.image"
            }
        },
        "floating": true,
        "floatingApplets": false,
        "height": 3.0,
        "hiding": "autohide",
        "lengthMode": "fit",
        "location": "left",
        "maximumLength": 70,
        "minimumLength": 20,
        "offset": 0,
        "opacity": "adaptive"
    });

    panelDefinitions.push({
        "alignment": "center",
        "applets": [
            { "config": {}, "plugin": "org.kde.plasma.digitalclock" },
            { "config": {}, "plugin": "org.kde.plasma.mediacontroller" },
            { "config": {}, "plugin": "org.kde.plasma.weather" }
        ],
        "config": {
            "/": {
                "formfactor": "3",
                "immutability": "1",
                "lastScreen": "0",
                "wallpaperplugin": "org.kde.image"
            }
        },
        "floating": true,
        "floatingApplets": false,
        "height": 3.0,
        "hiding": "autohide",
        "lengthMode": "fit",
        "location": "right",
        "maximumLength": 70,
        "minimumLength": 20,
        "offset": 0,
        "opacity": "adaptive"
    });
}

var layout = {
    "desktops": [
        {
            "applets": [],
            "config": {
                "/": {
                    "formfactor": "0",
                    "immutability": "1",
                    "lastScreen": "0",
                    "wallpaperplugin": "org.kde.image"
                },
                "/Wallpaper/org.kde.image/General": {
                    "Image": wallpaper
                }
            },
            "wallpaperPlugin": "org.kde.image"
        }
    ],
    "panels": panelDefinitions,
    "serializationFormatVersion": "1"
};

// Preserve existing panel IDs and user-created panels. The installer applies
// the top-bar preset in place; this serialized layout remains available for a
// clean first-time setup only.
var existingPanels = panels();
if (existingPanels.length === 0) {
    plasma.loadSerializedLayout(layout);
}
