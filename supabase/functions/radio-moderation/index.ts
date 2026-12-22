import {serve} from 'https://deno.land/std@0.224.0/http/server.ts';
import {createClient} from 'https://esm.sh/@supabase/supabase-js@2';
const cors={'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'authorization, x-client-info, apikey, content-type','Access-Control-Allow-Methods':'POST, OPTIONS'};
serve(async req=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
 const json=(body:any,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,'Content-Type':'application/json'}});
 const url=Deno.env.get('SUPABASE_URL')!,anon=Deno.env.get('SUPABASE_ANON_KEY')!,service=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
 const auth=req.headers.get('Authorization')||'';const userClient=createClient(url,anon,{global:{headers:{Authorization:auth}}});const {data:{user}}=await userClient.auth.getUser();
 if(!user)return json({error:'Authentication required'},401);
 const admins=(Deno.env.get('AC_RADIO_ADMIN_USER_IDS')||'').split(',').map(x=>x.trim()).filter(Boolean);
 if(!admins.includes(user.id))return json({error:'Administrator access required'},403);
 const body=await req.json().catch(()=>({}));const {song_id,artist_id,action}=body;
 const admin=createClient(url,service);
 if(action==='list'){const [{data:songs,error:se},{data:reports,error:re}]=await Promise.all([admin.from('songs').select('id,title,genre,town,artist_id,permission_granted,fingerprint_status,created_at,artist_profiles(artist_name,user_id)').eq('moderation_status','pending').order('created_at',{ascending:true}),admin.from('radio_reports').select('id,song_id,reason,created_at,songs(title)').order('created_at',{ascending:false}).limit(100)]);if(se||re)return json({error:se?.message||re?.message},500);return json({ok:true,songs:songs||[],reports:reports||[]})}
 if(action==='ban_artist'){if(!artist_id)return json({error:'Artist ID is required'},400);const {error:e}=await admin.from('artist_profiles').update({status:'banned'}).eq('id',artist_id);await admin.from('songs').update({moderation_status:'removed',reviewed_at:new Date().toISOString(),reviewed_by:user.id}).eq('artist_id',artist_id);return e?json({error:e.message},500):json({ok:true})}
 if(!song_id||!['approve','reject','remove'].includes(action))return json({error:'Invalid moderation request'},400);
 const {data:song,error}=await admin.from('songs').select('id,artist_id,fingerprint_status,permission_granted').eq('id',song_id).maybeSingle();
 if(error||!song)return json({error:'Song not found'},404);
 if(action==='approve'){
  if(!song.permission_granted)return json({error:'Artist permission checkbox is required'},400);
  const key=Deno.env.get('ACRCLOUD_ACCESS_KEY'),secret=Deno.env.get('ACRCLOUD_ACCESS_SECRET');
  // Fingerprint API integration intentionally remains manual until provider endpoint and credentials are configured.
  if(key&&secret)return json({error:'Fingerprint provider credentials exist but provider adapter is not configured; keep manual review.'},409);
  const {error:e}=await admin.from('songs').update({moderation_status:'approved',fingerprint_status:'manual_review',reviewed_at:new Date().toISOString(),reviewed_by:user.id}).eq('id',song_id);
  if(e)return json({error:e.message},500);
  await admin.from('artist_profiles').update({status:'approved'}).eq('id',song.artist_id);
  return json({ok:true,mode:'manual_admin_approval'});
 }
 if(action==='reject'||action==='remove'){
  const {error:e}=await admin.from('songs').update({moderation_status:action==='reject'?'rejected':'removed',reviewed_at:new Date().toISOString(),reviewed_by:user.id}).eq('id',song_id);
  return e?json({error:e.message},500):json({ok:true});
 }
 return json({error:'Unsupported action'},400);
});
