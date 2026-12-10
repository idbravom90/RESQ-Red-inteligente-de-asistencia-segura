# RESQ — Every second matters

MVP de asistencia comunitaria privada. RESQ comunica una alerta únicamente a contactos y socorristas autorizados; no es un servicio oficial de emergencias.

## Inicio local

1. Copia `.env.example` a `.env.local` y añade la URL y clave pública de tu proyecto Supabase.
2. Ejecuta `npm install` y `npm run dev`.
3. Aplica `supabase/migrations/20261210170000_resq_core.sql` desde Supabase CLI o SQL Editor antes de conectar usuarios reales.

## Seguridad

El esquema habilita RLS en las tablas expuestas, separa las coordenadas exactas y solo permite su lectura con una subvención activa, no revocada y no vencida. Los roles y operaciones privilegiadas no tienen políticas de escritura desde el cliente: deben implementarse mediante RPC/Edge Functions auditadas.

## Estado actual

La interfaz incluye dashboard ciudadano responsive, alerta SOS con confirmación, cancelación, avisos de estado y acceso `tel:911`. La conexión a Auth, Realtime, Storage y RPC queda preparada por variables de entorno, pero requiere las credenciales de Supabase y despliegue de funciones para operar con datos reales.
