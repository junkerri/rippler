// Role helpers and constants for RLS policies

export const ROLES = {
  ADMIN: 'admin',
  USER: 'user',
} as const;

export type Role = (typeof ROLES)[keyof typeof ROLES];

export const RATE_LIMITS = {
  DAILY_RIPPLES: 3,
  WEEKLY_RIPPLES: 15,
} as const;

export const UPLOAD_LIMITS = {
  MAX_FILE_SIZE: 5 * 1024 * 1024, // 5MB
  ALLOWED_MIME_TYPES: ['image/jpeg', 'image/png', 'application/pdf'],
} as const;

export const BUSINESS_EXCLUSION_RULES = {
  MIN_LOCATIONS_FOR_CHAIN: 3,
  DUPLICATE_DISTANCE_METERS: 150,
} as const;

export const RIPPLES = {
  MAX_AMOUNT_CENTS: 500000, // $5000
  PURCHASE_WINDOW_DAYS: 90,
} as const;

// Helper function to check if user is admin
export function isAdmin(userRole?: Role): boolean {
  return userRole === ROLES.ADMIN;
}

// Helper function to check if user can create business
export function canCreateBusiness(): boolean {
  return true; // All authenticated users can create businesses
}

// Helper function to check if user can moderate
export function canModerate(userRole?: Role): boolean {
  return userRole === ROLES.ADMIN;
}
