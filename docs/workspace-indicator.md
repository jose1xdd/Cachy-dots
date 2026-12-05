# Selector dinámico de escritorios

El plasmoide org.cachydots.workspace-indicator ocupa el inicio del panel superior, antes del espaciador izquierdo. El lanzador Kickoff se quitó del panel para dejar la cápsula centrada en el selector. El lanzador de aplicaciones del dock permanece disponible. Los siete escritorios se nombran Espacio 1 a Espacio 7.

## Datos y comportamiento

- Un plugin C++ local expone TaskManager::VirtualDesktopInfo para consultar y cambiar los UUID, nombres y escritorio activo reales de KWin Wayland. No altera KWin ni instala efectos.
- Cada indicador usa un TaskManager.TasksModel filtrado por el UUID de su escritorio. Se incluyen ventanas minimizadas, se excluyen ventanas SkipPager, y las ventanas en todos los escritorios siguen el filtrado nativo de TaskManager. Los escritorios ocupados se representan con su número y un punto violeta pequeño; los vacíos, con un punto tenue; el activo se resalta en lavanda.
- El botón de capas abre una vista general compacta con el nombre, número, estado e iconos reales de las aplicaciones de cada escritorio. El botón «+» crea el siguiente escritorio; desde las tarjetas se cambia de escritorio con clic. El botón de quitar solo aparece en escritorios vacíos y desaparece si queda uno solo; no cierra aplicaciones ni ventanas.
- Clic cambia de escritorio; Mayús + clic asigna la ventana activa al UUID de destino mediante TaskManager.TasksModel.requestVirtualDesktops() y cambia a ese escritorio. Clic derecho permite añadir un escritorio y quitar el seleccionado únicamente si está vacío.
- Rueda cambia al escritorio anterior o siguiente.
- El script local cachy-workspace-follow usa workspace.activeWindow, workspace.desktops y workspace.currentDesktop para que Meta + Mayús + 1…7 mueva y siga la ventana.
- Meta + 1…7 cambia a un escritorio existente o crea los espacios intermedios si se pide uno que aún no existe. La vista general también tiene un botón para añadir escritorio. El ajuste manual de cantidad conserva su sincronización propia. Se conservan Ctrl + F1…F4 y Meta + F1…F4 como alternativas. El conflicto del dock se resolvió moviendo sus accesos directos a Meta + Alt + 1…7. Meta + Tab abre Overview; Alt + Tab permanece como recorrido de ventanas. Meta + Ctrl + Left/Right conserva la navegación nativa existente.
- La opción de cantidad configura los escritorios reales, no una lista ficticia. La QML ajusta un escritorio por señal temporal y se detiene al alcanzar el valor seleccionado.
- El fullRepresentation contiene el overview activado por el botón de capas; los indicadores compactos conservan el clic directo para cambiar de escritorio.

## Escritorio inicial de sesión

El instalador también coloca `cachy-start-on-first-desktop.sh` en
`~/.config/autostart-scripts/`. Tras restaurar la sesión, el script lee el UUID
del primer escritorio desde `kwinrc` y selecciona ese escritorio mediante la
propiedad `org.kde.KWin.VirtualDesktopManager.current` de KWin. Así el inicio
queda en Espacio 1 incluso si la sesión anterior se cerró en otro espacio. El
script no cambia el número ni los nombres de escritorios.

El instalador respalda cualquier script previo con ese nombre junto a los
respaldos del selector; `rollback-workspace-indicator.sh` lo restaura o elimina
el que instaló el proyecto.

## Instalación y actualización

    ./scripts/install-workspace-indicator.sh

Instala el plasmoide y el script en rutas de usuario, compila el plugin QML local, aplica siete escritorios reales, los nombra en español, configura los atajos mediante KGlobalAccel y agrega el widget al panel superior. No instala paquetes ni modifica archivos de /usr.

El instalador conserva las configuraciones anteriores en:

    ~/.local/state/cachy-dots/workspace-indicator-backups/<fecha>/

Antes de cada ejecución se guardan plasma-org.kde.plasma.desktop-appletsrc, kwinrc, kglobalshortcutsrc y cualquier paquete local anterior. El marcador del respaldo más reciente queda en ~/.config/cachy-workspace-indicator-last-backup.

## Restauración

    ./scripts/rollback-workspace-indicator.sh

Restaura el panel, KWin, nombres y atajos desde el último respaldo y descarga el script. KWin migra las ventanas que estuvieran en escritorios adicionales al reducir el conteo.

## Dependencias y compatibilidad

Requiere Plasma 6, Qt 6 con módulos de desarrollo Core y QML, TaskManager QML y headers/biblioteca de libtaskmanager, CMake, compilador C++, qdbus6, kwriteconfig6 y Python con dbus-python. Se verificó en Plasma/KWin 6.8.3 y Qt 6.12 sobre Wayland. El script usa la API de scripts de KWin 6, sin modificar el compositor ni instalar efectos.

La vista general es una representación QML local del plasmoide que consulta TaskManager. No usa miniaturas; muestra nombres e iconos reales y permite retirar solo escritorios vacíos.

## Validación visual registrada

Capturas reales con Spectacle, sesión Wayland y el panel activo (guardadas fuera del repositorio en /tmp/cachy-workspace-validation/):

- Capturas previas al modo Omarchy: `after-workspace-final-active-20261125-010749.png`, `after-workspace-empty-20261125-010538.png`, `after-workspace-single-app-20261125-010611.png`, `after-workspace-multiple-apps-20261125-010630.png` y `after-workspace-move-follow-20261125-010702.png`.

La captura real de la variante Omarchy (`/tmp/cachy-workspace-validation/after-remove-white-launcher-20261125-081956.png`) muestra el panel superior sin Kickoff, con capas, separador, número activo en lavanda y puntos para escritorios vacíos. La vista overview quedó implementada, pero no pude abrirla mediante automatización: el acceso a `/dev/uinput` requiere privilegios que esta sesión no tiene. Para completar la validación visual de esa vista, hace falta una captura manual con el botón de capas abierto.
