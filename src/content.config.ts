import { defineCollection, z } from 'astro:content';
import { docsLoader } from '@astrojs/starlight/loaders';
import { docsSchema } from '@astrojs/starlight/schema';

export const collections = {
  docs: defineCollection({
    loader: docsLoader(),
    schema: docsSchema({
      extend: z.object({
        section: z.string().optional(),
        primary_keyword: z.string().optional(),
        search_intent: z.enum(['informational', 'navigational', 'commercial', 'transactional']).optional(),
        last_reviewed: z.string().optional(),
        sources: z.array(z.string()).optional(),
        related: z.array(z.string()).optional(),
      }),
    }),
  }),
};
