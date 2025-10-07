import { View, Text } from 'react-native';
import AccountAllocation from '@/db/model/AccountAllocationModel';
import { withObservables } from '@nozbe/watermelondb/react';
import Account from '@/db/model/AccountModel';

type AccountAllocationItem = {
  accountAllocation: AccountAllocation;
  account: Account;
};

const AccountAllocationItem = ({
  accountAllocation,
  account,
}: AccountAllocationItem) => {
  return (
    <View style={{ flexDirection: 'row', justifyContent: 'space-between' }}>
      <Text>{account.name}</Text>
      <Text>${accountAllocation.amount}</Text>
    </View>
  );
};

const enhance = withObservables(
  ['accountAllocation'],
  ({ accountAllocation }: { accountAllocation: AccountAllocation }) => ({
    accountAllocation,
    account: accountAllocation.account,
  })
);

export default enhance(AccountAllocationItem);