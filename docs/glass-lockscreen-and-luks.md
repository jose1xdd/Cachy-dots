# Cachy Glass: bloqueo de Plasma y prompt LUKS

Estos componentes armonizan el bloqueo de sesión y el desbloqueo LUKS del arranque con `config/colors/cachy-glass.json`.

## Estado y límites técnicos

- El sistema usa LUKS2, `systemd`/`sd-encrypt` y Plymouth. El orden actual de hooks ya coloca `plymouth` antes de `sd-encrypt`; el tema no cambia claves, UUID, cifrado, PAM ni la línea de comandos de Limine.
- Plymouth se ejecuta antes de KWin, así que el tema de arranque usa un fondo estático oscuro; no hay desenfoque de compositor en esa fase.
- El instalador copia el shell completo `org.kde.plasma.desktop` de la versión instalada a la ruta local del usuario y superpone solo los QML de bloqueo de Cachy Glass. Se conserva el mismo ID de shell, paneles, vistas y autenticación nativos; no se selecciona un paquete incompleto como `ShellPackage`.
- La copia local evita modificar `/usr/share` y queda respaldada antes de cada instalación. Al actualizar Plasma, se debe volver a ejecutar el instalador para sincronizar el shell base con la versión nueva.
- `kscreenlockerrc` puede seleccionar `Liquid.png` como fondo del greeter; el diseño de la interfaz Glass está en los QML superpuestos.
- `GlassWallpaperFader.qml` es una copia local mantenible del fader Breeze incluido en Plasma 6.8.3. Reduce el desenfoque máximo de 50 a 12 px y conserva contraste, saturación e intensidad más cerca del wallpaper del escritorio; el QML nativo aplicaba una transformación azul oscura notable al abrir el prompt.
- SDDM queda sin cambios.

## Instalación

Instalar el overlay local del shell Plasma y la pantalla Glass:

```sh
./scripts/install-glass-lockscreen.sh
/usr/lib/kscreenlocker_greet --testing --shell "$HOME/.local/share/plasma/shells/org.cachydots.glass-lock"
```

La autenticación sigue a cargo de KScreenLocker. Antes de reiniciar, revisar la previsualización con el comando que imprime el instalador. La instalación respalda la copia local previa del shell y `kscreenlockerrc`; para volver al estado anterior, usar el script de rollback con la ruta que imprime.

El tema Plymouth necesita permisos de administrador porque sus archivos deben quedar dentro del initramfs:

```sh
sudo ./scripts/install-glass-plymouth-theme.sh
```

El instalador copia un tema nuevo a `/usr/share/plymouth/themes/cachy-glass`; no modifica los archivos del tema CachyOS instalado. Guarda configuraciones e initramfs previos en `/var/lib/cachy-dots/plymouth-backups/`, regenera las imágenes estándar y las rutas versionadas de Limine, y comprueba que el tema esté presente en cada kernel.

## Validación y rollback

- Validar QML con `scripts/validate-qml.sh`, previsualizar el bloqueo con `kscreenlocker_greet --testing`, y confirmar manualmente bloqueo/desbloqueo en Wayland.
- Después de reiniciar, fotografiar el prompt LUKS real antes de escribir la clave; Spectacle no está disponible hasta que el disco se haya desbloqueado.
- Para volver al bloqueo previo: `./scripts/rollback-glass-lockscreen.sh RUTA_DEL_RESPALDO`.
- Para volver a Plymouth CachyOS y regenerar las imágenes y entradas de Limine: `sudo ./scripts/rollback-glass-plymouth-theme.sh RUTA_DEL_RESPALDO`.

Los QML del shell incluyen los encabezados SPDX de KDE. Los recursos heredados de Plymouth se distribuyen con la licencia GPL del paquete `cachyos-plymouth-theme` incluida junto a los recursos.
