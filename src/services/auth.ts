import { supabase } from '../lib/supabase'

function client() { if (!supabase) throw new Error('Supabase no está configurado.') ; return supabase }
export async function signIn(email: string, password: string) { const { data, error } = await client().auth.signInWithPassword({ email, password }); if (error) throw error; return data }
export async function signUp(fullName: string, email: string, password: string) { const { data, error } = await client().auth.signUp({ email, password, options: { data: { full_name: fullName } } }); if (error) throw error; return data }
export async function signOut() { const { error } = await client().auth.signOut(); if (error) throw error }
export async function getCurrentRole(): Promise<'citizen' | 'responder' | 'admin'> { const { data: { user }, error: authError } = await client().auth.getUser(); if (authError || !user) throw new Error('No hay una sesión activa.'); const { data, error } = await client().from('user_roles').select('role').eq('user_id', user.id).order('created_at', { ascending: true }).limit(1).maybeSingle(); if (error) throw error; return (data?.role as 'citizen' | 'responder' | 'admin' | undefined) ?? 'citizen' }
