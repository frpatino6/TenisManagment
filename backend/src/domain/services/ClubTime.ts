export const DEFAULT_CLUB_TIME_ZONE = 'America/Bogota';

/**
 * Las horas de reservas y horarios se guardan como la hora de pared del club
 * etiquetada como UTC. Convierte un instante real a esa misma convención para
 * poder compararlo con ellas.
 */
export function clubNow(instant: Date = new Date(), timeZone: string = DEFAULT_CLUB_TIME_ZONE): Date {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone,
    hourCycle: 'h23',
    year: 'numeric',
    month: 'numeric',
    day: 'numeric',
    hour: 'numeric',
    minute: 'numeric',
    second: 'numeric',
  }).formatToParts(instant);

  const read = (type: Intl.DateTimeFormatPartTypes): number =>
    Number(parts.find((part) => part.type === type)?.value);

  return new Date(
    Date.UTC(
      read('year'),
      read('month') - 1,
      read('day'),
      read('hour'),
      read('minute'),
      read('second'),
      instant.getUTCMilliseconds(),
    ),
  );
}
