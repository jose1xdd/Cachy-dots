# Cachy-dots

Dotfiles modulares para KDE Plasma 6, KWin y Wayland en CachyOS/Arch. La meta
visual combina paneles limpios, dock flotante, transparencias moderadas y
Reversal Icon Theme, sin branding de Apple ni gestores de ventanas alternativos.

## Estado del proyecto

Kitty, Reversal-dark, GTK Breeze-Dark y el perfil Dark están aplicados en la
máquina de desarrollo. El layout Plasma nativo con panel superior, dock inferior
y paneles laterales opcionales se ha probado en vivo. La configuración de paneles
se respalda antes de aplicar cambios y puede restaurarse desde el backup.

Diagnóstico de la máquina donde se inició el proyecto:

- CachyOS (rolling, base Arch Linux)
- KDE Plasma y KWin 6.8.3; sesión Wayland
- AMD Ryzen 5 5600; AMD Radeon RX 9060 XT 16 GB (`amdgpu`)
- 32 GiB RAM; un monitor 1920×1080 a 200 Hz
- VRR reportado como `Never`; HDR desactivado (se preservan estos ajustes)
- Reversal-dark está activo; BreezeDark y Look and Feel Breeze Dark
- Kitty es el terminal predeterminado de KDE
- Las lecturas de temperatura de AMD existen, pero requieren configurar
  explícitamente el widget System Monitor si se quieren exponer

El diagnóstico detectó personalizaciones previas. Los cambios de panel hacen un
backup fechado de `plasma-org.kde.plasma.desktop-appletsrc`; no se deben copiar
archivos de configuración locales completos al repositorio porque pueden contener
identificadores, rutas privadas o preferencias ajenas al proyecto.

## Uso

```sh
./scripts/detect-system.sh
./install.sh --kitty --dry-run
./install.sh --panel-colorizer --dry-run
./install.sh --software-store --dry-run
./install.sh --kitty
./scripts/switch-theme.sh dark
./scripts/configure-plasma.sh --base
```

`--kitty` configura Kitty como terminal predeterminado de KDE y aplica la
configuración del repositorio en `~/.config/kitty`. No requiere root. Si quieres
otro perfil de color de Kitty:

```sh
./scripts/set-kitty-profile.sh light   # light, dark o gaming
```

Las ventanas Kitty ya abiertas pueden requerir recarga de su configuración o
abrirse de nuevo para tomar el perfil.

`--software-store` configura CachyOS Package Installer con su paleta Tokyo
Night oscura y el catálogo de Flathub, manteniendo los repositorios nativos de
Arch/CachyOS y dejando AUR/AppImage desactivados. Revisa
[`docs/software-store.md`](docs/software-store.md) para dependencias y rollback.

## Módulos disponibles

Previsualizar primero:

```sh
./install.sh --kitty --icons --dry-run
```

Aplicar Kitty o descargar e instalar Reversal son acciones separadas y
explícitas:

```sh
./install.sh --kitty
./install.sh --icons
./scripts/set-icon-theme.sh dark   # o light
```

La instalación Reversal está fijada al commit
`2c8122287e3bad5a6bf860ddd8c7e3b78cf4d451`. Su instalador upstream se ejecuta
sin root y con un directorio temporal como destino; el script local se niega a
sobrescribir temas Reversal ya existentes.

### Perfiles visuales y Plasma

`switch-theme.sh` ofrece los perfiles Light, Dark y Gaming. Todos usan un acento
azul eléctrico (`#168bff`), más vivo y coordinado con los wallpapers. Cada perfil
combina esquema/acento Breeze, Reversal, GTK, Kitty,
tipografía Inter y wallpaper SVG propio:

```sh
./scripts/switch-theme.sh light
./scripts/switch-theme.sh dark
./scripts/switch-theme.sh gaming
./scripts/configure-firefox.sh
```

La decoración de ventana CachyRound usa controles circulares en la posición
habitual a la derecha (minimizar, maximizar/restaurar y cerrar), con tonos azules.
Se basa en el tema Aurorae WhiteSurLiquid-dark ya instalado; mantiene su atribución
GPL y modifica una copia en `~/.local/share/aurorae/themes/CachyRound`. KWin no
permite cambiar solo la forma con Breeze, por lo que el estilo de la barra de
título también pasa a Aurorae. No se mueven ni se reasignan los botones.
`configure-firefox.sh` hace que Firefox use la barra de título nativa de KWin para
que también aparezcan allí; reinicia Firefox después de aplicarlo.

Plasma usa una barra superior nativa de borde a borde con Panel Colorizer 8.1.0. El preset
`Neutral Bar` aplica una superficie continua #202329 al 92%, con 28 px de alto, 100 % de ancho, pegada al borde superior, sin márgenes exteriores ni radio en las esquinas,
blur nativo de KWin y borde claro sutil; elimina las cápsulas independientes de reloj y bandeja. El selector de escritorios usa indicadores de 20 px y un icono de vista de 16 px. Dos separadores expansibles
mantienen el reloj centrado con independencia del ancho de los extremos. La
tipografía del reloj usa Noto Sans a 9 pt (Inter no está instalada). La bandeja
muestra red, Bluetooth, volumen y notificaciones; Cachy-Update, Steam, reproductor,
portapapeles, brillo y pantallas quedan en el desplegable. `Glass Islands` y `Pure Glass` siguen
disponibles; se alternan con `scripts/apply-panel-colorizer-preset.sh`.
El plugin de desenfoque es C++ y se construye para el usuario; la instalación está
fijada al commit `e3c71af640bf93c291be0843924821c891221c7e` y verificada por SHA-256.
El upstream advierte que actualizaciones de Plasma pueden romper ese plugin o
provocar cierres de plasmashell; en ese caso, desactiva el blur o reinstala el
plugin y reinicia plasmashell. La primera instalación configura el import path QML;
hay que reiniciar plasmashell o volver a iniciar sesión para activarlo. Las
configuraciones parten del preset upstream Sleek y toman el desenfoque de Blur
Widgets 2. Comparación de los presets oficiales inspeccionados:

| Preset | Evaluación |
| --- | --- |
| [Sleek](https://github.com/luisbocanegra/plasma-panel-colorizer/blob/main/package/contents/ui/presets/Sleek/preview.png) | Base de radios y widgets flotantes; se desactiva su panel opaco para Glass Islands. |
| [Blur Widgets 2](https://github.com/luisbocanegra/plasma-panel-colorizer/blob/main/package/contents/ui/presets/Blur%20Widgets%202/preview.png) | Base del blur y superficies de widget; alpha afinado a 48%. |
| [Blur Widgets](https://github.com/luisbocanegra/plasma-panel-colorizer/blob/main/package/contents/ui/presets/Blur%20Widgets/preview.png) | Fondos de widget oscuros, sin blur de panel; más opaco que el objetivo. |
| [Rounded Widgets Floating](https://github.com/luisbocanegra/plasma-panel-colorizer/blob/main/package/contents/ui/presets/Rounded%20Widgets%20Floating/preview.png) | Panel continuo redondeado, no islas independientes. |
| [Translucent](https://github.com/luisbocanegra/plasma-panel-colorizer/blob/main/package/contents/ui/presets/Translucent/preview.png) | Panel con alpha 10%; demasiado tenue para asegurar legibilidad. |
| [Transparent](https://github.com/luisbocanegra/plasma-panel-colorizer/blob/main/package/contents/ui/presets/Transparent/preview.png) | Panel transparente sin blur ni fondo de widgets útil para este diseño. |

Los colores de superficie y texto siguen el tema Plasma activo. El aplicador crea
un backup antes de cada cambio y copia los presets al directorio de usuario
reconocido por Colorizer. Las previews reales recortadas del panel se guardan en
`config/panel-colorizer/previews`.
El script cambia el panel superior y conserva el dock y sus identificadores. El dock usa
un solo administrador de tareas con todos los lanzadores para evitar duplicar
ventanas; AppGrid queda junto al grupo de tareas. Flex Hub
fue evaluado, pero su revisión actual presenta errores QML al cargar en Plasma 6.8.
El botón superior abre una copia local mantenible del Control Center basado en
Plasma Liquid Glass (GPL-3.0-or-later). La distribución reúne cuatro toggles en
2 × 2, una tarjeta compartida de brillo y volumen, el reproductor MPRIS horizontal
y cuatro accesos directos. No depende de `org.liquidglass.shape` ni de efectos
personalizados de KWin. El acceso **Apagar** intercambia la misma fila por
acciones de Suspender, Reiniciar y Apagar, con regreso integrado y sin menús
flotantes. Plasma oculta las acciones que el sistema no admite y gestiona las
solicitudes de reinicio y apagado con su API de sesión.
`install-liquid-control-center.sh` actualiza el plasmoid para el usuario y
guarda cada versión anterior en
`~/.local/state/cachy-dots/control-center-backups/`.
El brillo usa la API de PowerDevil cuando el monitor aparece en su modelo; para
monitores externos como el Acer KG273 X1, usa DDC/CI mediante `ddcutil` (paquete
opcional `ddcutil` en `packages/arch.txt`).
AppGrid permanece en el dock inferior, junto al administrador de tareas. No queda
intercalado entre los lanzadores porque dos administradores independientes
duplicaban las ventanas abiertas.
La primera pulsación de Meta/Windows muestra temporalmente el dock; la siguiente
abre AppGrid. Un servicio de usuario transfiere el atajo de KWin al plasmoide y
el dock vuelve a autoocultarse. `Meta+Shift+S` continúa abriendo la selección
rectangular de Spectacle, como `Win+Shift+S` en Windows.
AppGrid requiere el complemento de terceros AppGrid 1.9.6 o
posterior, instalado para el usuario o por el gestor de paquetes; su paquete
universal oficial para Plasma 6.8 se publica en
`https://github.com/xarbit/plasma6-applet-appgrid/releases`. La primera instalación
universal requiere cerrar sesión y volver a entrar para que Plasma cargue el plugin.
En esta configuración se instaló la versión 1.9.6 para el usuario y se verificó
el SHA-256 del paquete; `configure-plasma.sh` comprueba que AppGrid pueda cargarse
antes de sustituir el layout.
Los widgets laterales no se instalan y son
optativos: CPU, memoria, red, reloj, multimedia y clima, en paneles autoocultables.
`configure-plasma.sh` aplica los ajustes sobre los paneles superior e inferior
existentes y preserva los demás paneles; crea el layout completo solo cuando no
hay paneles.

### Bandeja y notificaciones

El botón de flecha conserva el plasmoid nativo `org.kde.plasma.systemtray` de
Plasma 6. Red, Bluetooth, volumen y notificaciones permanecen en la barra; el
menú expandido conserva los demás applets disponibles (KDE Connect, portapapeles,
dispositivos, distribución de teclado, etc.). Cachy-Update, portapapeles, brillo
y configuración de pantalla están en modo «solo en popup»: KDE los quita de la
barra y conserva sus accesos dentro del menú expandido. La barra mantiene red,
Bluetooth, volumen y notificaciones. Los applets que no estén instalados o
activos no se fabrican ni se muestran.

El Plasma Style controla colores, tipografía, fondos y superficies, pero no la
geometría interna del popup del System Tray. Por eso el tema local aporta el
cristal y el desenfoque, mientras una copia local del QML upstream resuelve las
filas, iconos y altura. La copia conserva el backend C++ nativo; su compatibilidad
se fija a Plasma 6.8 y requiere revisión al cambiar de rama menor. No se
modifican archivos originales de KDE ni se parchea KWin.

KDE Control Station es un componente aparte y complementario, no reemplaza la
bandeja. Se instala desde una revisión fijada y proporciona el centro de control
(red, Bluetooth, brillo, volumen y multimedia). Su popup usa un ancla invisible
en el borde derecho del botón, 10 px por debajo del panel, y el layout Control
Center usa márgenes y separaciones explícitos. Antes de actualizar el plasmoid,
el instalador guarda una copia fechada en
`~/.local/state/cachy-dots/control-center-backups/`.

El applet conserva el backend C++ de System Tray de KDE, incluido el modelo de
StatusNotifier, los popups y las acciones de los applets. Para superar los
límites visuales del tema, `widgets/cachy-glass-systemtray/` contiene el QML de
Plasma Workspace 6.8 fijado a un commit y sus cambios locales: popup de 32
unidades de ancho, altura ajustada al número de elementos pasivos, filas de 4,5
unidades lógicas, iconos de 3 unidades sobre cuadrados de color y títulos y
descripciones cortos en español. Solo cambia la vista expandida; los iconos y
las funciones del panel siguen en el plasmoid local con el backend original.

El número de entradas depende de los applets pasivos disponibles en la sesión.
Los que ya están visibles en el panel no se duplican dentro del popup. En la
captura validada aparecen seis entradas en tres filas, sin el gran espacio vacío
del diseño anterior.

El plugin se compila para el usuario en `~/.local/lib/qt6/plugins/` y su ID
local se activa en el panel. `install.sh --glass-tray` respalda la configuración,
el plugin previo si existe y la ruta de plugins, compila, instala y reinicia Plasma Shell;
si el plugin no carga, restaura automáticamente el estado anterior. El rollback
manual está en
`scripts/restore-cachy-systemtray.sh`. Requiere Plasma 6.8.x y recompilar tras
cambiar de rama menor. La fuente upstream y sus licencias están documentadas en
[`UPSTREAM.md`](widgets/cachy-glass-systemtray/UPSTREAM.md). No se parchea
`/usr/share` ni se instala un efecto de KWin.

El popup usa el Plasma Style local: fondo azul grisáceo translúcido, desenfoque KWin,
radio exterior de 22 px y borde fino. La opacidad del cristal está ajustada al
Control Center. El Plasma Style y el Control Center comparten la paleta de
`config/colors/cachy-glass.json` (acento azul eléctrico `#168BFF`, cristal azul
pizarra oscuro y texto claro para Breeze Dark). El generador crea los tokens QML y los SVG desde
esa fuente común. `install.sh --glass-theme` respalda el tema instalado y vuelve
a aplicar los SVG.

`./scripts/install-cachy-glass-theme.sh` regenera el tema y crea un backup antes
de actualizarlo. También se puede aplicar con `./install.sh --glass-theme`.

```sh
./scripts/configure-plasma.sh --dry-run
./install.sh --glass-theme --dry-run
./install.sh --glass-theme
./install.sh --glass-tray --dry-run
./install.sh --glass-tray
./scripts/configure-plasma.sh --base
./scripts/configure-plasma.sh --widgets
./scripts/apply-panel-colorizer-preset.sh "Pure Glass"
./scripts/apply-panel-colorizer-preset.sh "Glass Islands"
./scripts/backup-plasma-panels.sh
./scripts/restore-plasma-panels.sh  # vuelve al backup baseline inicial
./scripts/gaming-mode.sh enable
./scripts/gaming-mode.sh disable dark
```

Para volver al applet System Tray de KDE:

```sh
./scripts/restore-cachy-systemtray.sh
```

Ese comando restaura el estado previo a la última instalación. Para volver al
plasmoid nativo anterior a la primera activación del fork en esta sesión:

```sh
./scripts/restore-cachy-systemtray.sh \
  "$HOME/.local/state/cachy-dots/systemtray-backups/20261124-222020"
```

Para restaurar una versión anterior del Control Center, actualiza el paquete
desde una de las copias fechadas (sustituye el nombre por el directorio
`installed-<timestamp>` deseado):

```sh
kpackagetool6 --type Plasma/Applet --upgrade \
  "$HOME/.local/state/cachy-dots/control-center-backups/installed-<timestamp>"
```

La copia de geometría del panel creada para este ajuste es
`~/.local/state/cachy-dots/panel-backups/plasma-org.kde.plasma.desktop-appletsrc-20261124-212311.bak`.
Para deshacer también el tamaño del popup, restaura esa copia y reinicia Plasma
Shell desde la sesión:

```sh
cp "$HOME/.local/state/cachy-dots/panel-backups/plasma-org.kde.plasma.desktop-appletsrc-20261124-212311.bak" \
  "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
systemctl --user restart plasma-plasmashell.service
```

`./install.sh --panel-colorizer` instala (si hace falta) el plugin fijado a una
revisión verificada, crea un backup fechado del panel y aplica Glass Islands. La
comprobación exige Plasma 6; no garantiza compatibilidad binaria tras futuras
actualizaciones: el plugin C++ puede requerir recompilación. Presets versionados
en `config/panel-colorizer/`; aplicar otro preset no altera el dock inferior.

El dock recoge solo aplicaciones instaladas entre Kitty, Firefox, Nautilus, Steam,
Discord, Spotify y Code OSS. Nautilus se establece como gestor predeterminado
para `inode/directory`. Gaming oculta los widgets laterales y mantiene las opciones
críticas de gráficos intactas. `install-dependencies.sh --dry-run` previsualiza
Inter, GameMode y Nautilus; la instalación real requiere sudo.

## Herramientas de desarrollo KDE

La lista reproducible para desarrollo y validación está en
[`packages/development.txt`](packages/development.txt). Incluye Git, Plasma SDK,
Spectacle, las herramientas Qt/KDE, ImageMagick y ShellCheck. No se instala desde
`install.sh`; se mantiene separada de los componentes visuales del escritorio.

El selector dinámico de escritorios, sus atajos KWin y el rollback están
documentados en [`docs/workspace-indicator.md`](docs/workspace-indicator.md).

## Diseño

- `config/`: ajustes mantenibles y propios (Kitty, GTK y KDE).
- `profiles/`: valores de perfil Light, Dark y Gaming.
- `layouts/`: disposición serializada por la API de Plasma 6.
- `icons/`: iconografía SVG propia para el lanzador del dock.
- `wallpapers/`: fondos SVG propios para Light y Dark/Gaming.
- `scripts/`: detección y operaciones pequeñas, revisables e idempotentes.
- `packages/`: dependencias opcionales, no instaladas automáticamente.
- Reversal se descarga desde su fuente oficial en una versión fijada; no se
  replica el paquete de iconos dentro del repositorio.
- KWin y paneles Plasma nativos son la base. Los widgets adicionales serán
  opcionales y se evaluarán según compatibilidad con Plasma 6.

## Límites

Los ajustes activos de VRR, HDR, frecuencia de pantalla, kernel y controladores
no forman parte de los perfiles. Los widgets laterales opcionales se autoocultan.
El dock empieza en autoocultado; Meta lo revela para mostrar los programas y la
siguiente pulsación abre AppGrid. Los juegos a pantalla completa conservan el
comportamiento nativo de Plasma/KWin.

No subir backups, logs personales, credenciales ni volcados completos de
`~/.config`. Antes del primer push, revisar `git status` y todo el diff.
