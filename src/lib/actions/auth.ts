"use server";

import { randomBytes, createHash } from "crypto";
import bcrypt from "bcryptjs";
import { prisma } from "@/lib/prisma";
import { sendMail } from "@/lib/mailer";
import {
  registerSchema,
  forgotPasswordSchema,
  resetPasswordSchema,
  type RegisterInput,
  type ForgotPasswordInput,
  type ResetPasswordInput,
} from "@/lib/validations/user";

const RESET_TOKEN_TTL_MS = 60 * 60 * 1000;

export type ActionResult = { success: true } | { success: false; error: string };

export async function registerUser(input: RegisterInput): Promise<ActionResult> {
  const parsed = registerSchema.safeParse(input);
  if (!parsed.success) {
    return { success: false, error: "Please check the fields and try again." };
  }
  const data = parsed.data;

  const existing = await prisma.user.findFirst({
    where: { OR: [{ username: data.username }, { email: data.email }] },
    select: { username: true, email: true },
  });
  if (existing) {
    const field = existing.username === data.username ? "Username" : "Email";
    return { success: false, error: `${field} is already taken.` };
  }

  const passwordHash = await bcrypt.hash(data.password, 12);

  await prisma.user.create({
    data: {
      fname: data.firstName,
      lname: data.lastName,
      mname: data.middleName || null,
      dob: new Date(data.dob),
      gender: data.gender as "Male" | "Female" | "Other",
      mobile: data.mobile,
      municipalityCode: data.municipality,
      barangayId: Number(data.barangay),
      religion: data.religion || null,
      nationality: data.nationality,
      email: data.email,
      username: data.username,
      passwordHash,
    },
  });

  return { success: true };
}

export async function requestPasswordReset(
  input: ForgotPasswordInput
): Promise<ActionResult> {
  const parsed = forgotPasswordSchema.safeParse(input);
  if (!parsed.success) {
    return { success: false, error: "Please enter a valid email." };
  }

  const user = await prisma.user.findUnique({
    where: { email: parsed.data.email },
    select: { userId: true, fname: true },
  });

  // Always report success so the response can't be used to enumerate accounts.
  if (!user) return { success: true };

  const rawToken = randomBytes(32).toString("hex");
  const tokenHash = createHash("sha256").update(rawToken).digest("hex");

  await prisma.passwordResetToken.create({
    data: {
      userId: user.userId,
      tokenHash,
      expiresAt: new Date(Date.now() + RESET_TOKEN_TTL_MS),
    },
  });

  const resetUrl = `${process.env.AUTH_URL ?? "http://localhost:3000"}/reset-password/${rawToken}`;

  await sendMail({
    to: parsed.data.email,
    subject: "Reset your NLNP-PAMO password",
    html: `<p>Hi ${user.fname},</p><p>Click the link below to reset your password. This link expires in 1 hour.</p><p><a href="${resetUrl}">${resetUrl}</a></p><p>If you didn't request this, you can ignore this email.</p>`,
  });

  return { success: true };
}

export async function resetPassword(
  token: string,
  input: ResetPasswordInput
): Promise<ActionResult> {
  const parsed = resetPasswordSchema.safeParse(input);
  if (!parsed.success) {
    return { success: false, error: "Password must be at least 8 characters." };
  }

  const tokenHash = createHash("sha256").update(token).digest("hex");
  const resetToken = await prisma.passwordResetToken.findUnique({
    where: { tokenHash },
  });

  if (
    !resetToken ||
    resetToken.usedAt ||
    resetToken.expiresAt.getTime() < Date.now()
  ) {
    return { success: false, error: "This reset link is invalid or has expired." };
  }

  const passwordHash = await bcrypt.hash(parsed.data.password, 12);

  await prisma.$transaction([
    prisma.user.update({
      where: { userId: resetToken.userId },
      data: { passwordHash },
    }),
    prisma.passwordResetToken.update({
      where: { tokenId: resetToken.tokenId },
      data: { usedAt: new Date() },
    }),
  ]);

  return { success: true };
}
