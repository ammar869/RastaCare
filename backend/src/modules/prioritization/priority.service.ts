import type { PriorityBreakdown, PriorityLevel, Severity } from '../../types/domain.js';

/**
 * Documented Risk-Based Repair Prioritization Weights:
 * Priority Score = (0.45 * S) + (0.30 * T) + (0.25 * R)
 */
export const PRIORITY_WEIGHTS = {
  severity: 0.45,
  traffic: 0.30,
  safety: 0.25,
} as const;

const SEVERITY_SCORE_MAP: Record<Severity, number> = {
  low: 25,
  medium: 50,
  high: 75,
  critical: 100,
};

export interface PriorityInput {
  severity: Severity;
  trafficImportance: number; // 1..5
  safetyRiskLevel: number;   // 1..5
}

/**
 * Normalizes a 1–5 tier into a 20–100 scale (20, 40, 60, 80, 100).
 */
export function normalizeTierTo100(tier: number): number {
  const clamped = Math.max(1, Math.min(5, Math.round(tier)));
  return clamped * 20;
}

/**
 * Maps a 0–100 priority score to a PriorityLevel category:
 * - 80–100 -> critical
 * - 60–79  -> high
 * - 35–59  -> medium
 * - 0–34   -> low
 */
export function mapScoreToPriorityLevel(score: number): PriorityLevel {
  if (score >= 80) return 'critical';
  if (score >= 60) return 'high';
  if (score >= 35) return 'medium';
  return 'low';
}

/**
 * Computes the transparent 0–100 priority score and full factor breakdown.
 */
export function calculatePriority(input: PriorityInput): PriorityBreakdown {
  const severityScore = SEVERITY_SCORE_MAP[input.severity];
  const trafficScore = normalizeTierTo100(input.trafficImportance);
  const safetyScore = normalizeTierTo100(input.safetyRiskLevel);

  const rawScore =
    PRIORITY_WEIGHTS.severity * severityScore +
    PRIORITY_WEIGHTS.traffic * trafficScore +
    PRIORITY_WEIGHTS.safety * safetyScore;

  const totalScore = Math.round(rawScore * 100) / 100;
  const priorityLevel = mapScoreToPriorityLevel(totalScore);

  return {
    severity_score: severityScore,
    traffic_score: trafficScore,
    safety_score: safetyScore,
    weights: { ...PRIORITY_WEIGHTS },
    total_score: totalScore,
    priority_level: priorityLevel,
  };
}
