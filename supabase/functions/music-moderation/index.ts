import {serve} from 'https://deno.land/std@0.224.0/http/server.ts';
import {createClient} from 'https://esm.sh/@supabase/supabase-js@2';
const cors={'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'authorization, x-client-info, apikey, content-type','Access-Control-Allow-Methods':'POST, OPTIONS'};
serve(async req=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
 const json=(body:any,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,'Content-Type':'application/json'}});
 const url=Deno.env.get('SUPABASE_URL')!,anon=Deno.env.get('SUPABASE_ANON_KEY')!,service=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
 const authorization=req.headers.get('Authorization')||'';
 const userClient=createClient(url,anon,{global:{headers:{Authorization:authorization}}});
 const {data:{user},error:authError}=await userClient.auth.getUser();
 if(authError||!user)return json({error:'Authentication required'},401);
 const admins=(Deno.env.get('ABAGRAM_MUSIC_ADMIN_USER_IDS')||Deno.env.get('AC_RADIO_ADMIN_USER_IDS')||'').split(',').map(x=>x.trim()).filter(Boolean);
 if(!admins.includes(user.id))return json({error:'Administrator access required'},403);
 const body=await req.json().catch(()=>({}));
 const {song_id,artist_id,mix_id,dj_id,action,rejection_reason}=body;
 const admin=createClient(url,service);
 if(action==='list'){
  const [{data:songs,error:se},{data:mixes,error:me},{data:songReports,error:sre},{data:mixReports,error:mre},{count:djCount,error:de},{count:mixCount,error:mce}] = await Promise.all([
   admin.from('songs').select('id,title,genre,town,artist_id,permission_granted,fingerprint_status,created_at,artist_profiles(artist_name,user_id)').eq('moderation_status','pending').order('created_at',{ascending:true}),
   admin.from('dj_mixes').select('id,title,genre,town,duration_seconds,dj_id,created_at,dj_profiles(dj_name,user_id,status)').eq('moderation_status','pending').order('created_at',{ascending:true}),
   admin.from('radio_reports').select('id,song_id,reason,created_at,songs(title)').order('created_at',{ascending:false}).limit(100),
   admin.from('dj_mix_reports').select('id,mix_id,reason,created_at,dj_mixes(title)').order('created_at',{ascending:false}).limit(100),
   admin.from('dj_profiles').select('id',{count:'exact',head:true}),
   admin.from('dj_mixes').select('id',{count:'exact',head:true})
  ]);
  const err=se||me||sre||mre||de||mce;if(err)return json({error:err.message},500);
  return json({ok:true,songs:songs||[],mixes:mixes||[],song_reports:songReports||[],reports:mixReports||[],dj_count:djCount||0,mix_count:mixCount||0});
 }
 if(action==='preview'){
  let bucket='',path='';
  if(song_id){
   const {data:item,error}=await admin.from('songs').select('audio_path,moderation_status').eq('id',song_id).maybeSingle();
   if(error||!item)return json({error:error?.message||'Song not found'},404);
   if(item.moderation_status!=='pending')return json({error:'Only pending songs can be previewed here'},403);
   bucket='radio-audio';path=item.audio_path;
  }else if(mix_id){
   const {data:item,error}=await admin.from('dj_mixes').select('audio_path,moderation_status').eq('id',mix_id).maybeSingle();
   if(error||!item)return json({error:error?.message||'DJ mix not found'},404);
   if(item.moderation_status!=='pending')return json({error:'Only pending mixes can be previewed here'},403);
   bucket='dj-mix-audio';path=item.audio_path;
  }else return json({error:'Song or mix ID is required'},400);
  const {data,error}=await admin.storage.from(bucket).createSignedUrl(path,300);
  return error?json({error:error.message},500):json({ok:true,signedUrl:data.signedUrl});
 }
 if(action==='ban_artist'){
  if(!artist_id)return json({error:'Artist ID is required'},400);
  const {error:e}=await admin.from('artist_profiles').update({status:'banned'}).eq('id',artist_id);
  await admin.from('songs').update({moderation_status:'removed',reviewed_at:new Date().toISOString(),reviewed_by:user.id}).eq('artist_id',artist_id);
  return e?json({error:e.message},500):json({ok:true});
 }
 if(action==='ban_dj'){
  if(!dj_id)return json({error:'DJ ID is required'},400);
  const {data:current,error:readError}=await admin.from('dj_profiles').select('warning_count').eq('id',dj_id).maybeSingle();
  if(readError||!current)return json({error:readError?.message||'DJ not found'},404);
  const {error:e}=await admin.from('dj_profiles').update({status:'banned',last_warning:rejection_reason||'DJ account banned by administrator',warning_count:(current.warning_count||0)+1}).eq('id',dj_id);
  await admin.from('dj_mixes').update({moderation_status:'removed',reviewed_at:new Date().toISOString(),reviewed_by:user.id}).eq('dj_id',dj_id);
  return e?json({error:e.message},500):json({ok:true});
 }
 if(action==='warn_dj'){
  if(!dj_id||!String(rejection_reason||'').trim())return json({error:'DJ ID and warning reason are required'},400);
  const {data:existing,error:e}=await admin.from('dj_profiles').select('warning_count').eq('id',dj_id).maybeSingle();
  if(e||!existing)return json({error:e?.message||'DJ not found'},404);
  const {error:updateError}=await admin.from('dj_profiles').update({warning_count:(existing.warning_count||0)+1,last_warning:String(rejection_reason).trim()}).eq('id',dj_id);
  return updateError?json({error:updateError.message},500):json({ok:true});
 }
 if(action==='approve'||action==='reject'||action==='remove'){
  if(mix_id){
   const {data:mix,error:e}=await admin.from('dj_mixes').select('id,dj_id,made_mix,responsibility_acknowledged,takedown_acknowledged').eq('id',mix_id).maybeSingle();
   if(e||!mix)return json({error:e?.message||'DJ mix not found'},404);
   if(action==='approve'&&(!mix.made_mix||!mix.responsibility_acknowledged||!mix.takedown_acknowledged))return json({error:'All DJ rights acknowledgements are required'},400);
   if(action==='reject'&&!String(rejection_reason||'').trim())return json({error:'A rejection reason is required'},400);
   const patch:any={moderation_status:action==='approve'?'approved':action==='reject'?'rejected':'removed',reviewed_at:new Date().toISOString(),reviewed_by:user.id,rejection_reason:action==='reject'?String(rejection_reason).trim():null};
   const {error:updateError}=await admin.from('dj_mixes').update(patch).eq('id',mix_id);
   if(updateError)return json({error:updateError.message},500);
   if(action==='approve')await admin.from('dj_profiles').update({status:'approved'}).eq('id',mix.dj_id);
   return json({ok:true,mode:'manual_admin_approval'});
  }
  if(!song_id)return json({error:'Song or mix ID is required'},400);
  const {data:song,error}=await admin.from('songs').select('id,artist_id,permission_granted').eq('id',song_id).maybeSingle();
  if(error||!song)return json({error:'Song not found'},404);
  if(action==='reject'&&!String(rejection_reason||'').trim())return json({error:'A rejection reason is required'},400);
  if(action==='approve'){
   if(!song.permission_granted)return json({error:'Artist rights confirmation is required'},400);
   const {error:e}=await admin.from('songs').update({moderation_status:'approved',fingerprint_status:'manual_review',reviewed_at:new Date().toISOString(),reviewed_by:user.id}).eq('id',song_id);
   if(e)return json({error:e.message},500);
   await admin.from('artist_profiles').update({status:'approved'}).eq('id',song.artist_id);
   return json({ok:true,mode:'manual_admin_approval'});
  }
  const {error:e}=await admin.from('songs').update({moderation_status:action==='reject'?'rejected':'removed',reviewed_at:new Date().toISOString(),reviewed_by:user.id}).eq('id',song_id);
  return e?json({error:e.message},500):json({ok:true});
 }
 return json({error:'Unsupported moderation request'},400);
});