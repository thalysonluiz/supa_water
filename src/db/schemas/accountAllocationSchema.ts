import { tableSchema } from '@nozbe/watermelondb';

export const accountAllocationSchema = tableSchema({
  name: 'account_allocations',
  columns: [
    { name: 'created_at', type: 'number' },
    { name: 'updated_at', type: 'number' },
    { name: 'account_id', type: 'string' },
    { name: 'allocation_id', type: 'string' },
    { name: 'amount', type: 'number' },
    { name: 'cap', type: 'number' },
    { name: 'user_id', type: 'string' },
  ],
})