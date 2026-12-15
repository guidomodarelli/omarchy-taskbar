# Ventanas del escritorio para Omarchy

El plugin `gmodarelli.taskbar` muestra las ventanas del escritorio activo de cada monitor y permite enfocarlas desde la barra.

## Instalación

```bash
omarchy plugin add https://github.com/guidomodarelli/omarchy-taskbar.git --yes
omarchy plugin enable gmodarelli.taskbar --after omarchy.workspaces
```

Si usás Spaces, reemplazá `omarchy.workspaces` por `gmodarelli.spaces`. Para desactivar las miniaturas o limitar la cantidad de ventanas visibles, usá los siguientes comandos.

```bash
omarchy bar set gmodarelli.taskbar previews false --json
omarchy bar set gmodarelli.taskbar maxSlots 6 --json
```

## Pruebas

Desde la raíz del repositorio en Omarchy, ejecutá las pruebas de Qt Quick y la integración con Quickshell.

```bash
omarchy plugin validate "$PWD"
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests
python3 -m unittest discover -s tests
```
