use std::{collections::HashSet, fs::read_to_string};

use anyhow::Context;

pub fn read_stopwords(file_path: &str) -> anyhow::Result<HashSet<String>> {
    let stopwords_content = read_to_string(file_path)
        .context("Não foi possível abrir o arquivo de stopwords fornecido.")?;

    let stopwords = stopwords_content
        .lines()
        .map(|stopword| stopword.trim().to_lowercase())
        .filter(|stopword| !stopword.is_empty())
        .collect::<HashSet<_>>();

    Ok(stopwords)
}
