export const USER_ROLES = ['citizen', 'admin', 'supervisor', 'crew', 'planner'] as const;
export type UserRole = (typeof USER_ROLES)[number];

export const SEVERITIES = ['low', 'medium', 'high', 'critical'] as const;
export type Severity = (typeof SEVERITIES)[number];

export const PRIORITY_LEVELS = ['low', 'medium', 'high', 'critical'] as const;
export type PriorityLevel = (typeof PRIORITY_LEVELS)[number];

export const REPORT_CATEGORIES = [
  'pothole',
  'crack',
  'broken_edge',
  'uneven_surface',
  'flooding',
  'signage',
  'other',
] as const;
export type ReportCategory = (typeof REPORT_CATEGORIES)[number];

export const REPORT_STATUSES = [
  'pending_review',
  'verified',
  'assigned',
  'in_progress',
  'completed',
  'rejected_duplicate',
] as const;
export type ReportStatus = (typeof REPORT_STATUSES)[number];

export interface AuthenticatedUser {
  id: string;
  email?: string;
  fullName: string;
  role: UserRole;
  teamId: string | null;
}

export interface PriorityBreakdown {
  severity_score: number;
  traffic_score: number;
  safety_score: number;
  weights: {
    severity: number;
    traffic: number;
    safety: number;
  };
  total_score: number;
  priority_level: PriorityLevel;
}
