import { requireAuth } from '@/server/actions/auth';
import { DashboardContent } from '@/components/dashboard/DashboardContent';

export default async function DashboardPage() {
  const user = await requireAuth();

  return <DashboardContent user={user} />;
}
