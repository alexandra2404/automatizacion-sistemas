# Get-InventariTasques_CV.ps1
# Script que hace un inventario de todas las tareas de la carpeta \TechCorp
# con su estado, última ejecución, último resultado, próxima ejecución, cuenta y acción,
# lo enseña por pantalla y lo exporta a un archivo CSV
# Configuración de variables
$carpeta    = "\TechCorp\"   #carpeta del programador que tiene que acabar en \
$archivoCsv = "C:\TechCorp\Logs\inventari_tasques.csv"
#sacamos todas las tareas de la carpeta
$tareas = Get-ScheduledTask -TaskPath $carpeta
#lista vacía donde iremos guardando una fila por cada tarea
$inventario = @()
foreach ($tarea in $tareas) {
    #Get-ScheduledTask no tiene la última ejecución ni el resultado,
    #así que los sacamos con Get-ScheduledTaskInfo
    $info = Get-ScheduledTaskInfo -TaskPath $tarea.TaskPath -TaskName $tarea.TaskName
    #juntamos el programa y sus argumentos para ver la acción completa
    $accion = "$($tarea.Actions.Execute) $($tarea.Actions.Arguments)"
    #creamos la fila con los datos que queremos y la añadimos a la lista
    $inventario += [PSCustomObject]@{
        Tarea            = $tarea.TaskName
        Estado           = $tarea.State
        UltimaEjecucion  = $info.LastRunTime
        UltimoResultado  = '0x{0:X}' -f $info.LastTaskResult   #lo pasamos a hexadecimal como en la consola (0x0, 0x1...)
        ProximaEjecucion = $info.NextRunTime
        Cuenta           = $tarea.Principal.UserId
        Accion           = $accion
    }
}
#lo enseñamos por pantalla en formato lista para que se lea bien
$inventario | Format-List
#lo exportamos a CSV
#-NoTypeInformation quita una línea de información de PowerShell que sale al principio del archivo
#-Delimiter ";" para que al abrirlo en Excel en español cada dato salga en su columna
$inventario | Export-Csv -Path $archivoCsv -NoTypeInformation -Delimiter ";" -Encoding UTF8
Write-Host "Inventario exportado a $archivoCsv"
