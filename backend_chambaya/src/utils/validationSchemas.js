const { z } = require("zod");

const uuid = z.string().uuid();
const optionalUuid = uuid.optional().nullable();

const paginationQuery = z
  .object({
    page: z.coerce.number().int().positive().optional(),
    limit: z.coerce.number().int().positive().max(50).optional(),
  })
  .passthrough();

const idParams = z.object({ id: uuid });

const authSchemas = {
  register: z.object({
    body: z.object({
      name: z.string().trim().min(2).max(80),
      email: z.string().trim().email().max(160),
      password: z.string().min(6).max(100),
    }),
  }),
  login: z.object({
    body: z.object({
      email: z.string().trim().email(),
      password: z.string().min(1),
    }),
  }),
  google: z.object({
    body: z
      .object({
        idToken: z.string().min(20).optional(),
        googleId: z.string().min(3).optional(),
        email: z.string().email().optional(),
        name: z.string().min(2).optional(),
        profilePicture: z.string().url().optional(),
      })
      .refine((value) => value.idToken || (value.googleId && value.email && value.name), {
        message: "idToken or googleId/email/name are required",
      }),
  }),
  facebook: z.object({
    body: z.object({
      accessToken: z.string().min(20),
    }),
  }),
  refresh: z.object({
    body: z.object({ refreshToken: z.string().min(20) }),
  }),
  logout: z.object({
    body: z.object({ refreshToken: z.string().min(20).optional() }),
  }),
  verifyEmail: z.object({
    body: z.object({ token: z.string().min(20) }),
  }),
  forgotPassword: z.object({
    body: z.object({ email: z.string().trim().email() }),
  }),
  resetPassword: z.object({
    body: z.object({
      token: z.string().min(20),
      password: z.string().min(6).max(100),
    }),
  }),
  changePassword: z.object({
    body: z.object({
      currentPassword: z.string().min(1),
      newPassword: z.string().min(6).max(100),
    }),
  }),
};

const userSchemas = {
  updateMe: z.object({
    body: z.object({
      name: z.string().trim().min(2).max(80).optional(),
      profilePicture: z.string().url().optional().nullable(),
      description: z.string().trim().max(1000).optional().nullable(),
      yearsExperience: z.coerce.number().int().min(0).max(80).optional().nullable(),
      districtId: optionalUuid,
      mainProfessionId: optionalUuid,
      secondaryProfessionIds: z.array(uuid).max(10).optional(),
      availability: z.enum(["AVAILABLE", "BUSY"]).optional(),
    }),
  }),
  providerParams: z.object({ params: z.object({ id: uuid }) }),
  providerSearch: z.object({
    query: paginationQuery.extend({
      search: z.string().trim().max(100).optional(),
      districtId: uuid.optional(),
      professionId: uuid.optional(),
    }),
  }),
};

const workPostSchemas = {
  list: z.object({
    query: paginationQuery.extend({
      search: z.string().trim().max(100).optional(),
      districtId: uuid.optional(),
      professionId: uuid.optional(),
      scope: z.enum(["recommended", "all"]).optional(),
      status: z.enum(["ACTIVE", "CLOSED", "DELETED"]).optional(),
    }),
  }),
  create: z.object({
    body: z.object({
      title: z.string().trim().min(4).max(120),
      description: z.string().trim().min(10).max(2000),
      budget: z.coerce.number().positive().optional().nullable(),
      urgency: z.enum(["LOW", "MEDIUM", "HIGH"]),
      districtId: optionalUuid,
      professionIds: z.array(uuid).min(1).max(8),
      images: z
        .array(
          z.object({
            imageUrl: z.string().url().optional(),
            url: z.string().url().optional(),
            cloudinaryPublicId: z.string().optional(),
            sortOrder: z.coerce.number().int().min(0).optional(),
          })
        )
        .max(5)
        .optional(),
    }),
  }),
  update: z.object({
    params: idParams,
    body: z.object({
      title: z.string().trim().min(4).max(120).optional(),
      description: z.string().trim().min(10).max(2000).optional(),
      budget: z.coerce.number().positive().optional().nullable(),
      urgency: z.enum(["LOW", "MEDIUM", "HIGH"]).optional(),
      districtId: optionalUuid,
    }),
  }),
  idParams: z.object({ params: idParams }),
};

const providerPostSchemas = {
  create: z.object({
    body: z.object({
      description: z.string().trim().max(1200).optional().nullable(),
      images: z
        .array(
          z.object({
            imageUrl: z.string().url().optional(),
            url: z.string().url().optional(),
            cloudinaryPublicId: z.string().optional(),
            sortOrder: z.coerce.number().int().min(0).optional(),
          })
        )
        .max(5)
        .optional(),
    }),
  }),
  update: z.object({
    params: idParams,
    body: z.object({ description: z.string().trim().max(1200).optional().nullable() }),
  }),
  comment: z.object({
    params: idParams,
    body: z.object({ content: z.string().trim().min(1).max(500) }),
  }),
  providerParams: z.object({ params: z.object({ providerId: uuid }), query: paginationQuery }),
  idParams: z.object({ params: idParams }),
  commentParams: z.object({ params: z.object({ commentId: uuid }) }),
};

const applicationSchemas = {
  create: z.object({ params: z.object({ workPostId: uuid }) }),
  status: z.object({
    params: idParams,
    body: z.object({ status: z.enum(["ACCEPTED", "REJECTED", "CANCELLED"]) }),
  }),
};

const conversationSchemas = {
  direct: z.object({ body: z.object({ userId: uuid }) }),
  application: z.object({ body: z.object({ applicationId: uuid }) }),
  idParams: z.object({ params: idParams }),
  listMessages: z.object({ params: idParams, query: paginationQuery }),
  sendMessage: z.object({
    params: idParams,
    body: z
      .object({
        type: z.enum(["TEXT", "IMAGE"]).optional(),
        content: z.string().trim().max(4000).optional().nullable(),
        imageUrl: z.string().url().optional().nullable(),
        cloudinaryPublicId: z.string().optional().nullable(),
      })
      .refine((value) => value.content || value.imageUrl, {
        message: "content or imageUrl is required",
      }),
  }),
  messageParams: z.object({
    params: z.object({ id: uuid, messageId: uuid }),
  }),
  updateMessage: z.object({
    params: z.object({ id: uuid, messageId: uuid }),
    body: z.object({ content: z.string().trim().min(1).max(4000) }),
  }),
};

const dealSchemas = {
  create: z.object({
    body: z.object({
      conversationId: uuid,
      clientId: uuid,
      providerId: uuid,
      workPostId: optionalUuid,
      applicationId: optionalUuid,
    }),
  }),
  idParams: z.object({ params: idParams }),
};

const reviewSchemas = {
  create: z.object({
    body: z.object({
      dealId: uuid,
      rating: z.coerce.number().int().min(1).max(5),
      comment: z.string().trim().max(1000).optional().nullable(),
    }),
  }),
  listForUser: z.object({ params: z.object({ userId: uuid }), query: paginationQuery }),
};

const reportSchemas = {
  create: z.object({
    body: z.object({
      reportedUserId: optionalUuid,
      targetType: z.enum(["USER", "WORK_POST", "PROVIDER_POST", "COMMENT", "MESSAGE", "REVIEW"]),
      targetId: uuid,
      reason: z.enum([
        "SCAM",
        "SPAM",
        "OFFENSIVE_LANGUAGE",
        "FAKE_PROFILE",
        "FAKE_JOB",
        "NO_SHOW",
        "DAMAGE",
        "HARASSMENT",
        "OTHER",
      ]),
      description: z.string().trim().max(1000).optional().nullable(),
      evidenceImages: z
        .array(
          z.object({
            imageUrl: z.string().url().optional(),
            url: z.string().url().optional(),
            cloudinaryPublicId: z.string().optional(),
          })
        )
        .max(5)
        .optional(),
    }),
  }),
  review: z.object({
    params: idParams,
    body: z.object({
      status: z.enum(["IN_REVIEW", "REVIEWED", "DISMISSED", "ACTION_TAKEN", "USER_SUSPENDED"]),
      suspendUser: z.boolean().optional(),
      note: z.string().trim().max(500).optional().nullable(),
    }),
  }),
};

const premiumSchemas = {
  checkout: z.object({
    body: z.object({
      amount: z.coerce.number().positive().optional(),
      currency: z.string().length(3).optional(),
    }),
  }),
  activate: z.object({
    body: z.object({
      userId: uuid,
      paymentId: optionalUuid,
    }),
  }),
};

const notificationSchemas = {
  device: z.object({
    body: z.object({
      token: z.string().min(10).max(500),
      platform: z.enum(["ANDROID", "IOS", "WEB"]),
    }),
  }),
  idParams: z.object({ params: idParams }),
};

const verificationSchemas = {
  create: z.object({
    body: z.object({
      documentNumber: z.string().regex(/^\d{8}$/, "DNI must contain 8 digits"),
      livenessPassed: z.literal(true),
      smileProbability: z.coerce.number().min(0.55).max(1),
      selfieUrl: z.string().url(),
      selfieCloudinaryPublicId: z.string().optional(),
      documentFrontUrl: z.string().url(),
      documentFrontCloudinaryPublicId: z.string().optional().nullable(),
      documentBackUrl: z.string().url().optional().nullable(),
      documentBackCloudinaryPublicId: z.string().optional().nullable(),
      note: z.string().trim().max(500).optional().nullable(),
    }),
  }),
  review: z.object({
    params: idParams,
    body: z.object({
      status: z.enum(["APPROVED", "REJECTED"]),
      note: z.string().trim().max(500).optional().nullable(),
    }),
  }),
};

module.exports = {
  authSchemas,
  userSchemas,
  workPostSchemas,
  providerPostSchemas,
  applicationSchemas,
  conversationSchemas,
  dealSchemas,
  reviewSchemas,
  reportSchemas,
  premiumSchemas,
  notificationSchemas,
  verificationSchemas,
};
