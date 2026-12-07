# Comprova-Disc_CV.ps1
# Script que mira el espacio de los discos fijos del servidor.
# Si un disco pasa del umbral de aviso escribe un evento de advertencia en Application
# y si pasa del umbral de error escribe un evento de error.
# Los umbrales son parámetros, así se pueden cambiar al ejecutarlo sin tocar el código
param(
    [int]$UmbralAviso = 80,   #% de disco ocupado a partir del cual avisamos
    [int]$UmbralError = 90    #% de disco ocupado a partir del cual ya es un error
)
# Configuración de variables
$fuenteEvento = "TechCorp-Disc"   #origen que registramos antes como administrador
$idAviso      = 2001              #ID para los eventos de advertencia
$idError      = 2002              #ID para los eventos de error
$archivoLog   = "C:\TechCorp\Logs\comprova_disc.log"
#función para escribir en el log, igual que en los otros scripts
function Escribir-Log {
    param([string]$mensaje)
    $marcaTiempo = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Add-Content -Path $archivoLog -Value "[$marcaTiempo] $mensaje"
}
try {
    Escribir-Log "INICIO: Comprobacion de discos (aviso: $UmbralAviso%, error: $UmbralError%)"
    #DriveType=3 son los discos locales fijos (así no salen USB ni CD)
    $discos = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DriveType=3"
    foreach ($disco in $discos) {
        #calculamos el % ocupado: (total - libre) / total * 100
        $usado   = [math]::Round((($disco.Size - $disco.FreeSpace) / $disco.Size) * 100, 1)
        $libreGB = [math]::Round($disco.FreeSpace / 1GB, 1)
        $mensaje = "Disco $($disco.DeviceID) con $usado% ocupado y $libreGB GB libres"
        #miramos primero el error porque es el umbral más alto
        if ($usado -ge $UmbralError) {
            Write-EventLog -LogName Application -Source $fuenteEvento -EventId $idError -EntryType Error -Message "ERROR de espacio en disco. $mensaje (umbral de error: $UmbralError%)"
            Escribir-Log "ERROR: $mensaje"
        }
        elseif ($usado -ge $UmbralAviso) {
            Write-EventLog -LogName Application -Source $fuenteEvento -EventId $idAviso -EntryType Warning -Message "AVISO de espacio en disco. $mensaje (umbral de aviso: $UmbralAviso%)"
            Escribir-Log "AVISO: $mensaje"
        }
        else {
            #si está por debajo de los dos umbrales solo lo apuntamos en el log
            Escribir-Log "OK: $mensaje"
        }
    }
    Escribir-Log "FIN: Comprobacion terminada."
    exit 0   #0 = el script ha funcionado (aunque haya avisado de un disco lleno)
}
catch {
    $errorMsg = $_.Exception.Message
    try { Escribir-Log "ERROR del script: $errorMsg" } catch {}
    exit 1   #1 = el script ha fallado
}
