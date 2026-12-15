export class BookingNotFoundError extends Error {
  readonly httpStatus = 404;

  constructor(message = 'Reserva no encontrada') {
    super(message);
    this.name = 'BookingNotFoundError';
  }
}

export class BookingForbiddenError extends Error {
  readonly httpStatus = 403;

  constructor(message = 'No autorizado para esta reserva') {
    super(message);
    this.name = 'BookingForbiddenError';
  }
}

export class BookingNotCancellableError extends Error {
  readonly httpStatus = 409;

  constructor(message: string) {
    super(message);
    this.name = 'BookingNotCancellableError';
  }
}
