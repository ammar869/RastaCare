import type { ReportStatus } from '../../types/domain.js';
import { ConflictError } from '../../utils/errors.js';

/**
 * Documented RDRPS Report Status State Machine:
 *
 *   pending_review ──► verified ──► assigned ──► in_progress ──► completed
 *         │               │
 *         └───────────────┴──► rejected_duplicate
 */
const ALLOWED_TRANSITIONS: Record<ReportStatus, readonly ReportStatus[]> = {
  pending_review: ['verified', 'rejected_duplicate'],
  verified: ['assigned', 'rejected_duplicate'],
  assigned: ['in_progress'],
  in_progress: ['completed'],
  completed: [],
  rejected_duplicate: [],
};

export function canTransitionStatus(from: ReportStatus, to: ReportStatus): boolean {
  return ALLOWED_TRANSITIONS[from].includes(to);
}

export function assertValidStatusTransition(from: ReportStatus, to: ReportStatus): void {
  if (!canTransitionStatus(from, to)) {
    throw new ConflictError(
      `Invalid status transition from '${from}' to '${to}'`,
      { current_status: from, requested_status: to, allowed_next: ALLOWED_TRANSITIONS[from] }
    );
  }
}
