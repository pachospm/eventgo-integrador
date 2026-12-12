BEGIN;
CREATE TYPE "EventStatus" AS ENUM ('DRAFT', 'PUBLISHED', 'CANCELLED');

ALTER TABLE "User"
  ADD COLUMN "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ADD COLUMN "demoKey" TEXT;
CREATE UNIQUE INDEX "User_demoKey_key" ON "User"("demoKey");

ALTER TABLE "Category" ADD COLUMN "slug" TEXT;
UPDATE "Category" SET "slug" = CASE "name"
  WHEN 'Música' THEN 'musica' WHEN 'Tecnología' THEN 'tecnologia'
  WHEN 'Deportes' THEN 'deportes' WHEN 'Cultura' THEN 'cultura'
  WHEN 'Gastronomía' THEN 'gastronomia' WHEN 'Conferencias' THEN 'conferencias'
  ELSE 'categoria-' || id END;
ALTER TABLE "Category" ALTER COLUMN "slug" SET NOT NULL;
CREATE UNIQUE INDEX "Category_slug_key" ON "Category"("slug");

ALTER TABLE "Event"
  ADD COLUMN "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ADD COLUMN "city" TEXT NOT NULL DEFAULT '',
  ADD COLUMN "currency" TEXT NOT NULL DEFAULT 'COP',
  ADD COLUMN "demoKey" TEXT,
  ADD COLUMN "status" "EventStatus" NOT NULL DEFAULT 'DRAFT',
  ADD COLUMN "imageKey" TEXT,
  ALTER COLUMN "imageUrl" DROP NOT NULL;
CREATE UNIQUE INDEX "Event_demoKey_key" ON "Event"("demoKey");
CREATE INDEX "Event_status_startsAt_id_idx" ON "Event"("status","startsAt","id");
COMMIT;
