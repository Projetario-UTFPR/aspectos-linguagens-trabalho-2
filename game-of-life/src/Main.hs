module Main (main) where

import Control.Exception (IOException, try)
import Data.Char (toLower)
import System.IO
  ( BufferMode (LineBuffering, NoBuffering)
  , hFlush
  , hGetChar
  , hSetBuffering
  , stdin
  , stdout
  )

import Life

main :: IO ()
main = do
  hSetBuffering stdout LineBuffering
  hSetBuffering stdin NoBuffering
  loop 0 defaultGrid

-- | Loop principal. Le um comando por vez da entrada padrao.
loop :: Int -> Grid -> IO ()
loop generation grid = do
  draw generation grid
  command <- fmap (fmap toLower) getKey
  case command of
    Nothing -> return ()
    Just '\ETX' -> return ()
    Just 's' -> loop (generation + 1) (step grid)
    Just row
      | isCoord row -> do
          col <- getKey
          case col of
            Just c
              | isCoord c ->
                  loop generation (setAlive (coordValue row) (coordValue c) grid)
            _ -> loop generation grid
    Just 'r' -> loop 0 defaultGrid
    _ -> loop generation grid

-- | Mostra a geracao atual.
draw :: Int -> Grid -> IO ()
draw generation grid = do
  putStrLn ""
  putStrLn "============================================================"
  putStrLn "                  JOGO DA VIDA DE CONWAY"
  putStrLn "============================================================"
  putStrLn ""
  putStrLn ("Geracao: " ++ show generation ++ "    Vivas: " ++ show (liveCount grid))
  putStrLn ""
  putStr (render grid)
  putStrLn ""
  putStrLn "[s] avancar  [0-4][0-4] adicionar vida  [r] reiniciar  [Ctrl+C] sair"

-- | Le um caractere. O fim da entrada encerra o programa.
getKey :: IO (Maybe Char)
getKey = do
  hFlush stdout
  result <- try (hGetChar stdin) :: IO (Either IOException Char)
  return (either (const Nothing) Just result)

-- | True para digitos de coordenada (0 a 4).
isCoord :: Char -> Bool
isCoord c = c >= '0' && c <= '4'

-- | Converte um digito de coordenada em Int.
coordValue :: Char -> Int
coordValue c = fromEnum c - fromEnum '0'
