# alta_usuarios.ps1
# Crea los usuarios de usuarios_alta.csv en su OU y los mete en el grupo de su departamento.
# Si el usuario ya existe, lo salta, así se puede ejecutar varias veces sin duplicar.

#Primero pedimos la contraseña inicial (en la práctica estaba escrita en el script; aquí se pide al ejecutarlo)
$PasswordSegura = Read-Host "Contraseña inicial para los nuevos usuarios" -AsSecureString

#Ahora se leerá el archivo CSV
$Usuarios = Import-Csv -Path ".\usuarios_alta.csv" -Encoding utf8

#Ahora se recorrerá cada usuario del archivo
foreach ($U in $Usuarios) {
    if (-not (Get-ADUser -Filter "SamAccountName -eq '$($U.samAccountName)'")) {

        #Creamos el usuario con los atributos
        New-ADUser `
            -SamAccountName $U.samAccountName `
            -UserPrincipalName "$($U.samAccountName)@techcorp.local" `
            -Name "$($U.givenName) $($U.sn)" `
            -GivenName $U.givenName `
            -Surname $U.sn `
            -DisplayName "$($U.givenName) $($U.sn)" `
            -Department $U.departamento `
            -Title $U.titulo `
            -Path $U.OU `
            -AccountPassword $PasswordSegura `
            -Enabled $true `
            -ChangePasswordAtLogon $true

        Write-Host "[OK] Usuario $($U.samAccountName) creado con exito." -ForegroundColor Green

        #Ahora hacemos la asignación al grupo según los departamentos
        if ($U.departamento -eq "Sistemas") {
            Add-ADGroupMember -Identity "GG_Sistemas" -Members $U.samAccountName
            Write-Host "     -> Añadido al grupo GG_Sistemas" -ForegroundColor Cyan
        }
        elseif ($U.departamento -eq "Desarrollo") {
            Add-ADGroupMember -Identity "GG_Desarrollo" -Members $U.samAccountName
            Write-Host "     -> Añadido al grupo GG_Desarrollo" -ForegroundColor Cyan
        }
        elseif ($U.departamento -eq "Soporte_Tecnico") {
            Add-ADGroupMember -Identity "GG_Soporte_Tecnico" -Members $U.samAccountName
            Write-Host "     -> Añadido al grupo GG_Soporte_Tecnico" -ForegroundColor Cyan
        }
    } else {
        Write-Host "[!] El usuario $($U.samAccountName) ya existe." -ForegroundColor Yellow
    }
}
