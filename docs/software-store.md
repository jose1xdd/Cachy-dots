# Tienda gráfica de aplicaciones

El módulo `--software-store` reutiliza CachyOS Package Installer, que ya estaba
instalado y visible en AppGrid. Configura su interfaz con la paleta integrada
Tokyo Night en modo oscuro, habilita el catálogo Flatpak y deja desactivadas las
fuentes AUR y AppImage. Los paquetes de Arch/CachyOS siguen disponibles desde el
catálogo nativo. No modifica el panel, el dock, Plasma Style ni KWin.

Flatpak se instala por pacman si falta y Flathub se registra como remoto del
sistema, para que las instalaciones sigan el flujo de privilegios de la tienda.
El instalador de paquetes usa Polkit; no se guarda ninguna contraseña en los
dotfiles.

## Aplicar

```sh
./install.sh --software-store --dry-run
./install.sh --software-store
```

El segundo comando puede mostrar solicitudes de autenticación de Polkit. Cierra
y vuelve a abrir CachyOS Package Installer para cargar la paleta y las fuentes.
La aplicación permite explorar, buscar, ver detalles, instalar y actualizar
paquetes en una interfaz gráfica. No se habilitan AUR ni AppImage.

## Restaurar

Antes de cambiar `~/.config/CachyOS/cachyos-pi.conf`, el script guarda el
archivo original y registra su ubicación en
`~/.local/state/cachy-dots/software-store-backups/latest`.

```sh
./scripts/rollback-software-store.sh
```

El rollback restaura únicamente la configuración de la tienda. Conserva Flatpak,
el remoto Flathub y cualquier aplicación instalada para no eliminar datos del
usuario. Para desinstalar aplicaciones, utiliza la propia tienda o Flatpak.
