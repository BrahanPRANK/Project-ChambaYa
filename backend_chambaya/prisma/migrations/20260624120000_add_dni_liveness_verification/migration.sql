ALTER TABLE "ProfileVerificationRequest"
ADD COLUMN "documentNumber" TEXT,
ADD COLUMN "livenessPassed" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN "smileProbability" DOUBLE PRECISION,
ADD COLUMN "livenessCheckedAt" TIMESTAMP(3);

UPDATE "ProfileVerificationRequest"
SET "documentNumber" = '00000000'
WHERE "documentNumber" IS NULL;

ALTER TABLE "ProfileVerificationRequest"
ALTER COLUMN "documentNumber" SET NOT NULL;

CREATE INDEX "ProfileVerificationRequest_documentNumber_idx"
ON "ProfileVerificationRequest"("documentNumber");
