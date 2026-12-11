# 012 Planes y suscripción: design

Status: Draft (Propuesta)

## Capas
- Datos: en `TenantModel` agregar `subscription { status: trial|active|past_due, plan, trialEndsAt, currentPeriodEnd }`. Nueva colección `SubscriptionPayment` (tenantId, amount, method, note, recordedBy, paidAt). Migración: clubes existentes quedan "active" con vencimiento definido por el dueño (script similar a `backend/scripts/seed-existing-tenants.ts`).
- Aplicación: `RecordSubscriptionPaymentUseCase`, cálculo de estado (función pura, fácil de probar con fechas), guardia en la creación de reservas que rechaza si vencido. Tarea diaria que recalcula estados (decidir mecanismo con el dueño; si no hay cron en Render, calcular al leer).
- Rutas: `POST /admin/tenants/:id/subscription-payments`, `GET /admin/tenants/:id/subscription`.
- Flutter: sección de suscripción en el panel del dueño; banner "suscripción vencida" para el administrador del club.

## Suspensión
La guardia de reservas vencidas es provisional; el bloqueo general por falta de pago vive en 020-suspension-de-club. 012 solo aporta `subscription.status` como entrada.

## Seguridad
Solo super_admin registra pagos; el administrador del club solo lee su estado; sin datos de tarjeta (cobro manual).

## Pruebas
Función de estado con casos de borde (último día, gracia), bloqueo de reserva vencida, pago reactiva, permisos.
