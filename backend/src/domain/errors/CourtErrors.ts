export interface CourtBlockConflict {
  bookingId: string;
  date: Date;
  studentName: string;
}

export class CourtNotFoundError extends Error {
  readonly httpStatus = 404;

  constructor(message = 'Cancha no encontrada') {
    super(message);
    this.name = 'CourtNotFoundError';
  }
}

export class CourtBlockNotFoundError extends Error {
  readonly httpStatus = 404;

  constructor(message = 'Bloqueo no encontrado') {
    super(message);
    this.name = 'CourtBlockNotFoundError';
  }
}

export class CourtHasFutureBookingsError extends Error {
  readonly httpStatus = 409;

  constructor(message = 'La cancha tiene reservas futuras; desactívala en su lugar') {
    super(message);
    this.name = 'CourtHasFutureBookingsError';
  }
}

export class CourtBlockConflictError extends Error {
  readonly httpStatus = 409;

  constructor(readonly conflicts: CourtBlockConflict[]) {
    super('Hay reservas dentro del rango a bloquear; reprográmalas o cancélalas primero');
    this.name = 'CourtBlockConflictError';
  }
}
