export class MatchError extends Error {
    constructor(message: string, public readonly status: 400 | 403 | 404 | 409) {
        super(message);
        this.name = 'MatchError';
    }
}
