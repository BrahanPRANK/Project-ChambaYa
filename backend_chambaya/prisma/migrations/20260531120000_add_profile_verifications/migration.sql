CREATE TYPE "ProfileVerificationStatus" AS ENUM ('PENDING', 'APPROVED', 'REJECTED');

CREATE TABLE "ProfileVerificationRequest" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "reviewedById" TEXT,
    "status" "ProfileVerificationStatus" NOT NULL DEFAULT 'PENDING',
    "selfieUrl" TEXT NOT NULL,
    "selfieCloudinaryPublicId" TEXT,
    "note" TEXT,
    "reviewedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ProfileVerificationRequest_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "ProfileVerificationRequest_userId_idx" ON "ProfileVerificationRequest"("userId");
CREATE INDEX "ProfileVerificationRequest_status_idx" ON "ProfileVerificationRequest"("status");

ALTER TABLE "ProfileVerificationRequest" ADD CONSTRAINT "ProfileVerificationRequest_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ProfileVerificationRequest" ADD CONSTRAINT "ProfileVerificationRequest_reviewedById_fkey" FOREIGN KEY ("reviewedById") REFERENCES "User"("id") ON DELETE SET NULL ON UPDATE CASCADE;
