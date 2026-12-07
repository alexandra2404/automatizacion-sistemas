# Alerta-Logon_CV.ps1
# Script que se ejecuta cuando hay un inicio de sesión fallido (evento 4625).
# Escribe un evento de advertencia en el registro Application
# y añade una línea con la fecha y la hora en el archivo alertes.log
# Configuración de variables
$fuenteEvento = "TechCorp-Alerta"   #origen propio que registramos antes como administrador
$idEvento     = 3001                #ID propio para las alertas de inicio de sesión
$archivoLog   = "C:\TechCorp\Logs\alertes.log"
try {
    $fecha = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $mensaje = "Intento de inicio de sesion fallido detectado en $env:COMPUTERNAME (evento 4625)"
    # Escribe el evento de advertencia en Application
    Write-EventLog -LogName Application -Source $fuenteEvento -EventId $idEvento -EntryType Warning -Message $mensaje
    # Añade la línea al log con la fecha y la hora
    #también apuntamos el usuario que ejecuta el script para saber con qué cuenta lo lanza la tarea
    Add-Content -Path $archivoLog -Value "[$fecha] ALERTA: $mensaje (ejecutado por $env:USERNAME)"
    exit 0   #0 = todo bien
}
catch {
    #si falla intentamos al menos apuntarlo en el log
    $errorMsg = $_.Exception.Message
    try { Add-Content -Path $archivoLog -Value "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] ERROR: $errorMsg" } catch {}
    exit 1   #1 = error
}
