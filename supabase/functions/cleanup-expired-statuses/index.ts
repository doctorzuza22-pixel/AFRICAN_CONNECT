import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
Deno.serve(async (req) => {
 if(req.method!=='POST') return new Response('Method not allowed',{status:405});
 const secret=Deno.env.get('STATUS_CLEANUP_SECRET');
 if(!secret||req.headers.get('x-cleanup-secret')!==secret) return new Response('Unauthorized',{status:401});
 const supabase=createClient(Deno.env.get('SUPABASE_URL')!,Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,{auth:{persistSession:false}});
 const now=new Date().toISOString();
 const {data:expired,error}=await supabase.from('statuses').select('id,media_path').lte('expires_at',now).limit(500);
 if(error) return Response.json({error:error.message},{status:500});
 const paths=[...new Set((expired||[]).map(s=>s.media_path).filter(Boolean))];
 if(paths.length){const {error:storageError}=await supabase.storage.from('status-media').remove(paths);if(storageError)return Response.json({error:storageError.message},{status:500})}
 const ids=(expired||[]).map(s=>s.id);
 if(ids.length){const {error:deleteError}=await supabase.from('statuses').delete().in('id',ids);if(deleteError)return Response.json({error:deleteError.message},{status:500})}
 return Response.json({deleted:ids.length,cleanedFiles:paths.length,at:now});
});
