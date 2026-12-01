import {
  arch,
  availableParallelism,
  cpus,
  platform,
  totalmem,
} from "node:os"

export type HardwareTier = "low" | "medium" | "high" | "unknown"

export interface ContextManagerOptions {
  hardCeilingTokens: number
  compactThresholdTokens: number
  keepTokens: number
  bufferPercent: number
}

export interface HardwareProfile {
  tier: HardwareTier
  memoryGiB: number
  logicalCores: number
  platform: string
  arch: string
}

export interface DerivedPolicy extends ContextManagerOptions {
  suggestedKeepTokens: number
  suggestedBufferPercent: number
}

export { formatCompactNumber } from "./status"

const DEFAULT_OPTIONS: ContextManagerOptions = {
  hardCeilingTokens: 160000,
  compactThresholdTokens: 140000,
  keepTokens: 24000,
  bufferPercent: 30,
}

function clamp(value: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, value))
}

function readPositiveNumber(value: unknown, fallback: number): number {
  return typeof value === "number" && Number.isFinite(value) && value > 0
    ? value
    : fallback
}

export function normalizeOptions(options: unknown): ContextManagerOptions {
  const source =
    options && typeof options === "object"
      ? (options as Record<string, unknown>)
      : {}

  const hardCeilingTokens = readPositiveNumber(
    source.hardCeilingTokens,
    DEFAULT_OPTIONS.hardCeilingTokens,
  )
  const compactThresholdTokens = clamp(
    readPositiveNumber(
      source.compactThresholdTokens,
      DEFAULT_OPTIONS.compactThresholdTokens,
    ),
    1,
    hardCeilingTokens,
  )

  return {
    hardCeilingTokens,
    compactThresholdTokens,
    keepTokens: readPositiveNumber(
      source.keepTokens,
      DEFAULT_OPTIONS.keepTokens,
    ),
    bufferPercent: clamp(
      readPositiveNumber(source.bufferPercent, DEFAULT_OPTIONS.bufferPercent),
      1,
      95,
    ),
  }
}

export function getHardwareProfile(): HardwareProfile {
  let memoryGiB = 0
  let logicalCores = 0

  try {
    memoryGiB = totalmem() / 1024 ** 3
  } catch {
    memoryGiB = 0
  }
  try {
    logicalCores =
      typeof availableParallelism === "function"
        ? availableParallelism()
        : cpus().length
  } catch {
    try {
      logicalCores = cpus().length
    } catch {
      logicalCores = 0
    }
  }

  let tier: HardwareTier = "unknown"
  if (memoryGiB > 0 && logicalCores > 0) {
    if (memoryGiB < 8 || logicalCores < 4) tier = "low"
    else if (memoryGiB >= 32 && logicalCores >= 8) tier = "high"
    else tier = "medium"
  }

  return {
    tier,
    memoryGiB: Math.round(memoryGiB * 10) / 10,
    logicalCores,
    platform: platform(),
    arch: arch(),
  }
}

export function derivePolicy(
  options: unknown,
  profile: HardwareProfile,
): DerivedPolicy {
  const configured = normalizeOptions(options)
  const adjustment =
    profile.tier === "low"
      ? { keep: -4000, buffer: 5 }
      : profile.tier === "high"
        ? { keep: 4000, buffer: -5 }
        : { keep: 0, buffer: 0 }

  return {
    ...configured,
    suggestedKeepTokens: clamp(
      configured.keepTokens + adjustment.keep,
      1000,
      configured.compactThresholdTokens,
    ),
    suggestedBufferPercent: clamp(
      configured.bufferPercent + adjustment.buffer,
      1,
      95,
    ),
  }
}
