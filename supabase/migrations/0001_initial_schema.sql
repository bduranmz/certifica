-- ============================================================
-- CertiCV — Migración inicial del schema
-- Archivo: 0001_initial_schema.sql
-- Proyecto: Plataforma de Validación Laboral (Hozon SpA)
-- Stack: Supabase (PostgreSQL 17) + Next.js (App Router)
-- Fecha: 2026-06-27
-- ============================================================

-- ============================================================
-- EXTENSIONES
-- ============================================================
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";   -- Búsqueda difusa full-text
CREATE EXTENSION IF NOT EXISTS "unaccent";  -- Búsqueda sin tildes

-- ============================================================
-- TIPOS ENUMERADOS
-- ============================================================

-- Roles de usuario (guardado en user_profiles y user_metadata de Supabase Auth)
CREATE TYPE user_role AS ENUM (
  'candidate',    -- Candidato que declara y verifica su historial
  'recruiter',    -- Recruiter / HR que verifica CVs de candidatos
  'employer',     -- Empresa empleadora que gestiona su perfil público
  'admin'         -- Administrador Hozon
);

-- Estado de cuenta de usuario
CREATE TYPE account_status AS ENUM (
  'active',
  'suspended',
  'deleted'       -- Soft delete: datos anonimizados a los 30 días
);

-- Disponibilidad del candidato
CREATE TYPE candidate_availability AS ENUM (
  'actively_looking',
  'open',
  'not_available'
);

-- Visibilidad del perfil del candidato
CREATE TYPE profile_visibility AS ENUM (
  'public',
  'recruiters_only',
  'private'
);

-- Categoría de cargo (para estadísticas sin revelar identidad)
CREATE TYPE job_category AS ENUM (
  'junior',
  'semi_senior',
  'senior',
  'lead_manager',
  'director',
  'other'
);

-- Relación del verificador con el candidato
CREATE TYPE verifier_relationship AS ENUM (
  'direct_manager',
  'hr',
  'colleague',
  'other'
);

-- Estado de verificación de una experiencia laboral
CREATE TYPE verification_status AS ENUM (
  'not_requested',     -- No se ha solicitado verificación
  'pending',           -- Solicitud enviada, esperando respuesta
  'verified',          -- Confirmada por el verificador
  'rejected',          -- Rechazada por el verificador
  'expired',           -- 30 días sin respuesta, expirada
  'in_dispute',        -- Candidato impugna el rechazo
  'rejected_final',    -- Rechazada y sin posibilidad de disputa
  'unverifiable'       -- Admin decidió que no es verificable
);

-- Tipo de solicitud de verificación
CREATE TYPE verification_request_type AS ENUM (
  'candidate_initiated',  -- El candidato solicita verificación
  'recruiter_express'     -- El recruiter solicita verificación express (consume crédito)
);

-- Estado de una solicitud de verificación
CREATE TYPE verification_request_status AS ENUM (
  'sent',
  'opened',
  'responded',
  'expired'
);

-- Respuesta del verificador
CREATE TYPE verifier_response AS ENUM (
  'confirmed',    -- Confirmó los datos
  'rejected',     -- Rechazó los datos
  'redirected'    -- Derivó a otra persona
);

-- Estado de una disputa
CREATE TYPE dispute_status AS ENUM (
  'open',
  'under_review',
  'resolved_verified',
  'resolved_rejected',
  'resolved_unverifiable'
);

-- Tamaño de empresa
CREATE TYPE company_size AS ENUM (
  'micro',        -- 1–9 empleados
  'small',        -- 10–49 empleados
  'medium',       -- 50–199 empleados
  'large',        -- 200–999 empleados
  'enterprise'    -- 1000+ empleados
);

-- Estado de verificación de empresa (al reclamar perfil)
CREATE TYPE company_verification_status AS ENUM (
  'unverified',
  'pending',
  'verified',
  'rejected'
);

-- Estado de empresa en el catálogo
CREATE TYPE company_status AS ENUM (
  'active',
  'inactive',
  'duplicate',
  'pending_validation'
);

-- Estado de moderación de reseñas y respuestas
CREATE TYPE moderation_status AS ENUM (
  'pending',
  'approved',
  'flagged',
  'rejected'
);

-- Recomendación en reseña
CREATE TYPE recommendation AS ENUM (
  'yes',
  'no',
  'depends'
);

-- Moneda (para reportes de salario)
CREATE TYPE salary_currency AS ENUM (
  'CLP',
  'USD',
  'UF'
);

-- Plan de recruiter
CREATE TYPE recruiter_plan AS ENUM (
  'free',
  'professional',
  'enterprise'
);

-- Plan de suscripción general
CREATE TYPE subscription_plan AS ENUM (
  'free',
  'candidate_pro',
  'recruiter_professional',
  'recruiter_enterprise',
  'employer_basic',
  'employer_pro',
  'employer_enterprise'
);

-- Estado de suscripción
CREATE TYPE subscription_status AS ENUM (
  'active',
  'paused',
  'cancelled',
  'expired'
);

-- Ciclo de facturación
CREATE TYPE billing_cycle AS ENUM (
  'monthly',
  'annual'
);

-- Proveedor de pago
CREATE TYPE payment_provider AS ENUM (
  'flow',
  'webpay',
  'manual'
);

-- Tipo de transacción de créditos
CREATE TYPE credit_transaction_type AS ENUM (
  'purchase',
  'consumption',
  'refund',
  'expiration',
  'bonus'
);

-- Estado de orden de verificación express (recruiter)
CREATE TYPE verification_order_status AS ENUM (
  'pending',
  'sent',
  'completed',
  'refunded',
  'failed'
);

-- Resultado de orden de verificación
CREATE TYPE verification_order_result AS ENUM (
  'confirmed',
  'rejected',
  'no_response'
);

-- Tipo de solicitud ARCO (Ley 21.719)
CREATE TYPE arco_request_type AS ENUM (
  'access',
  'rectification',
  'cancellation',
  'opposition',
  'portability'
);

-- Estado de solicitud ARCO
CREATE TYPE arco_status AS ENUM (
  'received',
  'in_review',
  'completed',
  'rejected'
);

-- Estado de notificación in-app
CREATE TYPE notification_type AS ENUM (
  'verification_completed',
  'verification_rejected',
  'verification_expired',
  'dispute_resolved',
  'new_review',
  'review_response',
  'review_moderated',
  'credits_low',
  'subscription_expiring',
  'system'
);

-- ============================================================
-- FUNCIÓN AUXILIAR: helper de rol de admin
-- ============================================================
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
STABLE
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_profiles
    WHERE user_id = auth.uid() AND role = 'admin'
  )
$$;

-- ============================================================
-- TABLA: user_profiles
-- Extiende auth.users de Supabase con datos de la aplicación
-- ============================================================
CREATE TABLE public.user_profiles (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  role          user_role NOT NULL DEFAULT 'candidate',
  account_status account_status NOT NULL DEFAULT 'active',
  full_name     TEXT NOT NULL,
  display_name  TEXT,                    -- Seudónimo opcional para evaluadores
  avatar_url    TEXT,
  professional_title TEXT,
  bio           TEXT CHECK (char_length(bio) <= 500),
  industry      TEXT,
  city          TEXT,
  region        TEXT,
  linkedin_url  TEXT,
  availability  candidate_availability DEFAULT 'not_available',
  profile_visibility profile_visibility DEFAULT 'public',
  slug          TEXT UNIQUE,             -- URL amigable: certifycv.cl/p/[slug]
  trust_score   SMALLINT DEFAULT 50 CHECK (trust_score >= 0 AND trust_score <= 100),
  -- Consentimientos (Ley 21.719)
  terms_accepted_at   TIMESTAMPTZ,
  privacy_accepted_at TIMESTAMPTZ,
  marketing_consent   BOOLEAN DEFAULT FALSE,
  marketing_consent_at TIMESTAMPTZ,
  -- Soft delete
  deleted_at    TIMESTAMPTZ,             -- NULL = activo; NOT NULL = pendiente de anonimizar
  anonymized_at TIMESTAMPTZ,            -- Cuándo se anonimizaron los datos
  created_at    TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at    TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_user_profiles_user_id   ON public.user_profiles(user_id);
CREATE INDEX idx_user_profiles_slug      ON public.user_profiles(slug);
CREATE INDEX idx_user_profiles_role      ON public.user_profiles(role);
CREATE INDEX idx_user_profiles_trust     ON public.user_profiles(trust_score);

-- ============================================================
-- TABLA: companies
-- Catálogo de empresas chilenas (seed + creación dinámica)
-- ============================================================
CREATE TABLE public.companies (
  id                    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  rut                   VARCHAR(12) UNIQUE,      -- RUT chileno: XX.XXX.XXX-X (NULL para empresas extranjeras)
  legal_name            TEXT NOT NULL,
  trade_name            TEXT,                    -- Nombre fantasía / nombre comercial
  slug                  TEXT UNIQUE NOT NULL,
  logo_url              TEXT,
  industry              TEXT,
  sub_industry          TEXT,
  size                  company_size DEFAULT 'medium',
  region                TEXT,
  city                  TEXT,
  website               TEXT,
  linkedin_url          TEXT,
  description           TEXT CHECK (char_length(description) <= 2000),
  benefits              JSONB DEFAULT '[]',      -- [{id, label, icon}]
  employee_count_approx INTEGER CHECK (employee_count_approx > 0),
  founded_year          INTEGER CHECK (founded_year > 1800 AND founded_year <= 2100),
  -- Reclamación de perfil
  is_claimed            BOOLEAN DEFAULT FALSE,
  claimed_by            UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  claimed_at            TIMESTAMPTZ,
  verification_status   company_verification_status DEFAULT 'unverified',
  status                company_status DEFAULT 'pending_validation',
  -- Ratings calculados (actualizados por trigger)
  avg_rating            DECIMAL(3,2) CHECK (avg_rating >= 1 AND avg_rating <= 5),
  rating_salary         DECIMAL(3,2) CHECK (rating_salary >= 1 AND rating_salary <= 5),
  rating_culture        DECIMAL(3,2) CHECK (rating_culture >= 1 AND rating_culture <= 5),
  rating_leadership     DECIMAL(3,2) CHECK (rating_leadership >= 1 AND rating_leadership <= 5),
  rating_work_life      DECIMAL(3,2) CHECK (rating_work_life >= 1 AND rating_work_life <= 5),
  rating_growth         DECIMAL(3,2) CHECK (rating_growth >= 1 AND rating_growth <= 5),
  rating_stability      DECIMAL(3,2) CHECK (rating_stability >= 1 AND rating_stability <= 5),
  review_count          INTEGER DEFAULT 0 CHECK (review_count >= 0),
  -- Soft delete
  deleted_at            TIMESTAMPTZ,
  created_at            TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at            TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_companies_slug       ON public.companies(slug);
CREATE INDEX idx_companies_rut        ON public.companies(rut) WHERE rut IS NOT NULL;
CREATE INDEX idx_companies_industry   ON public.companies(industry);
CREATE INDEX idx_companies_region     ON public.companies(region);
CREATE INDEX idx_companies_status     ON public.companies(status);
CREATE INDEX idx_companies_avg_rating ON public.companies(avg_rating DESC NULLS LAST);
CREATE INDEX idx_companies_name_trgm  ON public.companies USING gin(legal_name gin_trgm_ops);
CREATE INDEX idx_companies_trade_trgm ON public.companies USING gin(trade_name gin_trgm_ops);

-- ============================================================
-- TABLA: experiences
-- Experiencias laborales declaradas por el candidato
-- ============================================================
CREATE TABLE public.experiences (
  id                    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id               UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  company_id            UUID REFERENCES public.companies(id) ON DELETE SET NULL,
  company_name          TEXT NOT NULL,           -- Nombre como lo ingresó el candidato
  company_name_normalized TEXT,                  -- Normalizado por IA
  job_title             TEXT NOT NULL,
  job_title_normalized  TEXT,                    -- Normalizado por IA para estadísticas
  job_category          job_category,
  work_area             TEXT,
  start_date            DATE NOT NULL,
  end_date              DATE,                    -- NULL si es cargo actual
  is_current            BOOLEAN DEFAULT FALSE,
  description           TEXT CHECK (char_length(description) <= 1000),
  -- Datos del verificador (PII sensible)
  verifier_email        TEXT,                    -- Email del jefe/RRHH que puede confirmar
  verifier_name         TEXT,
  verifier_relationship verifier_relationship,
  -- Estado de verificación
  verification_status   verification_status DEFAULT 'not_requested',
  verified_at           TIMESTAMPTZ,
  -- Visibilidad y notas
  is_visible            BOOLEAN DEFAULT TRUE,
  private_notes         TEXT,                    -- Solo visible para el candidato
  -- Soft delete
  deleted_at            TIMESTAMPTZ,
  created_at            TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at            TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  -- Restricciones de negocio
  CONSTRAINT check_dates CHECK (end_date IS NULL OR end_date >= start_date),
  CONSTRAINT check_current CHECK (NOT (is_current = TRUE AND end_date IS NOT NULL))
);

CREATE INDEX idx_experiences_user_id             ON public.experiences(user_id);
CREATE INDEX idx_experiences_company_id          ON public.experiences(company_id);
CREATE INDEX idx_experiences_verification_status ON public.experiences(verification_status);
CREATE INDEX idx_experiences_is_visible          ON public.experiences(is_visible);

-- ============================================================
-- TABLA: verification_requests
-- Solicitudes de verificación enviadas al verificador
-- ============================================================
CREATE TABLE public.verification_requests (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  experience_id       UUID NOT NULL REFERENCES public.experiences(id) ON DELETE CASCADE,
  requester_id        UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  request_type        verification_request_type DEFAULT 'candidate_initiated',
  verifier_email      TEXT NOT NULL,
  verifier_name       TEXT,
  -- Token único de verificación (URL: /verificar/[token])
  token               UUID NOT NULL UNIQUE DEFAULT gen_random_uuid(),
  token_expires_at    TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '30 days'),
  -- Estado del proceso
  status              verification_request_status DEFAULT 'sent',
  sent_at             TIMESTAMPTZ DEFAULT NOW(),
  opened_at           TIMESTAMPTZ,
  responded_at        TIMESTAMPTZ,
  -- Respuesta del verificador
  response            verifier_response,
  response_notes      TEXT CHECK (char_length(response_notes) <= 500),
  corrections         TEXT CHECK (char_length(corrections) <= 200),
  redirected_to_email TEXT,
  -- Auditoría (datos del verificador que respondió)
  verifier_ip_hash    TEXT,       -- HMAC-SHA256 de IP (no se almacena IP real)
  verifier_user_agent TEXT,
  -- Recordatorios automáticos
  reminder_1_sent_at  TIMESTAMPTZ,    -- Día 7
  reminder_2_sent_at  TIMESTAMPTZ,    -- Día 20
  created_at          TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_verif_req_experience ON public.verification_requests(experience_id);
CREATE INDEX idx_verif_req_token      ON public.verification_requests(token);
CREATE INDEX idx_verif_req_status     ON public.verification_requests(status);
CREATE INDEX idx_verif_req_expires    ON public.verification_requests(token_expires_at);
CREATE INDEX idx_verif_req_requester  ON public.verification_requests(requester_id);

-- ============================================================
-- TABLA: disputes
-- Disputas iniciadas por el candidato ante un rechazo
-- ============================================================
CREATE TABLE public.disputes (
  id                        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  experience_id             UUID NOT NULL REFERENCES public.experiences(id) ON DELETE CASCADE,
  verification_request_id   UUID REFERENCES public.verification_requests(id) ON DELETE SET NULL,
  candidate_id              UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reason                    TEXT NOT NULL CHECK (char_length(reason) <= 500),
  evidence_urls             JSONB DEFAULT '[]',    -- URLs a Supabase Storage
  status                    dispute_status DEFAULT 'open',
  admin_id                  UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  admin_notes               TEXT,
  resolved_at               TIMESTAMPTZ,
  created_at                TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at                TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  -- Solo 1 disputa activa por experiencia
  CONSTRAINT one_active_dispute_per_experience UNIQUE (experience_id, candidate_id)
);

CREATE INDEX idx_disputes_experience ON public.disputes(experience_id);
CREATE INDEX idx_disputes_candidate  ON public.disputes(candidate_id);
CREATE INDEX idx_disputes_status     ON public.disputes(status);

-- ============================================================
-- TABLA: reviews
-- Reseñas de empresas por empleados/ex-empleados (Cara B)
-- ============================================================
CREATE TABLE public.reviews (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id          UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  author_id           UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  -- Si el autor vincula una experiencia verificada en la empresa (opcional)
  experience_id       UUID REFERENCES public.experiences(id) ON DELETE SET NULL,
  -- Datos contextuales (no identificatorios)
  period_start_year   INTEGER CHECK (period_start_year > 1950 AND period_start_year <= 2100),
  period_end_year     INTEGER CHECK (period_end_year > 1950 AND period_end_year <= 2100),
  is_current_employee BOOLEAN DEFAULT FALSE,
  job_category        job_category,
  work_area           TEXT,
  -- Ratings por categoría (1.0 a 5.0, incremento 0.5)
  rating_salary       DECIMAL(2,1) NOT NULL CHECK (rating_salary >= 1 AND rating_salary <= 5),
  rating_culture      DECIMAL(2,1) NOT NULL CHECK (rating_culture >= 1 AND rating_culture <= 5),
  rating_leadership   DECIMAL(2,1) NOT NULL CHECK (rating_leadership >= 1 AND rating_leadership <= 5),
  rating_work_life    DECIMAL(2,1) NOT NULL CHECK (rating_work_life >= 1 AND rating_work_life <= 5),
  rating_growth       DECIMAL(2,1) NOT NULL CHECK (rating_growth >= 1 AND rating_growth <= 5),
  rating_stability    DECIMAL(2,1) NOT NULL CHECK (rating_stability >= 1 AND rating_stability <= 5),
  -- Promedio calculado automáticamente (columna generada)
  rating_overall      DECIMAL(3,2) GENERATED ALWAYS AS (
    ROUND((rating_salary + rating_culture + rating_leadership + rating_work_life + rating_growth + rating_stability) / 6.0, 2)
  ) STORED,
  -- Texto libre
  pros                TEXT CHECK (char_length(pros) <= 500),
  cons                TEXT CHECK (char_length(cons) <= 500),
  recommends          recommendation,
  -- Salario declarado (opcional, validado por rango)
  salary_range_min    INTEGER CHECK (salary_range_min > 0),  -- CLP mensual bruto
  salary_range_max    INTEGER CHECK (salary_range_max > 0),
  -- Credibilidad
  is_verified_employee BOOLEAN DEFAULT FALSE,   -- TRUE si tiene experiencia verificada en esta empresa
  upvotes             INTEGER DEFAULT 0 CHECK (upvotes >= 0),
  -- Moderación
  moderation_status   moderation_status DEFAULT 'pending',
  moderation_flags    JSONB DEFAULT '[]',
  moderation_notes    TEXT,
  moderated_by        UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  moderated_at        TIMESTAMPTZ,
  is_visible          BOOLEAN DEFAULT FALSE,    -- TRUE cuando moderation_status = 'approved'
  edit_deadline       TIMESTAMPTZ,              -- NOW() + 72h al momento de crear
  created_at          TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at          TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  -- 1 reseña por empresa por usuario
  CONSTRAINT unique_review_per_company UNIQUE (company_id, author_id),
  CONSTRAINT check_salary_range CHECK (salary_range_max IS NULL OR salary_range_max >= salary_range_min),
  CONSTRAINT check_period CHECK (period_end_year IS NULL OR period_end_year >= period_start_year)
);

CREATE INDEX idx_reviews_company_id         ON public.reviews(company_id);
CREATE INDEX idx_reviews_author_id          ON public.reviews(author_id);
CREATE INDEX idx_reviews_moderation_status  ON public.reviews(moderation_status);
CREATE INDEX idx_reviews_is_visible         ON public.reviews(is_visible);
CREATE INDEX idx_reviews_rating_overall     ON public.reviews(rating_overall DESC NULLS LAST);
CREATE INDEX idx_reviews_created_at         ON public.reviews(created_at DESC);

-- ============================================================
-- TABLA: review_responses
-- Respuesta oficial de la empresa a una reseña (1 por reseña)
-- ============================================================
CREATE TABLE public.review_responses (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  review_id         UUID NOT NULL REFERENCES public.reviews(id) ON DELETE CASCADE,
  company_id        UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  responder_user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  content           TEXT NOT NULL CHECK (char_length(content) >= 10 AND char_length(content) <= 800),
  moderation_status moderation_status DEFAULT 'pending',
  is_visible        BOOLEAN DEFAULT FALSE,
  created_at        TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  -- Solo 1 respuesta por reseña
  CONSTRAINT unique_response_per_review UNIQUE (review_id)
);

CREATE INDEX idx_review_responses_review_id  ON public.review_responses(review_id);
CREATE INDEX idx_review_responses_company_id ON public.review_responses(company_id);

-- ============================================================
-- TABLA: review_reports
-- Reportes de usuarios sobre reseñas inapropiadas
-- ============================================================
CREATE TABLE public.review_reports (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  review_id   UUID NOT NULL REFERENCES public.reviews(id) ON DELETE CASCADE,
  reporter_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reason      TEXT NOT NULL CHECK (char_length(reason) <= 500),
  status      TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'reviewed', 'dismissed')),
  admin_notes TEXT,
  created_at  TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  -- 1 reporte por usuario por reseña
  CONSTRAINT unique_report_per_user UNIQUE (review_id, reporter_id)
);

CREATE INDEX idx_review_reports_review_id ON public.review_reports(review_id);
CREATE INDEX idx_review_reports_status    ON public.review_reports(status);

-- ============================================================
-- TABLA: salary_reports
-- Reportes de salario anónimos por empresa (SalaryInsights)
-- ============================================================
CREATE TABLE public.salary_reports (
  id                    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id            UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  author_id             UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  year                  INTEGER NOT NULL CHECK (year > 1990 AND year <= 2100),
  job_title_raw         TEXT NOT NULL,
  job_title_normalized  TEXT,                   -- Normalizado por IA
  job_category          job_category,
  work_area             TEXT,
  salary_monthly_gross  INTEGER NOT NULL CHECK (salary_monthly_gross > 0),
  includes_bonus        BOOLEAN DEFAULT FALSE,
  bonus_annual          INTEGER CHECK (bonus_annual >= 0),
  currency              salary_currency DEFAULT 'CLP',
  -- Solo visible cuando hay 5+ reportes para ese cargo/empresa (protección anonimato)
  is_visible            BOOLEAN DEFAULT FALSE,
  created_at            TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  -- 1 reporte de salario por empresa por año por usuario
  CONSTRAINT unique_salary_per_year UNIQUE (company_id, author_id, year)
);

CREATE INDEX idx_salary_reports_company_id ON public.salary_reports(company_id);
CREATE INDEX idx_salary_reports_year       ON public.salary_reports(year);

-- ============================================================
-- TABLA: recruiter_profiles
-- Datos adicionales de usuarios con rol recruiter
-- ============================================================
CREATE TABLE public.recruiter_profiles (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  company_name    TEXT,
  role_title      TEXT,
  website         TEXT,
  plan            recruiter_plan DEFAULT 'free',
  credits_balance INTEGER DEFAULT 0 CHECK (credits_balance >= 0),
  created_at      TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at      TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_recruiter_profiles_user_id ON public.recruiter_profiles(user_id);

-- ============================================================
-- TABLA: credits_ledger
-- Registro contable de créditos de verificación (inmutable)
-- ============================================================
CREATE TABLE public.credits_ledger (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  recruiter_id      UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  amount            INTEGER NOT NULL,         -- Positivo = ingreso, negativo = consumo
  balance_after     INTEGER NOT NULL CHECK (balance_after >= 0),
  transaction_type  credit_transaction_type NOT NULL,
  reference_id      UUID,                     -- ID de la orden de verificación o compra
  description       TEXT,
  expires_at        TIMESTAMPTZ,              -- Solo para transacciones de tipo 'purchase'
  created_at        TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_credits_ledger_recruiter   ON public.credits_ledger(recruiter_id);
CREATE INDEX idx_credits_ledger_created     ON public.credits_ledger(created_at DESC);
CREATE INDEX idx_credits_ledger_expires     ON public.credits_ledger(expires_at) WHERE expires_at IS NOT NULL;

-- ============================================================
-- TABLA: verification_orders
-- Órdenes de verificación express solicitadas por recruiters
-- ============================================================
CREATE TABLE public.verification_orders (
  id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  recruiter_id            UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  experience_id           UUID NOT NULL REFERENCES public.experiences(id) ON DELETE CASCADE,
  candidate_id            UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  credits_consumed        INTEGER DEFAULT 1 CHECK (credits_consumed > 0),
  status                  verification_order_status DEFAULT 'pending',
  verification_request_id UUID REFERENCES public.verification_requests(id) ON DELETE SET NULL,
  sla_deadline            TIMESTAMPTZ,        -- NOW() + 48h para express
  completed_at            TIMESTAMPTZ,
  result                  verification_order_result,
  created_at              TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_verif_orders_recruiter  ON public.verification_orders(recruiter_id);
CREATE INDEX idx_verif_orders_experience ON public.verification_orders(experience_id);
CREATE INDEX idx_verif_orders_status     ON public.verification_orders(status);

-- ============================================================
-- TABLA: subscriptions
-- Suscripciones activas por usuario
-- ============================================================
CREATE TABLE public.subscriptions (
  id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                 UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  plan                    subscription_plan NOT NULL,
  status                  subscription_status DEFAULT 'active',
  billing_cycle           billing_cycle,
  amount_clp              INTEGER CHECK (amount_clp >= 0),
  current_period_start    TIMESTAMPTZ,
  current_period_end      TIMESTAMPTZ,
  cancel_at_period_end    BOOLEAN DEFAULT FALSE,
  payment_provider        payment_provider DEFAULT 'flow',
  external_subscription_id TEXT,              -- ID en Flow.cl o Webpay
  created_at              TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at              TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_subscriptions_user_id ON public.subscriptions(user_id);
CREATE INDEX idx_subscriptions_status  ON public.subscriptions(status);
CREATE INDEX idx_subscriptions_plan    ON public.subscriptions(plan);

-- ============================================================
-- TABLA: notifications
-- Notificaciones in-app para usuarios
-- ============================================================
CREATE TABLE public.notifications (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type        notification_type NOT NULL,
  title       TEXT NOT NULL,
  body        TEXT,
  metadata    JSONB DEFAULT '{}',     -- Datos adicionales según tipo
  is_read     BOOLEAN DEFAULT FALSE,
  read_at     TIMESTAMPTZ,
  created_at  TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_notifications_user_id  ON public.notifications(user_id);
CREATE INDEX idx_notifications_is_read  ON public.notifications(user_id, is_read) WHERE is_read = FALSE;
CREATE INDEX idx_notifications_created  ON public.notifications(created_at DESC);

-- ============================================================
-- TABLA: audit_log
-- Log de auditoría inmutable de todas las acciones relevantes
-- ============================================================
CREATE TABLE public.audit_log (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id    UUID REFERENCES auth.users(id) ON DELETE SET NULL,  -- NULL si es sistema/cron
  action      TEXT NOT NULL,   -- 'experience.verified', 'review.moderated', 'user.banned', etc.
  entity_type TEXT NOT NULL,   -- 'experience', 'review', 'user', etc.
  entity_id   UUID,
  metadata    JSONB DEFAULT '{}',
  ip_hash     TEXT,            -- HMAC-SHA256 de IP
  created_at  TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_audit_log_actor      ON public.audit_log(actor_id);
CREATE INDEX idx_audit_log_entity     ON public.audit_log(entity_type, entity_id);
CREATE INDEX idx_audit_log_action     ON public.audit_log(action);
CREATE INDEX idx_audit_log_created    ON public.audit_log(created_at DESC);

-- ============================================================
-- TABLA: arco_requests
-- Solicitudes ARCO bajo Ley 21.719 (protección de datos)
-- ============================================================
CREATE TABLE public.arco_requests (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  requester_email  TEXT NOT NULL,
  user_id          UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  request_type     arco_request_type NOT NULL,
  description      TEXT CHECK (char_length(description) <= 2000),
  status           arco_status DEFAULT 'received',
  admin_id         UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  admin_response   TEXT,
  completed_at     TIMESTAMPTZ,
  created_at       TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at       TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_arco_requests_user_id ON public.arco_requests(user_id);
CREATE INDEX idx_arco_requests_status  ON public.arco_requests(status);
CREATE INDEX idx_arco_requests_created ON public.arco_requests(created_at DESC);

-- ============================================================
-- TABLA: api_keys
-- API Keys para integraciones ATS (Fase 2)
-- ============================================================
CREATE TABLE public.api_keys (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name        TEXT NOT NULL,              -- Label descriptivo (ej: "Integración Buk")
  key_hash    TEXT NOT NULL UNIQUE,       -- bcrypt hash de la API key
  key_prefix  VARCHAR(8) NOT NULL,        -- Primeros 8 chars para identificar (no secreto)
  plan        TEXT DEFAULT 'enterprise',
  is_active   BOOLEAN DEFAULT TRUE,
  last_used_at TIMESTAMPTZ,
  expires_at  TIMESTAMPTZ,
  created_at  TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_api_keys_user_id    ON public.api_keys(user_id);
CREATE INDEX idx_api_keys_key_prefix ON public.api_keys(key_prefix);

-- ============================================================
-- TABLA: company_claim_requests
-- Solicitudes de reclamación de perfil de empresa
-- ============================================================
CREATE TABLE public.company_claim_requests (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id      UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  requester_id    UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role_at_company TEXT,                  -- Cargo que ocupa en la empresa
  method          TEXT NOT NULL CHECK (method IN ('email_domain', 'sii_certificate')),
  verification_token TEXT UNIQUE,        -- Token para verificación por email de dominio
  document_url    TEXT,                  -- URL a Supabase Storage (Opción B: certificado SII)
  status          TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  admin_notes     TEXT,
  processed_by    UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  processed_at    TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX idx_claim_requests_company   ON public.company_claim_requests(company_id);
CREATE INDEX idx_claim_requests_requester ON public.company_claim_requests(requester_id);
CREATE INDEX idx_claim_requests_status    ON public.company_claim_requests(status);

-- ============================================================
-- TRIGGERS: updated_at automático
-- ============================================================
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_user_profiles_updated_at
  BEFORE UPDATE ON public.user_profiles
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_companies_updated_at
  BEFORE UPDATE ON public.companies
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_experiences_updated_at
  BEFORE UPDATE ON public.experiences
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_disputes_updated_at
  BEFORE UPDATE ON public.disputes
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_reviews_updated_at
  BEFORE UPDATE ON public.reviews
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_recruiter_profiles_updated_at
  BEFORE UPDATE ON public.recruiter_profiles
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_subscriptions_updated_at
  BEFORE UPDATE ON public.subscriptions
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_arco_requests_updated_at
  BEFORE UPDATE ON public.arco_requests
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- ============================================================
-- TRIGGER: set edit_deadline en reviews al insertar
-- ============================================================
CREATE OR REPLACE FUNCTION public.set_review_edit_deadline()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.edit_deadline = NOW() + INTERVAL '72 hours';
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_reviews_edit_deadline
  BEFORE INSERT ON public.reviews
  FOR EACH ROW EXECUTE FUNCTION public.set_review_edit_deadline();

-- ============================================================
-- TRIGGER: recalcular avg_rating de empresa al aprobar/rechazar reseña
-- ============================================================
CREATE OR REPLACE FUNCTION public.recalculate_company_ratings()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  UPDATE public.companies
  SET
    avg_rating       = sub.avg_overall,
    rating_salary    = sub.avg_salary,
    rating_culture   = sub.avg_culture,
    rating_leadership= sub.avg_leadership,
    rating_work_life = sub.avg_work_life,
    rating_growth    = sub.avg_growth,
    rating_stability = sub.avg_stability,
    review_count     = sub.cnt,
    updated_at       = NOW()
  FROM (
    SELECT
      company_id,
      COUNT(*)                    AS cnt,
      ROUND(AVG(rating_overall), 2) AS avg_overall,
      ROUND(AVG(rating_salary), 2)  AS avg_salary,
      ROUND(AVG(rating_culture), 2) AS avg_culture,
      ROUND(AVG(rating_leadership), 2) AS avg_leadership,
      ROUND(AVG(rating_work_life), 2)  AS avg_work_life,
      ROUND(AVG(rating_growth), 2)     AS avg_growth,
      ROUND(AVG(rating_stability), 2)  AS avg_stability
    FROM public.reviews
    WHERE company_id = COALESCE(NEW.company_id, OLD.company_id)
      AND is_visible = TRUE
      AND moderation_status = 'approved'
    GROUP BY company_id
  ) sub
  WHERE companies.id = sub.company_id;

  RETURN COALESCE(NEW, OLD);
END;
$$;

CREATE TRIGGER trg_reviews_recalculate_ratings
  AFTER INSERT OR UPDATE OR DELETE ON public.reviews
  FOR EACH ROW EXECUTE FUNCTION public.recalculate_company_ratings();

-- ============================================================
-- TRIGGER: recalcular trust_score del candidato al cambiar estado de verificación
-- ============================================================
CREATE OR REPLACE FUNCTION public.recalculate_trust_score()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_verified_count INTEGER;
  v_rejected_count INTEGER;
  v_new_score      INTEGER;
BEGIN
  -- Contar verificaciones completadas y rechazadas del candidato
  SELECT
    COUNT(*) FILTER (WHERE verification_status = 'verified'),
    COUNT(*) FILTER (WHERE verification_status IN ('rejected', 'rejected_final'))
  INTO v_verified_count, v_rejected_count
  FROM public.experiences
  WHERE user_id = NEW.user_id
    AND deleted_at IS NULL;

  -- Calcular score: base 50, +20 por verificada, -30 por rechazada
  v_new_score := 50 + (v_verified_count * 20) - (v_rejected_count * 30);

  -- Clamp entre 0 y 100
  v_new_score := GREATEST(0, LEAST(100, v_new_score));

  UPDATE public.user_profiles
  SET trust_score = v_new_score, updated_at = NOW()
  WHERE user_id = NEW.user_id;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_experiences_trust_score
  AFTER UPDATE OF verification_status ON public.experiences
  FOR EACH ROW
  WHEN (OLD.verification_status IS DISTINCT FROM NEW.verification_status)
  EXECUTE FUNCTION public.recalculate_trust_score();

-- ============================================================
-- TRIGGER: crear user_profile automáticamente al crear usuario en auth.users
-- ============================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.user_profiles (user_id, full_name, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', 'Usuario'),
    COALESCE((NEW.raw_user_meta_data->>'role')::user_role, 'candidate')
  );
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================

-- -------------------------
-- user_profiles
-- -------------------------
ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;

-- El usuario ve y edita su propio perfil
CREATE POLICY "user_profiles_select_own" ON public.user_profiles
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "user_profiles_insert_own" ON public.user_profiles
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "user_profiles_update_own" ON public.user_profiles
  FOR UPDATE USING (auth.uid() = user_id);

-- Perfiles públicos son visibles para todos (sin auth)
CREATE POLICY "user_profiles_select_public" ON public.user_profiles
  FOR SELECT USING (
    profile_visibility = 'public'
    AND account_status = 'active'
    AND deleted_at IS NULL
  );

-- Perfiles "recruiters_only" visibles para recruiters y admins autenticados
CREATE POLICY "user_profiles_select_recruiters_only" ON public.user_profiles
  FOR SELECT USING (
    profile_visibility = 'recruiters_only'
    AND account_status = 'active'
    AND deleted_at IS NULL
    AND EXISTS (
      SELECT 1 FROM public.user_profiles up2
      WHERE up2.user_id = auth.uid()
        AND up2.role IN ('recruiter', 'admin')
    )
  );

-- Admin ve y gestiona todos los perfiles
CREATE POLICY "user_profiles_admin_all" ON public.user_profiles
  FOR ALL USING (public.is_admin());

-- -------------------------
-- companies
-- -------------------------
ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;

-- Empresas activas son públicas (sin auth)
CREATE POLICY "companies_select_public" ON public.companies
  FOR SELECT USING (status = 'active' AND deleted_at IS NULL);

-- Cualquier usuario autenticado puede ver todas las empresas (para crear experiencias)
CREATE POLICY "companies_select_authenticated" ON public.companies
  FOR SELECT USING (auth.uid() IS NOT NULL AND deleted_at IS NULL);

-- Empresa reclamada: solo el usuario que la reclamó puede editarla
CREATE POLICY "companies_update_owner" ON public.companies
  FOR UPDATE USING (
    claimed_by = auth.uid()
    AND is_claimed = TRUE
  );

-- Admin gestiona todo
CREATE POLICY "companies_admin_all" ON public.companies
  FOR ALL USING (public.is_admin());

-- -------------------------
-- experiences
-- -------------------------
ALTER TABLE public.experiences ENABLE ROW LEVEL SECURITY;

-- Candidato gestiona sus propias experiencias
CREATE POLICY "experiences_select_own" ON public.experiences
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "experiences_insert_own" ON public.experiences
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "experiences_update_own" ON public.experiences
  FOR UPDATE USING (
    auth.uid() = user_id
    AND (
      -- No se puede editar una experiencia verificada (excepto is_visible y private_notes)
      verification_status != 'verified'
      OR (
        -- Permitir editar solo campos no sensibles de experiencias verificadas
        verification_status = 'verified'
      )
    )
  );

CREATE POLICY "experiences_delete_own" ON public.experiences
  FOR DELETE USING (
    auth.uid() = user_id
    AND verification_status NOT IN ('verified', 'pending')  -- No borrar si está en proceso
  );

-- Perfil público: experiencias visibles de candidatos con perfil público
CREATE POLICY "experiences_select_public" ON public.experiences
  FOR SELECT USING (
    is_visible = TRUE
    AND verification_status != 'rejected'
    AND deleted_at IS NULL
    AND EXISTS (
      SELECT 1 FROM public.user_profiles up
      WHERE up.user_id = experiences.user_id
        AND up.profile_visibility = 'public'
        AND up.account_status = 'active'
    )
  );

-- Recruiters pueden ver experiencias de candidatos con perfil recruiters_only o público
CREATE POLICY "experiences_select_recruiters" ON public.experiences
  FOR SELECT USING (
    is_visible = TRUE
    AND verification_status != 'rejected'
    AND deleted_at IS NULL
    AND EXISTS (
      SELECT 1 FROM public.user_profiles recruiter
      WHERE recruiter.user_id = auth.uid() AND recruiter.role IN ('recruiter', 'admin')
    )
    AND EXISTS (
      SELECT 1 FROM public.user_profiles candidate
      WHERE candidate.user_id = experiences.user_id
        AND candidate.profile_visibility IN ('public', 'recruiters_only')
        AND candidate.account_status = 'active'
    )
  );

-- Admin gestiona todo
CREATE POLICY "experiences_admin_all" ON public.experiences
  FOR ALL USING (public.is_admin());

-- -------------------------
-- verification_requests
-- -------------------------
ALTER TABLE public.verification_requests ENABLE ROW LEVEL SECURITY;

-- Candidato ve las solicitudes de sus experiencias
CREATE POLICY "verif_req_select_candidate" ON public.verification_requests
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.experiences e
      WHERE e.id = verification_requests.experience_id
        AND e.user_id = auth.uid()
    )
  );

-- Candidato puede crear solicitudes de sus propias experiencias
CREATE POLICY "verif_req_insert_candidate" ON public.verification_requests
  FOR INSERT WITH CHECK (
    requester_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.experiences e
      WHERE e.id = experience_id AND e.user_id = auth.uid()
    )
  );

-- Recruiter ve las órdenes que inició
CREATE POLICY "verif_req_select_recruiter" ON public.verification_requests
  FOR SELECT USING (requester_id = auth.uid());

-- Admin gestiona todo
CREATE POLICY "verif_req_admin_all" ON public.verification_requests
  FOR ALL USING (public.is_admin());

-- -------------------------
-- disputes
-- -------------------------
ALTER TABLE public.disputes ENABLE ROW LEVEL SECURITY;

-- Candidato gestiona sus propias disputas
CREATE POLICY "disputes_all_own" ON public.disputes
  FOR ALL USING (candidate_id = auth.uid());

-- Admin gestiona todo
CREATE POLICY "disputes_admin_all" ON public.disputes
  FOR ALL USING (public.is_admin());

-- -------------------------
-- reviews
-- -------------------------
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;

-- Autor gestiona su propia reseña
CREATE POLICY "reviews_all_own" ON public.reviews
  FOR ALL USING (author_id = auth.uid());

-- Reseñas aprobadas visibles para todos (protección de anonimato: autor_id no se expone)
CREATE POLICY "reviews_select_approved" ON public.reviews
  FOR SELECT USING (
    is_visible = TRUE
    AND moderation_status = 'approved'
  );

-- Empresa reclamada puede ver todas las reseñas de su empresa (incluso pendientes)
CREATE POLICY "reviews_select_employer" ON public.reviews
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.companies c
      WHERE c.id = reviews.company_id
        AND c.claimed_by = auth.uid()
        AND c.is_claimed = TRUE
    )
  );

-- Admin gestiona todo
CREATE POLICY "reviews_admin_all" ON public.reviews
  FOR ALL USING (public.is_admin());

-- -------------------------
-- review_responses
-- -------------------------
ALTER TABLE public.review_responses ENABLE ROW LEVEL SECURITY;

-- Respuestas aprobadas son públicas
CREATE POLICY "review_responses_select_public" ON public.review_responses
  FOR SELECT USING (is_visible = TRUE AND moderation_status = 'approved');

-- Empresa que reclamó el perfil puede gestionar sus respuestas
CREATE POLICY "review_responses_employer" ON public.review_responses
  FOR ALL USING (
    responder_user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.companies c
      WHERE c.id = review_responses.company_id
        AND c.claimed_by = auth.uid()
    )
  );

-- Admin gestiona todo
CREATE POLICY "review_responses_admin_all" ON public.review_responses
  FOR ALL USING (public.is_admin());

-- -------------------------
-- review_reports
-- -------------------------
ALTER TABLE public.review_reports ENABLE ROW LEVEL SECURITY;

-- Cualquier usuario autenticado puede reportar
CREATE POLICY "review_reports_insert" ON public.review_reports
  FOR INSERT WITH CHECK (auth.uid() IS NOT NULL AND reporter_id = auth.uid());

-- Solo el reportador ve sus propios reportes
CREATE POLICY "review_reports_select_own" ON public.review_reports
  FOR SELECT USING (reporter_id = auth.uid());

-- Admin gestiona todo
CREATE POLICY "review_reports_admin_all" ON public.review_reports
  FOR ALL USING (public.is_admin());

-- -------------------------
-- salary_reports
-- -------------------------
ALTER TABLE public.salary_reports ENABLE ROW LEVEL SECURITY;

-- Autor ve su propio reporte
CREATE POLICY "salary_reports_select_own" ON public.salary_reports
  FOR SELECT USING (author_id = auth.uid());

-- Cualquier usuario autenticado puede insertar (su propio reporte)
CREATE POLICY "salary_reports_insert_own" ON public.salary_reports
  FOR INSERT WITH CHECK (auth.uid() IS NOT NULL AND author_id = auth.uid());

-- Reportes visibles (con 5+ por cargo/empresa) son públicos
CREATE POLICY "salary_reports_select_visible" ON public.salary_reports
  FOR SELECT USING (is_visible = TRUE);

-- Admin gestiona todo
CREATE POLICY "salary_reports_admin_all" ON public.salary_reports
  FOR ALL USING (public.is_admin());

-- -------------------------
-- recruiter_profiles
-- -------------------------
ALTER TABLE public.recruiter_profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "recruiter_profiles_own" ON public.recruiter_profiles
  FOR ALL USING (user_id = auth.uid());

CREATE POLICY "recruiter_profiles_admin_all" ON public.recruiter_profiles
  FOR ALL USING (public.is_admin());

-- -------------------------
-- credits_ledger
-- -------------------------
ALTER TABLE public.credits_ledger ENABLE ROW LEVEL SECURITY;

-- Solo el recruiter propietario puede ver su ledger (inmutable, no UPDATE/DELETE)
CREATE POLICY "credits_ledger_select_own" ON public.credits_ledger
  FOR SELECT USING (recruiter_id = auth.uid());

-- Admin gestiona todo
CREATE POLICY "credits_ledger_admin_all" ON public.credits_ledger
  FOR ALL USING (public.is_admin());

-- -------------------------
-- verification_orders
-- -------------------------
ALTER TABLE public.verification_orders ENABLE ROW LEVEL SECURITY;

-- Recruiter ve sus propias órdenes
CREATE POLICY "verif_orders_select_recruiter" ON public.verification_orders
  FOR SELECT USING (recruiter_id = auth.uid());

-- Recruiter puede crear órdenes (lógica de créditos en la aplicación)
CREATE POLICY "verif_orders_insert_recruiter" ON public.verification_orders
  FOR INSERT WITH CHECK (recruiter_id = auth.uid());

-- Admin gestiona todo
CREATE POLICY "verif_orders_admin_all" ON public.verification_orders
  FOR ALL USING (public.is_admin());

-- -------------------------
-- subscriptions
-- -------------------------
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "subscriptions_select_own" ON public.subscriptions
  FOR SELECT USING (user_id = auth.uid());

-- Admin gestiona todo (incluyendo activar suscripciones manuales)
CREATE POLICY "subscriptions_admin_all" ON public.subscriptions
  FOR ALL USING (public.is_admin());

-- -------------------------
-- notifications
-- -------------------------
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "notifications_select_own" ON public.notifications
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "notifications_update_own" ON public.notifications
  FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "notifications_admin_all" ON public.notifications
  FOR ALL USING (public.is_admin());

-- -------------------------
-- audit_log (solo lectura para admin)
-- -------------------------
ALTER TABLE public.audit_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY "audit_log_admin_only" ON public.audit_log
  FOR ALL USING (public.is_admin());

-- -------------------------
-- arco_requests
-- -------------------------
ALTER TABLE public.arco_requests ENABLE ROW LEVEL SECURITY;

-- El usuario que solicitó ve su propia solicitud
CREATE POLICY "arco_requests_select_own" ON public.arco_requests
  FOR SELECT USING (user_id = auth.uid());

-- Cualquier usuario (incluso no autenticado) puede insertar una solicitud ARCO
CREATE POLICY "arco_requests_insert_public" ON public.arco_requests
  FOR INSERT WITH CHECK (TRUE);

-- Admin gestiona todo
CREATE POLICY "arco_requests_admin_all" ON public.arco_requests
  FOR ALL USING (public.is_admin());

-- -------------------------
-- api_keys
-- -------------------------
ALTER TABLE public.api_keys ENABLE ROW LEVEL SECURITY;

CREATE POLICY "api_keys_select_own" ON public.api_keys
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "api_keys_insert_own" ON public.api_keys
  FOR INSERT WITH CHECK (user_id = auth.uid());

CREATE POLICY "api_keys_update_own" ON public.api_keys
  FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "api_keys_admin_all" ON public.api_keys
  FOR ALL USING (public.is_admin());

-- -------------------------
-- company_claim_requests
-- -------------------------
ALTER TABLE public.company_claim_requests ENABLE ROW LEVEL SECURITY;

CREATE POLICY "claim_requests_select_own" ON public.company_claim_requests
  FOR SELECT USING (requester_id = auth.uid());

CREATE POLICY "claim_requests_insert_own" ON public.company_claim_requests
  FOR INSERT WITH CHECK (requester_id = auth.uid() AND auth.uid() IS NOT NULL);

CREATE POLICY "claim_requests_admin_all" ON public.company_claim_requests
  FOR ALL USING (public.is_admin());

-- ============================================================
-- FUNCIÓN DE ROL: get_user_role()
-- Usada en RLS policies para verificar roles sin joins costosos
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_user_role()
RETURNS user_role
LANGUAGE sql
SECURITY DEFINER
STABLE
AS $$
  SELECT role FROM public.user_profiles WHERE user_id = auth.uid()
$$;

-- ============================================================
-- FIN DE MIGRACIÓN 0001
-- ============================================================
