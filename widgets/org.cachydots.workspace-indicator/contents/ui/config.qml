import QtQuick
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    Controls.SpinBox {
        id: count
        Kirigami.FormData.label: i18n("Escritorios virtuales:")
        from: 1
        to: 20
        value: Plasmoid.configuration.workspaceCount
        onValueModified: Plasmoid.configuration.workspaceCount = value
    }
    Controls.SpinBox {
        id: iconLimit
        Kirigami.FormData.label: i18n("Máximo de iconos por escritorio:")
        from: 1
        to: 5
        value: Plasmoid.configuration.maxIcons
        onValueModified: Plasmoid.configuration.maxIcons = value
    }
    Controls.CheckBox { text: i18n("Mostrar iconos reales de aplicaciones"); checked: Plasmoid.configuration.showRealIcons; onToggled: Plasmoid.configuration.showRealIcons = checked }
    Controls.CheckBox { text: i18n("Mostrar punto en escritorios vacíos"); checked: Plasmoid.configuration.showEmptyDot; onToggled: Plasmoid.configuration.showEmptyDot = checked }
    Controls.CheckBox { text: i18n("Mostrar número en el escritorio activo vacío"); checked: Plasmoid.configuration.showActiveNumber; onToggled: Plasmoid.configuration.showActiveNumber = checked }
    Controls.CheckBox { text: i18n("Mostrar indicador de atención"); checked: Plasmoid.configuration.showAttention; onToggled: Plasmoid.configuration.showAttention = checked }
    Controls.CheckBox { text: i18n("Usar transiciones suaves"); checked: Plasmoid.configuration.animations; onToggled: Plasmoid.configuration.animations = checked }
    Controls.CheckBox { text: i18n("Cambiar escritorio con la rueda del ratón"); checked: Plasmoid.configuration.mouseWheel; onToggled: Plasmoid.configuration.mouseWheel = checked }
}
