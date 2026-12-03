module Main (main) where

import Control.Concurrent (threadDelay)
import Control.Exception (IOException, try)
import Data.Char (toLower)
import Life
import System.IO
  ( BufferMode (LineBuffering, NoBuffering),
    hFlush,
    hGetChar,
    hReady,
    hSetBuffering,
    stdin,
    stdout,
  )
import Text.Read (readMaybe)

defaultDelayMs :: Int
defaultDelayMs = 500

main :: IO ()
main = do
  hSetBuffering stdout LineBuffering
  hSetBuffering stdin NoBuffering
  loop defaultDelayMs 0 defaultGrid

-- | Loop principal (execucao controlada).
loop :: Int -> Int -> Grid -> IO ()
loop delayMs generation grid = do
  draw delayMs generation grid False
  command <- fmap (fmap toLower) getKey
  case command of
    Nothing -> finish generation grid
    Just '\ETX' -> finish generation grid
    Just 'q' -> finish generation grid
    Just 's' -> loop delayMs (generation + 1) (step grid)
    Just 'c' -> runContinuous delayMs generation grid
    Just 'p' -> do
      newDelay <- askDelay delayMs
      loop newDelay generation grid
    Just 'x' -> loop delayMs 0 emptyGrid
    Just 'r' -> loop delayMs 0 defaultGrid
    Just row
      | isCoord row -> do
          col <- getKey
          case col of
            Just c
              | isCoord c ->
                  loop delayMs generation (toggleCell (coordValue row) (coordValue c) grid)
            _ -> loop delayMs generation grid
    _ -> loop delayMs generation grid

-- | Execucao continua com pausa configuravel e interrupcao por qualquer tecla.
runContinuous :: Int -> Int -> Grid -> IO ()
runContinuous delayMs generation grid = do
  draw delayMs generation grid True
  interrupted <- waitWithInterrupt delayMs
  if interrupted
    then do
      _ <- getKey -- consome a tecla pressionada para interromper
      putStrLn ("\nExecucao continua pausada na geracao " ++ show generation ++ ".")
      loop delayMs generation grid
    else runContinuous delayMs (generation + 1) (step grid)

-- | Aguarda em fatias de 50ms para responder rapidamente a interrupcoes.
waitWithInterrupt :: Int -> IO Bool
waitWithInterrupt remainingMs
  | remainingMs <= 0 = return False
  | otherwise = do
      ready <- hReady stdin
      if ready
        then return True
        else do
          let slice = min 50 remainingMs
          threadDelay (slice * 1000)
          waitWithInterrupt (remainingMs - slice)

-- | Solicita ao usuario um novo intervalo de pausa em milissegundos.
askDelay :: Int -> IO Int
askDelay currentDelay = do
  hSetBuffering stdin LineBuffering
  putStr ("\nNova pausa em ms (atual " ++ show currentDelay ++ "): ")
  hFlush stdout
  input <- getLine
  hSetBuffering stdin NoBuffering
  case readMaybe input of
    Just ms | ms >= 50 -> return ms
    _ -> do
      putStrLn "Valor invalido (use um inteiro >= 50). Mantendo pausa atual."
      return currentDelay

-- | Exibe a geracao final ao encerrar o programa.
finish :: Int -> Grid -> IO ()
finish generation grid = do
  putStrLn ""
  putStrLn ("Encerrado na geracao " ++ show generation ++ " (vivas: " ++ show (liveCount grid) ++ ").")
  putStr (render grid)

-- | Mostra a geracao atual e os controles disponiveis.
draw :: Int -> Int -> Grid -> Bool -> IO ()
draw delayMs generation grid isRunning = do
  putStrLn ""
  putStrLn "============================================================"
  putStrLn "                  JOGO DA VIDA DE CONWAY"
  putStrLn "============================================================"
  putStrLn ""
  putStrLn
    ( "Geracao: "
        ++ show generation
        ++ "    Vivas: "
        ++ show (liveCount grid)
        ++ "    Pausa: "
        ++ show delayMs
        ++ "ms"
    )
  putStrLn ""
  putStr (render grid)
  putStrLn ""
  if isRunning
    then putStrLn "[Modo continuo] Pressione qualquer tecla para pausar..."
    else do
      putStrLn "[s] avancar 1 geracao   [c] modo continuo   [p] configurar pausa"
      putStrLn "[0-4][0-4] alternar celula   [x] limpar   [r] reiniciar   [q] sair"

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