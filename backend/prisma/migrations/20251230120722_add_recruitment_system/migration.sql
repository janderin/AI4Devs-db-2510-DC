-- CreateEnum: Crear tipos enumerados
CREATE TYPE "FileType" AS ENUM ('PDF', 'DOC', 'DOCX', 'TXT', 'RTF');
CREATE TYPE "ApplicationStatus" AS ENUM ('PENDING', 'REVIEWING', 'SHORTLISTED', 'REJECTED', 'WITHDRAWN', 'HIRED');
CREATE TYPE "PositionStatus" AS ENUM ('DRAFT', 'ACTIVE', 'PAUSED', 'CLOSED', 'FILLED');
CREATE TYPE "EmploymentType" AS ENUM ('FULL_TIME', 'PART_TIME', 'CONTRACT', 'TEMPORARY', 'INTERNSHIP', 'FREELANCE');
CREATE TYPE "InterviewResult" AS ENUM ('PENDING', 'PASSED', 'FAILED', 'CANCELLED', 'RESCHEDULED');

-- ============================================
-- MODIFICAR TABLAS EXISTENTES
-- ============================================

-- Modificar tabla Candidate: agregar campos de auditoría y ajustar address
ALTER TABLE "Candidate" 
  ALTER COLUMN "address" TYPE VARCHAR(200),
  ADD COLUMN IF NOT EXISTS "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- Modificar tabla Education: agregar campos de auditoría
ALTER TABLE "Education"
  ADD COLUMN IF NOT EXISTS "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- Modificar tabla WorkExperience: cambiar description a TEXT y agregar auditoría
ALTER TABLE "WorkExperience"
  ALTER COLUMN "description" TYPE TEXT,
  ADD COLUMN IF NOT EXISTS "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- Modificar tabla Resume: cambiar fileType a enum y agregar auditoría
-- Primero, crear una columna temporal para la migración
ALTER TABLE "Resume"
  ADD COLUMN IF NOT EXISTS "fileType_temp" "FileType",
  ADD COLUMN IF NOT EXISTS "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ALTER COLUMN "uploadDate" SET DEFAULT CURRENT_TIMESTAMP;

-- Migrar datos de fileType (String) a enum
UPDATE "Resume" 
SET "fileType_temp" = CASE 
  WHEN UPPER("fileType") = 'PDF' THEN 'PDF'::"FileType"
  WHEN UPPER("fileType") = 'DOC' THEN 'DOC'::"FileType"
  WHEN UPPER("fileType") = 'DOCX' THEN 'DOCX'::"FileType"
  WHEN UPPER("fileType") = 'TXT' THEN 'TXT'::"FileType"
  WHEN UPPER("fileType") = 'RTF' THEN 'RTF'::"FileType"
  ELSE 'PDF'::"FileType"  -- Valor por defecto si no coincide
END;

-- Eliminar columna antigua y renombrar la nueva
ALTER TABLE "Resume"
  DROP COLUMN IF EXISTS "fileType",
  RENAME COLUMN "fileType_temp" TO "fileType";

-- Hacer fileType NOT NULL
ALTER TABLE "Resume"
  ALTER COLUMN "fileType" SET NOT NULL;

-- ============================================
-- CREAR NUEVAS TABLAS
-- ============================================

-- CreateTable: Company
CREATE TABLE IF NOT EXISTS "companies" (
    "id" SERIAL NOT NULL,
    "name" VARCHAR(255) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "companies_pkey" PRIMARY KEY ("id")
);

-- CreateTable: Employee
CREATE TABLE IF NOT EXISTS "employees" (
    "id" SERIAL NOT NULL,
    "companyId" INTEGER NOT NULL,
    "name" VARCHAR(200) NOT NULL,
    "email" VARCHAR(255) NOT NULL,
    "role" VARCHAR(100) NOT NULL,
    "isActive" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "employees_pkey" PRIMARY KEY ("id")
);

-- CreateTable: InterviewFlow
CREATE TABLE IF NOT EXISTS "interview_flows" (
    "id" SERIAL NOT NULL,
    "description" VARCHAR(500) NOT NULL,
    "name" VARCHAR(200) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "interview_flows_pkey" PRIMARY KEY ("id")
);

-- CreateTable: InterviewType
CREATE TABLE IF NOT EXISTS "interview_types" (
    "id" SERIAL NOT NULL,
    "name" VARCHAR(100) NOT NULL,
    "description" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "interview_types_pkey" PRIMARY KEY ("id")
);

-- CreateTable: InterviewStep
CREATE TABLE IF NOT EXISTS "interview_steps" (
    "id" SERIAL NOT NULL,
    "interviewFlowId" INTEGER NOT NULL,
    "interviewTypeId" INTEGER NOT NULL,
    "name" VARCHAR(200) NOT NULL,
    "orderIndex" INTEGER NOT NULL,
    "isRequired" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "interview_steps_pkey" PRIMARY KEY ("id")
);

-- CreateTable: Position
CREATE TABLE IF NOT EXISTS "positions" (
    "id" SERIAL NOT NULL,
    "companyId" INTEGER NOT NULL,
    "interviewFlowId" INTEGER NOT NULL,
    "title" VARCHAR(200) NOT NULL,
    "description" TEXT,
    "status" "PositionStatus" NOT NULL,
    "isVisible" BOOLEAN NOT NULL DEFAULT true,
    "location" VARCHAR(200),
    "jobDescription" TEXT,
    "requirements" TEXT,
    "responsibilities" TEXT,
    "salaryMin" DECIMAL(10,2),
    "salaryMax" DECIMAL(10,2),
    "employmentType" "EmploymentType",
    "benefits" TEXT,
    "companyDescription" TEXT,
    "applicationDeadline" TIMESTAMP(3),
    "contactInfo" VARCHAR(500),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "positions_pkey" PRIMARY KEY ("id")
);

-- CreateTable: Application
CREATE TABLE IF NOT EXISTS "applications" (
    "id" SERIAL NOT NULL,
    "positionId" INTEGER NOT NULL,
    "candidateId" INTEGER NOT NULL,
    "applicationDate" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "status" "ApplicationStatus" NOT NULL,
    "notes" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "applications_pkey" PRIMARY KEY ("id")
);

-- CreateTable: Interview
CREATE TABLE IF NOT EXISTS "interviews" (
    "id" SERIAL NOT NULL,
    "applicationId" INTEGER NOT NULL,
    "interviewStepId" INTEGER NOT NULL,
    "employeeId" INTEGER NOT NULL,
    "interviewDate" TIMESTAMP(3) NOT NULL,
    "result" "InterviewResult" NOT NULL,
    "score" INTEGER,
    "notes" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "interviews_pkey" PRIMARY KEY ("id")
);

-- ============================================
-- AGREGAR CONSTRAINTS Y FOREIGN KEYS
-- ============================================

-- Foreign Keys para Employee
ALTER TABLE "employees" 
  ADD CONSTRAINT "employees_companyId_fkey" 
  FOREIGN KEY ("companyId") REFERENCES "companies"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- Foreign Keys para Position
ALTER TABLE "positions" 
  ADD CONSTRAINT "positions_companyId_fkey" 
  FOREIGN KEY ("companyId") REFERENCES "companies"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "positions" 
  ADD CONSTRAINT "positions_interviewFlowId_fkey" 
  FOREIGN KEY ("interviewFlowId") REFERENCES "interview_flows"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- Foreign Keys para InterviewStep
ALTER TABLE "interview_steps" 
  ADD CONSTRAINT "interview_steps_interviewFlowId_fkey" 
  FOREIGN KEY ("interviewFlowId") REFERENCES "interview_flows"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "interview_steps" 
  ADD CONSTRAINT "interview_steps_interviewTypeId_fkey" 
  FOREIGN KEY ("interviewTypeId") REFERENCES "interview_types"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- Foreign Keys para Application
ALTER TABLE "applications" 
  ADD CONSTRAINT "applications_positionId_fkey" 
  FOREIGN KEY ("positionId") REFERENCES "positions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "applications" 
  ADD CONSTRAINT "applications_candidateId_fkey" 
  FOREIGN KEY ("candidateId") REFERENCES "Candidate"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- Foreign Keys para Interview
ALTER TABLE "interviews" 
  ADD CONSTRAINT "interviews_applicationId_fkey" 
  FOREIGN KEY ("applicationId") REFERENCES "applications"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "interviews" 
  ADD CONSTRAINT "interviews_interviewStepId_fkey" 
  FOREIGN KEY ("interviewStepId") REFERENCES "interview_steps"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "interviews" 
  ADD CONSTRAINT "interviews_employeeId_fkey" 
  FOREIGN KEY ("employeeId") REFERENCES "employees"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- Actualizar Foreign Keys existentes para agregar CASCADE
-- Education
ALTER TABLE "Education" 
  DROP CONSTRAINT IF EXISTS "Education_candidateId_fkey";

ALTER TABLE "Education" 
  ADD CONSTRAINT "Education_candidateId_fkey" 
  FOREIGN KEY ("candidateId") REFERENCES "Candidate"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- WorkExperience
ALTER TABLE "WorkExperience" 
  DROP CONSTRAINT IF EXISTS "WorkExperience_candidateId_fkey";

ALTER TABLE "WorkExperience" 
  ADD CONSTRAINT "WorkExperience_candidateId_fkey" 
  FOREIGN KEY ("candidateId") REFERENCES "Candidate"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- Resume
ALTER TABLE "Resume" 
  DROP CONSTRAINT IF EXISTS "Resume_candidateId_fkey";

ALTER TABLE "Resume" 
  ADD CONSTRAINT "Resume_candidateId_fkey" 
  FOREIGN KEY ("candidateId") REFERENCES "Candidate"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- ============================================
-- AGREGAR ÍNDICES
-- ============================================

-- Índices para Candidate
CREATE INDEX IF NOT EXISTS "candidates_lastName_firstName_idx" ON "Candidate"("lastName", "firstName");
CREATE INDEX IF NOT EXISTS "candidates_email_idx" ON "Candidate"("email");
CREATE INDEX IF NOT EXISTS "candidates_phone_idx" ON "Candidate"("phone");

-- Índices para Education
CREATE INDEX IF NOT EXISTS "educations_candidateId_idx" ON "Education"("candidateId");
CREATE INDEX IF NOT EXISTS "educations_candidateId_startDate_idx" ON "Education"("candidateId", "startDate" DESC);
CREATE INDEX IF NOT EXISTS "educations_institution_idx" ON "Education"("institution");
CREATE INDEX IF NOT EXISTS "educations_title_idx" ON "Education"("title");
CREATE INDEX IF NOT EXISTS "educations_startDate_endDate_idx" ON "Education"("startDate", "endDate");

-- Índices para WorkExperience
CREATE INDEX IF NOT EXISTS "work_experiences_candidateId_idx" ON "WorkExperience"("candidateId");
CREATE INDEX IF NOT EXISTS "work_experiences_candidateId_startDate_idx" ON "WorkExperience"("candidateId", "startDate" DESC);
CREATE INDEX IF NOT EXISTS "work_experiences_company_idx" ON "WorkExperience"("company");
CREATE INDEX IF NOT EXISTS "work_experiences_position_idx" ON "WorkExperience"("position");
CREATE INDEX IF NOT EXISTS "work_experiences_startDate_endDate_idx" ON "WorkExperience"("startDate", "endDate");

-- Índices para Resume
CREATE INDEX IF NOT EXISTS "resumes_candidateId_idx" ON "Resume"("candidateId");
CREATE INDEX IF NOT EXISTS "resumes_candidateId_uploadDate_idx" ON "Resume"("candidateId", "uploadDate" DESC);
CREATE INDEX IF NOT EXISTS "resumes_fileType_idx" ON "Resume"("fileType");
CREATE INDEX IF NOT EXISTS "resumes_uploadDate_idx" ON "Resume"("uploadDate");

-- Índices para Company
CREATE INDEX IF NOT EXISTS "companies_name_idx" ON "companies"("name");

-- Índices para Employee
CREATE INDEX IF NOT EXISTS "employees_companyId_idx" ON "employees"("companyId");
CREATE INDEX IF NOT EXISTS "employees_email_idx" ON "employees"("email");
CREATE INDEX IF NOT EXISTS "employees_role_idx" ON "employees"("role");
CREATE INDEX IF NOT EXISTS "employees_isActive_idx" ON "employees"("isActive");

-- Índices para InterviewFlow
CREATE INDEX IF NOT EXISTS "interview_flows_name_idx" ON "interview_flows"("name");

-- Índices para InterviewType
CREATE INDEX IF NOT EXISTS "interview_types_name_idx" ON "interview_types"("name");

-- Índices para InterviewStep
CREATE INDEX IF NOT EXISTS "interview_steps_interviewFlowId_idx" ON "interview_steps"("interviewFlowId");
CREATE INDEX IF NOT EXISTS "interview_steps_interviewFlowId_orderIndex_idx" ON "interview_steps"("interviewFlowId", "orderIndex");
CREATE INDEX IF NOT EXISTS "interview_steps_interviewTypeId_idx" ON "interview_steps"("interviewTypeId");

-- Índices para Position
CREATE INDEX IF NOT EXISTS "positions_companyId_idx" ON "positions"("companyId");
CREATE INDEX IF NOT EXISTS "positions_interviewFlowId_idx" ON "positions"("interviewFlowId");
CREATE INDEX IF NOT EXISTS "positions_status_idx" ON "positions"("status");
CREATE INDEX IF NOT EXISTS "positions_isVisible_idx" ON "positions"("isVisible");
CREATE INDEX IF NOT EXISTS "positions_status_isVisible_idx" ON "positions"("status", "isVisible");
CREATE INDEX IF NOT EXISTS "positions_applicationDeadline_idx" ON "positions"("applicationDeadline");
CREATE INDEX IF NOT EXISTS "positions_employmentType_idx" ON "positions"("employmentType");
CREATE INDEX IF NOT EXISTS "positions_title_idx" ON "positions"("title");
CREATE INDEX IF NOT EXISTS "positions_location_idx" ON "positions"("location");

-- Índices para Application
CREATE INDEX IF NOT EXISTS "applications_positionId_idx" ON "applications"("positionId");
CREATE INDEX IF NOT EXISTS "applications_candidateId_idx" ON "applications"("candidateId");
CREATE INDEX IF NOT EXISTS "applications_status_idx" ON "applications"("status");
CREATE INDEX IF NOT EXISTS "applications_applicationDate_idx" ON "applications"("applicationDate");
CREATE INDEX IF NOT EXISTS "applications_positionId_status_idx" ON "applications"("positionId", "status");
CREATE INDEX IF NOT EXISTS "applications_candidateId_applicationDate_idx" ON "applications"("candidateId", "applicationDate" DESC);

-- Índices para Interview
CREATE INDEX IF NOT EXISTS "interviews_applicationId_idx" ON "interviews"("applicationId");
CREATE INDEX IF NOT EXISTS "interviews_interviewStepId_idx" ON "interviews"("interviewStepId");
CREATE INDEX IF NOT EXISTS "interviews_employeeId_idx" ON "interviews"("employeeId");
CREATE INDEX IF NOT EXISTS "interviews_interviewDate_idx" ON "interviews"("interviewDate");
CREATE INDEX IF NOT EXISTS "interviews_result_idx" ON "interviews"("result");
CREATE INDEX IF NOT EXISTS "interviews_applicationId_interviewDate_idx" ON "interviews"("applicationId", "interviewDate" DESC);
CREATE INDEX IF NOT EXISTS "interviews_employeeId_interviewDate_idx" ON "interviews"("employeeId", "interviewDate");

-- ============================================
-- CONSTRAINTS ÚNICOS
-- ============================================

-- Unique constraint para Company name
CREATE UNIQUE INDEX IF NOT EXISTS "companies_name_key" ON "companies"("name");

-- Unique constraint para Employee email
CREATE UNIQUE INDEX IF NOT EXISTS "employees_email_key" ON "employees"("email");

-- Unique constraint para InterviewType name
CREATE UNIQUE INDEX IF NOT EXISTS "interview_types_name_key" ON "interview_types"("name");

-- Unique constraint para InterviewStep (interviewFlowId, orderIndex)
CREATE UNIQUE INDEX IF NOT EXISTS "interview_steps_interviewFlowId_orderIndex_key" ON "interview_steps"("interviewFlowId", "orderIndex");

-- ============================================
-- TRIGGERS PARA UPDATED_AT
-- ============================================

-- Función para actualizar updatedAt automáticamente
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW."updatedAt" = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Triggers para todas las tablas
CREATE TRIGGER update_candidates_updated_at BEFORE UPDATE ON "Candidate" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_educations_updated_at BEFORE UPDATE ON "Education" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_work_experiences_updated_at BEFORE UPDATE ON "WorkExperience" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_resumes_updated_at BEFORE UPDATE ON "Resume" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_companies_updated_at BEFORE UPDATE ON "companies" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_employees_updated_at BEFORE UPDATE ON "employees" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_interview_flows_updated_at BEFORE UPDATE ON "interview_flows" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_interview_types_updated_at BEFORE UPDATE ON "interview_types" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_interview_steps_updated_at BEFORE UPDATE ON "interview_steps" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_positions_updated_at BEFORE UPDATE ON "positions" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_applications_updated_at BEFORE UPDATE ON "applications" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_interviews_updated_at BEFORE UPDATE ON "interviews" FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

