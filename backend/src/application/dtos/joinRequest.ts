import { z } from 'zod';

export const JoinTenantParamsSchema = z.object({
    tenantId: z.string().regex(/^[a-fA-F0-9]{24}$/, 'Identificador de club inválido'),
});

export const DirectoryListingBodySchema = z
    .object({
        listedInDirectory: z.boolean(),
    })
    .strict();

export type JoinTenantParamsDto = z.infer<typeof JoinTenantParamsSchema>;
export type DirectoryListingBodyDto = z.infer<typeof DirectoryListingBodySchema>;
