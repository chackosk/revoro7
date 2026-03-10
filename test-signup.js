const { createClient } = require('@supabase/supabase-js');

const supabaseUrl = 'https://oweaytizxosgtvyabqgs.supabase.co';
const supabaseKey = 'sb_publishable_NCZvGraql8h9d6hpJbbirg_P-RFnmbE';
const supabase = createClient(supabaseUrl, supabaseKey);

async function test() {
    console.log("Starting signup...");
    const { data, error } = await supabase.auth.signUp({
        email: 'test_user_' + Date.now() + '@example.com',
        password: 'SecurePassword123!',
        options: {
            data: {
                full_name: 'Agent Test',
                mobile: '1' + Date.now(),
                company_name: '',
                expected_transactions: '101-500'
            }
        }
    });

    console.log("Data:", data);
    console.log("Error:", error);
}

test();
