#!/bin/sh
# FARO · registro de integridad · comprobar todos los bloques sin red (añadido al cierre, enero de 2027).
# Uso, desde la raíz del repositorio: sh tools/comprobar-bloques.sh
# Recalcula la huella de cada bloque de cada archivo, y la compara con la que lleva debajo.
d=$(mktemp -d)
awk -v d="$d" '
  /^faro-sello-v[12]$/ { n++; f = d "/" n; printf "%s\n", $0 > f; a = 1; next }
  a && /^huella=/      { close(f); print FILENAME, substr($0, 8) > (f ".h"); a = 0; next }
  a                    { printf "%s\n", $0 > f }
' integridad/[0-9]*.txt notas/*.txt
bien=0; mal=0
for f in "$d"/*.h; do
  [ -f "$f" ] || continue   # sin bloques, el comodín llega sin expandir: no es un bloque
  read archivo huella < "$f"
  case "$huella" in *[!0-9a-f]*|"") huella="(huella mal escrita)" ;; esac
  [ "${#huella}" -eq 64 ] || huella="(huella mal escrita)"
  if [ "$(sha256sum "${f%.h}" | cut -c1-64)" = "$huella" ]; then bien=$((bien+1)); else mal=$((mal+1)); echo "NO CUADRA: $archivo $huella"; fi
done
echo "bloques que cuadran: $bien · que no: $mal"; rm -r "$d"
# Cero bloques leídos no es «todo bien»: es que no se ha leído nada (otra carpeta, otro formato).
[ "$bien" -gt 0 ] || { echo "no he leído ningún bloque: ¿estás en la raíz del registro?"; exit 1; }
[ "$mal" -eq 0 ]
