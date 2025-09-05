import { createClient } from '@supabase/supabase-js';
import dotenv from 'dotenv';
import fs from 'fs';
import path from 'path';

dotenv.config({ path: '.env.local' });

const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL;
const supabaseServiceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!supabaseUrl || !supabaseServiceKey) {
  console.error('Missing Supabase credentials in .env.local');
  process.exit(1);
}

const supabase = createClient(supabaseUrl, supabaseServiceKey);

async function runMigration() {
  try {
    console.log('🚀 Starting database migration...');

    // Read the migration file

    const migrationPath = path.join(
      __dirname,
      '../supabase/migrations/20241201000001_initial_schema.sql'
    );
    const migrationSQL = fs.readFileSync(migrationPath, 'utf8');

    console.log('📄 Running initial schema migration...');
    const { error: schemaError } = await supabase.rpc('exec_sql', {
      sql: migrationSQL,
    });

    if (schemaError) {
      console.error('❌ Schema migration failed:', schemaError);
      return;
    }

    console.log('✅ Schema migration completed!');

    // Run RLS policies migration
    const rlsPath = path.join(
      __dirname,
      '../supabase/migrations/20241201000002_rls_policies.sql'
    );
    const rlsSQL = fs.readFileSync(rlsPath, 'utf8');

    console.log('🔒 Running RLS policies migration...');
    const { error: rlsError } = await supabase.rpc('exec_sql', { sql: rlsSQL });

    if (rlsError) {
      console.error('❌ RLS policies migration failed:', rlsError);
      return;
    }

    console.log('✅ RLS policies migration completed!');

    // Run seed data migration
    const seedPath = path.join(
      __dirname,
      '../supabase/migrations/20241201000003_seed_data.sql'
    );
    const seedSQL = fs.readFileSync(seedPath, 'utf8');

    console.log('🌱 Running seed data migration...');
    const { error: seedError } = await supabase.rpc('exec_sql', {
      sql: seedSQL,
    });

    if (seedError) {
      console.error('❌ Seed data migration failed:', seedError);
      return;
    }

    console.log('✅ Seed data migration completed!');
    console.log('🎉 All migrations completed successfully!');
  } catch (error) {
    console.error('❌ Migration failed:', error);
  }
}

runMigration();
