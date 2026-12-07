# Backup-Dades_CV.ps1
# Configuración de rutas y variables
$origen      = "C:\TechCorp\Dades"
$destino     = "C:\TechCorp\Backup"
$archivoLog  = "C:\TechCorp\Logs\backup_dades.log"
$fechaNombre = Get-Date -Format "yyyyMMdd_HHmmss"
$zipDestino  = Join-Path $destino "Backup_Dades_$fechaNombre.zip"
$fuenteEvento = "TechCorp-Backup" #es el nombre como identificaremos el script si hay un error en el visor de eventos
#Creamos la función para escribir en el archivo log
#cada línea lleva la fecha y la hora para saber cuándo pasó cada cosa
function Escribir-Log {
    param([string]$mensaje)
    $marcaTiempo = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Add-Content -Path $archivoLog -Value "[$marcaTiempo] $mensaje"
}
#Todo va dentro del try porque si algo falla salta al catch
try {
    # Comprueba que la carpeta de origen existe forzamos error si no está
    if (-not (Test-Path -Path $origen)) {
        throw "La carpeta de origen $origen no existe." #genera un error intencionado para detener el script y saltar al bloque 'catch'
    }
    Escribir-Log "INICIO: Iniciando copia de seguridad de $origen"
    # Comprime la carpeta Dades en un archivo .zip con fecha
    #-ErrorAction Stop hace que si ocurre un fallo PowerShell lo trate como error crítico y salte al catch
    Compress-Archive -Path "$origen\*" -DestinationPath $zipDestino -Force -ErrorAction Stop
    Escribir-Log "OK: Archivo comprimido creado en $zipDestino"
    # Elimina copias de seguridad con más de 7 días de antigüedad
    $limiteDias = (Get-Date).AddDays(-7)
    #-lt = menor que, o sea las copias más antiguas que el límite
    $antiguos = Get-ChildItem -Path $destino -Filter "Backup_Dades_*.zip" | Where-Object { $_.LastWriteTime -lt $limiteDias }
    #recorremos las copias antiguas, las borramos y lo apuntamos en el log
    foreach ($fichero in $antiguos) {
        Remove-Item -Path $fichero.FullName -Force -ErrorAction Stop
        Escribir-Log "LIMPIEZA: Copia antigua eliminada ($($fichero.Name))"
    }
    Escribir-Log "FIN: Copia de seguridad completada correctamente."
    exit 0
}
catch {
    $errorMsg = $_.Exception.Message    #guardamos el mensaje del error
    # Intenta registrar el fallo en nuestro archivo de log
    #va en otro try por si el fallo es justo que no se puede escribir en el log
    try {
        Escribir-Log "ERROR: $errorMsg"
    } catch {}
    # Genera evento de error en el registro Application de Windows
    #así el error se ve en el visor de eventos aunque nadie mire el log
    Write-EventLog -LogName "Application" -Source $fuenteEvento -EventId 1001 -EntryType Error -Message "Fallo en el script Backup-Dades_CV.ps1: $errorMsg"
    #Termina con código de salida distinto de cero
    exit 1
}
