import { NextRequest, NextResponse } from 'next/server';
import crypto from 'node:crypto';
// PayHere notification endpoint. Configure the merchant secret only on the server.
export async function POST(req:NextRequest){
  const form=await req.formData();
  const merchant_id=String(form.get('merchant_id')||'');
  const order_id=String(form.get('order_id')||'');
  const payhere_amount=String(form.get('payhere_amount')||'');
  const payhere_currency=String(form.get('payhere_currency')||'');
  const status_code=String(form.get('status_code')||'');
  const md5sig=String(form.get('md5sig')||'').toUpperCase();
  const merchantSecret=process.env.PAYHERE_MERCHANT_SECRET;
  if(!merchantSecret||merchant_id!==process.env.PAYHERE_MERCHANT_ID) return NextResponse.json({error:'Gateway not configured or merchant mismatch'},{status:400});
  const secretHash=crypto.createHash('md5').update(merchantSecret).digest('hex').toUpperCase();
  const local=crypto.createHash('md5').update(merchant_id+order_id+payhere_amount+payhere_currency+status_code+secretHash).digest('hex').toUpperCase();
  if(local!==md5sig) return NextResponse.json({error:'Invalid signature'},{status:400});
  if(status_code==='2'){
    // TODO: use the Supabase service-role client to mark the matching payment as paid
    // and create/activate its enrollment in a single database transaction/RPC.
    // Always verify order_id, expected amount, currency, and idempotency before unlocking.
  }
  return new NextResponse('OK',{status:200});
}
