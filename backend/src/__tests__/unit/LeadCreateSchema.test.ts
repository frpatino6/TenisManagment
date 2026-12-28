import { LeadCreateSchema } from '../../application/dtos/lead';

const base = { clubName: 'Club Demo', contactName: 'Ana Demo', email: 'ana@example.com' };

describe('LeadCreateSchema phone', () => {
  it.each(['+573001234567', '+57 300 123 4567', '300 123 4567'])('accepts %s', (phone) => {
    expect(LeadCreateSchema.safeParse({ ...base, phone }).success).toBe(true);
  });

  it.each(['12345', '300-123-4567', '+57 300 123 4567 89012'])('rejects %s', (phone) => {
    expect(LeadCreateSchema.safeParse({ ...base, phone }).success).toBe(false);
  });
});
