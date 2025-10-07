import { tableSchema } from '@nozbe/watermelondb';

export const allocationSchema = tableSchema({
  name: 'allocations',
  columns: [
    { name: 'created_at', type: 'number' },
    { name: 'updated_at', type: 'number' },
    { name: 'income', type: 'number' },
    { name: 'user_id', type: 'string' },
  ],
})