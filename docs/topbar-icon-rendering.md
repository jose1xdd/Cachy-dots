# Nitidez de iconos de la barra superior

La auditoría se hizo en Plasma 6.8.3 y Qt 6.12, bajo Wayland, con el tema
`Reversal-dark`. El monitor DP-2 funciona a 1920×1080, escala 1× y DPR Qt 1.0;
no hay `QT_SCALE_FACTOR` ni escalado fraccional. El tema contiene recursos SVG
para la bandeja y no contiene iconos PNG/WebP que se estén ampliando.

La causa corregible estaba en las capas QML locales: la bandeja aumentaba los
iconos visibles a 1.2×, aplicaba otra escala al pulsarlos y hacía pulsar las
alertas mediante una transformación de escala. El selector rasterizaba su SVG
a dos veces el tamaño lógico y luego lo reducía. Esas operaciones filtraban la
textura final aunque la fuente fuera vectorial.

La bandeja solicita ahora una superficie de icono de 24 px lógicos. Los SVG de
Reversal tienen espacio transparente interno, por lo que su glifo visible queda
cerca de 18 px. Qt/Kirigami rasteriza los SVG para el DPR de la pantalla y no hay
transformaciones de escala sobre los iconos; los pulsos de atención usan opacidad
y mantienen el estado visual. Las celdas conservan un área clicable de 32×28 px
y el control de iconos ocultos tiene un área mínima de 24×26 px con el glifo
centrado. El selector solicita su SVG
al tamaño físico correspondiente al DPR y usa un trazo que conserva el grosor
visual al dibujarse a 18 px. El botón del Centro de control utiliza una superficie
SVG de 24 px, que dibuja un glifo visual cercano a 18 px sin cambiar su zona
clicable.

Los StatusNotifierItem visibles usan un glifo centrado de hasta 20 px dentro de
la misma zona clicable de 24 px. Esto evita ampliar los pixmaps de 20×20 de
algunas aplicaciones y reduce la diferencia óptica frente a iconos del tema con
trazos más estrechos. Los elementos de la bandeja desplegada mantienen su tamaño
normal.

Los iconos de red, Bluetooth, sonido y notificaciones visibles son recursos
del tema de iconos KDE y se cargan por nombre; `Reversal-dark` los provee como
SVG. Los elementos StatusNotifier conservan su prioridad de `IconName` sobre
`Icon` y sus estados/acciones. En la sesión auditada, Cachy-Update y Steam ya
estaban en `hiddenItems`; no se reemplazaron ni se eliminaron. El tercer SNI
activo entrega un pixmap de 20×20. Qt lo presenta en la superficie de 24 px;
esto puede implicar interpolación para ese único elemento StatusNotifier. Se
conserva su icono y acciones nativas, sin sustituir su contenido.

La geometría del panel no forma parte de este ajuste. Antes y después se
conservan el panel superior 707 a 28 px, ancho completo, anclado y sin cambios
en los escritorios, el reloj ni la bandeja.

## Aplicación y rollback

Los fuentes permanecen en `widgets/`. Para regenerar el plasmoid de bandeja se
usa `scripts/install-cachy-systemtray.sh`; el selector y el Centro de control
se distribuyen con sus instaladores existentes (`scripts/install-workspace-indicator.sh`
y `scripts/install-liquid-control-center.sh`). El respaldo de esta aplicación
se guarda bajo `~/.local/state/cachy-dots/icon-rendering-backup-*`, junto con
el plugin y los paquetes de usuario previos.

Para volver a la versión previa, restaura las copias de `source/` al
repositorio y las copias de `live/` en `~/.local/share/plasma/plasmoids/` y
`~/.local/lib/qt6/plugins/plasma/applets/`, respectivamente; luego reinicia
`plasma-plasmashell.service`. Los archivos de geometría y tema no se modifican.
