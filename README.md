# Bancada — inventário espacial (Godot 4.8)

Projeto isolado: abra a pasta no Godot e rode (F5). A cena principal é `demo/demo.tscn`.

## Arquitetura

```
src/bench/                      NÚCLEO — sem Node, sem UI, reaproveitável no jogo
  bench_board.gd                estado do grid (5×4), ocupação, lock, sinais
  piece_shape.gd                formato (células) + rotação
  piece_definition.gd           dado estático da peça, montado por composição
  piece_instance.gd             peça do jogador (origem, rotação, placed)
  placement/
    placement_rule.gd           STRATEGY: regra de posicionamento
    rules/                      Locked, RotationAllowed, Bounds, Overlap, AllowedRows
  rotation/
    rotation_policy.gd          STRATEGY: rotações permitidas
    no_rotation / axis_swap_rotation / full_rotation
  components/
    piece_component.gd          COMPOSITION: dados/comportamento anexáveis
    tags_component.gd           exemplo
  catalog/piece_catalog.gd      ingredientes e pratos de exemplo

demo/                           CAMADA VISUAL (descartável)
  demo.tscn / demo.gd           UI montada em código
  bench_view.gd                 grid desenhado + input (pegar, girar, soltar)
  piece_view.gd                 desenho de uma peça

tests/test_bench.gd             testes headless do núcleo
```

### Como estender

| Quero…                                   | Faço…                                                          |
|------------------------------------------|----------------------------------------------------------------|
| Nova regra global (ex.: zona proibida)   | subclasse de `PlacementRule` e adiciono em `BenchBoard.rules`  |
| Regra só de uma peça (ex.: só no fundo)  | `def.placement_rules.append(AllowedRowsRule...)` (linhas contadas a partir do fundo) |
| Nova política de rotação                 | subclasse de `RotationPolicy` (`allowed_rotations`)            |
| Efeito/sinergia/tag numa peça            | subclasse de `PieceComponent` e `def.components.append(...)`   |
| Formato não retangular (L, T…)           | `PieceShape` com `cells` manual — nada mais muda               |
| Novo ingrediente                         | uma linha em `PieceCatalog.all()` (ou um `.tres`)              |

O board nunca conhece peças específicas: só valida via regras. A UI nunca decide regras: só chama
`board.evaluate()` (prévia) e `board.place()` / `board.remove()`.

Convenção de formato: `colunas × linhas`. `1×2` = 1 coluna, 2 linhas (vertical); girado vira `2×1`.
Linha 0 = frente, linha 3 = fundo.

## Redimensionar a grade

A grade cresce pelo **topo** (nova linha na frente) e pela **direita** (nova coluna):

```
 ______
       |
```

- `board.add_column()` / `remove_column()` / `add_row()` / `remove_row()` devolvem um `PlacementResult`.
- `add_row()` empurra todas as peças 1 linha para baixo; o fundo nunca se mexe. Por isso `AllowedRowsRule`
  conta linhas a partir do fundo.
- Remover só funciona se a borda (linha da frente / coluna da direita) estiver vazia, então nenhuma
  peça é perdida. Também é bloqueado durante o combate.
- Limites em `board.min_columns / max_columns / min_rows / max_rows` (padrão 1..10 e 1..8).
- A UI escuta o sinal `board.grid_resized(columns, rows)`: `BenchView` recalcula o tamanho da célula,
  reposiciona as peças e redesenha os rótulos. Os nomes (Frente, Meio-frente, Meio-fundo, Fundo, "Meio N"…)
  vêm de `board.row_name(y)` / `BenchBoard.depth_name(y, count)`, então se ajustam a qualquer quantidade de linhas.
- `can_add_*` / `can_remove_*` servem para habilitar/desabilitar botões (a demo faz isso e mostra o motivo no tooltip).

## Controles da demo

- Clique num item do catálogo (ou do armazenamento) para pegar a peça
- Clique no grid para posicionar (verde = encaixa, vermelho = inválido; se inválido continua na mão)
- Clique fora do grid: manda para o armazenamento
- `R` ou botão direito: girar (respeita a política da peça)
- `Esc`: cancelar · `Del`: descartar
- Clique numa peça da bancada: pegar de novo
- "Iniciar combate": trava a bancada (não dá para pegar/mover)

## Testes

```
godot --headless --import
godot --headless -s tests/test_bench.gd
```
