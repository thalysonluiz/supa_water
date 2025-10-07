import { useState } from 'react';
import { View, Text, StyleSheet, Button, TextInput } from 'react-native';
import * as Crypto from 'expo-crypto';
import database, { accountsCollection } from '@/db';
import AccountsList from '@/components/AccountsList';
import { useAuth } from '@/providers/AuthProvider';
import { useTranslation } from "react-i18next";

export default function AccountsScreen() {
  const [name, setName] = useState('');
  const [cap, setCap] = useState('');
  const [tap, setTap] = useState('');

  const { user } = useAuth();

  const { t } = useTranslation();

  const createAccount = async () => {
    // const id = Crypto.randomUUID();

    await database.write(async () => {
      await accountsCollection.create((account) => {
        account.name = name;
        account.cap = Number.parseFloat(cap);
        account.tap = Number.parseFloat(tap);
        account.userId = user?.id ?? '';
      });
    });
    //console.log('Current user:', user?.id);
    setName('');
    setCap('');
    setTap('');
  };

  return (
    <View style={{ gap: 5, padding: 5 }}>
      <View style={styles.header}>
        <Text>Name</Text>
        <Text>CAP</Text>
        <Text>TAP</Text>
      </View>

      <AccountsList />

      <View style={styles.inputRow}>
        <TextInput
          value={name}
          onChangeText={setName}
          placeholder={t('name')}
          style={styles.input}
          placeholderTextColor="gray"
        />
        <TextInput
          value={cap}
          onChangeText={setCap}
          placeholder="CAP %"
          style={styles.input}
          placeholderTextColor="gray"
        />
        <TextInput
          value={tap}
          onChangeText={setTap}
          placeholder="TAP %"
          style={styles.input}
          placeholderTextColor="gray"
        />
      </View>

      <Button title="Add account" onPress={createAccount} />
    </View>
  );
}

const styles = StyleSheet.create({
  header: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    padding: 10,
  },
  inputRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    padding: 10,
    backgroundColor: 'white',
  },
  input: {
    flex: 1,

  },
});