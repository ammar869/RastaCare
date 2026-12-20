import { describe, expect, it } from 'vitest';
import {
  assertValidStatusTransition,
  canTransitionStatus,
} from '../src/modules/reports/state-machine.js';
import { ConflictError } from '../src/utils/errors.js';

describe('Report Status State Machine', () => {
  it('allows valid lifecycle transitions', () => {
    expect(canTransitionStatus('pending_review', 'verified')).toBe(true);
    expect(canTransitionStatus('pending_review', 'rejected_duplicate')).toBe(true);
    expect(canTransitionStatus('verified', 'assigned')).toBe(true);
    expect(canTransitionStatus('verified', 'rejected_duplicate')).toBe(true);
    expect(canTransitionStatus('assigned', 'in_progress')).toBe(true);
    expect(canTransitionStatus('in_progress', 'completed')).toBe(true);
  });

  it('rejects invalid transitions with ConflictError', () => {
    expect(() => assertValidStatusTransition('pending_review', 'assigned')).toThrow(
      ConflictError
    );
    expect(() => assertValidStatusTransition('pending_review', 'completed')).toThrow(
      ConflictError
    );
    expect(() => assertValidStatusTransition('completed', 'in_progress')).toThrow(
      ConflictError
    );
    expect(() => assertValidStatusTransition('rejected_duplicate', 'verified')).toThrow(
      ConflictError
    );
  });
});
