#!/bin/bash
# Script: backup_dades_cv.sh
# Copia comprimida de /var/dades con suma SHA-256 y retención de 7 días.
# Lo ejecuta el usuario de servicio svc-backup desde /etc/cron.d/techcorp-cv

# 1. Bash en modo estricto
set -euo pipefail

# 2. Variables de configuración
ORIGEN="/var/dades"
DESTINO="/var/backups/techcorp"
FECHA=$(date +%Y%m%d_%H%M%S)
NOMBRE_BACKUP="backup_dades_${FECHA}.tar.gz"
ARCHIVO_LOG="/var/log/backup_dades.log"
RETENCION_DIAS=7

# 3. Función de registro con marca de tiempo ISO 8601
registrar_mensaje() {
    local nivel="$1"
    local mensaje="$2"
    local timestamp
    timestamp=$(date -Iseconds)
    echo "${timestamp} [${nivel}] ${mensaje}" | tee -a "${ARCHIVO_LOG}"
}

# 4. Comprobación previa de existencia del origen
if [ ! -d "${ORIGEN}" ]; then
    registrar_mensaje "ERROR" "El directorio de origen ${ORIGEN} no existe. Abortando tarea"
    exit 1
fi

mkdir -p "${DESTINO}"
touch "${ARCHIVO_LOG}"

registrar_mensaje "INFO" "Iniciando copia de seguridad de ${ORIGEN} en ${DESTINO}/${NOMBRE_BACKUP}"

# 5. Generación de copia comprimida con tar y gzip
if tar -czf "${DESTINO}/${NOMBRE_BACKUP}" -C "${ORIGEN}" . ; then
    registrar_mensaje "INFO" "Copia comprimida creada con éxito: ${NOMBRE_BACKUP}"
else
    registrar_mensaje "ERROR" "Ha fallado la compresión del archivo."
    exit 2
fi

# 6. Suma SHA-256 para poder comprobar la integridad de la copia
if sha256sum "${DESTINO}/${NOMBRE_BACKUP}" > "${DESTINO}/${NOMBRE_BACKUP}.sha256" ; then
    registrar_mensaje "INFO" "Suma SHA-256 generada correctamente."
else
    registrar_mensaje "ERROR" "Ha fallado la generación del checksum SHA-256."
    exit 3
fi

# 7. Política de retención de 7 días
registrar_mensaje "INFO" "Aplicando política de retención (${RETENCION_DIAS} días)..."
find "${DESTINO}" -type f \( -name "backup_dades_*.tar.gz" -o -name "backup_dades_*.sha256" \) -mtime +"${RETENCION_DIAS}" -exec rm -f {} \;
registrar_mensaje "INFO" "Política de retención aplicada correctamente."

registrar_mensaje "INFO" "Proceso de copia de seguridad finalizado con éxito."
exit 0
