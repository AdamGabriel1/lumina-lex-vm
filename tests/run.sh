#!/usr/bin/env bash
# Paridade entre o lexer OFS (lib/lumina_lex.ofs) e o lexer Python do Lumina.
# Uso: bash tests/run.sh [RAIZ_DO_LUMINA]   (padrao: ../Lumina ao lado deste repositorio)
# Para cada examples/*.lm, lumina_core/*.lm e tests/casos/*.lm compara a saida token a token. Quando o Python
# rejeita o arquivo, compara a posicao (linha e coluna) do erro de lexing.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
lum="${1:-$here/../../Lumina}"
bash "$here/check_lumina.sh" "$lum" || exit 1
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail=0; ok=0
for f in "$lum"/examples/*.lm "$lum"/lumina_core/*.lm "$here"/casos/*.lm; do
    nome="$(basename "$f")"
    python3 -I "$here/dump_lumina.py" "$lum" "$f" > "$tmp/py.txt" 2>/dev/null
    if ! env -i HOME="$HOME" PATH=/usr/bin:/bin TERM=dumb NO_COLOR=1 OFS_CRYSTALLIZE=0 OFS_PROGRESS=plain \
         LEX_FILE="$f" timeout 300 /usr/bin/ofs run "$here/../tools/lexdump.ofs" > "$tmp/ofs.txt" 2>"$tmp/err.txt"; then
        echo "FAIL $nome (ofs falhou: $(head -c 200 "$tmp/err.txt"))"; fail=$((fail+1)); continue
    fi
    # Mensagens de erro podem diferir; comparam-se tipo, linha e coluna do ERRO.
    norm() { awk -F'\t' 'BEGIN{OFS="\t"} $1=="ERRO"{$2="*"} {print}' "$1"; }
    if grep -q "^ERRO" "$tmp/py.txt"; then
        # Python so devolve o erro (sem os tokens anteriores): compara so a ultima linha do OFS
        tail -1 "$tmp/ofs.txt" > "$tmp/ofs_last.txt"
        if diff -q <(norm "$tmp/py.txt") <(norm "$tmp/ofs_last.txt") >/dev/null && grep -q "^ERRO" "$tmp/ofs_last.txt"; then
            echo "PASS $nome (erro de lexing na mesma posicao: $(cut -f3,4 "$tmp/py.txt"))"; ok=$((ok+1))
        else
            echo "FAIL $nome (erro: python $(head -1 "$tmp/py.txt" | cut -f3,4); ofs $(tail -1 "$tmp/ofs.txt"))"; fail=$((fail+1))
        fi
        continue
    fi
    if diff -q <(norm "$tmp/py.txt") <(norm "$tmp/ofs.txt") >/dev/null; then
        if grep -q "^ERRO" "$tmp/py.txt"; then
            echo "PASS $nome (erro de lexing na mesma posicao: $(grep '^ERRO' "$tmp/py.txt" | cut -f3,4))"
        else
            echo "PASS $nome ($(wc -l < "$tmp/py.txt") tokens)"
        fi
        ok=$((ok+1))
    else
        echo "FAIL $nome (primeira diferenca:)"; diff <(norm "$tmp/py.txt") <(norm "$tmp/ofs.txt") | head -4; fail=$((fail+1))
    fi
done
echo "resumo: $ok iguais, $fail diferentes"
[ $fail -eq 0 ]
