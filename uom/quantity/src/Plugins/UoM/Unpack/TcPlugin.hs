{-# LANGUAGE NamedFieldPuns #-}

module Plugins.UoM.Unpack.TcPlugin (uomUnpackPlugin, unitsUnpack) where

import GHC.Corroborate hiding (tracePlugin)
import Plugins.Print (DebugCts(..), Indent(..), tracePlugin, pprSolverCallCount)

import Data.UnitsOfMeasure.Unsafe.Find (lookupUnitDefs, lookForUnpacks)
import Plugins.UoM.State (UomState(..), mkUoMInit)

uomUnpackPlugin :: DebugCts -> ModuleName -> ModuleName -> FastString -> TcPlugin
uomUnpackPlugin dbg theory syntax pkg =
    mkTcPlugin
        (mkUoMInit =<< lookupUnitDefs theory syntax pkg)
        (\s evBinds gs ds ws -> do
            unpacks <- unitsUnpack dbg s evBinds gs ds ws
            return $ TcPluginOk [] unpacks)
        (const $ return ())

unitsUnpack
    :: DebugCts
    -> UomState
    -> EvBindsVar -- ^ Evidence bindings for new givens
    -> [Ct] -- ^ Given constraints
    -> [Ct] -- ^ Derived constraints
    -> [Ct] -- ^ Wanted constraints
    -> TcPluginM [Ct]
unitsUnpack
    dbgPlugin@DebugCts{traceCallCount}
    UomState{unitDefs, callsRef}
    evBinds givens _deriveds wanteds

    | null wanteds = do logCalls; return []
    | otherwise = do logCalls; lookForUnpacks evBinds unitDefs givens wanteds
    where
        logCalls = do
            calls <- unsafeTcPluginTcM $ readMutVar callsRef
            unsafeTcPluginTcM $ writeMutVar callsRef (calls + 1)
            tracePlugin
                dbgPlugin
                (pprSolverCallCount traceCallCount "ghc-tcplugin-uom-unpack" (Indent 1) calls)
