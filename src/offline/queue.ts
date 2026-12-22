import AsyncStorage from '@react-native-async-storage/async-storage';
import type { SupabaseClient } from '@supabase/supabase-js';

const PREFIX='@ac072:';
const queueKey=(uid:string)=>PREFIX+'queue:'+uid;
const cacheKey=(uid:string,name:string)=>PREFIX+'cache:'+uid+':'+name;
export type QueuedMessage={client_message_id:string;conversation_id:string;sender_id:string;body:string;created_at:string;message_type:'text'};
export async function cacheRead<T>(uid:string,name:string,fallback:T):Promise<T>{try{const raw=await AsyncStorage.getItem(cacheKey(uid,name));return raw?JSON.parse(raw) as T:fallback}catch{return fallback}}
export async function cacheWrite(uid:string,name:string,value:unknown){try{await AsyncStorage.setItem(cacheKey(uid,name),JSON.stringify(value))}catch{}}
export async function enqueueMessage(message:QueuedMessage){const key=queueKey(message.sender_id);const rows=await readQueue(message.sender_id);if(!rows.some(x=>x.client_message_id===message.client_message_id)){rows.push(message);await AsyncStorage.setItem(key,JSON.stringify(rows))}}
export async function readQueue(uid:string):Promise<QueuedMessage[]>{try{return JSON.parse((await AsyncStorage.getItem(queueKey(uid)))||'[]')}catch{return []}}
export async function flushMessageQueue(client:SupabaseClient,uid:string){const key=queueKey(uid);const rows=await readQueue(uid);const failed:QueuedMessage[]=[];for(const row of rows){const {error}=await client.from('messages').upsert({...row},{onConflict:'client_message_id',ignoreDuplicates:true});if(error)failed.push(row)}await AsyncStorage.setItem(key,JSON.stringify(failed));return {sent:rows.length-failed.length,pending:failed.length}}
export async function pendingQueueCount(uid:string){return (await readQueue(uid)).length}

export type QueuedMedia={id:string;kind:'voice'|'status';uid:string;uri:string;bucket:string;path:string;contentType:string;record:any};
const mediaKey=(uid:string)=>PREFIX+'media-queue:'+uid;
export async function enqueueMedia(item:QueuedMedia){const rows=await readMediaQueue(item.uid);if(!rows.some(x=>x.id===item.id)){rows.push(item);await AsyncStorage.setItem(mediaKey(item.uid),JSON.stringify(rows))}}
export async function readMediaQueue(uid:string):Promise<QueuedMedia[]>{try{return JSON.parse((await AsyncStorage.getItem(mediaKey(uid)))||'[]')}catch{return []}}
export async function flushMediaQueue(client:SupabaseClient,uid:string){const rows=await readMediaQueue(uid),failed:QueuedMedia[]=[];for(const item of rows){try{if(item.uri){const bytes=await fetch(item.uri).then(r=>r.arrayBuffer());const {error:uploadError}=await client.storage.from(item.bucket).upload(item.path,bytes,{contentType:item.contentType,upsert:true});if(uploadError)throw uploadError;}const table=item.kind==='voice'?'messages':'statuses';const conflict=item.kind==='voice'?'client_message_id':'id';const {error}=await client.from(table).upsert(item.record,{onConflict:conflict,ignoreDuplicates:true});if(error)throw error}catch{failed.push(item)}}await AsyncStorage.setItem(mediaKey(uid),JSON.stringify(failed));return {sent:rows.length-failed.length,pending:failed.length}}
