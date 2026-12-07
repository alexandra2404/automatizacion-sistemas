# Registra-ComprovaDisc_CV.ps1
# Script para crear la tarea \TechCorp\Comprova-Disc-CV con los cmdlets de ScheduledTasks.
# Creamos cada parte de la tarea por separado acción, desencadenador, cuenta y configuración
# y al final las juntamos y registramos la tarea.
# Hay que ejecutarlo como administrador
# ACCIÓN: qué ejecuta la tarea
# PowerShell sin perfil y sin interacción con la ruta del script
$accion = New-ScheduledTaskAction -Execute "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" `
          -Argument '-NoProfile -NonInteractive -File "C:\TechCorp\Scripts\Comprova-Disc_CV.ps1"' `
          -WorkingDirectory "C:\TechCorp\Scripts"
# DESENCADENADOR: cuándo se ejecuta
#no hay una opción de "cada 15 minutos", así que hacemos un desencadenador de una vez
#que empieza ahora y le ponemos que se repita cada 15 minutos.
#si no ponemos -RepetitionDuration se repite de manera indefinida
$disparador = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 15)
# PRINCIPAL: con qué cuenta se ejecuta
#usamos la cuenta de servicio, sin privilegios elevados
#LogonType Password = se guarda la contraseña y se ejecuta aunque no haya sesión iniciada
$principal = New-ScheduledTaskPrincipal -UserId "SRV-WIN-CV\svc-tasques-cv" -LogonType Password -RunLevel Limited
# CONFIGURACIÓN: cómo se comporta la tarea
#-MultipleInstances IgnoreNew = no iniciar una nueva instancia si ya hay una en marcha
#-ExecutionTimeLimit = tiempo máximo de 10 minutos
#-StartWhenAvailable = ejecutarla lo antes posible si se ha perdido el inicio
$configuracion = New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew `
                 -ExecutionTimeLimit (New-TimeSpan -Minutes 10) `
                 -StartWhenAvailable
# Juntamos todas las piezas en un objeto tarea
$tarea = New-ScheduledTask -Action $accion -Trigger $disparador -Principal $principal `
         -Settings $configuracion -Description "Comprueba cada 15 minutos el espacio de los discos fijos"
#  Pedimos la contraseña de la cuenta de servicio con una ventana (así no la escribimos en el script)
$credencial = Get-Credential -UserName "SRV-WIN-CV\svc-tasques-cv" -Message "Contraseña de la cuenta de servicio"
#  REGISTRO: creamos la tarea en la carpeta \TechCorp con la cuenta y su contraseña
#GetNetworkCredential().Password saca la contraseña como texto porque Register-ScheduledTask la necesita así
#-Force sirve para que, si la tarea ya existe, la sobrescriba en vez de dar error
Register-ScheduledTask -TaskName "Comprova-Disc-CV" -TaskPath "\TechCorp\" -InputObject $tarea `
    -User $credencial.UserName -Password $credencial.GetNetworkCredential().Password -Force
