// Re-export all types
export * from './database';

// Common types used throughout the app
export interface User {
  id: string;
  email: string;
  role: 'admin' | 'user';
  created_at: string;
  updated_at: string;
}

export interface Business {
  id: string;
  name: string;
  slug: string;
  address: string;
  city_id: string;
  region_id: string;
  category_id: string;
  phone?: string;
  website?: string;
  point: {
    lat: number;
    lng: number;
  };
  is_chain_excluded: boolean;
  location_count_metro: number;
  created_by: string;
  status: 'pending' | 'active' | 'inactive';
  created_at: string;
  updated_at: string;
}

export interface Ripple {
  id: string;
  user_id: string;
  business_id: string;
  purchase_date: string;
  amount_cents?: number;
  currency: string;
  proof_path?: string;
  notes?: string;
  status: 'pending' | 'approved' | 'rejected' | 'deleted';
  reviewer_id?: string;
  reviewed_at?: string;
  rejection_reason?: string;
  created_at: string;
  updated_at: string;
}

export interface City {
  id: string;
  name: string;
  state: string;
  country: string;
  created_at: string;
}

export interface Region {
  id: string;
  name: string;
  city_id: string;
  polygon: unknown; // PostGIS geometry
  created_at: string;
}

export interface Category {
  id: string;
  name: string;
  slug: string;
  created_at: string;
}

export interface BusinessStats {
  business_id: string;
  ripple_count: number;
  total_amount_cents: number;
  last_ripple_at: string;
}

// Form types
export interface CreateBusinessForm {
  name: string;
  address: string;
  city_id: string;
  category_id: string;
  phone?: string;
  website?: string;
}

export interface SubmitRippleForm {
  business_id: string;
  purchase_date: string;
  amount_cents?: number;
  notes?: string;
  proof_file?: File;
}

// API response types
export interface ApiResponse<T = unknown> {
  data?: T;
  error?: string;
  message?: string;
}

export interface PaginatedResponse<T = unknown> {
  data: T[];
  count: number;
  page: number;
  limit: number;
  total_pages: number;
}

// Filter and search types
export interface BusinessFilters {
  city_id?: string;
  region_id?: string;
  category_id?: string;
  search?: string;
  sort_by?: 'ripples' | 'newest' | 'name';
  sort_order?: 'asc' | 'desc';
}

export interface RippleFilters {
  status?: 'pending' | 'approved' | 'rejected' | 'deleted';
  city_id?: string;
  business_id?: string;
  user_id?: string;
  date_from?: string;
  date_to?: string;
}
