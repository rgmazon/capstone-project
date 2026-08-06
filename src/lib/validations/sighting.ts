import { z } from "zod";

export const sightingSchema = z.object({
  speciesId: z.coerce.number().int().positive(),
  date: z.coerce.date(),
  quantity: z.coerce.number().int().positive(),
  place: z.string().min(1),
  note: z.string().optional(),
});

export type SightingInput = z.infer<typeof sightingSchema>;
