# Imprime os tokens do lexer Python do Lumina no mesmo formato de tools/lexdump.ofs.
# Erro de lexing vira uma linha "ERRO<TAB>mensagem<TAB>linha<TAB>coluna", na mesma posicao do Python.
# Uso: python3 -I tests/dump_lumina.py RAIZ_DO_LUMINA ARQUIVO.lm
import sys

raiz, caminho = sys.argv[1], sys.argv[2]
sys.path.insert(0, raiz)
from lumina.lexer.lexer import Lexer  # noqa: E402


def esc(v):
    return v.replace("\\", "\\\\").replace("\n", "\\n").replace("\t", "\\t").replace("\r", "\\r")


with open(caminho, encoding="utf-8", newline="") as f:
    src = f.read()
lx = Lexer(src, caminho)
try:
    tokens = lx.tokenize()
except SyntaxError as e:
    msg = str(e).split(": ", 1)[-1]
    sys.stdout.write(f"ERRO\t{esc(msg)}\t{lx.line}\t{lx.col}\n")
    sys.exit(0)
for t in tokens:
    sys.stdout.write(f"{t.type.name}\t{esc(t.value)}\t{t.line}\t{t.col}\n")
