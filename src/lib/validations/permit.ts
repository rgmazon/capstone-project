import { z } from "zod";

export const permitApplicationSchema = z
  .object({
    registrationType: z.enum(["New", "Renewal"]),
    renewingPermitId: z.string().optional(),
    vesselType: z.string().min(1),
    vesselUse: z.string().min(1),
    vesselMaterial: z.string().min(1),
    fishingGearUsed: z.string().min(1),
    vesselLength: z.string().min(1),
    vesselBreadth: z.string().min(1),
    grossTonnage: z.string().min(1),
    netTonnage: z.string().min(1),
    horsepower: z.string().min(1),
    speed: z.string().min(1),
    engineMake: z.string().optional(),
    serialNumber: z.string().optional(),
    // Existing coastguard/MARINA registration for the vessel, if any — separate
    // from the PAMO fishing permit itself.
    coastguardNum: z.string().optional(),
    currentRegDate: z.string().optional(),
    currentRegExpiry: z.string().optional(),
    currentRegIssuedAt: z.string().optional(),
    contactPersonName: z.string().min(1),
    contactPersonRelationship: z.string().min(1),
    contactPersonMobile: z.string().min(1),
  })
  .refine((data) => data.registrationType !== "Renewal" || !!data.renewingPermitId, {
    message: "Select the permit you're renewing.",
    path: ["renewingPermitId"],
  });

export type PermitApplicationInput = z.infer<typeof permitApplicationSchema>;

export const permitDecisionSchema = z.object({
  permitId: z.string().min(1),
});

export type PermitDecisionInput = z.infer<typeof permitDecisionSchema>;
