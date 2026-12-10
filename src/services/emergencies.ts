import { supabase } from '../lib/supabase'

export type EmergencyType = 'medical' | 'traffic' | 'personal_safety' | 'community' | 'other'
export type Coordinates = { latitude: number; longitude: number; accuracy?: number }

export async function createEmergency(type: EmergencyType, location?: Coordinates) {
  if (!supabase) throw new Error('Supabase no está configurado. Añade las variables de entorno para activar alertas reales.')
  const { data, error } = await supabase.rpc('create_emergency', {
    p_type: type,
    p_latitude: location?.latitude ?? null,
    p_longitude: location?.longitude ?? null,
    p_accuracy: location?.accuracy ?? null,
  })
  if (error) throw error
  return data as string
}

export async function cancelEmergency(emergencyId: string) {
  if (!supabase) throw new Error('Supabase no está configurado.')
  const { error } = await supabase.rpc('cancel_emergency', { p_emergency_id: emergencyId })
  if (error) throw error
}

export function requestLocation(): Promise<Coordinates | undefined> {
  if (!navigator.geolocation) return Promise.resolve(undefined)
  return new Promise((resolve) => navigator.geolocation.getCurrentPosition(
    (position) => resolve({ latitude: position.coords.latitude, longitude: position.coords.longitude, accuracy: position.coords.accuracy }),
    () => resolve(undefined),
    { enableHighAccuracy: true, timeout: 8_000, maximumAge: 30_000 },
  ))
}
