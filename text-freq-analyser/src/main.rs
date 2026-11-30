//! Esse programa adota os seguintes (cinco) recursos:
//! - map
//! - filter
//! - fold
//! - closures/lambdas/funções anônimas
//! - composição de funções
//! - imutabilidade e funções puras
//! - avaliação preguiçosa

use std::{collections::HashSet, fs::read_to_string};

use anyhow::{Context, anyhow};
use clap::Parser;

use crate::{
    args::Args,
    statistics::{TextStatistics, calculate_relative_frequency, calculate_statistics},
    stopwords::read_stopwords,
};

mod args;
mod statistics;
mod stopwords;

fn main() -> anyhow::Result<()> {
    let args = Args::parse();
    let content = get_content(&args)?;
    let stopwords = get_stopwords(&args)?;
    let statistics = calculate_statistics(&content, stopwords, args.order_by);

    pretty_print_statistics(&content, args.ranking, &statistics)?;

    Ok(())
}

/// Gets a vector of stopwords even if empty
fn get_stopwords(args: &Args) -> anyhow::Result<HashSet<String>> {
    let stopwords = args
        .stopwords_file
        .as_deref()
        .map(read_stopwords)
        .transpose()?
        .unwrap_or_default();

    Ok(stopwords)
}

/// Reads the content from `file_path`
fn get_content(args: &Args) -> anyhow::Result<String> {
    let content = args
        .content
        .clone()
        .map(Ok)
        .or_else(|| {
            args.content_file.as_deref().map(|path| {
                read_to_string(path)
                    .context("Não foi possível ler o conteúdo do arquivo fornecido.")
            })
        })
        .transpose()?
        .ok_or_else(|| {
            anyhow!(
                "Você precisa passar um conteúdo textual (contido em aspas) ou o caminho \
                de um arquivo contendo um texto para que seja analisado."
            )
        })?
        .to_lowercase();

    Ok(content)
}

/// Prints the statistics in a table format
fn pretty_print_statistics(
    content: &str,
    ranking: usize,
    statistics: &TextStatistics,
) -> anyhow::Result<()> {
    const CHARS_TO_INCLUDE_IN_PREVIEW: usize = 15;
    let should_include_elipsis = content.chars().count() > CHARS_TO_INCLUDE_IN_PREVIEW;
    let preview = content
        .chars()
        .take(CHARS_TO_INCLUDE_IN_PREVIEW)
        .collect::<String>();

    println!(
        "Apresentando as estatísticas para o texto \"{}{}\", com {} palavras.",
        preview,
        if should_include_elipsis { "[...]" } else { "" },
        statistics.words_count
    );
    println!(
        "\n{} Top {} {}",
        "=".repeat(46),
        statistics.words_ranking.len(),
        "=".repeat(46)
    );

    print_table_header();
    print_words_rows(ranking, statistics)?;

    println!("\n{} Todas as palavras {}", "=".repeat(40), "=".repeat(40));
    print_table_header();
    print_words_rows(statistics.words_ranking.len(), statistics)?;

    Ok(())
}

fn print_words_rows(count: usize, statistics: &TextStatistics) -> anyhow::Result<()> {
    for word in statistics.words_ranking.iter().take(count) {
        let abs_freq = statistics.words_frequency.get(word).cloned().unwrap_or(1);
        let proportion = calculate_relative_frequency(word, statistics)?;
        print_word_row(word, abs_freq, proportion);
    }

    Ok(())
}

fn print_table_header() {
    println!(
        "{:<46} | {:<20} | {:<20}\n{}",
        "Palavra",
        "Frequência",
        "Proporção",
        "—".repeat(99)
    );
}

fn print_word_row(word: &str, absolute_freq: usize, proportion: f32) {
    println!("{word:<46} | {absolute_freq:<20} | {proportion:<20}",);
}
