import { TournamentCreateSchema } from '../../application/dtos/tournament';

const valid = {
    name: 'Copa',
    startDate: '2027-01-10T00:00:00.000',
    endDate: '2027-01-15T00:00:00.000',
    categories: [{ name: 'A', gender: 'MALE', format: 'SINGLE_ELIMINATION' }],
};

describe('TournamentCreateSchema', () => {
    it('convierte las fechas y acepta description null', () => {
        const data = TournamentCreateSchema.parse({ ...valid, description: null });

        expect(data.description).toBe('');
        expect(data.startDate).toBeInstanceOf(Date);
    });

    it.each([
        ['sin nombre', { name: '' }],
        ['fecha inválida', { startDate: 'mañana' }],
        ['sin categorías', { categories: [] }],
        ['género desconocido', { categories: [{ name: 'A', gender: 'OTRO' }] }],
    ])('rechaza %s', (_case, override) => {
        expect(TournamentCreateSchema.safeParse({ ...valid, ...override }).success).toBe(false);
    });
});
