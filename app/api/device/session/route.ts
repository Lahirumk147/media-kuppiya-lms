import { NextRequest, NextResponse } from 'next/server';
// Device lock must be enforced through an authenticated server-side Supabase RPC.
// Do not trust a client-supplied user ID or device fingerprint as proof of identity.
export async function POST(_req:NextRequest){
  return NextResponse.json({error:'Device-session RPC is not configured. Apply the database migration and connect authenticated server-side Supabase client.'},{status:501});
}
