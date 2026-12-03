# Trabalho Final — Programação Funcional

Aplicações desenvolvidas para a disciplina de **Aspectos de Linguagens de Programação (BCC6002)** da Universidade Tecnológica Federal do Paraná (UTFPR — Campus Campo Mourão), semestre 2026/2, sob orientação do Prof. Dr. Rodrigo Hübner.

## Integrantes

- **Kaio Felipe C. Amorim** - RA: 2650436
- **João Gabriel Wolf** - RA: 2650428

---

## Parte 1 - Analisador de Textos e Frequência de Palavras

### Linguagem e Ferramentas Utilizadas

- **Linguagem:** Rust
- **Gerenciador de pacotes e build:** Cargo
- **Bibliotecas:**
  - [`clap`](https://crates.io/crates/clap): interpretação de argumentos de linha de comando (CLI).
  - [`anyhow`](https://crates.io/crates/anyhow): tratamento de erros.

#### Justificativa da escolha da linguagem

Rust foi escolhido por unir forte segurança de memória e tipagem estática com suporte nativo de primeira classe a conceitos de programação funcional. Por padrão, todas as variáveis em Rust são **imutáveis**, o que incentiva a escrita de funções puras e evita efeitos colaterais indesejados. Além disso, a biblioteca padrão oferece iteradores com **avaliação preguiçosa (*lazy evaluation*)** e combinadores funcionais (`map`, `filter`, `fold`, `take`, etc.) com abstração de custo zero (*zero-cost abstractions*), permitindo construir pipelines de transformação de dados legíveis, expressivos e eficientes.

---

### Funcionalidades Implementadas

1. **Leitura de texto:** aceita texto diretamente pela linha de comando (entre aspas) ou a partir de um arquivo de texto (`-c` / `--content-file`).
2. **Normalização e limpeza:** converte todo o texto para minúsculas e remove pontuação e espaços em branco usando o método `is_alphanumeric()`.
3. **Remoção de stopwords:** permite fornecer um arquivo contendo palavras irrelevantes (uma por linha) via `-s` / `--stopwords-file`, que são desconsideradas na análise.
4. **Contagem total de palavras:** calcula e exibe o total de palavras consideradas no texto.
5. **Frequência absoluta de palavras:** contabiliza quantas vezes cada palavra ocorre.
6. **Ranking das palavras mais frequentes (Top N):** exibe as `N` palavras mais relevantes, configurável pelo usuário via `-r` / `--ranking` (padrão: `10`).
7. **Ordenação configurável:** permite ordenar os resultados por frequência decrescente (com desempate alfabético) ou em ordem alfabética via `-o` / `--order-by` (`frequency` ou `alphabetical-order`).
8. **Frequência relativa:** calcula a proporção de ocorrência de cada palavra em relação ao total de palavras consideradas.

---

### Instalação e Execução

#### Pré-requisitos

- [Rust e Cargo](https://www.rust-lang.org/tools/install) instalados na máquina.

#### Compilação

```bash
cargo build --release
```

#### Execução

Você pode passar o texto diretamente ou apontar para um arquivo:

```bash
# Passando texto diretamente
cargo run -- "Programação funcional utiliza funções. Funções podem ser combinadas e funções podem ser reutilizadas."

# Lendo texto de um arquivo
cargo run -- --content-file texto.txt

# Com arquivo de stopwords, limite de ranking e ordenação alfabética
cargo run -- --content-file texto.txt --stopwords-file stopwords.txt --ranking 5 --order-by alphabetical-order
```

Para consultar todas as opções disponíveis:

```bash
cargo run -- --help
```

---

### Conceitos de Programação Funcional Aplicados

Abaixo estão os conceitos de programação funcional utilizados na implementação, sua contribuição para a solução e os respectivos trechos de código.

#### 1. Map
Aplica uma transformação a cada elemento de uma coleção ou tipo opcional (`Option`), produzindo novos valores sem alterar os dados originais.
- **Contribuição:** normalização das stopwords e projeção de estruturas `(palavra, frequência)` para o ranking final, além de transformar caminhos de arquivos opcionais em dados carregados.
- **Onde aparece:**
  - `src/stopwords.rs` — função `read_stopwords`:
    ```rust
    let stopwords = stopwords_content
        .lines()
        .map(|stopword| stopword.trim().to_lowercase())
        .filter(|stopword| !stopword.is_empty())
        .collect::<HashSet<_>>();
    ```
  - `src/statistics.rs` — método `WordsCountAndFrequency::with_ranking`:
    ```rust
    let ranking = ranking.into_iter().map(|(word, _)| word).collect();
    ```
  - `src/main.rs` — função `get_stopwords`:
    ```rust
    args.stopwords_file.as_deref().map(read_stopwords)
    ```

#### 2. Filter
Seleciona apenas os elementos que satisfazem um predicado lógico.
- **Contribuição:** elimina tokens vazios gerados pela separação de pontuação/espaços e descarta as stopwords antes da contabilização.
- **Onde aparece:**
  - `src/statistics.rs` — função `calculate_statistics`:
    ```rust
    let words = text
        .split(|char: char| !char.is_alphanumeric())
        .filter(|str| !str.is_empty())
        .filter(|word| !stopwords.contains(*word))
        .collect::<Vec<_>>();
    ```
  - `src/stopwords.rs` — função `read_stopwords`:
    ```rust
    .filter(|stopword| !stopword.is_empty())
    ```

#### 3. Fold (Reduce)
Reduz uma coleção de elementos a um único valor acumulado, aplicando uma função acumuladora passo a passo.
- **Contribuição:** substitui laços imperativos explícitos na construção do mapa de frequências (`HashMap`), acumulando a contagem de cada palavra a partir da lista filtrada.
- **Onde aparece:**
  - `src/statistics.rs` — método `WordsCount::with_frequency`:
    ```rust
    let freq = words
        .into_iter()
        .fold(HashMap::<&'a str, usize>::new(), |mut acc, word| {
            let new_frequency = acc.get(word).cloned().unwrap_or(0) + 1;
            acc.insert(word, new_frequency);
            acc
        });
    ```

#### 4. Funções Anônimas (Closures / Lambdas) e Funções de Ordem Superior
Funções definidas inline sem nome explícito, passadas como argumento para funções de ordem superior (`split`, `filter`, `map`, `fold`, `sort_by`, `or_else`, `ok_or_else`).
- **Contribuição:** permitem parametrizar critérios de filtragem, transformação e ordenação (como desempate alfabético na ordenação por frequência) de maneira concisa e localizada.
- **Onde aparece:**
  - `src/statistics.rs` — método `WordsCountAndFrequency::with_ranking`:
    ```rust
    ranking.sort_by(|a, b| b.1.cmp(a.1).then_with(|| a.0.cmp(b.0)))
    ```
  - `src/main.rs` — função `get_content`:
    ```rust
    .or_else(|| {
        args.content_file.as_deref().map(|path| {
            read_to_string(path)
                .context("Não foi possível ler o conteúdo do arquivo fornecido.")
        })
    })
    ```

#### 5. Composição de Funções
Encadeamento de operações menores e especializadas em um fluxo contínuo de transformações, no qual a saída de uma etapa alimenta diretamente a entrada da próxima.
- **Contribuição:** torna o pipeline de análise de texto declarativo e fácil de manter, separando claramente contagem, cálculo de frequência e ordenação.
- **Onde aparece:**
  - `src/statistics.rs` — função `calculate_statistics`:
    ```rust
    WordsCount::new(words).with_frequency().with_ranking(order)
    ```
  - `src/main.rs` — funções `get_stopwords` e `get_content` (encadeamento monádico de `Option`/`Result` com `map`, `or_else`, `transpose`, `ok_or_else`).

#### 6. Imutabilidade e Funções Puras
Priorização de dados imutáveis e funções determinísticas sem efeitos colaterais (cujo retorno depende exclusivamente dos argumentos recebidos), isolando operações de entrada/saída (I/O) na borda da aplicação (`main.rs` e `stopwords.rs`).
- **Contribuição:** facilita testes, raciocínio sobre o código e evita bugs causados por estado global compartilhado.
- **Onde aparece:**
  - `src/statistics.rs` — `calculate_statistics` e `calculate_relative_frequency` são funções puras: não realizam I/O nem alteram estado externo, retornando sempre o mesmo resultado para as mesmas entradas.
  - As structs intermediárias (`WordsCount`, `WordsCountAndFrequency`) consomem o estado anterior por valor (`self`) para produzir o próximo estágio imutável (`TextStatistics`).

#### 7. Avaliação Preguiçosa (*Lazy Evaluation*)
Em Rust, os iteradores e seus adaptadores (`split`, `lines`, `chars`, `map`, `filter`, `take`) são **preguiçosos**: nenhuma operação é executada até que um consumidor (como `collect()` ou `fold()`) solicite os elementos.
- **Contribuição:** evita a alocação de coleções intermediárias a cada passo do pipeline e processa apenas o necessário — por exemplo, ao gerar o preview do texto com `.chars().take(15)` ou ao limitar a exibição do ranking com `.iter().take(count)`.
- **Onde aparece:**
  - `src/main.rs` — função `pretty_print_statistics` e `print_words_rows`:
    ```rust
    let preview = content
        .chars()
        .take(CHARS_TO_INCLUDE_IN_PREVIEW)
        .collect::<String>();
    ```
    ```rust
    for word in statistics.words_ranking.iter().take(count) { ... }
    ```
  - `src/statistics.rs` — encadeamento `split -> filter -> filter -> collect` em `calculate_statistics`.

---

### Exemplos de Execução

#### Exemplo 1 — Texto direto (exemplo do enunciado, sem stopwords)

**Comando:**
```bash
cargo run -- "Programação funcional utiliza funções. Funções podem ser combinadas e funções podem ser reutilizadas."
```

**Saída:**
```text
Apresentando as estatísticas para o texto "programação fun[...]", com 13 palavras.

============================================== Top 9 ==============================================
Palavra                                        | Frequência           | Proporção           
———————————————————————————————————————————————————————————————————————————————————————————————————
funções                                        | 3                    | 0.23076923          
podem                                          | 2                    | 0.15384616          
ser                                            | 2                    | 0.15384616          
combinadas                                     | 1                    | 0.07692308          
e                                              | 1                    | 0.07692308          
funcional                                      | 1                    | 0.07692308          
programação                                    | 1                    | 0.07692308          
reutilizadas                                   | 1                    | 0.07692308          
utiliza                                        | 1                    | 0.07692308          

======================================== Todas as palavras ========================================
Palavra                                        | Frequência           | Proporção           
———————————————————————————————————————————————————————————————————————————————————————————————————
funções                                        | 3                    | 0.23076923          
podem                                          | 2                    | 0.15384616          
ser                                            | 2                    | 0.15384616          
combinadas                                     | 1                    | 0.07692308          
e                                              | 1                    | 0.07692308          
funcional                                      | 1                    | 0.07692308          
programação                                    | 1                    | 0.07692308          
reutilizadas                                   | 1                    | 0.07692308          
utiliza                                        | 1                    | 0.07692308          
```

#### Exemplo 2 — Com limite de ranking (`-r 3`) e ordenação alfabética (`-o alphabetical-order`)

**Comando:**
```bash
cargo run -- "Programação funcional utiliza funções. Funções podem ser combinadas e funções podem ser reutilizadas." -r 3 -o alphabetical-order
```

**Saída:**
```text
Apresentando as estatísticas para o texto "programação fun[...]", com 13 palavras.

============================================== Top 3 ==============================================
Palavra                                        | Frequência           | Proporção           
———————————————————————————————————————————————————————————————————————————————————————————————————
combinadas                                     | 1                    | 0.07692308          
e                                              | 1                    | 0.07692308          
funcional                                      | 1                    | 0.07692308          
...
```

---

### Estrutura do Projeto (Parte 1)

```text
.
├── Cargo.toml
├── README.md
└── src/
    ├── args.rs        # Definição dos argumentos de CLI (clap)
    ├── main.rs        # Entrada da aplicação, leitura de entrada e formatação das tabelas
    ├── statistics.rs  # Lógica pura de tokenização, contagem, frequência e ordenação
    └── stopwords.rs   # Leitura e normalização do arquivo de stopwords
```

---

## Parte 2 - Jogo da Vida de Conway

### Linguagem e Ferramentas Utilizadas

- **Linguagem:** Haskell
- **Compilador:** [GHC](https://www.haskell.org/ghc/) 9.x
- **Gerenciador de pacotes:** [Cabal](https://www.haskell.org/cabal/) 3.x

#### Justificativa da escolha da linguagem

Haskell foi escolhido por ser uma linguagem funcional pura, com tipagem estática forte e avaliação preguiçosa por padrão. O estado do jogo é representado por estruturas imutáveis, e a evolução de uma geração é uma função pura que recebe a grade anterior e devolve uma grade nova. Isso torna as regras do Jogo da Vida especialmente diretas de expressar em Haskell, garantindo que todas as células sejam atualizadas simultaneamente sem efeitos colaterais.

---

### Funcionalidades Implementadas

1. **Configuração inicial (células vivas e mortas):** inicia com o padrão clássico *Blinker* 5×5, permite alternar o estado de qualquer célula (`Alive` ↔ `Dead`) digitando linha e coluna (`0` a `4`), limpar toda a grade (`x`) ou restaurar o *Blinker* (`r`).
2. **Evolução das gerações:** aplica as quatro regras clássicas de Conway (sobrevivência, morte por isolamento, morte por superpopulação e reprodução), calculando a próxima geração exclusivamente a partir da anterior.
3. **Visualização:** exibe a grade com índices de linha e coluna, usando `o` para células vivas e `.` para células mortas, além de cabeçalho com a geração atual, total de vivas e tempo de pausa configurado.
4. **Execução controlada:** a tecla `s` avança uma geração por vez.
5. **Execução contínua com pausa configurável:** a tecla `c` inicia a evolução automática contínua; a tecla `p` permite configurar o intervalo de pausa entre gerações (em milissegundos, padrão `500ms`). Pressionar qualquer tecla pausa a execução contínua na geração atual.
6. **Encerramento limpo:** a tecla `q` encerra a aplicação exibindo a geração final e a grade correspondente.

---

### Instalação e Execução

#### Pré-requisitos

- [GHC](https://www.haskell.org/ghc/) 9.x instalado.
- [Cabal](https://www.haskell.org/cabal/) 3.x instalado.

#### Compilação

Na pasta `game-of-life`:

```bash
cabal build
```

#### Execução

```bash
cabal run game-of-life
```

#### Comandos

| Tecla | Ação |
| --- | --- |
| `s` | Avança uma geração (execução controlada) |
| `c` | Inicia a execução contínua (qualquer tecla pausa) |
| `p` | Configura o tempo de pausa entre gerações (em ms) |
| `0` a `4` (dois dígitos) | Alterna o estado da célula na linha e coluna informadas (ex.: `23`) |
| `x` | Limpa a grade (todas as células mortas) |
| `r` | Reinicia com o padrão *Blinker* na geração 0 |
| `q` | Encerra o programa e exibe a geração final |

---

### Conceitos de Programação Funcional Aplicados

#### 1. Funções anônimas (lambda)
Funções definidas inline, sem nome, passadas como argumento para funções de ordem superior.
- **Contribuição:** permitem definir o acumulador da contagem de vizinhas vivas diretamente no ponto de uso, sem criar uma função auxiliar nomeada.
- **Onde aparece:**
  - `src/Life.hs` — `countWhere`:
    ```haskell
    countWhere :: (a -> Bool) -> [a] -> Int
    countWhere predicate =
      foldr (\value total -> if predicate value then total + 1 else total) 0
    ```

#### 2. Funções de ordem superior
Funções que recebem outras funções como parâmetro ou devolvem funções.
- **Contribuição:** `countWhere` recebe o predicado de contagem, permitindo reutilizar a mesma lógica para qualquer critério. As regras e a renderização usam `map`, `filter`, `foldr`, `zipWith` e `fmap` sem laços explícitos.
- **Onde aparece:**
  - `src/Life.hs` — `countWhere`, `liveNeighbors`, `render`.
  - `src/Main.hs` — `loop` (uso de `fmap` sobre `IO (Maybe Char)`).

#### 3. Map
Aplica uma função a todos os elementos de uma coleção, produzindo uma nova coleção sem alterar a original.
- **Contribuição:** converte índices em texto no cabeçalho, transforma cada célula em `o`/`.` na renderização e normaliza o comando digitado para minúsculas.
- **Onde aparece:**
  - `src/Life.hs` — `render`:
    ```haskell
    header = "    " ++ unwords (map show [0 .. gridCols grid - 1])
    renderRow row cells =
      show row ++ " | " ++ unwords (map ((: []) . cellChar) cells)
    ```
  - `src/Main.hs` — `loop`:
    ```haskell
    command <- fmap (fmap toLower) getKey
    ```

#### 4. Filter
Seleciona apenas os elementos de uma coleção que satisfazem um predicado.
- **Contribuição:** a contagem de células vivas é feita selecionando apenas as células `Alive`, sem percorrer a grade com um laço imperativo.
- **Onde aparece:**
  - `src/Life.hs` — `liveCount`:
    ```haskell
    liveCount :: Grid -> Int
    liveCount = length . filter (== Alive) . concat . gridCells
    ```

#### 5. Fold (`foldr`)
Reduz uma coleção a um único resultado por meio de uma função acumuladora.
- **Contribuição:** `countWhere` usa `foldr` para reduzir a lista de células vizinhas a um total inteiro de vizinhas vivas.
- **Onde aparece:**
  - `src/Life.hs` — `countWhere`, usado por `liveNeighbors`.

#### 6. Composição de funções
Combina funções menores para construir operações mais complexas usando o operador `.`.
- **Contribuição:** a contagem de vivas e a renderização são expressas como pipelines declarativos, nos quais a saída de uma etapa alimenta a próxima.
- **Onde aparece:**
  - `src/Life.hs` — `liveCount` (`length . filter (== Alive) . concat . gridCells`) e `render` (`(: []) . cellChar`).

#### 7. Recursão
Uso de chamadas recursivas para resolver problemas em vez de estruturas de repetição imperativas (`while`/`for`).
- **Contribuição:** tanto o loop interativo quanto o modo contínuo e a espera interrompível funcionam por recursão, passando explicitamente o estado (`delayMs`, `generation`, `grid`) a cada chamada.
- **Onde aparece:**
  - `src/Main.hs` — `loop`, `runContinuous` e `waitWithInterrupt`:
    ```haskell
    runContinuous :: Int -> Int -> Grid -> IO ()
    runContinuous delayMs generation grid = do
      draw delayMs generation grid True
      interrupted <- waitWithInterrupt delayMs
      if interrupted
        then do
          _ <- getKey
          putStrLn ("\nExecucao continua pausada na geracao " ++ show generation ++ ".")
          loop delayMs generation grid
        else runContinuous delayMs (generation + 1) (step grid)
    ```

#### 8. Imutabilidade e funções puras
Priorização de dados imutáveis e funções cujo resultado depende apenas dos argumentos, sem estado compartilhado mutável.
- **Contribuição:** todo o módulo `src/Life.hs` é puro. `step` constrói uma grade nova a partir da anterior, garantindo atualização simultânea de todas as células. `toggleCell` devolve uma grade nova sem modificar a recebida. O estado circula como parâmetro entre as chamadas recursivas em `Main.hs`, sem `IORef` ou variáveis globais.
- **Onde aparece:**
  - `src/Life.hs` — `step`, `nextCell`, `toggleCell`, `emptyGrid`.

#### 9. List comprehensions
Construção de listas a partir de expressões e condições.
- **Contribuição:** a grade inicial, os deslocamentos da vizinhança de Moore, a próxima geração e a alternância de uma célula são descritos declarativamente por compreensões de lista.
- **Onde aparece:**
  - `src/Life.hs` — `defaultGrid`, `neighborOffsets`, `liveNeighbors`, `step` e `toggleCell`:
    ```haskell
    step :: Grid -> Grid
    step grid =
      grid
        { gridCells =
            [ [ nextCell grid row col
              | col <- [0 .. gridCols grid - 1]
              ]
            | row <- [0 .. gridRows grid - 1]
            ]
        }
    ```

#### 10. Avaliação preguiçosa (*lazy evaluation*)
Valores só são calculados quando realmente necessários.
- **Contribuição:** `render` e `toggleCell` combinam listas infinitas de índices (`[0 :: Int ..]`) com as linhas/colunas da grade usando `zipWith` e `zip`. Como a grade é finita, apenas os índices necessários são avaliados.
- **Onde aparece:**
  - `src/Life.hs` — `render` e `toggleCell`:
    ```haskell
    render grid =
      unlines (header : zipWith renderRow [0 :: Int ..] (gridCells grid))
    ```

---

### Exemplos de Execução

#### Exemplo 1 — Estado inicial (*Blinker*) e avanço de uma geração (`s`)

**Comando:**
```bash
cabal run game-of-life
```

**Estado inicial:**
```text
============================================================
                  JOGO DA VIDA DE CONWAY
============================================================

Geracao: 0    Vivas: 3    Pausa: 500ms

    0 1 2 3 4
0 | . . . . .
1 | . . o . .
2 | . . o . .
3 | . . o . .
4 | . . . . .

[s] avancar 1 geracao   [c] modo continuo   [p] configurar pausa
[0-4][0-4] alternar celula   [x] limpar   [r] blinker   [q] sair
```

**Após digitar `s`:**
```text
Geracao: 1    Vivas: 3    Pausa: 500ms

    0 1 2 3 4
0 | . . . . .
1 | . . . . .
2 | . o o o .
3 | . . . . .
4 | . . . . .
```

#### Exemplo 2 — Alternar célula em uma coordenada (`23`)

**Entrada digitada:** `23`

**Saída (trecho):**
```text
Geracao: 0    Vivas: 4    Pausa: 500ms

    0 1 2 3 4
0 | . . . . .
1 | . . o . .
2 | . . o o .
3 | . . o . .
4 | . . . . .
```

Digitar `23` novamente desliga a célula `(2,3)`, retornando para 3 células vivas. Coordenadas fora de `0` a `4` (ex.: `29`) são ignoradas.

#### Exemplo 3 — Modo contínuo (`c`) e pausa configurável (`p`)

1. Digitar `p`, informar `300` e pressionar Enter altera a pausa entre gerações para `300ms`.
2. Digitar `c` inicia a evolução automática contínua exibindo `[Modo continuo] Pressione qualquer tecla para pausar...`.
3. Pressionar qualquer tecla interrompe a execução contínua e retorna ao menu na geração atual.

#### Exemplo 4 — Encerramento (`q`)

**Entrada digitada:** `q`

**Saída:**
```text
Encerrado na geracao 4 (vivas: 3).
    0 1 2 3 4
0 | . . . . .
1 | . . o . .
2 | . . o . .
3 | . . o . .
4 | . . . . .
```

---

### Estrutura do Projeto (Parte 2)

```text
game-of-life/
├── game-of-life.cabal  # Configuração do pacote e executável Cabal
├── dist-newstyle/      # Artefatos de compilação gerados pelo Cabal
└── src/
    ├── Life.hs         # Núcleo puro: grade, regras de Conway e renderização
    └── Main.hs         # Interface CLI, execução controlada, modo contínuo e pausa
```