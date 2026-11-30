use std::collections::{HashMap, HashSet};

use anyhow::anyhow;

use crate::args::StatisticsOrdering;

pub struct TextStatistics<'a> {
    pub words_frequency: HashMap<&'a str, usize>,
    pub words_ranking: Vec<&'a str>,
    pub words_count: usize,
}

/// Analyses the `text` input to calculate the [`TextStatistics'].
///
/// It expects text to be entirely in lowercase.
pub fn calculate_statistics<'a>(
    text: &'a str,
    stopwords: HashSet<String>,
    order: StatisticsOrdering,
) -> TextStatistics<'a> {
    let words = text
        .split(|char: char| !char.is_alphanumeric())
        .filter(|str| !str.is_empty())
        .filter(|word| !stopwords.contains(*word))
        .collect::<Vec<_>>();

    WordsCount::new(words).with_frequency().with_ranking(order)
}

/// Calculates the relative frequency (or proportion) of `word` within
/// every word from the text input.
pub fn calculate_relative_frequency(
    word: &str,
    statistics: &TextStatistics,
) -> anyhow::Result<f32> {
    let freq = *statistics.words_frequency.get(word).ok_or_else(|| {
        anyhow!(
            "Falha ao calcular frequência relativa de uma palavra \
            que não pertence ao conjunto de palavras do texto."
        )
    })?;

    Ok(freq as f32 / statistics.words_count as f32)
}

struct WordsCount<'a>(Vec<&'a str>, usize);

impl<'a> WordsCount<'a> {
    fn new(words: Vec<&'a str>) -> Self {
        let count = words.len();
        Self(words, count)
    }

    fn with_frequency(self) -> WordsCountAndFrequency<'a> {
        let (words, count) = (self.0, self.1);
        let freq = words
            .into_iter()
            .fold(HashMap::<&'a str, usize>::new(), |mut acc, word| {
                let new_frequency = acc.get(word).cloned().unwrap_or(0) + 1;
                acc.insert(word, new_frequency);
                acc
            });

        WordsCountAndFrequency(count, freq)
    }
}

struct WordsCountAndFrequency<'a>(usize, HashMap<&'a str, usize>);

impl<'a> WordsCountAndFrequency<'a> {
    pub fn with_ranking(self, order: StatisticsOrdering) -> TextStatistics<'a> {
        let mut ranking = self
            .1
            .iter()
            .map(|(key, value)| (*key, value))
            .collect::<Vec<_>>();

        match order {
            StatisticsOrdering::AlphabeticalOrder => ranking.sort_by(|a, b| a.0.cmp(b.0)),
            StatisticsOrdering::Frequency => {
                // order by frequency descending, but resolve conflicts using alphabetical order
                ranking.sort_by(|a, b| b.1.cmp(a.1).then_with(|| a.0.cmp(b.0)))
            }
        };

        let ranking = ranking.into_iter().map(|(word, _)| word).collect();

        TextStatistics {
            words_frequency: self.1,
            words_ranking: ranking,
            words_count: self.0,
        }
    }
}
