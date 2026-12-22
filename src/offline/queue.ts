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
