#!/usr/bin/env bash
# Verifica se a raiz do Lumina existe e tem o que o paridade precisa. Sai com 1 e mensagem se faltar.
# Uso: bash tests/check_lumina.sh [RAIZ_DO_LUMINA]   (padrao: ../Lumina ao lado deste repositorio)
here="$(cd "$(dirname "$0")" && pwd)"
lum="${1:-$here/../../Lumina}"
faltam=()
[ -d "$lum" ] || { echo "ERRO: pasta do Lumina nao encontrada: $lum" >&2; echo "Clone o Lumina ao lado deste repositorio (ou passe o caminho: bash tests/run.sh /caminho/para/Lumina)." >&2; exit 1; }
for rel in lumina/lexer/lexer.py lumina/lexer/tokens.py examples lumina_core; do
    [ -e "$lum/$rel" ] || faltam+=("$rel")
done
if [ ${#faltam[@]} -gt 0 ]; then
    echo "ERRO: a pasta $lum nao parece ser o Lumina; faltam: ${faltam[*]}" >&2
    exit 1
fi
echo "OK: Lumina encontrado em $lum"
