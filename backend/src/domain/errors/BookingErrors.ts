export class BookingConflictError extends Error {
  readonly httpStatus = 409;

  constructor(message = 'El horario seleccionado ya está ocupado') {
    super(message);
    this.name = 'BookingConflictError';
  }
}
