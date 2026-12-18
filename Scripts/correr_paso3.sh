#!/usr/bin/env bash
# Paso 3: (a) re-reconciliar con la reidentificación por accesión y (b) barcoding gap por especie y linaje.
# Ejecutar en mis_datos/, donde están los .spart, PTPMLPartition, GMYC y los alineamientos.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# (a) Reconciliación: usa su correr_reconciliacion.sh con las equivalencias nuevas
cp "$SCRIPT_DIR/reconciliar_motus2.py" ./reconciliar_motus2.py
cp "$SCRIPT_DIR/equivalencias_nombres.tsv" ./equivalencias_nombres.tsv
cp "$SCRIPT_DIR/secuencias_mal_identificadas.txt" ./secuencias_mal_identificadas.txt
# (copia temporal fuera de Google Drive: 'sed -i' falla en carpetas montadas de Drive)
TMP=$(mktemp /tmp/correr_reconciliacion_XXXX.sh)
sed 's/^PREFIJO=.*/PREFIJO="reconciliacion_v3"/' correr_reconciliacion.sh > "$TMP"
bash "$TMP" || { echo "Falló la reconciliación"; rm -f "$TMP"; exit 1; }
rm -f "$TMP"

# (b) Barcoding gap: alineamiento recortado de cada marcador (el mismo que usó en ASAP)
ALN=(
"16S|16S_trim_sin_outg.fasta"
"28Sa|28Sa_sinclado.fa"
"28Sb|28Sb_sinclado_sin_outg.fa"
"COI|COI_v2_sin_outg.fasta"
)
for fila in "${ALN[@]}"; do
  IFS='|' read -r m aln <<< "$fila"
  [ -f "$aln" ] || aln=$(ls resultados_asap/"$aln" 2>/dev/null)
  if [ -z "$aln" ] || [ ! -f "$aln" ]; then echo "[$m] no encuentro el alineamiento; edite ALN en este script"; continue; fi
  python3 "$SCRIPT_DIR/barcoding_gap.py" --alineamiento "$aln" \
      --motus "reconciliacion_v3_binomial/${m}_MOTUs_por_secuencia.tsv" \
      --excluir secuencias_mal_identificadas.txt --marcador "$m" --salida barcoding_gap_v3
done
echo "Listo: reconciliacion_v3_binomial/, reconciliacion_v3_trinomial/ y barcoding_gap_v3/"
