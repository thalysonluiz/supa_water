import AllocationsList from "@/components/AllocationsList";
import { mySync } from "@/db/sync";
import { supabase } from "@/lib/supabase";
import { useAuth } from "@/providers/AuthProvider";
import { Feather } from "@expo/vector-icons";
import { Link, Stack } from "expo-router";
import { StatusBar } from "expo-status-bar";
import { Button, StyleSheet, Text, View } from "react-native";
import * as Crypto from 'expo-crypto';

export default function HomeScreen() {

  const { user } = useAuth();

  async function signOut() {
    const { error } = await supabase.auth.signOut();
    if (error) {
      console.error('Error signing out:', error);
    }
  }

  const test = async () => {

    const res = await supabase.rpc('create_account', {
      _id: Crypto.randomUUID(),
      _user_id: '2529e86f-8b91-4d55-96f0-b74aef5cbdb3', // Replace 'uuid-string-here' with a valid UUID
      _name: 'Example Name', // Replace 'Example Name' with the actual account name
      _cap: 100.0, // Set a numeric value for the cap
      _tap: 500.0, // Set a numeric value for the tap
      _created_at: new Date().toISOString(), // Current date-time in ISO string format
      _updated_at: new Date().toISOString(), // Current date-time in ISO string format
    });
    console.log(res);
  };

  return (
    <View style={styles.container}>
      <Stack.Screen
        options={{
          title: 'Allocations',
          headerRight: () => (
            <Feather
              name="refresh-cw"
              size={20}
              color="green"
              onPress={mySync}
            />
          ),
        }}
      />

      <Button title="Sign Out" onPress={signOut} />
      <Button title="Test" onPress={test} />

      <Link href="/allocations/new" asChild>
        <Text style={styles.button}>New Allocation</Text>
      </Link>

      <AllocationsList />

      <StatusBar style="auto" />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
  },
  button: {
    backgroundColor: 'green',
    color: 'white',
    margin: 10,
    padding: 10,
    textAlign: 'center',
    fontWeight: 'bold',
    borderRadius: 5,
    overflow: 'hidden',
  },
});