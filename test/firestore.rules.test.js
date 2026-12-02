const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');
const fs = require('fs');
const path = require('path');

const PROJECT_ID = 'draghub-rules-test';
let testEnv;

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: fs.readFileSync(path.resolve(__dirname, '..', 'firestore.rules'), 'utf8'),
    },
  });
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await db.collection('users').doc('member-1').set({
      uid: 'member-1',
      role: 'anggota',
    });
    await db.collection('users').doc('secretary-1').set({
      uid: 'secretary-1',
      role: 'sekretaris',
    });
    await db.collection('users').doc('treasurer-1').set({
      uid: 'treasurer-1',
      role: 'bendahara',
    });
    await db.collection('users').doc('president-1').set({
      uid: 'president-1',
      role: 'ketua',
    });
    await db.collection('users').doc('vice-1').set({
      uid: 'vice-1',
      role: 'wakil',
    });
    await db.collection('events').doc('event-1').set({
      status: 'DRAFT',
      registeredCount: 0,
    });
    await db.collection('kas_transactions').doc('kas-1').set({
      type: 'MASUK',
      amount: 300000,
    });
  });
});

afterAll(async () => {
  await testEnv.cleanup();
});

test('member can read own profile but not another profile', async () => {
  const member = testEnv.authenticatedContext('member-1').firestore();
  await assertSucceeds(member.collection('users').doc('member-1').get());
  await assertFails(member.collection('users').doc('treasurer-1').get());
});

test('only treasurer can edit payment configuration', async () => {
  const member = testEnv.authenticatedContext('member-1').firestore();
  const treasurer = testEnv.authenticatedContext('treasurer-1').firestore();
  await assertFails(member.collection('community_settings').doc('payment_config').set({virtualAccount: '1'}));
  await assertSucceeds(treasurer.collection('community_settings').doc('payment_config').set({virtualAccount: '1'}));
});

test('member cannot create cash transaction', async () => {
  const member = testEnv.authenticatedContext('member-1').firestore();
  await assertFails(member.collection('kas_transactions').doc('kas-member').set({type: 'MASUK', amount: 300000}));
});

test('secretary can update draft event but member cannot', async () => {
  const secretary = testEnv.authenticatedContext('secretary-1').firestore();
  const member = testEnv.authenticatedContext('member-1').firestore();
  await assertSucceeds(secretary.collection('events').doc('event-1').update({title: 'Draft Baru'}));
  await assertFails(member.collection('events').doc('event-1').update({title: 'Manipulasi'}));
});

test('payment transaction document is deterministic and cannot be created by member', async () => {
  const member = testEnv.authenticatedContext('member-1').firestore();
  const treasurer = testEnv.authenticatedContext('treasurer-1').firestore();
  const payment = member.collection('kas_transactions').doc('payment_event-1_member-1');
  const treasurerPayment = treasurer
    .collection('kas_transactions')
    .doc(payment.id);
  await assertFails(payment.set({
    transactionId: payment.id,
    category: 'PENDAFTARAN_EVENT',
    type: 'MASUK',
    amount: 300000,
    registrationId: 'event-1_member-1',
  }));
  await assertSucceeds(treasurerPayment.set({
    transactionId: payment.id,
    category: 'PENDAFTARAN_EVENT',
    type: 'MASUK',
    amount: 300000,
    registrationId: 'event-1_member-1',
  }));
  await assertSucceeds(treasurerPayment.update({amount: 300000}));
  await assertFails(member.collection('kas_transactions').doc(payment.id).update({amount: 600000}));
});

test('manual cash collection remains separate from registration payments', async () => {
  const treasurer = testEnv.authenticatedContext('treasurer-1').firestore();
  await assertSucceeds(treasurer.collection('kas_transactions').doc('manual-1').set({
    transactionId: 'manual-1',
    category: 'OPERASIONAL',
    type: 'KELUAR',
    amount: 100000,
  }));
});

test('only Ketua and Wakil can create or update race timing results', async () => {
  const member = testEnv.authenticatedContext('member-1').firestore();
  const secretary = testEnv.authenticatedContext('secretary-1').firestore();
  const president = testEnv.authenticatedContext('president-1').firestore();
  const vice = testEnv.authenticatedContext('vice-1').firestore();

  const result = {
    resultId: 'registration-1',
    eventId: 'event-1',
    registrationId: 'registration-1',
    lane: 1,
    reactionTime: 0.125,
    elapsedTime: 6.980,
    totalTime: 7.105,
    status: 'VALID',
    recordedBy: 'president-1',
  };

  await assertFails(member.collection('race_results').doc('registration-1').set(result));
  await assertFails(secretary.collection('race_results').doc('registration-1').set(result));
  await assertSucceeds(president.collection('race_results').doc('registration-1').set(result));
  await assertSucceeds(vice.collection('race_results').doc('registration-1').update({
    elapsedTime: 6.900,
    totalTime: 7.025,
    status: 'BREAKOUT',
  }));
});

test('race timing result can be corrected after event completion', async () => {
  const president = testEnv.authenticatedContext('president-1').firestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await context.firestore().collection('events').doc('completed-event').set({
      status: 'COMPLETED',
      bracketSeconds: 7.0,
    });
  });

  await assertSucceeds(
    president.collection('race_results').doc('registration-completed').set({
      resultId: 'registration-completed',
      eventId: 'completed-event',
      registrationId: 'registration-completed',
      lane: 2,
      reactionTime: 0.120,
      elapsedTime: 6.880,
      totalTime: 7.000,
      status: 'VALID',
      recordedBy: 'president-1',
    }),
  );
});
