// Database types generated from Supabase schema

export interface Database {
  public: {
    Tables: {
      users: {
        Row: {
          id: string;
          email: string;
          role: 'admin' | 'user';
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id: string;
          email: string;
          role?: 'admin' | 'user';
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          email?: string;
          role?: 'admin' | 'user';
          created_at?: string;
          updated_at?: string;
        };
      };
      cities: {
        Row: {
          id: string;
          name: string;
          state: string;
          country: string;
          created_at: string;
        };
        Insert: {
          id?: string;
          name: string;
          state: string;
          country: string;
          created_at?: string;
        };
        Update: {
          id?: string;
          name?: string;
          state?: string;
          country?: string;
          created_at?: string;
        };
      };
      regions: {
        Row: {
          id: string;
          name: string;
          city_id: string;
          polygon: unknown; // PostGIS geometry
          created_at: string;
        };
        Insert: {
          id?: string;
          name: string;
          city_id: string;
          polygon: unknown;
          created_at?: string;
        };
        Update: {
          id?: string;
          name?: string;
          city_id?: string;
          polygon?: unknown;
          created_at?: string;
        };
      };
      categories: {
        Row: {
          id: string;
          name: string;
          slug: string;
          created_at: string;
        };
        Insert: {
          id?: string;
          name: string;
          slug: string;
          created_at?: string;
        };
        Update: {
          id?: string;
          name?: string;
          slug?: string;
          created_at?: string;
        };
      };
      businesses: {
        Row: {
          id: string;
          name: string;
          slug: string;
          address: string;
          city_id: string;
          region_id: string;
          category_id: string;
          phone?: string;
          website?: string;
          point: unknown; // PostGIS point
          is_chain_excluded: boolean;
          location_count_metro: number;
          created_by: string;
          status: 'pending' | 'active' | 'inactive';
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id?: string;
          name: string;
          slug: string;
          address: string;
          city_id: string;
          region_id: string;
          category_id: string;
          phone?: string;
          website?: string;
          point: unknown;
          is_chain_excluded?: boolean;
          location_count_metro?: number;
          created_by: string;
          status?: 'pending' | 'active' | 'inactive';
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          name?: string;
          slug?: string;
          address?: string;
          city_id?: string;
          region_id?: string;
          category_id?: string;
          phone?: string;
          website?: string;
          point?: unknown;
          is_chain_excluded?: boolean;
          location_count_metro?: number;
          created_by?: string;
          status?: 'pending' | 'active' | 'inactive';
          created_at?: string;
          updated_at?: string;
        };
      };
      ripples: {
        Row: {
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
        };
        Insert: {
          id?: string;
          user_id: string;
          business_id: string;
          purchase_date: string;
          amount_cents?: number;
          currency?: string;
          proof_path?: string;
          notes?: string;
          status?: 'pending' | 'approved' | 'rejected' | 'deleted';
          reviewer_id?: string;
          reviewed_at?: string;
          rejection_reason?: string;
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          user_id?: string;
          business_id?: string;
          purchase_date?: string;
          amount_cents?: number;
          currency?: string;
          proof_path?: string;
          notes?: string;
          status?: 'pending' | 'approved' | 'rejected' | 'deleted';
          reviewer_id?: string;
          reviewed_at?: string;
          rejection_reason?: string;
          created_at?: string;
          updated_at?: string;
        };
      };
      business_photos: {
        Row: {
          id: string;
          business_id: string;
          url: string;
          alt_text?: string;
          created_at: string;
        };
        Insert: {
          id?: string;
          business_id: string;
          url: string;
          alt_text?: string;
          created_at?: string;
        };
        Update: {
          id?: string;
          business_id?: string;
          url?: string;
          alt_text?: string;
          created_at?: string;
        };
      };
      limits: {
        Row: {
          id: string;
          user_id: string;
          ripple_count_daily: number;
          ripple_count_weekly: number;
          last_daily_reset: string;
          last_weekly_reset: string;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id?: string;
          user_id: string;
          ripple_count_daily?: number;
          ripple_count_weekly?: number;
          last_daily_reset?: string;
          last_weekly_reset?: string;
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          user_id?: string;
          ripple_count_daily?: number;
          ripple_count_weekly?: number;
          last_daily_reset?: string;
          last_weekly_reset?: string;
          created_at?: string;
          updated_at?: string;
        };
      };
      metrics_daily: {
        Row: {
          id: string;
          city_id: string;
          date: string;
          ripple_count: number;
          total_amount_cents: number;
          created_at: string;
        };
        Insert: {
          id?: string;
          city_id: string;
          date: string;
          ripple_count?: number;
          total_amount_cents?: number;
          created_at?: string;
        };
        Update: {
          id?: string;
          city_id?: string;
          date?: string;
          ripple_count?: number;
          total_amount_cents?: number;
          created_at?: string;
        };
      };
    };
    Views: {
      business_stats: {
        Row: {
          business_id: string;
          ripple_count: number;
          total_amount_cents: number;
          last_ripple_at: string;
        };
      };
    };
    Functions: {
      [_ in never]: never;
    };
    Enums: {
      [_ in never]: never;
    };
  };
}
