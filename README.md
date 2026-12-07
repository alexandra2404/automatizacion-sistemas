# Automatización de tareas de sistemas

Scripts que escribí en las prácticas de Administración de Sistemas Operativos para automatizar el mantenimiento de un servidor Linux y otro Windows Server. Los dos forman parte del mismo caso de clase, una empresa ficticia llamada TechCorp.

Lo que me interesaba en estas prácticas no era solo que el script funcionara, sino que se pudiera dejar programado y olvidarse de él: que deje registro de lo que hace, que avise si algo falla y que no se ejecute con más permisos de los necesarios.

## Entorno

- Linux: Ubuntu Server 24.04 LTS en VirtualBox (`srv-lnx-cv`).
- Windows: Windows Server 2022.

**Contenido**
- [Linux: copia de seguridad diaria con cron](#linux-copia-de-seguridad-diaria-con-cron)
- [Windows Server: tareas programadas con PowerShell](#windows-server-tareas-programadas-con-powershell)
- [Otros scripts](#otros-scripts)

---

## Linux: copia de seguridad diaria con cron

**Objetivo:** hacer cada noche una copia de `/var/dades`, poder comprobar que no está dañada y no acumular copias viejas.

### 1. El script

[`linux/backup_dades_cv.sh`](linux/backup_dades_cv.sh) hace cuatro cosas en orden:

1. Comprueba que existe la carpeta de origen. Si no, para y sale con error.
2. La comprime con `tar` en un `.tar.gz` con la fecha en el nombre.
3. Genera la suma SHA-256 de la copia, para poder verificarla después.
4. Borra las copias de más de 7 días.

Cada paso queda apuntado en `/var/log/backup_dades.log`, y cada tipo de fallo sale con un código distinto (1, 2 o 3) para saber dónde ha fallado.

### 2. Un usuario solo para las copias

El script no lo ejecuta root. Creé un usuario de sistema sin inicio de sesión:

```bash
sudo adduser --system --no-create-home --group svc-backup
```

y le di solo lo que necesita: leer los datos, escribir en la carpeta de copias y en su log. El script es de `root:svc-backup` con permisos `750`, así que lo puede ejecutar pero no modificar.

![Permisos de las carpetas, el log y el script](capturas/linux-permisos-svc-backup.png)
*Permisos de los datos, la carpeta de copias, el log y el script.*

### 3. Primera prueba a mano

Antes de programarlo, lo lancé con el usuario de servicio para ver que funcionaba sin ser root:

```bash
sudo -u svc-backup /usr/local/sbin/backup_dades_cv.sh
```

![Ejecución manual del script](capturas/linux-copia-manual.png)
*La copia, el SHA-256 y la retención, cada paso con su línea en el log.*

### 4. Comprobar que las copias están bien

```bash
cd /var/backups/techcorp && sha256sum -c backup_dades_*.sha256
```

![Verificación SHA-256](capturas/linux-sha256-ok.png)
*Todas las copias coinciden con su suma SHA-256.*

Para probar la retención sin esperar una semana, cambié la fecha de unas copias de prueba con `touch -d "10 days ago"` y comprobé que en la siguiente ejecución se borraban y las de hace 3 días seguían ahí.

### 5. Programarla

Con todo probado, la dejé en [`/etc/cron.d/techcorp-cv`](linux/techcorp-cv) para que se ejecute cada día a las 02:30 con el usuario `svc-backup`.

---

## Windows Server: tareas programadas con PowerShell

**Objetivo:** automatizar en el servidor Windows las copias, la limpieza de temporales, el control del espacio en disco y un aviso cuando alguien falla al iniciar sesión.

### Preparación

- Una cuenta de servicio, `svc-tasques-cv`, sin privilegios de administrador. Solo tiene el derecho de iniciar sesión como proceso por lotes y permisos NTFS sobre las carpetas de TechCorp.
- Un origen propio en el Visor de eventos para cada script, así sus mensajes se distinguen de los de Windows:

```powershell
New-EventLog -LogName Application -Source "TechCorp-Backup"
New-EventLog -LogName Application -Source "TechCorp-Disc"
New-EventLog -LogName Application -Source "TechCorp-Alerta"
```

Todos los scripts guardan su log en `C:\TechCorp\Logs` y terminan con `exit 0` si todo va bien o `exit 1` si falla. Así el Programador de tareas muestra el resultado correcto.

### 1. Copia de seguridad: [`Backup-Dades_CV.ps1`](windows/Backup-Dades_CV.ps1)

Comprime `C:\TechCorp\Dades` en un `.zip` con fecha y borra las copias de más de 7 días. La programé con la consola gráfica, todos los días a las 02:30.

Para comprobar qué pasa cuando algo va mal, renombré la carpeta de datos y lancé la tarea. El script no se queda en silencio: apunta el error en su log, escribe un evento de error (ID 1001) en el Visor de eventos y la tarea queda con resultado 1.

![Fallo de la copia](capturas/win-backup-error-1001.png)
*El evento 1001, la línea de error en el log y el resultado 1 de la tarea.*

### 2. Limpieza de temporales: [`Neteja-Temporals_CV.ps1`](windows/Neteja-Temporals_CV.ps1)

Borra de `C:\TechCorp\Temporals` los archivos de más de 3 días. Lo programé con `schtasks.exe` para los domingos a las 03:00.

Como borrar es delicado, tiene un modo simulación. Con `-WhatIf` dice qué borraría sin tocar nada:

![Limpieza en modo simulación](capturas/win-limpieza-whatif.png)
*Con -WhatIf solo marca los tres archivos antiguos, y los seis siguen en la carpeta.*

### 3. Control del espacio en disco: [`Comprova-Disc_CV.ps1`](windows/Comprova-Disc_CV.ps1)

Revisa los discos fijos y escribe un aviso (ID 2001) a partir del 80 % de ocupación o un error (ID 2002) a partir del 90 %. Los umbrales son parámetros, así que para probarlo bajé el de aviso al 10 %:

![Aviso de espacio en disco](capturas/win-aviso-disco-2001.png)
*Con el umbral al 10 %, el disco C: (27 % ocupado) genera el aviso 2001.*

Esta tarea la registré con otro script, [`Registra-ComprovaDisc_CV.ps1`](windows/Registra-ComprovaDisc_CV.ps1), usando los cmdlets de `ScheduledTasks`. Se repite cada 15 minutos con la cuenta de servicio, no arranca una segunda vez si la anterior sigue en marcha, y la contraseña se pide al registrarla en lugar de estar escrita en el script.

![Historial de la tarea](capturas/win-historial-tarea.png)
*Historial de la tarea: iniciada y terminada correctamente con svc-tasques-cv.*

### 4. Aviso de inicio de sesión fallido: [`Alerta-Logon_CV.ps1`](windows/Alerta-Logon_CV.ps1)

Primero activé la auditoría de inicios de sesión fallidos, para que Windows registre el evento 4625:

```powershell
auditpol /set /subcategory:"Inicio de sesión" /failure:enable
```

Después creé una tarea que no va por horario, sino que se dispara cuando aparece un 4625. Lanza el script, que deja una alerta propia (ID 3001) en el Visor de eventos y en `alertes.log`. Lo probé con `runas` y una contraseña incorrecta:

![Alerta de inicio de sesión fallido](capturas/win-alerta-logon-3001.png)
*La alerta 3001 que escribe el script tras el intento fallido.*

### 5. Ver todas las tareas de un vistazo: [`Get-InventariTasques_CV.ps1`](windows/Get-InventariTasques_CV.ps1)

Para terminar, un script que lista todas las tareas de la carpeta `\TechCorp` con su estado, última ejecución, resultado, próxima ejecución, cuenta y acción, y lo exporta a CSV para abrirlo en Excel.

![Inventario de tareas](capturas/win-inventario-tareas.png)
*Las tres tareas con resultado 0x0, ejecutándose con la cuenta de servicio.*

---

## Otros scripts

- [`alta_usuarios.ps1`](windows/alta_usuarios.ps1): da de alta en Active Directory los usuarios de un CSV, cada uno en su OU y en el grupo de su departamento, y obliga a cambiar la contraseña en el primer inicio. Si el usuario ya existe, lo salta. La contraseña inicial se pide al ejecutarlo. Está explicado en [administración de sistemas](https://github.com/alexandra2404/lab-administracion-sistemas).

Los scripts están pensados para el laboratorio de clase, así que usan las rutas de TechCorp. Para probarlos en otro equipo basta con cambiar las variables del principio.
