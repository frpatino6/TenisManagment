import { CalculatorLeadCreateSchema } from '../../application/dtos/calculator-lead';

const base = {
  clubName: 'Club Demo',
  email: 'ana@example.com',
  monthlyLoss: 1000,
  tarifa: 35000,
  cancelacionesSemanales: 5,
  horasGestionManual: 8,
};

describe('CalculatorLeadCreateSchema', () => {
  it('accepts a lead with or without the number of courts', () => {
    expect(CalculatorLeadCreateSchema.safeParse(base).success).toBe(true);
    expect(CalculatorLeadCreateSchema.safeParse({ ...base, canchas: 4 }).success).toBe(true);
  });

  it('still rejects an invalid number of courts', () => {
    expect(CalculatorLeadCreateSchema.safeParse({ ...base, canchas: 0 }).success).toBe(false);
  });
});
