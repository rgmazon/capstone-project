import { prisma } from "@/lib/prisma";
import type { PermitApplicationInput } from "@/lib/validations/permit";

const RENEWAL_ELIGIBLE_STATUSES = ["Approved", "Expired"] as const;

export async function listPermitsForUser(userId: bigint) {
  return prisma.permit.findMany({
    where: { userId },
    orderBy: { appliedAt: "desc" },
  });
}

export async function getOwnedPermit(userId: bigint, permitId: bigint) {
  return prisma.permit.findFirst({ where: { permitId, userId } });
}

export async function listRenewablePermits(userId: bigint) {
  return prisma.permit.findMany({
    where: { userId, status: { in: [...RENEWAL_ELIGIBLE_STATUSES] } },
    orderBy: { appliedAt: "desc" },
  });
}

export async function listPermitsForStaff(status?: string) {
  return prisma.permit.findMany({
    where: status ? { status: status as never } : undefined,
    include: { applicant: { select: { username: true, email: true } } },
    orderBy: { appliedAt: "desc" },
  });
}

export async function getPermitForStaff(permitId: bigint) {
  return prisma.permit.findUnique({
    where: { permitId },
    include: { applicant: { select: { username: true, email: true } } },
  });
}

export type CreatePermitResult =
  | { success: true; permitId: bigint }
  | { success: false; error: string };

export async function createPermitApplication(
  userId: bigint,
  input: PermitApplicationInput
): Promise<CreatePermitResult> {
  const user = await prisma.user.findUniqueOrThrow({ where: { userId } });

  let renewingPermit = null;
  if (input.registrationType === "Renewal") {
    if (!input.renewingPermitId) {
      return { success: false, error: "Select the permit you're renewing." };
    }
    renewingPermit = await prisma.permit.findFirst({
      where: {
        permitId: BigInt(input.renewingPermitId),
        userId,
        status: { in: [...RENEWAL_ELIGIBLE_STATUSES] },
      },
    });
    if (!renewingPermit) {
      return { success: false, error: "That permit isn't eligible for renewal." };
    }
  }

  const existingPending = await prisma.permit.findFirst({
    where: { userId, status: "Pending" },
  });
  if (existingPending) {
    return {
      success: false,
      error: "You already have a permit application pending review.",
    };
  }

  const permit = await prisma.permit.create({
    data: {
      status: "Pending",
      regType: input.registrationType,
      municipalityCode: user.municipalityCode,
      permitYear: new Date().getFullYear(),
      userId,

      lname: user.lname,
      fname: user.fname,
      mname: user.mname,
      dob: user.dob,
      gender: user.gender,
      mobile: user.mobile,
      applicantMunicipalityCode: user.municipalityCode,
      applicantBarangayId: user.barangayId,
      religion: user.religion,
      nationality: user.nationality,

      contactPerson: input.contactPersonName,
      contactRelationship: input.contactPersonRelationship,
      contactMobile: input.contactPersonMobile,

      vesselType: input.vesselType,
      vesselUse: input.vesselUse,
      vesselMaterial: input.vesselMaterial,
      fishingGear: input.fishingGearUsed,
      vesselLengthM: input.vesselLength,
      vesselBreadthM: input.vesselBreadth,
      grossTonnage: input.grossTonnage,
      netTonnage: input.netTonnage,
      horsepower: input.horsepower,
      speedKnots: input.speed,
      engineMake: input.engineMake || "NONE",
      serialNum: input.serialNumber || "N/A",

      coastguardNum: input.coastguardNum,
      currentRegDate: input.currentRegDate ? new Date(input.currentRegDate) : null,
      currentRegExpiry: input.currentRegExpiry
        ? new Date(input.currentRegExpiry)
        : null,
      currentRegIssuedAt: input.currentRegIssuedAt,
    },
  });

  await prisma.notification.create({
    data: {
      recipientType: "Staff",
      permitId: permit.permitId,
      description: `New ${input.registrationType.toLowerCase()} permit application from ${user.fname} ${user.lname}`,
    },
  });

  return { success: true, permitId: permit.permitId };
}

export type DecisionResult = { success: true } | { success: false; error: string };

export async function approvePermit(permitId: bigint): Promise<DecisionResult> {
  const permit = await prisma.permit.findUnique({ where: { permitId } });
  if (!permit) return { success: false, error: "Permit not found." };
  if (permit.status !== "Pending") {
    return { success: false, error: "This permit has already been decided." };
  }

  const permitYear = permit.permitYear;
  const now = new Date();
  const expiry = new Date(now);
  expiry.setFullYear(expiry.getFullYear() + 1);

  await prisma.$transaction(async (tx) => {
    const sequence = await tx.permitSequence.upsert({
      where: {
        municipalityCode_permitYear: {
          municipalityCode: permit.municipalityCode,
          permitYear,
        },
      },
      create: { municipalityCode: permit.municipalityCode, permitYear, lastSequence: 1 },
      update: { lastSequence: { increment: 1 } },
    });

    const permitNum = `${permit.municipalityCode}-${permitYear}-${String(
      sequence.lastSequence
    ).padStart(4, "0")}`;

    await tx.permit.update({
      where: { permitId },
      data: {
        status: "Approved",
        sequenceNum: sequence.lastSequence,
        permitNum,
        approvedAt: now,
        currentRegDate: now,
        currentRegExpiry: expiry,
      },
    });

    await tx.notification.create({
      data: {
        recipientType: "User",
        userId: permit.userId,
        permitId,
        description: `Your ${permit.regType.toLowerCase()} permit application was approved.`,
      },
    });
  });

  return { success: true };
}

export async function declinePermit(permitId: bigint): Promise<DecisionResult> {
  const permit = await prisma.permit.findUnique({ where: { permitId } });
  if (!permit) return { success: false, error: "Permit not found." };
  if (permit.status !== "Pending") {
    return { success: false, error: "This permit has already been decided." };
  }

  await prisma.$transaction([
    prisma.permit.update({ where: { permitId }, data: { status: "Rejected" } }),
    prisma.notification.create({
      data: {
        recipientType: "User",
        userId: permit.userId,
        permitId,
        description: `Your ${permit.regType.toLowerCase()} permit application was declined.`,
      },
    }),
  ]);

  return { success: true };
}
