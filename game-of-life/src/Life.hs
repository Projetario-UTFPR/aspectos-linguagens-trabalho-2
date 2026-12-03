module Life
  ( Cell (..),
    Grid,
    defaultGrid,
    emptyGrid,
    toggleCell,
    step,
    liveCount,
    render,
  )
where

-- | Estado de uma celula.
data Cell = Dead | Alive
  deriving (Eq, Show)

-- | Grade retangular imutavel.
data Grid = Grid
  { gridRows :: Int,
    gridCols :: Int,
    gridCells :: [[Cell]]
  }

-- | Blinker 5x5: tres celulas vivas na coluna central.
defaultGrid :: Grid
defaultGrid =
  Grid
    5
    5
    [ [ if col == 2 && row >= 1 && row <= 3 then Alive else Dead
      | col <- [0 :: Int .. 4]
      ]
    | row <- [0 :: Int .. 4]
    ]

-- | Le uma celula; posicoes fora da grade sao consideradas mortas.
cellAt :: Grid -> Int -> Int -> Cell
cellAt grid row col
  | row >= 0 && row < gridRows grid && col >= 0 && col < gridCols grid =
      gridCells grid !! row !! col
  | otherwise = Dead

-- | Conta elementos que satisfazem um predicado usando 'foldr'.
countWhere :: (a -> Bool) -> [a] -> Int
countWhere predicate =
  foldr (\value total -> if predicate value then total + 1 else total) 0

-- | Deslocamentos das oito posicoes vizinhas (vizinhanca de Moore).
neighborOffsets :: [(Int, Int)]
neighborOffsets =
  [ (rowOffset, colOffset)
  | rowOffset <- [-1, 0, 1],
    colOffset <- [-1, 0, 1],
    (rowOffset, colOffset) /= (0, 0)
  ]

-- | Quantidade de vizinhas vivas (fronteira fechada).
liveNeighbors :: Grid -> Int -> Int -> Int
liveNeighbors grid row col =
  countWhere
    (== Alive)
    [ cellAt grid (row + rowOffset) (col + colOffset)
    | (rowOffset, colOffset) <- neighborOffsets
    ]

-- | Aplica as quatro regras do jogo a uma posicao.
nextCell :: Grid -> Int -> Int -> Cell
nextCell grid row col =
  case (cellAt grid row col, liveNeighbors grid row col) of
    (Alive, 2) -> Alive
    (Alive, 3) -> Alive
    (Dead, 3) -> Alive
    _ -> Dead

-- | Calcula a proxima geracao usando exclusivamente a grade anterior.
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

-- | Total de celulas vivas.
liveCount :: Grid -> Int
liveCount = length . filter (== Alive) . concat . gridCells

-- | Grade 5x5 totalmente morta.
emptyGrid :: Grid
emptyGrid =
  Grid 5 5 (replicate 5 (replicate 5 Dead))

-- | Alterna o estado de uma celula (Alive <-> Dead) sem alterar as demais.
-- Coordenadas fora da grade sao ignoradas.
toggleCell :: Int -> Int -> Grid -> Grid
toggleCell row col grid
  | row < 0 || row >= gridRows grid || col < 0 || col >= gridCols grid = grid
  | otherwise =
      grid
        { gridCells =
            [ [ if r == row && c == col then flipCell cell else cell
              | (c, cell) <- zip [0 ..] cells
              ]
            | (r, cells) <- zip [0 ..] (gridCells grid)
            ]
        }
  where
    flipCell Alive = Dead
    flipCell Dead = Alive

-- | Renderiza a grade com indices de linha e coluna.
render :: Grid -> String
render grid =
  unlines (header : zipWith renderRow [0 :: Int ..] (gridCells grid))
  where
    header = "    " ++ unwords (map show [0 .. gridCols grid - 1])
    renderRow row cells = show row ++ " | " ++ unwords (map ((: []) . cellChar) cells)
    cellChar Alive = 'o'
    cellChar Dead = '.'
