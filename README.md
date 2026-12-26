# Ventanas del escritorio para Omarchy

El plugin `gmodarelli.taskbar` muestra las ventanas del escritorio activo de cada monitor y permite enfocarlas desde la barra.

Cuando minimizás una ventana, su ícono sigue en la barra del escritorio de origen, atenuado y con un signo menos amarillo. Pasá el puntero para ver qué ventana vas a restaurar y hacé clic para traerla al frente. Si tenés varias ventanas de una aplicación, cada una conserva su propio ícono.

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

Para probar la restauración real, usá una sesión de prueba de Hyprland con `foot`, el dock habilitado y espacio en la primera página de la barra. La prueba abre una terminal temporal, la minimiza y la restaura con un clic en su ícono.

```bash
OMARCHY_TASKBAR_TEST_RESTORE=1 python3 -m unittest discover -s tests
```

### Acciones de la barra

El clic izquierdo minimiza la ventana activa, recupera una minimizada o trae otra al frente. El clic derecho sobre una ventana visible permite maximizar, restaurar, minimizar, fijar, mover y cerrar. Para mover o minimizar una ventana fijada, primero elegí **Dejar de fijar**. Podés salir con **Escape**, con un clic afuera o al cambiar de ventana o escritorio.
