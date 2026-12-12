// Run with: firebase emulators:exec --project demo-e-sumbong-isolation --only auth,firestore "node test/firestore_isolation_emulator.mjs"
import assert from 'node:assert/strict';

const project = 'demo-e-sumbong-isolation';
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST;
const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST;
assert(authHost && firestoreHost, 'This test only runs against local emulators.');
const database = `http://${firestoreHost}/v1/projects/${project}/databases/(default)/documents`;
async function identity(method, data) {
  const response = await fetch(`http://${authHost}/identitytoolkit.googleapis.com/v1/accounts:${method}?key=test-key`, {
    method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(data),
  });
  assert.equal(response.status, 200, await response.clone().text());
  return response.json();
}
function fields(data) {
  return Object.fromEntries(Object.entries(data).map(([key, value]) => [key,
    typeof value === 'boolean' ? {booleanValue: value} : typeof value === 'object' ? value : {stringValue: value}]));
}
async function request(user, path, method = 'GET', data) {
  return fetch(`${database}/${path}`, {
    method, headers: {'Content-Type': 'application/json', ...(user ? {Authorization: `Bearer ${user.idToken}`} : {})},
    ...(data ? {body: JSON.stringify({fields: fields(data)})} : {}),
  });
}
async function expectStatus(response, expected, label) {
  assert.equal(response.status, expected, `${label}: ${await response.clone().text()}`);
  console.log(`PASS ${label}`);
}
const suffix = Date.now();
const password = 'Isolation-test-password-123!';
const aliceEmail = '639171234567@residents.e-sumbong.invalid';
const alice = await identity('signUp', {email: aliceEmail, password, returnSecureToken: true});
const bob = await identity('signUp', {email: '639181234567@residents.e-sumbong.invalid', password, returnSecureToken: true});
const unrelated = await identity('signUp', {email: `unrelated-${suffix}@test.invalid`, password, returnSecureToken: true});
await expectStatus(await request(unrelated, `users/${unrelated.localId}`, 'PATCH',
  {firstName: 'Unrelated', isVerified: false, phoneVerified: false, mobileNumber: '+639171234567'}),
  403, 'Login identity must match the registered phone number');
const alicePath = `users/${alice.localId}`;
const bobPath = `users/${bob.localId}`;
await expectStatus(await request(alice, alicePath, 'PATCH', {firstName: 'Alice', isVerified: false, phoneVerified: false, mobileNumber: '+639171234567'}), 200, 'Alice creates her profile');
await expectStatus(await request(bob, bobPath, 'PATCH', {firstName: 'Bob', isVerified: false, phoneVerified: false, mobileNumber: '+639181234567'}), 200, 'Bob creates his own profile');
await expectStatus(await request(bob, `${bobPath}?updateMask.fieldPaths=mobileNumber`, 'PATCH', {mobileNumber: '+639171234567'}), 403, 'Login phone number cannot be changed through profile edits');
await expectStatus(await request(bob, `${bobPath}?updateMask.fieldPaths=phoneVerified`, 'PATCH', {phoneVerified: true}), 403, 'Residents cannot claim phone verification');
const complaint = user => ({ownerId: user.localId, referenceNumber: 'BC-TEST', status: 'Under Review', description: user.localId});
await expectStatus(await request(alice, `${alicePath}/complaints/BC-TEST`, 'PATCH', complaint(alice)), 200, 'Alice saves her complaint');
const empty = await request(bob, `${bobPath}/complaints`);
await expectStatus(empty, 200, 'Bob can list his complaints');
assert.equal((await empty.json()).documents?.length ?? 0, 0, 'New account starts empty');
await expectStatus(await request(bob, `${alicePath}/complaints`), 403, 'Bob cannot list Alice complaints');
await expectStatus(await request(bob, `${alicePath}/complaints/BC-TEST`), 403, 'Bob cannot read Alice complaint');
await expectStatus(await request(bob, alicePath), 403, 'Bob cannot read Alice profile');
await expectStatus(await request(bob, `${alicePath}/complaints/FORGED`, 'PATCH', {...complaint(bob), referenceNumber: 'FORGED'}), 403, 'Bob cannot write in Alice account');
await expectStatus(await request(null, `${alicePath}/complaints/BC-TEST`), 403, 'Signed out users cannot read private data');
await expectStatus(await request(bob, `${bobPath}/complaints/BC-TEST`, 'PATCH', complaint(bob)), 200, 'Same reference in another account cannot overwrite Alice');
await expectStatus(await request(bob, `${bobPath}/complaints/FORGED`, 'PATCH', {...complaint(alice), referenceNumber: 'FORGED'}), 403, 'Forged owner rejected');
await expectStatus(await request(bob, `${bobPath}/complaints/BC-TEST?updateMask.fieldPaths=status`, 'PATCH', {status: 'Resolved'}), 403, 'Residents cannot resolve their own complaints');
await expectStatus(await request(bob, `${bobPath}?updateMask.fieldPaths=isVerified`, 'PATCH', {isVerified: true}), 403, 'Residents cannot mark themselves verified');
await expectStatus(await request(bob, 'complaints/LEGACY', 'PATCH', complaint(bob)), 403, 'Legacy global collection is not resident-accessible');
const returningAlice = await identity('signInWithPassword', {email: aliceEmail, password, returnSecureToken: true});
const own = await request(returningAlice, `${alicePath}/complaints/BC-TEST`);
await expectStatus(own, 200, 'Alice can sign back in and retrieve her own complaint');
assert.equal((await own.json()).fields.description.stringValue, alice.localId);
console.log('All account isolation security checks passed.');

async function verification(user, path, overrides = {}) {
  const data = {ownerId: user.localId, fullName: 'Test Resident', contact: '+639171234567',
    address: '123 Sample Street', documentType: 'Barangay ID', fileName: 'id.png',
    contentType: 'image/png', idImage: {bytesValue: Buffer.from('test-only-id-image').toString('base64')},
    status: 'Pending Review', certified: true, ...overrides};
  return fetch(`${database}:commit`, {method: 'POST',
    headers: {'Content-Type': 'application/json', Authorization: `Bearer ${user.idToken}`},
    body: JSON.stringify({writes: [{update: {name: `projects/${project}/databases/(default)/documents/${path}`, fields: fields(data)},
      updateTransforms: [{fieldPath: 'submittedAt', setToServerValue: 'REQUEST_TIME'}]}]})});
}
const aliceVerification = `${alicePath}/verificationRequests/current`;
const bobVerification = `${bobPath}/verificationRequests/current`;
await expectStatus(await verification(alice, aliceVerification), 200, 'Alice can privately upload an ID for pending review');
await expectStatus(await request(alice, aliceVerification), 200, 'Alice can read her own uploaded ID');
await expectStatus(await request(bob, aliceVerification), 403, 'Bob cannot read Alice ID');
await expectStatus(await request(bob, `${alicePath}/verificationRequests`), 403, 'Bob cannot list Alice verification documents');
await expectStatus(await request(null, aliceVerification), 403, 'Anonymous users cannot read residency IDs');
await expectStatus(await verification(bob, aliceVerification), 403, 'Bob cannot replace Alice ID');
await expectStatus(await verification(alice, aliceVerification), 403, 'Pending submissions cannot be overwritten');
await expectStatus(await verification(bob, bobVerification, {ownerId: alice.localId}), 403, 'Forged verification owner rejected');
await expectStatus(await verification(bob, bobVerification, {status: 'Approved'}), 403, 'Residents cannot approve an ID submission');
await expectStatus(await verification(bob, bobVerification, {contentType: 'application/pdf'}), 403, 'Unsupported ID content rejected');
await expectStatus(await verification(bob, bobVerification, {idImage: {bytesValue: Buffer.alloc(700001).toString('base64')}}), 403, 'Oversized ID image rejected');
console.log('All residency ID security checks passed.');
