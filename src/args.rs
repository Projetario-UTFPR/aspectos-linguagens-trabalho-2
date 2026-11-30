use std::fmt::Display;

use clap::{Parser, ValueEnum};

#[derive(Debug, Clone, ValueEnum)]
pub enum StatisticsOrdering {
    Frequency,
    AlphabeticalOrder,
}

#[derive(Debug, Parser)]
pub struct Args {
    /// O conteúdo textual a ser analisado.
    pub content: Option<String>,

    /// O caminho para o arquivo contendo o texto a ser analisado.
    #[arg(short, long)]
    pub content_file: Option<String>,

    /// O caminho para o arquivo contendo as stopwords (uma por linha).
    #[arg(short, long)]
    pub stopwords_file: Option<String>,

    /// The top n positions that must be displayed. E.g., the top 10.
    ///
    /// Default: 10
    #[arg(short, long, default_value_t = 10)]
    pub ranking: usize,

    /// Choose how to order the results when presenting them.
    ///
    /// Default: `frequency`
    #[arg(short, long, default_value_t = StatisticsOrdering::Frequency)]
    pub order_by: StatisticsOrdering,
}

impl Display for StatisticsOrdering {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(
            f,
            "{}",
            match self {
                Self::AlphabeticalOrder => "alphabet",
                Self::Frequency => "frequency",
            }
        )
    }
}
