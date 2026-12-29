import { Schema, model, Types } from 'mongoose';

/**
 * Configuration for tenant branding and pricing
 */
export interface TenantConfig {
  logo?: string;
  website?: string;
  address?: string;
  basePricing?: {
    individualClass?: number;
    groupClass?: number;
    courtRental?: number;
  };
  operatingHours?: {
    schedule?: Array<{
      dayOfWeek: number; // 0-6 (0 = Sunday, 6 = Saturday)
      open: string; // Format: "HH:mm"
      close: string; // Format: "HH:mm"
    }>;
    // Legacy support: keep old format for backward compatibility
    open?: string; // Format: "HH:mm" (deprecated, use schedule)
    close?: string; // Format: "HH:mm" (deprecated, use schedule)
    daysOfWeek?: number[]; // 0-6 (deprecated, use schedule)
  };
  cancellationPolicy?: {
    windowHours: number; // Hours before the start in which a student still gets a refund (default 24)
  };
  payments?: {
    enableOnlinePayments?: boolean; // Flag to enable/disable online payments
    activeProvider: 'wompi' | 'stripe';
    wompi?: {
      pubKey: string;
      eventsKey: string;
      integrityKey: string;
      isTest: boolean;
    };
    stripe?: {
      // Future Stripe config
    };
    updatedAt?: Date;
    updatedBy?: string;
    onlinePaymentsStatus?: 'ready' | 'pending_configuration' | 'disabled';
  };
}

export interface TenantOnboarding {
  steps: {
    profile: boolean;
    hours: boolean;
    courts: boolean;
    pricing: boolean;
    professors: boolean;
  };
  completedAt?: Date;
}

/**
 * Tenant document interface
 * Represents a tennis/padel center (tenant) in the multi-tenant system
 */
export interface TenantDocument {
  _id: Types.ObjectId;
  name: string;
  slug: string; // Unique URL-friendly identifier
  domain?: string; // Optional custom domain
  adminUserId: Types.ObjectId; // Reference to AuthUser (Tenant Admin)
  joinCode?: string;
  listedInDirectory: boolean;
  config?: TenantConfig;
  onboarding?: TenantOnboarding;
  isActive: boolean;
  createdAt: Date;
  updatedAt: Date;
}

const TenantConfigSchema = new Schema<TenantConfig>(
  {
    logo: { type: String },
    website: { type: String },
    address: { type: String },
    basePricing: {
      individualClass: { type: Number },
      groupClass: { type: Number },
      courtRental: { type: Number },
    },
    operatingHours: {
      schedule: [{
        dayOfWeek: { type: Number, required: true, min: 0, max: 6 },
        open: { type: String, required: true },
        close: { type: String, required: true },
      }],
      // Legacy support
      open: { type: String },
      close: { type: String },
      daysOfWeek: { type: [Number] },
    },
    cancellationPolicy: {
      windowHours: { type: Number, min: 2, max: 72 },
    },
    payments: {
      enableOnlinePayments: { type: Boolean, default: false },
      activeProvider: { type: String, enum: ['wompi', 'stripe'] },
      wompi: {
        pubKey: { type: String },
        eventsKey: { type: String },
        integrityKey: { type: String },
        isTest: { type: Boolean, default: false },
      },
      updatedAt: { type: Date },
      updatedBy: { type: String },
    },
  },
  { _id: false },
);

const TenantOnboardingSchema = new Schema<TenantOnboarding>(
  {
    steps: {
      profile: { type: Boolean, default: false },
      hours: { type: Boolean, default: false },
      courts: { type: Boolean, default: false },
      pricing: { type: Boolean, default: false },
      professors: { type: Boolean, default: false },
    },
    completedAt: { type: Date },
  },
  { _id: false },
);

const TenantSchema = new Schema<TenantDocument>(
  {
    name: { type: String, required: true, trim: true },
    slug: {
      type: String,
      required: function (this: TenantDocument) {
        // Slug is required, but will be auto-generated if not provided
        return !!this.slug;
      },
      unique: true,
      sparse: true, // Allow null/undefined for unique index
      lowercase: true,
      trim: true,
      match: /^[a-z0-9-]+$/, // Only lowercase letters, numbers, and hyphens
    },
    domain: {
      type: String,
      sparse: true,
      unique: true,
      lowercase: true,
      trim: true,
    },
    joinCode: { type: String, unique: true, sparse: true, select: false },
    adminUserId: {
      type: Schema.Types.ObjectId,
      ref: 'AuthUser',
      required: true,
      index: true,
    },
    listedInDirectory: { type: Boolean, default: true },
    config: { type: TenantConfigSchema },
    onboarding: { type: TenantOnboardingSchema },
    isActive: { type: Boolean, default: true, index: true },
  },
  { timestamps: true },
);

// Indexes
TenantSchema.index({ slug: 1 }, { unique: true });
TenantSchema.index({ domain: 1 }, { unique: true, sparse: true });
TenantSchema.index({ adminUserId: 1 });
TenantSchema.index({ isActive: 1 });

// Pre-save hook to generate slug if not provided (runs before validation)
TenantSchema.pre('validate', function (next) {
  if (!this.slug && this.name) {
    this.slug = this.name
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-+|-+$/g, '');
  }
  next();
});

export const TenantModel = model<TenantDocument>('Tenant', TenantSchema);

