export interface PasswordSetupMailer {
  ensureUser(email: string, displayName: string): Promise<string>;
  sendPasswordSetupEmail(email: string): Promise<void>;
}

export class PasswordSetupDisabledError extends Error {
  constructor() {
    super('Firebase deshabilitado');
    this.name = 'PasswordSetupDisabledError';
  }
}

export class PasswordSetupRateLimitError extends Error {
  constructor(message = 'Demasiados envíos, intenta de nuevo en un momento') {
    super(message);
    this.name = 'PasswordSetupRateLimitError';
  }
}

export class PasswordSetupSendError extends Error {
  constructor(message = 'Firebase no pudo enviar el correo') {
    super(message);
    this.name = 'PasswordSetupSendError';
  }
}
