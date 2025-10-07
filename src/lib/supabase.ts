import AsyncStorage from '@react-native-async-storage/async-storage';
import { createClient } from '@supabase/supabase-js';

const supabaseUrl = 'https://grvwbhhurrqigzroqrah.supabase.co';
const supabaseAnonKey =
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImdydndiaGh1cnJxaWd6cm9xcmFoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTYyMDcyMjYsImV4cCI6MjA3MTc4MzIyNn0.5jzW7WikmyJJ-0uAZntWUS8hc4ONR8s2xkoylO80SIA';

export const supabase = createClient(supabaseUrl, supabaseAnonKey, {
  auth: {
    storage: AsyncStorage,
    autoRefreshToken: true,
    persistSession: true,
    detectSessionInUrl: false,
  },
});