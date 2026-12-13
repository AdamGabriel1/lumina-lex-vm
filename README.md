# lumina-lex-vm: lexer do Lumina em OFS (item 8 do plano do port)

Port do lexer Python do Lumina (`../Lumina/lumina/lexer/lexer.py` e `tokens.py`) para OFS.
O documento de ideias `IDEIAS-OFS.md` citado antes nao existe neste workspace; o plano esta resumido aqui e nos testes.

## Setup

1. Ter `bash`, `awk`, `diff`, `python3` e o binario `/usr/bin/ofs` (os scripts chamam esse caminho fixo).
2. Clonar ou colocar o Lumina ao lado deste repositorio, em `../Lumina` (ou seja, `linguagem-ofs/Lumina`). Outro caminho pode ser passado como argumento.
3. Verificar:

```bash
bash tests/check_lumina.sh             # sai com 1 e mensagem se ../Lumina faltar
```

A maquina virtual (`tests/run_vm.sh`) nao precisa do Lumina.

## Arquivos

| Caminho | O que e |
|---|---|
| `lib/lumina_lex.ofs` | O lexer. `lex(src) -> Array<obsidian>`, uma linha por token: `TIPO<TAB>valor<TAB>linha<TAB>coluna`. |
| `tools/lexdump.ofs` | Imprime os tokens de um arquivo (caminho em `LEX_FILE`). |
| `tests/dump_lumina.py` | Imprime os tokens com o lexer Python, no mesmo formato. |
| `tests/check_lumina.sh` | Verifica se `../Lumina` existe e tem o necessario. `run.sh` chama antes de comecar. |
| `tests/run.sh` | Paridade: compara a saida do OFS com a do Python em cada arquivo do corpus. |
| `tests/casos/*.lm` | Casos sinteticos: numeros, escapes, f-string, comentarios, continuacao entre parenteses, blocos, CRLF, UTF-8 e erro. |
| `vm/lumavm.ofs` | Maquina virtual de pilha (item 9): montador de texto e execucao. |
| `tests/test_vm.ofs` | Casos da maquina virtual, com a saida esperada em `tests/expected_vm.txt`. |
| `tests/run_vm.sh` | Regressao da maquina virtual: compara `test_vm.ofs` com `expected_vm.txt`. |

## Uso

```bash
bash tests/check_lumina.sh             # confere ../Lumina antes de rodar a paridade
bash tests/run.sh                      # lexer: usa ../Lumina ao lado deste repositorio
bash tests/run.sh /caminho/para/Lumina
bash tests/run_vm.sh                   # maquina virtual (item 9, nao depende do Lumina)
LEX_FILE=arquivo.lm /usr/bin/ofs run tools/lexdump.ofs
```

O corpus e `Lumina/examples/*.lm`, `Lumina/lumina_core/*.lm` e `tests/casos/*.lm`.
O resultado atual: 87 de 87 iguais (85 com tokens, 2 de erro de lexing na mesma linha e coluna).

## O que o port cobre

- Identificadores e as 40 palavras-chave do `tokens.py`.
- Numeros decimais, hex (`0x`), binarios (`0b`), octais (`0o`) e floats com expoente.
- Strings com escapes (`\n \t \r \a \b \f \v \\ \" \'`; outros escapes ficam como `\` + caractere) e f-strings (emitidas como `STRING` com `f"..."`, como no Python).
- Comentarios `#` e `/* */`.
- Operadores e pontuacao (todos os do Python).
- `NEWLINE`, `INDENT`, `DEDENT` e `EOF`, com a mesma regra de profundidade de parenteses (dentro de `( [ {` a quebra de linha nao gera token).
- Erros de lexing: aparecem como `ERRO<TAB>mensagem<TAB>linha<TAB>coluna`, na posicao do Python.

## Limites conhecidos

- Coluna conta codepoints UTF-8 (bytes de continuacao nao contam), como o Python.
- Bytes acima de 127 contam como letras em identificadores. Isso aproxima o `isalpha` do Python, mas nao e igual para todo caractere Unicode.
- Byte NUL (`\0`) no fonte e escape `\0` nao sao suportados: a string OFS nao guarda NUL.
- Quando o Python rejeita o arquivo, o Python so devolve o erro, sem os tokens anteriores; a paridade nesse caso compara so a linha de `ERRO`.
- Nao ha parser nem AST: o port e so do lexer.

## Por que o formato de saida e texto

O OFS nao tem struct de token com campos dinamicos em array; usar uma linha por token permite comparar com o Python por `diff`, sem precisar de um harness de estruturas.

## Item 9: maquina virtual de pilha (`vm/lumavm.ofs`)

Maquina de pilha pequena com montador de texto (duas passagens, rotulos) e execucao.
Instrucoes: `PUSH n DUP POP ADD SUB MUL DIV MOD LT EQ LOAD i STORE i JMP JZ PRINT HALT`; 16 variaveis.
Erros de montagem e de execucao (divisao por zero, pilha vazia, rotulo ausente, limite de 1.000.000 de passos) voltam como texto.
Testes: `bash tests/run_vm.sh` (compara com `tests/expected_vm.txt`; 20 casos, incluindo fatorial e soma com laco).
Limite: `MOD` segue a convencao de C (`-7 MOD 3 = -1`); o Python daria `2`.
