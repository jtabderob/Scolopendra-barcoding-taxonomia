#!/usr/bin/env bash
# correr_reconciliacion.sh — corre reconciliar_motus2.py para los 4 marcadores,
# a nivel binomial y trinomial. Edite SÓLO la sección de archivos si algún
# nombre es distinto. Si un archivo no existe, ese método se omite (y se avisa).
#
# Uso (en la carpeta mis_datos):   bash correr_reconciliacion.sh

SCRIPT=reconciliar_motus2.py

# ------------------- ARCHIVOS (edite aquí si hace falta) -------------------
# marcador | bPTP | ASAP (.spart) | GMYC (_spec.csv) | duplicados ("" si no hay)
MARCADORES=(
"16S|resultados_bPTP_16S.PTPMLPartition.txt|resultados_asap/16S_trim_sin_outg.fasta.spart|16S_hap_GMYC_spec.csv|16S_duplicados.txt"
"28Sa|resultados_bPTP_28Sa.PTPMLPartition.txt|resultados_asap/28Sa_sinclado.fa.spart|28Sa_hap_GMYC_spec.csv|28Sa_duplicados.txt"
"28Sb|resultados_bPTP_28Sb.PTPMLPartition.txt|resultados_asap/28Sb_sinclado_sin_outg.fa.spart|28Sb_GMYC_spec.csv|"
"COI|resultados_bPTP_COI.PTPMLPartition.txt|resultados_asap/COI_v2_sin_outg.fasta.spart|COI_hap_GMYC_spec.csv|COI_duplicados.txt"
)
# GMYC excluido por no ser informativo (umbral en las puntas o casi todo fusionado)
SIN_GMYC="COI 28Sb"
# Tabla de equivalencias de nombres ("" para no armonizar)
EQUIV="equivalencias_nombres.tsv"
# Accesiones mal identificadas a omitir ("" para ninguna)
EXCLUIR="secuencias_mal_identificadas.txt"
# Carpeta de salida (prefijo)
PREFIJO="reconciliacion_v3"
# ----------------------------------------------------------------------------

[ -f "$SCRIPT" ] || { echo "No encuentro $SCRIPT en esta carpeta"; exit 1; }
grep -q "renombrar" "$SCRIPT" || { echo "$SCRIPT es una versión vieja: descargue la última"; exit 1; }

for nivel in binomial trinomial; do
  S=${PREFIJO}_$nivel
  rm -rf "$S"
  ex=""; [ $nivel = trinomial ] && ex="--trinomial"
  echo; echo "=================== $nivel ==================="
  for fila in "${MARCADORES[@]}"; do
    IFS='|' read -r m bptp asap gmyc dup <<< "$fila"
    args=(--marcador "$m" --salida "$S")
    [ -n "$ex" ] && args+=("$ex")
    if [ -n "$EXCLUIR" ] && [ -f "$EXCLUIR" ]; then args+=(--excluir "$EXCLUIR"); fi
    if [ -n "$EQUIV" ]; then
      if [ -f "$EQUIV" ]; then args+=(--renombrar "$EQUIV"); else echo "  AVISO: falta $EQUIV -> nombres sin armonizar"; fi
    fi
    if [ -f "$bptp" ]; then args+=(--bptp "$bptp"); else echo "  [$m] AVISO: falta $bptp -> sin bPTP"; fi
    if [ -f "$asap" ]; then args+=(--asap "$asap"); else echo "  [$m] AVISO: falta $asap -> sin ASAP"; fi
    if [[ " $SIN_GMYC " == *" $m "* ]]; then
      echo "  [$m] GMYC excluido por decisión (SIN_GMYC)"
    elif [ -f "$gmyc" ]; then
      args+=(--gmyc "$gmyc")
      if [ -n "$dup" ]; then
        if [ -f "$dup" ]; then args+=(--gmyc-duplicados "$dup"); else echo "  [$m] AVISO: falta $dup"; fi
      fi
    else
      echo "  [$m] AVISO: falta $gmyc -> sin GMYC"
    fi
    echo "--- $m"
    python3 "$SCRIPT" "${args[@]}"
  done
done
echo
echo "Listo. Resultados en ${PREFIJO}_binomial/ y ${PREFIJO}_trinomial/"
echo "Tabla principal: ${PREFIJO}_binomial/resumen_MOTUs.tsv"
