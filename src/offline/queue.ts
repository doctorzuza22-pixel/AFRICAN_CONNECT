import AsyncStorage from '@react-native-async-storage/async-storage';
import type { SupabaseClient } from '@supabase/supabase-js';

const PREFIX='@ac072:';
const queueKey=(uid:string)=>PREFIX+'queue:'+uid;
const cacheKey=(uid:string,name:string)=>PREFIX+'cache:'+uid+':'+name;
export type QueuedMessage={client_message_id:string;conversation_id:string;sender_id:string;body:string;created_at:string;message_type:'text';attempts?:number;last_error?:string;failed?:boolean};
export async function cacheRead<T>(uid:string,name:string,fallback:T):Promise<T>{try{const raw=await AsyncStorage.getItem(cacheKey(uid,name));return raw?JSON.parse(raw) as T:fallback}catch{return fallback}}
export async function cacheWrite(uid:string,name:string,value:unknown){try{await AsyncStorage.setItem(cacheKey(uid,name),JSON.stringify(value))}catch{}}
export async function enqueueMessage(message:QueuedMessage){const key=queueKey(message.sender_id);const rows=await readQueue(message.sender_id);if(!rows.some(x=>x.client_message_id===message.client_message_id)){rows.push({...message,attempts:0,failed:false});await AsyncStorage.setItem(key,JSON.stringify(rows))}}
export async function readQueue(uid:string):Promise<QueuedMessage[]>{try{const value=JSON.parse((await AsyncStorage.getItem(queueKey(uid)))||'[]');return Array.isArray(value)?value:[]}catch{return []}}
export async function flushMessageQueue(client:SupabaseClient,uid:string){const key=queueKey(uid);const rows=await readQueue(uid);const retained:QueuedMessage[]=[];let sent=0;for(const row of rows){if(row.failed){retained.push(row);continue}const payload={client_message_id:row.client_message_id,conversation_id:row.conversation_id,sender_id:row.sender_id,body:row.body,created_at:row.created_at,message_type:row.message_type};const {error}=await client.from('messages').upsert(payload,{onConflict:'client_message_id',ignoreDuplicates:true});if(error){const attempts=(row.attempts||0)+1;retained.push({...row,attempts,last_error:error.message,failed:attempts>=6})}else sent++}await AsyncStorage.setItem(key,JSON.stringify(retained));return {sent,pending:retained.length,failed:retained.filter(x=>x.failed).length}}
export async function retryQueuedMessage(uid:string,id:string){const rows=await readQueue(uid);await AsyncStorage.setItem(queueKey(uid),JSON.stringify(rows.map(x=>x.client_message_id===id?{...x,attempts:0,last_error:undefined,failed:false}:x)))}
export async function deleteQueuedMessage(uid:string,id:string){const rows=await readQueue(uid);await AsyncStorage.setItem(queueKey(uid),JSON.stringify(rows.filter(x=>x.client_message_id!==id)))}
export async function pendingQueueCount(uid:string){return (await readQueue(uid)).length}

export type QueuedMedia={id:string;kind:'voice'|'status';uid:string;uri:string;bucket:string;path:string;contentType:string;record:any};
const mediaKey=(uid:string)=>PREFIX+'media-queue:'+uid;
export async function enqueueMedia(item:QueuedMedia){const rows=await readMediaQueue(item.uid);if(!rows.some(x=>x.id===item.id)){rows.push(item);await AsyncStorage.setItem(mediaKey(item.uid),JSON.stringify(rows))}}
export async function readMediaQueue(uid:string):Promise<QueuedMedia[]>{try{return JSON.parse((await AsyncStorage.getItem(mediaKey(uid)))||'[]')}catch{return []}}
export async function flushMediaQueue(client:SupabaseClient,uid:string){const rows=await readMediaQueue(uid),failed:QueuedMedia[]=[];for(const item of rows){try{if(item.uri){const bytes=await fetch(item.uri).then(r=>r.arrayBuffer());const {error:uploadError}=await client.storage.from(item.bucket).upload(item.path,bytes,{contentType:item.contentType,upsert:true});if(uploadError)throw uploadError;}const table=item.kind==='voice'?'messages':'statuses';const conflict=item.kind==='voice'?'client_message_id':'id';const {error}=await client.from(table).upsert(item.record,{onConflict:conflict,ignoreDuplicates:true});if(error)throw error}catch{failed.push(item)}}await AsyncStorage.setItem(mediaKey(uid),JSON.stringify(failed));return {sent:rows.length-failed.length,pending:failed.length}}
