import { describe, expect, it } from 'vitest';
import {
  calculatePriority,
  mapScoreToPriorityLevel,
  normalizeTierTo100,
} from '../src/modules/prioritization/priority.service.js';

describe('Risk-Based Priority Scoring Engine', () => {
  it('normalizes 1–5 tiers to 20–100', () => {
    expect(normalizeTierTo100(1)).toBe(20);
    expect(normalizeTierTo100(2)).toBe(40);
    expect(normalizeTierTo100(3)).toBe(60);
    expect(normalizeTierTo100(4)).toBe(80);
    expect(normalizeTierTo100(5)).toBe(100);
  });

  it('maps scores to the documented priority levels', () => {
    expect(mapScoreToPriorityLevel(0)).toBe('low');
    expect(mapScoreToPriorityLevel(34.99)).toBe('low');
    expect(mapScoreToPriorityLevel(35)).toBe('medium');
    expect(mapScoreToPriorityLevel(59.99)).toBe('medium');
    expect(mapScoreToPriorityLevel(60)).toBe('high');
    expect(mapScoreToPriorityLevel(79.99)).toBe('high');
    expect(mapScoreToPriorityLevel(80)).toBe('critical');
    expect(mapScoreToPriorityLevel(100)).toBe('critical');
  });

  it('computes exact score for critical severity + max traffic + max safety', () => {
    const result = calculatePriority({
      severity: 'critical',
      trafficImportance: 5,
      safetyRiskLevel: 5,
    });

    expect(result.severity_score).toBe(100);
    expect(result.traffic_score).toBe(100);
    expect(result.safety_score).toBe(100);
    expect(result.total_score).toBe(100);
    expect(result.priority_level).toBe('critical');
  });

  it('computes weighted score (0.45*S + 0.30*T + 0.25*R) accurately', () => {
    // S = high (75), T = tier 4 (80), R = tier 3 (60)
    // 0.45*75 + 0.30*80 + 0.25*60 = 33.75 + 24 + 15 = 72.75 (high)
    const result = calculatePriority({
      severity: 'high',
      trafficImportance: 4,
      safetyRiskLevel: 3,
    });

    expect(result.severity_score).toBe(75);
    expect(result.traffic_score).toBe(80);
    expect(result.safety_score).toBe(60);
    expect(result.total_score).toBe(72.75);
    expect(result.priority_level).toBe('high');
  });

  it('computes low priority for minor local defect', () => {
    // S = low (25), T = tier 1 (20), R = tier 1 (20)
    // 0.45*25 + 0.30*20 + 0.25*20 = 11.25 + 6 + 5 = 22.25 (low)
    const result = calculatePriority({
      severity: 'low',
      trafficImportance: 1,
      safetyRiskLevel: 1,
    });

    expect(result.total_score).toBe(22.25);
    expect(result.priority_level).toBe('low');
  });
});
