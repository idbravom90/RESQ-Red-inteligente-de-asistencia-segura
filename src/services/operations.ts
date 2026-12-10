import { supabase } from '../lib/supabase'

function client() { if (!supabase) throw new Error('Supabase no está configurado.') ; return supabase }
export async function respondToEmergency(emergencyId: string, response: 'accepted' | 'rejected' | 'completed') { const { error } = await client().rpc('respond_to_emergency', { p_emergency_id: emergencyId, p_response: response }); if (error) throw error }
export async function reviewVerification(verificationId: string, approved: boolean) { const { error } = await client().rpc('review_responder_verification', { p_verification_id: verificationId, p_approved: approved }); if (error) throw error }
export async function adminStats() { const { data, error } = await client().rpc('admin_dashboard_stats'); if (error) throw error; return data }
export type AdminStats = { users: number; responders: number; active_emergencies: number; resolved_emergencies: number; pending_verifications: number }
export type Verification = { id: string; institution: string; specialization: string; user_id: string; profiles: { full_name: string }[] | null }
export type Assignment = { emergency_id: string; status: string; emergencies: { id: string; emergency_type: string; status: string; created_at: string }[] | null }
export async function loadAdminDashboard() { const [statsResult, verificationsResult] = await Promise.all([client().rpc('admin_dashboard_stats'), client().from('responder_verifications').select('id,institution,specialization,user_id,profiles(full_name)').eq('status', 'pending').order('created_at', { ascending: true })]); if (statsResult.error) throw statsResult.error; if (verificationsResult.error) throw verificationsResult.error; return { stats: statsResult.data as AdminStats | null, verifications: verificationsResult.data as Verification[] } }
export async function loadResponderAssignments() { const { data, error } = await client().from('emergency_responses').select('emergency_id,status,emergencies(id,emergency_type,status,created_at)').in('status', ['assigned', 'accepted']).order('assigned_at', { ascending: false }); if (error) throw error; return data as Assignment[] }
