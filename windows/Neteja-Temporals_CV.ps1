# Neteja-Temporals_CV.ps1
# Borra de C:\TechCorp\Temporals los archivos de más de 3 días.
# Con -WhatIf solo enseña lo que borraría.
param([switch]$WhatIf)   #si ponemos -WhatIf al ejecutar el script esta variable vale true
# Configuración de rutas y variables
$carpeta    = "C:\TechCorp\Temporals"
$archivoLog = "C:\TechCorp\Logs\neteja_temporals.log"
$dias       = 3
$limite     = (Get-Date).AddDays(-$dias)   #fecha de hace 3 días, lo que sea más antiguo se borra
#función para escribir en el log
function Escribir-Log {
    param([string]$mensaje)
    $marcaTiempo = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Add-Content -Path $archivoLog -Value "[$marcaTiempo] $mensaje"
}
#para que en el log se vea en qué modo se ha ejecutado
if ($WhatIf) { $modo = "SIMULACION" } else { $modo = "REAL" }
try {
    Escribir-Log "INICIO: Limpieza de $carpeta en modo $modo (archivos de mas de $dias dias)"
    # Comprueba que la carpeta existe, si no está forzamos un error
    if (-not (Test-Path -Path $carpeta)) {
        throw "La carpeta $carpeta no existe."
    }
    #buscamos solo archivos -File con fecha de modificación anterior al límite
    $antiguos = Get-ChildItem -Path $carpeta -File | Where-Object { $_.LastWriteTime -lt $limite }
    if (-not $antiguos) {
        Escribir-Log "No hay archivos con mas de $dias dias."
    }
    foreach ($fichero in $antiguos) {
        if ($WhatIf) {
            #modo simulación: Remove-Item con -WhatIf nos dice lo que haría
            Remove-Item -Path $fichero.FullName -WhatIf
            Escribir-Log "SIMULACION: se eliminaria $($fichero.Name)"
        }
        else {
            # modo real: ahora sí lo borramos
            Remove-Item -Path $fichero.FullName -Force -ErrorAction Stop
            Escribir-Log "ELIMINADO: $($fichero.Name)"
        }
    }
    Escribir-Log "FIN: Limpieza terminada correctamente."
    exit 0   #0 = todo bien
}
catch {
    $errorMsg = $_.Exception.Message
    try { Escribir-Log "ERROR: $errorMsg" } catch {}
    exit 1   #1 = error
}
