"use server";

import { revalidatePath } from "next/cache";
import { auth } from "@/lib/auth";
import {
  permitApplicationSchema,
  permitDecisionSchema,
  type PermitApplicationInput,
  type PermitDecisionInput,
} from "@/lib/validations/permit";
import {
  createPermitApplication,
  approvePermit as approvePermitById,
  declinePermit as declinePermitById,
} from "@/lib/permits";

export type ActionResult =
  | { success: true; permitId?: string }
  | { success: false; error: string };

export async function applyForPermit(
  input: PermitApplicationInput
): Promise<ActionResult> {
  const session = await auth();
  if (!session?.user?.id) {
    return { success: false, error: "You must be logged in to apply." };
  }

  const parsed = permitApplicationSchema.safeParse(input);
  if (!parsed.success) {
    return { success: false, error: "Please check the fields and try again." };
  }

  const result = await createPermitApplication(
    BigInt(session.user.id),
    parsed.data
  );

  if (!result.success) return result;

  revalidatePath("/permits");
  return { success: true, permitId: String(result.permitId) };
}

async function requireStaff() {
  const session = await auth();
  if (!session?.user?.role || !["Staff", "Admin"].includes(session.user.role)) {
    return null;
  }
  return session;
}

export async function approvePermit(input: PermitDecisionInput): Promise<ActionResult> {
  const session = await requireStaff();
  if (!session) return { success: false, error: "Not authorized." };

  const parsed = permitDecisionSchema.safeParse(input);
  if (!parsed.success) return { success: false, error: "Invalid request." };

  const result = await approvePermitById(BigInt(parsed.data.permitId));
  if (!result.success) return result;

  revalidatePath("/staff/permits");
  revalidatePath(`/staff/permits/${parsed.data.permitId}`);
  return { success: true };
}

export async function declinePermit(input: PermitDecisionInput): Promise<ActionResult> {
  const session = await requireStaff();
  if (!session) return { success: false, error: "Not authorized." };

  const parsed = permitDecisionSchema.safeParse(input);
  if (!parsed.success) return { success: false, error: "Invalid request." };

  const result = await declinePermitById(BigInt(parsed.data.permitId));
  if (!result.success) return result;

  revalidatePath("/staff/permits");
  revalidatePath(`/staff/permits/${parsed.data.permitId}`);
  return { success: true };
}
