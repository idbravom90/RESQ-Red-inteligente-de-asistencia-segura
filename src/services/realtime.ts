import type { RealtimeChannel } from '@supabase/supabase-js'
import { supabase } from '../lib/supabase'

export function subscribeToNotifications(userId: string, onChange: () => void): RealtimeChannel | null {
  if (!supabase) return null
  return supabase.channel(`notifications:${userId}`, { config: { private: true } }).on('postgres_changes', { event: '*', schema: 'public', table: 'notifications', filter: `user_id=eq.${userId}` }, onChange).subscribe()
}
