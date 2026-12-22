import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const cors={'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'authorization, x-client-info, apikey, content-type','Access-Control-Allow-Methods':'POST, OPTIONS'};
serve(async req=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
 if(req.method!=='POST')return new Response(JSON.stringify({error:'POST required'}),{status:405,headers:{...cors,'Content-Type':'application/json'}});
 const url=Deno.env.get('SUPABASE_URL')!,anon=Deno.env.get('SUPABASE_ANON_KEY')!,key=Deno.env.get('OPENAI_API_KEY');
 const auth=req.headers.get('Authorization')||'';
 const sb=createClient(url,anon,{global:{headers:{Authorization:auth}}});
 const {data:{user},error:authError}=await sb.auth.getUser();
 if(authError||!user)return new Response(JSON.stringify({error:'Sign in required'}),{status:401,headers:{...cors,'Content-Type':'application/json'}});
 if(!key)return new Response(JSON.stringify({available:false,mode:'manual',message:'AI helper is not configured. Save this as a manual draft.'}),{status:200,headers:{...cors,'Content-Type':'application/json'}});
 try{
  const input=await req.json();const description=String(input.description||'').trim();const language=String(input.language||'English');
  if(description.length<10||description.length>3000)throw new Error('Describe the business in 10 to 3000 characters.');
  const response=await fetch('https://api.openai.com/v1/chat/completions',{method:'POST',headers:{Authorization:'Bearer '+key,'Content-Type':'application/json'},body:JSON.stringify({model:Deno.env.get('OPENAI_MODEL')||'gpt-4o-mini',temperature:0.2,response_format:{type:'json_object'},messages:[{role:'system',content:'Return JSON only: name, category, description, services, price_list, town, province, whatsapp_number, hours, tags, status_caption. Use only facts explicitly stated in user text. Never invent prices, phone numbers, addresses, hours or other numeric facts. Use null or empty arrays when unknown. Price list must be empty unless actual prices were explicitly given. Supported languages: English, Setswana, Sesotho, isiZulu. Do not add claims not supplied.'},{role:'user',content:'Language: '+language+'\nBusiness description: '+description}]})});
  if(!response.ok)throw new Error('AI provider request failed ('+response.status+').');
  const data=await response.json();const result=JSON.parse(data.choices?.[0]?.message?.content||'{}');
  return new Response(JSON.stringify({available:true,result}),{headers:{...cors,'Content-Type':'application/json'}});
 }catch(e){return new Response(JSON.stringify({available:false,mode:'manual',message:e instanceof Error?e.message:'AI helper unavailable. Save a manual draft.'}),{status:200,headers:{...cors,'Content-Type':'application/json'}})}
});
