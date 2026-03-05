{-# LANGUAGE CPP #-}
{-# LANGUAGE NoRebindableSyntax #-}
{-# OPTIONS_GHC -fno-warn-missing-import-lists #-}
{-# OPTIONS_GHC -Wno-missing-safe-haskell-mode #-}
module Paths_vector (
    version,
    getBinDir, getLibDir, getDynLibDir, getDataDir, getLibexecDir,
    getDataFileName, getSysconfDir
  ) where

import qualified Control.Exception as Exception
import Data.Version (Version(..))
import System.Environment (getEnv)
import Prelude

#if defined(VERSION_base)

#if MIN_VERSION_base(4,0,0)
catchIO :: IO a -> (Exception.IOException -> IO a) -> IO a
#else
catchIO :: IO a -> (Exception.Exception -> IO a) -> IO a
#endif

#else
catchIO :: IO a -> (Exception.IOException -> IO a) -> IO a
#endif
catchIO = Exception.catch

version :: Version
version = Version [0,13,2,0] []
bindir, libdir, dynlibdir, datadir, libexecdir, sysconfdir :: FilePath

bindir     = "/root/.cabal/store/ghc-9.0.2/vector-0.13.2.0-11e765a8152f5b2f3d0caf1bd82e90be1517781197e837194bf7ef3bce01ef7f/bin"
libdir     = "/root/.cabal/store/ghc-9.0.2/vector-0.13.2.0-11e765a8152f5b2f3d0caf1bd82e90be1517781197e837194bf7ef3bce01ef7f/lib"
dynlibdir  = "/root/.cabal/store/ghc-9.0.2/vector-0.13.2.0-11e765a8152f5b2f3d0caf1bd82e90be1517781197e837194bf7ef3bce01ef7f/lib"
datadir    = "/root/.cabal/store/ghc-9.0.2/vector-0.13.2.0-11e765a8152f5b2f3d0caf1bd82e90be1517781197e837194bf7ef3bce01ef7f/share"
libexecdir = "/root/.cabal/store/ghc-9.0.2/vector-0.13.2.0-11e765a8152f5b2f3d0caf1bd82e90be1517781197e837194bf7ef3bce01ef7f/libexec"
sysconfdir = "/root/.cabal/store/ghc-9.0.2/vector-0.13.2.0-11e765a8152f5b2f3d0caf1bd82e90be1517781197e837194bf7ef3bce01ef7f/etc"

getBinDir, getLibDir, getDynLibDir, getDataDir, getLibexecDir, getSysconfDir :: IO FilePath
getBinDir = catchIO (getEnv "vector_bindir") (\_ -> return bindir)
getLibDir = catchIO (getEnv "vector_libdir") (\_ -> return libdir)
getDynLibDir = catchIO (getEnv "vector_dynlibdir") (\_ -> return dynlibdir)
getDataDir = catchIO (getEnv "vector_datadir") (\_ -> return datadir)
getLibexecDir = catchIO (getEnv "vector_libexecdir") (\_ -> return libexecdir)
getSysconfDir = catchIO (getEnv "vector_sysconfdir") (\_ -> return sysconfdir)

getDataFileName :: FilePath -> IO FilePath
getDataFileName name = do
  dir <- getDataDir
  return (dir ++ "/" ++ name)
