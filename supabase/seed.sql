-- ============================================================
-- CertiCV — Seed de datos para desarrollo
-- Archivo: seed.sql
-- IMPORTANTE: Solo ejecutar en entorno local / staging. NUNCA en producción.
-- ============================================================

-- ============================================================
-- EMPRESAS DE MUESTRA (catálogo inicial)
-- ============================================================
INSERT INTO public.companies (id, rut, legal_name, trade_name, slug, industry, sub_industry, size, region, city, website, description, employee_count_approx, founded_year, is_claimed, verification_status, status, review_count) VALUES

-- Empresa Tech grande
(
  'a1000000-0000-0000-0000-000000000001',
  '76.000.001-1',
  'Tecnologías del Sur S.A.',
  'TechSur',
  'techsur',
  'Tecnología e Informática',
  'Desarrollo de Software',
  'large',
  'Región Metropolitana',
  'Santiago',
  'https://techsur.cl',
  'Empresa de desarrollo de software con foco en soluciones empresariales para el mercado latinoamericano.',
  500,
  2005,
  FALSE,
  'unverified',
  'active',
  0
),

-- Banco / Fintech
(
  'a2000000-0000-0000-0000-000000000002',
  '97.000.001-2',
  'Banco Nacional de Chile S.A.',
  'BancoNacional',
  'banco-nacional',
  'Banca y Servicios Financieros',
  'Banca Retail',
  'enterprise',
  'Región Metropolitana',
  'Santiago',
  'https://banco-nacional.cl',
  'Institución bancaria con presencia nacional y más de 30 años de historia.',
  5000,
  1990,
  FALSE,
  'unverified',
  'active',
  0
),

-- Retail
(
  'a3000000-0000-0000-0000-000000000003',
  '76.000.003-3',
  'Comercial Sur Limitada',
  'SuperSur',
  'super-sur',
  'Retail y Comercio',
  'Supermercados',
  'large',
  'Región del Biobío',
  'Concepción',
  'https://supersur.cl',
  'Cadena de supermercados regional con presencia en la Macro Zona Sur.',
  2000,
  1985,
  FALSE,
  'unverified',
  'active',
  0
),

-- Startup Tech pequeña
(
  'a4000000-0000-0000-0000-000000000004',
  '76.000.004-4',
  'Digital Ventures SpA',
  'DigiV',
  'digiv',
  'Tecnología e Informática',
  'Startups y Fintech',
  'small',
  'Región Metropolitana',
  'Santiago',
  'https://digiv.io',
  'Startup fintech enfocada en pagos digitales y soluciones para PyMES.',
  45,
  2019,
  FALSE,
  'unverified',
  'active',
  0
),

-- Consultora RRHH
(
  'a5000000-0000-0000-0000-000000000005',
  '76.000.005-5',
  'Recursos Humanos Integral S.A.',
  'RRHH Integral',
  'rrhh-integral',
  'Consultoría y Servicios Profesionales',
  'Consultoría RRHH',
  'medium',
  'Región Metropolitana',
  'Las Condes',
  'https://rrhhintegral.cl',
  'Consultoría especializada en atracción de talento, selección y desarrollo organizacional.',
  120,
  2008,
  FALSE,
  'unverified',
  'active',
  0
),

-- Hospital / Salud
(
  'a6000000-0000-0000-0000-000000000006',
  '76.000.006-6',
  'Clínica Vida Sana S.A.',
  'Clínica Vida',
  'clinica-vida',
  'Salud',
  'Clínicas Privadas',
  'large',
  'Región de Valparaíso',
  'Viña del Mar',
  'https://clinicavida.cl',
  'Clínica privada con servicios de salud de alta complejidad en la Región de Valparaíso.',
  800,
  1995,
  FALSE,
  'unverified',
  'active',
  0
),

-- Minería
(
  'a7000000-0000-0000-0000-000000000007',
  '76.000.007-7',
  'Minera Cordillera S.A.',
  'MinCord',
  'mincord',
  'Agroindustria y Minería',
  'Minería del Cobre',
  'enterprise',
  'Región de Antofagasta',
  'Antofagasta',
  'https://mincord.cl',
  'Empresa minera extractora de cobre con operaciones en el norte de Chile.',
  3500,
  1978,
  FALSE,
  'unverified',
  'active',
  0
),

-- Empresa sin reclamar con reviews (para testing Cara B)
(
  'a8000000-0000-0000-0000-000000000008',
  '76.000.008-8',
  'Agencia Digital Norte SpA',
  'AgenDigital',
  'agen-digital',
  'Tecnología e Informática',
  'Marketing Digital y Agencias',
  'small',
  'Región Metropolitana',
  'Providencia',
  'https://agendigital.cl',
  NULL,
  35,
  2015,
  FALSE,
  'unverified',
  'active',
  0
);

-- ============================================================
-- USUARIOS DE PRUEBA
-- NOTA: Los usuarios reales se crean vía Supabase Auth.
-- En seed solo insertamos directamente en user_profiles
-- usando UUIDs que deben corresponderse con usuarios creados
-- previamente en auth.users via el CLI de Supabase o la UI.
--
-- Para desarrollo local, crear los usuarios con:
--   supabase auth users create --email dev-candidato@certifycv.cl --password Test1234!
--   etc.
--
-- Los UUIDs aquí son placeholders fijos para desarrollo.
-- ============================================================

-- Usuario: candidato de prueba
-- Email: dev-candidato@certifycv.cl / Password: Test1234!
INSERT INTO public.user_profiles (
  id, user_id, role, account_status, full_name, display_name,
  professional_title, bio, industry, city, region, linkedin_url,
  availability, profile_visibility, slug, trust_score,
  terms_accepted_at, privacy_accepted_at, marketing_consent
) VALUES (
  'b1000000-0000-0000-0000-000000000001',
  'c1000000-0000-0000-0000-000000000001',  -- Debe existir en auth.users
  'candidate',
  'active',
  'Alejandro Campos Torres',
  'Alejandro C.',
  'Ingeniero de Software Senior',
  'Desarrollador backend con 7 años de experiencia en Node.js, Python y arquitecturas cloud.',
  'Tecnología e Informática',
  'Santiago',
  'Región Metropolitana',
  'https://linkedin.com/in/alejandro-campos',
  'open',
  'public',
  'alejandro-campos-torres',
  70,
  NOW() - INTERVAL '30 days',
  NOW() - INTERVAL '30 days',
  TRUE
) ON CONFLICT (user_id) DO NOTHING;

-- Usuario: recruiter de prueba
-- Email: dev-recruiter@certifycv.cl / Password: Test1234!
INSERT INTO public.user_profiles (
  id, user_id, role, account_status, full_name,
  professional_title, city, region,
  availability, profile_visibility, slug, trust_score,
  terms_accepted_at, privacy_accepted_at
) VALUES (
  'b2000000-0000-0000-0000-000000000002',
  'c2000000-0000-0000-0000-000000000002',
  'recruiter',
  'active',
  'María Fernández Rojas',
  'Head of Talent Acquisition',
  'Las Condes',
  'Región Metropolitana',
  'not_available',
  'private',
  'maria-fernandez-recruiter',
  50,
  NOW() - INTERVAL '15 days',
  NOW() - INTERVAL '15 days'
) ON CONFLICT (user_id) DO NOTHING;

-- Usuario: employer de prueba (dueño del perfil de TechSur)
-- Email: dev-employer@certifycv.cl / Password: Test1234!
INSERT INTO public.user_profiles (
  id, user_id, role, account_status, full_name,
  professional_title, city, region,
  availability, profile_visibility, slug, trust_score,
  terms_accepted_at, privacy_accepted_at
) VALUES (
  'b3000000-0000-0000-0000-000000000003',
  'c3000000-0000-0000-0000-000000000003',
  'employer',
  'active',
  'Roberto Soto Gómez',
  'Gerente de RRHH - TechSur',
  'Santiago',
  'Región Metropolitana',
  'not_available',
  'private',
  'roberto-soto-employer',
  50,
  NOW() - INTERVAL '10 days',
  NOW() - INTERVAL '10 days'
) ON CONFLICT (user_id) DO NOTHING;

-- Usuario: admin de prueba
-- Email: dev-admin@certifycv.cl / Password: Test1234!
INSERT INTO public.user_profiles (
  id, user_id, role, account_status, full_name,
  professional_title, city, region,
  availability, profile_visibility, slug, trust_score,
  terms_accepted_at, privacy_accepted_at
) VALUES (
  'b4000000-0000-0000-0000-000000000004',
  'c4000000-0000-0000-0000-000000000004',
  'admin',
  'active',
  'Admin Hozon',
  'Administrador de Plataforma',
  'Santiago',
  'Región Metropolitana',
  'not_available',
  'private',
  'admin-hozon',
  100,
  NOW() - INTERVAL '60 days',
  NOW() - INTERVAL '60 days'
) ON CONFLICT (user_id) DO NOTHING;

-- Usuario: segundo candidato (para generar reseñas)
-- Email: dev-candidato2@certifycv.cl / Password: Test1234!
INSERT INTO public.user_profiles (
  id, user_id, role, account_status, full_name,
  professional_title, bio, city, region,
  availability, profile_visibility, slug, trust_score,
  terms_accepted_at, privacy_accepted_at
) VALUES (
  'b5000000-0000-0000-0000-000000000005',
  'c5000000-0000-0000-0000-000000000005',
  'candidate',
  'active',
  'Valentina Morales Díaz',
  'Diseñadora UX/UI',
  'Diseñadora de experiencia de usuario con background en psicología cognitiva.',
  'Providencia',
  'Región Metropolitana',
  'actively_looking',
  'public',
  'valentina-morales-diaz',
  55,
  NOW() - INTERVAL '20 days',
  NOW() - INTERVAL '20 days'
) ON CONFLICT (user_id) DO NOTHING;

-- ============================================================
-- PERFIL DE RECRUITER (complementa user_profiles)
-- ============================================================
INSERT INTO public.recruiter_profiles (user_id, company_name, role_title, plan, credits_balance)
VALUES (
  'c2000000-0000-0000-0000-000000000002',
  'RRHH Integral',
  'Head of Talent Acquisition',
  'professional',
  10
) ON CONFLICT (user_id) DO NOTHING;

-- ============================================================
-- EXPERIENCIAS LABORALES DEL CANDIDATO 1 (Alejandro)
-- ============================================================
INSERT INTO public.experiences (
  id, user_id, company_id, company_name, job_title, job_category, work_area,
  start_date, end_date, is_current, description,
  verifier_email, verifier_name, verifier_relationship,
  verification_status, verified_at, is_visible
) VALUES

-- Experiencia 1: verificada
(
  'd1000000-0000-0000-0000-000000000001',
  'c1000000-0000-0000-0000-000000000001',
  'a1000000-0000-0000-0000-000000000001',
  'TechSur',
  'Desarrollador Backend Senior',
  'senior',
  'Tecnología',
  '2021-03-01',
  '2024-12-31',
  FALSE,
  'Lideré el equipo de backend en el desarrollo de una plataforma de pagos. Trabajé con Node.js, PostgreSQL y AWS. Implementé CI/CD con GitHub Actions y reduje el tiempo de deploy de 45 a 8 minutos.',
  'jefe.rrhh@techsur.cl',
  'Carlos Mendoza',
  'direct_manager',
  'verified',
  NOW() - INTERVAL '20 days',
  TRUE
),

-- Experiencia 2: pendiente de verificación
(
  'd2000000-0000-0000-0000-000000000002',
  'c1000000-0000-0000-0000-000000000001',
  'a4000000-0000-0000-0000-000000000004',
  'DigiV',
  'Full-Stack Developer',
  'semi_senior',
  'Tecnología',
  '2018-06-01',
  '2021-02-28',
  FALSE,
  'Desarrollé el MVP de la plataforma de pagos B2B de DigiV. Stack: React, Node.js, MongoDB.',
  'cto@digiv.io',
  'Sofía Riquelme',
  'direct_manager',
  'pending',
  NULL,
  TRUE
),

-- Experiencia 3: no solicitada (trabajo actual)
(
  'd3000000-0000-0000-0000-000000000003',
  'c1000000-0000-0000-0000-000000000001',
  NULL,
  'Freelance / Independiente',
  'Consultor de Software',
  'senior',
  'Tecnología',
  '2025-01-01',
  NULL,
  TRUE,
  'Consultoría independiente para startups en etapa seed, principalmente en arquitectura de sistemas y selección de stack tecnológico.',
  NULL,
  NULL,
  NULL,
  'not_requested',
  NULL,
  TRUE
);

-- ============================================================
-- EXPERIENCIAS LABORALES DEL CANDIDATO 2 (Valentina)
-- ============================================================
INSERT INTO public.experiences (
  id, user_id, company_id, company_name, job_title, job_category, work_area,
  start_date, end_date, is_current, description,
  verifier_email, verifier_name, verifier_relationship,
  verification_status, is_visible
) VALUES
(
  'd4000000-0000-0000-0000-000000000004',
  'c5000000-0000-0000-0000-000000000005',
  'a8000000-0000-0000-0000-000000000008',
  'AgenDigital',
  'Diseñadora UX/UI',
  'semi_senior',
  'Diseño',
  '2022-04-01',
  '2024-11-30',
  FALSE,
  'Diseñé flujos de usuario y prototipos para clientes de la agencia. Conduje user research y pruebas de usabilidad. Herramientas: Figma, Miro, Hotjar.',
  'gerente@agendigital.cl',
  'Paula Contreras',
  'direct_manager',
  'not_requested',
  TRUE
);

-- ============================================================
-- SOLICITUDES DE VERIFICACIÓN
-- ============================================================
INSERT INTO public.verification_requests (
  id, experience_id, requester_id, request_type,
  verifier_email, verifier_name,
  token, token_expires_at,
  status, sent_at, responded_at,
  response, response_notes,
  verifier_ip_hash
) VALUES

-- Solicitud completada (experiencia verificada)
(
  'e1000000-0000-0000-0000-000000000001',
  'd1000000-0000-0000-0000-000000000001',
  'c1000000-0000-0000-0000-000000000001',
  'candidate_initiated',
  'jefe.rrhh@techsur.cl',
  'Carlos Mendoza',
  'f1000000-1111-1111-1111-111111111111',
  NOW() - INTERVAL '5 days',  -- Ya respondida, expiración no importa
  'responded',
  NOW() - INTERVAL '25 days',
  NOW() - INTERVAL '20 days',
  'confirmed',
  'El período fue de marzo 2021 a diciembre 2024, coincide exactamente.',
  'hmac_sha256_ip_placeholder_1'
),

-- Solicitud pendiente (experiencia en DigiV)
(
  'e2000000-0000-0000-0000-000000000002',
  'd2000000-0000-0000-0000-000000000002',
  'c1000000-0000-0000-0000-000000000001',
  'candidate_initiated',
  'cto@digiv.io',
  'Sofía Riquelme',
  'f2000000-2222-2222-2222-222222222222',
  NOW() + INTERVAL '25 days',
  'sent',
  NOW() - INTERVAL '5 days',
  NULL,
  NULL,
  NULL,
  NULL
);

-- ============================================================
-- RESEÑAS DE EMPRESAS (Cara B)
-- ============================================================
INSERT INTO public.reviews (
  id, company_id, author_id, experience_id,
  period_start_year, period_end_year, is_current_employee,
  job_category, work_area,
  rating_salary, rating_culture, rating_leadership,
  rating_work_life, rating_growth, rating_stability,
  pros, cons, recommends,
  salary_range_min, salary_range_max,
  is_verified_employee,
  moderation_status, is_visible,
  created_at
) VALUES

-- Reseña 1: Alejandro sobre TechSur (positiva, verificado)
(
  'r1000000-0000-0000-0000-000000000001',
  'a1000000-0000-0000-0000-000000000001',
  'c1000000-0000-0000-0000-000000000001',
  'd1000000-0000-0000-0000-000000000001',
  2021, 2024, FALSE,
  'senior', 'Tecnología',
  4.0, 4.5, 4.0, 3.5, 4.0, 4.0,
  'Buen ambiente de trabajo, equipo técnico sólido y cultura de mejora continua. Los proyectos son desafiantes y hay libertad para proponer soluciones.',
  'El balance vida/trabajo puede ser difícil en períodos de entrega. No hay trabajo remoto completo, solo híbrido.',
  'yes',
  2500000, 3500000,
  TRUE,
  'approved', TRUE,
  NOW() - INTERVAL '15 days'
),

-- Reseña 2: Valentina sobre AgenDigital (mixta)
(
  'r2000000-0000-0000-0000-000000000002',
  'a8000000-0000-0000-0000-000000000008',
  'c5000000-0000-0000-0000-000000000005',
  'd4000000-0000-0000-0000-000000000004',
  2022, 2024, FALSE,
  'semi_senior', 'Diseño',
  3.0, 3.5, 2.5, 3.0, 3.0, 3.0,
  'Proyectos variados que permiten aprender de muchas industrias. El equipo de diseño es pequeño y hay buena comunicación entre pares.',
  'La dirección cambia las prioridades constantemente. El crecimiento profesional es lento y los sueldos están bajo el mercado.',
  'depends',
  1200000, 1800000,
  FALSE,
  'approved', TRUE,
  NOW() - INTERVAL '8 days'
),

-- Reseña 3: pendiente de moderación
(
  'r3000000-0000-0000-0000-000000000003',
  'a1000000-0000-0000-0000-000000000001',
  'c5000000-0000-0000-0000-000000000005',
  NULL,
  2019, 2020, FALSE,
  'junior', 'Diseño',
  2.5, 3.0, 2.5, 2.0, 2.5, 3.0,
  'Buenas instalaciones y ubicación central.',
  'La empresa prioriza las horas de presencia sobre los resultados. Poca flexibilidad horaria.',
  'no',
  NULL, NULL,
  FALSE,
  'pending', FALSE,
  NOW() - INTERVAL '2 hours'
);

-- ============================================================
-- ACTUALIZAR CONTEOS DE RESEÑAS Y RATINGS EN EMPRESAS
-- (Normalmente lo hace el trigger, pero en seed lo hacemos manual
--  para consistencia inicial)
-- ============================================================
UPDATE public.companies
SET
  review_count  = 2,
  avg_rating    = ROUND((4.0 + 4.5 + 4.0 + 3.5 + 4.0 + 4.0) / 6.0, 2),
  rating_salary = 4.0,
  rating_culture= 4.5,
  rating_leadership = 4.0,
  rating_work_life  = 3.5,
  rating_growth     = 4.0,
  rating_stability  = 4.0,
  updated_at    = NOW()
WHERE id = 'a1000000-0000-0000-0000-000000000001';

UPDATE public.companies
SET
  review_count  = 1,
  avg_rating    = ROUND((3.0 + 3.5 + 2.5 + 3.0 + 3.0 + 3.0) / 6.0, 2),
  rating_salary = 3.0,
  rating_culture= 3.5,
  rating_leadership = 2.5,
  rating_work_life  = 3.0,
  rating_growth     = 3.0,
  rating_stability  = 3.0,
  updated_at    = NOW()
WHERE id = 'a8000000-0000-0000-0000-000000000008';

-- ============================================================
-- TRUST SCORE DEL CANDIDATO 1 (Alejandro)
-- 1 verificada (+20), 0 rechazadas → score = 50 + 20 = 70
-- ============================================================
UPDATE public.user_profiles
SET trust_score = 70
WHERE user_id = 'c1000000-0000-0000-0000-000000000001';

-- ============================================================
-- SUSCRIPCIONES DE MUESTRA
-- ============================================================
INSERT INTO public.subscriptions (user_id, plan, status, billing_cycle, amount_clp, current_period_start, current_period_end, payment_provider)
VALUES
  -- Recruiter con plan profesional
  ('c2000000-0000-0000-0000-000000000002', 'recruiter_professional', 'active', 'monthly', 29990, NOW() - INTERVAL '5 days', NOW() + INTERVAL '25 days', 'flow'),
  -- Candidato con plan free (default)
  ('c1000000-0000-0000-0000-000000000001', 'free', 'active', NULL, 0, NOW(), NULL, 'manual');

-- ============================================================
-- CRÉDITOS DEL RECRUITER
-- ============================================================
INSERT INTO public.credits_ledger (recruiter_id, amount, balance_after, transaction_type, description, expires_at)
VALUES
  -- Compra inicial al suscribirse
  ('c2000000-0000-0000-0000-000000000002', 10, 10, 'purchase', 'Créditos mensuales plan Profesional', NOW() + INTERVAL '30 days');

-- ============================================================
-- NOTIFICACIONES DE MUESTRA
-- ============================================================
INSERT INTO public.notifications (user_id, type, title, body, metadata, is_read)
VALUES
  -- Notificación al candidato: experiencia verificada
  (
    'c1000000-0000-0000-0000-000000000001',
    'verification_completed',
    '¡Tu experiencia en TechSur fue verificada!',
    'Carlos Mendoza confirmó tu cargo como Desarrollador Backend Senior. Tu perfil ahora tiene una experiencia verificada.',
    '{"experience_id": "d1000000-0000-0000-0000-000000000001", "company": "TechSur"}',
    FALSE
  ),
  -- Notificación al candidato: solicitud enviada a DigiV
  (
    'c1000000-0000-0000-0000-000000000001',
    'system',
    'Solicitud de verificación enviada',
    'Tu solicitud de verificación para DigiV fue enviada a cto@digiv.io. Recibirás una notificación cuando respondan.',
    '{"experience_id": "d2000000-0000-0000-0000-000000000002"}',
    TRUE
  );

-- ============================================================
-- DATOS DE AUDITORÍA DE MUESTRA
-- ============================================================
INSERT INTO public.audit_log (actor_id, action, entity_type, entity_id, metadata)
VALUES
  (
    NULL,  -- Sistema
    'experience.verified',
    'experience',
    'd1000000-0000-0000-0000-000000000001',
    '{"verification_request_id": "e1000000-0000-0000-0000-000000000001", "response": "confirmed"}'
  ),
  (
    'c4000000-0000-0000-0000-000000000004',  -- Admin
    'review.approved',
    'review',
    'r1000000-0000-0000-0000-000000000001',
    '{"moderation_notes": "Reseña válida, aprobada automáticamente"}'
  );

-- ============================================================
-- FIN DEL SEED
-- ============================================================
