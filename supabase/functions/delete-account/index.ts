// Grocery Tracker · delete-account
// The app calls this when someone deletes their account (Account → Delete account).
// It checks who is signed in, then:
//   1. delete_account_data()  (supabase/006_delete_account.sql): household data goes, feedback stays
//      without who sent it, and it hands back the photo files to delete
//   2. deletes those photo files, and the receipt photos of the same household (supabase/009_receipts.sql)
//      (storage files can only be deleted through the Storage API)
//   3. deletes the login, which also removes the profile
//
// Deploy with "Verify JWT" OFF: this function checks the sign-in itself (step 0), so it also works with
// Supabase's newer sign-in keys. No secrets to add: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are built in.

import { createClient } from 'npm:@supabase/supabase-js@2';

// The app runs on another address (Netlify), so the browser asks first (OPTIONS) and needs these
const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS'
};

const reply = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), { status, headers: { ...CORS, 'Content-Type': 'application/json' } });

Deno.serve(async request => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  if (request.method !== 'POST') return reply(405, { error: 'POST only' });

  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
    auth: { persistSession: false, autoRefreshToken: false }
  });

  // 0. Who is asking: only a signed-in person, and only for their own account
  const token = (request.headers.get('Authorization') || '').replace(/^Bearer\s+/i, '');
  const { data: { user }, error: userError } = token ? await admin.auth.getUser(token) : { data: { user: null }, error: null };
  if (userError || !user) return reply(401, { error: 'Not signed in' });

  // The receipt photos: asked first, because after step 1 the household is gone. If this fails, the account still goes.
  const { data: receiptPhotos, error: receiptError } = await admin.rpc('account_receipt_photos', { p_user: user.id });
  if (receiptError) console.error('Receipt photos not found:', receiptError.message);

  // 1. The database part, all or nothing
  const { data: photos, error: dataError } = await admin.rpc('delete_account_data', { p_user: user.id });
  if (dataError) {
    const handOver = dataError.message.includes('Owner must hand over');
    if (!handOver) console.error('Data not deleted:', dataError.message);
    return reply(handOver ? 409 : 500, { error: handOver ? 'Owner must hand over' : 'Data not deleted' });
  }

  // 2. Photo files of a household that no longer exists. If this fails, nobody can open them anyway
  //    (they belong to no household), so the account still goes. They show up in the log.
  const files: [string, string[]][] = [['item-photos', photos || []], ['receipts', receiptPhotos || []]];
  for (const [bucket, paths] of files) {
    for (let i = 0; i < paths.length; i += 1000) {
      const { error } = await admin.storage.from(bucket).remove(paths.slice(i, i + 1000));
      if (error) console.error('Photos not deleted:', bucket, error.message, paths.slice(i, i + 1000));
    }
  }

  // 3. The login. Its profile goes with it (on delete cascade); feedback loses its user (on delete set null).
  const { error: authError } = await admin.auth.admin.deleteUser(user.id);
  if (authError) {
    console.error('Login not deleted:', authError.message);
    return reply(500, { error: 'Login not deleted' });
  }
  return reply(200, { deleted: true });
});
