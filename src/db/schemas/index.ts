import { appSchema } from '@nozbe/watermelondb';
import { accountSchema } from './accountSchema';
import { allocationSchema } from './allocationSchema';
import { accountAllocationSchema } from './accountAllocationSchema';

export default appSchema({
  version: 2,
  tables: [
    accountSchema,
    allocationSchema,
    accountAllocationSchema,
  ],
});