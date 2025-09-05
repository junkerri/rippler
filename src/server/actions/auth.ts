'use server';

import { createServerClient } from '@/lib/supabaseClient';
import { redirect } from 'next/navigation';

export async function requireAuth() {
  const supabase = createServerClient();

  const {
    data: { user },
    error,
  } = await supabase.auth.getUser();

  if (error || !user) {
    redirect('/auth/signin');
  }

  return user;
}

export async function requireAdmin() {
  const user = await requireAuth();
  const supabase = createServerClient();

  try {
    const { data: userData, error } = await supabase
      .from('users')
      .select('role')
      .eq('id', user.id)
      .single();

    if (error || !userData || userData.role !== 'admin') {
      redirect('/dashboard');
    }

    return user;
  } catch {
    // If database isn't set up yet, redirect to dashboard
    console.warn('Database not available, redirecting to dashboard');
    redirect('/dashboard');
  }
}

export async function getUserRole(userId: string) {
  const supabase = createServerClient();

  const { data, error } = await supabase
    .from('users')
    .select('role')
    .eq('id', userId)
    .single();

  if (error) {
    console.error('Error fetching user role:', error);
    return 'user';
  }

  return data?.role || 'user';
}

export async function setUserRole(userId: string, role: 'admin' | 'user') {
  const supabase = createServerClient();

  const { error } = await supabase
    .from('users')
    .update({ role })
    .eq('id', userId);

  if (error) {
    console.error('Error updating user role:', error);
    throw new Error('Failed to update user role');
  }
}
