import { supabase } from '../lib/supabase'

function client() { if (!supabase) throw new Error('Supabase no está configurado.') ; return supabase }
export async function respondToEmergency(emergencyId: string, response: 'accepted' | 'rejected' | 'completed') { const { error } = await client().rpc('respond_to_emergency', { p_emergency_id: emergencyId, p_response: response }); if (error) throw error }
export async function reviewVerification(verificationId: string, approved: boolean) { const { error } = await client().rpc('review_responder_verification', { p_verification_id: verificationId, p_approved: approved }); if (error) throw error }
export async function adminStats() { const { data, error } = await client().rpc('admin_dashboard_stats'); if (error) throw error; return data }
