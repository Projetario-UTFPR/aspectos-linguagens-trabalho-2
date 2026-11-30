# Analisador de Textos e Frequência de Palavras (Parte 1)

Aplicação desenvolvida para a disciplina de **Aspectos de Linguagens de Programação (BCC6002)** da Universidade Tecnológica Federal do Paraná (UTFPR — Campus Campo Mourão), semestre 2026/2, sob orientação do Prof. Dr. Rodrigo Hübner.

---

## Integrantes

- [Kaio Felipe C. Amorim] — RA: [2650436]
- [João Gabriel Wolf] — RA: [2650428]

---

## Linguagem e Ferramentas Utilizadas

- **Linguagem:** Rust
- **Bibliotecas:**
  - [`clap`](https://crates.io/crates/clap): interpretação de argumentos de linha de comando (CLI).
  - [`anyhow`](https://crates.io/crates/anyhow): tratamento de erros.

### Justificativa da escolha da linguagem

Rust foi escolhido por unir forte segurança de memória e tipagem estática com suporte nativo de primeira classe a conceitos de programação funcional. Por padrão, todas as variáveis em Rust são **imutáveis**, o que incentiva a escrita de funções puras e evita efeitos colaterais indesejados. Além disso, a biblioteca padrão oferece iteradores com **avaliação preguiçosa (*lazy evaluation*)** e combinadores funcionais (`map`, `filter`, `fold`, `take`, etc.) com abstração de custo zero (*zero-cost abstractions*), permitindo construir pipelines de transformação de dados legíveis, expressivos e eficientes.

---

## Funcionalidades Implementadas

1. **Leitura de texto:** aceita texto diretamente pela linha de comando (entre aspas) ou a partir de um arquivo de texto (`-c` / `--content-file`).
2. **Normalização e limpeza:** converte todo o texto para minúsculas e remove pontuação e espaços em branco usando o método `is_alphanumeric()`.
3. **Remoção de stopwords:** permite fornecer um arquivo contendo palavras irrelevantes (uma por linha) via `-s` / `--stopwords-file`, que são desconsideradas na análise.
4. **Contagem total de palavras:** calcula e exibe o total de palavras consideradas no texto.
5. **Frequência absoluta de palavras:** contabiliza quantas vezes cada palavra ocorre.
6. **Ranking das palavras mais frequentes (Top N):** exibe as `N` palavras mais relevantes, configurável pelo usuário via `-r` / `--ranking` (padrão: `10`).
7. **Ordenação configurável:** permite ordenar os resultados por frequência decrescente (com desempate alfabético) ou em ordem alfabética via `-o` / `--order-by` (`frequency` ou `alphabetical-order`).
8. **Frequência relativa:** calcula a proporção de ocorrência de cada palavra em relação ao total de palavras consideradas.

---

## Instalação e Execução

### Pré-requisitos

- [Rust e Cargo](https://www.rust-lang.org/tools/install) instalados na máquina.

### Compilação

```bash
cargo build --release
```

### Execução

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

## Conceitos de Programação Funcional Aplicados

Abaixo estão os conceitos de programação funcional utilizados na implementação, sua contribuição para a solução e os respectivos trechos de código.

### 1. Map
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

### 2. Filter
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

### 3. Fold (Reduce)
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

### 4. Funções Anônimas (Closures / Lambdas) e Funções de Ordem Superior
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

### 5. Composição de Funções
Encadeamento de operações menores e especializadas em um fluxo contínuo de transformações, no qual a saída de uma etapa alimenta diretamente a entrada da próxima.
- **Contribuição:** torna o pipeline de análise de texto declarativo e fácil de manter, separando claramente contagem, cálculo de frequência e ordenação.
- **Onde aparece:**
  - `src/statistics.rs` — função `calculate_statistics`:
    ```rust
    WordsCount::new(words).with_frequency().with_ranking(order)
    ```
  - `src/main.rs` — funções `get_stopwords` e `get_content` (encadeamento monádico de `Option`/`Result` com `map`, `or_else`, `transpose`, `ok_or_else`).

### 6. Imutabilidade e Funções Puras
Priorização de dados imutáveis e funções determinísticas sem efeitos colaterais (cujo retorno depende exclusivamente dos argumentos recebidos), isolando operações de entrada/saída (I/O) na borda da aplicação (`main.rs` e `stopwords.rs`).
- **Contribuição:** facilita testes, raciocínio sobre o código e evita bugs causados por estado global compartilhado.
- **Onde aparece:**
  - `src/statistics.rs` — `calculate_statistics` e `calculate_relative_frequency` são funções puras: não realizam I/O nem alteram estado externo, retornando sempre o mesmo resultado para as mesmas entradas.
  - As structs intermediárias (`WordsCount`, `WordsCountAndFrequency`) consomem o estado anterior por valor (`self`) para produzir o próximo estágio imutável (`TextStatistics`).

### 7. Avaliação Preguiçosa (*Lazy Evaluation*)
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

## Exemplos de Execução

### Exemplo 1 — Texto direto (exemplo do enunciado, sem stopwords)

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

### Exemplo 2 — Com limite de ranking (`-r 3`) e ordenação alfabética (`-o alphabetical-order`)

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

## Estrutura do Projeto

```text
.
├── Cargo.toml
├── README.md
└── src
    ├── args.rs        # Definição dos argumentos de CLI (clap)
    ├── main.rs        # Entrada da aplicação, leitura de entrada e formatação das tabelas
    ├── statistics.rs  # Lógica pura de tokenização, contagem, frequência e ordenação
    └── stopwords.rs   # Leitura e normalização do arquivo de stopwords
```