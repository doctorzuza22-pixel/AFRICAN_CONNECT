-- Let each signed-in user refresh their inbox when they are added to a conversation.
do $$ begin alter publication supabase_realtime add table public.conversation_members; exception when duplicate_object then null; end $$;
