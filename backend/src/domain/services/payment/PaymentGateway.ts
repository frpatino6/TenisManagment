import { AuthUserDocument } from '../../../infrastructure/database/models/AuthUserModel';
import { TenantDocument } from '../../../infrastructure/database/models/TenantModel';

export interface PaymentIntent {
    reference: string;
    amount: number;
    currency: string;
    signature?: string; // Requerido por Wompi
    checkoutUrl?: string; // URL para redirigir al usuario
    publicKey?: string;
    externalId?: string;
}

export interface PaymentResult {
    success: boolean;
    reference: string;
    externalId: string;
    amount: number;
    currency: string;
    status: 'APPROVED' | 'DECLINED' | 'VOIDED' | 'ERROR';
    customerEmail?: string;
    paymentMethodType?: string;
    metadata?: any;
}

export interface PaymentGateway {
    /**
     * Initializes a payment transaction.
     * Generates necessary data for client-side checkout (signature, reference, etc.)
     */
    createPaymentIntent(
        amount: number,
        currency: string,
        user: AuthUserDocument,
        tenant: TenantDocument,
        options?: { redirectUrl?: string }
    ): Promise<PaymentIntent>;

    /**
     * Validates a transaction from a webhook or callback.
     * key can be signature or event data
     */
    validateTransaction(data: any, tenant: TenantDocument): Promise<PaymentResult>;

    /**
     * Obtiene el estado de una transacción desde el proveedor de pagos.
     *
     * @param transactionId - ID de la transacción en el proveedor.
     * @param tenant - Tenant dueño de la transacción.
     * @returns Estado normalizado de la transacción.
     */
    getTransactionStatus(
        transactionId: string,
        tenant: TenantDocument,
    ): Promise<PaymentResult>;
}

export class WebhookSignatureError extends Error {
    constructor(message: string) {
        super(message);
        this.name = 'WebhookSignatureError';
    }
}
