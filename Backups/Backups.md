# Laboratorio: Backups

## Requisitos previos

- Máquina GNU/Linux: portátil, máquina virtual, o PC laboratorio (Entrar con credencial LDAP, solo usar usuario `lsi` si es necesario, mediante el comando `su - lsi`).
- Editor de código. En Visual Studio Code, pulsando ctrl+mayus+v renderiza este archivo de manera amigable (Sobre todo para imágenes).
- Repositorio GitHub de asignatura: puedes subir los programas desarrollados en el laboratorio.

## Backups UNIX

* Crea en el escritorio una carpeta llamada `Seguridad` y en su interior 5 archivos llamados `a`, `b`, `c`, `d` y `e`. Cada fichero puede tener el contenido que queráis (ej. `$ echo "A" > A`).

Vamos a usar la herramienta `rsync`, para realizar las copias de seguridad. Rsync es una herramienta UNIX muy común y está incluída por defecto en la mayoría de distribuciones de Linux Para ello, comenzaremos realizando una copia de seguridad completa de nuestra carpeta `Seguridad`, y a partir de ahí realizaremos copias de seguridad incrementales. 

* Crea una carpeta llamada `Backups` en el directorio /var/tmp.
Ejecuta el siguiente comando (Sustituir `usuario` por el usuario que corresponda): `$ rsync -av /home/usuario/Seguridad /var/tmp/Backups`

> ¿Qué hace exactamente ese comando? ¿Qué implican las opciones `a` y `v` que has usado? (`$ info rsync`)
El comando copia recursivamente la carpeta `Seguridad` en `/var/tmp/Backups`. La opción `-a` (`--archive`) activa el modo archivo: conserva enlaces, permisos, propietarios, grupos y fechas, además de copiar directorios de forma recursiva. La opción `-v` (`--verbose`) muestra las operaciones y archivos transferidos.

* Ejecuta otra vez el comando, pero esta vez con un slash (“/”) al final del primer argumento: `$ rsync -av /home/usuario/Seguridad/ /var/tmp/Backups`

> ¿Qué diferencia hay con el comando sin slash?
Sin `/` al final, rsync crea la propia carpeta `Seguridad` dentro de `Backups`. Con `/`, copia únicamente su contenido directamente dentro de `Backups`, sin crear una subcarpeta `Seguridad`.

* Modifica el contenido de los archivos `a` y `b` de la carpeta `Seguridad` y crea un nuevo archivo llamado `f`.
* Crea dentro de la carpeta `Backups` una carpeta cuyo nombre sea la fecha actual en formato aaaa-mm-dd.
* Crea dentro de la carpeta `Backups` una carpeta cuyo nombre sea `SeguridadLinkDest`.
* Situate mediante la terminal en la carpeta `Seguridad`.
* Ejecuta el siguiente comando, sustituyendo “fechaactual” por la fecha correspondiente en el formato indicado: `$ rsync -av --link-dest=/var/tmp/Backups/SeguridadLinkDest . /var/tmp/Backups/fechaactual`

> ¿Qué hace exactamente ese comando? ¿Qué aparece en el directorio con la fecha actual? ¿Qué significan los parametros “/var/tmp/Backups/SeguridadLinkDest”,”.”, y “/var/tmp/Backups/fechaactual” que se usan en el comando?
El comando crea una primera copia de seguridad completa en el directorio con la fecha actual: en él aparecen `a`, `b`, `c`, `d`, `e` y el nuevo `f`. 
`/var/tmp/Backups/SeguridadLinkDest` es el directorio de referencia para el vínculo duro, `.` representa el contenido de la carpeta `Seguridad` y `/var/tmp/Backups/fechaactual` es el destino de la copia. SeguridadLinkDest de momento se queda vacía.

* En el directorio `Seguridad` borra el archivo `c`, añade cambios a los ficheros `a` y `e`, y crea un archivo llamado `g` (`$ echo "G" > G`).
* Vamos a simular el paso del tiempo. Crea dentro de la carpeta `Backups` una carpeta cuyo nombre sea la fecha de mañana en formato aaaa-mm-dd.
* Situáte mediante la terminal en el directorio `Seguridad` y ejecuta el siguiente comando, sustituyendo “fechamañana” por la fecha correspondiente en el formato indicado: `$ rsync -av --link-dest=/var/tmp/Backups/fechaactual . /var/tmp/Backups/fechamañana`.

> ¿Qué se encuentra en el directorio con la fecha de mañana? ¿Qué ha ocurrido y por qué?
Si el destino estaba vacío, la copia de mañana contiene `a`, `b`, `d`, `e`, `f` y `g`, pero no `c`. Es decir, se ha hecho un backup de forma correcta. 

* Modifica el contenido del archivo `g`.

> ¿Qué comando sería necesario para realizar en la carpeta `Backups/fechapasadomañana` una copia de seguridad sólo con el fichero modificado desde la anterior copia de seguridad (La que tiene fecha de mañana)?
Primero se crea el destino y después se usa `rsync` indicando la copia de mañana como referencia:

```bash
rsync -av --link-dest=/var/tmp/Backups/fechamañana . /var/tmp/Backups/fechapasadomañana
```
Solo `g` se copiará como contenido nuevo si su contenido ha cambiado; el resto se enlazará con la copia anterior.

* Borra todo el contenido del directorio `Seguridad`.

### COMPROBACIÓN

SI hacemos: ls -li /var/tmp/Backups/fechamañana /var/tmp/Backups/fechapasadomañana

Veremos que los archivos tienen el mismo inodo, excepto G que desde la última copia lo hemos cambiado, lo que hace que se guarde como archivo nuevo y no como enlace a uno anterior.


> ¿Qué comandos son necesarios para restaurar el contenido completo a partir de la penúltima de las copias de seguridad (La que tiene fecha de mañana)?
Desde el directorio padre de `Seguridad`, o con las rutas completas, se restaura con:

```bash
rsync -av --delete /var/tmp/Backups/fechamañana/ /home/usuario/Seguridad/
```
La opción `--delete` elimina de `Seguridad` cualquier archivo que ya no aparezca en la copia restaurada.

* Ejecuta el siguiente comando en varios directorios de la carpeta `Backups`: `$ ls -ali /var/tmp/Backups/fechamañana`

> Hay dos números importantes a tener en cuenta: (1) Antes de los permisos, un número con muchos dígitos, por ejemplo 1150561; (2) Después de los permisos, un número pequeño, siempre 1 o mayor (1, 2, o 3 en este caso) ¿Qué significan? ¿Qué utilidad pueden tener a la hora de hacer copias de seguridad?
El número con muchos dígitos es el **inodo**: identifica la entrada física de cada archivo o directorio dentro del sistema de archivos. El número pequeño es el **link count** o número de enlaces: indica cuántas rutas apuntan al mismo archivo. Si varios archivos en distintas copias tienen el mismo inodo y un link count mayor que 1, son enlaces duros a los mismos datos. Esto ahorra espacio, pues las copias incrementales no duplican el contenido sin modificar.

2632120 -rw-rw-r-- 2 asier asier    4 nov 29 18:08 A
2632121 -rw-rw-r-- 4 asier asier    3 nov 29 18:05 B
2632124 -rw-rw-r-- 4 asier asier    2 nov 29 17:52 D


## Automatización de tareas

* Crea un script Cron que realice una copia de seguridad incremental de la carpeta `Seguridad` cada día a las 12 del mediodía. Cada copia se deberá realizar en una carpeta distinta, cuyo nombre será la fecha del día que se hizo la respectiva copia.

Al trabajar con Cron, si el comando que tiene que ejecutar Cron es muy largo o la tarea está compuesta por varios comandos a la vez, es muy común crear un Shell Script que es el que es ejecutado por Cron.

Respuesta (no lo he probado):

Se puede utilizar el script `Backups/backup_incremental.sh` incluido en este laboratorio:

```bash
chmod +x /home/usuario/sgssi-26-27-asier-lopez-barrio/Backups/backup_incremental.sh
```

El script crea una carpeta con la fecha actual dentro de `/var/tmp/Backups` y toma como referencia la copia fechada más reciente. Los archivos que no han cambiado se enlazan con `--link-dest`, mientras que los modificados o nuevos se copian normalmente.

Para ejecutar el script todos los días a las 12:00, se abre la tabla de Cron del usuario actual con:

```bash
crontab -e
```

Y se añade la siguiente línea, sustituyendo la ruta por la ubicación real del repositorio:

```cron
0 12 * * * /home/asier/sgssi/sgssi-26-27-asier-lopez-barrio/Backups/backup_incremental.sh
```

El script toma `$HOME/Seguridad` como origen, por lo que también debe añadirse al archivo Cron una variable si el entorno no define `HOME`:

```cron
HOME=/home/usuario
0 12 * * * /home/asier/sgssi/sgssi-26-27-asier-lopez-barrio/Backups/backup_incremental.sh

Para comprobar que la tarea quedó registrada:

```bash
crontab -l
```

## Copias de seguridad remotas

Realizar las copias de seguridad en la misma máquina en la que está la información que deseamos preservar no es una buena idea. Lo mejor es realizar las copias en una máquina remota: usa la máquina remota de Google Cloud para hacer las copias de seguridad en ella mediante el protocolo SSH. Recrea los ejercicios de la primera sección sobre rsync, pero haz las copias de seguridad en el servidor remoto Google Cloud mediante SSH.

Para copiar el contenido de `Seguridad` al servidor remoto, sustituye `usuario` y `IP_SERVIDOR` por los datos de tu máquina virtual:

```bash
rsync -avz -e ssh "$HOME/Seguridad/" usuario@IP_SERVIDOR:/var/tmp/Backups/Seguridad/
```

> ¿En qué cambia el comando rsync sobre SSH?

Cuando usamos rsync sobre SSH, el destino se escribe con el formato `usuario@servidor:ruta`. El origen sigue siendo una ruta local. La opción `-e ssh` indica que la transferencia debe realizarse mediante SSH y `-z` comprime los datos.

La copia completa inicial se ejecuta desde el equipo local:

```bash
rsync -avz -e ssh "$HOME/Seguridad/" \
    usuario@IP_SERVIDOR:/var/tmp/Backups/SeguridadInicial/
```

Para añadir una copia incremental fechada se utiliza `--link-dest`, que referencia la copia anterior guardada en el servidor:

```bash
FECHA=$(date +%F)
ssh usuario@IP_SERVIDOR "mkdir -p /var/tmp/Backups/$FECHA"

rsync -avz -e ssh --link-dest=/var/tmp/Backups/SeguridadInicial \
    "$HOME/Seguridad/" \
    usuario@IP_SERVIDOR:/var/tmp/Backups/"$FECHA"/
```

También se puede seleccionar automáticamente la copia más reciente como referencia:

```bash
FECHA=$(date +%F)
ANTERIOR=$(ssh usuario@IP_SERVIDOR \
    'find /var/tmp/Backups -mindepth 1 -maxdepth 1 -type d -name "????-??-??" | sort -r | head -n 1')

ssh usuario@IP_SERVIDOR "mkdir -p /var/tmp/Backups/$FECHA"
rsync -avz -e ssh --link-dest="$ANTERIOR" \
    "$HOME/Seguridad/" \
    usuario@IP_SERVIDOR:/var/tmp/Backups/"$FECHA"/
```

Rsync envía por SSH solamente el contenido nuevo o modificado. Los archivos iguales crean enlaces duros a los de la copia anterior y siguen consumiendo muy poco espacio adicional.

> ¿Cómo es la versión del comando cp sobre SSH?

SSH no modifica el funcionamiento de `cp`; permite ejecutar ese comando directamente en el servidor:

```bash
ssh usuario@IP_SERVIDOR
cp -a /var/tmp/Backups/SeguridadInicial /var/tmp/Backups/2026-11-30
exit
```

Para copiar directamente desde el equipo local al servidor se utiliza `scp`, que usa SSH como transporte:

```bash
scp "$HOME/Seguridad/a" usuario@IP_SERVIDOR:/var/tmp/Backups/
```

A diferencia de rsync, `cp` y `scp` no seleccionan automáticamente solo los cambios ni crean copias incrementales con enlaces duros.


ESTA ÚLTIMA PARTE HECHA Y VA TODO PERFECTO